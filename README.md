# RecoverAI
### AI-powered recovery companion for serious athletes

RecoverAI is an iOS app that helps athletes make smarter training decisions by combining daily wellness check-ins with large language model reasoning. Athletes log how they feel — soreness, sleep, energy, mood, and stress — and the app returns a personalised verdict: **Train**, **Modify**, or **Rest**, backed by a detailed AI rationale. Built with SwiftUI and SwiftData, the app stores all data locally with no backend server required. Submitted to the **Apple Swift Student Challenge 2026**.

---

## Screenshots

<table>
  <tr>
    <td align="center"><img src="Screenshots/SS_Verdict_Tab_AI.png" width="200" alt="AI Verdict"/><br/><b>AI Verdict</b></td>
    <td align="center"><img src="Screenshots/SS_Verdict_tab.png" width="200" alt="Verdict Overview"/><br/><b>Verdict Overview</b></td>
    <td align="center"><img src="Screenshots/SS_Body_Tab.png" width="200" alt="Body Heatmap"/><br/><b>Body Heatmap</b></td>
    <td align="center"><img src="Screenshots/SS_Mental_Health.png" width="200" alt="Mental Health"/><br/><b>Mental Health</b></td>
  </tr>
</table>

---

## Features

- **AI Workout Verdict** — Groq (Llama 3.3 70B) or Google Gemini generates a daily `GO / MODIFY / REST` recommendation with coach-style reasoning grounded in the athlete's actual metrics.
- **Conversational Check-in** — Chat with the AI coach after logging metrics; the full conversation is persisted per session and used to extract soreness data automatically via a dedicated structured-extraction pass.
- **Interactive Body Heatmap** — Tap anatomical regions on a front/back body diagram to log soreness severity (mild / moderate / severe); the AI reads the resulting map as typed structured context.
- **Mental Health Tracking** — Dedicated mood and stress sliders treated as first-class recovery signals, surfaced in the verdict rationale alongside physical metrics.
- **Insights Dashboard** — Historical charts of each wellness metric, muscle-group soreness trends, and a rolling recovery-score timeline.
- **HealthKit Integration** — Opt-in cycle phase awareness surfaces menstrual cycle data to contextualise recovery recommendations for female athletes.
- **Offline-first / Mock Mode** — When no API key is configured the app switches to a keyword-based mock coach, keeping the full UI functional without network access.
- **XOR-obfuscated Key Storage** — API keys never appear as readable string literals in the compiled binary.
- **SwiftData Persistence** — All check-ins, messages, and the user profile are stored locally with cascade-delete relationships for clean teardown.

---

## Tech Stack

| Layer | Technology |
|---|---|
| UI | SwiftUI |
| Persistence | SwiftData (iOS 17+) |
| AI — primary | Groq API / Llama 3.3 70B Versatile |
| AI — fallback | Google Gemini 2.0 Flash |
| Health data | HealthKit |
| Language | Swift 5.9+ |
| Minimum deployment | iOS 17.0 |
| IDE | Xcode 15+ |

---

## Architecture

```
RecoverAI/
├── Models/
│   ├── CheckIn.swift          — SwiftData model: wellness metrics, AI insight, cascade messages
│   ├── WorkoutVerdict.swift   — GO / MODIFY / REST enum with color, icon, and subtitle
│   ├── UserProfile.swift      — SwiftData model: onboarding data and unit preferences
│   └── BodyRegion.swift       — Heatmap regions, muscle group grouping, front/back layout
│
├── Services/
│   ├── AIService.swift                — @MainActor singleton routing to Groq, Gemini, or mock
│   └── SorenessExtractionService.swift — Stateless prompt builder + tolerant JSON parser
│
├── Components/
│   └── (reusable SwiftUI views: sliders, verdict cards, heatmap overlays, chat bubbles, etc.)
│
├── Views/
│   └── (screen-level views: check-in flow, insights, heatmap, mental health, onboarding)
│
└── Config.swift               — API endpoints, model IDs, XOR obfuscation (gitignored)
```

**Data flow:**

1. Athlete completes a daily check-in by adjusting metric sliders and chatting with the AI coach (`CheckInChatView`).
2. On session close, `SorenessExtractionService` sends the conversation transcript to the AI with a strict JSON-only extraction prompt; the response is parsed into a `[BodyRegion: Int]` severity map.
3. `AIService` composes a full athlete context string (metrics + soreness map + profile) and calls the LLM to generate a `WorkoutVerdict` with rationale.
4. The verdict and all session data are persisted to SwiftData and displayed on the verdict card.
5. `InsightsView` queries historical `CheckIn` records to render trend charts and recovery-score timelines.

**Design principles:**
- **Offline-first** — SwiftData is the source of truth; all network calls are optional and fail gracefully.
- **Single-responsibility services** — `AIService` handles transport and provider selection; `SorenessExtractionService` handles prompt construction and response parsing. Neither layer imports SwiftUI.
- **No backend server** — The app calls LLM APIs directly from the device, appropriate for a personal wellness companion on free-tier keys.

---

## Setup & Configuration

### Prerequisites

- macOS 14 (Sonoma) or later
- Xcode 15.0 or later
- iOS 17+ device or simulator
- (Optional) A free [Groq API key](https://console.groq.com) and/or [Google AI Studio key](https://aistudio.google.com)

### Clone & Open

```bash
git clone https://github.com/akshatmadrock/RecoverAI.git
cd RecoverAI
open RecoverAI.xcodeproj
```

### Add API Keys

API keys live in `RecoverAI/Config.swift`, which is listed in `.gitignore` and is **never committed to source control**.

1. Create `RecoverAI/Config.swift` — use the documented struct as a template (the file includes full instructions as comments).
2. Replace the `plain` string literals in `obfuscatedGroqKey` and/or `obfuscatedGeminiKey` with your actual API key strings.
3. Build and run (`⌘R`).

If you skip this step, the app launches in **mock mode** — all AI responses are generated locally using keyword matching, and no network requests are made. Every feature of the UI remains functional.

> **Note:** For production use, API calls should be proxied through a secure backend server rather than called directly from the client. The current direct-call approach is intentional for a personal app submitted under the Swift Student Challenge constraints.

### HealthKit (optional)

Cycle phase tracking requires HealthKit read access for `HKCategoryTypeIdentifier.menstrualFlow`. The feature is opt-in during onboarding and can be toggled off at any time from the profile screen.

---

## Requirements

| Requirement | Minimum Version |
|---|---|
| iOS | 17.0 |
| Swift | 5.9 |
| Xcode | 15.0 |
| macOS (build host) | 14.0 (Sonoma) |

---

## Apple Swift Student Challenge 2026

RecoverAI was submitted to the **Apple Swift Student Challenge 2026**. The submission is a self-contained Xcode project targeting iPhone, demonstrating SwiftUI, SwiftData, HealthKit, and on-device LLM integration within the challenge's scope and size constraints.

---

## Built By

**Akshat Gupta** — Incoming Apple SWE Intern (Summer 2026) · MS Computer Engineering, UCSD · ex-Arista Networks

[LinkedIn](https://linkedin.com/in/akshatmadrock) · [Portfolio](https://akshatmadrock.github.io)

---

## License

This project is the personal work of Akshat Gupta and is shared for educational purposes. No license is granted for redistribution or commercial use without explicit permission.
