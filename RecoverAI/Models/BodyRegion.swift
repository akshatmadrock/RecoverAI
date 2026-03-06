import Foundation
import SwiftUI

enum BodySide: String, CaseIterable {
    case front, back
}

enum BodyRegion: String, CaseIterable, Identifiable {
    case head, shoulders, upperBack, lowerBack, chest
    case leftArm, rightArm, core, hips
    case leftQuad, rightQuad, leftHamstring, rightHamstring
    case leftCalf, rightCalf, leftFoot, rightFoot

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .head: return "Head"
        case .shoulders: return "Shoulders"
        case .upperBack: return "Upper Back"
        case .lowerBack: return "Lower Back"
        case .chest: return "Chest"
        case .leftArm: return "Left Arm"
        case .rightArm: return "Right Arm"
        case .core: return "Core"
        case .hips: return "Hips"
        case .leftQuad: return "Left Quad"
        case .rightQuad: return "Right Quad"
        case .leftHamstring: return "Left Hamstring"
        case .rightHamstring: return "Right Hamstring"
        case .leftCalf: return "Left Calf"
        case .rightCalf: return "Right Calf"
        case .leftFoot: return "Left Foot"
        case .rightFoot: return "Right Foot"
        }
    }

    var side: BodySide {
        switch self {
        case .head, .shoulders, .chest, .core, .leftArm, .rightArm, .hips,
             .leftQuad, .rightQuad, .leftCalf, .rightCalf, .leftFoot, .rightFoot:
            return .front
        case .upperBack, .lowerBack, .leftHamstring, .rightHamstring:
            return .back
        }
    }

    static func regions(for side: BodySide) -> [BodyRegion] {
        allCases.filter { $0.side == side }
    }

    var muscleGroup: MuscleGroup {
        switch self {
        case .chest, .shoulders, .core:
            return .push
        case .upperBack, .lowerBack, .leftArm, .rightArm:
            return .pull
        case .leftQuad, .rightQuad, .leftHamstring, .rightHamstring,
             .leftCalf, .rightCalf, .hips, .leftFoot, .rightFoot:
            return .legs
        case .head:
            return .push
        }
    }
}

enum MuscleGroup: String, CaseIterable, Identifiable {
    case push = "Push"
    case pull = "Pull"
    case legs = "Legs"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .push: return "arrow.up.circle.fill"
        case .pull: return "arrow.down.circle.fill"
        case .legs: return "figure.walk"
        }
    }

    var color: Color {
        switch self {
        case .push: return .blue
        case .pull: return .purple
        case .legs: return .orange
        }
    }

    var muscles: String {
        switch self {
        case .push: return "Chest, Shoulders, Core"
        case .pull: return "Back, Arms"
        case .legs: return "Quads, Hamstrings, Calves, Hips"
        }
    }

    var regions: [BodyRegion] {
        BodyRegion.allCases.filter { $0.muscleGroup == self }
    }
}
