//
//  InteractiveVoiceButton.swift
//  Genie-iOS
//
//  Tap-and-hold voice button with haptic feedback and animations
//

import SwiftUI

/// Interactive voice button that responds to tap-and-hold gestures
struct InteractiveVoiceButton: View {

    // MARK: - Bindings

    @Binding var isHeld: Bool
    @Binding var inputLevel: Float

    // MARK: - State

    @State private var isPressed = false
    @State private var holdProgress: Double = 0
    @State private var showHoldIndicator = false

    // MARK: - Callbacks

    let onStart: () -> Void
    let onEnd: () -> Void

    // MARK: - Constants

    private let baseSize: CGFloat = 80
    private let holdDuration: Double = 0.3 // Seconds before confirming hold

    // MARK: - Body

    var body: some View {
        ZStack {
            // Outer ring (hold progress indicator)
            Circle()
                .stroke(
                    AngularGradient(
                        colors: [.blue, .purple, .blue],
                        center: .center,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(270)
                    ),
                    lineWidth: 4
                )
                .rotationEffect(.degrees(Double(holdProgress) * 360))
                .opacity(isHeld ? 1 : 0)
                .scaleEffect(isPressed ? 1.1 : 1)

            // Main button
            buttonContent
                .scaleEffect(isPressed ? 0.9 : 1)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isPressed)
        }
        .frame(width: baseSize, height: baseSize)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    handlePressChanged(value)
                }
                .onEnded { _ in
                    handlePressEnded()
                }
        )
        .sensoryFeedback(.selection, trigger: isPressed)
        .sensoryFeedback(.impact, trigger: isHeld)
    }

    // MARK: - Subviews

    private var buttonContent: some View {
        ZStack {
            // Background
            Circle()
                .fill(
                    LinearGradient(
                        colors: isHeld ? [.blue, .purple] : [.gray.opacity(0.2), .gray.opacity(0.1)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Glow when held
            Circle()
                .fill(isHeld ? .blue.opacity(0.3) : .clear)
                .blur(radius: 15)

            // Audio level visualization (inner pulsing circle)
            Circle()
                .fill(.white.opacity(0.8))
                .frame(width: baseSize * 0.6 * CGFloat(1 + inputLevel * 0.5))
                .opacity(isHeld ? 1 : 0.5)

            // Microphone icon
            Image(systemName: "mic.fill")
                .font(.title2)
                .foregroundColor(isHeld ? .white : .gray)
        }
        .shadow(color: isHeld ? .blue.opacity(0.5) : .clear, radius: 20, x: 0, y: 0)
    }

    // MARK: - Gesture Handlers

    private func handlePressChanged(_ value: DragGesture.Value) {
        withAnimation(.spring(response: 0.2)) {
            isPressed = true
        }

        // Animate hold progress
        if !isHeld {
            withAnimation(.linear(duration: holdDuration)) {
                holdProgress = 1
            }

            // Delay before confirming hold
            DispatchQueue.main.asyncAfter(deadline: .now() + holdDuration) {
                if isPressed && !isHeld {
                    confirmHold()
                }
            }
        }
    }

    private func handlePressEnded() {
        withAnimation(.spring(response: 0.3)) {
            isPressed = false
            holdProgress = 0
        }

        if isHeld {
            onEnd()
        }

        withAnimation {
            isHeld = false
        }
    }

    private func confirmHold() {
        guard isPressed else { return }

        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
            isHeld = true
            showHoldIndicator = true
        }

        onStart()

        // Hide hold indicator after a moment
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation {
                showHoldIndicator = false
            }
        }
    }
}

// MARK: - Quick Voice Button (Smaller variant)

struct QuickVoiceButton: View {

    // MARK: - Bindings

    @Binding var isHeld: Bool
    @Binding var inputLevel: Float

    // MARK: - Callbacks

    let onStart: () -> Void
    let onEnd: () -> Void

    // MARK: - State

    @State private var isPressed = false

    private let size: CGFloat = 56

    var body: some View {
        InteractiveVoiceButton(
            isHeld: $isHeld,
            inputLevel: $inputLevel,
            onStart: onStart,
            onEnd: onEnd
        )
        .frame(width: size, height: size)
        .scaleEffect(0.7) // Scale down the base component
    }
}

// MARK: - Preview

#Preview("InteractiveVoiceButton - Idle") {
    InteractiveVoiceButton(
        isHeld: .constant(false),
        inputLevel: .constant(0),
        onStart: { print("Start") },
        onEnd: { print("End") }
    )
    .padding()
    .background(Color.black)
}

#Preview("InteractiveVoiceButton - Held") {
    InteractiveVoiceButton(
        isHeld: .constant(true),
        inputLevel: .constant(0.5),
        onStart: { print("Start") },
        onEnd: { print("End") }
    )
    .padding()
    .background(Color.black)
}

#Preview("QuickVoiceButton") {
    HStack(spacing: 20) {
        QuickVoiceButton(
            isHeld: .constant(false),
            inputLevel: .constant(0),
            onStart: { print("Start") },
            onEnd: { print("End") }
        )

        QuickVoiceButton(
            isHeld: .constant(true),
            inputLevel: .constant(0.7),
            onStart: { print("Start") },
            onEnd: { print("End") }
        )
    }
    .padding()
    .background(Color.black)
}
