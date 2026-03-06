import Foundation
import SwiftData

@Model
final class MentalHealthEntry {
    var id: UUID
    var date: Date
    var moodScore: Int         // 1-10
    var anxietyLevel: Int      // 1-10 (10 = worst)
    var stressLevel: Int       // 1-10 (10 = worst)
    var gratitudeNote: String
    var journalEntry: String
    var tags: [String]         // e.g. ["Work Stress", "Good Sleep", "Social"]

    var overallWellbeing: Double {
        // Higher mood is good, lower anxiety/stress is good
        let raw = Double(moodScore + (11 - anxietyLevel) + (11 - stressLevel)) / 30.0 * 100.0
        return min(max(raw, 0), 100)
    }

    init(
        date: Date = .now,
        moodScore: Int = 5,
        anxietyLevel: Int = 5,
        stressLevel: Int = 5,
        gratitudeNote: String = "",
        journalEntry: String = "",
        tags: [String] = []
    ) {
        self.id = UUID()
        self.date = date
        self.moodScore = moodScore
        self.anxietyLevel = anxietyLevel
        self.stressLevel = stressLevel
        self.gratitudeNote = gratitudeNote
        self.journalEntry = journalEntry
        self.tags = tags
    }
}
