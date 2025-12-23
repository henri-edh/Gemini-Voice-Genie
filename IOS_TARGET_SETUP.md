# iOS Target Setup Guide

This guide explains how to add the iOS target to the Genie Xcode project. Due to the complexity of manually editing the Xcode project file, this step should be done using Xcode's UI.

## Prerequisites

1. Xcode 16.0 or later
2. macOS 15.0 or later
3. iOS 17.0+ deployment target

## Step 1: Open the Project in Xcode

```bash
open Genie.xcodeproj
```

## Step 2: Add a New Target

1. In Xcode, click on the project in the Project Navigator
2. At the bottom of the targets list, click the "+" button
3. Select **iOS** → **App**
4. Click **Next**

## Step 3: Configure the iOS Target

Fill in the following information:

| Field | Value |
|-------|-------|
| **Product Name** | `Genie` |
| **Team** | Your development team |
| **Organization Identifier** | `com.pattonium` |
| **Bundle Identifier** | `com.pattonium.Genie` |
| **Interface** | SwiftUI |
| **Language** | Swift |
| **Storage** | None |
| **Include Tests** | Unchecked (for now) |

Click **Finish**.

## Step 4: Configure iOS Target Settings

Select the new iOS target and configure:

### General Tab

| Setting | Value |
|---------|-------|
| **Display Name** | `Genie` |
| **Bundle Identifier** | `com.pattonium.Genie` |
| **Version** | `1.0` |
| **Build** | `1` |
| **Deployment Target** | `iOS 17.0` |

### Signing & Capabilities Tab

| Capability | Setting |
|-----------|----------|
| **Team** | Your development team |
| **Signing** | Automatically manage signing |

Add Capabilities:
- **Background Modes** → Check "Audio, AirPlay, and Picture in Picture"

### Build Settings Tab

Search for and configure:

| Setting | Value |
|---------|-------|
| **Product Name** | `Genie` |
| **Info.plist Path** | `iOS/Info.plist` |

## Step 5: Add Files to iOS Target

### Shared Files (Core Logic)

In the Project Navigator, select the following files and check the iOS target in the File Inspector:

**Shared/Models:**
- `GeminiModels.swift`

**Shared/Logic/Gemini Live Service:**
- `GeminiLiveService.swift`
- `GeminiLiveService+Connection.swift`
- `GeminiLiveService+Handling.swift`
- `GeminiLiveService+Delegate.swift`

**Shared/Logic:**
- `XAISearchService.swift`
- `AgentConfiguration.swift`
- `CustomerDataManager.swift`

**iOS/Logic:**
- `iOSAudioManager.swift`

### iOS App Entry Point

Create `iOS/iOSApp.swift`:

```swift
import SwiftUI

@main
struct iOSApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
```

Add `iOSApp.swift` to the iOS target only.

### iOS Views

Create `iOS/Views/ContentView.swift` (basic placeholder for now):

```swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack {
            Image(systemName: "waveform")
                .imageScale(.large)
            Text("Genie for iOS")
                .font(.largeTitle)
            Text("Coming Soon")
                .foregroundColor(.secondary)
        }
    }
}
```

## Step 6: Delete iOS Default Files

Xcode creates some default files that we don't need. Delete:
- `iOS/Assets.xcassets` (use the existing one)
- Any `ContentView.swift` or `iOSApp.swift` that Xcode created

## Step 7: Configure Info.plist Path

1. Select the iOS target
2. Go to **Build Settings**
3. Search for "Info.plist"
4. Set **Info.plist File** to `iOS/Info.plist`

## Step 8: Test Build

Select a simulator (e.g., iPhone 15 Pro) and build:
- Product → Run (⌘R)

The build should succeed with a simple "Coming Soon" screen.

## Project Structure After Setup

```
Genie.xcodeproj/
├── Shared/                          # Platform-agnostic code
│   ├── Logic/
│   │   ├── Gemini Live Service/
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
│   │   └── iOSAudioManager.swift
│   ├── Views/
│   │   └── (to be created)
│   ├── Assets/
│   └── Info.plist
│
└── Genie/                           # macOS-specific code (existing)
```

## Troubleshooting

### "No such module" Errors

Make sure all Shared files are added to the iOS target:
1. Select the file in Project Navigator
2. Open File Inspector (⌥⌘1)
3. Check the iOS target checkbox

### Info.plist Not Found

1. Clean build folder (⌘⇧K)
2. Make sure the Info.plist path is set correctly in Build Settings
3. Make sure `iOS/Info.plist` exists

### Signing Issues

1. Select your development team in Signing & Capabilities
2. If needed, create a free development account at developer.apple.com

## Next Steps

After the iOS target is set up:

1. **Epic 3**: Create PhotoDocumentManager
2. **Epic 4**: Create iOSVoiceChatViewModel
3. **Epic 5**: Build UI components (Voice Orb, etc.)
4. **Epic 6**: Create main voice chat screen

See `TASKS.md` for the full task list.
