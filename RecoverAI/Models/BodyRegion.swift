// RecoverAI
// BodyRegion.swift
//
// Enums describing body regions shown on the interactive heatmap and their
// grouping into muscle groups and front/back view sides.
// Author: Akshat Gupta

import Foundation
import SwiftUI

// MARK: - BodySide

/// Indicates which side of the anatomical body diagram a region appears on.
enum BodySide: String, CaseIterable {
    /// Anterior (front-facing) view of the body.
    case front
    /// Posterior (back-facing) view of the body.
    case back
}

// MARK: - BodyRegion

/// An individual region of the body that an athlete can mark as sore on the heatmap.
///
/// Each case corresponds to a tappable zone in the interactive body diagram.
/// Regions carry display metadata (``displayName``), layout metadata (``side``),
/// and functional grouping (``muscleGroup``) used to summarise soreness patterns.
enum BodyRegion: String, CaseIterable, Identifiable {

    // Front regions
    case head, shoulders, chest
    case leftArm, rightArm, core, hips
    case leftQuad, rightQuad
    case leftCalf, rightCalf, leftFoot, rightFoot

    // Back regions
    case upperBack, lowerBack
    case leftHamstring, rightHamstring

    /// Stable identifier — matches the raw string value used in AI extraction JSON keys.
    var id: String { rawValue }

    // MARK: - Display

    /// Human-readable label shown in the UI (e.g. in soreness lists and tooltips).
    var displayName: String {
        switch self {
        case .head:           return "Head"
        case .shoulders:      return "Shoulders"
        case .upperBack:      return "Upper Back"
        case .lowerBack:      return "Lower Back"
        case .chest:          return "Chest"
        case .leftArm:        return "Left Arm"
        case .rightArm:       return "Right Arm"
        case .core:           return "Core"
        case .hips:           return "Hips"
        case .leftQuad:       return "Left Quad"
        case .rightQuad:      return "Right Quad"
        case .leftHamstring:  return "Left Hamstring"
        case .rightHamstring: return "Right Hamstring"
        case .leftCalf:       return "Left Calf"
        case .rightCalf:      return "Right Calf"
        case .leftFoot:       return "Left Foot"
        case .rightFoot:      return "Right Foot"
        }
    }

    // MARK: - Layout

    /// Which side of the body diagram this region appears on.
    ///
    /// Determines whether the region is rendered in the front or back body view
    /// on the interactive heatmap.
    var side: BodySide {
        switch self {
        case .head, .shoulders, .chest, .core, .leftArm, .rightArm, .hips,
             .leftQuad, .rightQuad, .leftCalf, .rightCalf, .leftFoot, .rightFoot:
            return .front
        case .upperBack, .lowerBack, .leftHamstring, .rightHamstring:
            return .back
        }
    }

    /// Returns all regions that belong to the given body side.
    ///
    /// - Parameter side: The ``BodySide`` to filter by.
    /// - Returns: An array of ``BodyRegion`` cases visible on that side.
    static func regions(for side: BodySide) -> [BodyRegion] {
        allCases.filter { $0.side == side }
    }

    // MARK: - Muscle Group

    /// The broad muscle group this region belongs to (push, pull, or legs).
    ///
    /// Used to aggregate per-region soreness into group-level summaries on the
    /// insights dashboard and in AI context strings.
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
            // Head is categorised under push for grouping purposes.
            return .push
        }
    }
}

// MARK: - MuscleGroup

/// A high-level categorisation of muscle groups used to aggregate heatmap data.
///
/// The three groups mirror a classic push/pull/legs training split, making it
/// easy to surface which movement pattern is most affected by soreness.
enum MuscleGroup: String, CaseIterable, Identifiable {

    /// Pushing muscles: chest, shoulders, core, and head.
    case push = "Push"
    /// Pulling muscles: back and arms.
    case pull = "Pull"
    /// Lower body muscles: quads, hamstrings, calves, hips, and feet.
    case legs = "Legs"

    /// Stable identifier matching the raw display string.
    var id: String { rawValue }

    // MARK: - Visual Properties

    /// SF Symbols icon name representing this muscle group in the UI.
    var icon: String {
        switch self {
        case .push: return "arrow.up.circle.fill"
        case .pull: return "arrow.down.circle.fill"
        case .legs: return "figure.walk"
        }
    }

    /// Accent color used when rendering this group's badge or chart segment.
    var color: Color {
        switch self {
        case .push: return .blue
        case .pull: return .purple
        case .legs: return .orange
        }
    }

    /// Comma-separated list of muscle names for display in detail views.
    var muscles: String {
        switch self {
        case .push: return "Chest, Shoulders, Core"
        case .pull: return "Back, Arms"
        case .legs: return "Quads, Hamstrings, Calves, Hips"
        }
    }

    /// All ``BodyRegion`` cases that belong to this muscle group.
    var regions: [BodyRegion] {
        BodyRegion.allCases.filter { $0.muscleGroup == self }
    }
}
