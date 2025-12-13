//
//  ContentView.swift
//  Genie
//
//  Created by John Bean on 12/5/25.
//

import SwiftUI
import Combine
import ScreenCaptureKit

// MARK: - Main View

struct ContentView: View {
    
    @StateObject private var viewModel = VoiceChatViewModel()
    @State private var showSettingsPopover = false
    @Environment(\.openWindow) private var openWindow
    
    private var showCustomerPanel: Bool {
        viewModel.agentMode == .customerService && viewModel.isConnected
    }
    
    var body: some View {
        HStack(spacing: 0) {
            // Main voice chat area
            mainContentView
            
            // Customer service panel (shown when in customer service mode and connected)
            if showCustomerPanel {
                Divider()
                CustomerInfoPanelView(customerDataManager: viewModel.customerDataManager)
            }
        }
        .frame(
            width: showCustomerPanel ? 650 : 350,
            height: 450
        )
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: viewModel.isConnected)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: showCustomerPanel)
        .alert("Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage)
        }
        .onChange(of: viewModel.isConnected) { _, isConnected in
            // Open HTML preview window when connecting with coding agent
            if isConnected && viewModel.agentMode == .coding {
                openWindow(id: "html-preview")
            }
        }
    }
    
    private var mainContentView: some View {
        VStack(spacing: 0) {
            // Agent mode indicator (when connected)
            if viewModel.isConnected && viewModel.agentMode != .search {
                agentModeIndicator
            }
            
            Spacer()
            
            // Voice orb visualization
            VoiceOrbView(
                inputLevel: viewModel.inputLevel,
                outputLevel: viewModel.outputLevel,
                isConnected: viewModel.isConnected,
                isModelSpeaking: viewModel.isModelSpeaking,
                currentThought: viewModel.currentThought
            )
            .frame(width: 180, height: 180)
            
            // Transcription text or message
            ZStack {
                if viewModel.isConnected {
                    TranscriptionView(text: viewModel.lastTranscription)
                } else {
                    VStack(spacing: 8) {
                        Text("Start a new call")
                            .font(.system(size: 14, weight: .regular))
                            .foregroundColor(Color(red: 0.4, green: 0.4, blue: 0.45))
                        
                        if viewModel.agentMode != .search {
                            Label(viewModel.agentMode.displayName, systemImage: viewModel.agentMode.icon)
                                .font(.caption)
                                .foregroundColor(.accentColor)
                        }
                    }
                    .multilineTextAlignment(.center)
                }
            }
            .frame(height: 100)
            .padding(.top, 20)
            
            Spacer()
            
            // Control buttons
            HStack(spacing: 25) {
                if viewModel.isConnected {
                    Group {
                        Spacer()
                        microphoneButton
                        screenShareButton
                        Spacer()
                        endCallButton
                        Spacer()
                    }
                    .glassEffect()
                } else {
                    Group {
                        Spacer()
                        voiceCallButton
                        videoCallButton
                        settingsButton
                        Spacer()
                    }
                    .glassEffect()
                    .padding(.bottom, 10)
                }
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 10)
            .popover(isPresented: $viewModel.showDisplayPicker) {
                DisplayPickerView(viewModel: viewModel, isPresented: $viewModel.showDisplayPicker)
            }
            // Token usage
            if viewModel.isConnected {
                usage
            }
        }
        .frame(width: 350)
    }
    
    private var agentModeIndicator: some View {
        HStack {
            Image(systemName: viewModel.agentMode.icon)
            Text(viewModel.agentMode.displayName)
                .font(.caption)
                .fontWeight(.medium)
        }
        .foregroundColor(.accentColor)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.accentColor.opacity(0.1))
        .cornerRadius(12)
        .padding(.top, 12)
    }
    
    var settingsButton: some View {
        Button {
            showSettingsPopover.toggle()
        } label: {
            ZStack {
                Circle()
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 48, height: 48)
                
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.white)
            }
        }
        .buttonStyle(.plain)
        .popover(isPresented: $showSettingsPopover) {
            VStack(alignment: .leading, spacing: 20) {
                Toggle("Web Search", isOn: $viewModel.isWebSearchEnabled)
                    .toggleStyle(.switch)
                
                VStack(alignment: .leading) {
                    Text("Thinking")
                    
                    Picker("Mode", selection: Binding(
                        get: {
                            if viewModel.thinkingBudget == 0 { return 0 }
                            if viewModel.thinkingBudget == -1 { return -1 }
                            return 1
                        },
                        set: { newValue in
                            DispatchQueue.main.async {
                                if newValue == 0 {
                                    viewModel.thinkingBudget = 0
                                } else if newValue == -1 {
                                    viewModel.thinkingBudget = -1
                                } else {
                                    if viewModel.thinkingBudget <= 0 {
                                        viewModel.thinkingBudget = 2048
                                    }
                                }
                            }
                        }
                    )) {
                        Text("Disabled").tag(0)
                        Text("Dynamic").tag(-1)
                        Text("Custom").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    
                    if viewModel.thinkingBudget > 0 {
                        HStack {
                            Text("\(viewModel.thinkingBudget)")
                                .monospacedDigit()
                                .frame(width: 50, alignment: .leading)
                            Slider(value: Binding(
                                get: { Double(viewModel.thinkingBudget) },
                                set: { viewModel.thinkingBudget = Int($0) }
                            ), in: 1024...24576, step: 1024)
                        }
                    }
                }
            }
            .padding()
            .frame(width: 300)
        }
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
