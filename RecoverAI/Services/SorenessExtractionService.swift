import Foundation

enum SorenessExtractionError: Error, LocalizedError {
    case noJSONFound
    case invalidJSON

    var errorDescription: String? {
        switch self {
        case .noJSONFound: return "No JSON object found in response"
        case .invalidJSON: return "Failed to parse JSON"
        }
    }
}

struct SorenessExtractionService {

    /// Parses AI response text into a dictionary of BodyRegion → severity (0-3).
    /// Handles markdown code fences, surrounding text, unknown keys, and float values.
    /// Returns empty dict for empty/whitespace-only input.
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

        // Build lookup from rawValue → BodyRegion
        let regionLookup = Dictionary(uniqueKeysWithValues: BodyRegion.allCases.map { ($0.rawValue, $0) })

        var result: [BodyRegion: Int] = [:]
        for (key, value) in raw {
            guard let region = regionLookup[key] else { continue } // skip unknown keys

            let intValue: Int
            if let v = value as? Int {
                intValue = v
            } else if let v = value as? Double {
                intValue = Int(v)
            } else if let v = value as? NSNumber {
                intValue = v.intValue
            } else {
                continue
            }

            result[region] = min(max(intValue, 0), 3) // clamp 0-3
        }
        return result
    }

    /// Builds a prompt instructing the AI to extract body soreness from a conversation transcript.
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

    // MARK: - Private

    private static func extractJSONString(from text: String) -> String? {
        var cleaned = text

        // Strip markdown code fences (```json ... ``` or ``` ... ```)
        if let fenceRange = cleaned.range(of: "```(?:json)?\\s*", options: .regularExpression) {
            cleaned = String(cleaned[fenceRange.upperBound...])
            if let endFence = cleaned.range(of: "```") {
                cleaned = String(cleaned[..<endFence.lowerBound])
            }
        }

        // Find first { ... } block
        guard let openBrace = cleaned.firstIndex(of: "{"),
              let closeBrace = cleaned.lastIndex(of: "}") else {
            return nil
        }

        return String(cleaned[openBrace...closeBrace])
    }
}
