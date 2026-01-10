import SwiftUI
import Combine

/// Visual indicator shown when a search or tool call is in progress
struct SearchIndicatorView: View {
    let searchType: String
    let isSearching: Bool
    
    @State private var dotCount = 0
    private let timer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()
    
    var body: some View {
        if isSearching {
            HStack(spacing: 8) {
                // Animated search icon
                Image(systemName: searchIcon)
                    .font(.system(size: 14))
                    .foregroundColor(ChatDesignTokens.Colors.statusOnline)
                    .symbolEffect(.pulse, isActive: isSearching)
                
                // Search type label with animated dots
                Text(searchLabel + animatedDots)
                    .font(ChatDesignTokens.Typography.roleLabel)
                    .foregroundColor(ChatDesignTokens.Colors.secondaryText)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(ChatDesignTokens.Colors.assistantBubble.opacity(0.8))
            )
            .transition(.scale.combined(with: .opacity))
            .onReceive(timer) { _ in
                dotCount = (dotCount + 1) % 4
            }
        }
    }
    
    private var searchIcon: String {
        let type = ConversationFillerService.getSearchType(for: searchType)
        return type.icon
    }
    
    private var searchLabel: String {
        let type = ConversationFillerService.getSearchType(for: searchType)
        return type.rawValue
    }
    
    private var animatedDots: String {
        String(repeating: ".", count: dotCount)
    }
}

/// A more prominent search indicator for the message list
struct SearchInProgressBubble: View {
    let searchType: String
    
    @State private var isAnimating = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Assistant")
                .font(ChatDesignTokens.Typography.roleLabel)
                .foregroundColor(ChatDesignTokens.Colors.roleLabel)
                .padding(.leading, 48)
            
            HStack(alignment: .top, spacing: 8) {
                // Avatar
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
                    
                    Image(systemName: "sparkles")
                        .foregroundColor(.white)
                        .font(.system(size: 14, weight: .medium))
                }
                
                // Search indicator bubble
                HStack(spacing: 10) {
                    // Pulsing search icon
                    Image(systemName: searchIcon)
                        .font(.system(size: 16))
                        .foregroundColor(ChatDesignTokens.Colors.statusOnline)
                        .scaleEffect(isAnimating ? 1.1 : 1.0)
                        .animation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true), value: isAnimating)
                    
                    Text(searchLabel)
                        .font(ChatDesignTokens.Typography.messageFont)
                        .foregroundColor(ChatDesignTokens.Colors.assistantBubbleText)
                    
                    // Animated dots
                    HStack(spacing: 4) {
                        ForEach(0..<3) { index in
                            Circle()
                                .fill(ChatDesignTokens.Colors.assistantBubbleText)
                                .frame(width: 6, height: 6)
                                .scaleEffect(isAnimating ? 1.0 : 0.5)
                                .animation(
                                    .easeInOut(duration: 0.4)
                                    .repeatForever(autoreverses: true)
                                    .delay(Double(index) * 0.15),
                                    value: isAnimating
                                )
                        }
                    }
                }
                .padding(.horizontal, ChatDesignTokens.Spacing.bubbleHorizontal)
                .padding(.vertical, ChatDesignTokens.Spacing.bubbleVertical)
                .background(ChatDesignTokens.Colors.assistantBubble)
                .clipShape(RoundedRectangle(cornerRadius: ChatDesignTokens.CornerRadius.messageBubble))
                
                Spacer(minLength: 60)
            }
        }
        .onAppear {
            isAnimating = true
        }
    }
    
    private var searchIcon: String {
        let type = ConversationFillerService.getSearchType(for: searchType)
        return type.icon
    }
    
    private var searchLabel: String {
        let type = ConversationFillerService.getSearchType(for: searchType)
        return type.rawValue
    }
}

#Preview("Search Indicator") {
    VStack(spacing: 20) {
        SearchIndicatorView(searchType: "web_search", isSearching: true)
        SearchIndicatorView(searchType: "lookup_customer", isSearching: true)
        SearchIndicatorView(searchType: "x_search", isSearching: true)
    }
    .padding()
    .background(ChatDesignTokens.Colors.background)
}

#Preview("Search Bubble") {
    VStack(spacing: 20) {
        SearchInProgressBubble(searchType: "web_search")
        SearchInProgressBubble(searchType: "lookup_customer")
    }
    .padding()
    .background(ChatDesignTokens.Colors.background)
}
