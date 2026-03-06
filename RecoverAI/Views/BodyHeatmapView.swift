import SwiftUI
import SwiftData

struct BodyHeatmapView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \BodyRegionSoreness.date, order: .reverse) private var allSoreness: [BodyRegionSoreness]
    @State private var selectedRegion: BodyRegion?
    @State private var showingFront = true

    private var todaySoreness: BodyRegionSoreness {
        if let existing = allSoreness.first(where: { Calendar.current.isDateInToday($0.date) }) {
            return existing
        }
        let newEntry = BodyRegionSoreness()
        modelContext.insert(newEntry)
        return newEntry
    }

    private var hasSorenessData: Bool {
        allSoreness.contains { entry in
            BodyRegion.allCases.contains { entry.value(for: $0) > 0 }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                if !hasSorenessData {
                    VStack(spacing: 12) {
                        Image(systemName: "figure.stand")
                            .font(.system(size: 40))
                            .foregroundStyle(.secondary)
                        Text("No soreness data yet")
                            .font(.headline)
                        Text("Tap a body region to log soreness, or complete a check-in")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.vertical, 8)
                }

                Text("Tap a body region to set soreness")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                // Front / Back toggle
                Picker("Side", selection: $showingFront) {
                    Text("Front").tag(true)
                    Text("Back").tag(false)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 40)

                BodyOutlineView(
                    soreness: todaySoreness,
                    side: showingFront ? .front : .back
                ) { region in
                    selectedRegion = region
                }
                .frame(maxWidth: 280, maxHeight: 500)
                .frame(maxWidth: .infinity)
                .animation(.easeInOut(duration: 0.3), value: showingFront)

                // Legend
                HStack(spacing: 16) {
                    legendItem(color: .green.opacity(0.4), label: "None")
                    legendItem(color: .yellow.opacity(0.6), label: "Mild")
                    legendItem(color: .orange.opacity(0.7), label: "Moderate")
                    legendItem(color: .red.opacity(0.8), label: "Severe")
                }
                .padding(.bottom)
            }
            .padding()
            .navigationTitle("Body Map")
            .sheet(item: $selectedRegion) { region in
                RegionSorenessPickerView(region: region, soreness: todaySoreness)
                    .presentationDetents([.height(250)])
            }
        }
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
            Text(label)
                .font(.caption)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(color.opacity(0.12))
        .clipShape(Capsule())
    }
}
