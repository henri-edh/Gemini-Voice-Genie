//
//  VoiceToTextButton.swift
//  Genie-iOS
//
//  Voice-to-text dictation button with animated waveform
//

import SwiftUI

/// Voice-to-text button for dictating text messages
struct VoiceToTextButton: View {

    // MARK: - State

    @Binding var isListening: Bool
    @Binding var inputLevel: Float

    let onTap: () -> Void

    // MARK: - State

    @State private var isPressed = false
    @State private var wavePhase: Double = 0

    // MARK: - Constants

    private let size: CGFloat = 44

    // MARK: - Body

    var body: some View {
        Button(action: {
            onTap()
            triggerHaptic()
        }) {
            ZStack {
                // Background circle
                Circle()
                    .fill(isListening ? .purple.opacity(0.2) : .gray.opacity(0.1))
                    .frame(width: size, height: size)

                // Animated waveform when listening
                if isListening {
                    waveform
                        .frame(width: size, height: size)
                }

                // Mic icon
                Image(systemName: isListening ? "waveform" : "mic")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(isListening ? .purple : .gray)
                    .animation(.spring(response: 0.3), value: isListening)
            }
        }
        .buttonStyle(ScaleButtonStyle())
        .sensoryFeedback(.selection, trigger: isListening)
        .onAppear {
            if isListening {
                startWaveformAnimation()
            }
        }
        .onChange(of: isListening) { _, newValue in
            if newValue {
                startWaveformAnimation()
            }
        }
    }

    // MARK: - Subviews

    private var waveform: some View {
        GeometryReader { geometry in
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let radius: CGFloat = 12

            ZStack {
                ForEach(0..<8) { index in
                    let angle = Double(index) * .pi / 4
                    let waveHeight = CGFloat(inputLevel) * 8
                    let length = radius + waveHeight + sin(wavePhase + Double(index) * 0.5) * 3

                    Capsule()
                        .fill(.purple.opacity(0.6))
                        .frame(width: 3, height: length)
                        .rotationEffect(.degrees(angle * 180 / .pi))
                        .position(center)
                }
            }
        }
    }

    // MARK: - Animation

    private func startWaveformAnimation() {
        withAnimation(
            .linear(duration: 1.0)
                .repeatForever(autoreverses: false)
        ) {
            wavePhase = .pi * 2
        }
    }

    // MARK: - Haptic

    private func triggerHaptic() {
        // Haptic is handled by .sensoryFeedback modifier
    }
}

// MARK: - Button Style

struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// MARK: - Preview

#Preview("Idle") {
    VoiceToTextButton(
        isListening: .constant(false),
        inputLevel: .constant(0),
        onTap: { print("Tap") }
    )
    .padding()
    .background(Color.black)
}

#Preview("Listening") {
    VoiceToTextButton(
        isListening: .constant(true),
        inputLevel: .constant(0.6),
        onTap: { print("Tap") }
    )
    .padding()
    .background(Color.black)
}

#Preview("Waveform Animation") {
    VStack {
        VoiceToTextButton(
            isListening: .constant(true),
            inputLevel: .constant(0.3),
            onTap: {}
        )

        VoiceToTextButton(
            isListening: .constant(true),
            inputLevel: .constant(0.7),
            onTap: {}
        )

        VoiceToTextButton(
            isListening: .constant(true),
            inputLevel: .constant(1.0),
            onTap: {}
        )
    }
    .padding()
    .background(Color.black)
}
