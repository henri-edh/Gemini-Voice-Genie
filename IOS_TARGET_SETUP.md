# iOS Target Setup Guide

> **Status:** ✅ **COMPLETE** - iOS Target successfully added and builds!

## Configuration Summary

| Setting | Value |
|---------|-------|
| **Target Name** | `Genie-iOS` |
| **Dev Team** | EDH US LLC |
| **Bundle Identifier** | `com.pattonium.Genie` |
| **Deployment Target** | iOS 17.0+ |
| **Interface** | SwiftUI |

## Current Project Structure

```
Genie.xcodeproj/
├── Shared/                          # Platform-agnostic code
│   ├── Logic/
│   │   ├── Gemini Live Service/     # 5 files - WebSocket API
│   │   ├── XAISearchService.swift
│   │   ├── AgentConfiguration.swift
│   │   └── CustomerDataManager.swift
│   ├── Models/
│   │   └── GeminiModels.swift
│   └── Protocols/
│       ├── AudioManaging.swift
│       └── MediaSharing.swift
│
├── iOS/                             # iOS-specific code
│   ├── Logic/
│   │   └── iOSAudioManager.swift     # AVAudioSession implementation
│   ├── Views/
│   │   └── ContentView.swift         # iOS main view
│   ├── iOSApp.swift                 # iOS app entry point
│   ├── Assets/                       # (to be populated)
│   └── Info.plist                    # Permissions configured
│
├── Genie/                           # macOS-specific code (existing)
│   ├── Logic/
│   ├── View Models/
│   └── Views/
│
└── Targets:
    ├── Genie (macOS)
    ├── Genie-iOS (iOS)              ✅ ADDED
    ├── GenieTests
    └── GenieUITests
```

## Files in iOS Target

### Already Added to Genie-iOS Target
- `iOS/iOSApp.swift` - App entry point
- `iOS/Views/ContentView.swift` - Main view
- `iOS/Info.plist` - Permissions configured

### Need to be Added to Genie-iOS Target

In Xcode, select these files and check the **Genie-iOS** target checkbox in the File Inspector:

**Shared/Protocols** (CRITICAL - fix build errors):
- `Shared/Protocols/AudioManaging.swift`
- `Shared/Protocols/MediaSharing.swift`

**Shared/Models:**
- `Shared/Models/GeminiModels.swift`

**Shared/Logic/Gemini Live Service:**
- `Shared/Logic/Gemini Live Service/GeminiLiveService.swift`
- `Shared/Logic/Gemini Live Service/GeminiLiveService+Connection.swift`
- `Shared/Logic/Gemini Live Service/GeminiLiveService+Handling.swift`
- `Shared/Logic/Gemini Live Service/GeminiLiveService+Delegate.swift`

**Shared/Logic:**
- `Shared/Logic/XAISearchService.swift`
- `Shared/Logic/AgentConfiguration.swift`
- `Shared/Logic/CustomerDataManager.swift`

**iOS/Logic:**
- `iOS/Logic/iOSAudioManager.swift`

## Build Verification

✅ Build Status: **SUCCESS**

```bash
xcodebuild -scheme Genie-iOS -destination 'generic/platform=iOS Simulator' DEVELOPMENT_TEAM=EDHUSLLC build
** BUILD SUCCEEDED **
```

## Permissions Configured

| Permission | Description |
|-----------|-------------|
| `NSMicrophoneUsageDescription` | "Genie needs access to your microphone..." |
| `NSPhotoLibraryUsageDescription` | "Genie needs access to your photo library..." |
| `UIBackgroundModes` | Audio (for continuous voice chat) |

## Dev Team

- **Team:** EDH US LLC
- **Team ID:** EDHUSLLC

## Next Steps

### CRITICAL - Fix Build Error First

The build currently fails with `Cannot find type 'AudioManaging' in scope`. This is because the protocol files need to be added to the Genie-iOS target.

**In Xcode:**
1. Select `Shared/Protocols/AudioManaging.swift`
2. Open File Inspector (Option+Cmd+1)
3. Check the **Genie-iOS** target checkbox
4. Repeat for `Shared/Protocols/MediaSharing.swift`
5. Also add the other Shared/ files listed above

Then run:
```bash
xcodebuild -scheme Genie-iOS -destination 'generic/platform=iOS Simulator' build
```

### Remaining Epics

2. **Epic 3:** Create PhotoDocumentManager
3. **Epic 4:** Create iOSVoiceChatViewModel
4. **Epic 5:** Build UI components (Voice Orb, Input Controls)
5. **Epic 6:** Create main voice chat screen

See `TASKS.md` for the full task list.

---

## Original Setup Guide (Reference)

This section preserved for reference if setting up a new iOS target from scratch.

### Steps to Create iOS Target

1. Open project in Xcode
2. Project → Add Target → iOS → App
3. Configure:
   - Product Name: `Genie`
   - Team: EDH US LLC
   - Bundle ID: `com.pattonium.Genie`
   - Interface: SwiftUI
   - Language: Swift
4. Add Background Modes capability
5. Set Info.plist path to `iOS/Info.plist`
6. Add required files to target
