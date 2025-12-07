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
            
            // Top Bar for Settings / Tools (Disconnected state only)
            if !viewModel.isConnected {
                HStack {
                    Spacer()
                    webSearchToggle
                }
                .frame(height: 60)
            } else {
                HStack {
                    Spacer()
                    // Web Search Indicator
                    ZStack {
                        Circle()
                            .fill(viewModel.isWebSearchEnabled ? Color.green.opacity(0.8) : Color.gray.opacity(0.3))
                            .frame(width: 32, height: 32)
                        
                        Image(systemName: "globe")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white)
                    }
                    .help("Web Search is \(viewModel.isWebSearchEnabled ? "On" : "Off")")
                    .padding([.top, .trailing], 20)
                }
                .frame(height: 60)
            }
            
            Spacer()
                .frame(height: 20)
            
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
                    microphoneButton
                    screenShareButton
                    endCallButton
                    Spacer()
                } else {
                    // Call button (when not connected)
                    Spacer()
                    voiceCallButton
                    videoCallButton
                    Spacer()
                }
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 20)
            
            // Token usage
            if viewModel.isConnected {
                usage
            }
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
    
    var webSearchToggle: some View {
        Button {
            viewModel.toggleWebSearch()
        } label: {
            ZStack {
                Circle()
                    .fill(viewModel.isWebSearchEnabled ? Color.green : Color.gray.opacity(0.3))
                    .frame(width: 32, height: 32)
                
                Image(systemName: "globe")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white)
            }
        }
        .buttonStyle(.plain)
        .help("Toggle Web Search")
        .padding([.top, .trailing], 20)
    }
    
    var microphoneButton: some View {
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
    }
    
    var screenShareButton: some View {
        Button {
            Task {
                await viewModel.toggleScreenSharing()
            }
        } label: {
            ZStack {
                Circle()
                    .fill(viewModel.isScreenSharing ? Color.blue : Color.black)
                    .frame(width: 48, height: 48)
                
                Image(systemName: viewModel.isScreenSharing ? "rectangle.on.rectangle.fill" : "rectangle.dashed.badge.record")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.white)
            }
        }
        .buttonStyle(.plain)
    }
    
    var endCallButton: some View {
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
    }
    
    var voiceCallButton: some View {
        // Voice Call Button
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
    }
    
    var videoCallButton: some View {
        // Video Call Button
        Button {
            Task {
                await viewModel.toggleConnection(withScreenSharing: true)
            }
        } label: {
            ZStack {
                Circle()
                    .fill(Color.blue)
                    .frame(width: 64, height: 64)
                
                Image(systemName: "video.fill")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(.white)
            }
        }
        .buttonStyle(.plain)
    }
    
    var usage: some View {
        Text("Usage: \(viewModel.totalTokenCount) tokens")
            .font(.caption)
            .foregroundColor(.secondary)
            .padding(.bottom, 20)
    }
}
