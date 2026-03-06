import SwiftUI
import SwiftData

enum UnitConversion {
    static func cmToFeetInches(_ cm: Double) -> (feet: Int, inches: Int) {
        let totalInches = cm / 2.54
        let feet = Int(totalInches) / 12
        let inches = Int(totalInches.rounded()) % 12
        return (feet, inches)
    }

    static func feetInchesToCm(feet: Int, inches: Int) -> Double {
        Double(feet * 12 + inches) * 2.54
    }

    static func kgToLbs(_ kg: Double) -> Double {
        kg * 2.20462
    }

    static func lbsToKg(_ lbs: Double) -> Double {
        lbs / 2.20462
    }

    static func heightString(cm: Double, metric: Bool) -> String {
        if metric {
            return "\(Int(cm)) cm"
        } else {
            let (ft, inc) = cmToFeetInches(cm)
            return "\(ft)'\(inc)\""
        }
    }

    static func weightString(kg: Double, metric: Bool) -> String {
        if metric {
            return "\(Int(kg)) kg"
        } else {
            return "\(Int(kgToLbs(kg))) lbs"
        }
    }
}

struct ProfileView: View {
    @Query private var profiles: [UserProfile]
    @State private var showingEditSheet = false

    private let allAthleteTypes = [
        "Running", "Cycling", "Swimming", "CrossFit",
        "Weightlifting", "Powerlifting", "Team Sports",
        "Martial Arts", "Yoga & Pilates", "Calisthenics",
        "Other"
    ]

    private let allGoalOptions = [
        "Reduce Soreness",
        "Improve Sleep Quality",
        "Build Muscle & Recover",
        "Prevent Injuries",
        "Manage Stress",
        "Improve Flexibility",
        "Optimize Performance",
        "Cycle & Period Recovery",
        "Mental Wellness",
        "Return from Injury",
    ]

    private var profile: UserProfile? {
        profiles.first
    }

    var body: some View {
        NavigationStack {
            if let profile {
                List {
                    // Initials avatar
                    Section {
                        HStack {
                            Spacer()
                            ZStack {
                                Circle()
                                    .fill(AppTheme.accentGradient)
                                    .frame(width: 72, height: 72)
                                Text(String(profile.name.prefix(2)).uppercased())
                                    .font(.title.bold())
                                    .foregroundStyle(.white)
                            }
                            Spacer()
                        }
                        .listRowBackground(Color.clear)
                    }

                    Section("Athlete Info") {
                        LabeledContent("Name", value: profile.name)
                        if !profile.athleteTypes.isEmpty {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Sports")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                FlowLayout(spacing: 6) {
                                    ForEach(profile.athleteTypes, id: \.self) { type in
                                        Text(type)
                                            .font(.caption)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 4)
                                            .background(Color.accentColor.opacity(0.15))
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                        if profile.age > 0 {
                            LabeledContent("Age", value: "\(profile.age)")
                        }
                        if profile.height > 0 {
                            LabeledContent("Height", value: UnitConversion.heightString(cm: profile.height, metric: profile.preferMetric))
                        }
                        if profile.weight > 0 {
                            LabeledContent("Weight", value: UnitConversion.weightString(kg: profile.weight, metric: profile.preferMetric))
                        }
                        LabeledContent("Units", value: profile.preferMetric ? "Metric" : "Imperial")
                        LabeledContent("Member Since") {
                            Text(profile.createdAt, style: .date)
                        }
                    }

                    Section("Goals") {
                        if profile.goalsList.isEmpty {
                            Text("No goals set")
                                .foregroundStyle(.secondary)
                        } else {
                            FlowLayout(spacing: 8) {
                                ForEach(profile.goalsList, id: \.self) { goal in
                                    Text(goal)
                                        .font(.subheadline)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(
                                            LinearGradient(
                                                colors: [Color.accentColor.opacity(0.15), Color.teal.opacity(0.08)],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .clipShape(Capsule())
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    Section("Tracking") {
                        LabeledContent("Menstrual Cycle") {
                            Text(profile.tracksMenstrualCycle ? "Enabled" : "Off")
                                .foregroundStyle(profile.tracksMenstrualCycle ? .green : .secondary)
                        }
                    }

                    Section("API Status") {
                        LabeledContent("Mode") {
                            Text(AIService.shared.isUsingMockResponses ? "Mock Responses" : "Live AI")
                                .foregroundStyle(AIService.shared.isUsingMockResponses ? .orange : .green)
                        }
                    }

                    Section("Settings") {
                        LabeledContent("App Version", value: "1.0.0")
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Edit") {
                            showingEditSheet = true
                        }
                    }
                }
                .sheet(isPresented: $showingEditSheet) {
                    ProfileEditSheet(
                        profile: profile,
                        allAthleteTypes: allAthleteTypes,
                        allGoalOptions: allGoalOptions
                    )
                }
            } else {
                ContentUnavailableView(
                    "No Profile",
                    systemImage: "person.fill",
                    description: Text("Complete onboarding to set up your profile.")
                )
            }
        }
        .navigationTitle("Profile")
    }
}

struct ProfileEditSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var profile: UserProfile
    let allAthleteTypes: [String]
    let allGoalOptions: [String]

    @State private var editedName: String = ""
    @State private var editedAthleteTypes: Set<String> = []
    @State private var editedGoals: Set<String> = []
    @State private var editedAge: Int = 0
    @State private var editedHeightCm: Double = 0
    @State private var editedWeightKg: Double = 0
    @State private var editedPreferMetric: Bool = true
    @State private var editedTracksCycle: Bool = false

    @State private var heightText: String = ""
    @State private var weightText: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Your name", text: $editedName)
                }

                Section("Sports") {
                    FlowLayout(spacing: 8) {
                        ForEach(allAthleteTypes, id: \.self) { type in
                            Button {
                                if editedAthleteTypes.contains(type) {
                                    editedAthleteTypes.remove(type)
                                } else {
                                    editedAthleteTypes.insert(type)
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(type)
                                        .font(.subheadline)
                                    if editedAthleteTypes.contains(type) {
                                        Image(systemName: "checkmark")
                                            .font(.caption2.bold())
                                    }
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(editedAthleteTypes.contains(type) ? Color.accentColor : Color(.systemGray5))
                                .foregroundStyle(editedAthleteTypes.contains(type) ? .white : .primary)
                                .clipShape(Capsule())
                            }
                        }
                    }
                }

                Section("Body Info") {
                    Stepper("Age: \(editedAge)", value: $editedAge, in: 0...120)

                    Toggle("Metric Units", isOn: $editedPreferMetric)
                        .onChange(of: editedPreferMetric) { _, newValue in
                            updateDisplayUnits(metric: newValue)
                        }

                    HStack {
                        Text(editedPreferMetric ? "Height (cm)" : "Height (in)")
                        Spacer()
                        TextField("0", text: $heightText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                    }

                    HStack {
                        Text(editedPreferMetric ? "Weight (kg)" : "Weight (lbs)")
                        Spacer()
                        TextField("0", text: $weightText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                    }

                    Toggle(isOn: $editedTracksCycle) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Track Menstrual Cycle")
                            Text("Adds a Cycle tab with phase-based recovery tips")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("Recovery Goals") {
                    FlowLayout(spacing: 8) {
                        ForEach(allGoalOptions, id: \.self) { goal in
                            Button {
                                if editedGoals.contains(goal) {
                                    editedGoals.remove(goal)
                                } else {
                                    editedGoals.insert(goal)
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(goal)
                                        .font(.subheadline)
                                    if editedGoals.contains(goal) {
                                        Image(systemName: "checkmark")
                                            .font(.caption2.bold())
                                    }
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(editedGoals.contains(goal) ? Color.accentColor : Color(.systemGray5))
                                .foregroundStyle(editedGoals.contains(goal) ? .white : .primary)
                                .clipShape(Capsule())
                            }
                        }
                    }
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveProfile()
                        dismiss()
                    }
                    .disabled(editedName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                editedName = profile.name
                editedAthleteTypes = Set(profile.athleteTypes)
                editedGoals = Set(profile.goalsList)
                editedAge = profile.age
                editedHeightCm = profile.height
                editedWeightKg = profile.weight
                editedPreferMetric = profile.preferMetric
                editedTracksCycle = profile.tracksMenstrualCycle
                updateDisplayUnits(metric: editedPreferMetric)
            }
        }
    }

    private func updateDisplayUnits(metric: Bool) {
        if metric {
            heightText = editedHeightCm > 0 ? "\(Int(editedHeightCm))" : ""
            weightText = editedWeightKg > 0 ? "\(Int(editedWeightKg))" : ""
        } else {
            let totalInches = editedHeightCm / 2.54
            heightText = totalInches > 0 ? "\(Int(totalInches.rounded()))" : ""
            let lbs = UnitConversion.kgToLbs(editedWeightKg)
            weightText = lbs > 0 ? "\(Int(lbs.rounded()))" : ""
        }
    }

    private func saveProfile() {
        profile.name = editedName.trimmingCharacters(in: .whitespaces)
        profile.athleteTypes = Array(editedAthleteTypes)
        profile.goalsList = Array(editedGoals)
        profile.age = editedAge
        profile.preferMetric = editedPreferMetric
        profile.tracksMenstrualCycle = editedTracksCycle

        if editedPreferMetric {
            profile.height = Double(heightText) ?? 0
            profile.weight = Double(weightText) ?? 0
        } else {
            let inches = Double(heightText) ?? 0
            profile.height = inches * 2.54
            profile.weight = UnitConversion.lbsToKg(Double(weightText) ?? 0)
        }
    }
}
