// RecoverAI
// SorenessExtractionService.swift
//
// Stateless service that builds AI extraction prompts and parses the resulting
// JSON into a typed BodyRegion → severity dictionary.
// Author: Akshat Gupta

import Foundation

// MARK: - SorenessExtractionError

/// Errors thrown by ``SorenessExtractionService/parse(response:)`` when the AI
/// response cannot be converted to valid soreness data.
enum SorenessExtractionError: Error, LocalizedError {
    /// The response string contained no JSON object (`{...}`) after stripping markdown.
    case noJSONFound
    /// A JSON-like string was found but `JSONSerialization` could not parse it.
    case invalidJSON

    var errorDescription: String? {
        switch self {
        case .noJSONFound: return "No JSON object found in response"
        case .invalidJSON: return "Failed to parse JSON"
        }
    }
}

// MARK: - SorenessExtractionService

/// Stateless namespace for converting AI-generated soreness JSON into typed Swift data.
///
/// The typical workflow is:
/// 1. Build a prompt with ``buildExtractionPrompt(messages:)``.
/// 2. Send the prompt to ``AIService/extractStructuredResponse(prompt:)``.
/// 3. Parse the raw response string with ``parse(response:)``.
///
/// The service is deliberately kept free of state and side effects so it can be
/// unit-tested without mocking any dependencies.
struct SorenessExtractionService {

    // MARK: - Parsing

    /// Parses an AI response string into a typed soreness dictionary.
    ///
    /// The parser is tolerant of common LLM output quirks:
    /// - Strips markdown code fences (` ```json ``` ` or ` ``` ``` `).
    /// - Locates the first `{...}` block even when surrounded by explanatory text.
    /// - Accepts `Int`, `Double`, or `NSNumber` values and converts them to `Int`.
    /// - Silently skips JSON keys that do not match any ``BodyRegion`` raw value.
    /// - Clamps severity values to the valid range [0, 3].
    /// - Returns an empty dictionary for empty or whitespace-only input (no error thrown).
    ///
    /// - Parameter response: Raw string returned by the AI extraction endpoint.
    /// - Returns: A dictionary mapping each mentioned ``BodyRegion`` to its severity
    ///   (0 = none, 1 = mild, 2 = moderate, 3 = severe).
    /// - Throws: ``SorenessExtractionError/noJSONFound`` if no `{...}` block exists,
    ///   or ``SorenessExtractionError/invalidJSON`` if the block cannot be deserialised.
    static func parse(response: String) throws -> [BodyRegion: Int] {
        let trimmed = response.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [:] }

        // Extract JSON string — strip markdown fences first, then find first {...}
        let jsonString = extractJSONString(from: trimmed)
        guard let jsonString else {
            throw SorenessExtractionError.noJSONFound
        }

        guard let data = jsonString.data(using: .utf8),
              let raw = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw SorenessExtractionError.invalidJSON
        }

        // Pre-build a lookup table so we match raw string keys in O(1) per entry
        let regionLookup = Dictionary(uniqueKeysWithValues: BodyRegion.allCases.map { ($0.rawValue, $0) })

        var result: [BodyRegion: Int] = [:]
        for (key, value) in raw {
            guard let region = regionLookup[key] else { continue } // skip unknown keys

            // Normalise numeric type — JSONSerialization may return Int, Double, or NSNumber
            let intValue: Int
            if let v = value as? Int {
                intValue = v
            } else if let v = value as? Double {
                intValue = Int(v)
            } else if let v = value as? NSNumber {
                intValue = v.intValue
            } else {
                continue // non-numeric value, skip
            }

            result[region] = min(max(intValue, 0), 3) // clamp to valid severity range
        }
        return result
    }

    // MARK: - Prompt Building

    /// Builds a structured extraction prompt from a check-in conversation transcript.
    ///
    /// The prompt instructs the AI to output *only* a JSON object mapping
    /// ``BodyRegion`` raw-value keys to integer severity scores (1–3).
    /// All valid region keys are included in the prompt so the model knows the
    /// exact vocabulary to use.
    ///
    /// - Parameter messages: An ordered array of `(role, content)` tuples representing
    ///   the check-in conversation. Role is typically `"user"` or `"assistant"`.
    /// - Returns: A fully-formed prompt string ready to pass to
    ///   ``AIService/extractStructuredResponse(prompt:)``.
    static func buildExtractionPrompt(messages: [(role: String, content: String)]) -> String {
        let transcript = messages.map { "\($0.role): \($0.content)" }.joined(separator: "\n")
        let allKeys = BodyRegion.allCases.map(\.rawValue).joined(separator: ", ")

        return """
        Analyze the following athlete check-in conversation and extract any mentioned body soreness or pain.

        Respond with ONLY a JSON object mapping body region keys to severity values.
        Severity: 1 = mild, 2 = moderate, 3 = severe.
        Only include regions that were explicitly mentioned as sore, painful, tight, or uncomfortable.
        If no soreness was mentioned, respond with {}.

        Valid keys: \(allKeys)

        Example response:
        {"leftQuad": 3, "lowerBack": 2, "shoulders": 1}

        Conversation transcript:
        \(transcript)
        """
    }

    // MARK: - Private Helpers

    /// Extracts the first well-formed JSON object substring from an arbitrary text string.
    ///
    /// First strips any surrounding markdown code fences, then scans for the outermost
    /// `{...}` pair. The approach handles the common case where an LLM wraps its JSON
    /// in a code block or adds explanatory prose before/after the object.
    ///
    /// - Parameter text: The raw text to search within.
    /// - Returns: The substring from the first `{` to the last `}`, or `nil` if no such
    ///   pair exists in the string.
    private static func extractJSONString(from text: String) -> String? {
        var cleaned = text

        // Strip markdown code fences (```json ... ``` or ``` ... ```)
        if let fenceRange = cleaned.range(of: "```(?:json)?\\s*", options: .regularExpression) {
            cleaned = String(cleaned[fenceRange.upperBound...])
            if let endFence = cleaned.range(of: "```") {
                cleaned = String(cleaned[..<endFence.lowerBound])
            }
        }

        // Locate outermost braces — firstIndex for open, lastIndex for close
        guard let openBrace  = cleaned.firstIndex(of: "{"),
              let closeBrace = cleaned.lastIndex(of: "}") else {
            return nil
        }

        return String(cleaned[openBrace...closeBrace])
    }
}
