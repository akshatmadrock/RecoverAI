import Foundation
import HealthKit

@MainActor
final class HealthKitService: ObservableObject {
    static let shared = HealthKitService()

    private let healthStore = HKHealthStore()

    @Published var isAuthorized = false
    @Published var cycleStartDate: Date?
    @Published var currentCycleDay: Int = 1
    @Published var estimatedCycleLength: Int = 28
    @Published var isSyncing = false

    var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    func requestAuthorization() async -> Bool {
        guard isAvailable else { return false }

        guard let menstrualFlowType = HKCategoryType.categoryType(forIdentifier: .menstrualFlow) else {
            return false
        }

        let typesToRead: Set<HKSampleType> = [menstrualFlowType]

        do {
            try await healthStore.requestAuthorization(toShare: [], read: typesToRead)
            isAuthorized = true
            return true
        } catch {
            #if DEBUG
            print("[HealthKit] Authorization error: \(error.localizedDescription)")
            #endif
            return false
        }
    }

    func fetchLatestCycleData() async {
        guard isAuthorized else { return }

        guard let menstrualFlowType = HKCategoryType.categoryType(forIdentifier: .menstrualFlow) else {
            return
        }

        isSyncing = true
        defer { isSyncing = false }

        let calendar = Calendar.current
        let endDate = Date.now
        guard let startDate = calendar.date(byAdding: .day, value: -90, to: endDate) else { return }

        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictStartDate)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)

        do {
            let samples = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<[HKCategorySample], Error>) in
                let query = HKSampleQuery(
                    sampleType: menstrualFlowType,
                    predicate: predicate,
                    limit: HKObjectQueryNoLimit,
                    sortDescriptors: [sortDescriptor]
                ) { _, results, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else {
                        continuation.resume(returning: results as? [HKCategorySample] ?? [])
                    }
                }
                healthStore.execute(query)
            }

            guard !samples.isEmpty else { return }

            // Find period starts (first flow day after a gap > 5 days)
            var periodStarts: [Date] = []
            var previousDate: Date?

            for sample in samples {
                let sampleDate = sample.startDate
                if let prev = previousDate {
                    let daysBetween = calendar.dateComponents([.day], from: prev, to: sampleDate).day ?? 0
                    if daysBetween > 5 {
                        periodStarts.append(sampleDate)
                    }
                } else {
                    periodStarts.append(sampleDate)
                }
                previousDate = sampleDate
            }

            // Calculate estimated cycle length from detected periods
            if periodStarts.count >= 2 {
                var cycleLengths: [Int] = []
                for i in 1..<periodStarts.count {
                    let days = calendar.dateComponents([.day], from: periodStarts[i - 1], to: periodStarts[i]).day ?? 28
                    cycleLengths.append(days)
                }
                estimatedCycleLength = cycleLengths.reduce(0, +) / cycleLengths.count
            }

            // Current cycle day from last period start
            if let lastStart = periodStarts.last {
                cycleStartDate = lastStart
                currentCycleDay = (calendar.dateComponents([.day], from: lastStart, to: endDate).day ?? 0) + 1
            }

            #if DEBUG
            print("[HealthKit] Synced: day \(currentCycleDay) of ~\(estimatedCycleLength)-day cycle")
            #endif
        } catch {
            #if DEBUG
            print("[HealthKit] Fetch error: \(error.localizedDescription)")
            #endif
        }
    }
}
