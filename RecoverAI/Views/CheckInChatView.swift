import SwiftUI
import SwiftData

struct CheckInChatView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var checkIn: CheckIn
    @StateObject private var apiService = AIService.shared
    @State private var messageText = ""
    @State private var isLoading = false
    @State private var isExtractingSoreness = false
    @State private var showingMetricInput = false
    @State private var showingSummary = false
    @State private var bodyMapBannerMessage: String? = nil
    @FocusState private var isInputFocused: Bool

    @Query(sort: \CheckIn.date, order: .reverse) private var allCheckIns: [CheckIn]
    @Query(sort: \BodyRegionSoreness.date, order: .reverse) private var allSoreness: [BodyRegionSoreness]
    @Query(sort: \MentalHealthEntry.date, order: .reverse) private var mentalHealthEntries: [MentalHealthEntry]
    @Query private var profiles: [UserProfile]

    private var messages: [Message] {
        checkIn.messages
    }

    var body: some View {
        VStack(spacing: 0) {
            // Chat messages
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        if messages.isEmpty {
                            welcomeMessage
                                .padding(.top, 40)
                        }

                        ForEach(messages.sorted(by: { $0.timestamp < $1.timestamp })) { message in
                            ChatBubble(message: message)
                                .id(message.id)
                        }

                        if isLoading {
                            HStack {
                                TypingIndicator()
                                Spacer(minLength: 60)
                            }
                        }
                    }
                    .padding()
                }
                .onChange(of: messages.count) {
                    if let lastMessage = messages.sorted(by: { $0.timestamp < $1.timestamp }).last {
                        withAnimation {
                            proxy.scrollTo(lastMessage.id, anchor: .bottom)
                        }
                    }
                }
            }

            // Body map update banner
            if let bannerMessage = bodyMapBannerMessage {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.white)
                    Text(bannerMessage)
                        .font(.caption)
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.green.cornerRadius(8))
                .padding(.horizontal)
                .padding(.vertical, 4)
                .transition(.move(edge: .top).combined(with: .opacity))
            }

            // Mock mode banner
            if apiService.isUsingMockResponses {
                Text("Using mock responses — add API key for real AI")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
            }

            // Input bar
            HStack(spacing: 12) {
                TextField("How are you feeling?", text: $messageText)
                    .textFieldStyle(.roundedBorder)
                    .focused($isInputFocused)

                Button {
                    sendMessage()
                } label: {
                    Circle()
                        .fill(AppTheme.accentGradient)
                        .frame(width: 36, height: 36)
                        .overlay(
                            Image(systemName: "arrow.up")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                        )
                }
                .disabled(messageText.trimmingCharacters(in: .whitespaces).isEmpty || isLoading)
            }
            .padding()
            .background(Color(.systemBackground))
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Check In")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if !messages.isEmpty {
                    if isExtractingSoreness {
                        ProgressView()
                    } else {
                        Button("Finish") {
                            finishCheckIn()
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showingMetricInput) {
            MetricInputView(checkIn: checkIn) {
                showingMetricInput = false
                showingSummary = true
            }
        }
        .sheet(isPresented: $showingSummary) {
            CheckInSummaryView(checkIn: checkIn) {
                showingSummary = false
                dismiss()
            }
        }
    }

    private var welcomeMessage: some View {
        VStack(spacing: 16) {
            Image(systemName: "bubble.left.and.text.bubble.right.fill")
                .font(.system(size: 48))
                .foregroundStyle(.accent)

            Text("Start Your Check-In")
                .font(.title2.bold())

            Text("Tell me how you're feeling today — physically, mentally, or both. I'm here to help with your recovery.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }

    private func sendMessage() {
        let text = messageText.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }

        let userMessage = Message(content: text, isFromUser: true)
        checkIn.messages.append(userMessage)
        messageText = ""
        isLoading = true

        Task {
            do {
                let context = buildAthleteContext()
                let response = try await apiService.sendMessage(text, conversationHistory: messages, athleteContext: context)
                let aiMessage = Message(content: response, isFromUser: false)
                checkIn.messages.append(aiMessage)
            } catch {
                #if DEBUG
                print("[CheckInChat] Error: \(error.localizedDescription)")
                #endif
                let errorMessage = Message(content: "Error: \(error.localizedDescription)", isFromUser: false)
                checkIn.messages.append(errorMessage)
            }
            isLoading = false
        }
    }

    private func finishCheckIn() {
        storeLastAIInsight()
        isExtractingSoreness = true

        Task {
            await extractSorenessFromConversation()
            isExtractingSoreness = false
            showingMetricInput = true
        }
    }

    private func storeLastAIInsight() {
        let sorted = checkIn.messages.sorted { $0.timestamp < $1.timestamp }
        if let lastAI = sorted.last(where: { !$0.isFromUser }) {
            checkIn.aiInsight = lastAI.content
        }
    }

    private func extractSorenessFromConversation() async {
        let sortedMessages = checkIn.messages.sorted { $0.timestamp < $1.timestamp }
        let transcript = sortedMessages.map { msg -> (role: String, content: String) in
            (role: msg.isFromUser ? "Athlete" : "Coach", content: msg.content)
        }

        let prompt = SorenessExtractionService.buildExtractionPrompt(messages: transcript)

        do {
            let response = try await apiService.extractStructuredResponse(prompt: prompt)
            let sorenessMap = try SorenessExtractionService.parse(response: response)

            if !sorenessMap.isEmpty {
                updateBodyMap(with: sorenessMap)
                let regionCount = sorenessMap.count
                withAnimation {
                    bodyMapBannerMessage = "Updated body map based on your check-in (\(regionCount) region\(regionCount == 1 ? "" : "s"))"
                }
                // Auto-dismiss banner after 3 seconds
                Task {
                    try? await Task.sleep(for: .seconds(3))
                    withAnimation {
                        bodyMapBannerMessage = nil
                    }
                }
            }
        } catch {
            #if DEBUG
            print("[SorenessExtraction] Error: \(error.localizedDescription)")
            #endif
            // Silently continue — never block the check-in flow
        }
    }

    private func updateBodyMap(with sorenessMap: [BodyRegion: Int]) {
        let calendar = Calendar.current

        // Find or create today's BodyRegionSoreness
        let todaySoreness: BodyRegionSoreness
        if let existing = allSoreness.first(where: { calendar.isDateInToday($0.date) }) {
            todaySoreness = existing
        } else {
            todaySoreness = BodyRegionSoreness()
            modelContext.insert(todaySoreness)
        }

        // Only update AI-identified regions, preserve the rest
        for (region, severity) in sorenessMap {
            todaySoreness.setValue(severity, for: region)
        }
    }

    // MARK: - Athlete Context Builder

    private func buildAthleteContext() -> String {
        let calendar = Calendar.current
        let today = Date.now
        let sevenDaysAgo = calendar.date(byAdding: .day, value: -7, to: today) ?? today
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "MMM d"

        var sections: [String] = []

        // ATHLETE PROFILE
        if let profile = profiles.first {
            var profileParts: [String] = []
            if !profile.name.isEmpty { profileParts.append("Name: \(profile.name)") }
            if profile.age > 0 { profileParts.append("Age: \(profile.age)") }
            if !profile.athleteTypes.isEmpty { profileParts.append("Sports: \(profile.athleteTypes.joined(separator: ", "))") }
            if !profile.goalsList.isEmpty { profileParts.append("Goals: \(profile.goalsList.joined(separator: ", "))") }
            if !profileParts.isEmpty {
                sections.append("ATHLETE PROFILE:\n\(profileParts.joined(separator: ", "))")
            }
        }

        // TODAY'S CHECK-IN
        let todayCheckIn = allCheckIns.first { calendar.isDateInToday($0.date) }
        if let ci = todayCheckIn {
            let status = ci.recoveryStatus.label
            sections.append("""
            TODAY'S CHECK-IN:
            Sleep: \(ci.sleepQuality)/10, Energy: \(ci.energy)/10, Soreness: \(ci.soreness)/10, Mood: \(ci.mood)/10, Stress: \(ci.stressLevel)/10
            Overall Recovery Score: \(Int(ci.overallScore))% (\(status))
            """)
        }

        // BODY SORENESS MAP (today)
        let todaySoreness = allSoreness.first { calendar.isDateInToday($0.date) }
        if let soreness = todaySoreness {
            let severe = BodyRegion.allCases.filter { soreness.value(for: $0) == 3 }
            let moderate = BodyRegion.allCases.filter { soreness.value(for: $0) == 2 }
            let mild = BodyRegion.allCases.filter { soreness.value(for: $0) == 1 }

            var mapLines: [String] = ["BODY SORENESS MAP (today):"]
            if !severe.isEmpty { mapLines.append("Severe: \(severe.map(\.displayName).joined(separator: ", "))") }
            if !moderate.isEmpty { mapLines.append("Moderate: \(moderate.map(\.displayName).joined(separator: ", "))") }
            if !mild.isEmpty { mapLines.append("Mild: \(mild.map(\.displayName).joined(separator: ", "))") }
            if severe.isEmpty && moderate.isEmpty && mild.isEmpty {
                mapLines.append("All regions clear")
            }
            sections.append(mapLines.joined(separator: "\n"))
        }

        // MENTAL HEALTH (today)
        let todayMental = mentalHealthEntries.first { calendar.isDateInToday($0.date) }
        if let mh = todayMental {
            var mentalLines = [
                "MENTAL HEALTH (today):",
                "Mood: \(mh.moodScore)/10, Anxiety: \(mh.anxietyLevel)/10, Stress: \(mh.stressLevel)/10, Wellbeing: \(Int(mh.overallWellbeing))%"
            ]
            if !mh.tags.isEmpty { mentalLines.append("Tags: \(mh.tags.joined(separator: ", "))") }
            if !mh.journalEntry.isEmpty {
                let snippet = String(mh.journalEntry.prefix(100))
                mentalLines.append("Journal snippet: \"\(snippet)\"")
            }
            sections.append(mentalLines.joined(separator: "\n"))
        }

        // 7-DAY RECOVERY TREND
        let recentCheckIns = allCheckIns.filter { $0.date >= sevenDaysAgo }.sorted { $0.date < $1.date }
        if recentCheckIns.count >= 2 {
            let trendEntries = recentCheckIns.map { "\(dateFormatter.string(from: $0.date)): \(Int($0.overallScore))%" }
            let scores = recentCheckIns.map { Int($0.overallScore) }
            let avg = scores.reduce(0, +) / scores.count
            guard let first = scores.first, let last = scores.last else { return sections.joined(separator: "\n\n") }
            let change = last - first
            let trendLabel = change > 0 ? "Improving (+\(change)%)" : change < 0 ? "Declining (\(change)%)" : "Stable"
            sections.append("""
            7-DAY RECOVERY TREND:
            \(trendEntries.joined(separator: " | "))
            Average: \(avg)%, Trend: \(trendLabel)
            """)
        }

        // PERSISTENT SORENESS (past 7 days)
        let recentSoreness = allSoreness.filter { $0.date >= sevenDaysAgo }
        if !recentSoreness.isEmpty {
            let totalDays = recentSoreness.count
            var persistentParts: [String] = []
            for region in BodyRegion.allCases {
                let soreDays = recentSoreness.filter { $0.value(for: region) >= 2 }.count
                if soreDays >= 2 {
                    persistentParts.append("\(region.displayName): sore \(soreDays) of \(totalDays) days")
                }
            }
            if !persistentParts.isEmpty {
                sections.append("PERSISTENT SORENESS (past 7 days):\n\(persistentParts.joined(separator: "\n"))")
            }
        }

        // RECENT AI INSIGHTS
        let recentInsights = allCheckIns
            .filter { $0.date >= sevenDaysAgo && !$0.aiInsight.isEmpty }
            .sorted { $0.date > $1.date }
            .prefix(3)
        if !recentInsights.isEmpty {
            let insightLines = recentInsights.map { "- \(dateFormatter.string(from: $0.date)): \"\(String($0.aiInsight.prefix(100)))\"" }
            sections.append("RECENT AI INSIGHTS:\n\(insightLines.joined(separator: "\n"))")
        }

        return sections.joined(separator: "\n\n")
    }
}

