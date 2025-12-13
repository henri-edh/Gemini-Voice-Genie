# Genie

A demo macOS voice assistant application powered by Google's Gemini Live API with real-time audio and screen sharing capabilities.

## Features

- Real-time voice conversations with Google Gemini AI
- Screen sharing with visual context
- Multiple agent modes (Search, Customer Support, Coding)
- Live audio input/output with voice activity detection
- Client-side barge-in support for natural interruptions
- Token usage tracking
- HTML preview window for coding agent demonstrations

## Requirements

- macOS 26.0 or later
- Xcode 26.0 or later
- Google Gemini API key
- Screen recording permissions (for screen sharing)
- Microphone permissions (for voice input)

## Configuration

1. Launch the application
2. Open Settings (Command + ,)
3. Enter your Gemini API key
4. Configure optional settings:
   - Voice selection (default: Kore)
   - Model selection (default: `gemini-2.5-flash-native-audio-preview-12-2025`)
   - System prompt customization
   - Agent mode selection
   - Search provider

## Agent Modes

### Search Agent
General-purpose assistant with web search tools

### Customer Support Agent
Demonstration agent for customer service scenarios with simulated customer data management

### Coding Agent
Specialized agent for coding assistance with HTML preview capabilities

## Usage

### Starting a Conversation
1. Click the main button to connect
2. Speak naturally - the app uses voice activity detection
3. The orb visualization indicates connection status and audio levels

### Screen Sharing
1. Click the screen sharing button while connected
2. Select a display if you have multiple monitors
3. The AI can see your screen and respond to visual context

### Controls
- Click the main button to connect/disconnect
- Use the mute button to temporarily disable microphone input
- Toggle screen sharing during active sessions
- View transcriptions and AI thought processes in real-time

## Technical Details

### Audio Configuration
- Input: 16-bit PCM, 16kHz, mono
- Client-side voice activity detection with configurable thresholds
- Dynamic barge-in detection during AI speech

### Gemini API Integration
- WebSocket-based bidirectional streaming
- Real-time audio and video frame transmission
- Function calling support for tool integration
- Support for latest Gemini models with native audio capabilities

## Project Structure

```
Genie/
├── GenieApp.swift              # App entry point
├── Logic/
│   ├── VoiceChatViewModel.swift       # Main view model
│   ├── AudioManager.swift             # Audio capture/playback
│   ├── ScreenCaptureManager.swift     # Screen sharing
│   ├── AgentConfiguration.swift       # Agent mode configurations
│   ├── CustomerDataManager.swift      # Demo customer data
│   └── Gemini Live Service/
│       ├── GeminiLiveService.swift    # Core API integration
│       └── ...                        # Connection, handling, delegates
└── Views/
    ├── ContentView.swift              # Main interface
    ├── SettingsView.swift             # Configuration panel
    ├── VoiceOrbView.swift             # Visual audio indicator
    └── ...                            # Additional UI components
```

## Build & Run

1. Clone the repository
2. Open `Genie.xcodeproj` in Xcode
3. Build and run (Command + R)
4. Grant necessary permissions when prompted
