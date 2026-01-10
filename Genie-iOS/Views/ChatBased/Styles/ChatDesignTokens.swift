import SwiftUI

/// Design tokens for the chat-based UI - matching chatinterface.png design
enum ChatDesignTokens {
    enum Colors {
        // Background colors - dark theme
        static let background = Color(red: 0.08, green: 0.09, blue: 0.14) // Very dark blue-gray
        static let headerBackground = Color(red: 0.10, green: 0.11, blue: 0.16)
        static let inputBarBackground = Color(red: 0.10, green: 0.11, blue: 0.16)
        
        // Message bubble colors
        static let userBubble = Color(red: 0.13, green: 0.59, blue: 0.95) // Bright blue #2196F3
        static let assistantBubble = Color(red: 0.22, green: 0.24, blue: 0.30) // Dark gray
        
        // Text colors
        static let primaryText = Color.white
        static let secondaryText = Color.white.opacity(0.5)
        static let userBubbleText = Color.white
        static let assistantBubbleText = Color.white
        static let dateSeparatorText = Color.white.opacity(0.4)
        static let roleLabel = Color.white.opacity(0.5)
        
        // Input bar colors
        static let inputBackground = Color(red: 0.15, green: 0.16, blue: 0.22)
        static let inputPlaceholder = Color.white.opacity(0.4)
        static let inputBorder = Color.white.opacity(0.1)
        
        // Action button colors - outlined style
        static let quickActionBackground = Color.clear
        static let quickActionBorder = Color.white.opacity(0.3)
        static let quickActionText = Color.white.opacity(0.9)
        
        // Status colors
        static let statusOnline = Color(red: 0.0, green: 0.8, blue: 0.6) // Cyan-green for "Online"
        static let statusConnected = Color.green
        static let statusDisconnected = Color.gray
        static let statusListening = Color.green
        static let statusThinking = Color.purple
        static let statusSpeaking = Color.blue
        
        // Button colors
        static let iconButton = Color.white.opacity(0.7)
        static let iconButtonActive = Color.white
        static let attachmentButton = Color.white.opacity(0.6)
        static let micButton = Color.white.opacity(0.7)
        static let voiceButton = Color(red: 0.13, green: 0.59, blue: 0.95) // Blue accent
        
        // Avatar gradient
        static let avatarGradientStart = Color(red: 0.2, green: 0.4, blue: 0.8)
        static let avatarGradientEnd = Color(red: 0.3, green: 0.5, blue: 0.9)
    }
    
    enum Spacing {
        static let messageVertical: CGFloat = 16
        static let sectionVertical: CGFloat = 20
        static let horizontal: CGFloat = 16
        static let small: CGFloat = 4
        static let medium: CGFloat = 8
        static let large: CGFloat = 12
        static let bubbleHorizontal: CGFloat = 14
        static let bubbleVertical: CGFloat = 12
    }
    
    enum CornerRadius {
        static let messageBubble: CGFloat = 16
        static let inputField: CGFloat = 24
        static let actionButton: CGFloat = 20
        static let circularButton: CGFloat = 22
        static let avatar: CGFloat = 20
    }
    
    enum Typography {
        static let messageFont = Font.system(size: 16)
        static let timestampFont = Font.system(size: 12)
        static let headerTitle = Font.system(size: 18, weight: .semibold)
        static let headerSubtitle = Font.system(size: 13)
        static let inputFont = Font.system(size: 16)
        static let actionFont = Font.system(size: 14, weight: .medium)
        static let roleLabel = Font.system(size: 13)
        static let dateSeparator = Font.system(size: 12, weight: .medium)
    }
    
    enum Layout {
        static let headerHeight: CGFloat = 70
        static let inputBarHeight: CGFloat = 60
        static let quickActionsHeight: CGFloat = 50
        static let minButtonSize: CGFloat = 44
        static let avatarSize: CGFloat = 40
        static let smallAvatarSize: CGFloat = 36
        static let iconSize: CGFloat = 24
    }
}
