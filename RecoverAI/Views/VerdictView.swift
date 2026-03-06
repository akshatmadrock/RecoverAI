import SwiftUI
import SwiftData

struct VerdictView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CheckIn.date, order: .reverse) private var checkIns: [CheckIn]
    @Query(sort: \BodyRegionSoreness.date, order: .reverse) private var allSoreness: [BodyRegionSoreness]
    @Query(sort: \MentalHealthEntry.date, order: .reverse) private var mentalHealthEntries: [MentalHealthEntry]
    @Query private var profiles: [UserProfile]
    @StateObject private var apiService = AIService.shared

    @State private var aiAdvice: String = ""
    @State private var isLoadingAdvice = false
    @State private var hasLoadedAdvice = false

    private var todayCheckIn: CheckIn? {
        checkIns.first { Calendar.current.isDateInToday($0.date) }
    }

    private var recentCheckIns: [CheckIn] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: .now) ?? .now
        return checkIns.filter { $0.date >= cutoff }.sorted { $0.date < $1.date }
    }

    private var todaySoreness: BodyRegionSoreness? {
        allSoreness.first { Calendar.current.isDateInToday($0.date) }
    }

    private var verdict: WorkoutVerdict {
        guard let today = todayCheckIn else {
            // No check-in yet — use recent trend
            if let last = checkIns.first {
                let score = last.overallScore
                if score >= 70 { return .go }
                if score >= 45 { return .modify }
                return .rest
            }
            return .modify
        }

        let score = today.overallScore
        let sorenessScore = today.soreness
        let energy = today.energy
        let sleep = today.sleepQuality

        // Check for high body soreness regions
        let soreRegionCount = soreRegionsCount()

        // Decision logic
        if score >= 70 && sorenessScore <= 4 && soreRegionCount <= 2 {
            return .go
        } else if score < 40 || sleep <= 3 || energy <= 3 || soreRegionCount >= 5 {
            return .rest
        } else {
            return .modify
        }
    }

    private func soreRegionsCount() -> Int {
        guard let soreness = todaySoreness else { return 0 }
        return BodyRegion.allCases.filter { soreness.value(for: $0) >= 2 }.count
    }

    private var summaryContext: String {
        var parts: [String] = []

        if let today = todayCheckIn {
            parts.append("Today's metrics: Sleep \(today.sleepQuality)/10, Energy \(today.energy)/10, Soreness \(today.soreness)/10, Mood \(today.mood)/10, Stress \(today.stressLevel)/10. Overall score: \(Int(today.overallScore))%.")
        }

        // Recent trend
        if recentCheckIns.count >= 3 {
            let scores = recentCheckIns.map { Int($0.overallScore) }
            if let first = scores.first, let last = scores.last {
                let trend = last - first
                let avg = scores.reduce(0, +) / scores.count
                parts.append("7-day average recovery: \(avg)%. Trend: \(trend > 0 ? "improving (+\(trend))" : trend < 0 ? "declining (\(trend))" : "stable").")
            }
        }

        // Body soreness
        if let soreness = todaySoreness {
            let soreAreas = BodyRegion.allCases
                .filter { soreness.value(for: $0) >= 2 }
                .map { "\($0.displayName) (\(soreness.value(for: $0) == 3 ? "severe" : "moderate"))" }
            if !soreAreas.isEmpty {
                parts.append("Sore areas: \(soreAreas.joined(separator: ", ")).")
            } else {
                parts.append("No significant body soreness today.")
            }
        }

        // Yesterday comparison
        if recentCheckIns.count >= 2 {
            let yesterday = recentCheckIns[recentCheckIns.count - 2]
            parts.append("Yesterday: Sleep \(yesterday.sleepQuality)/10, Energy \(yesterday.energy)/10, Score \(Int(yesterday.overallScore))%.")
        }

        return parts.joined(separator: " ")
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Verdict card
                    verdictCard

                    // Quick stats
                    if let today = todayCheckIn {
                        quickStats(today)
                    } else {
                        noCheckInPrompt
                    }

                    // Body alert
                    bodyAlert

                    // Muscle group readiness
                    muscleGroupReadiness

                    // AI Advice
                    aiAdviceCard

                    Spacer(minLength: 20)
                }
                .padding(.top)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Today's Verdict")
            .onAppear {
                if !hasLoadedAdvice && !isLoadingAdvice {
                    loadAIAdvice()
                }
            }
        }
    }

    // MARK: - Verdict Card

    private var verdictCard: some View {
        VStack(spacing: 16) {
            // Glow circle with verdict
            ZStack {
                Circle()
                    .fill(verdict.color.opacity(0.12))
                    .frame(width: 140, height: 140)

                Circle()
                    .fill(verdict.color.opacity(0.06))
                    .frame(width: 120, height: 120)

                VStack(spacing: 4) {
                    Image(systemName: verdict.icon)
                        .font(.system(size: 36))
                        .foregroundStyle(verdict.color)

                    Text(verdict.rawValue)
                        .font(.title.bold())
                        .foregroundStyle(verdict.color)
                }
            }

            Text(verdict.subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if let today = todayCheckIn {
                Text("Recovery Score: \(Int(today.overallScore))%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(
            LinearGradient(
                colors: [verdict.color.opacity(0.08), verdict.color.opacity(0.02)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(verdict.color.opacity(0.15), lineWidth: 1)
        )
        .padding(.horizontal)
    }

    // MARK: - Quick Stats

    private func quickStats(_ checkIn: CheckIn) -> some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            statPill(label: "Sleep", value: "\(checkIn.sleepQuality)", icon: "moon.fill", color: .indigo)
            statPill(label: "Energy", value: "\(checkIn.energy)", icon: "bolt.fill", color: .orange)
            statPill(label: "Mood", value: "\(checkIn.mood)", icon: "face.smiling.fill", color: .green)
        }
        .padding(.horizontal)
    }

    private func statPill(label: String, value: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
            Text(value)
                .font(.title2.bold())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .gradientCard(color: color)
    }

    private var noCheckInPrompt: some View {
        VStack(spacing: 8) {
            Image(systemName: "bubble.left.and.text.bubble.right.fill")
                .font(.title2)
                .foregroundStyle(.accent)
            Text("No check-in today yet")
                .font(.subheadline.bold())
            Text("Complete a check-in to get your personalized verdict")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .gradientCard()
        .padding(.horizontal)
    }

    // MARK: - Body Alert

    private var bodyAlert: some View {
        Group {
            if let soreness = todaySoreness {
                let soreAreas = BodyRegion.allCases.filter { soreness.value(for: $0) >= 2 }
                if !soreAreas.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            Text("Body Alert")
                                .font(.headline)
                        }

                        ForEach(soreAreas, id: \.self) { region in
                            HStack {
                                Circle()
                                    .fill(soreness.value(for: region) == 3 ? Color.red : Color.orange)
                                    .frame(width: 8, height: 8)
                                Text(region.displayName)
                                    .font(.subheadline)
                                Spacer()
                                Text(soreness.value(for: region) == 3 ? "Severe" : "Moderate")
                                    .font(.caption)
                                    .foregroundStyle(soreness.value(for: region) == 3 ? .red : .orange)
                            }
                        }

                        Text("Avoid heavy load on these areas today")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .gradientCard(color: .orange)
                    .padding(.horizontal)
                }
            }
        }
    }

    // MARK: - Body Part Readiness

    /// Grouped body parts for display (merging left/right into one)
    private struct BodyPartReadiness: Identifiable {
        let id = UUID()
        let name: String
        let icon: String
        let readiness: Double // 0-100
        let color: Color
    }

    private var bodyPartReadinessData: [BodyPartReadiness] {
        guard let soreness = todaySoreness else { return [] }

        // Merge left/right into combined scores, use max soreness of the pair
        let parts: [(String, String, [BodyRegion])] = [
            ("Shoulders", "figure.arms.open", [.shoulders]),
            ("Chest", "lungs.fill", [.chest]),
            ("Arms", "dumbbell.fill", [.leftArm, .rightArm]),
            ("Core", "tornado", [.core]),
            ("Upper Back", "arrow.up.backward.square.fill", [.upperBack]),
            ("Lower Back", "arrow.down.backward.square.fill", [.lowerBack]),
            ("Hips", "figure.walk", [.hips]),
            ("Quads", "bolt.fill", [.leftQuad, .rightQuad]),
            ("Hamstrings", "bolt.horizontal.fill", [.leftHamstring, .rightHamstring]),
            ("Calves", "figure.run", [.leftCalf, .rightCalf]),
        ]

        return parts.map { (name, icon, regions) in
            let maxSore = regions.map { soreness.value(for: $0) }.max() ?? 0
            // 0 soreness = 100%, 1 = 67%, 2 = 33%, 3 = 0%
            let readiness = Double(3 - maxSore) / 3.0 * 100
            let color: Color = readiness >= 80 ? .green : readiness >= 40 ? .orange : .red
            return BodyPartReadiness(name: name, icon: icon, readiness: readiness, color: color)
        }
    }

    private var muscleGroupReadiness: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "figure.strengthtraining.traditional")
                    .foregroundStyle(.blue)
                Text("Body Part Readiness")
                    .font(.headline)
            }

            let parts = bodyPartReadinessData
            if parts.isEmpty {
                HStack {
                    Image(systemName: "info.circle")
                        .foregroundStyle(.secondary)
                    Text("Log body soreness in the Body tab to see readiness for each body part")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)
            } else {
                // Two-column grid
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(parts) { part in
                        HStack(spacing: 8) {
                            // Circular readiness indicator
                            ZStack {
                                Circle()
                                    .stroke(Color(.systemGray5), lineWidth: 3)
                                    .frame(width: 32, height: 32)
                                Circle()
                                    .trim(from: 0, to: part.readiness / 100)
                                    .stroke(part.color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                    .frame(width: 32, height: 32)
                                    .rotationEffect(.degrees(-90))
                                Image(systemName: part.icon)
                                    .font(.system(size: 11))
                                    .foregroundStyle(part.color)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(part.name)
                                    .font(.caption.bold())
                                Text(part.readiness >= 80 ? "Ready" : part.readiness >= 40 ? "Caution" : "Rest")
                                    .font(.caption2)
                                    .foregroundStyle(part.color)
                            }
                            Spacer()
                        }
                        .padding(8)
                        .background(part.color.opacity(0.06))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .gradientCard(color: .blue)
        .padding(.horizontal)
    }

    // MARK: - AI Advice Card

    private var aiAdviceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "sparkles")
                    .foregroundStyle(.indigo)
                Text("AI Recovery Advice")
                    .font(.headline)
                Spacer()
                if !isLoadingAdvice {
                    Button {
                        loadAIAdvice()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if isLoadingAdvice {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Analyzing your recovery data...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 20)
            } else if !aiAdvice.isEmpty {
                Text(aiAdvice)
                    .font(.subheadline)
                    .lineSpacing(4)
            } else {
                Text("Tap refresh to get AI-powered recovery advice based on your data.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .gradientCard(color: .indigo)
        .padding(.horizontal)
    }

    // MARK: - Load AI Advice

    private func loadAIAdvice() {
        let context = summaryContext
        guard !context.isEmpty else {
            aiAdvice = "Complete a check-in first so I can analyze your recovery state."
            return
        }

        isLoadingAdvice = true

        let prompt = """
        Based on this athlete's recovery data, give a brief verdict (2-4 sentences). \
        Should they train hard, go light, or rest today? Include one specific actionable tip. \
        Be direct and confident.

        Data: \(context)
        """

        let athleteContext = buildAthleteContext()
        let tempMessage = Message(content: prompt, isFromUser: true)

        Task {
            do {
                let response = try await apiService.sendMessage(prompt, conversationHistory: [tempMessage], athleteContext: athleteContext)
                aiAdvice = response
            } catch {
                aiAdvice = "Could not load AI advice: \(error.localizedDescription)"
            }
            isLoadingAdvice = false
            hasLoadedAdvice = true
        }
    }

    // MARK: - Athlete Context Builder

    private func buildAthleteContext() -> String {
        let calendar = Calendar.current
        let today = Date.now
        let sevenDaysAgo = calendar.date(byAdding: .day, value: -7, to: today) ?? today
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "MMM d"

        var sections: [String] = []

        // ATHLETE PROFILE
        if let profile = profiles.first {
            var profileParts: [String] = []
            if !profile.name.isEmpty { profileParts.append("Name: \(profile.name)") }
            if profile.age > 0 { profileParts.append("Age: \(profile.age)") }
            if !profile.athleteTypes.isEmpty { profileParts.append("Sports: \(profile.athleteTypes.joined(separator: ", "))") }
            if !profile.goalsList.isEmpty { profileParts.append("Goals: \(profile.goalsList.joined(separator: ", "))") }
            if !profileParts.isEmpty {
                sections.append("ATHLETE PROFILE:\n\(profileParts.joined(separator: ", "))")
            }
        }

        // TODAY'S CHECK-IN
        if let ci = todayCheckIn {
            let status = ci.recoveryStatus.label
            sections.append("""
            TODAY'S CHECK-IN:
            Sleep: \(ci.sleepQuality)/10, Energy: \(ci.energy)/10, Soreness: \(ci.soreness)/10, Mood: \(ci.mood)/10, Stress: \(ci.stressLevel)/10
            Overall Recovery Score: \(Int(ci.overallScore))% (\(status))
            """)
        }

        // BODY SORENESS MAP (today)
        if let soreness = todaySoreness {
            let severe = BodyRegion.allCases.filter { soreness.value(for: $0) == 3 }
            let moderate = BodyRegion.allCases.filter { soreness.value(for: $0) == 2 }
            let mild = BodyRegion.allCases.filter { soreness.value(for: $0) == 1 }

            var mapLines: [String] = ["BODY SORENESS MAP (today):"]
            if !severe.isEmpty { mapLines.append("Severe: \(severe.map(\.displayName).joined(separator: ", "))") }
            if !moderate.isEmpty { mapLines.append("Moderate: \(moderate.map(\.displayName).joined(separator: ", "))") }
            if !mild.isEmpty { mapLines.append("Mild: \(mild.map(\.displayName).joined(separator: ", "))") }
            if severe.isEmpty && moderate.isEmpty && mild.isEmpty {
                mapLines.append("All regions clear")
            }
            sections.append(mapLines.joined(separator: "\n"))
        }

        // MENTAL HEALTH (today)
        let todayMental = mentalHealthEntries.first { calendar.isDateInToday($0.date) }
        if let mh = todayMental {
            var mentalLines = [
                "MENTAL HEALTH (today):",
                "Mood: \(mh.moodScore)/10, Anxiety: \(mh.anxietyLevel)/10, Stress: \(mh.stressLevel)/10, Wellbeing: \(Int(mh.overallWellbeing))%"
            ]
            if !mh.tags.isEmpty { mentalLines.append("Tags: \(mh.tags.joined(separator: ", "))") }
            if !mh.journalEntry.isEmpty {
                let snippet = String(mh.journalEntry.prefix(100))
                mentalLines.append("Journal snippet: \"\(snippet)\"")
            }
            sections.append(mentalLines.joined(separator: "\n"))
        }

        // 7-DAY RECOVERY TREND
        if recentCheckIns.count >= 2 {
            let trendEntries = recentCheckIns.map { "\(dateFormatter.string(from: $0.date)): \(Int($0.overallScore))%" }
            let scores = recentCheckIns.map { Int($0.overallScore) }
            let avg = scores.reduce(0, +) / scores.count
            if let first = scores.first, let last = scores.last {
                let change = last - first
                let trendLabel = change > 0 ? "Improving (+\(change)%)" : change < 0 ? "Declining (\(change)%)" : "Stable"
                sections.append("""
                7-DAY RECOVERY TREND:
                \(trendEntries.joined(separator: " | "))
                Average: \(avg)%, Trend: \(trendLabel)
                """)
            }
        }

        // PERSISTENT SORENESS (past 7 days)
        let recentSoreness = allSoreness.filter { $0.date >= sevenDaysAgo }
        if !recentSoreness.isEmpty {
            let totalDays = recentSoreness.count
            var persistentParts: [String] = []
            for region in BodyRegion.allCases {
                let soreDays = recentSoreness.filter { $0.value(for: region) >= 2 }.count
                if soreDays >= 2 {
                    persistentParts.append("\(region.displayName): sore \(soreDays) of \(totalDays) days")
                }
            }
            if !persistentParts.isEmpty {
                sections.append("PERSISTENT SORENESS (past 7 days):\n\(persistentParts.joined(separator: "\n"))")
            }
        }

        // RECENT AI INSIGHTS
        let recentInsights = checkIns
            .filter { $0.date >= sevenDaysAgo && !$0.aiInsight.isEmpty }
            .sorted { $0.date > $1.date }
            .prefix(3)
        if !recentInsights.isEmpty {
            let insightLines = recentInsights.map { "- \(dateFormatter.string(from: $0.date)): \"\(String($0.aiInsight.prefix(100)))\"" }
            sections.append("RECENT AI INSIGHTS:\n\(insightLines.joined(separator: "\n"))")
        }

        return sections.joined(separator: "\n\n")
    }
}
