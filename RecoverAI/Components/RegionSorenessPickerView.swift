import SwiftUI

struct RegionSorenessPickerView: View {
    let region: BodyRegion
    @Bindable var soreness: BodyRegionSoreness
    @Environment(\.dismiss) private var dismiss

    private let levels: [(Int, String, Color)] = [
        (0, "None", .green),
        (1, "Mild", .yellow),
        (2, "Moderate", .orange),
        (3, "Severe", .red)
    ]

    var body: some View {
        VStack(spacing: 20) {
            Text(region.displayName)
                .font(.title3.bold())

            Text("How sore is this area?")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 16) {
                ForEach(levels, id: \.0) { level, label, color in
                    Button {
                        soreness.setValue(level, for: region)
                        dismiss()
                    } label: {
                        VStack(spacing: 6) {
                            Circle()
                                .fill(color)
                                .frame(width: 48, height: 48)
                                .overlay(
                                    Circle()
                                        .stroke(Color.primary.opacity(soreness.value(for: region) == level ? 0.8 : 0), lineWidth: 3)
                                )

                            Text(label)
                                .font(.caption)
                                .foregroundStyle(.primary)
                        }
                    }
                }
            }
        }
        .padding(24)
    }
}
