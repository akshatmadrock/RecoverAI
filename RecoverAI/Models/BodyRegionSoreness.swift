import Foundation
import SwiftData

@Model
final class BodyRegionSoreness {
    var id: UUID
    var date: Date

    var head: Int
    var shoulders: Int
    var upperBack: Int
    var lowerBack: Int
    var chest: Int
    var leftArm: Int
    var rightArm: Int
    var core: Int
    var hips: Int
    var leftQuad: Int
    var rightQuad: Int
    var leftHamstring: Int
    var rightHamstring: Int
    var leftCalf: Int
    var rightCalf: Int
    var leftFoot: Int
    var rightFoot: Int

    init(date: Date = .now) {
        self.id = UUID()
        self.date = date
        self.head = 0
        self.shoulders = 0
        self.upperBack = 0
        self.lowerBack = 0
        self.chest = 0
        self.leftArm = 0
        self.rightArm = 0
        self.core = 0
        self.hips = 0
        self.leftQuad = 0
        self.rightQuad = 0
        self.leftHamstring = 0
        self.rightHamstring = 0
        self.leftCalf = 0
        self.rightCalf = 0
        self.leftFoot = 0
        self.rightFoot = 0
    }

    func value(for region: BodyRegion) -> Int {
        switch region {
        case .head: return head
        case .shoulders: return shoulders
        case .upperBack: return upperBack
        case .lowerBack: return lowerBack
        case .chest: return chest
        case .leftArm: return leftArm
        case .rightArm: return rightArm
        case .core: return core
        case .hips: return hips
        case .leftQuad: return leftQuad
        case .rightQuad: return rightQuad
        case .leftHamstring: return leftHamstring
        case .rightHamstring: return rightHamstring
        case .leftCalf: return leftCalf
        case .rightCalf: return rightCalf
        case .leftFoot: return leftFoot
        case .rightFoot: return rightFoot
        }
    }

    func setValue(_ value: Int, for region: BodyRegion) {
        let clamped = min(max(value, 0), 3)
        switch region {
        case .head: head = clamped
        case .shoulders: shoulders = clamped
        case .upperBack: upperBack = clamped
        case .lowerBack: lowerBack = clamped
        case .chest: chest = clamped
        case .leftArm: leftArm = clamped
        case .rightArm: rightArm = clamped
        case .core: core = clamped
        case .hips: hips = clamped
        case .leftQuad: leftQuad = clamped
        case .rightQuad: rightQuad = clamped
        case .leftHamstring: leftHamstring = clamped
        case .rightHamstring: rightHamstring = clamped
        case .leftCalf: leftCalf = clamped
        case .rightCalf: rightCalf = clamped
        case .leftFoot: leftFoot = clamped
        case .rightFoot: rightFoot = clamped
        }
    }
}
