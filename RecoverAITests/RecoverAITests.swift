import XCTest
import SwiftData
@testable import RecoverAI

// MARK: - CheckIn Model Tests

final class CheckInTests: XCTestCase {

    func testOverallScorePerfect() {
        let checkIn = CheckIn(sleepQuality: 10, soreness: 1, energy: 10, mood: 10, stressLevel: 1)
        // Formula: (10 + (11-1) + 10 + 10 + (11-1)) / 50 * 100 = (10+10+10+10+10)/50*100 = 100
        XCTAssertEqual(checkIn.overallScore, 100.0, accuracy: 0.01)
    }

    func testOverallScoreWorst() {
        let checkIn = CheckIn(sleepQuality: 1, soreness: 10, energy: 1, mood: 1, stressLevel: 10)
        // (1 + (11-10) + 1 + 1 + (11-10)) / 50 * 100 = (1+1+1+1+1)/50*100 = 10
        XCTAssertEqual(checkIn.overallScore, 10.0, accuracy: 0.01)
    }

    func testOverallScoreMidrange() {
        let checkIn = CheckIn(sleepQuality: 5, soreness: 5, energy: 5, mood: 5, stressLevel: 5)
        // (5 + 6 + 5 + 5 + 6) / 50 * 100 = 27/50*100 = 54
        XCTAssertEqual(checkIn.overallScore, 54.0, accuracy: 0.01)
    }

    func testOverallScoreClamped() {
        // Even extreme values shouldn't exceed 0-100 range
        let good = CheckIn(sleepQuality: 10, soreness: 1, energy: 10, mood: 10, stressLevel: 1)
        XCTAssertLessThanOrEqual(good.overallScore, 100)
        XCTAssertGreaterThanOrEqual(good.overallScore, 0)

        let bad = CheckIn(sleepQuality: 1, soreness: 10, energy: 1, mood: 1, stressLevel: 10)
        XCTAssertLessThanOrEqual(bad.overallScore, 100)
        XCTAssertGreaterThanOrEqual(bad.overallScore, 0)
    }

    func testRecoveryStatusGood() {
        let checkIn = CheckIn(sleepQuality: 9, soreness: 2, energy: 9, mood: 9, stressLevel: 2)
        XCTAssertEqual(checkIn.recoveryStatus, .good)
    }

    func testRecoveryStatusModerate() {
        let checkIn = CheckIn(sleepQuality: 5, soreness: 5, energy: 5, mood: 5, stressLevel: 5)
        XCTAssertEqual(checkIn.recoveryStatus, .moderate)
    }

    func testRecoveryStatusPoor() {
        let checkIn = CheckIn(sleepQuality: 2, soreness: 9, energy: 2, mood: 2, stressLevel: 9)
        XCTAssertEqual(checkIn.recoveryStatus, .poor)
    }

    func testDefaultValues() {
        let checkIn = CheckIn()
        XCTAssertEqual(checkIn.sleepQuality, 5)
        XCTAssertEqual(checkIn.soreness, 5)
        XCTAssertEqual(checkIn.energy, 5)
        XCTAssertEqual(checkIn.mood, 5)
        XCTAssertEqual(checkIn.stressLevel, 5)
        XCTAssertTrue(checkIn.notes.isEmpty)
        XCTAssertTrue(checkIn.aiInsight.isEmpty)
        XCTAssertTrue(checkIn.messages.isEmpty)
    }

    func testDateIsSetOnCreation() {
        let before = Date.now
        let checkIn = CheckIn()
        let after = Date.now
        XCTAssertGreaterThanOrEqual(checkIn.date, before)
        XCTAssertLessThanOrEqual(checkIn.date, after)
    }

    func testUniqueIDs() {
        let a = CheckIn()
        let b = CheckIn()
        XCTAssertNotEqual(a.id, b.id)
    }
}

// MARK: - RecoveryStatus Tests

final class RecoveryStatusTests: XCTestCase {

    func testLabels() {
        XCTAssertEqual(RecoveryStatus.good.label, "Good Recovery")
        XCTAssertEqual(RecoveryStatus.moderate.label, "Moderate")
        XCTAssertEqual(RecoveryStatus.poor.label, "Needs Rest")
    }

    func testEmojis() {
        XCTAssertFalse(RecoveryStatus.good.emoji.isEmpty)
        XCTAssertFalse(RecoveryStatus.moderate.emoji.isEmpty)
        XCTAssertFalse(RecoveryStatus.poor.emoji.isEmpty)
    }
}

// MARK: - BodyRegionSoreness Tests

final class BodyRegionSorenessTests: XCTestCase {

    func testDefaultAllZero() {
        let s = BodyRegionSoreness()
        for region in BodyRegion.allCases {
            XCTAssertEqual(s.value(for: region), 0, "Region \(region.displayName) should default to 0")
        }
    }

    func testSetAndGetValue() {
        let s = BodyRegionSoreness()
        s.setValue(2, for: .shoulders)
        XCTAssertEqual(s.value(for: .shoulders), 2)

        s.setValue(3, for: .leftQuad)
        XCTAssertEqual(s.value(for: .leftQuad), 3)
    }

    func testValueClamping() {
        let s = BodyRegionSoreness()
        s.setValue(10, for: .chest)
        XCTAssertEqual(s.value(for: .chest), 3, "Should clamp to max 3")

        s.setValue(-5, for: .core)
        XCTAssertEqual(s.value(for: .core), 0, "Should clamp to min 0")
    }

    func testAllRegionsSettable() {
        let s = BodyRegionSoreness()
        for (i, region) in BodyRegion.allCases.enumerated() {
            let val = i % 4 // 0-3
            s.setValue(val, for: region)
            XCTAssertEqual(s.value(for: region), val, "Failed for \(region.displayName)")
        }
    }
}

// MARK: - BodyRegion Tests

final class BodyRegionTests: XCTestCase {

    func testAllCasesHaveDisplayName() {
        for region in BodyRegion.allCases {
            XCTAssertFalse(region.displayName.isEmpty, "\(region) has empty displayName")
        }
    }

    func testAllCasesHaveSide() {
        let frontCount = BodyRegion.regions(for: .front).count
        let backCount = BodyRegion.regions(for: .back).count
        XCTAssertEqual(frontCount + backCount, BodyRegion.allCases.count,
                       "All regions should be either front or back")
    }

    func testFrontRegionsExpected() {
        let front = BodyRegion.regions(for: .front)
        XCTAssertTrue(front.contains(.chest))
        XCTAssertTrue(front.contains(.shoulders))
        XCTAssertTrue(front.contains(.leftQuad))
        XCTAssertTrue(front.contains(.core))
    }

    func testBackRegionsExpected() {
        let back = BodyRegion.regions(for: .back)
        XCTAssertTrue(back.contains(.upperBack))
        XCTAssertTrue(back.contains(.lowerBack))
        XCTAssertTrue(back.contains(.leftHamstring))
    }

    func testAllCasesHaveMuscleGroup() {
        for region in BodyRegion.allCases {
            // Just ensure it doesn't crash — every region should have a muscleGroup
            let _ = region.muscleGroup
        }
    }

    func testMuscleGroupRegionsComplete() {
        // Every region should appear in exactly one MuscleGroup's regions
        for region in BodyRegion.allCases {
            let matchingGroups = MuscleGroup.allCases.filter { $0.regions.contains(region) }
            XCTAssertEqual(matchingGroups.count, 1,
                           "\(region.displayName) should belong to exactly 1 group, found \(matchingGroups.count)")
        }
    }

    func testUniqueIDs() {
        let ids = BodyRegion.allCases.map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count, "All region IDs should be unique")
    }
}

// MARK: - MuscleGroup Tests

final class MuscleGroupTests: XCTestCase {

    func testAllGroupsHaveRegions() {
        for group in MuscleGroup.allCases {
            XCTAssertFalse(group.regions.isEmpty, "\(group.rawValue) has no regions")
        }
    }

    func testAllGroupsHaveIcon() {
        for group in MuscleGroup.allCases {
            XCTAssertFalse(group.icon.isEmpty)
        }
    }

    func testAllGroupsHaveMusclesDescription() {
        for group in MuscleGroup.allCases {
            XCTAssertFalse(group.muscles.isEmpty)
        }
    }

    func testTotalRegionsCoverAllBodyRegions() {
        let allGroupRegions = MuscleGroup.allCases.flatMap(\.regions)
        XCTAssertEqual(Set(allGroupRegions).count, BodyRegion.allCases.count,
                       "All body regions should be covered by muscle groups")
    }
}

// MARK: - MentalHealthEntry Tests

final class MentalHealthEntryTests: XCTestCase {

    func testWellbeingScorePerfect() {
        let entry = MentalHealthEntry(moodScore: 10, anxietyLevel: 1, stressLevel: 1)
        // (10 + (11-1) + (11-1)) / 30 * 100 = (10+10+10)/30*100 = 100
        XCTAssertEqual(entry.overallWellbeing, 100.0, accuracy: 0.01)
    }

    func testWellbeingScoreWorst() {
        let entry = MentalHealthEntry(moodScore: 1, anxietyLevel: 10, stressLevel: 10)
        // (1 + 1 + 1) / 30 * 100 = 10
        XCTAssertEqual(entry.overallWellbeing, 10.0, accuracy: 0.01)
    }

    func testWellbeingScoreMid() {
        let entry = MentalHealthEntry(moodScore: 5, anxietyLevel: 5, stressLevel: 5)
        // (5 + 6 + 6) / 30 * 100 = 56.67
        XCTAssertEqual(entry.overallWellbeing, 56.67, accuracy: 0.1)
    }

    func testWellbeingClamped() {
        let good = MentalHealthEntry(moodScore: 10, anxietyLevel: 1, stressLevel: 1)
        XCTAssertLessThanOrEqual(good.overallWellbeing, 100)
        XCTAssertGreaterThanOrEqual(good.overallWellbeing, 0)
    }

    func testDefaultValues() {
        let entry = MentalHealthEntry()
        XCTAssertEqual(entry.moodScore, 5)
        XCTAssertEqual(entry.anxietyLevel, 5)
        XCTAssertEqual(entry.stressLevel, 5)
        XCTAssertTrue(entry.gratitudeNote.isEmpty)
        XCTAssertTrue(entry.journalEntry.isEmpty)
        XCTAssertTrue(entry.tags.isEmpty)
    }

    func testUniqueIDs() {
        let a = MentalHealthEntry()
        let b = MentalHealthEntry()
        XCTAssertNotEqual(a.id, b.id)
    }
}

// MARK: - WorkoutVerdict Tests

final class WorkoutVerdictTests: XCTestCase {

    func testVerdictColors() {
        // Just ensure they don't crash
        let _ = WorkoutVerdict.go.color
        let _ = WorkoutVerdict.modify.color
        let _ = WorkoutVerdict.rest.color
    }

    func testVerdictIcons() {
        XCTAssertFalse(WorkoutVerdict.go.icon.isEmpty)
        XCTAssertFalse(WorkoutVerdict.modify.icon.isEmpty)
        XCTAssertFalse(WorkoutVerdict.rest.icon.isEmpty)
    }

    func testVerdictSubtitles() {
        XCTAssertFalse(WorkoutVerdict.go.subtitle.isEmpty)
        XCTAssertFalse(WorkoutVerdict.modify.subtitle.isEmpty)
        XCTAssertFalse(WorkoutVerdict.rest.subtitle.isEmpty)
    }

    func testRawValues() {
        XCTAssertEqual(WorkoutVerdict.go.rawValue, "GO")
        XCTAssertEqual(WorkoutVerdict.modify.rawValue, "MODIFY")
        XCTAssertEqual(WorkoutVerdict.rest.rawValue, "REST")
    }
}

// MARK: - UserProfile Tests

final class UserProfileTests: XCTestCase {

    func testDefaultValues() {
        let profile = UserProfile()
        XCTAssertTrue(profile.name.isEmpty)
        XCTAssertTrue(profile.athleteTypes.isEmpty)
        XCTAssertTrue(profile.goalsList.isEmpty)
        XCTAssertEqual(profile.age, 0)
        XCTAssertFalse(profile.tracksMenstrualCycle)
        XCTAssertFalse(profile.hasCompletedOnboarding)
    }

    func testCustomInit() {
        let profile = UserProfile(
            name: "Test",
            athleteTypes: ["Running", "Cycling"],
            goalsList: ["Reduce Soreness"],
            age: 25,
            height: 175,
            weight: 70,
            preferMetric: true,
            tracksMenstrualCycle: true,
            hasCompletedOnboarding: true
        )
        XCTAssertEqual(profile.name, "Test")
        XCTAssertEqual(profile.athleteTypes.count, 2)
        XCTAssertTrue(profile.tracksMenstrualCycle)
        XCTAssertTrue(profile.hasCompletedOnboarding)
    }

    func testUniqueIDs() {
        let a = UserProfile()
        let b = UserProfile()
        XCTAssertNotEqual(a.id, b.id)
    }
}

// MARK: - Message Tests

final class MessageTests: XCTestCase {

    func testUserMessage() {
        let msg = Message(content: "Hello", isFromUser: true)
        XCTAssertEqual(msg.content, "Hello")
        XCTAssertTrue(msg.isFromUser)
    }

    func testAIMessage() {
        let msg = Message(content: "Hi there", isFromUser: false)
        XCTAssertEqual(msg.content, "Hi there")
        XCTAssertFalse(msg.isFromUser)
    }

    func testTimestampSet() {
        let before = Date.now
        let msg = Message(content: "test", isFromUser: true)
        let after = Date.now
        XCTAssertGreaterThanOrEqual(msg.timestamp, before)
        XCTAssertLessThanOrEqual(msg.timestamp, after)
    }
}

// MARK: - API Service Tests

final class AIServiceTests: XCTestCase {

    @MainActor
    func testServiceIsSingleton() {
        let a = AIService.shared
        let b = AIService.shared
        XCTAssertTrue(a === b)
    }

    @MainActor
    func testGroqKeyConfigured() {
        // The service should NOT be using mock responses since we have a Groq key
        let service = AIService.shared
        XCTAssertFalse(service.isUsingMockResponses, "API service should use real API, not mocks")
    }
}

// MARK: - BodySide Tests

final class BodySideTests: XCTestCase {

    func testAllCases() {
        XCTAssertEqual(BodySide.allCases.count, 2)
        XCTAssertTrue(BodySide.allCases.contains(.front))
        XCTAssertTrue(BodySide.allCases.contains(.back))
    }

    func testFrontAndBackPartition() {
        let frontRegions = Set(BodyRegion.regions(for: .front))
        let backRegions = Set(BodyRegion.regions(for: .back))
        // No overlap
        XCTAssertTrue(frontRegions.isDisjoint(with: backRegions))
        // Complete coverage
        XCTAssertEqual(frontRegions.union(backRegions).count, BodyRegion.allCases.count)
    }
}

// MARK: - Score Boundary Tests

final class ScoreBoundaryTests: XCTestCase {

    func testRecoveryStatusBoundaryAt70() {
        // Score exactly 70 should be .good
        // Need to find values that give exactly 70
        // (sleep + (11-sore) + energy + mood + (11-stress)) / 50 * 100 = 70
        // sum = 35 => e.g. sleep=7 + (11-4=7) + energy=7 + mood=7 + (11-4=7) = 35
        let checkIn = CheckIn(sleepQuality: 7, soreness: 4, energy: 7, mood: 7, stressLevel: 4)
        XCTAssertEqual(checkIn.overallScore, 70.0, accuracy: 0.01)
        XCTAssertEqual(checkIn.recoveryStatus, .good)
    }

    func testRecoveryStatusBoundaryAt40() {
        // Score exactly 40 should be .moderate
        // sum = 20 => e.g. sleep=4 + (11-7=4) + energy=4 + mood=4 + (11-7=4) = 20
        let checkIn = CheckIn(sleepQuality: 4, soreness: 7, energy: 4, mood: 4, stressLevel: 7)
        XCTAssertEqual(checkIn.overallScore, 40.0, accuracy: 0.01)
        XCTAssertEqual(checkIn.recoveryStatus, .moderate)
    }

    func testRecoveryStatusJustBelow40() {
        // Score just below 40 should be .poor
        let checkIn = CheckIn(sleepQuality: 3, soreness: 7, energy: 4, mood: 4, stressLevel: 7)
        // (3 + 4 + 4 + 4 + 4) / 50 * 100 = 38
        XCTAssertEqual(checkIn.overallScore, 38.0, accuracy: 0.01)
        XCTAssertEqual(checkIn.recoveryStatus, .poor)
    }
}

// MARK: - Seed Data Integrity Tests

final class SeedDataTests: XCTestCase {

    @MainActor
    func testModelContainerCreation() throws {
        // Test that all model types can be registered in a container
        let schema = Schema([CheckIn.self, Message.self, UserProfile.self, BodyRegionSoreness.self, MentalHealthEntry.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        XCTAssertNotNil(container)
    }

    @MainActor
    func testInsertCheckIn() throws {
        let schema = Schema([CheckIn.self, Message.self, UserProfile.self, BodyRegionSoreness.self, MentalHealthEntry.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = container.mainContext

        let checkIn = CheckIn(sleepQuality: 8, soreness: 3, energy: 7, mood: 8, stressLevel: 3)
        context.insert(checkIn)
        try context.save()

        let descriptor = FetchDescriptor<CheckIn>()
        let results = try context.fetch(descriptor)
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.sleepQuality, 8)
    }

    @MainActor
    func testInsertBodySoreness() throws {
        let schema = Schema([CheckIn.self, Message.self, UserProfile.self, BodyRegionSoreness.self, MentalHealthEntry.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = container.mainContext

        let soreness = BodyRegionSoreness()
        soreness.setValue(2, for: .shoulders)
        soreness.setValue(3, for: .leftQuad)
        context.insert(soreness)
        try context.save()

        let descriptor = FetchDescriptor<BodyRegionSoreness>()
        let results = try context.fetch(descriptor)
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.value(for: .shoulders), 2)
        XCTAssertEqual(results.first?.value(for: .leftQuad), 3)
        XCTAssertEqual(results.first?.value(for: .chest), 0) // untouched
    }

    @MainActor
    func testInsertUserProfile() throws {
        let schema = Schema([CheckIn.self, Message.self, UserProfile.self, BodyRegionSoreness.self, MentalHealthEntry.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = container.mainContext

        let profile = UserProfile(name: "Athlete", hasCompletedOnboarding: true)
        context.insert(profile)
        try context.save()

        let descriptor = FetchDescriptor<UserProfile>()
        let results = try context.fetch(descriptor)
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.name, "Athlete")
        XCTAssertTrue(results.first?.hasCompletedOnboarding ?? false)
    }

    @MainActor
    func testInsertMentalHealthEntry() throws {
        let schema = Schema([CheckIn.self, Message.self, UserProfile.self, BodyRegionSoreness.self, MentalHealthEntry.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = container.mainContext

        let entry = MentalHealthEntry(moodScore: 8, anxietyLevel: 3, stressLevel: 4, journalEntry: "Feeling great")
        context.insert(entry)
        try context.save()

        let descriptor = FetchDescriptor<MentalHealthEntry>()
        let results = try context.fetch(descriptor)
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.moodScore, 8)
        XCTAssertEqual(results.first?.journalEntry, "Feeling great")
    }

    @MainActor
    func testCheckInMessageRelationship() throws {
        let schema = Schema([CheckIn.self, Message.self, UserProfile.self, BodyRegionSoreness.self, MentalHealthEntry.self])
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = container.mainContext

        let checkIn = CheckIn()
        context.insert(checkIn)

        let userMsg = Message(content: "I feel tired", isFromUser: true)
        let aiMsg = Message(content: "Let's talk about that", isFromUser: false)
        checkIn.messages.append(userMsg)
        checkIn.messages.append(aiMsg)
        try context.save()

        let descriptor = FetchDescriptor<CheckIn>()
        let results = try context.fetch(descriptor)
        XCTAssertEqual(results.first?.messages.count, 2)
    }
}

// MARK: - Edge Case Tests

final class EdgeCaseTests: XCTestCase {

    func testBodyRegionDisplayNamesUnique() {
        let names = BodyRegion.allCases.map(\.displayName)
        XCTAssertEqual(names.count, Set(names).count, "All display names should be unique")
    }

    func testBodyRegionCount() {
        // We expect 17 body regions
        XCTAssertEqual(BodyRegion.allCases.count, 17)
    }

    func testMuscleGroupCount() {
        XCTAssertEqual(MuscleGroup.allCases.count, 3) // push, pull, legs
    }

    func testCheckInWithExtremeValues() {
        // Test that extreme but technically valid values don't crash
        let checkIn = CheckIn(sleepQuality: 1, soreness: 1, energy: 1, mood: 1, stressLevel: 1)
        XCTAssertGreaterThan(checkIn.overallScore, 0)

        let checkIn2 = CheckIn(sleepQuality: 10, soreness: 10, energy: 10, mood: 10, stressLevel: 10)
        XCTAssertGreaterThan(checkIn2.overallScore, 0)
        XCTAssertLessThanOrEqual(checkIn2.overallScore, 100)
    }

    func testBodySorenessAllRegionsAtMax() {
        let s = BodyRegionSoreness()
        for region in BodyRegion.allCases {
            s.setValue(3, for: region)
        }
        for region in BodyRegion.allCases {
            XCTAssertEqual(s.value(for: region), 3)
        }
    }

    func testEmptyMessageContent() {
        let msg = Message(content: "", isFromUser: true)
        XCTAssertTrue(msg.content.isEmpty)
    }

    func testMentalHealthEntryWithTags() {
        let entry = MentalHealthEntry(
            moodScore: 7,
            anxietyLevel: 3,
            stressLevel: 4,
            tags: ["Work Stress", "Exercise", "Grateful"]
        )
        XCTAssertEqual(entry.tags.count, 3)
        XCTAssertTrue(entry.tags.contains("Exercise"))
    }
}

// MARK: - Athlete Context Integration Tests

final class AthleteContextTests: XCTestCase {

    @MainActor
    func testBuildSystemPromptReturnsBaseWhenNil() {
        let service = AIService.shared
        let prompt = service.buildSystemPrompt(athleteContext: nil)
        XCTAssertFalse(prompt.contains("personalized advice"))
        XCTAssertTrue(prompt.contains("RecoverAI"))
    }

    @MainActor
    func testBuildSystemPromptReturnsBaseWhenEmpty() {
        let service = AIService.shared
        let prompt = service.buildSystemPrompt(athleteContext: "")
        XCTAssertFalse(prompt.contains("personalized advice"))
        XCTAssertTrue(prompt.contains("RecoverAI"))
    }

    @MainActor
    func testBuildSystemPromptEnrichedWhenGivenContext() {
        let service = AIService.shared
        let context = "ATHLETE PROFILE:\nName: Alex, Age: 25, Sports: Running"
        let prompt = service.buildSystemPrompt(athleteContext: context)
        XCTAssertTrue(prompt.contains("personalized advice"))
        XCTAssertTrue(prompt.contains("ATHLETE PROFILE:"))
        XCTAssertTrue(prompt.contains("Alex"))
    }

    @MainActor
    func testBuildSystemPromptContainsInstructionText() {
        let service = AIService.shared
        let prompt = service.buildSystemPrompt(athleteContext: "some data")
        XCTAssertTrue(prompt.contains("Use the athlete data below"))
    }

    @MainActor
    func testBuildSystemPromptBaseAlwaysPresent() {
        let service = AIService.shared
        let prompt = service.buildSystemPrompt(athleteContext: "some data")
        XCTAssertTrue(prompt.contains("Never provide medical diagnoses"))
    }

    @MainActor
    func testSendMessageMockStillWorksWithContext() async throws {
        let service = AIService.shared
        let response = try await service.sendMessage(
            "hello",
            conversationHistory: [],
            athleteContext: "Name: Test Athlete"
        )
        XCTAssertFalse(response.isEmpty)
    }

    @MainActor
    func testSendMessageAcceptsNilContext() async throws {
        let service = AIService.shared
        let response = try await service.sendMessage(
            "hello",
            conversationHistory: [],
            athleteContext: nil
        )
        XCTAssertFalse(response.isEmpty)
    }
}

// MARK: - Soreness Extraction Tests

final class SorenessExtractionTests: XCTestCase {

    func testParseValidJSON() throws {
        let result = try SorenessExtractionService.parse(response: """
            {"leftQuad": 3, "lowerBack": 2}
            """)
        XCTAssertEqual(result[.leftQuad], 3)
        XCTAssertEqual(result[.lowerBack], 2)
        XCTAssertEqual(result.count, 2)
    }

    func testParseEmptyJSON() throws {
        let result = try SorenessExtractionService.parse(response: "{}")
        XCTAssertTrue(result.isEmpty)
    }

    func testParseEmptyString() throws {
        let result = try SorenessExtractionService.parse(response: "")
        XCTAssertTrue(result.isEmpty)
    }

    func testParseMarkdownFencedJSON() throws {
        let result = try SorenessExtractionService.parse(response: """
            ```json
            {"shoulders": 1, "chest": 2}
            ```
            """)
        XCTAssertEqual(result[.shoulders], 1)
        XCTAssertEqual(result[.chest], 2)
    }

    func testParseMarkdownFencedWithoutLanguage() throws {
        let result = try SorenessExtractionService.parse(response: """
            ```
            {"hips": 3}
            ```
            """)
        XCTAssertEqual(result[.hips], 3)
    }

    func testParseClampsValues() throws {
        let result = try SorenessExtractionService.parse(response: """
            {"leftQuad": 10, "core": -5}
            """)
        XCTAssertEqual(result[.leftQuad], 3, "Values >3 should be clamped to 3")
        XCTAssertEqual(result[.core], 0, "Values <0 should be clamped to 0")
    }

    func testParseIgnoresUnknownKeys() throws {
        let result = try SorenessExtractionService.parse(response: """
            {"leftElbow": 2, "leftQuad": 1}
            """)
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(result[.leftQuad], 1)
    }

    func testParseHandlesFloatValues() throws {
        let result = try SorenessExtractionService.parse(response: """
            {"shoulders": 2.0}
            """)
        XCTAssertEqual(result[.shoulders], 2)
    }

    func testParseHandlesJSONWithSurroundingText() throws {
        let result = try SorenessExtractionService.parse(response: """
            Based on the conversation, here is the soreness data:
            {"lowerBack": 2, "rightCalf": 1}
            I hope that helps!
            """)
        XCTAssertEqual(result[.lowerBack], 2)
        XCTAssertEqual(result[.rightCalf], 1)
    }

    func testParseInvalidJSONThrows() {
        XCTAssertThrowsError(try SorenessExtractionService.parse(response: "no json here at all")) { error in
            XCTAssertTrue(error is SorenessExtractionError)
        }
    }

    func testBuildExtractionPromptContainsConversation() {
        let messages: [(role: String, content: String)] = [
            (role: "Athlete", content: "My left quad is really sore"),
            (role: "Coach", content: "That sounds uncomfortable")
        ]
        let prompt = SorenessExtractionService.buildExtractionPrompt(messages: messages)
        XCTAssertTrue(prompt.contains("Athlete: My left quad is really sore"))
        XCTAssertTrue(prompt.contains("Coach: That sounds uncomfortable"))
    }

    func testBuildExtractionPromptContainsAllRegionKeys() {
        let prompt = SorenessExtractionService.buildExtractionPrompt(messages: [
            (role: "Athlete", content: "test")
        ])
        for region in BodyRegion.allCases {
            XCTAssertTrue(prompt.contains(region.rawValue),
                          "Prompt should contain region key '\(region.rawValue)'")
        }
    }
}
