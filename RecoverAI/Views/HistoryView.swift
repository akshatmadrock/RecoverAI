import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query(sort: \CheckIn.date, order: .reverse) private var checkIns: [CheckIn]

    var body: some View {
        NavigationStack {
            if checkIns.isEmpty {
                ContentUnavailableView(
                    "No Check-Ins Yet",
                    systemImage: "clock",
                    description: Text("Your check-in history will appear here.")
                )
            } else {
                List(checkIns) { checkIn in
                    NavigationLink(destination: CheckInDetailView(checkIn: checkIn)) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(checkIn.date, style: .date)
                                    .font(.headline)
                                Text("\(checkIn.messages.count) messages")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Text(checkIn.recoveryStatus.emoji)
                            Text("\(Int(checkIn.overallScore))%")
                                .font(.subheadline.bold())
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("History")
    }
}
