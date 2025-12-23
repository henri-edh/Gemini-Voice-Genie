# iOS Genie Voice Assistant - Implementation Plan

## Project Overview

Create an iOS Universal (iPhone + iPad) version of Genie that serves as both a standalone app and an embeddable SDK/modal for third-party apps. Target iOS 17+ with modern SwiftUI design.

---

## Architecture

### Multi-Target Structure
```
Genie.xcodeproj/
├── Shared/                          # Platform-agnostic (100% reusable)
│   ├── Logic/
│   │   ├── Gemini Live Service/     # WebSocket API
│   │   ├── XAISearchService.swift
│   │   └── AgentConfiguration.swift
│   ├── Models/
│   │   └── GeminiModels.swift
│   └── Protocols/
│       ├── AudioManaging.swift      # Platform abstraction
│       └── MediaSharing.swift
│
├── macOS/                           # Existing (unchanged)
│   ├── Logic/AudioManager.swift
│   └── Views/
│
├── iOS/                             # NEW - iOS-specific
│   ├── Logic/
│   │   ├── iOSAudioManager.swift
│   │   └── PhotoDocumentManager.swift
│   ├── View Models/
│   │   └── iOSVoiceChatViewModel.swift
│   ├── Views/
│   │   ├── Main/iOSContentView.swift
│   │   ├── Components/iOSVoiceOrbView.swift
│   │   └── Settings/iOSSettingsView.swift
│   ├── SDK/
│   │   └── GenieSDK/                # Embeddable framework
│   │       ├── GenieChatView.swift
│   │       ├── GenieConfiguration.swift
│   │       └── GenieDelegate.swift
│   └── Info.plist
│
└── GenieTests/
```

### Key Design Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Project Structure | Multi-target with Shared folder | Clean separation, better compile times |
| Abstraction | Protocol-based | Swift best practice, easier testing |
| SDK Framework | SwiftUI with UIKit bridges | Modern, consistent with codebase |
| Screen Sharing | Photo/Document picker | iOS has limited ReplayKit support |
| History Storage | SwiftData (iOS 17+) | Native, CloudKit ready |
| Background Audio | AVAudioSession .voiceChat | Optimized for voice chat |

---

## Mobile UX/UI Design

### Design Language: "Ethereal Intelligence"
- Glassmorphism with subtle gradients
- Deep blues, purples, cyan accents
- Fluid animations reflecting AI thinking
- Generous whitespace

### Main Screen Layout (iPhone)

```
+----------------------------------------------------------+
|  < Genie                          [agent-mode-badge]  ⚙️  |
+----------------------------------------------------------+
|                    ╭─────────────────────╮               |
|                   ╱                       ╲              |
|                  │    *  *  *  *  *       │             |
|                  │  *    Voice Orb    *   │             |
|                   ╲    *  *  *  *  *      ╱              |
|                    ╰──────────────────────╯              |
|              "Listening..."                              |
|  ╔══════════════════════════════════════════════════════╗ |
|  ║  [🎤]      [Type your message...]          [Send 📤]  ║ |
|  ╚══════════════════════════════════════════════════════╝ |
|      Hold to speak    Tap to type                          |
+----------------------------------------------------------+
```

### Input Methods
1. **Interactive Voice Button** - Tap-and-hold to speak, release to send
2. **Voice-to-Text Mic** - Dictate text before sending
3. **Text Input** - Traditional keyboard input

### SDK Modal (Bottom Sheet)
```
+----------------------------------------------------------+
|                   Host Application                       |
|  ╔══════════════════════════════════════════════════════╗ |
|  ║  ═══ Drag Handle ════ [Genie AI]          [Close ×]  ║ |
|  ║  Chat messages scrollable...                         ║ |
|  ║  [Mini orb] [Type message...]                   [Send]║ |
|  ╚══════════════════════════════════════════════════════╝ |
+----------------------------------------------------------+
```

---

## 12 Epics (Small, Focused)

### Epic 1: Project Setup & Shared Code Foundation
**Goal:** Establish multi-target project, extract shared code
**Branch:** `dev/ios-01-project-setup`

Status: **IN PROGRESS**

Tasks:
- [x] Create iOS target in Xcode
- [x] Create Shared folder structure
- [x] Move `GeminiModels.swift` to Shared
- [x] Move `Gemini Live Service/` to Shared
- [x] Move `XAISearchService.swift` to Shared
- [x] Move `AgentConfiguration.swift` to Shared
- [x] Move `CustomerDataManager.swift` to Shared
- [ ] Update Xcode project file references
- [ ] Verify macOS app still compiles
- [x] Create `AudioManaging` protocol
- [x] Create `MediaSharing` protocol

**Files:** `Genie.xcodeproj/project.pbxproj`, Shared folder structure

---

### Epic 2: iOS Audio Subsystem
**Goal:** iOS-specific audio with AVAudioSession
**Branch:** `dev/ios-02-audio-subsystem`

Tasks:
- [ ] Create `iOS/Logic/iOSAudioManager.swift`
- [ ] Implement `AudioManaging` protocol
- [ ] Add mic permission to Info.plist
- [ ] Configure AVAudioSession (.voiceChat mode)
- [ ] Add background audio capability
- [ ] Implement speaker/earpiece routing
- [ ] Add speakerphone toggle
- [ ] Test on physical iPhone
- [ ] Verify 16kHz/24kHz conversion
- [ ] Test interruption handling

**Files:** `iOS/Logic/iOSAudioManager.swift`, `iOS/Info.plist`

---

### Epic 3: Photo & Document Sharing
**Goal:** Replace ScreenCaptureManager with media picker
**Branch:** `dev/ios-03-photo-sharing`

Tasks:
- [ ] Create `iOS/Logic/PhotoDocumentManager.swift`
- [ ] Implement `MediaSharing` protocol
- [ ] Add photo library permission
- [ ] Integrate PHPickerViewController
- [ ] Integrate UIDocumentPickerViewController
- [ ] Add image compression pipeline
- [ ] Add PDF/document processing
- [ ] Create media picker UI
- [ ] Test with Gemini API

**Files:** `iOS/Logic/PhotoDocumentManager.swift`

---

### Epic 4: iOS Voice Chat ViewModel
**Goal:** iOS-specific ViewModel coordinating services
**Branch:** `dev/ios-04-viewmodel`

Tasks:
- [ ] Create `iOS/View Models/iOSVoiceChatViewModel.swift`
- [ ] Implement `VoiceChatViewModelProtocol`
- [ ] Integrate iOSAudioManager
- [ ] Integrate PhotoDocumentManager
- [ ] Add text-to-text messaging
- [ ] Implement connection lifecycle
- [ ] Add error handling
- [ ] Handle foreground/background states
- [ ] Write unit tests

**Files:** `iOS/View Models/iOSVoiceChatViewModel.swift`

---

### Epic 5: Core UI Components
**Goal:** Voice orb, input components, visual polish
**Branch:** `dev/ios-05-ui-components`

Tasks:
- [ ] Create `iOS/Views/Components/iOSVoiceOrbView.swift`
- [ ] Port glassmorphism effects
- [ ] Add touch-responsive animations
- [ ] Create voice waveform component
- [ ] Add thought bubble overlay
- [ ] Optimize for 60fps
- [ ] Create InteractiveVoiceButton
- [ ] Add haptic feedback
- [ ] Test various screen sizes

**Files:** `iOS/Views/Components/iOSVoiceOrbView.swift`

---

### Epic 6: Main Voice Chat Screen
**Goal:** Primary voice interaction interface
**Branch:** `dev/ios-06-main-screen`

Tasks:
- [ ] Create `iOS/Views/Main/iOSContentView.swift`
- [ ] Navigation bar with agent badge
- [ ] Transcription display area
- [ ] Input bar with voice/text toggle
- [ ] Text input field + send button
- [ ] Status indicators
- [ ] Token usage display
- [ ] Error alerts
- [ ] Test voice-to-text

**Files:** `iOS/Views/Main/iOSContentView.swift`

---

### Epic 7: Settings Screen
**Goal:** Mobile-optimized settings
**Branch:** `dev/ios-07-settings`

Tasks:
- [ ] Create `iOS/Views/Settings/iOSSettingsView.swift`
- [ ] API key configuration
- [ ] Voice picker UI
- [ ] Model picker UI
- [ ] Agent mode selector
- [ ] Search provider settings
- [ ] xAI configuration
- [ ] System prompt editor
- [ ] Audio device selection
- [ ] About/help section

**Files:** `iOS/Views/Settings/iOSSettingsView.swift`

---

### Epic 8: Chat History
**Goal:** Persist and retrieve conversations
**Branch:** `dev/ios-08-history`

Tasks:
- [ ] Design storage model (SwiftData)
- [ ] Implement persistence layer
- [ ] Create `ConversationHistoryView`
- [ ] Conversation detail view
- [ ] Add deletion
- [ ] Add search
- [ ] Add export
- [ ] Test with large datasets

**Files:** `iOS/Views/History/ConversationHistoryView.swift`

---

### Epic 9: Embeddable SDK Framework
**Goal:** Reusable SDK for third-party integration
**Branch:** `dev/ios-09-sdk`

Tasks:
- [ ] Create GenieSDK framework target
- [ ] Design public API surface
- [ ] Create `GenieChatView` component
- [ ] Create `GenieConfiguration` struct
- [ ] Create `GenieDelegate` protocol
- [ ] Implement modal styles (sheet, bottomSheet, etc.)
- [ ] Add theming support
- [ ] Write SDK documentation
- [ ] Write integration guide
- [ ] Create demo app

**Files:** `iOS/SDK/GenieSDK/` folder

---

### Epic 10: iPad Layouts
**Goal:** Optimize for iPad
**Branch:** `dev/ios-10-ipad`

Tasks:
- [ ] Create iPad-specific layout variants
- [ ] Implement landscape two-pane
- [ ] Add keyboard shortcuts
- [ ] Drag and drop for media
- [ ] Slide-over support
- [ ] Stage manager compatibility
- [ ] Test on iPad mini/Pro

**Files:** Update iOS views with size class adaptations

---

### Epic 11: Polish & Animations
**Goal:** "Bonus-worthy" visual polish
**Branch:** `dev/ios-11-polish`

Tasks:
- [ ] Design transition animations
- [ ] Add spring animations everywhere
- [ ] Create loading screens
- [ ] Implement pull-to-refresh
- [ ] Add haptic feedback patterns
- [ ] Dark mode theme
- [ ] Dynamic type support
- [ ] Accessibility labels
- [ ] VoiceOver support
- [ ] Performance optimization

---

### Epic 12: Testing & Deployment
**Goal:** Production readiness
**Branch:** `dev/ios-12-testing`

Tasks:
- [ ] Write unit tests
- [ ] Write UI tests
- [ ] Test on various devices
- [ ] Performance profiling
- [ ] Memory leak detection
- [ ] Battery optimization
- [ ] App Store screenshots
- [ ] Prepare submission

---

## Git Workflow

### Branch Naming
```
dev/ios-{epic-number}-{short-description}
dev/ios-sdk-{feature}
dev/ios-hotfix-{issue}
```

### Commit Format
```
{type}(ios): {description}

Types: feat, fix, refactor, chore, test, docs

Example: feat(ios): Implement iOSAudioManager with AVAudioSession
```

### PR Format
```
[EPIC N] {Brief description}

## Summary
{2-3 sentences}

## Tasks Completed
- [x] Task 1
- [x] Task 2

## Testing
{How tested}

## Screenshots
{If UI changes}
```

---

## Critical Files Reference

### Files Modified
| File | Purpose |
|------|---------|
| `Shared/Protocols/AudioManaging.swift` | Audio abstraction protocol |
| `Shared/Protocols/MediaSharing.swift` | Media sharing protocol |

### Files Created (Epic 1)
| File | Purpose |
|------|---------|
| `Shared/Models/GeminiModels.swift` | Moved from Genie/Logic/ |
| `Shared/Logic/Gemini Live Service/` | Moved from Genie/Logic/ |
| `Shared/Logic/XAISearchService.swift` | Moved from Genie/Logic/ |
| `Shared/Logic/AgentConfiguration.swift` | Moved from Genie/Logic/ |
| `Shared/Logic/CustomerDataManager.swift` | Moved from Genie/Logic/ |

### Files to Create (Future Epics)
| File | Purpose |
|------|---------|
| `iOS/Logic/iOSAudioManager.swift` | iOS audio |
| `iOS/Logic/PhotoDocumentManager.swift` | Media sharing |
| `iOS/View Models/iOSVoiceChatViewModel.swift` | iOS ViewModel |
| `iOS/Views/Main/iOSContentView.swift` | Main screen |
| `iOS/Views/Components/iOSVoiceOrbView.swift` | Voice orb |
| `iOS/SDK/GenieSDK/GenieChatView.swift` | SDK entry point |

---

## Current Status

**Epic 1** is in progress. Shared folder structure created, files moved, protocols defined. Next step: Update Xcode project file references and verify macOS build.
