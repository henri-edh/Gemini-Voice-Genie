import SwiftUI

struct ChatInputBar: View {
    @Binding var messageText: String
    @FocusState.Binding var isInputFocused: Bool
    let isConnected: Bool
    let isLiveModeActive: Bool
    let isDictating: Bool
    let isVoiceDetected: Bool  // True when user's voice is above calibrated threshold
    let onSend: () -> Void
    let onLiveModeToggle: () -> Void
    let onDictationToggle: () -> Void
    let onAttachment: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            // Attachment button (+)
            Button(action: onAttachment) {
                Image(systemName: "plus")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(ChatDesignTokens.Colors.attachmentButton)
                    .frame(width: ChatDesignTokens.Layout.minButtonSize, height: ChatDesignTokens.Layout.minButtonSize)
            }
            
            // Text input field with dictation mic
            HStack(spacing: 8) {
                TextField("Ask BadgerAI", text: $messageText, axis: .vertical)
                    .focused($isInputFocused)
                    .textFieldStyle(.plain)
                    .foregroundColor(ChatDesignTokens.Colors.primaryText)
                    .font(ChatDesignTokens.Typography.inputFont)
                    .lineLimit(1...4)
                    .onSubmit {
                        if !messageText.isEmpty && isConnected {
                            onSend()
                        }
                    }
                
                // Voice-to-Text microphone button (dictation)
                Button(action: onDictationToggle) {
                    Image(systemName: isDictating ? "mic.fill" : "mic")
                        .font(.system(size: 18))
                        .foregroundColor(isDictating ? .red : ChatDesignTokens.Colors.micButton)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: ChatDesignTokens.CornerRadius.inputField)
                    .fill(ChatDesignTokens.Colors.inputBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: ChatDesignTokens.CornerRadius.inputField)
                    .stroke(isDictating ? Color.red.opacity(0.5) : ChatDesignTokens.Colors.inputBorder, lineWidth: isDictating ? 2 : 1)
            )
            
            // Live Voice Mode OR Send Button
            if !messageText.isEmpty {
                // Send button when there's text
                Button(action: onSend) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(isConnected ? ChatDesignTokens.Colors.voiceButton : ChatDesignTokens.Colors.inputBackground)
                            .frame(width: 44, height: 44)
                        
                        Image(systemName: "paperplane.fill")
                            .font(.system(size: 18))
                            .foregroundColor(.white)
                    }
                }
                .disabled(!isConnected)
            } else {
                // Live Voice Mode button (bi-directional audio with Gemini)
                AnimatedWaveformButton(
                    isConnected: isConnected,
                    isLiveModeActive: isLiveModeActive,
                    isVoiceDetected: isVoiceDetected,
                    action: onLiveModeToggle
                )
            }
        }
        .padding(.horizontal, ChatDesignTokens.Spacing.horizontal)
        .padding(.vertical, 10)
        .background(ChatDesignTokens.Colors.inputBarBackground)
    }
}

// MARK: - Animated Waveform Button

struct AnimatedWaveformButton: View {
    let isConnected: Bool
    let isLiveModeActive: Bool
    let isVoiceDetected: Bool
    let action: () -> Void
    
    @State private var pulseScale: CGFloat = 1.0
    @State private var ringOpacity: Double = 0.0
    
    var body: some View {
        Button(action: action) {
            ZStack {
                // Pulsing ring when voice is detected
                if isLiveModeActive {
                    Circle()
                        .stroke(Color.green, lineWidth: 3)
                        .frame(width: 54, height: 54)
                        .scaleEffect(pulseScale)
                        .opacity(ringOpacity)
                }
                
                // Background
                RoundedRectangle(cornerRadius: 12)
                    .fill(buttonBackgroundColor)
                    .frame(width: 44, height: 44)
                
                // Waveform content
                if isLiveModeActive {
                    LiveWaveformView(isVoiceDetected: isVoiceDetected)
                } else {
                    // Static waveform icon
                    Image(systemName: "waveform")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.white)
                }
            }
        }
        .disabled(!isConnected)
        .opacity(isConnected ? 1.0 : 0.5)
        .onChange(of: isVoiceDetected) { _, detected in
            if detected {
                // Animate ring outward
                withAnimation(.easeOut(duration: 0.15)) {
                    pulseScale = 1.25
                    ringOpacity = 0.9
                }
            } else {
                // Fade ring
                withAnimation(.easeIn(duration: 0.2)) {
                    pulseScale = 1.0
                    ringOpacity = 0.0
                }
            }
        }
    }
    
    private var buttonBackgroundColor: Color {
        if !isConnected {
            return ChatDesignTokens.Colors.inputBackground
        } else if isVoiceDetected && isLiveModeActive {
            return Color.green
        } else if isLiveModeActive {
            return ChatDesignTokens.Colors.voiceButton
        } else {
            return ChatDesignTokens.Colors.inputBackground
        }
    }
}

// MARK: - Live Waveform View (Animated bars)

struct LiveWaveformView: View {
    let isVoiceDetected: Bool
    
    // Use TimelineView for smooth 60fps animation
    var body: some View {
        TimelineView(.animation(minimumInterval: 1/60)) { timeline in
            HStack(spacing: 2) {
                ForEach(0..<5, id: \.self) { index in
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

struct WaveformBar: View {
    let index: Int
    let isActive: Bool
    let time: TimeInterval
    
    private let baseHeight: CGFloat = 4
    private let maxHeight: CGFloat = 18
    
    var body: some View {
        RoundedRectangle(cornerRadius: 1.5)
            .fill(Color.white)
            .frame(width: 3, height: barHeight)
    }
    
    private var barHeight: CGFloat {
        if isActive {
            // Animated sine wave pattern when voice detected
            let phase = time * 8 + Double(index) * 0.8
            let wave = (sin(phase) + 1) / 2  // 0 to 1
            return baseHeight + (maxHeight - baseHeight) * wave
        } else {
            // Subtle idle animation
            let phase = time * 2 + Double(index) * 0.5
            let wave = (sin(phase) + 1) / 2 * 0.3  // 0 to 0.3 (subtle)
            return baseHeight + 2 * wave
        }
    }
}

// MARK: - Preview

#Preview {
    ChatInputBarPreviewWrapper()
}

private struct ChatInputBarPreviewWrapper: View {
    @State private var messageText1 = ""
    @State private var messageText2 = "Hello, how are you?"
    @State private var messageText3 = ""
    @State private var messageText4 = ""
    @State private var messageText5 = ""
    @FocusState private var isFocused1: Bool
    @FocusState private var isFocused2: Bool
    @FocusState private var isFocused3: Bool
    @FocusState private var isFocused4: Bool
    @FocusState private var isFocused5: Bool
    
    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            
            Text("Disconnected").foregroundColor(.gray).font(.caption)
            ChatInputBar(
                messageText: $messageText1,
                isInputFocused: $isFocused1,
                isConnected: false,
                isLiveModeActive: false,
                isDictating: false,
                isVoiceDetected: false,
                onSend: {},
                onLiveModeToggle: {},
                onDictationToggle: {},
                onAttachment: {}
            )
            
            Text("Connected with text").foregroundColor(.gray).font(.caption)
            ChatInputBar(
                messageText: $messageText2,
                isInputFocused: $isFocused2,
                isConnected: true,
                isLiveModeActive: false,
                isDictating: false,
                isVoiceDetected: false,
                onSend: {},
                onLiveModeToggle: {},
                onDictationToggle: {},
                onAttachment: {}
            )
            
            Text("Live mode - listening").foregroundColor(.blue).font(.caption)
            ChatInputBar(
                messageText: $messageText3,
                isInputFocused: $isFocused3,
                isConnected: true,
                isLiveModeActive: true,
                isDictating: false,
                isVoiceDetected: false,
                onSend: {},
                onLiveModeToggle: {},
                onDictationToggle: {},
                onAttachment: {}
            )
            
            Text("Live mode - VOICE DETECTED").foregroundColor(.green).font(.caption).bold()
            ChatInputBar(
                messageText: $messageText4,
                isInputFocused: $isFocused4,
                isConnected: true,
                isLiveModeActive: true,
                isDictating: false,
                isVoiceDetected: true,
                onSend: {},
                onLiveModeToggle: {},
                onDictationToggle: {},
                onAttachment: {}
            )
            
            Text("Dictating").foregroundColor(.gray).font(.caption)
            ChatInputBar(
                messageText: $messageText5,
                isInputFocused: $isFocused5,
                isConnected: true,
                isLiveModeActive: false,
                isDictating: true,
                isVoiceDetected: false,
                onSend: {},
                onLiveModeToggle: {},
                onDictationToggle: {},
                onAttachment: {}
            )
        }
        .background(ChatDesignTokens.Colors.background)
    }
}
