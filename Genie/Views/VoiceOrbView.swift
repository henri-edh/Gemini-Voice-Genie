//
//  VoiceOrbView.swift
//  Genie
//
//  Created by John Bean on 12/7/25.
//

import SwiftUI

struct VoiceOrbView: View {
    
    let inputLevel: Float
    let outputLevel: Float
    let isConnected: Bool
    let isModelSpeaking: Bool
    var currentThought: String = ""
    
    // Animation States
    @State private var rotation1: Double = 0
    @State private var rotation2: Double = 0
    @State private var wobble1: CGFloat = -3 // Start at negative amplitude for symmetry
    @State private var wobble2: CGFloat = -3
    @State private var breatheScale: CGFloat = 1.0
    
    private var isSpeaking: Bool {
        isConnected && (activeLevel > 0.05 || isModelSpeaking)
    }
    
    private var activeLevel: CGFloat {
        CGFloat(max(outputLevel, inputLevel))
    }
    
    private var firstLineOfThought: String {
        guard !currentThought.isEmpty else { return "" }
        let lines = currentThought.components(separatedBy: .newlines)
        let title = lines.first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return title.replacingOccurrences(of: "**", with: "")
    }
    
    var body: some View {
        ZStack {
            // MARK: - Glass Shell (Background)
            // Always visible, provides the container look
            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.4),
                            Color.white.opacity(0.1),
                            Color.white.opacity(0.05)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 3
                )
                .background(
                    Circle()
                        .fill(Color.black.opacity(isConnected ? 0.3 : 0.1))
                )
                .shadow(
                    color: isConnected ? Color.blue.opacity(0.3) : Color.black.opacity(0.1),
                    radius: isConnected ? 20 : 10
                )
            
            // MARK: - Liquid Core
            // This is the main animated part. It exists in both states but changes appearance.
            ZStack {
                // Layer 1: Main Liquid
                Circle()
                    .fill(
                        AngularGradient(
                            gradient: Gradient(colors: [
                                Color(red: 0.3, green: 0.6, blue: 1.0),
                                Color(red: 0.5, green: 0.4, blue: 0.95),
                                Color(red: 0.2, green: 0.7, blue: 0.9),
                                Color(red: 0.4, green: 0.5, blue: 1.0),
                                Color(red: 0.3, green: 0.6, blue: 1.0)
                            ]),
                            center: .center,
                            startAngle: .degrees(rotation1),
                            endAngle: .degrees(rotation1 + 360)
                        )
                    )
                    .scaleEffect(isConnected ? (0.8 + activeLevel * 0.3) : 0.7)
                    .offset(x: isConnected ? wobble1 : 0, y: isConnected ? wobble2 : 0)
                    .opacity(isConnected ? 0.8 : 0.3)
                    .blur(radius: isConnected ? 10 : 15)
                    .grayscale(isConnected ? 0 : 0.8) // Desaturate when disconnected
                
                // Layer 2: Secondary Flow (Counter-rotating)
                Circle()
                    .fill(
                        AngularGradient(
                            gradient: Gradient(colors: [
                                Color(red: 0.2, green: 0.5, blue: 0.95),
                                Color(red: 0.4, green: 0.7, blue: 1.0),
                                Color(red: 0.1, green: 0.4, blue: 0.9),
                                Color(red: 0.3, green: 0.6, blue: 0.98),
                                Color(red: 0.2, green: 0.5, blue: 0.95)
                            ]),
                            center: .center,
                            startAngle: .degrees(rotation2),
                            endAngle: .degrees(rotation2 + 360)
                        )
                    )
                    .scaleEffect(isConnected ? (0.75 + activeLevel * 0.25) : 0.65)
                    .rotationEffect(.degrees(90))
                    .offset(x: isConnected ? -wobble2 : 0, y: isConnected ? -wobble1 : 0)
                    .opacity(isConnected ? 0.7 : 0.2)
                    .blur(radius: isConnected ? 8 : 12)
                    .grayscale(isConnected ? 0 : 0.8)
                
                // Layer 3: Core Glow (Pulse)
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(red: 0.6, green: 0.8, blue: 1.0).opacity(isConnected ? 0.9 : 0.3),
                                Color(red: 0.3, green: 0.6, blue: 1.0).opacity(isConnected ? 0.5 : 0.1),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: isConnected ? 70 : 50
                        )
                    )
                    .scaleEffect(isConnected ? (0.6 + activeLevel * 0.4) : (0.5 * breatheScale))
                    .blur(radius: 5)
            }
            // Smoothly transition the entire liquid core
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: isConnected)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: activeLevel)
            
            // MARK: - Glass Highlights (Overlay)
            // Static reflections to sell the glass effect
            Group {
                // Top-left shine
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white.opacity(0.5),
                                Color.white.opacity(0.2),
                                Color.clear
                            ],
                            center: .init(x: 0.35, y: 0.25),
                            startRadius: 0,
                            endRadius: 80
                        )
                    )
                
                // Bottom-right rim light
                Circle()
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.6),
                                Color.clear,
                                Color.white.opacity(0.2)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 2
                    )
                    .scaleEffect(0.96)
            }
            
            // MARK: - Thought Text Overlay
            if !currentThought.isEmpty && isConnected {
                Text(firstLineOfThought)
                    .font(.system(size: 14, weight: .light, design: .serif))
                    .foregroundColor(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .padding(20)
                    .shadow(color: .black.opacity(0.5), radius: 2, x: 0, y: 1)
                    .transition(.opacity.combined(with: .scale(scale: 0.9)).animation(.easeInOut(duration: 0.3)))
                    .id("thought-\(firstLineOfThought)") // Force transition on text change
            }
        }
        // Breathing animation (idling)
        .onAppear {
            startAmbientAnimations()
        }
        .onChange(of: isConnected) { connected in
            // When connection status changes, we don't need to restart animations
            // because they run continuously, but we might want to adjust speeds?
            // For now, the visual properties adapt via conditional modifiers.
        }
    }
    
    private func startAmbientAnimations() {
        // Continuous Rotation
        withAnimation(.linear(duration: 10).repeatForever(autoreverses: false)) {
            rotation1 = 360
        }
        withAnimation(.linear(duration: 15).repeatForever(autoreverses: false)) {
            rotation2 = -360
        }
        
        // Gentle Breathing (for idle state)
        withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) {
            breatheScale = 1.1
        }
        
        // Organic Wobble (always active but only visible via offset conditional)
        withAnimation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) {
            wobble1 = 3
        }
        withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
            wobble2 = 3
        }
    }
}
