import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var currentStep = 0
    @State private var name = ""
    @State private var selectedAthleteTypes: Set<String> = []
    @State private var selectedGoals: Set<String> = []
    @State private var age: Double = 25
    @State private var heightValue: Double = 170
    @State private var weightValue: Double = 70
    @State private var preferMetric: Bool = true
    @State private var tracksMenstrualCycle: Bool = false

    private let athleteTypes = [
        "Running", "Cycling", "Swimming", "CrossFit",
        "Weightlifting", "Powerlifting", "Team Sports",
        "Martial Arts", "Yoga & Pilates", "Calisthenics",
        "Other"
    ]

    private let goalOptions = [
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

    var body: some View {
        VStack(spacing: 0) {
            // Progress indicator
            HStack(spacing: 8) {
                ForEach(0..<4) { step in
                    Capsule()
                        .fill(step <= currentStep ? Color.accentColor : Color(.systemGray4))
                        .frame(height: 4)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)

            TabView(selection: $currentStep) {
                // Step 1: Welcome & Name
                VStack(spacing: 24) {
                    Spacer()
                    Image(systemName: "heart.text.clipboard.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(.accent)

                    Text("Welcome to RecoverAI")
                        .font(.largeTitle.bold())

                    Text("Your AI-powered recovery companion")
                        .font(.title3)
                        .foregroundStyle(.secondary)

                    VStack(spacing: 8) {
                        Text("What should we call you?")
                            .font(.headline)
                            .foregroundStyle(.secondary)

                        TextField("Your name", text: $name)
                            .textFieldStyle(.roundedBorder)
                            .padding(.horizontal, 40)
                            .font(.title3)
                    }

                    Spacer()
                    nextButton(enabled: !name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .tag(0)

                // Step 2: Athlete Types (multi-select)
                ScrollView {
                    VStack(spacing: 24) {
                        Spacer().frame(height: 20)
                        Text("What do you train?")
                            .font(.title2.bold())

                        Text("Select all that apply")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            ForEach(athleteTypes, id: \.self) { type in
                                Button {
                                    if selectedAthleteTypes.contains(type) {
                                        selectedAthleteTypes.remove(type)
                                    } else {
                                        selectedAthleteTypes.insert(type)
                                    }
                                } label: {
                                    HStack {
                                        Text(type)
                                        if selectedAthleteTypes.contains(type) {
                                            Image(systemName: "checkmark")
                                                .font(.caption.bold())
                                        }
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(selectedAthleteTypes.contains(type) ? Color.accentColor : Color(.systemGray5))
                                    .foregroundStyle(selectedAthleteTypes.contains(type) ? .white : .primary)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                            }
                        }
                        .padding(.horizontal, 24)

                        nextButton(enabled: !selectedAthleteTypes.isEmpty)
                    }
                }
                .tag(1)

                // Step 3: Body Info (sliders)
                ScrollView {
                    VStack(spacing: 28) {
                        Spacer().frame(height: 20)
                        Text("A bit about you")
                            .font(.title2.bold())

                        Text("This helps personalize your recovery plan")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        // Unit toggle
                        HStack {
                            Text("Units")
                                .font(.headline)
                            Spacer()
                            Picker("Units", selection: $preferMetric) {
                                Text("Metric").tag(true)
                                Text("Imperial").tag(false)
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 180)
                        }
                        .padding(.horizontal, 32)

                        // Age slider
                        VStack(spacing: 8) {
                            HStack {
                                Text("Age")
                                    .font(.headline)
                                Spacer()
                                Text("\(Int(age))")
                                    .font(.title3.bold())
                                    .foregroundStyle(.accent)
                            }
                            Slider(value: $age, in: 13...80, step: 1)
                                .tint(.accentColor)
                        }
                        .padding(.horizontal, 32)

                        // Height slider
                        VStack(spacing: 8) {
                            HStack {
                                Text("Height")
                                    .font(.headline)
                                Spacer()
                                Text(heightDisplayString)
                                    .font(.title3.bold())
                                    .foregroundStyle(.accent)
                            }
                            Slider(value: $heightValue,
                                   in: preferMetric ? 120...230 : 48...90,
                                   step: 1)
                                .tint(.accentColor)
                        }
                        .padding(.horizontal, 32)
                        .onChange(of: preferMetric) { _, newMetric in
                            if newMetric {
                                // was imperial (inches), convert to cm
                                heightValue = min(max(heightValue * 2.54, 120), 230)
                                weightValue = min(max(weightValue / 2.20462, 30), 200)
                            } else {
                                // was metric (cm), convert to inches
                                heightValue = min(max(heightValue / 2.54, 48), 90)
                                weightValue = min(max(weightValue * 2.20462, 66), 440)
                            }
                        }

                        // Weight slider
                        VStack(spacing: 8) {
                            HStack {
                                Text("Weight")
                                    .font(.headline)
                                Spacer()
                                Text(weightDisplayString)
                                    .font(.title3.bold())
                                    .foregroundStyle(.accent)
                            }
                            Slider(value: $weightValue,
                                   in: preferMetric ? 30...200 : 66...440,
                                   step: 1)
                                .tint(.accentColor)
                        }
                        .padding(.horizontal, 32)

                        // Menstrual cycle tracking toggle
                        VStack(spacing: 8) {
                            Toggle(isOn: $tracksMenstrualCycle) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Track Menstrual Cycle")
                                        .font(.headline)
                                    Text("Get recovery insights tailored to your cycle")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .tint(.accentColor)
                        }
                        .padding(.horizontal, 32)

                        nextButton(enabled: true)
                    }
                }
                .tag(2)

                // Step 4: Goals (preset options)
                ScrollView {
                    VStack(spacing: 24) {
                        Spacer().frame(height: 20)
                        Text("What are your goals?")
                            .font(.title2.bold())

                        Text("Pick everything that matters to you")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            ForEach(goalOptions, id: \.self) { goal in
                                Button {
                                    if selectedGoals.contains(goal) {
                                        selectedGoals.remove(goal)
                                    } else {
                                        selectedGoals.insert(goal)
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        Text(goal)
                                            .font(.subheadline)
                                            .multilineTextAlignment(.leading)
                                        Spacer(minLength: 0)
                                        if selectedGoals.contains(goal) {
                                            Image(systemName: "checkmark")
                                                .font(.caption.bold())
                                        }
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 12)
                                    .frame(maxWidth: .infinity, minHeight: 48)
                                    .background(selectedGoals.contains(goal) ? Color.accentColor : Color(.systemGray5))
                                    .foregroundStyle(selectedGoals.contains(goal) ? .white : .primary)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                            }
                        }
                        .padding(.horizontal, 24)

                        Button {
                            completeOnboarding()
                        } label: {
                            Text("Get Started")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(!selectedGoals.isEmpty ? Color.accentColor : Color.gray)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .disabled(selectedGoals.isEmpty)
                        .padding(.horizontal, 24)
                        .padding(.bottom, 32)
                    }
                }
                .tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut, value: currentStep)
        }
    }

    private var heightDisplayString: String {
        if preferMetric {
            return "\(Int(heightValue)) cm"
        } else {
            let feet = Int(heightValue) / 12
            let inches = Int(heightValue) % 12
            return "\(feet)' \(inches)\""
        }
    }

    private var weightDisplayString: String {
        if preferMetric {
            return "\(Int(weightValue)) kg"
        } else {
            return "\(Int(weightValue)) lbs"
        }
    }

    @ViewBuilder
    private func nextButton(enabled: Bool) -> some View {
        Button {
            withAnimation {
                currentStep += 1
            }
        } label: {
            Text("Continue")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(enabled ? Color.accentColor : Color.gray)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .disabled(!enabled)
        .padding(.horizontal, 24)
        .padding(.bottom, 32)
    }

    private func completeOnboarding() {
        let heightCm: Double = preferMetric ? heightValue : heightValue * 2.54
        let weightKg: Double = preferMetric ? weightValue : weightValue / 2.20462

        let profile = UserProfile(
            name: name.trimmingCharacters(in: .whitespaces),
            athleteTypes: Array(selectedAthleteTypes),
            goalsList: Array(selectedGoals),
            age: Int(age),
            height: heightCm,
            weight: weightKg,
            preferMetric: preferMetric,
            tracksMenstrualCycle: tracksMenstrualCycle,
            hasCompletedOnboarding: true
        )
        modelContext.insert(profile)
        try? modelContext.save()
        // Also persist in UserDefaults as backup (SwiftData can lose data on schema migration)
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
    }
}
