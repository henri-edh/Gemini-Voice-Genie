# PROJECT.md

## Overview

**Genie** is a sophisticated macOS voice assistant application that leverages Google's Gemini Live API to provide real-time voice conversations with AI. The application demonstrates advanced AI capabilities including multimodal AI (audio + visual), real-time interaction patterns, and specialized agent behaviors.

### Key Features

- **Real-time voice conversations** with Google Gemini AI using WebSocket streaming
- **Screen sharing capabilities** with visual context understanding
- **Multiple agent modes** (Search, Customer Support, Coding) with specialized functionalities
- **Live audio input/output** with advanced voice activity detection (VAD)
- **Client-side barge-in support** for natural interruptions during AI speech
- **Token usage tracking** for API monitoring
- **HTML preview window** for coding agent demonstrations

---

## Technology Stack

### Primary Technologies

| Technology | Purpose |
|------------|---------|
| **SwiftUI** | Modern declarative UI framework for the macOS interface |
| **Swift** | Primary programming language with async/await concurrency |
| **Google Gemini Live API** | Core AI service for voice and visual processing |
| **WebSocket** | Real-time bidirectional communication with Gemini |
| **ScreenCaptureKit** | macOS screen sharing functionality |
| **AVFoundation** | Audio capture, processing, and playback |
| **CoreAudio** | Low-level audio device management |

### Dependencies

- No external package managers (Swift Package Manager/CocoaPods required)
- Uses built-in macOS frameworks exclusively
- Leverages Apple's modern concurrency features (async/await, actors)

---

## Project Structure

```
/Users/henrijohnson/Projects/Gemini-Voice-Genie/
├── Genie.xcodeproj/              # Xcode project configuration
├── Genie/                        # Main application source code
│   ├── GenieApp.swift           # App entry point (SwiftUI App protocol)
│   ├── View Models/             # MVVM ViewModel classes
│   │   └── VoiceChatViewModel.swift
│   ├── Logic/                   # Core business logic
│   │   ├── AudioManager.swift           # Audio capture/playback
│   │   ├── ScreenCaptureManager.swift   # Screen sharing
│   │   ├── AgentConfiguration.swift      # Agent mode configs
│   │   ├── CustomerDataManager.swift    # Demo customer data
│   │   ├── XAISearchService.swift       # xAI search integration
│   │   └── Gemini Live Service/         # Gemini API wrapper
│   │       ├── GeminiLiveService.swift
│   │       ├── GeminiLiveService+Connection.swift
│   │       ├── GeminiLiveService+Handling.swift
│   │       ├── GeminiLiveService+Delegate.swift
│   │       └── GeminiModels.swift
│   ├── Views/                   # SwiftUI views
│   │   ├── ContentView.swift            # Main interface
│   │   ├── SettingsView.swift           # Configuration panel
│   │   ├── VoiceOrbView.swift           # Audio visualization
│   │   ├── TranscriptionView.swift      # Text display
│   │   ├── DisplayPickerView.swift      # Screen selection
│   │   ├── CustomerInfoPanelView.swift  # Customer service UI
│   │   └── HTMLPreviewWindow.swift      # Coding agent preview
│   └── Info.plist                 # App configuration
├── GenieTests/                   # Unit tests
└── GenieUITests/                # UI tests
```

---

## Key Components

### Core Services

#### 1. VoiceChatViewModel
**Location:** `Genie/View Models/VoiceChatViewModel.swift`

Central coordinator managing:
- Connection state with Gemini
- Audio manager coordination
- Screen capture integration
- Agent mode switching
- UI state management

#### 2. GeminiLiveService
**Location:** `Genie/Logic/Gemini Live Service/`

WebSocket-based API client split across multiple files:
- **GeminiLiveService.swift** - Main service interface
- **GeminiLiveService+Connection.swift** - Connection lifecycle
- **GeminiLiveService+Handling.swift** - Message handling
- **GeminiLiveService+Delegate.swift** - Delegate pattern
- **GeminiModels.swift** - Data models

Capabilities:
- Real-time audio streaming (16kHz PCM)
- Video frame transmission (JPEG)
- Function calling for tool integration
- Message serialization/deserialization

#### 3. AudioManager
**Location:** `Genie/Logic/AudioManager.swift`

Sophisticated audio handling with:
- Dual-engine architecture (capture + playback)
- Real-time audio level metering
- Sample rate conversion (16kHz input, 24kHz output)
- Device selection for input/output
- Client-side VAD with dynamic thresholding

#### 4. ScreenCaptureManager
**Location:** `Genie/Logic/ScreenCaptureManager.swift`

Screen sharing functionality:
- Multi-display support
- Real-time frame capture
- Display preview generation
- JPEG compression for transmission

### Agent Modes

| Agent | Description |
|-------|-------------|
| **Search Agent** | General-purpose assistant with web search tools |
| **Customer Service Agent** | Customer lookup, data management, product image search |
| **Coding Agent** | Web development with live HTML preview and real-time editing |

---

## External APIs

### Google Gemini Live API
- **Endpoint:** `generativelanguage.googleapis.com`
- **Protocol:** WebSocket with bidirectional streaming
- **Features:**
  - Real-time audio streaming (16-bit PCM, 16kHz)
  - Visual context understanding (JPEG frames)
  - Function calling capabilities
  - Native audio processing models

### xAI Search API (Optional)
- **Purpose:** Web search with agentic capabilities
- **Features:**
  - Web and X (Twitter) search
  - Citation and source attribution
  - Non-blocking function calls
  - Integration via Gemini function calling

---

## Data Flow

### Audio Input Flow
```
Microphone → AVAudioEngine → Converter (16kHz) → Buffer accumulation → Gemini API
```

### Audio Output Flow
```
Gemini API → WebSocket → AudioManager → AVAudioPlayerNode → Speakers
```

### Screen Sharing Flow
```
Screen → ScreenCaptureKit → JPEG compression → Gemini API → Visual processing
```

### Function Calling Flow
```
User request → Gemini → Function call → Local service → Response → Gemini → Audio output
```

### State Management
- SwiftUI `@Published` properties for UI updates
- `@AppStorage` for persistent settings
- Combine framework for reactive programming
- `@MainActor` annotation for UI thread safety

---

## Configuration

### Build Requirements
- **macOS 26.0 or later**
- **Xcode 26.0 or later**
- **Google Gemini API key** (required)
- **Screen recording permissions** (runtime)
- **Microphone permissions** (runtime)

### Configurable Options
| Setting | Description |
|---------|-------------|
| **API Keys** | Gemini API key (required), xAI API key (optional) |
| **Voice Selection** | 27 prebuilt voices from Google |
| **Model Selection** | Gemini 2.5 Native Audio models |
| **Audio Devices** | Custom input/output device selection |
| **Agent Mode** | Specialized AI behavior configurations |
| **Search Provider** | Gemini, xAI, or auto-selection |
| **Media Resolution** | Video quality settings |
| **Alpha Features** | Affective dialog, proactive audio |

---

## Build & Deploy

### Build Process
1. Open `Genie.xcodeproj` in Xcode
2. Set signing team and bundle identifier
3. Configure entitlements for microphone/screen recording
4. Build and run (Command + R)
5. Grant requested permissions when prompted

### Entitlements Required
```xml
<key>com.apple.security.device.audio-input</key>
<true/>
<key>com.apple.security.device.screen-recording</key>
<true/>
```

---

## Architectural Patterns

### Design Patterns Used

| Pattern | Implementation |
|---------|----------------|
| **MVVM** | Views bind to ViewModel; ViewModel manages state and logic |
| **Service Layer** | Dedicated services (Audio, Gemini, Screen) with clear interfaces |
| **Actor Pattern** | @MainActor for UI code; thread-safe audio processing |
| **Delegate Pattern** | GeminiLiveService uses delegates for event handling |

### Code Conventions

- **Naming:** PascalCase for types, camelCase for functions/variables
- **Error Handling:** Custom error enums with localized descriptions
- **Concurrency:** Heavy use of async/await with Result types
- **Memory:** Weak references in closures; proper resource cleanup

### Technical Decisions

1. **Dual Audio Engine Architecture** - Separate engines for capture/playback to avoid conflicts
2. **Client-Side VAD** - Hybrid approach with dynamic thresholding to prevent self-interruption
3. **WebSocket Streaming** - Persistent connection for low-latency interaction
4. **Modular Agent System** - Pluggable agent modes with tool-based extensibility

---

## Entry Points

### Application Entry
**File:** `Genie/GenieApp.swift`

Defines three windows:
1. Main voice interface window
2. HTML preview window (conditionally shown for coding agent)
3. Settings window

### Main Interface Flow
```
ContentView (UI) → VoiceChatViewModel (State) → GeminiLiveService (API) → AudioManager (Audio)
```

---

## License

This project is part of the Gemini-Voice-Genie repository.
