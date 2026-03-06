import SwiftUI
import SwiftData

struct CycleTrackingView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    @StateObject private var healthKit = HealthKitService.shared

    @State private var periodStartDate: Date = .now
    @State private var cycleLength: Int = 28
    @State private var periodLength: Int = 5
    @State private var currentDay: Int = 1
    @State private var flowLevel: String = "Medium"
    @State private var symptoms: Set<String> = []
    @State private var showingLogSheet = false
    @State private var healthSynced = false

    private let flowLevels = ["Light", "Medium", "Heavy"]
    private let commonSymptoms = [
        "Cramps", "Headache", "Bloating", "Fatigue",
        "Back Pain", "Mood Changes", "Breast Tenderness", "Nausea"
    ]

    private var cyclePhase: (name: String, color: Color, description: String) {
        let day = currentDay
        if day <= periodLength {
            return ("Menstrual", .red, "Focus on gentle movement and rest. Your body is working hard.")
        } else if day <= 13 {
            return ("Follicular", .green, "Energy is rising — great time for higher intensity training.")
        } else if day <= 16 {
            return ("Ovulation", .orange, "Peak energy and strength. Be mindful of joint laxity.")
        } else {
            return ("Luteal", .yellow, "Energy may dip. Prioritize recovery and moderate intensity.")
        }
    }

    var body: some View {
        NavigationStack {
            List {
                // Current phase overview
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Circle()
                                .fill(cyclePhase.color)
                                .frame(width: 12, height: 12)
                            Text(cyclePhase.name + " Phase")
                                .font(.title3.bold())
                            Spacer()
                            Text("Day \(currentDay)")
                                .font(.headline)
                                .foregroundStyle(.secondary)
                        }

                        Text(cyclePhase.description)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        // Cycle progress bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color(.systemGray5))
                                    .frame(height: 8)
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(
                                        LinearGradient(
                                            colors: [cyclePhase.color, cyclePhase.color.opacity(0.6)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: geo.size.width * CGFloat(currentDay) / CGFloat(cycleLength), height: 8)
                            }
                        }
                        .frame(height: 8)
                    }
                    .padding(.vertical, 4)
                }

                // Apple Health sync
                Section("Apple Health") {
                    if healthKit.isAvailable {
                        Button {
                            Task {
                                let authorized = await healthKit.requestAuthorization()
                                if authorized {
                                    await healthKit.fetchLatestCycleData()
                                    // Populate state from HealthKit
                                    currentDay = healthKit.currentCycleDay
                                    cycleLength = healthKit.estimatedCycleLength
                                    healthSynced = true
                                }
                            }
                        } label: {
                            HStack {
                                Image(systemName: "heart.fill")
                                    .foregroundStyle(.pink)
                                Text("Sync with Apple Health")
                                Spacer()
                                if healthKit.isSyncing {
                                    ProgressView()
                                } else if healthSynced {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                }
                            }
                        }
                        .disabled(healthKit.isSyncing)

                        if healthSynced, let startDate = healthKit.cycleStartDate {
                            LabeledContent("Last Period") {
                                Text(startDate, style: .date)
                            }
                            LabeledContent("Estimated Cycle") {
                                Text("\(healthKit.estimatedCycleLength) days")
                            }
                        }
                    } else {
                        Label("HealthKit not available on this device", systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.secondary)
                    }
                }

                // Cycle day stepper
                Section("Cycle Info") {
                    Stepper("Current Day: \(currentDay)", value: $currentDay, in: 1...cycleLength)
                    Stepper("Cycle Length: \(cycleLength) days", value: $cycleLength, in: 21...45)
                    Stepper("Period Length: \(periodLength) days", value: $periodLength, in: 2...10)
                }

                // Recovery recommendations
                Section("Recovery Tips") {
                    ForEach(recoveryTips, id: \.self) { tip in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "leaf.fill")
                                .foregroundStyle(.green)
                                .font(.caption)
                                .padding(.top, 2)
                            Text(tip)
                                .font(.subheadline)
                        }
                    }
                }

                // Log symptoms
                Section("Today's Log") {
                    Button {
                        showingLogSheet = true
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .foregroundStyle(.accent)
                            Text("Log Symptoms")
                        }
                    }

                    if !symptoms.isEmpty {
                        FlowLayout(spacing: 6) {
                            ForEach(Array(symptoms).sorted(), id: \.self) { symptom in
                                Text(symptom)
                                    .font(.caption)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Color.accentColor.opacity(0.15))
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Cycle Tracking")
            .sheet(isPresented: $showingLogSheet) {
                NavigationStack {
                    Form {
                        Section("Flow Level") {
                            Picker("Flow", selection: $flowLevel) {
                                ForEach(flowLevels, id: \.self) { level in
                                    Text(level).tag(level)
                                }
                            }
                            .pickerStyle(.segmented)
                        }

                        Section("Symptoms") {
                            FlowLayout(spacing: 8) {
                                ForEach(commonSymptoms, id: \.self) { symptom in
                                    Button {
                                        if symptoms.contains(symptom) {
                                            symptoms.remove(symptom)
                                        } else {
                                            symptoms.insert(symptom)
                                        }
                                    } label: {
                                        HStack(spacing: 4) {
                                            Text(symptom)
                                                .font(.subheadline)
                                            if symptoms.contains(symptom) {
                                                Image(systemName: "checkmark")
                                                    .font(.caption2.bold())
                                            }
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(symptoms.contains(symptom) ? Color.accentColor : Color(.systemGray5))
                                        .foregroundStyle(symptoms.contains(symptom) ? .white : .primary)
                                        .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                    }
                    .navigationTitle("Log Symptoms")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") {
                                showingLogSheet = false
                            }
                        }
                    }
                }
                .presentationDetents([.medium])
            }
        }
    }

    private var recoveryTips: [String] {
        switch cyclePhase.name {
        case "Menstrual":
            return [
                "Prioritize sleep — aim for 8+ hours",
                "Gentle yoga or walking over intense workouts",
                "Stay hydrated and increase iron-rich foods",
                "Use heat therapy for cramp relief"
            ]
        case "Follicular":
            return [
                "Great time to increase training intensity",
                "Try new exercises — coordination peaks now",
                "Focus on strength and power training",
                "Recovery between sessions is faster"
            ]
        case "Ovulation":
            return [
                "Peak performance window — push hard if you feel good",
                "Be extra careful with warm-ups (joint laxity increases)",
                "Good time for testing PRs or competition",
                "Stay on top of hydration"
            ]
        default: // Luteal
            return [
                "Reduce training volume if energy dips",
                "Focus on steady-state cardio and mobility",
                "Increase complex carbs and magnesium intake",
                "Extra recovery time between sessions"
            ]
        }
    }
}
