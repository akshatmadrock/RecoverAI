# RecoverAI — Empathetic Recovery Intelligence for Athletes

> **Apple Swift Student Challenge 2025 Submission**

RecoverAI is an iOS app that acts as a smart recovery companion for athletes. It combines AI-driven injury assessment, daily check-ins, mental health tracking, and a body heatmap to help you train smarter and recover faster.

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

- **AI-Powered Workout Verdict** — Logs daily soreness and uses Claude AI + Groq to decide: *Train, Modify, or Rest* — with reasoning
- **Conversational Check-In** — Natural language check-in via chat interface; AI extracts body region soreness automatically
- **Interactive Body Heatmap** — Visual body map showing soreness zones by region (front + back, left/right aware)
- **Mental Health Tracking** — Mood, sleep, stress, and motivation logging with trend visualization
- **Insights Dashboard** — Recovery trends, soreness history, and training load over time
- **Cycle Tracking** — Menstrual cycle phase awareness integrated into recovery recommendations (inclusive design)
- **Onboarding + Profiles** — Personalized setup with goals, sport type, and recovery preferences
- **Persistent Storage** — Full offline-first support via SwiftData

---

## Tech Stack

| Layer | Technology |
|-------|------------|
| UI | SwiftUI |
| Persistence | SwiftData |
| AI Verdict | Anthropic Claude API |
| AI Chat / Extraction | Groq API (LLaMA) |
| Platform | iOS 17+ |
| Language | Swift 5.9 |

---

## Architecture

```
RecoverAI/
├── Models/           # SwiftData models (CheckIn, WorkoutVerdict, BodyRegion, MentalHealthEntry, UserProfile)
├── Views/            # SwiftUI screens (Home, Verdict, BodyHeatmap, MentalHealth, History, Insights, Onboarding)
├── Components/       # Reusable UI (ChatBubble, MetricCard, BodyOutlineView, RecoveryBadge, AppTheme)
├── Services/         # AIService (Claude + Groq), HealthKitService, SorenessExtractionService
└── RecoverAIApp.swift
```

**Data Flow:**
1. User completes daily check-in via chat (`CheckInChatView`)
2. `SorenessExtractionService` uses Groq to parse free-text soreness into structured `BodyRegionSoreness`
3. `AIService` sends full profile + soreness data to Claude API to generate a `WorkoutVerdict`
4. Verdict (Train/Modify/Rest) + rationale stored in SwiftData and displayed in `VerdictView`
5. Historical data feeds `InsightsView` for trend analysis

---

## Setup

1. Clone the repo
2. Open `RecoverAI.xcodeproj` in Xcode 15+
3. Create a `Config.swift` (excluded from git) with your API keys:

```swift
// Config.swift — DO NOT COMMIT
enum Config {
    static let claudeAPIKey = "YOUR_ANTHROPIC_API_KEY"
    static let groqAPIKey = "YOUR_GROQ_API_KEY"
}
```

4. Select your target device (iPhone, iOS 17+)
5. Build & Run (`⌘R`)

> **Note:** API keys are required for AI features. The app will launch without them, but verdict generation and chat extraction will be disabled.

---

## Built By

**Akshat Gupta** — Incoming Apple SWE Intern (Summer 2026) · MS Computer Engineering, UCSD · ex-Arista Networks

[LinkedIn](https://linkedin.com/in/akshatmadrock) · [Portfolio](https://akshatmadrock.github.io)
