import SwiftUI

enum WorkoutVerdict: String {
    case go = "GO"
    case modify = "MODIFY"
    case rest = "REST"

    var color: Color {
        switch self {
        case .go: return .green
        case .modify: return .orange
        case .rest: return .red
        }
    }

    var icon: String {
        switch self {
        case .go: return "checkmark.circle.fill"
        case .modify: return "exclamationmark.triangle.fill"
        case .rest: return "moon.fill"
        }
    }

    var subtitle: String {
        switch self {
        case .go: return "You're cleared to train hard today"
        case .modify: return "Train light — your body needs some care"
        case .rest: return "Take the day off — recovery is training too"
        }
    }
}
