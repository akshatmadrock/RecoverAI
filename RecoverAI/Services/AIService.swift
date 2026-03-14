// RecoverAI
// AIService.swift
//
// Singleton service that routes chat and extraction requests to Groq or Gemini,
// with a keyword-based mock fallback when no API keys are configured.
// Author: Akshat Gupta

import Foundation

// MARK: - AIService

/// Centralised AI backend service used throughout RecoverAI.
///
/// ``AIService`` is a `@MainActor`-bound singleton (`AIService.shared`) that:
/// - Routes conversational messages to either the Groq (OpenAI-compatible) or
///   Google Gemini API depending on which key is configured.
/// - Falls back to deterministic mock responses when no keys are present —
///   enabling full UI testing without an internet connection or API account.
/// - Provides a separate ``extractStructuredResponse(prompt:)`` path for
///   single-turn JSON extraction tasks (e.g. soreness parsing).
///
/// API keys are read from ``Config`` at startup. To switch providers, set the
/// Groq key in `Config.swift`; Gemini is used automatically when Groq is absent.
@MainActor
final class AIService: ObservableObject {

    // MARK: - Singleton

    /// The shared instance used across the app.
    static let shared = AIService()

    // MARK: - Configuration

    private let groqKey   = Config.groqKey
    private let groqURL   = Config.groqURL
    private let groqModel = Config.groqModel
    private let geminiKey = Config.geminiKey
    private let geminiURL = Config.geminiURL

    /// Base system prompt injected into every conversation to define the AI persona.
    ///
    /// The prompt positions the model as a supportive recovery coach, not a medical
    /// professional, and instructs it to keep responses concise and evidence-based.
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

    // MARK: - Provider Selection

    /// `true` when a valid Groq API key is available.
    private var useGroq: Bool {
        !groqKey.isEmpty && groqKey != "PASTE_GROQ_KEY_HERE"
    }

    /// `true` when neither a Groq nor a Gemini key is configured.
    /// In this state all requests are answered by the local mock handler.
    var isUsingMockResponses: Bool {
        // Mock only if BOTH keys are missing
        let hasGemini = !geminiKey.isEmpty && geminiKey != "YOUR_API_KEY_HERE"
        return !useGroq && !hasGemini
    }

    // MARK: - Safety Limits

    /// Maximum characters accepted from any single message to prevent token overflow.
    private static let maxMessageLength = 5000
    /// Maximum number of previous messages included as conversation context.
    private static let maxConversationMessages = 20
    /// Network timeout applied to all outbound API requests.
    private static let requestTimeoutSeconds: TimeInterval = 30

    // MARK: - Input Sanitisation

    /// Trims whitespace and truncates the input to ``maxMessageLength`` characters.
    ///
    /// Applied to every message before it is serialised into a request body,
    /// guarding against accidental or malicious oversized payloads.
    ///
    /// - Parameter text: Raw message string from the user or conversation history.
    /// - Returns: A sanitised, length-capped copy of the input.
    private static func sanitize(_ text: String) -> String {
        String(text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .prefix(maxMessageLength))
    }

    // MARK: - Public Interface

    /// Sends a user message to the configured AI backend and returns the assistant reply.
    ///
    /// The method selects the appropriate backend (Groq → Gemini → mock) at call time,
    /// injects an athlete-specific system prompt when context is supplied, and trims
    /// the conversation history to the most recent ``maxConversationMessages`` entries.
    ///
    /// - Parameters:
    ///   - userMessage: The latest message typed by the athlete. (Unused directly here —
    ///     it is expected to already be appended to `conversationHistory` by the caller.)
    ///   - conversationHistory: Full ordered message history for this check-in session.
    ///   - athleteContext: Optional string describing the athlete's current recovery data,
    ///     appended to the system prompt to enable personalised advice.
    /// - Returns: The assistant's reply as a plain `String`.
    /// - Throws: ``APIError`` if the network request fails or the response cannot be decoded.
    func sendMessage(_ userMessage: String, conversationHistory: [Message], athleteContext: String? = nil) async throws -> String {
        if isUsingMockResponses {
            return generateMockResponse(for: userMessage)
        }

        let effectiveSystemPrompt = buildSystemPrompt(athleteContext: athleteContext)
        // Limit context window to avoid exceeding model token limits
        let recentHistory = Array(conversationHistory.suffix(Self.maxConversationMessages))

        if useGroq {
            return try await callGroqAPI(conversationHistory: recentHistory, systemPrompt: effectiveSystemPrompt)
        } else {
            return try await callGeminiAPI(conversationHistory: recentHistory, systemPrompt: effectiveSystemPrompt)
        }
    }

    /// Builds the effective system prompt, optionally appending athlete-specific recovery data.
    ///
    /// When `athleteContext` is provided, the prompt instructs the model to reference the
    /// athlete's actual numbers and avoid asking questions it can already answer from the data.
    ///
    /// - Parameter athleteContext: Formatted string of the athlete's current metrics and trends,
    ///   or `nil` / empty string to use the base prompt only.
    /// - Returns: The complete system prompt string to be sent as the `"system"` role message.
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

    /// Calls the Groq chat completions endpoint using the OpenAI-compatible message format.
    ///
    /// Constructs a `POST` request with the system prompt as the first message, followed by
    /// the sanitised conversation history. Logs a truncated raw response in `DEBUG` builds.
    ///
    /// - Parameters:
    ///   - conversationHistory: Trimmed message history to send as context.
    ///   - systemPrompt: The effective system prompt string.
    /// - Returns: The assistant's reply text extracted from `choices[0].message.content`.
    /// - Throws: ``APIError/invalidURL``, ``APIError/requestFailed``, ``APIError/apiError(_:)``,
    ///   or ``APIError/decodingFailed`` depending on the failure mode.
    private func callGroqAPI(conversationHistory: [Message], systemPrompt: String) async throws -> String {
        guard let url = URL(string: groqURL) else { throw APIError.invalidURL }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = Self.requestTimeoutSeconds
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(groqKey)", forHTTPHeaderField: "Authorization")

        // Build the messages array: system prompt first, then alternating user/assistant turns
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
            "model":      groqModel,
            "messages":   messages,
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
            // Try to surface the API's own error message for easier debugging
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let err = json["error"] as? [String: Any],
               let msg = err["message"] as? String {
                throw APIError.apiError(msg)
            }
            throw APIError.requestFailed
        }

        // Navigate the OpenAI response shape: choices → [0] → message → content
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

    /// Calls the Google Gemini `generateContent` endpoint.
    ///
    /// Uses Gemini's `contents` / `systemInstruction` request shape, which differs from
    /// the OpenAI format used by Groq. Logs a truncated raw response in `DEBUG` builds.
    ///
    /// - Parameters:
    ///   - conversationHistory: Trimmed message history. User messages map to `"user"` role;
    ///     assistant messages map to Gemini's `"model"` role.
    ///   - systemPrompt: The effective system prompt injected via `systemInstruction`.
    /// - Returns: The generated text from `candidates[0].content.parts[0].text`.
    /// - Throws: ``APIError/invalidURL``, ``APIError/requestFailed``, ``APIError/apiError(_:)``,
    ///   or ``APIError/decodingFailed`` depending on the failure mode.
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
                "role":  msg.isFromUser ? "user" : "model",
                "parts": [["text": Self.sanitize(msg.content)]]
            ])
        }

        let body: [String: Any] = [
            "contents": contents,
            "systemInstruction": [
                "role":  "user",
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

        // Navigate the Gemini response shape: candidates → [0] → content → parts → [0] → text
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

    /// Sends a single-turn extraction prompt and returns the raw response string.
    ///
    /// Used by ``SorenessExtractionService`` to ask the AI to output a JSON object
    /// describing which body regions are sore. A specialised system prompt instructs
    /// the model to respond with valid JSON only (no markdown, no explanation).
    ///
    /// - Parameter prompt: The fully-formed extraction prompt (see
    ///   ``SorenessExtractionService/buildExtractionPrompt(messages:)``).
    /// - Returns: A raw string expected to contain a JSON object, or `"{}"` in mock mode.
    /// - Throws: ``APIError`` variants on network or decoding failure.
    func extractStructuredResponse(prompt: String) async throws -> String {
        if isUsingMockResponses {
            return "{}"
        }

        let extractionSystemPrompt = "You are a data extraction assistant. Analyze the provided text and respond with valid JSON only. No explanations, no markdown, just the JSON object."

        // Single-turn request — wrap the prompt as the sole user message
        let singleMessage = Message(content: prompt, isFromUser: true)

        if useGroq {
            return try await callGroqAPI(conversationHistory: [singleMessage], systemPrompt: extractionSystemPrompt)
        } else {
            return try await callGeminiAPI(conversationHistory: [singleMessage], systemPrompt: extractionSystemPrompt)
        }
    }

    // MARK: - Mock Fallback

    /// Returns a canned coaching response based on keyword matching in the user's message.
    ///
    /// Activated when ``isUsingMockResponses`` is `true` (i.e. no API keys are configured).
    /// Covers the most common check-in topics so the UI remains fully functional during
    /// development or demos without network access.
    ///
    /// - Parameter message: The user's raw message string.
    /// - Returns: A relevant pre-written coaching response.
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

// MARK: - APIError

/// Errors that can be thrown by ``AIService`` during API communication.
enum APIError: LocalizedError {
    /// The configured API URL string could not be parsed into a valid `URL`.
    case invalidURL
    /// The HTTP request completed but returned a non-200 status code.
    case requestFailed
    /// The response body could not be decoded into the expected JSON structure.
    case decodingFailed
    /// The API returned an error payload; the associated value is the server's message.
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:        return "Invalid API URL"
        case .requestFailed:     return "API request failed"
        case .decodingFailed:    return "Failed to decode response"
        case .apiError(let msg): return msg
        }
    }
}
