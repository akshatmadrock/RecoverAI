import Foundation

@MainActor
final class AIService: ObservableObject {
    static let shared = AIService()

    private let groqKey = Config.groqKey
    private let groqURL = Config.groqURL
    private let groqModel = Config.groqModel
    private let geminiKey = Config.geminiKey
    private let geminiURL = Config.geminiURL

    private let systemPrompt = """
    You are RecoverAI, a supportive AI recovery coach for athletes. Your role is to:
    - Help athletes track and understand their physical and mental recovery
    - Provide evidence-based recovery recommendations
    - Be empathetic and encouraging while being honest about rest needs
    - Ask follow-up questions to understand the athlete's state
    - Keep responses concise (2-3 sentences usually)
    - Flag concerning patterns and suggest professional help when appropriate

    Never provide medical diagnoses. You are a wellness companion, not a doctor.
    """

    private var useGroq: Bool {
        !groqKey.isEmpty && groqKey != "PASTE_GROQ_KEY_HERE"
    }

    var isUsingMockResponses: Bool {
        // Mock only if BOTH keys are missing
        let hasGemini = !geminiKey.isEmpty && geminiKey != "YOUR_API_KEY_HERE"
        return !useGroq && !hasGemini
    }

    private static let maxMessageLength = 5000
    private static let maxConversationMessages = 20
    private static let requestTimeoutSeconds: TimeInterval = 30

    private static func sanitize(_ text: String) -> String {
        String(text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .prefix(maxMessageLength))
    }

    func sendMessage(_ userMessage: String, conversationHistory: [Message], athleteContext: String? = nil) async throws -> String {
        if isUsingMockResponses {
            return generateMockResponse(for: userMessage)
        }

        let effectiveSystemPrompt = buildSystemPrompt(athleteContext: athleteContext)
        let recentHistory = Array(conversationHistory.suffix(Self.maxConversationMessages))

        if useGroq {
            return try await callGroqAPI(conversationHistory: recentHistory, systemPrompt: effectiveSystemPrompt)
        } else {
            return try await callGeminiAPI(conversationHistory: recentHistory, systemPrompt: effectiveSystemPrompt)
        }
    }

    func buildSystemPrompt(athleteContext: String?) -> String {
        guard let context = athleteContext, !context.isEmpty else {
            return systemPrompt
        }
        return """
        \(systemPrompt)

        Use the athlete data below to give specific, personalized advice. Reference their actual numbers, trends, and sore areas. Don't ask questions you already know the answer to from the data.

        \(context)
        """
    }

    // MARK: - Groq (OpenAI-compatible)

    private func callGroqAPI(conversationHistory: [Message], systemPrompt: String) async throws -> String {
        guard let url = URL(string: groqURL) else { throw APIError.invalidURL }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = Self.requestTimeoutSeconds
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(groqKey)", forHTTPHeaderField: "Authorization")

        var messages: [[String: String]] = [
            ["role": "system", "content": systemPrompt]
        ]
        for msg in conversationHistory {
            messages.append([
                "role": msg.isFromUser ? "user" : "assistant",
                "content": Self.sanitize(msg.content)
            ])
        }

        let body: [String: Any] = [
            "model": groqModel,
            "messages": messages,
            "max_tokens": 1024,
            "temperature": 0.7
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)

        #if DEBUG
        if let raw = String(data: data, encoding: .utf8) {
            print("[Groq] \(raw.prefix(500))")
        }
        #endif

        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let err = json["error"] as? [String: Any],
               let msg = err["message"] as? String {
                throw APIError.apiError(msg)
            }
            throw APIError.requestFailed
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let first = choices.first,
              let message = first["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw APIError.decodingFailed
        }
        return content
    }

    // MARK: - Gemini

    private func callGeminiAPI(conversationHistory: [Message], systemPrompt: String) async throws -> String {
        guard let url = URL(string: "\(geminiURL)?key=\(geminiKey)") else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = Self.requestTimeoutSeconds
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // conversationHistory already includes the latest user message
        var contents: [[String: Any]] = []
        for msg in conversationHistory {
            contents.append([
                "role": msg.isFromUser ? "user" : "model",
                "parts": [["text": Self.sanitize(msg.content)]]
            ])
        }

        let body: [String: Any] = [
            "contents": contents,
            "systemInstruction": [
                "role": "user",
                "parts": [["text": systemPrompt]]
            ],
            "generationConfig": [
                "maxOutputTokens": 1024,
                "temperature": 0.7
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await URLSession.shared.data(for: request)

        #if DEBUG
        if let raw = String(data: data, encoding: .utf8) {
            print("[Gemini] \(raw.prefix(500))")
        }
        #endif

        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let err = json["error"] as? [String: Any],
               let msg = err["message"] as? String {
                throw APIError.apiError(msg)
            }
            throw APIError.requestFailed
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = json["candidates"] as? [[String: Any]],
              let first = candidates.first,
              let content = first["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]],
              let firstPart = parts.first,
              let text = firstPart["text"] as? String else {
            throw APIError.decodingFailed
        }
        return text
    }

    // MARK: - Structured Extraction

    func extractStructuredResponse(prompt: String) async throws -> String {
        if isUsingMockResponses {
            return "{}"
        }

        let extractionSystemPrompt = "You are a data extraction assistant. Analyze the provided text and respond with valid JSON only. No explanations, no markdown, just the JSON object."

        // Create a single-turn message for extraction
        let singleMessage = Message(content: prompt, isFromUser: true)

        if useGroq {
            return try await callGroqAPI(conversationHistory: [singleMessage], systemPrompt: extractionSystemPrompt)
        } else {
            return try await callGeminiAPI(conversationHistory: [singleMessage], systemPrompt: extractionSystemPrompt)
        }
    }

    // MARK: - Mock

    private func generateMockResponse(for message: String) -> String {
        let lowered = message.lowercased()

        if lowered.contains("sleep") || lowered.contains("tired") {
            return "Sleep is crucial for recovery. Try to maintain a consistent sleep schedule and aim for 7-9 hours. How has your sleep quality been this week?"
        } else if lowered.contains("sore") || lowered.contains("pain") || lowered.contains("hurt") {
            return "Soreness can be normal after training, but persistent pain needs attention. Have you tried active recovery like light stretching or foam rolling? How long has this been going on?"
        } else if lowered.contains("stress") || lowered.contains("anxious") || lowered.contains("mental") {
            return "Mental recovery is just as important as physical. Consider incorporating mindfulness or breathing exercises into your routine. What's been causing the most stress lately?"
        } else if lowered.contains("good") || lowered.contains("great") || lowered.contains("better") {
            return "That's great to hear! Keep up the good work. Consistency in your recovery routine is key. What's been working well for you?"
        } else if lowered.contains("hello") || lowered.contains("hi") || lowered.contains("hey") {
            return "Hey! I'm RecoverAI, your recovery companion. How are you feeling today? Let's check in on your body and mind."
        } else {
            return "Thanks for sharing. Recovery is a holistic process - tell me more about how you're feeling physically and mentally. Are there specific areas you'd like to focus on?"
        }
    }
}

enum APIError: LocalizedError {
    case invalidURL
    case requestFailed
    case decodingFailed
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid API URL"
        case .requestFailed: return "API request failed"
        case .decodingFailed: return "Failed to decode response"
        case .apiError(let msg): return msg
        }
    }
}
