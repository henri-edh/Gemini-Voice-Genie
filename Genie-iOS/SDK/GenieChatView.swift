//
//  GenieChatView.swift
//  Genie-iOS SDK
//
//  Embeddable chat view for third-party apps
//

import SwiftUI

/// Main embeddable chat view for the Genie SDK
public struct GenieChatView: View {

    // MARK: - Configuration

    private let configuration: GenieConfiguration
    private weak var delegate: GenieDelegate?

    // MARK: - State

    @StateObject private var viewModel = iOSVoiceChatViewModel()
    @State private var messageText = ""
    @State private var isMinimized = false
    @FocusState private var isInputFocused: Bool

    // MARK: - Environment

    @Environment(\.dismiss) private var dismiss

    // MARK: - Body

    public var body: some View {
        ZStack {
            // Background using theme or default
            backgroundColor.ignoresSafeArea()

            if isMinimized {
                minimizedView
            } else {
                fullChatView
            }
        }
        .onAppear {
            setupViewModel()
        }
        .onChange(of: viewModel.isConnected) { _, isConnected in
            // Auto-connect on appear
            if !isConnected && !viewModel.apiKey.isEmpty {
                Task {
                    await viewModel.connect()
                }
            }
        }
        .onChange(of: viewModel.lastTranscription) { _, newValue in
            delegate?.genieDidReceiveResponse(newValue)
        }
    }

    // MARK: - Full Chat View

    private var fullChatView: some View {
        VStack(spacing: 0) {
            // Header with dismiss and minimize
            header

            // Main content - voice orb
            Spacer()

            voiceOrbSection

            Spacer()

            // Input section
            inputSection
        }
        .padding()
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            // Branding
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundColor(.white)

                Text("Genie AI")
                    .font(.headline)
                    .foregroundColor(.white)
            }

            Spacer()

            // Minimize button
            if configuration.presentationMode == .sheet || configuration.presentationMode == .bottomSheet {
                minimizeButton
            }

            // Close/dismiss button
            closeButton
        }
        .padding(.top, 8)
    }

    private var minimizeButton: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3)) {
                isMinimized = true
            }
        }) {
            Image(systemName: "line.3.horizontal")
                    .font(.title3)
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
        }
    }

    private var closeButton: some View {
        Button(action: {
            dismiss()
            delegate?.genieDidDismiss()
        }) {
            Image(systemName: "xmark")
                    .font(.title3)
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
        }
    }

    // MARK: - Voice Orb Section

    private var voiceOrbSection: some View {
        VStack(spacing: 20) {
            iOSVoiceOrbView(
                isListening: viewModel.isConnected && !viewModel.isModelSpeaking,
                isThinking: !viewModel.currentThought.isEmpty,
                isSpeaking: viewModel.isModelSpeaking,
                inputLevel: viewModel.inputLevel,
                outputLevel: viewModel.outputLevel
            )

            // Status/thought display
            VoiceOrbStatusView(
                isListening: viewModel.isConnected && !viewModel.isModelSpeaking,
                isThinking: !viewModel.currentThought.isEmpty,
                isSpeaking: viewModel.isModelSpeaking,
                lastTranscription: viewModel.lastTranscription,
                currentThought: viewModel.currentThought
            )

            // Connection button when disconnected
            if !viewModel.isConnected {
                connectButton
            }
        }
    }

    private var connectButton: some View {
        Button(action: {
            Task {
                await viewModel.connect()
            }
        }) {
            HStack(spacing: 8) {
                if viewModel.isConnecting {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                } else {
                    Image(systemName: "power")
                }
                Text(viewModel.isConnecting ? "Connecting..." : "Connect")
            }
            .font(.headline)
            .foregroundColor(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [themeColor, themeColor.opacity(0.7)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            )
        }
        .disabled(viewModel.isConnecting)
    }

    // MARK: - Input Section

    private var inputSection: some View {
        VStack(spacing: 12) {
            // Welcome message if set
            if let welcome = configuration.welcomeMessage, viewModel.lastTranscription.isEmpty {
                Text(welcome)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding()
            }

            // Compact text input
            compactInputBar

            // Quick actions
            quickActions
        }
        .padding(.bottom, 16)
    }

    private var compactInputBar: some View {
        HStack(spacing: 12) {
            // Voice button (mini)
            InteractiveVoiceButton(
                isHeld: .constant(false),
                inputLevel: $viewModel.inputLevel,
                onStart: { print("Voice start") },
                onEnd: { print("Voice end") }
            )
            .frame(width: 50, height: 50)
            .scaleEffect(0.7)

            // Text input
            TextField("Type a message...", text: $messageText)
                .focused($isInputFocused)
                .textFieldStyle(.plain)
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(.white.opacity(0.1))
                )
                .onSubmit {
                    sendMessage()
                }

            // Send button
            if !messageText.isEmpty {
                Button(action: sendMessage) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                        .foregroundColor(themeColor)
                }
            }
        }
    }

    private var quickActions: some View {
        HStack(spacing: 16) {
            // Mute toggle
            Button(action: {
                viewModel.toggleMute()
            }) {
                HStack(spacing: 4) {
                    Image(systemName: viewModel.isMuted ? "mic.slash.fill" : "mic.fill")
                    Text(viewModel.isMuted ? "Muted" : "Mute")
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }

            // Token count if available
            if viewModel.totalTokenCount > 0 {
                Text("\(viewModel.totalTokenCount) tokens")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    // MARK: - Minimized View

    private var minimizedView: some View {
        VStack {
            Spacer()

            HStack {
                // Genie icon
                Image(systemName: "sparkles")
                    .font(.title2)
                    .foregroundColor(.white)
                    .frame(width: 40, height: 40)
                    .background(
                        Circle()
                            .fill(themeColor)
                    )

                Text("Genie AI")
                    .font(.subheadline)
                    .foregroundColor(.white)

                Spacer()

                // Expand button
                Button(action: {
                    withAnimation(.spring(response: 0.3)) {
                        isMinimized = false
                    }
                }) {
                    Image(systemName: "chevron.up")
                        .foregroundColor(.white)
                        .frame(width: 40, height: 40)
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(.ultraThinMaterial)
            )
            .padding()
        }
    }

    // MARK: - Computed Properties

    private var backgroundColor: Color {
        configuration.theme?.backgroundColor ?? Color(red: 0.05, green: 0.05, blue: 0.15)
    }

    private var themeColor: Color {
        configuration.theme?.primaryColor ?? .blue
    }

    // MARK: - Methods

    private func setupViewModel() {
        viewModel.apiKey = configuration.apiKey
        viewModel.selectedVoice = configuration.voice ?? "Aoede"
        viewModel.agentModeRaw = configuration.agentMode.rawValue
        viewModel.systemPrompt = configuration.systemPrompt ?? ""
    }

    private func sendMessage() {
        let text = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        delegate?.genieDidSendMessage(text)

        Task {
            await viewModel.sendText(text)
        }

        messageText = ""
    }

    // MARK: - Initializer

    public init(
        configuration: GenieConfiguration,
        delegate: GenieDelegate? = nil
    ) {
        self.configuration = configuration
        self.delegate = delegate
    }
}

// MARK: - Preview

#Preview("Genie SDK - Sheet") {
    GenieChatView(
        configuration: GenieConfiguration(
            apiKey: "test-key",
            style: .sheet,
            welcomeMessage: "Hello! How can I help you today?"
        )
    )
    .preferredColorScheme(.dark)
}

#Preview("Genie SDK - Custom Theme") {
    GenieChatView(
        configuration: GenieConfiguration(
            apiKey: "test-key",
            theme: .ethereal
        )
    )
    .preferredColorScheme(.dark)
}
