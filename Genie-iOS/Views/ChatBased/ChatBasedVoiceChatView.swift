import SwiftUI

struct ChatBasedVoiceChatView: View {
    @StateObject private var viewModel = iOSVoiceChatViewModel()
    @FocusState private var isInputFocused: Bool
    @State private var messageText = ""
    @State private var showAttachmentPicker = false
    @State private var showSettings = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            ChatHeader(
                assistantName: "BadgerAI Assistant",
                isConnected: viewModel.isConnected,
                isSpeakerOutput: viewModel.isSpeakerOutput,
                onSpeakerToggle: {
                    viewModel.toggleAudioOutput()
                },
                onSettingsTap: {
                    showSettings = true
                },
                onConnectionToggle: {
                    Task {
                        if viewModel.isConnected {
                            await viewModel.disconnect()
                        } else {
                            await viewModel.connect()
                        }
                    }
                }
            )
            
            // Message list
            ChatMessageList(
                messages: viewModel.conversationMessages,
                isModelSpeaking: viewModel.isModelSpeaking,
                currentTranscription: viewModel.lastTranscription,
                isSearching: viewModel.isSearching,
                searchType: viewModel.searchType
            )
            
            // Quick actions
            ChatQuickActions(
                actions: quickActionItems,
                onActionTap: { action in
                    action.action()
                }
            )
            
            // Input bar
            ChatInputBar(
                messageText: $messageText,
                isInputFocused: $isInputFocused,
                isConnected: viewModel.isConnected,
                isLiveModeActive: viewModel.isLiveModeActive,
                isDictating: viewModel.isDictating,
                isVoiceDetected: viewModel.isVoiceDetected,
                onSend: {
                    guard !messageText.isEmpty else { return }
                    let text = messageText
                    messageText = ""
                    isInputFocused = false
                    Task {
                        await viewModel.sendText(text)
                    }
                },
                onLiveModeToggle: {
                    Task {
                        await viewModel.toggleLiveMode()
                    }
                },
                onDictationToggle: {
                    viewModel.toggleDictation { text in
                        messageText = text
                    }
                },
                onAttachment: {
                    showAttachmentPicker = true
                }
            )
        }
        .background(ChatDesignTokens.Colors.background)
        .alert("Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage)
        }
        .confirmationDialog("Add Attachment", isPresented: $showAttachmentPicker) {
            Button("Photo Library") {
                viewModel.showPhotoPicker = true
            }
            Button("Document") {
                viewModel.showDocumentPicker = true
            }
            Button("Cancel", role: .cancel) { }
        }
        .sheet(isPresented: $viewModel.showPhotoPicker) {
            PhotoPickerView(viewModel: viewModel)
        }
        .sheet(isPresented: $showSettings) {
            IOSSettingsView()
        }
        .onAppear {
            // Add welcome message if no messages exist
            if viewModel.conversationMessages.isEmpty {
                viewModel.addAssistantMessage("Hi there! How can I help you today?")
            }
        }
        .onDisappear {
            Task {
                await viewModel.disconnect()
            }
        }
        // Track assistant responses and add them as messages
        .onChange(of: viewModel.isModelSpeaking) { wasSpeak, isSpeaking in
            // When model stops speaking, add the transcription as a message
            if wasSpeak && !isSpeaking && !viewModel.lastTranscription.isEmpty {
                viewModel.addAssistantMessage(viewModel.lastTranscription)
            }
        }
    }
    
    // MARK: - Quick Actions
    
    private var quickActionItems: [QuickAction] {
        let agentMode = viewModel.agentMode
        
        switch agentMode {
        case .search:
            return [
                QuickAction(title: "Search") {
                    sendQuickMessage("I'd like to search for something")
                },
                QuickAction(title: "Summarize") {
                    sendQuickMessage("Can you summarize what we discussed?")
                },
                QuickAction(title: "Explain") {
                    sendQuickMessage("Can you explain that in more detail?")
                }
            ]
        case .customerService:
            return [
                QuickAction(title: "Check Status") {
                    sendQuickMessage("I'd like to check the status of my order")
                },
                QuickAction(title: "Cancel Order") {
                    sendQuickMessage("I need to cancel an order")
                },
                QuickAction(title: "Speak to Agent") {
                    sendQuickMessage("I'd like to speak to a human agent")
                }
            ]
        case .coding:
            return [
                QuickAction(title: "Debug") {
                    sendQuickMessage("Can you help me debug this code?")
                },
                QuickAction(title: "Explain") {
                    sendQuickMessage("Can you explain how this code works?")
                },
                QuickAction(title: "Optimize") {
                    sendQuickMessage("Can you help optimize this code?")
                }
            ]
        }
    }
    
    private func sendQuickMessage(_ text: String) {
        Task {
            await viewModel.sendText(text)
        }
    }
}

// MARK: - Photo Picker View

struct PhotoPickerView: UIViewControllerRepresentable {
    @ObservedObject var viewModel: iOSVoiceChatViewModel
    @Environment(\.dismiss) private var dismiss
    
    func makeUIViewController(context: Context) -> UIViewController {
        let controller = UIViewController()
        DispatchQueue.main.async {
            viewModel.presentPhotoPicker(from: controller)
        }
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}
}

#Preview {
    ChatBasedVoiceChatView()
}
