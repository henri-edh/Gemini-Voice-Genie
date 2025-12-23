# iOS Genie - Development Tasks

## Overview

This document tracks all tasks for the iOS Genie Voice Assistant project. Tasks are organized by Epic to keep work focused and manageable.

---

## Epic 1: Project Setup & Shared Code Foundation
**Branch:** `dev/ios-01-project-setup`
**Status:** IN PROGRESS

### Project Structure
- [x] Create dev branch `dev/ios-01-project-setup`
- [x] Create `Shared/` folder structure
  - [x] `Shared/Logic/`
  - [x] `Shared/Models/`
  - [x] `Shared/Protocols/`

### Move Shared Code
- [x] Move `GeminiModels.swift` to `Shared/Models/`
- [x] Move `Gemini Live Service/` folder to `Shared/Logic/`
- [x] Move `XAISearchService.swift` to `Shared/Logic/`
- [x] Move `AgentConfiguration.swift` to `Shared/Logic/`
- [x] Move `CustomerDataManager.swift` to `Shared/Logic/`

### Create Protocol Abstractions
- [x] Create `Shared/Protocols/AudioManaging.swift`
- [x] Create `Shared/Protocols/MediaSharing.swift`

### Update Project Configuration
- [ ] Update Xcode project file with new file paths
- [ ] Add Shared folder to macOS target
- [ ] Verify macOS app compiles and runs
- [ ] Run macOS app tests

---

## Epic 2: iOS Audio Subsystem
**Branch:** `dev/ios-02-audio-subsystem`
**Status:** PENDING

### iOS Target Setup
- [ ] Create iOS target in Xcode
- [ ] Configure iOS deployment target (17.0+)
- [ ] Add Shared folder to iOS target

### iOSAudioManager Implementation
- [ ] Create `iOS/Logic/iOSAudioManager.swift`
- [ ] Implement `AudioManaging` protocol
- [ ] Add AVAudioSession configuration (.voiceChat mode)
- [ ] Implement 16kHz input capture
- [ ] Implement 24kHz output playback
- [ ] Add level metering
- [ ] Implement client-side VAD

### Permissions & Capabilities
- [ ] Add microphone permission to Info.plist
- [ ] Add background audio capability
- [ ] Implement runtime permission request

### Audio Routing
- [ ] Implement speaker/earpiece routing
- [ ] Add speakerphone toggle UI
- [ ] Handle audio session interruptions
- [ ] Handle route changes (bluetooth, etc.)

### Testing
- [ ] Test on physical iPhone
- [ ] Verify 16kHz/24kHz conversion
- [ ] Test interruption handling
- [ ] Test with various audio devices

---

## Epic 3: Photo & Document Sharing
**Branch:** `dev/ios-03-photo-sharing`
**Status:** PENDING

### PhotoDocumentManager Implementation
- [ ] Create `iOS/Logic/PhotoDocumentManager.swift`
- [ ] Implement `MediaSharing` protocol
- [ ] Add photo library permission to Info.plist

### Photo Picker Integration
- [ ] Integrate PHPickerViewController
- [ ] Implement multi-select support
- [ ] Add image compression pipeline (resize + JPEG)
- [ ] Handle picker delegate callbacks

### Document Picker Integration
- [ ] Integrate UIDocumentPickerViewController
- [ ] Support PDF documents
- [ ] Support text documents
- [ ] Handle file processing

### UI Components
- [ ] Create media picker button
- [ ] Create media preview component
- [ ] Add selected media indicators

### Testing
- [ ] Test photo sharing with Gemini API
- [ ] Test document sharing
- [ ] Test large image handling
- [ ] Test error conditions

---

## Epic 4: iOS Voice Chat ViewModel
**Branch:** `dev/ios-04-viewmodel`
**Status:** PENDING

### ViewModel Setup
- [ ] Create `iOS/View Models/iOSVoiceChatViewModel.swift`
- [ ] Implement `VoiceChatViewModelProtocol`
- [ ] Integrate iOSAudioManager
- [ ] Integrate PhotoDocumentManager
- [ ] Integrate shared GeminiLiveService

### Messaging Features
- [ ] Implement voice-to-voice messaging
- [ ] Implement text-to-text messaging
- [ ] Add text-to-text send method
- [ ] Handle voice activity detection

### Connection Management
- [ ] Implement connection lifecycle
- [ ] Handle reconnection logic
- [ ] Manage connection state
- [ ] Add timeout handling

### Error Handling
- [ ] Add comprehensive error handling
- [ ] Implement user-friendly error messages
- [ ] Add retry mechanisms

### State Management
- [ ] Handle foreground/background transitions
- [ ] Manage app lifecycle events
- [ ] Persist/restore session state

### Testing
- [ ] Write unit tests for ViewModel
- [ ] Test connection flows
- [ ] Test error scenarios
- [ ] Test state persistence

---

## Epic 5: Core UI Components
**Branch:** `dev/ios-05-ui-components`
**Status:** PENDING

### Voice Orb Component
- [ ] Create `iOS/Views/Components/iOSVoiceOrbView.swift`
- [ ] Port glassmorphism shader effects
- [ ] Add touch-responsive animations
- [ ] Implement audio level visualization
- [ ] Optimize for 60fps rendering

### Voice Waveform
- [ ] Create voice waveform component
- [ ] Add real-time audio visualization
- [ ] Implement smooth animations

### Thought Bubble
- [ ] Create thought bubble overlay
- [ ] Add fade in/out animations
- [ ] Style for agent thinking display

### Interactive Voice Button
- [ ] Create tap-and-hold voice button
- [ ] Add haptic feedback
- [ ] Implement visual states (idle, listening, processing)
- [ ] Add gesture recognizers

### Cross-Platform Testing
- [ ] Test on various iPhone sizes
- [ ] Test on iPad
- [ ] Test in different orientations
- [ ] Verify accessibility labels

---

## Epic 6: Main Voice Chat Screen
**Branch:** `dev/ios-06-main-screen`
**Status:** PENDING

### Main View Setup
- [ ] Create `iOS/Views/Main/iOSContentView.swift`
- [ ] Set up NavigationStack
- [ ] Create navigation bar with agent badge
- [ ] Add settings button

### Transcription Display
- [ ] Create scrollable transcription area
- [ ] Add gradient fade mask
- [ ] Implement auto-scroll
- [ ] Add text selection support

### Input Bar
- [ ] Create input bar container
- [ ] Add voice/text mode toggle
- [ ] Add text input field
- [ ] Add send button
- [ ] Style with glassmorphism

### Status Indicators
- [ ] Add connection status display
- [ ] Add listening/speaking indicators
- [ ] Add token usage display
- [ ] Style status colors

### Error Handling UI
- [ ] Create error alert component
- [ ] Add dismiss action
- [ ] Style for accessibility

### Testing
- [ ] Test voice interaction flow
- [ ] Test text input flow
- [ ] Test voice-to-text
- [ ] Test error states

---

## Epic 7: Settings Screen
**Branch:** `dev/ios-07-settings`
**Status:** PENDING

### Settings View Structure
- [ ] Create `iOS/Views/Settings/iOSSettingsView.swift`
- [ ] Set up TabView navigation
- [ ] Create tab items

### General Settings
- [ ] API key configuration (SecureField)
- [ ] xAI API key configuration
- [ ] Add link to get API keys

### Voice Settings
- [ ] Voice picker UI
- [ ] Model picker UI
- [ ] Media resolution picker
- [ ] Affective dialog toggle
- [ ] Proactive audio toggle

### Search Settings
- [ ] Search provider picker
- [ ] xAI integration mode picker
- [ ] Web search toggle
- [ ] X search toggle
- [ ] Non-blocking toggle

### System Settings
- [ ] System prompt text editor
- [ ] Add placeholder text
- [ ] Add character count

### Demo Settings
- [ ] Agent mode picker (segmented)
- [ ] Add mode descriptions
- [ ] Show feature list per mode

### Testing
- [ ] Test all settings persistence
- [ ] Verify settings take effect
- [ ] Test on iPad

---

## Epic 8: Chat History
**Branch:** `dev/ios-08-history`
**Status:** PENDING

### Data Model
- [ ] Design SwiftData schema
- [ ] Create Conversation entity
- [ ] Create Message entity
- [ ] Add relationships

### Persistence
- [ ] Implement SwiftData container
- [ ] Add save methods
- [ ] Add query methods
- [ ] Add delete methods

### History View
- [ ] Create `ConversationHistoryView`
- [ ] Display conversation list
- [ ] Add date grouping
- [ ] Show preview text

### Detail View
- [ ] Create conversation detail view
- [ ] Display full message list
- [ ] Add timestamp formatting
- [ ] Style user vs AI messages

### Features
- [ ] Add swipe to delete
- [ ] Add search functionality
- [ ] Add export (share sheet)
- [ ] Add pull to refresh

### Testing
- [ ] Test with large datasets
- [ ] Test search performance
- [ ] Test export functionality
- [ ] Test persistence

---

## Epic 9: Embeddable SDK Framework
**Branch:** `dev/ios-09-sdk`
**Status:** PENDING

### SDK Target Setup
- [ ] Create GenieSDK framework target
- [ ] Configure public headers
- [ ] Set up modulemap

### Public API
- [ ] Design public API surface
- [ ] Create `GenieChatView.swift` (main entry point)
- [ ] Create `GenieConfiguration.swift`
- [ ] Create `GenieDelegate.swift` protocol

### Configuration
- [ ] Implement API key configuration
- [ ] Add agent mode selection
- [ ] Add theming support
- [ ] Add presentation styles

### Presentation Styles
- [ ] Implement `.fullScreen` style
- [ ] Implement `.sheet` style
- [ ] Implement `.bottomSheet` style
- [ ] Implement `.compactModal` style

### Theming
- [ ] Create `GenieAppearance` struct
- [ ] Support custom colors
- [ ] Support custom fonts
- [ ] Support corner radius

### Documentation
- [ ] Write SDK README
- [ ] Create integration guide
- [ ] Add code examples
- [ ] Create API reference

### Demo Integration
- [ ] Create demo host app
- [ ] Show all presentation styles
- [ ] Show customization options
- [ ] Add comments

### Testing
- [ ] Test embedding in sample app
- [ ] Test memory management
- [ ] Test delegate callbacks
- [ ] Test theming

---

## Epic 10: iPad Layouts
**Branch:** `dev/ios-10-ipad`
**Status:** PENDING

### Layout Adaptations
- [ ] Create iPad-specific layout variants
- [ ] Implement size class checks
- [ ] Add adaptive spacing

### Landscape Layout
- [ ] Implement two-pane layout
- [ ] Left: Voice/chat interaction
- [ ] Right: Context panel
- [ ] Add pane sizing

### Keyboard Shortcuts
- [ ] Add Command+N for new chat
- [ ] Add Command+, for settings
- [ ] Add Command+M for toggle mute
- [ ] Add escape to dismiss modals

### Drag and Drop
- [ ] Implement photo drag and drop
- [ ] Implement document drag and drop
- [ ] Add visual feedback
- [ ] Handle drop errors

### System Features
- [ ] Add slide-over support
- [ ] Add stage manager compatibility
- [ ] Implement split view
- [ ] Handle multitasking

### Testing
- [ ] Test on iPad mini
- [ ] Test on iPad Pro 11"
- [ ] Test on iPad Pro 12.9"
- [ ] Test all orientations

---

## Epic 11: Polish & Animations
**Branch:** `dev/ios-11-polish`
**Status:** PENDING

### Transitions
- [ ] Design push/pop transitions
- [ ] Design modal presentations
- [ ] Add spring animations

### Loading States
- [ ] Create skeleton screens
- [ ] Add loading spinners
- [ ] Add progress indicators

### Pull to Refresh
- [ ] Implement pull to refresh
- [ ] Add refresh indicator
- [ ] Handle refresh actions

### Haptic Feedback
- [ ] Add feedback for button taps
- [ ] Add feedback for errors
- [ ] Add feedback for success states
- [ ] Add feedback for voice activation

### Dark Mode
- [ ] Design dark mode color scheme
- [ ] Implement automatic switching
- [ ] Test all screens in dark mode

### Typography
- [ ] Add dynamic type support
- [ ] Choose font scale factors
- [ ] Test with large text sizes

### Accessibility
- [ ] Add accessibility labels
- [ ] Add accessibility hints
- [ ] Support VoiceOver
- [ ] Support reduced motion
- [ ] Support high contrast

### Performance
- [ ] Profile with Instruments
- [ ] Optimize scroll performance
- [ ] Optimize animation performance
- [ ] Reduce memory footprint

---

## Epic 12: Testing & Deployment
**Branch:** `dev/ios-12-testing`
**Status:** PENDING

### Unit Tests
- [ ] Test ViewModels
- [ ] Test Services
- [ ] Test Utilities
- [ ] Achieve >70% coverage

### UI Tests
- [ ] Test main flow
- [ ] Test settings flow
- [ ] Test error scenarios

### Device Testing
- [ ] Test on iPhone SE
- [ ] Test on iPhone 15 Pro
- [ ] Test on iPhone 15 Pro Max
- [ ] Test on iPad mini
- [ ] Test on iPad Pro

### iOS Version Testing
- [ ] Test on iOS 17.0
- [ ] Test on iOS 17.6
- [ ] Test on latest iOS

### Performance
- [ ] Profile launch time
- [ ] Profile memory usage
- [ ] Profile battery usage
- [ ] Optimize bottlenecks

### Memory
- [ ] Run leak detection
- [ ] Fix retain cycles
- [ ] Test with extended use

### App Store
- [ ] Create app icon
- [ ] Create screenshots
- [ ] Write app description
- [ ] Prepare privacy policy
- [ ] Configure age rating
- [ ] Submit for review

---

## Summary Statistics

- **Total Epics:** 12
- **Total Tasks:** ~180
- **Epics Completed:** 0
- **Epics In Progress:** 1 (Epic 1)
- **Epics Pending:** 11

---

## Quick Reference

### Current Branch
```
dev/ios-01-project-setup
```

### Next Epic
After completing Epic 1, create branch:
```
dev/ios-02-audio-subsystem
```

### Git Commands
```bash
# Create new epic branch
git checkout -b dev/ios-XX-name

# Commit changes
git commit -m "feat(ios): description"

# Push to remote
git push -u origin dev/ios-XX-name
```
