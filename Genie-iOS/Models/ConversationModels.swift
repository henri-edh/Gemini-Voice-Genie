//
//  ConversationModels.swift
//  Genie-iOS
//
//  SwiftData models for conversation history
//

import Foundation
import SwiftData

// MARK: - Conversation

@Model
final class Conversation {

    var id: UUID
    var title: String
    var agentMode: String
    var createdAt: Date
    var updatedAt: Date
    var messages: [Message]
    var tokenCount: Int

    init(
        id: UUID = UUID(),
        title: String = "New Conversation",
        agentMode: String = AgentMode.search.rawValue,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        tokenCount: Int = 0
    ) {
        self.id = id
        self.title = title
        self.agentMode = agentMode
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.messages = []
        self.tokenCount = tokenCount
    }

    var agentModeEnum: AgentMode {
        AgentMode(rawValue: agentMode) ?? .search
    }

    var formattedDate: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: createdAt, relativeTo: Date())
    }

    var shortTitle: String {
        if title.count > 30 {
            return title.prefix(27) + "..."
        }
        return title
    }
}

// MARK: - Message

@Model
final class Message {

    var id: UUID
    var role: String // "user" or "assistant"
    var content: String
    var timestamp: Date
    var conversation: Conversation?

    init(
        id: UUID = UUID(),
        role: MessageRole,
        content: String,
        timestamp: Date = Date(),
        conversation: Conversation? = nil
    ) {
        self.id = id
        self.role = role.rawValue
        self.content = content
        self.timestamp = timestamp
        self.conversation = conversation
    }

    var roleEnum: MessageRole {
        MessageRole(rawValue: role) ?? .user
    }

    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: timestamp)
    }
}

// MARK: - Supporting Types

enum MessageRole: String, Codable {
    case user
    case assistant
    case system
}

// MARK: - Extensions for Query

extension Conversation {
    static func recent(limit: Int = 50) -> FetchDescriptor<Conversation> {
        var descriptor = FetchDescriptor<Conversation>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        descriptor.fetchLimit = limit
        return descriptor
    }

    static func byAgentMode(_ mode: AgentMode) -> FetchDescriptor<Conversation> {
        let modeString = mode.rawValue
        return FetchDescriptor<Conversation>(
            predicate: #Predicate<Conversation> { $0.agentMode == modeString },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
    }

    static func search(query: String) -> FetchDescriptor<Conversation> {
        let queryLower = query.lowercased()
        return FetchDescriptor<Conversation>(
            predicate: #Predicate<Conversation> { conversation in
                conversation.title.localizedStandardContains(query)
            },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
    }
}

// MARK: - Preview Data

extension Conversation {
    static let previewConversations: [Conversation] = {
        let conv1 = Conversation(
            title: "Planning a trip to Japan",
            agentMode: AgentMode.search.rawValue,
            createdAt: Date().addingTimeInterval(-86400 * 2),
            tokenCount: 1250
        )

        let conv2 = Conversation(
            title: "Debugging SwiftUI animation issue",
            agentMode: AgentMode.coding.rawValue,
            createdAt: Date().addingTimeInterval(-86400),
            tokenCount: 3400
        )

        let conv3 = Conversation(
            title: "Order status inquiry",
            agentMode: AgentMode.customerService.rawValue,
            createdAt: Date().addingTimeInterval(-3600),
            tokenCount: 850
        )

        conv1.messages = [
            Message(role: .user, content: "What's the best time to visit Japan?", timestamp: Date().addingTimeInterval(-86400 * 2)),
            Message(role: .assistant, content: "Spring (March-May) and fall (September-November) are ideal times to visit Japan.", timestamp: Date().addingTimeInterval(-86400 * 2 + 60))
        ]

        conv2.messages = [
            Message(role: .user, content: "My animation isn't working properly", timestamp: Date().addingTimeInterval(-86400)),
            Message(role: .assistant, content: "I can help you debug that. What type of animation are you using?", timestamp: Date().addingTimeInterval(-86400 + 30))
        ]

        conv3.messages = [
            Message(role: .user, content: "Where is my order #12345?", timestamp: Date().addingTimeInterval(-3600)),
            Message(role: .assistant, content: "Your order is out for delivery and should arrive today.", timestamp: Date().addingTimeInterval(-3600 + 20))
        ]

        return [conv1, conv2, conv3]
    }()
}
