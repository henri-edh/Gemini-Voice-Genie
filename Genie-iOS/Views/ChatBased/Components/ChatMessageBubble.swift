import SwiftUI

struct ChatMessageBubble: View {
    let message: ChatMessage
    let showAvatar: Bool
    
    init(message: ChatMessage, showAvatar: Bool = true) {
        self.message = message
        self.showAvatar = showAvatar
    }
    
    var body: some View {
        VStack(alignment: message.isUser ? .trailing : .leading, spacing: 6) {
            // Role label for assistant messages
            if message.isAssistant {
                Text("Assistant")
                    .font(ChatDesignTokens.Typography.roleLabel)
                    .foregroundColor(ChatDesignTokens.Colors.roleLabel)
                    .padding(.leading, showAvatar ? 48 : 0)
            }
            
            HStack(alignment: .top, spacing: 8) {
                // Avatar for assistant (left side)
                if message.isAssistant && showAvatar {
                    avatarView
                }
                
                if message.isUser {
                    Spacer(minLength: 60)
                }
                
                // Message bubble
                Text(message.content)
                    .font(ChatDesignTokens.Typography.messageFont)
                    .foregroundColor(textColor)
                    .padding(.horizontal, ChatDesignTokens.Spacing.bubbleHorizontal)
                    .padding(.vertical, ChatDesignTokens.Spacing.bubbleVertical)
                    .background(backgroundColor)
                    .clipShape(RoundedRectangle(cornerRadius: ChatDesignTokens.CornerRadius.messageBubble))
                
                if message.isAssistant {
                    Spacer(minLength: 60)
                }
            }
        }
    }
    
    private var avatarView: some View {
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
                .frame(width: ChatDesignTokens.Layout.smallAvatarSize, height: ChatDesignTokens.Layout.smallAvatarSize)
            
            if let image = UIImage(named: "badgerai-logo") {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 24, height: 24)
                    .clipShape(Circle())
            } else {
                Image(systemName: "sparkles")
                    .foregroundColor(.white)
                    .font(.system(size: 14, weight: .medium))
            }
        }
    }
    
    private var textColor: Color {
        message.isUser
            ? ChatDesignTokens.Colors.userBubbleText
            : ChatDesignTokens.Colors.assistantBubbleText
    }
    
    private var backgroundColor: Color {
        message.isUser
            ? ChatDesignTokens.Colors.userBubble
            : ChatDesignTokens.Colors.assistantBubble
    }
}

#Preview {
    VStack(spacing: 16) {
        ChatMessageBubble(message: ChatMessage(
            role: .assistant,
            content: "Hi there! How can I help you today?",
            timestamp: Date()
        ))
        
        ChatMessageBubble(message: ChatMessage(
            role: .user,
            content: "I need to return an item.",
            timestamp: Date().addingTimeInterval(60)
        ))
        
        ChatMessageBubble(message: ChatMessage(
            role: .assistant,
            content: "Sure, I can help with that. What is your order number?",
            timestamp: Date().addingTimeInterval(120)
        ))
    }
    .padding()
    .background(ChatDesignTokens.Colors.background)
}
