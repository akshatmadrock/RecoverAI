import SwiftUI
import SwiftData

@main
struct RecoverAIApp: App {
    var sharedModelContainer: ModelContainer

    init() {
        let schema = Schema([CheckIn.self, Message.self, UserProfile.self, BodyRegionSoreness.self, MentalHealthEntry.self])

        // Try to delete any old store first to avoid schema migration issues
        guard let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            fatalError("Could not locate Application Support directory")
        }
        let storeURL = appSupport.appendingPathComponent("default.store")

        // Always try a fresh container first
        do {
            sharedModelContainer = try ModelContainer(for: schema)
        } catch {
            #if DEBUG
            print("[RecoverAI] ModelContainer failed: \(error). Wiping old store...")
            #endif
            // Delete all store files
            for suffix in ["", "-wal", "-shm"] {
                let url = URL(fileURLWithPath: storeURL.path() + suffix)
                try? FileManager.default.removeItem(at: url)
            }
            // Retry after wipe
            do {
                sharedModelContainer = try ModelContainer(for: schema)
            } catch {
                #if DEBUG
                print("[RecoverAI] Retry also failed: \(error). In-memory fallback.")
                #endif
                do {
                    sharedModelContainer = try ModelContainer(
                        for: schema,
                        configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]
                    )
                } catch {
                    fatalError("RecoverAI: Could not create any ModelContainer: \(error)")
                }
            }
        }

        #if DEBUG
        seedTestDataIfNeeded(container: sharedModelContainer)
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }

    // MARK: - Seed 3 weeks of test data

    #if DEBUG
    @MainActor
    private func seedTestDataIfNeeded(container: ModelContainer) {
        let context = container.mainContext
        let descriptor = FetchDescriptor<CheckIn>()
        let existingCount = (try? context.fetchCount(descriptor)) ?? 0

        // Only seed if we have fewer than 5 check-ins (to avoid re-seeding)
        guard existingCount < 5 else { return }

        let calendar = Calendar.current
        let today = Date.now

        // 21 days of check-in data with realistic variations
        let dailyData: [(daysAgo: Int, sleep: Int, sore: Int, energy: Int, mood: Int, stress: Int,
                          userMsg: String, aiMsg: String, insight: String)] = [
            // Week 3 ago (recovering from tough training block)
            (21, 5, 7, 4, 5, 7,
             "Feeling pretty beat up after last week's training camp",
             "That's understandable — training camps are demanding. Focus on sleep and hydration this week. How's your appetite?",
             "Post-camp fatigue is normal. Prioritize sleep and gentle movement for 2-3 days."),
            (20, 6, 7, 4, 5, 6,
             "Still sore everywhere, especially legs",
             "Persistent soreness after heavy training is expected. Try contrast showers and light stretching. Are you getting enough protein?",
             "Elevated soreness continuing. Consider foam rolling and increasing protein intake."),
            (19, 6, 6, 5, 6, 6,
             "Slept a bit better, legs still tight",
             "Good to hear sleep is improving! Tight legs benefit from dynamic stretching and walking. Keep the intensity low today.",
             "Sleep trending up. Maintain low intensity and focus on mobility work."),
            (18, 7, 5, 5, 6, 5,
             "Feeling a little better today, did some yoga",
             "Yoga is excellent for active recovery. Your body is bouncing back. How's your mental state?",
             "Recovery progressing well. Active recovery through yoga is helping."),
            (17, 7, 5, 6, 7, 5,
             "Mood is better, energy coming back slowly",
             "That's great progress! Your body is adapting. You could try a light jog tomorrow if you feel up to it.",
             "Mood and energy improving. Ready for light aerobic activity."),
            (16, 7, 4, 6, 7, 4,
             "Did a light 20 min run, felt good",
             "Perfect — easing back in is the smart approach. Listen to your body and don't rush back to full intensity.",
             "Successfully returned to light training. Gradual progression recommended."),
            (15, 8, 4, 7, 7, 4,
             "Slept great last night, feeling refreshed",
             "Excellent recovery! Good sleep is the foundation. You're in a good place to gradually increase training load.",
             "Strong sleep quality driving recovery. Ready to build training volume."),

            // Week 2 ago (building back up)
            (14, 7, 4, 7, 8, 4,
             "Had a solid training session, no issues",
             "That's wonderful to hear! Consistency is key now. Make sure you're fueling properly around workouts.",
             "Training quality restored. Focus on nutrition timing around sessions."),
            (13, 7, 5, 6, 7, 5,
             "Bit more sore today after pushing harder",
             "Some soreness from increased load is normal. Keep monitoring it — it should resolve in 24-48 hours.",
             "Expected soreness from load increase. Monitor recovery between sessions."),
            (12, 6, 5, 6, 6, 5,
             "Didn't sleep as well, neighbor was noisy",
             "Poor sleep can really impact recovery. Consider earplugs or white noise. Take it easier today if needed.",
             "Sleep disruption affecting recovery. Environmental sleep hygiene important."),
            (11, 7, 4, 7, 7, 4,
             "Back to normal sleep, feeling strong",
             "Great bounce back! Your body is resilient. How's your hydration been?",
             "Quick recovery from sleep disruption. Consistent hydration is key."),
            (10, 8, 3, 8, 8, 3,
             "Had my best session in weeks, hit a PR",
             "That's amazing! PRs come when recovery is dialed in. Celebrate this win and recover well tonight.",
             "Peak performance achieved! Recovery protocols are working effectively."),
            (9, 7, 4, 7, 8, 3,
             "Riding the high from yesterday, taking it easy though",
             "Smart approach — active recovery after a big effort prevents overtraining. Light movement and stretching today.",
             "Good self-regulation after peak effort. Smart recovery strategy."),
            (8, 7, 3, 7, 7, 4,
             "Feeling balanced, steady progress",
             "Consistency over intensity — you're doing it right. This is sustainable progress.",
             "Balanced metrics indicate good training-recovery equilibrium."),

            // Last week (current training rhythm)
            (7, 8, 3, 8, 8, 3,
             "Starting the week strong, energy is great",
             "Excellent start! Channel that energy wisely. What's your training plan for the week?",
             "High energy to start the week. Well-recovered and ready for training."),
            (6, 7, 4, 7, 7, 4,
             "Good session but feeling it in my shoulders",
             "Shoulder soreness can indicate form issues or overuse. Ice and gentle mobility work can help. Monitor it tomorrow.",
             "Localized shoulder soreness — monitor for form breakdown."),
            (5, 7, 4, 7, 7, 4,
             "Shoulders feel better after stretching",
             "Good news! Proactive stretching works. Keep up the prehab routine to prevent recurring issues.",
             "Quick resolution of shoulder issue through mobility work."),
            (4, 6, 5, 6, 6, 5,
             "Midweek slump, stress from work creeping in",
             "Work stress definitely impacts athletic recovery. Try a short meditation or breathing exercise. Can you take a lighter training day?",
             "External stress affecting recovery. Stress management techniques recommended."),
            (3, 7, 4, 7, 7, 4,
             "Managed stress better today, good workout",
             "That's the spirit! Managing stress proactively protects your recovery. Keep those tools in your toolkit.",
             "Stress management improving. Training quality maintained."),
            (2, 8, 3, 8, 8, 3,
             "Feeling fantastic, best sleep all week",
             "Your body loves consistency! Great sleep drives everything else. You're in a great rhythm.",
             "Peak recovery day — sleep, energy, and mood all excellent."),
            (1, 7, 4, 7, 7, 4,
             "Solid day, ready for the weekend",
             "Great way to close out the week. Plan some active recovery for the weekend and enjoy the progress you've made!",
             "Consistent finish to the week. Active recovery weekend recommended."),
        ]

        for data in dailyData {
            guard let date = calendar.date(byAdding: .day, value: -data.daysAgo, to: today) else { continue }
            // Set time to noon so it's clearly on that day
            let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date

            let checkIn = CheckIn(
                date: noon,
                sleepQuality: data.sleep,
                soreness: data.sore,
                energy: data.energy,
                mood: data.mood,
                stressLevel: data.stress,
                notes: "",
                aiInsight: data.insight
            )
            context.insert(checkIn)

            // Add conversation messages with staggered timestamps
            let userMsg = Message(content: data.userMsg, isFromUser: true)
            userMsg.timestamp = noon.addingTimeInterval(-60)
            checkIn.messages.append(userMsg)

            let aiMsg = Message(content: data.aiMsg, isFromUser: false)
            aiMsg.timestamp = noon
            checkIn.messages.append(aiMsg)
        }

        // Seed body soreness data — rich variety across all body parts
        let sorenessData: [(daysAgo: Int, regions: [(BodyRegion, Int)])] = [
            // Day after heavy full-body workout
            (21, [(.chest, 2), (.shoulders, 2), (.leftArm, 2), (.rightArm, 2),
                  (.leftQuad, 3), (.rightQuad, 3), (.core, 1), (.lowerBack, 1)]),
            // Still recovering legs, upper body easing
            (20, [(.chest, 1), (.shoulders, 1), (.leftQuad, 3), (.rightQuad, 2),
                  (.leftHamstring, 2), (.rightHamstring, 2), (.leftCalf, 1), (.rightCalf, 1)]),
            // Post-run soreness
            (19, [(.leftQuad, 2), (.rightQuad, 2), (.leftCalf, 2), (.rightCalf, 2),
                  (.leftHamstring, 1), (.rightHamstring, 1), (.hips, 1)]),
            // Recovery day, minimal
            (18, [(.leftQuad, 1), (.rightQuad, 1), (.leftCalf, 1)]),
            // Upper body push day
            (17, [(.chest, 3), (.shoulders, 3), (.leftArm, 2), (.rightArm, 2), (.core, 1)]),
            // Still sore from push day
            (16, [(.chest, 2), (.shoulders, 2), (.leftArm, 1), (.rightArm, 1)]),
            // Back & pull day
            (15, [(.upperBack, 3), (.lowerBack, 2), (.leftArm, 2), (.rightArm, 2),
                  (.chest, 1), (.shoulders, 1)]),
            // Mixed recovery
            (14, [(.upperBack, 2), (.lowerBack, 1), (.leftArm, 1), (.rightArm, 1)]),
            // Leg day — heavy squats & deadlifts
            (13, [(.leftQuad, 3), (.rightQuad, 3), (.leftHamstring, 3), (.rightHamstring, 3),
                  (.hips, 2), (.lowerBack, 2), (.leftCalf, 1), (.rightCalf, 1)]),
            // Post leg day DOMS peak
            (12, [(.leftQuad, 3), (.rightQuad, 3), (.leftHamstring, 2), (.rightHamstring, 2),
                  (.hips, 2), (.lowerBack, 1), (.leftCalf, 2), (.rightCalf, 2)]),
            // Slowly improving
            (11, [(.leftQuad, 2), (.rightQuad, 2), (.leftHamstring, 1), (.rightHamstring, 1),
                  (.hips, 1), (.leftCalf, 1), (.rightCalf, 1)]),
            // Almost recovered, light shoulder work
            (10, [(.leftQuad, 1), (.shoulders, 1), (.chest, 1)]),
            // Fresh — great day
            (9, [(.shoulders, 1)]),
            // Full body circuit
            (8, [(.chest, 2), (.shoulders, 2), (.upperBack, 1), (.core, 2),
                 (.leftQuad, 2), (.rightQuad, 2), (.leftArm, 1), (.rightArm, 1)]),
            // Morning after circuit
            (7, [(.chest, 2), (.shoulders, 1), (.core, 2), (.leftQuad, 2), (.rightQuad, 2),
                 (.upperBack, 2), (.leftArm, 1), (.rightArm, 1)]),
            // Running + shoulders
            (6, [(.shoulders, 2), (.upperBack, 1), (.leftCalf, 2), (.rightCalf, 2),
                 (.leftQuad, 1), (.rightQuad, 1)]),
            // Light recovery day
            (5, [(.shoulders, 1), (.upperBack, 1), (.leftCalf, 1), (.rightCalf, 1)]),
            // Back & biceps
            (4, [(.lowerBack, 2), (.upperBack, 2), (.leftArm, 2), (.rightArm, 2),
                 (.hips, 1), (.leftHamstring, 1), (.rightHamstring, 1)]),
            // Easing off back
            (3, [(.lowerBack, 1), (.upperBack, 1), (.leftArm, 1), (.rightArm, 1),
                 (.leftCalf, 1), (.rightCalf, 1)]),
            // Chest & legs combo
            (2, [(.chest, 2), (.leftQuad, 2), (.rightQuad, 1), (.shoulders, 1), (.core, 1)]),
            // Yesterday — moderate upper body focus
            (1, [(.shoulders, 2), (.chest, 1), (.upperBack, 2), (.leftArm, 1), (.rightArm, 1),
                 (.leftQuad, 2), (.rightQuad, 1)]),
            // Today — moderate legs, some upper
            (0, [(.leftQuad, 2), (.rightQuad, 1), (.shoulders, 1), (.lowerBack, 1),
                 (.leftCalf, 1), (.chest, 1)]),
        ]

        for entry in sorenessData {
            guard let date = calendar.date(byAdding: .day, value: -entry.daysAgo, to: today) else { continue }
            let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date

            let soreness = BodyRegionSoreness(date: noon)
            for (region, value) in entry.regions {
                soreness.setValue(value, for: region)
            }
            context.insert(soreness)
        }

        try? context.save()
        print("[Seed] Inserted \(dailyData.count) check-ins and \(sorenessData.count) body soreness entries")
    }
    #endif
}
