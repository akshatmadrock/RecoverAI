import SwiftUI

struct CheckInSummaryView: View {
    let checkIn: CheckIn
    var onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Header
                    VStack(spacing: 8) {
                        Text("Check-In Complete!")
                            .font(.title2.bold())
                        Text(checkIn.date, style: .date)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top)

                    // Recovery badge
                    RecoveryBadge(status: checkIn.recoveryStatus, score: checkIn.overallScore)

                    // Metrics grid
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        MetricCard(title: "Sleep", value: "\(checkIn.sleepQuality)/10", icon: "bed.double.fill", color: .indigo)
                        MetricCard(title: "Energy", value: "\(checkIn.energy)/10", icon: "bolt.fill", color: .orange)
                        MetricCard(title: "Soreness", value: "\(checkIn.soreness)/10", icon: "figure.walk", color: .red)
                        MetricCard(title: "Mood", value: "\(checkIn.mood)/10", icon: "face.smiling.fill", color: .mint)
                        MetricCard(title: "Stress", value: "\(checkIn.stressLevel)/10", icon: "brain.head.profile.fill", color: .purple)
                    }
                    .padding(.horizontal)

                    // AI Insight
                    if !checkIn.aiInsight.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("AI Insight", systemImage: "sparkles")
                                .font(.headline)
                            Text(checkIn.aiInsight)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(Color(.systemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal)
                    }

                    Button {
                        onDismiss()
                    } label: {
                        Text("Done")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.accentColor)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 20)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Summary")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
