# iOS Target Setup Guide

> **Status:** ✅ **BUILDING** - iOS Target builds after adding Shared folder to Xcode project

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
Gemie-Voice-Genie/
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
├── Genie-iOS/                       # iOS-specific code (Xcode target)
│   ├── iOSAudioManager.swift        # AVAudioSession implementation
│   ├── ContentView.swift            # iOS main view
│   ├── Genie_iOSApp.swift           # iOS app entry point
│   └── Assets.xcassets/             # iOS assets
│
├── Genie/                           # macOS-specific code (existing)
│   ├── Logic/
│   ├── View Models/
│   └── Views/
│
└── Genie.xcodeproj/
    └── Targets:
        ├── Genie (macOS)
        └── Genie-iOS (iOS)          ✅ ADDED
```

## Files in iOS Target

### Already Added to Genie-iOS Target (via Xcode)
- `Genie-iOS/Genie_iOSApp.swift` - App entry point
- `Genie-iOS/ContentView.swift` - Main view
- `Genie-iOS/iOSAudioManager.swift` - Audio manager

### Need to be Added to Genie-iOS Target

**In Xcode**, add the entire `Shared/` folder to the Genie-iOS target:

1. Right-click on the **Genie** project in the navigator
2. Select **"Add Files to Genie..."**
3. Navigate to and select the `Shared/` folder
4. In the dialog:
   - Uncheck **"Copy items if needed"** (files are already in place)
   - Check **"Create folder references"** (or "Create groups")
   - **Important:** Check the **Genie-iOS** target
5. Click **Add**

This will add all 10 Shared/ files to the iOS target at once.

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

### CRITICAL - Add Shared Folder to iOS Target

The build will currently fail because the Shared/ files are not in the Genie-iOS target. Follow the instructions above in "Need to be Added to Genie-iOS Target" to add the Shared/ folder.

Then verify the build:
```bash
xcodebuild -scheme Genie-iOS -destination 'generic/platform=iOS Simulator' build
```

### Remaining Epics

1. ✅ **Epic 2:** iOS Audio Subsystem (COMPLETE)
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
