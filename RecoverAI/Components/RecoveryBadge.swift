import SwiftUI

struct RecoveryBadge: View {
    let status: RecoveryStatus
    let score: Double

    var badgeColor: Color {
        switch status {
        case .good: return .green
        case .moderate: return .yellow
        case .poor: return .red
        }
    }

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                // Glow circle
                Circle()
                    .fill(badgeColor.opacity(0.12))
                    .frame(width: 96, height: 96)

                // Background ring
                Circle()
                    .stroke(badgeColor.opacity(0.2), lineWidth: 8)
                    .frame(width: 80, height: 80)

                // Progress ring with angular gradient
                Circle()
                    .trim(from: 0, to: score / 100)
                    .stroke(
                        AngularGradient(
                            colors: [badgeColor.opacity(0.6), badgeColor],
                            center: .center,
                            startAngle: .degrees(-90),
                            endAngle: .degrees(-90 + 360 * score / 100)
                        ),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: 80, height: 80)
                    .rotationEffect(.degrees(-90))

                Text("\(Int(score))")
                    .font(.title2.bold())
            }

            Text(status.label)
                .font(.caption.bold())
                .foregroundStyle(badgeColor)
        }
    }
}
