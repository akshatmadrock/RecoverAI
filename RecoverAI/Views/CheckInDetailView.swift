import SwiftUI
import SwiftData

struct CheckInDetailView: View {
    let checkIn: CheckIn

    private var sortedMessages: [Message] {
        checkIn.messages.sorted { $0.timestamp < $1.timestamp }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Recovery badge
                RecoveryBadge(status: checkIn.recoveryStatus, score: checkIn.overallScore)
                    .padding(.top)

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

                // Conversation
                if !sortedMessages.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("Conversation", systemImage: "bubble.left.and.text.bubble.right")
                            .font(.headline)
                            .padding(.horizontal)

                        ForEach(sortedMessages) { message in
                            ChatBubble(message: message)
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.bottom, 20)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(checkIn.date.formatted(date: .abbreviated, time: .omitted))
        .navigationBarTitleDisplayMode(.inline)
    }
}
