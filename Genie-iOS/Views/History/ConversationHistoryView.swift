//
//  ConversationHistoryView.swift
//  Genie-iOS
//
//  Conversation history list with search and filtering
//

import SwiftUI
import SwiftData

/// Main conversation history view
struct ConversationHistoryView: View {

    // MARK: - Environment

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // MARK: - State

    @State private var manager: ConversationHistoryManager?
    @State private var searchText = ""
    @State private var filterMode: AgentMode? = nil
    @State private var showingExportOptions = false
    @State private var exportConversation: Conversation?
    @State private var showingDeleteAlert = false
    @State private var conversationToDelete: Conversation?

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                Color.black.ignoresSafeArea()

                if let manager = manager {
                    content(with: manager)
                } else {
                    ProgressView("Loading...")
                        .foregroundColor(.white)
                }
            }
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            showingExportOptions = true
                        } label: {
                            Label("Export All", systemImage: "square.and.arrow.up")
                        }

                        if filterMode != nil {
                            Button {
                                filterMode = nil
                            } label: {
                                Label("Clear Filter", systemImage: "xmark.circle")
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Search conversations...")
            .onChange(of: searchText) { _, newValue in
                manager?.searchConversations(newValue)
            }
        }
        .onAppear {
            setupManager()
        }
        .sheet(isPresented: $showingExportOptions) {
            exportOptionsSheet
        }
        .confirmationDialog("Delete Conversation", isPresented: $showingDeleteAlert, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let conversation = conversationToDelete {
                    manager?.deleteConversation(conversation)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This action cannot be undone.")
        }
    }

    // MARK: - Content

    @ViewBuilder
    private func content(with manager: ConversationHistoryManager) -> some View {
        if manager.conversations.isEmpty {
            emptyState
        } else {
            List {
                ForEach(manager.conversations) { conversation in
                    ConversationRow(conversation: conversation)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            // Handle tap - maybe open detail view
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                conversationToDelete = conversation
                                showingDeleteAlert = true
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }

                            Button {
                                exportConversation = conversation
                                showingExportOptions = true
                            } label: {
                                Label("Export", systemImage: "square.and.arrow.up")
                            }
                            .tint(.blue)
                        }
                }
                .onDelete(perform: deleteConversations)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 60))
                .foregroundColor(.secondary)

            Text("No conversations yet")
                .font(.title2)
                .foregroundColor(.white)

            Text("Start a voice chat to see your conversation history here.")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Export Sheet

    private var exportOptionsSheet: some View {
        NavigationStack {
            List {
                if let conversation = exportConversation {
                    // Single conversation export
                    Section {
                        Button {
                            exportSingleConversation(conversation)
                        } label: {
                            Label("Export This Conversation", systemImage: "doc.text")
                        }
                    } header: {
                        Text("Single Conversation")
                    } footer: {
                        Text(conversation.title)
                    }
                } else {
                    // Export all
                    Section {
                        Button {
                            exportAllConversations()
                        } label: {
                            Label("Export All Conversations", systemImage: "doc.text.fill")
                        }
                    } header: {
                        Text("All Conversations")
                    } footer: {
                        Text("Export \(manager?.conversations.count ?? 0) conversations")
                    }
                }
            }
            .navigationTitle("Export")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        showingExportOptions = false
                        exportConversation = nil
                    }
                }
            }
        }
    }

    // MARK: - Actions

    private func setupManager() {
        if manager == nil {
            manager = ConversationHistoryManager(modelContext: modelContext)
        }
    }

    private func deleteConversations(at offsets: IndexSet) {
        manager?.deleteConversations(at: offsets)
    }

    private func exportSingleConversation(_ conversation: Conversation) {
        let content = manager?.exportConversation(conversation) ?? ""
        shareText(content)
        showingExportOptions = false
        exportConversation = nil
    }

    private func exportAllConversations() {
        let content = manager?.exportAllConversations() ?? ""
        shareText(content)
        showingExportOptions = false
    }

    private func shareText(_ text: String) {
        // TODO: Implement share sheet
        print("Exporting: \(text.prefix(100))...")
    }
}

// MARK: - Conversation Row

struct ConversationRow: View {
    let conversation: Conversation

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(conversation.title)
                    .font(.headline)
                    .foregroundColor(.white)

                Spacer()

                Text(conversation.formattedDate)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack(spacing: 12) {
                // Agent mode badge
                Text(conversation.agentModeEnum.displayName)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(backgroundColorForMode)
                    )
                    .foregroundColor(.white)

                // Message count
                if !conversation.messages.isEmpty {
                    Image(systemName: "bubble.left.and.bubble.right")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text("\(conversation.messages.count)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                // Token count
                if conversation.tokenCount > 0 {
                    Text("\(conversation.tokenCount) tokens")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 8)
    }

    private var backgroundColorForMode: Color {
        switch conversation.agentModeEnum {
        case .search:
            return .blue
        case .customerService:
            return .green
        case .coding:
            return .purple
        }
    }
}

// MARK: - Preview

#Preview("History View - Empty") {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Conversation.self, configurations: config)

    return ConversationHistoryView()
        .modelContainer(container)
        .preferredColorScheme(.dark)
}

#Preview("History View - With Data") {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(for: Conversation.self, configurations: config)

    // Add preview data
    for conversation in Conversation.previewConversations {
        container.mainContext.insert(conversation)
    }

    return ConversationHistoryView()
        .modelContainer(container)
        .preferredColorScheme(.dark)
}
