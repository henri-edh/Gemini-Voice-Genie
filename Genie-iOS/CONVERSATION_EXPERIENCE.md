# Conversation Experience Analysis & Improvement Plan

## Executive Summary

This document analyzes the current voice agent conversation behavior during search operations and provides a roadmap for enhancing the user experience.

**Current State:** The voice agent pauses conversation completely during searches, creating awkward silences with no user feedback.

**Goal:** Create a seamless, conversational experience where users remain engaged during search operations.

---

## Part 1: Current State Analysis

### How the Voice Agent Works

The voice interaction system is managed by several key components:

| Component | File | Responsibility |
|-----------|------|-----------------|
| **iOSVoiceChatViewModel** | `iOSVoiceChatViewModel.swift` | Main coordinator for voice interactions |
| **GeminiLiveService** | `GeminiLiveService.swift` | WebSocket connection with Gemini Live API |
| **iOSAudioManager** | `iOSAudioManager.swift` | Audio capture (16kHz) and playback (24kHz) |
| **InteractiveVoiceButton** | `InteractiveVoiceButton.swift` | UI component for voice input with haptic feedback |

#### Voice Flow
1. Audio is captured continuously through `iOSAudioManager.startCapture()`
2. Voice Activity Detection (VAD) uses threshold-based detection:
   - Speech threshold: 30% input level
   - Barge-in factor: 0.8 during playback (allows interrupting)
   - Silence duration: 1.0 second to end turn
3. Audio is batched and sent to Gemini in ~100ms chunks
4. Responses are played back through the same audio system

### How the Search Agent Works

The search agent supports multiple providers:

| Provider | Tool | Description |
|----------|------|-------------|
| **Gemini** | `GoogleSearch` | Built-in search via Gemini |
| **xAI (Grok)** | `web_search` | Web search function |
| **Auto** | Both | Simultaneous Gemini and xAI search |

#### Search Configuration
Located in `iOSVoiceChatViewModel.swift:50-52`:

```swift
@AppStorage("xai_non_blocking") var xaiNonBlocking: Bool = false
@AppStorage("xai_response_scheduling") var xaiResponseScheduling: String = "INTERRUPT"
```

### The Problem: Blocking Behavior

**When a search is triggered (default behavior):**

```
User: "What's the weather in Tokyo?"
   |
   v
Agent stops speaking
   |
   v
[SILENCE - Search executing...]
   |
   v
Agent responds with search results
```

**User Experience Issues:**
- ❌ No indication a search is happening
- ❌ No ability to interrupt the search
- ❌ Awkward silence (1-5+ seconds)
- ❌ No progress feedback
- ❌ Conversation flow is broken

### Code Evidence: Synchronous Tool Execution

From `GeminiLiveService+Handling.swift:150-200`:

```swift
func handleToolCall(_ toolCall: ServerMessage.ToolCall) async {
    // Function calls are executed synchronously
    // No concurrent search execution
    // The entire conversation waits here
}
```

The tool call handling is **synchronous**, meaning:
- Audio pipeline waits for completion
- No parallel conversation can occur
- User is left in silence

---

## Part 2: Available Options

### Option 1: Non-Blocking Mode (Already Built-In)

There is an existing non-blocking mode that can be enabled via settings:

```swift
xaiNonBlocking = true  // Enable non-blocking
```

**Behavior when enabled:**
- Model can continue responding while searches execute
- Results are integrated into ongoing conversation
- Response scheduling: `INTERRUPT` or `QUEUE`

**Limitations:**
- Not enabled by default
- No spoken feedback during search
- Still relies on model to "fill the gap"

### Option 2: Custom Conversation Fillers (Recommended)

Implement proactive spoken feedback during search operations:

```
User: "What's the weather in Tokyo?"
   |
   v
Agent: "Let me look that up for you..."
   |
   v
[Search executing in background]
   |
   v
Agent: "The current weather in Tokyo is..."
```

---

## Part 3: Improvement Plan

### Phase 1: Quick Wins (Low Effort, High Impact)

#### 1.1 Enable Non-Blocking Mode by Default
**File:** `iOSVoiceChatViewModel.swift`

Change default:
```swift
@AppStorage("xai_non_blocking") var xaiNonBlocking: Bool = true  // Changed from false
```

**Benefit:** Model can continue speaking while searches execute

---

#### 1.2 Add Visual Search Indicator
**File:** `ContentView.swift` or create new `SearchIndicatorView.swift`

Add a visual indicator when search is active:
- Pulsing icon or animation
- "Searching..." text
- Progress spinner

**Implementation:**
```swift
@State private var isSearching = false

// Update when tool calls start/end
func handleToolCall(_ toolCall: ServerMessage.ToolCall) {
    isSearching = true
}

func handleToolResult(_ result: ServerMessage.ToolResult) {
    isSearching = false
}
```

---

### Phase 2: Conversation Fillers (Medium Effort)

#### 2.1 Implement Spoken Search Acknowledgment

**Create new file:** `ConversationFillerService.swift`

```swift
class ConversationFillerService {
    private static let fillers = [
        "Let me look that up for you.",
        "I'll search for that information.",
        "One moment while I find that.",
        "Let me check on that.",
    ]

    static func getRandomFiller() -> String {
        return fillers.randomElement() ?? "Let me check on that."
    }
}
```

**Integrate into:** `GeminiLiveService+Handling.swift`

```swift
func handleToolCall(_ toolCall: ServerMessage.ToolCall) async {
    // Play acknowledgment before search
    await playAudioResponse(ConversationFillerService.getRandomFiller())

    // Execute search
    let result = await executeSearch(toolCall)

    // Continue with response
    return result
}
```

---

#### 2.2 Add Search Duration-Based Filler

If search takes longer than 2 seconds, add additional feedback:

```swift
func executeSearchWithFeedback(_ toolCall: ServerMessage.ToolCall) async {
    let startTime = Date()

    // Initial acknowledgment
    await playAudioResponse("Let me look that up.")

    // Monitor search duration
    let result = await executeSearch(toolCall)

    let elapsed = Date().timeIntervalSince(startTime)
    if elapsed > 2.0 {
        await playAudioResponse("Thanks for waiting.")
    }

    return result
}
```

---

### Phase 3: Advanced Features (Higher Effort)

#### 3.1 Context-Aware Fillers

Make fillers contextual based on the search type:

```swift
struct ConversationFillerService {
    static func getFiller(for toolCall: ServerMessage.ToolCall) -> String {
        switch toolCall.name {
        case "web_search":
            return "Let me search the web for that."
        case "x_search":
            return "Let me check Twitter for recent posts."
        case "GoogleSearch":
            return "I'll look that up for you."
        default:
            return "Let me find that information."
        }
    }
}
```

---

#### 3.2 Search Cancellation

Allow users to cancel long-running searches:

```swift
@State private var activeSearchTask: Task<Void, Never>?

func cancelSearch() {
    activeSearchTask?.cancel()
    activeSearchTask = nil
    await playAudioResponse("I've cancelled that search.")
}
```

---

#### 3.3 Progressive Result Delivery

Deliver search results as they arrive rather than waiting for completion:

```swift
func handleStreamingSearch(_ toolCall: ServerMessage.ToolCall) async {
    for await partialResult in executeSearchStreaming(toolCall) {
        await playAudioResponse(partialResult)
    }
}
```

---

## Part 4: Implementation Roadmap

### Priority 1: Immediate (This Week)
- [ ] Enable `xaiNonBlocking = true` by default
- [ ] Add visual search indicator to UI
- [ ] Test non-blocking mode behavior

### Priority 2: Short-term (Next 2 Weeks)
- [ ] Create `ConversationFillerService.swift`
- [ ] Integrate spoken acknowledgments into tool call handling
- [ ] Add search duration monitoring
- [ ] Implement context-aware fillers

### Priority 3: Medium-term (Next Month)
- [ ] Add search cancellation functionality
- [ ] Implement progressive result delivery
- [ ] Add analytics for search latency tracking

### Priority 4: Long-term (Future)
- [ ] Machine learning for personalized filler selection
- [ ] Predictive search (anticipate user needs)
- [ ] Multi-turn search refinement

---

## Part 5: Success Metrics

| Metric | Current | Target |
|--------|---------|--------|
| **Search Silence Duration** | 2-5+ seconds | < 1 second |
| **User Perceived Latency** | High (noticeable gap) | Low (continuous engagement) |
| **Conversation Disruptions** | Frequent | Minimal |
| **User Satisfaction** | Unknown | Measure via feedback |

---

## Part 6: Testing Checklist

After implementing improvements, verify:

- [ ] Search acknowledgments play correctly
- [ ] Non-blocking mode doesn't cause race conditions
- [ ] Visual indicators appear/disappear appropriately
- [ ] Long searches don't time out
- [ ] Cancellation works correctly
- [ ] Multiple rapid searches are handled
- [ ] Audio continues smoothly during searches
- [ ] Barge-in still works during search execution

---

## Appendix: Key Files Reference

| File | Purpose |
|------|---------|
| `iOSVoiceChatViewModel.swift` | Main coordinator, search mode settings |
| `GeminiLiveService.swift` | WebSocket connection management |
| `GeminiLiveService+Handling.swift` | Tool call execution |
| `iOSAudioManager.swift` | Audio capture and playback |
| `ContentView.swift` | Main UI, candidate for search indicator |

---

*Document generated: 2026-01-08*
*Last updated: 2026-01-08*
