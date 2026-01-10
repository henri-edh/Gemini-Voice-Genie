import SwiftUI

struct ChatHeader: View {
    let assistantName: String
    let isConnected: Bool
    let isSpeakerOutput: Bool
    var onSpeakerToggle: (() -> Void)? = nil
    var onSettingsTap: (() -> Void)? = nil
    var onConnectionToggle: (() -> Void)? = nil
    
    var body: some View {
        HStack(spacing: 10) {
            // Avatar + Name + Status
            HStack(spacing: 12) {
                // BadgerAI Avatar
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    ChatDesignTokens.Colors.avatarGradientStart,
                                    ChatDesignTokens.Colors.avatarGradientEnd
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: ChatDesignTokens.Layout.avatarSize, height: ChatDesignTokens.Layout.avatarSize)
                    
                    // Logo image
                    if let image = UIImage(named: "badgerai-logo") {
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 32, height: 32)
                            .clipShape(Circle())
                    } else {
                        Image(systemName: "sparkles")
                            .foregroundColor(.white)
                            .font(.system(size: 18, weight: .medium))
                    }
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(assistantName)
                        .font(ChatDesignTokens.Typography.headerTitle)
                        .foregroundColor(ChatDesignTokens.Colors.primaryText)
                    
                    Text(isConnected ? "Online" : "Offline")
                        .font(ChatDesignTokens.Typography.headerSubtitle)
                        .foregroundColor(isConnected ? ChatDesignTokens.Colors.statusOnline : ChatDesignTokens.Colors.statusDisconnected)
                }
            }
            
            Spacer()
            
            // Settings button (gear icon)
            Button(action: { onSettingsTap?() }) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 20))
                    .foregroundColor(ChatDesignTokens.Colors.iconButton)
                    .frame(width: ChatDesignTokens.Layout.minButtonSize, height: ChatDesignTokens.Layout.minButtonSize)
            }
            
            // Speaker output toggle (earpiece vs speaker)
            Button(action: { onSpeakerToggle?() }) {
                Image(systemName: isSpeakerOutput ? "speaker.wave.2.fill" : "phone.fill")
                    .font(.system(size: 20))
                    .foregroundColor(ChatDesignTokens.Colors.iconButton)
                    .frame(width: ChatDesignTokens.Layout.minButtonSize, height: ChatDesignTokens.Layout.minButtonSize)
            }
            
            // Connect/Disconnect button
            Button(action: { onConnectionToggle?() }) {
                Image(systemName: isConnected ? "wifi.slash" : "wifi")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(isConnected ? ChatDesignTokens.Colors.statusOnline : ChatDesignTokens.Colors.iconButton)
                    .frame(width: ChatDesignTokens.Layout.minButtonSize, height: ChatDesignTokens.Layout.minButtonSize)
            }
        }
        .padding(.horizontal, ChatDesignTokens.Spacing.horizontal)
        .padding(.vertical, 14)
        .background(ChatDesignTokens.Colors.headerBackground)
    }
}

#Preview {
    VStack(spacing: 0) {
        ChatHeader(
            assistantName: "BadgerAI Assistant",
            isConnected: true,
            isSpeakerOutput: true,
            onSpeakerToggle: {},
            onSettingsTap: {},
            onConnectionToggle: {}
        )
        
        ChatHeader(
            assistantName: "BadgerAI Assistant",
            isConnected: false,
            isSpeakerOutput: false,
            onSpeakerToggle: {},
            onSettingsTap: {},
            onConnectionToggle: {}
        )
        
        Spacer()
    }
    .background(ChatDesignTokens.Colors.background)
}
