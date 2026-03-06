import Foundation
import SwiftData

@Model
final class CheckIn {
    var id: UUID
    var date: Date
    var sleepQuality: Int // 1-10
    var soreness: Int // 1-10
    var energy: Int // 1-10
    var mood: Int // 1-10
    var stressLevel: Int // 1-10
    var notes: String
    var aiInsight: String
    @Relationship(deleteRule: .cascade) var messages: [Message]

    var overallScore: Double {
        let raw = Double(sleepQuality + (11 - soreness) + energy + mood + (11 - stressLevel)) / 50.0 * 100.0
        return min(max(raw, 0), 100)
    }

    var recoveryStatus: RecoveryStatus {
        switch overallScore {
        case 70...100: return .good
        case 40..<70: return .moderate
        default: return .poor
        }
    }

    init(
        date: Date = .now,
        sleepQuality: Int = 5,
        soreness: Int = 5,
        energy: Int = 5,
        mood: Int = 5,
        stressLevel: Int = 5,
        notes: String = "",
        aiInsight: String = ""
    ) {
        self.id = UUID()
        self.date = date
        self.sleepQuality = sleepQuality
        self.soreness = soreness
        self.energy = energy
        self.mood = mood
        self.stressLevel = stressLevel
        self.notes = notes
        self.aiInsight = aiInsight
        self.messages = []
    }
}

enum RecoveryStatus: String, Codable {
    case good
    case moderate
    case poor

    var label: String {
        switch self {
        case .good: return "Good Recovery"
        case .moderate: return "Moderate"
        case .poor: return "Needs Rest"
        }
    }

    var emoji: String {
        switch self {
        case .good: return "🟢"
        case .moderate: return "🟡"
        case .poor: return "🔴"
        }
    }
}
