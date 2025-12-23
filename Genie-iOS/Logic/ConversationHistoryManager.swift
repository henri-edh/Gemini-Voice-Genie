//
//  ConversationHistoryManager.swift
//  Genie-iOS
//
//  Persistence layer for conversation history using SwiftData
//

import Foundation
import SwiftData
import Combine

/// Manages conversation history persistence with SwiftData
@MainActor
final class ConversationHistoryManager: ObservableObject {

    // MARK: - Published Properties

    @Published var conversations: [Conversation] = []
    @Published var currentConversation: Conversation?
    @Published var errorMessage: String?

    // MARK: - Dependencies

    private let modelContext: ModelContext

    // MARK: - Initialization

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadConversations()
    }

    // MARK: - Fetch Operations

    func loadConversations() {
        do {
            let descriptor = Conversation.recent(limit: 100)
            conversations = try modelContext.fetch(descriptor)
        } catch {
            errorMessage = "Failed to load conversations: \(error.localizedDescription)"
        }
    }

    func searchConversations(_ query: String) {
        guard !query.isEmpty else {
            loadConversations()
            return
        }

        do {
            let descriptor = Conversation.search(query: query)
            conversations = try modelContext.fetch(descriptor)
        } catch {
            errorMessage = "Search failed: \(error.localizedDescription)"
        }
    }

    func filterByAgentMode(_ mode: AgentMode) {
        do {
            let descriptor = Conversation.byAgentMode(mode)
            conversations = try modelContext.fetch(descriptor)
        } catch {
            errorMessage = "Filter failed: \(error.localizedDescription)"
        }
    }

    // MARK: - Conversation Operations

    func createConversation(
        title: String = "New Conversation",
        agentMode: AgentMode = .search
    ) -> Conversation {
        let conversation = Conversation(
            title: title,
            agentMode: agentMode.rawValue
        )

        modelContext.insert(conversation)
        currentConversation = conversation
        conversations.insert(conversation, at: 0)

        try? modelContext.save()
        return conversation
    }

    func updateConversationTitle(_ title: String) {
        guard let conversation = currentConversation else { return }
        conversation.title = title
        conversation.updatedAt = Date()
        save()
    }

    func deleteConversation(_ conversation: Conversation) {
        modelContext.delete(conversation)
        conversations.removeAll { $0.id == conversation.id }

        if currentConversation?.id == conversation.id {
            currentConversation = nil
        }

        save()
    }

    func deleteConversations(at offsets: IndexSet) {
        for index in offsets {
            let conversation = conversations[index]
            deleteConversation(conversation)
        }
    }

    func setCurrentConversation(_ conversation: Conversation) {
        currentConversation = conversation
    }

    // MARK: - Message Operations

    func addUserMessage(_ content: String) {
        guard let conversation = currentConversation else {
            // Create a new conversation if none exists
            _ = createConversation()
            guard let conv = currentConversation else { return }
            addUserMessageToConversation(conv, content: content)
            return
        }

        addUserMessageToConversation(conversation, content: content)
    }

    private func addUserMessageToConversation(_ conversation: Conversation, content: String) {
        let message = Message(role: .user, content: content, conversation: conversation)
        conversation.messages.append(message)
        conversation.updatedAt = Date()

        // Update title based on first message
        if conversation.title == "New Conversation" && conversation.messages.count <= 2 {
            conversation.title = String(content.prefix(40))
        }

        save()
    }

    func addAssistantMessage(_ content: String) {
        guard let conversation = currentConversation else { return }

        let message = Message(role: .assistant, content: content, conversation: conversation)
        conversation.messages.append(message)
        conversation.updatedAt = Date()

        save()
    }

    func updateTranscription(_ text: String) {
        guard let conversation = currentConversation else { return }

        // Update or create last assistant message with transcription
        if let lastMessage = conversation.messages.last, lastMessage.roleEnum == .assistant {
            lastMessage.content = text
        } else {
            addAssistantMessage(text)
        }

        save()
    }

    func updateTokenCount(_ count: Int) {
        guard let conversation = currentConversation else { return }
        conversation.tokenCount = count
        save()
    }

    // MARK: - Export

    func exportConversation(_ conversation: Conversation) -> String {
        var output = """
        # \(conversation.title)
        **Agent Mode:** \(conversation.agentModeEnum.displayName)
        **Date:** \(DateFormatter.long.string(from: conversation.createdAt))
        **Tokens:** \(conversation.tokenCount)

        """

        for message in conversation.messages {
            output += "\n**\(message.roleEnum.displayName):** \(message.content)\n"
        }

        return output
    }

    func exportAllConversations() -> String {
        conversations.map { exportConversation($0) }.joined(separator: "\n\n---\n\n")
    }

    // MARK: - Persistence

    private func save() {
        do {
            try modelContext.save()
            // Refresh conversations array
            loadConversations()
        } catch {
            errorMessage = "Failed to save: \(error.localizedDescription)"
        }
    }
}

// Note: AgentMode.displayName is defined in AgentConfiguration.swift

extension MessageRole {
    var displayName: String {
        switch self {
        case .user: return "You"
        case .assistant: return "Genie"
        case .system: return "System"
        }
    }
}

extension DateFormatter {
    static let long: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.timeStyle = .short
        return formatter
    }()
}
