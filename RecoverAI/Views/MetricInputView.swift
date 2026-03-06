import SwiftUI

struct MetricInputView: View {
    @Bindable var checkIn: CheckIn
    var onSave: () -> Void

    private var liveScore: Double {
        let raw = Double(checkIn.sleepQuality + (11 - checkIn.soreness) + checkIn.energy + checkIn.mood + (11 - checkIn.stressLevel)) / 50.0 * 100.0
        return min(max(raw, 0), 100)
    }

    private var liveStatus: RecoveryStatus {
        switch liveScore {
        case 70...100: return .good
        case 40..<70: return .moderate
        default: return .poor
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Live recovery score preview
                    RecoveryBadge(status: liveStatus, score: liveScore)
                        .padding(.top, 8)
                        .animation(.easeInOut, value: liveScore)

                    Text("Rate how you're feeling today")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    VStack(spacing: 20) {
                        metricSlider(title: "Sleep Quality", icon: "bed.double.fill", color: .indigo, value: $checkIn.sleepQuality)
                        metricSlider(title: "Energy", icon: "bolt.fill", color: .orange, value: $checkIn.energy)
                        metricSlider(title: "Soreness", icon: "figure.walk", color: .red, value: $checkIn.soreness)
                        metricSlider(title: "Mood", icon: "face.smiling.fill", color: .mint, value: $checkIn.mood)
                        metricSlider(title: "Stress", icon: "brain.head.profile.fill", color: .purple, value: $checkIn.stressLevel)
                    }
                    .padding(.horizontal)

                    Button {
                        onSave()
                    } label: {
                        Text("Save Metrics")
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
            .navigationTitle("Rate Your Recovery")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func metricSlider(title: String, icon: String, color: Color, value: Binding<Int>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Text(title)
                    .font(.subheadline.bold())
                Spacer()
                Text("\(value.wrappedValue)/10")
                    .font(.subheadline.bold())
                    .foregroundStyle(color)
                    .frame(width: 40, alignment: .trailing)
            }
            Slider(value: Binding(
                get: { Double(value.wrappedValue) },
                set: { value.wrappedValue = Int($0.rounded()) }
            ), in: 1...10, step: 1)
            .tint(color)
        }
        .padding()
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
