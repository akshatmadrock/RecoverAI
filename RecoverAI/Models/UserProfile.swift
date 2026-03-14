// RecoverAI
// UserProfile.swift
//
// SwiftData model for persisting the athlete's profile and app preferences.
// Author: Akshat Gupta

import Foundation
import SwiftData

// MARK: - UserProfile Model

/// Persisted athlete profile created during onboarding.
///
/// Stores identity information, sport preferences, training goals, physical
/// measurements, unit preference, and opt-in flags for optional features such
/// as menstrual cycle tracking and HealthKit integration.
///
/// There is expected to be exactly one ``UserProfile`` in the SwiftData store.
/// Views read this object to personalise AI context and adapt the UI.
@Model
final class UserProfile {

    /// Stable unique identifier for this profile.
    var id: UUID

    /// Athlete's display name, entered during onboarding.
    var name: String

    /// List of sport/activity types the athlete participates in (e.g. "Running", "Weightlifting").
    var athleteTypes: [String]

    /// List of training goals selected by the athlete (e.g. "Build Strength", "Improve Endurance").
    var goalsList: [String]

    /// Athlete's age in years.
    var age: Int

    /// Athlete's height, stored in the unit system specified by ``preferMetric``.
    /// Metric: centimetres. Imperial: inches.
    var height: Double

    /// Athlete's weight, stored in the unit system specified by ``preferMetric``.
    /// Metric: kilograms. Imperial: pounds.
    var weight: Double

    /// When `true`, height and weight are displayed and stored in metric units (cm/kg).
    /// When `false`, imperial units (in/lbs) are used.
    var preferMetric: Bool

    /// When `true`, the app surfaces cycle phase data from HealthKit to contextualise
    /// recovery recommendations for female athletes.
    var tracksMenstrualCycle: Bool

    /// Flag indicating whether the athlete has completed the initial onboarding flow.
    /// The app's root view branches on this to show onboarding or the main tab view.
    var hasCompletedOnboarding: Bool

    /// Timestamp when this profile was first created.
    var createdAt: Date

    // MARK: - Initializer

    /// Creates a new ``UserProfile`` with all fields at their default (empty/unset) values.
    ///
    /// This default state represents a profile that has not yet completed onboarding.
    ///
    /// - Parameters:
    ///   - name: Athlete's display name. Defaults to empty string.
    ///   - athleteTypes: Sport/activity types. Defaults to empty array.
    ///   - goalsList: Training goals. Defaults to empty array.
    ///   - age: Age in years. Defaults to 0 (unset).
    ///   - height: Height in preferred units. Defaults to 0 (unset).
    ///   - weight: Weight in preferred units. Defaults to 0 (unset).
    ///   - preferMetric: Unit system preference. Defaults to `true` (metric).
    ///   - tracksMenstrualCycle: Cycle tracking opt-in. Defaults to `false`.
    ///   - hasCompletedOnboarding: Onboarding completion flag. Defaults to `false`.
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
