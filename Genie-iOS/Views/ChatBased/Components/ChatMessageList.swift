import SwiftUI

struct ChatMessageList: View {
    let messages: [ChatMessage]
    let isModelSpeaking: Bool
    let currentTranscription: String
    let isSearching: Bool
    let searchType: String
    
    init(
        messages: [ChatMessage],
        isModelSpeaking: Bool,
        currentTranscription: String,
        isSearching: Bool = false,
        searchType: String = ""
    ) {
        self.messages = messages
        self.isModelSpeaking = isModelSpeaking
        self.currentTranscription = currentTranscription
        self.isSearching = isSearching
        self.searchType = searchType
    }
    
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: ChatDesignTokens.Spacing.messageVertical) {
                    // Date separator at the top
                    if !messages.isEmpty {
                        dateSeparator
                            .padding(.top, 8)
                    }
                    
                    ForEach(messages) { message in
                        ChatMessageBubble(message: message)
                            .id(message.id)
                            .transition(.asymmetric(
                                insertion: .move(edge: .bottom).combined(with: .opacity),
                                removal: .opacity
                            ))
                    }
                    
                    // Search in progress indicator
                    if isSearching && !searchType.isEmpty {
                        SearchInProgressBubble(searchType: searchType)
                            .id("search-indicator")
                            .transition(.asymmetric(
                                insertion: .scale.combined(with: .opacity),
                                removal: .opacity
                            ))
                    }
                    
                    // Live transcription indicator during speech
                    if isModelSpeaking && !currentTranscription.isEmpty {
                        liveTranscriptionBubble
                            .transition(.opacity)
                    }
                    
                    // Spacer at bottom for scrolling
                    Color.clear
                        .frame(height: 8)
                        .id("bottom")
                }
                .padding(.horizontal, ChatDesignTokens.Spacing.horizontal)
                .animation(.easeInOut(duration: 0.3), value: isSearching)
            }
            .background(ChatDesignTokens.Colors.background)
            .onChange(of: messages.count) { _, _ in
                scrollToBottom(proxy: proxy)
            }
            .onChange(of: currentTranscription) { _, _ in
                if isModelSpeaking {
                    scrollToBottom(proxy: proxy)
                }
            }
            .onChange(of: isSearching) { _, newValue in
                if newValue {
                    scrollToBottom(proxy: proxy)
                }
            }
            .onAppear {
                scrollToBottom(proxy: proxy)
            }
        }
    }
    
    private var dateSeparator: some View {
        HStack {
            Spacer()
            Text(formattedDateSeparator)
                .font(ChatDesignTokens.Typography.dateSeparator)
                .foregroundColor(ChatDesignTokens.Colors.dateSeparatorText)
            Spacer()
        }
        .padding(.vertical, 8)
    }
    
    private var formattedDateSeparator: String {
        guard let firstMessage = messages.first else {
            return "TODAY"
        }
        
        let calendar = Calendar.current
        let formatter = DateFormatter()
        
        if calendar.isDateInToday(firstMessage.timestamp) {
            formatter.dateFormat = "'TODAY,' h:mm a"
        } else if calendar.isDateInYesterday(firstMessage.timestamp) {
            formatter.dateFormat = "'YESTERDAY,' h:mm a"
        } else {
            formatter.dateFormat = "MMM d, h:mm a"
        }
        
        return formatter.string(from: firstMessage.timestamp).uppercased()
    }
    
    private var liveTranscriptionBubble: some View {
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
                
                HStack(spacing: 0) {
                    Text(currentTranscription)
                        .font(ChatDesignTokens.Typography.messageFont)
                        .foregroundColor(ChatDesignTokens.Colors.assistantBubbleText)
                    
                    // Typing indicator dots
                    HStack(spacing: 3) {
                        ForEach(0..<3) { index in
                            Circle()
                                .fill(ChatDesignTokens.Colors.assistantBubbleText.opacity(0.6))
                                .frame(width: 6, height: 6)
                                .opacity(typingDotOpacity(for: index))
                        }
                    }
                    .padding(.leading, 6)
                }
                .padding(.horizontal, ChatDesignTokens.Spacing.bubbleHorizontal)
                .padding(.vertical, ChatDesignTokens.Spacing.bubbleVertical)
                .background(ChatDesignTokens.Colors.assistantBubble.opacity(0.9))
                .clipShape(RoundedRectangle(cornerRadius: ChatDesignTokens.CornerRadius.messageBubble))
                
                Spacer(minLength: 60)
            }
        }
    }
    
    private func typingDotOpacity(for index: Int) -> Double {
        let base = Double(Date().timeIntervalSince1970 * 3)
        return (sin(base + Double(index) * 0.7) + 1) / 2
    }
    
    private func scrollToBottom(proxy: ScrollViewProxy) {
        if let lastMessage = messages.last {
            withAnimation(.easeInOut(duration: 0.3)) {
                proxy.scrollTo(lastMessage.id, anchor: .bottom)
            }
        } else {
            withAnimation(.easeInOut(duration: 0.3)) {
                proxy.scrollTo("bottom")
            }
        }
    }
}

#Preview("Normal") {
    ChatMessageList(
        messages: [
            ChatMessage(role: .assistant, content: "Hi there! How can I help you today?"),
            ChatMessage(role: .user, content: "I need to return an item."),
            ChatMessage(role: .assistant, content: "Sure, I can help with that. What is your order number?")
        ],
        isModelSpeaking: false,
        currentTranscription: ""
    )
}

#Preview("Searching") {
    ChatMessageList(
        messages: [
            ChatMessage(role: .assistant, content: "Hi there! How can I help you today?"),
            ChatMessage(role: .user, content: "What's the weather in Tokyo?"),
            ChatMessage(role: .assistant, content: "Let me search for that information.")
        ],
        isModelSpeaking: false,
        currentTranscription: "",
        isSearching: true,
        searchType: "web_search"
    )
}
