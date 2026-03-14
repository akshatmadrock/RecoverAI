// RecoverAI
// WorkoutVerdict.swift
//
// Enum representing the three possible AI-generated training recommendations.
// Author: Akshat Gupta

import SwiftUI

// MARK: - WorkoutVerdict

/// The AI coach's daily training recommendation for an athlete.
///
/// Each case maps to a distinct visual identity (color, SF Symbol icon, subtitle)
/// used throughout the app — primarily on the verdict card shown after a check-in.
///
/// - ``go``: Athlete is cleared to train at full intensity.
/// - ``modify``: Athlete should reduce load or intensity.
/// - ``rest``: Athlete should skip training and prioritise recovery.
enum WorkoutVerdict: String {

    /// Full green-light to train hard. Recovery metrics indicate the athlete is ready.
    case go = "GO"

    /// Train with caution or reduced intensity. Some recovery metrics are suboptimal.
    case modify = "MODIFY"

    /// Full rest day recommended. Recovery metrics suggest the body needs more time.
    case rest = "REST"

    // MARK: - Visual Properties

    /// Accent color used on the verdict card and badge.
    var color: Color {
        switch self {
        case .go:     return .green
        case .modify: return .orange
        case .rest:   return .red
        }
    }

    /// SF Symbols icon name that visually reinforces the verdict meaning.
    var icon: String {
        switch self {
        case .go:     return "checkmark.circle.fill"
        case .modify: return "exclamationmark.triangle.fill"
        case .rest:   return "moon.fill"
        }
    }

    /// Short explanatory subtitle shown beneath the verdict label in the UI.
    var subtitle: String {
        switch self {
        case .go:     return "You're cleared to train hard today"
        case .modify: return "Train light — your body needs some care"
        case .rest:   return "Take the day off — recovery is training too"
        }
    }
}
