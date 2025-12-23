//
//  TextInputBar.swift
//  Genie-iOS
//
//  Text input bar with glassmorphism styling and send button
//

import SwiftUI

/// Glassmorphic text input bar with send button
struct TextInputBar: View {

    // MARK: - Bindings

    @Binding var text: String
    @FocusState.Binding var isFocused: Bool

    // MARK: - State

    @State private var isTranscribing = false

    // MARK: - Callbacks

    let onSend: () -> Void
    let onVoiceToText: () -> Void

    // MARK: - Constants

    private let minHeight: CGFloat = 52
    private let maxHeight: CGFloat = 120
    private let cornerRadius: CGFloat = 26

    // MARK: - Computed Properties

    private var isTextEmpty: Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var sendButtonDisabled: Bool {
        isTextEmpty
    }

    // MARK: - Body

    var body: some View {
        HStack(spacing: 12) {
            // Voice-to-text button
            VoiceToTextButton(
                isListening: $isTranscribing,
                inputLevel: .constant(0),
                onTap: onVoiceToText
            )

            // Text input
            textInput

            // Send button
            sendButton
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(
            glassBackground
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .stroke(.white.opacity(0.1), lineWidth: 1)
                )
        )
        .frame(minHeight: minHeight)
    }

    // MARK: - Subviews

    private var textInput: some View {
        ZStack(alignment: .topLeading) {
            if text.isEmpty {
                Text("Type your message...")
                    .foregroundColor(.gray)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 12)
            }

            TextEditor(text: $text)
                .focused($isFocused)
                .scrollContentBackground(.hidden)
                .background(.clear)
                .foregroundColor(.white)
                .font(.body)
                .frame(minHeight: minHeight - 16, maxHeight: maxHeight - 16)
                .padding(.horizontal, 4)
                .padding(.vertical, 8)
                .onChange(of: text) { _, newValue in
                    // Limit text length
                    if newValue.count > 500 {
                        text = String(newValue.prefix(500))
                    }
                }
        }
    }

    private var sendButton: some View {
        Button(action: {
            if !sendButtonDisabled {
                sendMessage()
            }
        }) {
            ZStack {
                Circle()
                    .fill(sendButtonDisabled ? .gray.opacity(0.3) : .blue)

                Image(systemName: "arrow.up")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
            }
            .frame(width: 36, height: 36)
        }
        .disabled(sendButtonDisabled)
        .buttonStyle(ScaleButtonStyle())
    }

    private var glassBackground: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(.ultraThinMaterial)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(
                        LinearGradient(
                            colors: [
                                .white.opacity(0.1),
                                .white.opacity(0.05)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
    }

    // MARK: - Actions

    private func sendMessage() {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }

        // Trigger haptic feedback
        #if os(iOS)
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        #endif

        text = ""
        isFocused = false
        onSend()
    }

    // MARK: - Keyboard Handling

    func handleKeyboardReturn() -> Bool {
        if !sendButtonDisabled {
            sendMessage()
            return true
        }
        return false
    }
}

// MARK: - Compact Input Bar (Variant)

struct CompactTextInputBar: View {

    @Binding var text: String
    @FocusState.Binding var isFocused: Bool

    let onSend: () -> Void
    let onVoiceToText: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            VoiceToTextButton(
                isListening: .constant(false),
                inputLevel: .constant(0),
                onTap: onVoiceToText
            )

            ZStack(alignment: .topLeading) {
                if text.isEmpty {
                    Text("Message...")
                        .foregroundColor(.gray)
                        .font(.subheadline)
                        .padding(.leading, 12)
                }

                TextField("", text: $text)
                    .focused($isFocused)
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(.white.opacity(0.1))
                    )
                    .onSubmit {
                        if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            onSend()
                            text = ""
                        }
                    }
            }

            if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Button(action: {
                    text = ""
                    onSend()
                }) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Preview

#Preview("TextInputBar") {
    TextInputBarPreview()
}

#Preview("TextInputBar with text") {
    TextInputBarPreview(initialText: "Hello, this is a test message")
}

#Preview("CompactTextInputBar") {
    CompactTextInputBarPreview()
}

#Preview("CompactTextInputBar with text") {
    CompactTextInputBarPreview(initialText: "Test message")
}

// MARK: - Preview Helpers

private struct TextInputBarPreview: View {
    @State private var text = ""
    @FocusState private var isFocused: Bool
    let initialText: String

    init(initialText: String = "") {
        self.initialText = initialText
    }

    var body: some View {
        VStack {
            Spacer()

            TextInputBar(
                text: $text,
                isFocused: $isFocused,
                onSend: { print("Send: \(text)") },
                onVoiceToText: { print("Voice to text") }
            )
            .padding()
            .onAppear {
                text = initialText
            }
        }
        .background(
            LinearGradient(
                colors: [.blue.opacity(0.3), .purple.opacity(0.3)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }
}

private struct CompactTextInputBarPreview: View {
    @State private var text = ""
    @FocusState private var isFocused: Bool
    let initialText: String

    init(initialText: String = "") {
        self.initialText = initialText
    }

    var body: some View {
        VStack {
            Spacer()

            CompactTextInputBar(
                text: $text,
                isFocused: $isFocused,
                onSend: { print("Send: \(text)") },
                onVoiceToText: { print("Voice to text") }
            )
            .onAppear {
                text = initialText
            }
        }
        .background(.black)
    }
}
