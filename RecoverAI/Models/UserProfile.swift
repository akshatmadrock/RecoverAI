import Foundation
import SwiftData

@Model
final class UserProfile {
    var id: UUID
    var name: String
    var athleteTypes: [String]
    var goalsList: [String]
    var age: Int
    var height: Double
    var weight: Double
    var preferMetric: Bool
    var tracksMenstrualCycle: Bool
    var hasCompletedOnboarding: Bool
    var createdAt: Date

    init(
        name: String = "",
        athleteTypes: [String] = [],
        goalsList: [String] = [],
        age: Int = 0,
        height: Double = 0,
        weight: Double = 0,
        preferMetric: Bool = true,
        tracksMenstrualCycle: Bool = false,
        hasCompletedOnboarding: Bool = false
    ) {
        self.id = UUID()
        self.name = name
        self.athleteTypes = athleteTypes
        self.goalsList = goalsList
        self.age = age
        self.height = height
        self.weight = weight
        self.preferMetric = preferMetric
        self.tracksMenstrualCycle = tracksMenstrualCycle
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.createdAt = .now
    }
}
