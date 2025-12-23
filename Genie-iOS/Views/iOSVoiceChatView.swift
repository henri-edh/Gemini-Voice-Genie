//
//  iOSVoiceChatView.swift
//  Genie-iOS
//
//  Main voice chat screen integrating all components
//

import SwiftUI

/// Main voice chat interface for iOS
struct iOSVoiceChatView: View {

    // MARK: - ViewModel

    @StateObject private var viewModel = iOSVoiceChatViewModel()
    @Environment(\.dismiss) private var dismiss

    // MARK: - State

    @State private var showSettings = false
    @State private var showHistory = false
    @State private var showPhotoPicker = false
    @State private var showDocumentPicker = false
    @State private var messageText = ""
    @FocusState private var isInputFocused: Bool

    // MARK: - Body

    var body: some View {
        ZStack {
            // Background gradient
            background

            // Main content
            VStack(spacing: 0) {
                // Top bar
                topBar

                // Spacer for voice orb
                Spacer()

                // Voice orb and status
                voiceOrbSection
                    .frame(maxHeight: .infinity)

                // Spacer for input controls
                Spacer()

                // Input controls
                inputControlsSection
            }
            .padding()
        }
        .overlay {
            // Error alert
            errorAlert
        }
        .sheet(isPresented: $showSettings) {
            IOSSettingsView()
        }
        .sheet(isPresented: $showHistory) {
            ConversationHistoryView()
        }
        .onChange(of: viewModel.isConnected) { _, isConnected in
            // Auto-connect on first launch if API key exists
            if !isConnected && !viewModel.apiKey.isEmpty {
                Task {
                    await viewModel.connect()
                }
            }
        }
    }

    // MARK: - Background

    private var background: some View {
        ZStack {
            // Base gradient
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.05, blue: 0.15),
                    Color(red: 0.1, green: 0.05, blue: 0.2)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // Animated gradient overlay
            LinearGradient(
                colors: [
                    .blue.opacity(0.1),
                    .purple.opacity(0.1),
                    .clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .animation(.easeInOut(duration: 5).repeatForever(autoreverses: true), value: viewModel.isConnected)
        }
        .ignoresSafeArea()
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            // Agent mode badge
            agentModeBadge

            Spacer()

            // Token count
            if viewModel.totalTokenCount > 0 {
                tokenCount
            }

            // History button
            historyButton

            // Settings button
            settingsButton
        }
        .padding(.top, 8)
    }

    private var agentModeBadge: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(viewModel.isConnected ? statusColor : .gray)
                .frame(width: 8, height: 8)

            Text(agentModeText)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
        )
    }

    private var tokenCount: some View {
        Text("\(viewModel.totalTokenCount) tokens")
            .font(.caption)
            .foregroundColor(.secondary)
    }

    private var settingsButton: some View {
        Button(action: {
            showSettings = true
        }) {
            Image(systemName: "gearshape.fill")
                .font(.title3)
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
        }
    }

    private var historyButton: some View {
        Button(action: {
            showHistory = true
        }) {
            Image(systemName: "clock")
                .font(.title3)
                .foregroundColor(.white)
                .frame(width: 44, height: 44)
        }
    }

    // MARK: - Voice Orb Section

    private var voiceOrbSection: some View {
        VStack(spacing: 24) {
            // Voice orb
            iOSVoiceOrbView(
                isListening: viewModel.isConnected && !viewModel.isModelSpeaking,
                isThinking: viewModel.isConnected && !viewModel.currentThought.isEmpty,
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

            // Connection button (when disconnected)
            if !viewModel.isConnected {
                connectButton
            }
        }
        .padding()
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
                            colors: [.blue, .purple],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            )
        }
        .disabled(viewModel.isConnecting)
    }

    // MARK: - Input Controls Section

    private var inputControlsSection: some View {
        VStack(spacing: 16) {
            // Mode toggle: voice / text
            inputModeToggle

            // Voice input controls (when in voice mode)
            if !isInputFocused {
                voiceInputControls
            }

            // Text input bar
            TextInputBar(
                text: $messageText,
                isFocused: $isInputFocused,
                onSend: {
                    Task {
                        await viewModel.sendText(messageText)
                    }
                },
                onVoiceToText: {
                    // Voice-to-text - placeholder for speech recognition
                    print("Voice to text triggered")
                }
            )

            // Mute button
            muteButton
        }
        .padding(.bottom, 16)
    }

    private var inputModeToggle: some View {
        HStack(spacing: 0) {
            // Voice mode
            Button(action: {
                isInputFocused = false
            }) {
                Image(systemName: "waveform")
                    .font(.system(size: 20))
                    .foregroundColor(!isInputFocused ? .white : .gray)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        Capsule()
                            .fill(!isInputFocused ? .white.opacity(0.1) : .clear)
                    )
            }

            // Text mode
            Button(action: {
                isInputFocused = true
            }) {
                Image(systemName: "keyboard")
                    .font(.system(size: 20))
                    .foregroundColor(isInputFocused ? .white : .gray)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        Capsule()
                            .fill(isInputFocused ? .white.opacity(0.1) : .clear)
                    )
            }
        }
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule()
                        .stroke(.white.opacity(0.1), lineWidth: 1)
                )
        )
    }

    private var voiceInputControls: some View {
        HStack(spacing: 20) {
            // Photo picker button
            Button(action: {
                showPhotoPicker = true
            }) {
                Image(systemName: "photo")
                    .font(.title2)
                    .foregroundColor(.white)
                    .frame(width: 50, height: 50)
                    .background(
                        Circle()
                            .fill(.ultraThinMaterial)
                            .overlay(
                                Circle()
                                    .stroke(.white.opacity(0.1), lineWidth: 1)
                            )
                    )
            }

            // Interactive voice button
            InteractiveVoiceButton(
                isHeld: .constant(false),
                inputLevel: $viewModel.inputLevel,
                onStart: {
                    // Start voice input
                    print("Voice input started")
                },
                onEnd: {
                    // End voice input
                    print("Voice input ended")
                }
            )

            // Document picker button
            Button(action: {
                showDocumentPicker = true
            }) {
                Image(systemName: "doc")
                    .font(.title2)
                    .foregroundColor(.white)
                    .frame(width: 50, height: 50)
                    .background(
                        Circle()
                            .fill(.ultraThinMaterial)
                            .overlay(
                                Circle()
                                    .stroke(.white.opacity(0.1), lineWidth: 1)
                            )
                    )
            }
        }
    }

    private var muteButton: some View {
        Button(action: {
            viewModel.toggleMute()
        }) {
            HStack(spacing: 8) {
                Image(systemName: viewModel.isMuted ? "mic.slash.fill" : "mic.fill")
                Text(viewModel.isMuted ? "Muted" : "Mute")
            }
            .font(.caption)
            .foregroundColor(viewModel.isMuted ? .red : .secondary)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(.ultraThinMaterial)
            )
        }
    }

    // MARK: - Error Alert

    private var errorAlert: some View {
        VStack {
            if viewModel.showError {
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)

                    Text(viewModel.errorMessage)
                        .font(.subheadline)
                        .foregroundColor(.white)

                    Spacer()

                    Button(action: {
                        viewModel.showError = false
                        viewModel.errorMessage = ""
                    }) {
                        Image(systemName: "xmark")
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(.orange.opacity(0.3), lineWidth: 1)
                        )
                )
                .padding(.horizontal)
                .transition(.move(edge: .top).combined(with: .opacity))
            }

            Spacer()
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: viewModel.showError)
    }

    // MARK: - Computed Properties

    private var statusColor: Color {
        switch viewModel.geminiService.connectionState {
        case .connected:
            return .green
        case .connecting:
            return .yellow
        case .error:
            return .red
        case .disconnected:
            return .gray
        }
    }

    private var agentModeText: String {
        switch viewModel.agentMode {
        case .search:
            return "Search"
        case .customerService:
            return "Support"
        case .coding:
            return "Coding"
        }
    }
}

// MARK: - Preview

#Preview("Voice Chat View - Disconnected") {
    iOSVoiceChatView()
}

#Preview("Voice Chat View - Connected") {
    iOSVoiceChatView()
        .onAppear {
            // Simulate connected state
        }
}
