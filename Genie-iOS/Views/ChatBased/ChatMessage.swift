import Foundation

/// Lightweight message model for chat-based UI display
struct ChatMessage: Identifiable, Equatable {
    let id: UUID
    let role: MessageRole
    let content: String
    let timestamp: Date
    
    init(
        id: UUID = UUID(),
        role: MessageRole,
        content: String,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.timestamp = timestamp
    }
    
    /// Format timestamp for display (e.g., "10:30 AM")
    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: timestamp)
    }
    
    /// Check if this is a user message
    var isUser: Bool {
        role == .user
    }
    
    /// Check if this is an assistant message
    var isAssistant: Bool {
        role == .assistant
    }
}

/// Quick action model for chat interface
struct QuickAction: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let isPrimary: Bool
    let action: () -> Void
    
    init(title: String, isPrimary: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.isPrimary = isPrimary
        self.action = action
    }
    
    static func == (lhs: QuickAction, rhs: QuickAction) -> Bool {
        lhs.id == rhs.id && lhs.title == rhs.title && lhs.isPrimary == rhs.isPrimary
    }
}
