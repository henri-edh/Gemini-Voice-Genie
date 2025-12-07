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
    
    @State private var pulseScale: CGFloat = 1.0
    @State private var rotation: Double = 0
    @State private var liquidOffset1: CGFloat = 0
    @State private var liquidOffset2: CGFloat = 0
    @State private var isAnimating: Bool = false
    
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
        
        // Remove Markdown bold tags
        return title.replacingOccurrences(of: "**", with: "")
    }
    
    var body: some View {
        ZStack {
            if isConnected {
                // Hollow glass sphere with liquid inside
                
                // Outer glass shell
                Circle()
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.4),
                                Color.white.opacity(0.15),
                                Color.white.opacity(0.05)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 3
                    )
                    .background(
                        Circle()
                            .fill(Color.black.opacity(0.02))
                    )
                    .shadow(color: Color.blue.opacity(0.2), radius: 20)
                
                // Liquid inside - layer 1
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
                            startAngle: .degrees(rotation),
                            endAngle: .degrees(rotation + 360)
                        )
                    )
                    .scaleEffect(0.7 + activeLevel * 0.2)
                    .blur(radius: 8)
                    .opacity(0.6)
                
                // Liquid inside - layer 2 (counter-rotating)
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
                            startAngle: .degrees(-rotation * 0.7),
                            endAngle: .degrees(-rotation * 0.7 + 360)
                        )
                    )
                    .scaleEffect(0.65 + activeLevel * 0.15)
                    .blur(radius: 10)
                    .opacity(0.5)
                
                // Core glow
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color(red: 0.6, green: 0.8, blue: 1.0).opacity(0.8),
                                Color(red: 0.3, green: 0.6, blue: 1.0).opacity(0.4),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: 60
                        )
                    )
                    .scaleEffect(0.5 + activeLevel * 0.3)
                    .blur(radius: 5)
                
                // Glass highlight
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
                
                // Glass rim highlight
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
                    .scaleEffect(0.95)
                
                // Mystical Thought Text
                if !currentThought.isEmpty {
                    Text(firstLineOfThought)
                        .font(.system(size: 14, weight: .light, design: .serif))
                        .foregroundColor(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .padding(20)
                        .shadow(color: .white.opacity(0.6), radius: 4, x: 0, y: 0)
                        .transition(.opacity.animation(.easeInOut(duration: 0.5)))
                }
                
            } else {
                // Simple static orb when not connected
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.4, green: 0.7, blue: 1.0).opacity(0.3),
                                Color(red: 0.2, green: 0.5, blue: 0.95).opacity(0.3),
                                Color(red: 0.1, green: 0.3, blue: 0.85).opacity(0.3)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: Color.blue.opacity(0.1), radius: 20)
                
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white.opacity(0.3),
                                Color.white.opacity(0.15),
                                Color.clear
                            ],
                            center: .init(x: 0.4, y: 0.3),
                            startRadius: 0,
                            endRadius: 100
                        )
                    )
            }
        }
        .scaleEffect(1.0 + (isConnected ? activeLevel * 0.1 : 0))
        .animation(.easeOut(duration: 0.1), value: activeLevel)
        .onChange(of: isConnected) { connected in
            if connected {
                startAnimations()
            } else {
                stopAnimations()
            }
        }
        .onChange(of: isModelSpeaking) {
            if isModelSpeaking && isConnected {
                if !isAnimating {
                    startAnimations()
                }
            }
        }
        .onChange(of: inputLevel) {
            if inputLevel > 0.05 && isConnected && !isModelSpeaking {
                if !isAnimating {
                    startAnimations()
                }
            }
        }
    }
    
    private func startAnimations() {
        guard !isAnimating else { return }
        isAnimating = true
        print("Starting orb animations")
        
        withAnimation(.linear(duration: 8).repeatForever(autoreverses: false)) {
            rotation = 360
        }
        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
            pulseScale = 1.1
        }
        withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
            liquidOffset1 = 20
        }
        withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
            liquidOffset2 = -15
        }
    }
    
    private func stopAnimations() {
        guard isAnimating else { return }
        isAnimating = false
        print("Stopping orb animations")
        
        withAnimation(.easeOut(duration: 0.5)) {
            rotation = 0
            pulseScale = 1.0
            liquidOffset1 = 0
            liquidOffset2 = 0
        }
    }
}
