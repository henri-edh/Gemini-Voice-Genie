# Genie iOS App - Complete

A beautiful iOS voice assistant app powered by Google Gemini Live API.

## Features

- **Voice Chat**: Real-time voice conversations with AI
- **Three Input Methods**: Interactive voice button, voice-to-text, text input
- **Photo & Document Sharing**: Share images and PDFs with the AI
- **Three Agent Modes**: Search, Customer Support, Coding
- **Conversation History**: SwiftData persistence with search and export
- **iPad Optimized**: Landscape two-pane layout for iPad
- **Beautiful UI**: "Ethereal Intelligence" theme with glassmorphism
- **Embeddable SDK**: Third-party apps can integrate Genie as a modal

## Quick Start

1. Enter your Gemini API key in Settings
2. Tap "Connect" to start
3. Hold the voice button to speak, or type a message
4. Share photos or documents using the side buttons

## Keyboard Shortcuts (iPad)

- `Cmd+R`: Reconnect/Toggle connection
- `Cmd+N`: New conversation
- `Cmd+M`: Toggle mute
- `Cmd+H`: Show history
- `Cmd+,`: Open settings

## SDK Integration

### SwiftUI

```swift
struct ContentView: View {
    @State private var showGenie = false
    
    var body: some View {
        Button("Open Genie") {
            showGenie = true
        }
        .genieSheet(
            isPresented: $showGenie,
            apiKey: "YOUR_API_KEY"
        )
    }
}
```

### UIKit

```swift
presentGenie(apiKey: "YOUR_API_KEY")
```

## Technical Details

- **Target**: iOS 17.0+
- **Language**: SwiftUI
- **Architecture**: MVVM with Combine
- **Persistence**: SwiftData
- **Audio**: AVAudioSession with 16kHz input / 24kHz output
- **Permissions**: Microphone, Photo Library

## File Structure

```
Genie-iOS/
├── Models/
│   └── ConversationModels.swift    # SwiftData models
├── Logic/
│   ├── iOSAudioManager.swift        # Audio capture/playback
│   ├── PhotoDocumentManager.swift   # Photo/document sharing
│   ├── iOSVoiceChatViewModel.swift  # Main ViewModel
│   └── ConversationHistoryManager.swift
├── Views/
│   ├── iOSVoiceChatView.swift       # Main voice chat screen
│   ├── Settings/
│   │   └── IOSSettingsView.swift     # Settings screen
│   ├── History/
│   │   └── ConversationHistoryView.swift
│   └── Components/
│       ├── iOSVoiceOrbView.swift     # Animated voice orb
│       ├── InteractiveVoiceButton.swift
│       ├── VoiceToTextButton.swift
│       └── TextInputBar.swift
├── SDK/
│   ├── GenieSDK.swift                # Main SDK API
│   ├── GenieChatView.swift           # Embeddable chat view
│   ├── GenieConfiguration.swift       # SDK configuration
│   └── GenieDelegate.swift           # SDK delegate protocol
├── Genie_iOSApp.swift                # App entry point
└── Assets.xcassets/
```

## License

EDH US LLC
