import SwiftUI
import SwiftData

struct MentalHealthView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \MentalHealthEntry.date, order: .reverse) private var entries: [MentalHealthEntry]
    @State private var showingNewEntry = false

    private var todayEntry: MentalHealthEntry? {
        entries.first { Calendar.current.isDateInToday($0.date) }
    }

    private var weekEntries: [MentalHealthEntry] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: .now) ?? .now
        return entries.filter { $0.date >= cutoff }
    }

    private var weekAvgWellbeing: Double {
        guard !weekEntries.isEmpty else { return 0 }
        return weekEntries.map(\.overallWellbeing).reduce(0, +) / Double(weekEntries.count)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Today's status
                todayCard

                // Quick log button
                if todayEntry == nil {
                    Button {
                        showingNewEntry = true
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                            Text("Log Today's Mental Health")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppTheme.accentGradient)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .padding(.horizontal)
                }

                // Weekly overview
                weeklyOverview

                // Mood trend
                if weekEntries.count >= 2 {
                    moodTrend
                }

                // Recent journal entries
                recentJournals

                Spacer(minLength: 20)
            }
            .padding(.top)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Mental Health")
        .sheet(isPresented: $showingNewEntry) {
            MentalHealthLogSheet(existingEntry: todayEntry)
        }
    }

    // MARK: - Today Card

    private var todayCard: some View {
        VStack(spacing: 14) {
            if let today = todayEntry {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Today's Wellbeing")
                            .font(.headline)
                        Text("\(Int(today.overallWellbeing))%")
                            .font(.largeTitle.bold())
                            .foregroundStyle(wellbeingColor(today.overallWellbeing))
                    }
                    Spacer()
                    ZStack {
                        Circle()
                            .stroke(Color(.systemGray5), lineWidth: 6)
                            .frame(width: 60, height: 60)
                        Circle()
                            .trim(from: 0, to: today.overallWellbeing / 100)
                            .stroke(wellbeingColor(today.overallWellbeing), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                            .frame(width: 60, height: 60)
                            .rotationEffect(.degrees(-90))
                        Text(moodEmoji(today.moodScore))
                            .font(.title3)
                    }
                }

                // Metric pills
                HStack(spacing: 10) {
                    miniMetric("Mood", value: today.moodScore, icon: "face.smiling.fill", color: .green)
                    miniMetric("Anxiety", value: today.anxietyLevel, icon: "waveform.path.ecg", color: .orange)
                    miniMetric("Stress", value: today.stressLevel, icon: "brain.head.profile.fill", color: .red)
                }

                if !today.tags.isEmpty {
                    FlowLayout(spacing: 6) {
                        ForEach(today.tags, id: \.self) { tag in
                            Text(tag)
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.accentColor.opacity(0.12))
                                .clipShape(Capsule())
                        }
                    }
                }

                Button {
                    showingNewEntry = true
                } label: {
                    Text("Update Entry")
                        .font(.subheadline)
                        .foregroundStyle(Color.accentColor)
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "brain.head.profile.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(.purple.opacity(0.6))
                    Text("No entry today")
                        .font(.headline)
                    Text("Take a moment to check in with yourself")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .gradientCard(color: .purple)
        .padding(.horizontal)
    }

    // MARK: - Weekly Overview

    private var weeklyOverview: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .foregroundStyle(.indigo)
                Text("7-Day Overview")
                    .font(.headline)
                Spacer()
                if weekEntries.count > 0 {
                    Text("Avg: \(Int(weekAvgWellbeing))%")
                        .font(.caption.bold())
                        .foregroundStyle(wellbeingColor(weekAvgWellbeing))
                }
            }

            if weekEntries.isEmpty {
                Text("Start logging to see your weekly trends")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                // Day-by-day bar chart
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(0..<7, id: \.self) { daysAgo in
                        let day = Calendar.current.date(byAdding: .day, value: -(6 - daysAgo), to: .now) ?? .now
                        let entry = weekEntries.first { Calendar.current.isDate($0.date, inSameDayAs: day) }
                        VStack(spacing: 4) {
                            if let e = entry {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(wellbeingColor(e.overallWellbeing))
                                    .frame(height: max(4, CGFloat(e.overallWellbeing) * 0.6))
                            } else {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color(.systemGray5))
                                    .frame(height: 4)
                            }
                            Text(dayLabel(daysAgo))
                                .font(.system(size: 9))
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 80)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .gradientCard(color: .indigo)
        .padding(.horizontal)
    }

    // MARK: - Mood Trend

    @ViewBuilder
    private var moodTrend: some View {
        let sorted = weekEntries.sorted { $0.date < $1.date }
        if let firstEntry = sorted.first, let lastEntry = sorted.last {
            let diff = lastEntry.overallWellbeing - firstEntry.overallWellbeing
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: diff >= 0 ? "arrow.up.right" : "arrow.down.right")
                        .foregroundStyle(diff >= 0 ? .green : .orange)
                    Text(diff >= 5 ? "Improving" : diff <= -5 ? "Declining" : "Stable")
                        .font(.headline)
                    Spacer()
                    Text(diff >= 0 ? "+\(Int(diff))%" : "\(Int(diff))%")
                        .font(.subheadline.bold())
                        .foregroundStyle(diff >= 0 ? .green : .orange)
                }
                Text("Your mental wellbeing over the past week")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .gradientCard(color: diff >= 0 ? .green : .orange)
            .padding(.horizontal)
        }
    }

    // MARK: - Recent Journals

    private var recentJournals: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "book.fill")
                    .foregroundStyle(.teal)
                Text("Recent Journal")
                    .font(.headline)
            }

            let journalEntries = entries.prefix(5).filter { !$0.journalEntry.isEmpty }
            if journalEntries.isEmpty {
                Text("Your journal entries will appear here")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(journalEntries) { entry in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(moodEmoji(entry.moodScore))
                            Text(entry.date, style: .date)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Text(entry.journalEntry)
                            .font(.subheadline)
                            .lineLimit(3)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .gradientCard(color: .teal)
        .padding(.horizontal)
    }

    // MARK: - Helpers

    private func miniMetric(_ label: String, value: Int, icon: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text("\(value)/10")
                .font(.caption.bold())
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(color.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func wellbeingColor(_ value: Double) -> Color {
        if value >= 70 { return .green }
        if value >= 40 { return .orange }
        return .red
    }

    private func moodEmoji(_ score: Int) -> String {
        switch score {
        case 1...3: return "😔"
        case 4...5: return "😐"
        case 6...7: return "🙂"
        case 8...9: return "😊"
        case 10: return "😁"
        default: return "😐"
        }
    }

    private func dayLabel(_ daysAgo: Int) -> String {
        let day = Calendar.current.date(byAdding: .day, value: -(6 - daysAgo), to: .now) ?? .now
        let formatter = DateFormatter()
        formatter.dateFormat = "E"
        return String(formatter.string(from: day).prefix(2))
    }
}

// MARK: - Log Sheet

struct MentalHealthLogSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    var existingEntry: MentalHealthEntry?

    @State private var moodScore: Double = 5
    @State private var anxietyLevel: Double = 5
    @State private var stressLevel: Double = 5
    @State private var gratitudeNote = ""
    @State private var journalEntry = ""
    @State private var selectedTags: Set<String> = []

    private let tagOptions = [
        "Work Stress", "Relationship", "Good Sleep", "Poor Sleep",
        "Exercise", "Social", "Lonely", "Productive",
        "Anxious", "Grateful", "Creative", "Overwhelmed"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("How are you feeling?") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Mood")
                                .font(.headline)
                            Spacer()
                            Text(moodLabel)
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $moodScore, in: 1...10, step: 1)
                            .tint(.green)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Anxiety")
                                .font(.headline)
                            Spacer()
                            Text("\(Int(anxietyLevel))/10")
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $anxietyLevel, in: 1...10, step: 1)
                            .tint(.orange)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Stress")
                                .font(.headline)
                            Spacer()
                            Text("\(Int(stressLevel))/10")
                                .foregroundStyle(.secondary)
                        }
                        Slider(value: $stressLevel, in: 1...10, step: 1)
                            .tint(.red)
                    }
                }

                Section("Tags") {
                    FlowLayout(spacing: 8) {
                        ForEach(tagOptions, id: \.self) { tag in
                            Button {
                                if selectedTags.contains(tag) {
                                    selectedTags.remove(tag)
                                } else {
                                    selectedTags.insert(tag)
                                }
                            } label: {
                                Text(tag)
                                    .font(.subheadline)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(selectedTags.contains(tag) ? Color.accentColor : Color(.systemGray5))
                                    .foregroundStyle(selectedTags.contains(tag) ? .white : .primary)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }

                Section("Gratitude") {
                    TextField("What are you grateful for today?", text: $gratitudeNote, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Journal") {
                    TextField("How's your mind today? Write freely...", text: $journalEntry, axis: .vertical)
                        .lineLimit(3...8)
                }
            }
            .navigationTitle(existingEntry != nil ? "Update Entry" : "Mental Health Check-In")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveEntry()
                        dismiss()
                    }
                }
            }
            .onAppear {
                if let e = existingEntry {
                    moodScore = Double(e.moodScore)
                    anxietyLevel = Double(e.anxietyLevel)
                    stressLevel = Double(e.stressLevel)
                    gratitudeNote = e.gratitudeNote
                    journalEntry = e.journalEntry
                    selectedTags = Set(e.tags)
                }
            }
        }
    }

    private var moodLabel: String {
        switch Int(moodScore) {
        case 1...3: return "Low \(Int(moodScore))/10"
        case 4...5: return "Okay \(Int(moodScore))/10"
        case 6...7: return "Good \(Int(moodScore))/10"
        case 8...10: return "Great \(Int(moodScore))/10"
        default: return "\(Int(moodScore))/10"
        }
    }

    private func saveEntry() {
        if let existing = existingEntry {
            existing.moodScore = Int(moodScore)
            existing.anxietyLevel = Int(anxietyLevel)
            existing.stressLevel = Int(stressLevel)
            existing.gratitudeNote = gratitudeNote
            existing.journalEntry = journalEntry
            existing.tags = Array(selectedTags)
        } else {
            let entry = MentalHealthEntry(
                moodScore: Int(moodScore),
                anxietyLevel: Int(anxietyLevel),
                stressLevel: Int(stressLevel),
                gratitudeNote: gratitudeNote,
                journalEntry: journalEntry,
                tags: Array(selectedTags)
            )
            modelContext.insert(entry)
        }
        try? modelContext.save()
    }
}
