# PROJECT.md

## Overview

**Genie** is a cross-platform voice assistant application (macOS & iOS) that leverages Google's Gemini Live API to provide real-time voice conversations with AI. The iOS app features both voice-centric and modern chat-based interfaces with comprehensive RAG (Retrieval-Augmented Generation) integration, while the macOS app focuses on voice interaction with screen sharing.

### Key Features (iOS)
- **Dual UI modes** - Modern chat-based interface and voice-centric interface
- **Real-time voice conversations** with Google Gemini AI using WebSocket streaming
- **Live mode** - Bi-directional voice chat with VAD and barge-in support
- **Dictation** - Voice-to-text with system speech recognition
- **Text chat** - Full message history with persistent storage
- **Speaker toggle** - Dynamic audio routing (speaker/earpiece)
- **Multiple agent modes** (Search, Customer Service, Coding) with specialized functionalities
- **RAG integration** - Local and cloud-based knowledge base with Supabase
- **Embeddable SDK** - Framework for third-party app integration
- **Media sharing** - Photo and document attachment support

### Key Features (macOS)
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
| **SwiftUI** | Modern declarative UI framework for iOS and macOS interfaces |
| **Swift** | Primary programming language with async/await concurrency |
| **Google Gemini Live API** | Core AI service for voice and visual processing |
| **WebSocket** | Real-time bidirectional communication with Gemini |
| **AVFoundation** | Audio capture, processing, and playback (iOS/macOS) |
| **CoreAudio** | Low-level audio device management (macOS) |
| **SwiftData** | Persistent storage for conversation history (iOS) |
| **PhotosUI** | Photo picker integration (iOS) |
| **ScreenCaptureKit** | macOS screen sharing functionality |

### Dependencies

- **iOS**: No external package managers required; uses built-in iOS frameworks
- **macOS**: No external package managers required; uses built-in macOS frameworks
- **Shared**: Leverages Apple's modern concurrency features (async/await, actors)

---

## Project Structure

```
/Users/henrijohnson/Projects/Gemini-Voice-Genie/
├── Genie.xcodeproj/              # Xcode project configuration
│
├── Shared/                       # Shared code between iOS and macOS
│   ├── Logic/                    # Core business logic
│   │   ├── AgentConfiguration.swift      # Agent mode configs
│   │   ├── CustomerDataManager.swift    # Demo customer data
│   │   ├── XAISearchService.swift       # xAI search integration
│   │   └── Gemini Live Service/         # Gemini API wrapper
│   │       ├── GeminiLiveService.swift
│   │       ├── GeminiLiveService+Connection.swift
│   │       ├── GeminiLiveService+Handling.swift
│   │       ├── GeminiLiveService+Delegate.swift
│   │       └── GeminiModels.swift
│   ├── Models/                   # Shared data models
│   │   └── GeminiModels.swift
│   ├── Protocols/                # Shared protocols
│   │   ├── AudioManaging.swift
│   │   └── MediaSharing.swift
│   └── Extensions/               # Shared extensions
│
├── Genie-iOS/                    # iOS application source code
│   ├── Genie_iOSApp.swift        # iOS app entry point
│   ├── iOSVoiceChatViewModel.swift # iOS ViewModel (671 lines)
│   ├── iOSAudioManager.swift     # iOS audio capture/playback (444 lines)
│   ├── PhotoDocumentManager.swift # Photo/document picker (250 lines)
│   ├── Models/                   # SwiftData models
│   │   └── ConversationModels.swift
│   ├── Views/                    # SwiftUI views
│   │   ├── ChatBased/            # New chat-based UI
│   │   │   ├── ChatBasedVoiceChatView.swift
│   │   │   ├── ChatMessage.swift
│   │   │   ├── Components/
│   │   │   │   ├── ChatHeader.swift
│   │   │   │   ├── ChatMessageList.swift
│   │   │   │   ├── ChatMessageBubble.swift
│   │   │   │   ├── ChatQuickActions.swift
│   │   │   │   ├── ChatInputBar.swift
│   │   │   │   ├── VoiceActionButton.swift
│   │   │   │   ├── SendActionButton.swift
│   │   │   │   └── ChatAttachmentButton.swift
│   │   │   └── Styles/
│   │   │       └── ChatDesignTokens.swift
│   │   ├── Components/           # Reusable UI components
│   │   │   ├── iOSVoiceOrbView.swift
│   │   │   ├── TextInputBar.swift
│   │   │   ├── VoiceToTextButton.swift
│   │   │   └── InteractiveVoiceButton.swift
│   │   ├── iOSVoiceChatView.swift # Original voice-centric UI
│   │   ├── Settings/
│   │   │   └── IOSSettingsView.swift
│   │   └── History/
│   │       └── ConversationHistoryView.swift
│   ├── Logic/                    # iOS-specific services
│   │   ├── ConversationHistoryManager.swift
│   │   └── RAG/                  # RAG integration services
│   │       ├── RAGService.swift
│   │       ├── SupabaseRAGService.swift
│   │       ├── RAGKnowledgeService.swift
│   │       ├── WebScraper.swift
│   │       └── YouTubeTranscriber.swift
│   ├── SDK/                      # Embeddable SDK framework
│   │   ├── GenieSDK.swift
│   │   ├── GenieConfiguration.swift
│   │   ├── GenieDelegate.swift
│   │   └── GenieChatView.swift
│   └── Assets.xcassets/           # iOS assets
│
├── Genie/                        # macOS application source code
│   ├── GenieApp.swift           # macOS app entry point
│   ├── View Models/             # MVVM ViewModel classes
│   │   └── VoiceChatViewModel.swift
│   ├── Logic/                   # macOS-specific logic
│   │   ├── AudioManager.swift           # Audio capture/playback
│   │   ├── ScreenCaptureManager.swift   # Screen sharing
│   │   └── HTMLContentManager.swift     # HTML content handling
│   ├── Views/                   # SwiftUI views
│   │   ├── ContentView.swift            # Main interface
│   │   ├── SettingsView.swift           # Configuration panel
│   │   ├── VoiceOrbView.swift           # Audio visualization
│   │   ├── TranscriptionView.swift      # Text display
│   │   ├── DisplayPickerView.swift      # Screen selection
│   │   ├── CustomerInfoPanelView.swift  # Customer service UI
│   │   └── HTMLPreviewWindow.swift      # Coding agent preview
│   └── Info.plist               # App configuration
│
└── GenieTests/                   # Unit tests
```

---

## iOS Architecture

### View Layer

**Chat-Based Views** (`Views/ChatBased/`)
- Modern chat interface with message bubbles, quick actions, and text input
- Design token-based styling system for consistent UI
- Header with avatar, status, speaker toggle, settings, and connection controls
- Input bar with attachment, dictation, and live voice mode

**Voice-Centric Views**
- Original UI with animated voice orb and audio visualizers
- Real-time transcription display
- Voice controls with VAD feedback

**Settings & History**
- Comprehensive settings for API keys, voices, models, and agent modes
- Conversation history with SwiftData persistence

### ViewModel Layer

**iOSVoiceChatViewModel** (671 lines)
- Central coordinator for all iOS-specific functionality
- Manages connection state, audio levels, transcription, and messages
- Integrates with Gemini service, audio manager, and media manager
- Handles live mode, dictation, and speaker routing

### Service Layer

**iOSAudioManager** (444 lines)
- Real-time audio capture at 16kHz for Gemini API
- Audio playback at 24kHz from Gemini responses
- Client-side VAD with configurable thresholds
- Speaker/earpiece output routing
- Bluetooth device support

**PhotoDocumentManager** (250 lines)
- PHPickerViewController for photo selection
- UIDocumentPickerViewController for documents
- Image compression and format handling

**RAG Services**
- Local document indexing (PDF, TXT, MD)
- Website scraping and YouTube transcription
- OpenAI embedding integration
- Supabase vector database support

### Data Layer

**SwiftData Models**
- `Conversation`: ID, title, agent mode, timestamps, messages, token count
- `Message`: ID, role (user/assistant/system), content, timestamp
- Automatic persistence with change tracking

### SDK Layer

**GenieSDK**
- SwiftUI integration: `GenieSDK.chatView()`
- UIKit integration: `GenieViewController`
- Delegate pattern for event callbacks
- Multiple presentation modes (sheet, fullscreen, bottom sheet)

**GenieConfiguration**
- API key, theme, agent mode, voice selection
- System prompts and presentation styles

**GenieChatView**
- Embeddable chat interface with minimized/expanded states
- Theme support and auto-connection handling

---

## Key Components

### Shared Services

#### 1. GeminiLiveService
**Location:** `Shared/Logic/Gemini Live Service/`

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

### iOS Services

#### 2. iOSVoiceChatViewModel
**Location:** `Genie-iOS/iOSVoiceChatViewModel.swift` (671 lines)

Central coordinator managing:
- Connection state with Gemini
- Audio manager coordination
- Media picker integration
- Agent mode switching
- Live mode, dictation, and speaker routing
- Conversation message history
- UI state management

**Key Published Properties:**
- `inputLevel`, `outputLevel` - Audio level meters
- `isModelSpeaking`, `lastTranscription` - Transcription state
- `isLiveModeActive`, `isDictating` - Feature flags
- `isSpeakerOutput` - Audio routing state
- `conversationMessages` - Chat history array
- `isSearching`, `searchType` - Search status

#### 3. iOSAudioManager
**Location:** `Genie-iOS/iOSAudioManager.swift` (444 lines)

Sophisticated audio handling with:
- Real-time audio capture at 16kHz for Gemini API
- Audio playback at 24kHz from Gemini responses
- Client-side VAD with configurable thresholds
- Speaker/earpiece output routing
- Bluetooth device support
- Permission handling for microphone access

#### 4. PhotoDocumentManager
**Location:** `Genie-iOS/PhotoDocumentManager.swift` (250 lines)

Media sharing functionality:
- PHPickerViewController for photo selection
- UIDocumentPickerViewController for documents
- Image compression (max 5MB)
- Support for PDF, images, and documents

#### 5. RAG Services

**RAGService** - Local document indexing (PDF, TXT, MD), website scraping, YouTube transcription
**SupabaseRAGService** - Cloud-based RAG with Supabase Vector Database
**RAGKnowledgeService** - Document processing, embeddings, local vector store

### macOS Services

#### 6. VoiceChatViewModel (macOS)
**Location:** `Genie/View Models/VoiceChatViewModel.swift`

Central coordinator managing:
- Connection state with Gemini
- Audio manager coordination
- Screen capture integration
- Agent mode switching
- UI state management

#### 7. AudioManager (macOS)
**Location:** `Genie/Logic/AudioManager.swift`

Sophisticated audio handling with:
- Dual-engine architecture (capture + playback)
- Real-time audio level metering
- Sample rate conversion (16kHz input, 24kHz output)
- Device selection for input/output
- Client-side VAD with dynamic thresholding

#### 8. ScreenCaptureManager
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
| **Customer Service Agent** | Customer lookup, data management, product image search, RAG integration |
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

### Supabase Vector Database (Optional)
- **Purpose:** Cloud-based RAG knowledge base
- **Features:**
  - Vector similarity search
  - Custom endpoint integration
  - Embedding generation and storage

---

## Data Flow

### iOS Audio Input Flow
```
Microphone → AVAudioEngine → Converter (16kHz) → Buffer accumulation → Gemini API
```

### iOS Audio Output Flow
```
Gemini API → WebSocket → iOSAudioManager → AVAudioPlayerNode → Speakers/Earpiece
```

### macOS Audio Input Flow
```
Microphone → AVAudioEngine → Converter (16kHz) → Buffer accumulation → Gemini API
```

### macOS Audio Output Flow
```
Gemini API → WebSocket → AudioManager → AVAudioPlayerNode → Speakers
```

### Screen Sharing Flow (macOS)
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
- SwiftData for conversation persistence (iOS)
- Combine framework for reactive programming
- `@MainActor` annotation for UI thread safety

---

## Configuration

### Build Requirements
- **iOS 17.0 or later**
- **macOS 15.0 or later**
- **Xcode 16.0 or later**
- **Google Gemini API key** (required)
- **Screen recording permissions** (macOS, runtime)
- **Microphone permissions** (runtime)
- **Photo library permissions** (iOS, runtime)

### Configurable Options
| Setting | Description |
|---------|-------------|
| **API Keys** | Gemini API key (required), xAI API key (optional), OpenAI API key (RAG) |
| **Voice Selection** | 27 prebuilt voices from Google |
| **Model Selection** | Gemini 2.5 Native Audio models |
| **Audio Devices** | Custom input/output device selection (macOS) |
| **Speaker Output** | Speaker/earpiece toggle (iOS) |
| **Agent Mode** | Specialized AI behavior configurations |
| **Search Provider** | Gemini, xAI, or auto-selection |
| **Media Resolution** | Video quality settings |
| **Alpha Features** | Affective dialog, proactive audio |
| **RAG Settings** | Local/cloud RAG, endpoint configuration |

---

## Build & Deploy

### Build Process
1. Open `Genie.xcodeproj` in Xcode
2. Select target scheme (Genie-iOS or Genie)
3. Set signing team and bundle identifier
4. Configure entitlements
5. Build and run (Command + R)
6. Grant requested permissions when prompted

### iOS Entitlements Required
```xml
<key>NSMicrophoneUsageDescription</key>
<string>Required for voice conversations</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Required for sharing photos</string>
```

### macOS Entitlements Required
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
| **Service Layer** | Dedicated services (Audio, Gemini, RAG) with clear interfaces |
| **Actor Pattern** | @MainActor for UI code; thread-safe audio processing |
| **Delegate Pattern** | GeminiLiveService and GenieSDK use delegates for event handling |
| **Observer Pattern** | Combine publishers for reactive state management |

### Code Conventions

- **Naming:** PascalCase for types, camelCase for functions/variables
- **Error Handling:** Custom error enums with localized descriptions
- **Concurrency:** Heavy use of async/await with Result types
- **Memory:** Weak references in closures; proper resource cleanup

### Technical Decisions

1. **Dual Audio Engine Architecture** (macOS) - Separate engines for capture/playback to avoid conflicts
2. **Client-Side VAD** - Hybrid approach with dynamic thresholding to prevent self-interruption
3. **WebSocket Streaming** - Persistent connection for low-latency interaction
4. **Modular Agent System** - Pluggable agent modes with tool-based extensibility
5. **SwiftData for iOS** - Native persistence with automatic change tracking
6. **Shared Logic Layer** - Common code shared between iOS and macOS targets

---

## Latency Optimizations

### Overview
Comprehensive optimizations implemented across the iOS app to achieve ultra-low latency voice interactions.

**Total Potential Savings: ~1,170ms**
- Expected response time reduced from **1.5-2.5 seconds** to **300-500ms** after user stops speaking

---

### Server-Side VAD Optimizations (Biggest Impact!)
**File:** `Shared/Logic/Gemini Live Service/GeminiLiveService+Connection.swift`

| Setting | Before | After | Savings |
|---------|--------|-------|---------|
| `silenceDurationMs` | 1000ms (default) | 300ms | **700ms** |
| `prefixPaddingMs` | 300ms (default) | 50ms | **250ms** |
| `startOfSpeechSensitivity` | Default | `START_SENSITIVITY_HIGH` | Immediate detection |
| `endOfSpeechSensitivity` | Default | `END_SENSITIVITY_HIGH` | Quick end detection |

**Configuration:**
```swift
realtimeInputConfig: GeminiSessionConfig.RealtimeInputConfig(
    automaticActivityDetection: GeminiSessionConfig.RealtimeInputConfig.AutomaticActivityDetection(
        disabled: false,
        startOfSpeechSensitivity: "START_SENSITIVITY_HIGH",
        endOfSpeechSensitivity: "END_SENSITIVITY_HIGH",
        prefixPaddingMs: 50,
        silenceDurationMs: 300
    )
)
```

**Server VAD Savings: ~950ms**

---

### Audio Capture Pipeline Optimizations
**File:** `Genie-iOS/iOSAudioManager.swift`

| Setting | Before | After | Savings |
|---------|--------|-------|---------|
| `minSendSize` (buffer) | 3200 bytes (100ms) | 320 bytes (10ms) | **90ms** |
| Capture buffer | 50ms | 20ms | **30ms** |
| IO buffer duration | 5ms | 2ms | **3ms** |
| Level metering interval | 100ms | 50ms | More responsive UI |
| Main thread sync | Yes (blocking) | No | Reduced blocking |

**Ultra-Small Buffer Configuration:**
```swift
// 10ms chunks for ultra-low latency streaming
private let minSendSize = 320  // 320 bytes = 10ms of 16kHz 16-bit mono audio

// 2ms I/O buffer - practical minimum on iOS
try session.setPreferredIOBufferDuration(0.002)

// 20ms capture buffer
let bufferSize = AVAudioFrameCount(hardwareFormat.sampleRate * 0.02)
```

**Audio Pipeline Savings: ~123ms**

---

### Client-Side VAD Optimizations
**File:** `Genie-iOS/iOSVoiceChatViewModel.swift`

| Setting | Before | After | Benefit |
|---------|--------|-------|---------|
| `speechThreshold` | 15% | 10% | More sensitive detection |
| `silenceDuration` | 400ms | 300ms | Matches server timing |
| `bargeInDuration` | 800ms | 600ms | Faster interruption |

**Barge-In Optimization:**
```swift
private let speechThreshold: Float = 0.10  // 10% = sensitive detection
private let bargeInFactor: Float = 0.8     // Scale threshold during AI speech
private let silenceDuration: TimeInterval = 0.3  // 300ms to end turn
private let bargeInDuration: TimeInterval = 0.6   // 600ms to interrupt
```

---

### WebSocket Optimizations
**File:** `Shared/Logic/Gemini Live Service/GeminiLiveService.swift`

- **Pre-created static `JSONEncoder`** - Avoids allocation overhead per message
- **Removed print statements** from hot path for reduced blocking

---

### Visual Feedback - Animated Waveform
**File:** `Genie-iOS/Views/ChatBased/Components/ChatInputBar.swift`

**Features:**
- **60fps animation** using `TimelineView` for smooth visual feedback
- **Green pulsing ring** when voice is detected above threshold
- **Animated waveform bars** (5 bars with sine wave pattern)
- **Button color states:**
  - Gray = Disconnected
  - Blue = Connected (idle)
  - Green = Voice detected
- **Smooth transitions** with `easeIn`/`easeOut` animations

**Animation Code:**
```swift
struct LiveWaveformView: View {
    let isVoiceDetected: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1/60)) { timeline in
            HStack(spacing: 2) {
                ForEach(0..<5) { index in
                    WaveformBar(
                        index: index,
                        isActive: isVoiceDetected,
                        time: timeline.date.timeIntervalSinceReferenceDate
                    )
                }
            }
        }
    }
}
```

---

### Voice Detection State
**File:** `Genie-iOS/iOSVoiceChatViewModel.swift`

**New Properties:**
```swift
@Published var isVoiceDetected = false  // Visual feedback for voice detection
@AppStorage("use_server_vad") var useServerVAD: Bool = true  // Server-side is faster
```

**Methods:**
- `updateVoiceDetection(level:)` - Compares audio level to calibrated threshold
- Properly cleared on `stopLiveMode()`

---

### Latency Summary

| Component | Before | After | Savings |
|-----------|--------|-------|---------|
| Server VAD silence | 1000ms | 300ms | **700ms** |
| Server prefix padding | 300ms | 50ms | **250ms** |
| Audio buffer accumulation | 100ms | 10ms | **90ms** |
| Capture buffer | 50ms | 20ms | **30ms** |
| IO buffer duration | 5ms | 2ms | **3ms** |
| Client VAD (backup) | 400ms | 300ms | **100ms** |
| **Total** | **~1855ms** | **~682ms** | **~1173ms** |

---

### Expected Response Time

**Before Optimizations:** 1.5-2.5 seconds after user stops speaking
**After Optimizations:** 300-500ms after user stops speaking

---

### Visual Feedback Flow

```
User starts Live Mode
    ↓
Blue waveform button with subtle idle animation
    ↓
User speaks above calibrated threshold
    ↓
Green button + pulsing ring + animated waveform bars
    ↓
User stops speaking
    ↓
Returns to blue with idle animation
    ↓
AI responds
    ↓
Purple status indicator in header (AI Speaking)
```

---

## Entry Points

### iOS Application Entry
**File:** `Genie-iOS/Genie_iOSApp.swift`

- Feature flag for UI mode selection (`@AppStorage("use_chat_based_ui")`)
- SwiftData container configuration
- Presents either `ChatBasedVoiceChatView` or `iOSVoiceChatView`

### iOS Main Interface Flow
```
ChatBasedVoiceChatView (UI) → iOSVoiceChatViewModel (State) → GeminiLiveService (API) → iOSAudioManager (Audio)
```

### macOS Application Entry
**File:** `Genie/GenieApp.swift`

Defines three windows:
1. Main voice interface window
2. HTML preview window (conditionally shown for coding agent)
3. Settings window

### macOS Main Interface Flow
```
ContentView (UI) → VoiceChatViewModel (State) → GeminiLiveService (API) → AudioManager (Audio)
```

---

## iOS SDK Integration

### Quick Start

**SwiftUI Integration:**
```swift
import GenieSDK

struct MyView: View {
    var body: some View {
        Button("Open AI Assistant") {
            GenieSDK.shared.presentChat()
        }
    }
}
```

**UIKit Integration:**
```swift
import GenieSDK

let viewController = GenieViewController()
present(viewController, animated: true)
```

### Configuration
```swift
let config = GenieConfiguration(
    apiKey: "your-api-key",
    agentMode: .search,
    theme: .dark
)
GenieSDK.shared.configure(config)
```

### Delegate Methods
```swift
class MyDelegate: GenieDelegate {
    func genieDidDismiss() { }
    func genieDidError(_ error: Error) { }
    func genieDidSend(message: String) { }
    func genieDidReceive(response: String) { }
}
```

---

## License

This project is part of the Gemini-Voice-Genie repository.
