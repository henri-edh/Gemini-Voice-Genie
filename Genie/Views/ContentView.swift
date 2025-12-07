//
//  ContentView.swift
//  Genie
//
//  Created by John Bean on 12/5/25.
//

import SwiftUI
import Combine

// MARK: - Main View

struct ContentView: View {
    
    @StateObject private var viewModel = VoiceChatViewModel()
    
    var body: some View {
        VStack(spacing: 0) {
            Spacer()
                .frame(height: 80)
            
            // Voice orb visualization
            VoiceOrbView(
                inputLevel: viewModel.inputLevel,
                outputLevel: viewModel.outputLevel,
                isConnected: viewModel.isConnected,
                isModelSpeaking: viewModel.isModelSpeaking
            )
            .frame(width: 200, height: 200)
            
            // Transcription text or message
            if viewModel.isConnected {
                TranscriptionView(text: viewModel.lastTranscription)
                    .frame(height: 120)
                    .padding(.top, 40)
            } else {
                Text("Start a new chat to use advanced voice")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.45))
                    .multilineTextAlignment(.center)
                    .padding(.top, 80)
            }
            
            Spacer()
            
            // Control buttons
            HStack(spacing: 40) {
                if viewModel.isConnected {
                    // Microphone button (when connected)
                    Button {
                        viewModel.toggleMute()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(Color.black)
                                .frame(width: 48, height: 48)
                            
                            Image(systemName: viewModel.isMuted ? "mic.slash.fill" : "mic.fill")
                                .font(.system(size: 20, weight: .medium))
                                .foregroundColor(.white)
                        }
                    }
                    .buttonStyle(.plain)
                    
                    Spacer()
                    
                    // Close/Stop button
                    Button {
                        Task {
                            await viewModel.disconnect()
                        }
                    } label: {
                        ZStack {
                            Circle()
                                .fill(Color(red: 0.96, green: 0.26, blue: 0.21))
                                .frame(width: 48, height: 48)
                            
                            Image(systemName: "xmark")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.white)
                        }
                    }
                    .buttonStyle(.plain)
                } else {
                    // Call button (when not connected)
                    Spacer()
                    Button {
                        Task {
                            await viewModel.toggleConnection()
                        }
                    } label: {
                        ZStack {
                            Circle()
                                .fill(Color(red: 0.2, green: 0.78, blue: 0.35))
                                .frame(width: 64, height: 64)
                            
                            Image(systemName: "phone.fill")
                                .font(.system(size: 28, weight: .medium))
                                .foregroundColor(.white)
                        }
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 40)
        }
        .frame(
            minWidth: 460,
            maxWidth: 460,
            minHeight: 540,
            maxHeight: 540
        )
        .alert("Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage)
        }
    }
}
