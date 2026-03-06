import SwiftUI
import SwiftData

struct CheckInView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CheckIn.date, order: .reverse) private var checkIns: [CheckIn]
    @State private var activeCheckIn: CheckIn?

    private var todayCheckIn: CheckIn? {
        checkIns.first { Calendar.current.isDateInToday($0.date) }
    }

    private var pastCheckIns: [CheckIn] {
        checkIns.filter { !Calendar.current.isDateInToday($0.date) }
    }

    var body: some View {
        NavigationStack {
            List {
                // Start / Continue button
                Section {
                    Button {
                        if let existing = todayCheckIn {
                            activeCheckIn = existing
                        } else {
                            let newCheckIn = CheckIn()
                            modelContext.insert(newCheckIn)
                            activeCheckIn = newCheckIn
                        }
                    } label: {
                        HStack {
                            Image(systemName: todayCheckIn != nil ? "bubble.left.and.text.bubble.right.fill" : "plus.bubble.fill")
                                .font(.title2)
                                .foregroundStyle(.white)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(todayCheckIn != nil ? "Continue Check-In" : "Start Check-In")
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                if let today = todayCheckIn {
                                    Text("\(today.messages.count) messages so far")
                                        .font(.caption)
                                        .foregroundStyle(.white.opacity(0.8))
                                }
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .foregroundStyle(.white.opacity(0.8))
                        }
                        .padding(.vertical, 4)
                        .padding(.horizontal, 4)
                    }
                    .listRowBackground(
                        AppTheme.accentGradient
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    )
                }

                // Today's completed check-in
                if let today = todayCheckIn, today.overallScore > 0 {
                    Section("Today") {
                        NavigationLink(destination: CheckInDetailView(checkIn: today)) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Today's Check-In")
                                        .font(.headline)
                                    Text("\(today.messages.count) messages")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(today.recoveryStatus.emoji)
                                Text("\(Int(today.overallScore))%")
                                    .font(.subheadline.bold())
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }

                // Past check-ins (history merged here)
                if !pastCheckIns.isEmpty {
                    Section("History") {
                        ForEach(pastCheckIns) { checkIn in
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
            }
            .navigationTitle("Check In")
            .navigationDestination(item: $activeCheckIn) { checkIn in
                CheckInChatView(checkIn: checkIn)
            }
        }
    }
}
