//
//  iOSVoiceOrbView.swift
//  Genie-iOS
//
//  Animated voice orb showing AI state with ethereal effects
//

import SwiftUI

/// Animated voice orb that visualizes the AI's current state
struct iOSVoiceOrbView: View {

    // MARK: - State

    let isListening: Bool
    let isThinking: Bool
    let isSpeaking: Bool
    let inputLevel: Float
    let outputLevel: Float

    // MARK: - Animation State

    @State private var isPulsing = false
    @State private var rotation: Double = 0
    @State private var waveOffset: Double = 0

    // MARK: - Constants

    private let baseSize: CGFloat = 120
    private let maxPulseScale: CGFloat = 1.3
    private let minPulseScale: CGFloat = 0.95
    private let pulseDuration: Double = 2.0
    private let rotationDuration: Double = 20.0

    // MARK: - Computed Properties

    private var orbColor: Color {
        if isThinking {
            return .purple
        } else if isSpeaking {
            return .blue
        } else if isListening {
            return .green
        }
        return .gray
    }

    private var glowColor: Color {
        orbColor.opacity(0.6)
    }

    private var currentScale: CGFloat {
        let audioLevel = isSpeaking ? outputLevel : inputLevel
        return 1.0 + (CGFloat(audioLevel) * 0.3)
    }

    private var pulseSpeed: Double {
        if isThinking { return 0.5 }
        if isSpeaking { return 0.8 }
        if isListening { return 1.5 }
        return 2.0
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            // Outer glow
            orbCircle
                .fill(glowColor)
                .frame(width: baseSize * 1.8, height: baseSize * 1.8)
                .blur(radius: 20)
                .scaleEffect(isPulsing ? maxPulseScale : minPulseScale)
                .opacity(isListening || isSpeaking || isThinking ? 0.8 : 0.3)

            // Wave rings
            waveRings

            // Main orb
            orbCircle
                .fill(
                    LinearGradient(
                        colors: [orbColor, orbColor.opacity(0.7)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: baseSize, height: baseSize)
                .scaleEffect(currentScale)
                .shadow(color: glowColor, radius: 30, x: 0, y: 0)

            // Inner highlight
            orbCircle
                .fill(
                    RadialGradient(
                        colors: [.white.opacity(0.4), .clear],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: baseSize / 2
                    )
                )
                .frame(width: baseSize, height: baseSize)
                .scaleEffect(currentScale)

            // Animated particles for thinking state
            if isThinking {
                thinkingParticles
            }
        }
        .onAppear {
            startAnimations()
        }
    }

    // MARK: - Subviews

    private var orbCircle: some Shape {
        Circle()
    }

    private var waveRings: some View {
        ZStack {
            ForEach(0..<3) { index in
                orbCircle
                    .stroke(orbColor.opacity(0.3), lineWidth: 2)
                    .frame(width: baseSize + CGFloat(index) * 30, height: baseSize + CGFloat(index) * 30)
                    .scaleEffect(waveScale(for: index))
                    .opacity(waveOpacity(for: index))
            }
        }
        .rotationEffect(.degrees(rotation))
    }

    private var thinkingParticles: some View {
        ZStack {
            ForEach(0..<8) { index in
                Circle()
                    .fill(.purple.opacity(0.6))
                    .frame(width: 6, height: 6)
                    .offset(
                        x: cos(Double(index) * .pi / 4) * 50,
                        y: sin(Double(index) * .pi / 4) * 50
                    )
                    .scaleEffect(isPulsing ? 1.2 : 0.8)
                    .animation(
                        .easeInOut(duration: 1.0)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.1),
                        value: isPulsing
                    )
            }
        }
        .rotationEffect(.degrees(rotation))
    }

    // MARK: - Animation Helpers

    private func waveScale(for index: Int) -> CGFloat {
        let offset = waveOffset + Double(index) * 0.3
        let normalized = offset.truncatingRemainder(dividingBy: 1.0)
        return 1.0 + CGFloat(normalized) * 0.5
    }

    private func waveOpacity(for index: Int) -> Double {
        let offset = waveOffset + Double(index) * 0.3
        let normalized = offset.truncatingRemainder(dividingBy: 1.0)
        return 1.0 - Double(normalized)
    }

    // MARK: - Animation

    private func startAnimations() {
        withAnimation(
            .easeInOut(duration: pulseDuration / pulseSpeed)
                .repeatForever(autoreverses: true)
        ) {
            isPulsing = true
        }

        withAnimation(
            .linear(duration: rotationDuration)
                .repeatForever(autoreverses: false)
        ) {
            rotation = 360
        }

        Timer.scheduledTimer(withTimeInterval: 0.016, repeats: true) { _ in
            waveOffset += 0.01
        }
    }
}

// MARK: - Status Indicator

struct VoiceOrbStatusView: View {
    let isListening: Bool
    let isThinking: Bool
    let isSpeaking: Bool
    let lastTranscription: String
    let currentThought: String

    var body: some View {
        VStack(spacing: 8) {
            if isThinking && !currentThought.isEmpty {
                Text(currentThought)
                    .font(.caption)
                    .foregroundColor(.purple)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                    .transition(.opacity)
            } else if isSpeaking && !lastTranscription.isEmpty {
                Text(lastTranscription)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                    .lineLimit(3)
                    .transition(.opacity)
            } else {
                Text(statusText)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: statusText)
        .animation(.easeInOut(duration: 0.2), value: currentThought)
        .animation(.easeInOut(duration: 0.2), value: lastTranscription)
    }

    private var statusText: String {
        if isThinking { return "Thinking..." }
        if isSpeaking { return "Speaking" }
        if isListening { return "Listening..." }
        return "Tap to start"
    }
}

// MARK: - Preview

#Preview("Listening") {
    VStack {
        iOSVoiceOrbView(
            isListening: true,
            isThinking: false,
            isSpeaking: false,
            inputLevel: 0.5,
            outputLevel: 0
        )
        VoiceOrbStatusView(
            isListening: true,
            isThinking: false,
            isSpeaking: false,
            lastTranscription: "",
            currentThought: ""
        )
    }
    .padding()
    .background(Color.black)
}

#Preview("Thinking") {
    VStack {
        iOSVoiceOrbView(
            isListening: false,
            isThinking: true,
            isSpeaking: false,
            inputLevel: 0,
            outputLevel: 0
        )
        VoiceOrbStatusView(
            isListening: false,
            isThinking: true,
            isSpeaking: false,
            lastTranscription: "",
            currentThought: "Searching for information..."
        )
    }
    .padding()
    .background(Color.black)
}

#Preview("Speaking") {
    VStack {
        iOSVoiceOrbView(
            isListening: false,
            isThinking: false,
            isSpeaking: true,
            inputLevel: 0,
            outputLevel: 0.7
        )
        VoiceOrbStatusView(
            isListening: false,
            isThinking: false,
            isSpeaking: true,
            lastTranscription: "Here is what I found for you",
            currentThought: ""
        )
    }
    .padding()
    .background(Color.black)
}

#Preview("Idle") {
    VStack {
        iOSVoiceOrbView(
            isListening: false,
            isThinking: false,
            isSpeaking: false,
            inputLevel: 0,
            outputLevel: 0
        )
        VoiceOrbStatusView(
            isListening: false,
            isThinking: false,
            isSpeaking: false,
            lastTranscription: "",
            currentThought: ""
        )
    }
    .padding()
    .background(Color.black)
}
