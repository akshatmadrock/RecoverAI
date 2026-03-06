import SwiftUI
import SwiftData

struct HomeView: View {
    @Query(sort: \CheckIn.date, order: .reverse) private var checkIns: [CheckIn]
    @Query private var profiles: [UserProfile]

    private var todayCheckIn: CheckIn? {
        checkIns.first { Calendar.current.isDateInToday($0.date) }
    }

    private var profile: UserProfile? {
        profiles.first
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Gradient greeting header
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Hey, \(profile?.name ?? "Athlete")!")
                                .font(.title.bold())
                            Text(greetingSubtitle)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        LinearGradient(
                            colors: [Color.accentColor.opacity(0.08), Color.teal.opacity(0.04)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal)

                    // Recovery Badge
                    if let checkIn = todayCheckIn {
                        RecoveryBadge(status: checkIn.recoveryStatus, score: checkIn.overallScore)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .gradientCard(color: .green)
                            .padding(.horizontal)
                    } else {
                        VStack(spacing: 12) {
                            Image(systemName: "bubble.left.and.text.bubble.right.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(.accent)

                            Text("No check-in yet today")
                                .font(.headline)

                            Text("Head to the Check In tab to start your daily recovery conversation.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(24)
                        .frame(maxWidth: .infinity)
                        .gradientCard()
                        .padding(.horizontal)
                    }

                    // Today's Metrics
                    if let checkIn = todayCheckIn {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Today's Metrics")
                                .font(.headline)
                                .padding(.horizontal)

                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                                MetricCard(title: "Sleep", value: "\(checkIn.sleepQuality)/10", icon: "moon.fill", color: .indigo)
                                MetricCard(title: "Energy", value: "\(checkIn.energy)/10", icon: "bolt.fill", color: .orange)
                                MetricCard(title: "Soreness", value: "\(checkIn.soreness)/10", icon: "figure.run", color: .red)
                                MetricCard(title: "Mood", value: "\(checkIn.mood)/10", icon: "face.smiling.fill", color: .green)
                            }
                            .padding(.horizontal)
                        }
                    }

                    // AI Insight card
                    if let insight = todayCheckIn?.aiInsight, !insight.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "sparkles")
                                    .foregroundStyle(.indigo)
                                Text("AI Insight")
                                    .font(.headline)
                            }

                            Text(insight)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .gradientCard(color: .indigo)
                        .padding(.horizontal)
                    }

                    Spacer(minLength: 20)
                }
                .padding(.top)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("RecoverAI")
        }
    }

    private var greetingSubtitle: String {
        let hour = Calendar.current.component(.hour, from: .now)
        switch hour {
        case 5..<12: return "Good morning! Ready to check in?"
        case 12..<17: return "Good afternoon! How's recovery going?"
        case 17..<21: return "Good evening! Let's wind down."
        default: return "Rest well tonight!"
        }
    }
}
