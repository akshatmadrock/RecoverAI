// RecoverAI
// CheckIn.swift
//
// Core data model representing a single athlete recovery check-in session.
// Author: Akshat Gupta

import Foundation
import SwiftData

// MARK: - CheckIn Model

/// A single daily recovery check-in logged by the athlete.
///
/// Stores subjective wellness metrics (sleep, soreness, energy, mood, stress)
/// on a 1–10 scale, optional free-text notes, an AI-generated insight string,
/// and a cascade-delete relationship to the conversation ``Message`` history
/// associated with this session.
@Model
final class CheckIn {

    /// Stable unique identifier for this check-in.
    var id: UUID

    /// The date and time when this check-in was created.
    var date: Date

    /// Athlete's self-reported sleep quality, on a scale of 1 (very poor) to 10 (excellent).
    var sleepQuality: Int // 1-10

    /// Overall body soreness level, on a scale of 1 (no soreness) to 10 (extreme soreness).
    /// Note: higher soreness hurts the recovery score, so it is inverted in ``overallScore``.
    var soreness: Int // 1-10

    /// Perceived energy level, on a scale of 1 (exhausted) to 10 (fully energized).
    var energy: Int // 1-10

    /// Current mood rating, on a scale of 1 (very low) to 10 (great).
    var mood: Int // 1-10

    /// Stress level, on a scale of 1 (no stress) to 10 (extremely stressed).
    /// Note: higher stress hurts the recovery score, so it is inverted in ``overallScore``.
    var stressLevel: Int // 1-10

    /// Free-form athlete notes entered during the check-in (e.g. injury details, context).
    var notes: String

    /// AI-generated recovery insight or workout recommendation produced for this check-in.
    var aiInsight: String

    /// Ordered conversation messages exchanged with the AI coach during this session.
    /// Deleted automatically when the parent ``CheckIn`` is removed.
    @Relationship(deleteRule: .cascade) var messages: [Message]

    // MARK: - Computed Properties

    /// A 0–100 recovery score derived from all five wellness metrics.
    ///
    /// Soreness and stress are *inverted* (subtracted from 11) so that high values
    /// in those dimensions reduce the score rather than inflate it.
    /// The result is clamped to [0, 100].
    var overallScore: Double {
        let raw = Double(sleepQuality + (11 - soreness) + energy + mood + (11 - stressLevel)) / 50.0 * 100.0
        return min(max(raw, 0), 100)
    }

    /// Qualitative recovery tier based on ``overallScore``.
    ///
    /// - 70–100 → ``RecoveryStatus/good``
    /// - 40–69  → ``RecoveryStatus/moderate``
    /// - 0–39   → ``RecoveryStatus/poor``
    var recoveryStatus: RecoveryStatus {
        switch overallScore {
        case 70...100: return .good
        case 40..<70:  return .moderate
        default:       return .poor
        }
    }

    // MARK: - Initializer

    /// Creates a new ``CheckIn`` with sensible mid-range defaults for all metrics.
    ///
    /// - Parameters:
    ///   - date: Timestamp of the check-in. Defaults to the current date/time.
    ///   - sleepQuality: Sleep quality rating (1–10). Defaults to 5.
    ///   - soreness: Body soreness rating (1–10). Defaults to 5.
    ///   - energy: Energy level rating (1–10). Defaults to 5.
    ///   - mood: Mood rating (1–10). Defaults to 5.
    ///   - stressLevel: Stress level rating (1–10). Defaults to 5.
    ///   - notes: Optional free-form notes. Defaults to empty string.
    ///   - aiInsight: AI-generated insight string. Defaults to empty string.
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

// MARK: - RecoveryStatus

/// Qualitative tiers that summarise an athlete's recovery readiness.
enum RecoveryStatus: String, Codable {
    /// Recovery score is 70 or above — athlete is well-recovered.
    case good
    /// Recovery score is between 40 and 69 — partial recovery.
    case moderate
    /// Recovery score is below 40 — significant rest is recommended.
    case poor

    /// Human-readable label suitable for display in the UI.
    var label: String {
        switch self {
        case .good:     return "Good Recovery"
        case .moderate: return "Moderate"
        case .poor:     return "Needs Rest"
        }
    }

    /// Colored circle emoji used as a quick visual indicator in lists and summaries.
    var emoji: String {
        switch self {
        case .good:     return "🟢"
        case .moderate: return "🟡"
        case .poor:     return "🔴"
        }
    }
}
