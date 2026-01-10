import SwiftUI

/// Bi-directional voice conversation button
/// Tapping this starts/stops a real-time voice conversation with the AI
struct VoiceActionButton: View {
    let isConnected: Bool
    let isListening: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(buttonBackground)
                    .frame(width: 44, height: 44)
                
                // Waveform icon represents bi-directional voice conversation
                Image(systemName: "waveform")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.white)
            }
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.2), value: isConnected)
        .animation(.easeInOut(duration: 0.2), value: isListening)
    }
    
    private var buttonBackground: Color {
        if isConnected && isListening {
            // Active voice conversation - user is being listened to
            return ChatDesignTokens.Colors.voiceButton
        } else if isConnected {
            // Connected but AI is speaking
            return ChatDesignTokens.Colors.voiceButton.opacity(0.7)
        } else {
            // Disconnected - tap to start voice conversation
            return ChatDesignTokens.Colors.inputBackground
        }
    }
}

#Preview("Disconnected") {
    VoiceActionButton(isConnected: false, isListening: false, onTap: {})
        .padding()
        .background(ChatDesignTokens.Colors.background)
}

#Preview("Connected - Listening") {
    VoiceActionButton(isConnected: true, isListening: true, onTap: {})
        .padding()
        .background(ChatDesignTokens.Colors.background)
}

#Preview("Connected - AI Speaking") {
    VoiceActionButton(isConnected: true, isListening: false, onTap: {})
        .padding()
        .background(ChatDesignTokens.Colors.background)
}
