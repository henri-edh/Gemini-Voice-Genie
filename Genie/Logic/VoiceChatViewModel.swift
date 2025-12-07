//
//  VoiceChatViewModel.swift
//  Genie
//
//  Created by John Bean on 12/7/25.
//

import Foundation
import SwiftUI
import Combine

@MainActor
final class VoiceChatViewModel: ObservableObject {
    
    // MARK: - Services
    
    let geminiService = GeminiLiveService()
    let audioManager = AudioManager()
    let screenCaptureManager = ScreenCaptureManager()
    
    // MARK: - Settings (persisted)
    
    @AppStorage("gemini_api_key") var apiKey: String = ""
    @AppStorage("selected_voice") var selectedVoice: String = "Kore"
    @AppStorage("selected_model") var selectedModel: String = "gemini-2.0-flash-live-001"
    @AppStorage("system_prompt") var systemPrompt: String = ""
    @AppStorage("media_resolution") var mediaResolution: String = "MEDIA_RESOLUTION_UNSPECIFIED"
    
    // MARK: - State
    
    @Published var showError = false
    @Published var errorMessage = ""
    
    // Forward published properties for UI observation
    @Published var inputLevel: Float = 0
    @Published var outputLevel: Float = 0
    @Published var isModelSpeaking = false
    @Published var lastTranscription: String = ""
    @Published var isMuted = false
    @Published var isScreenSharing = false
    @Published var totalTokenCount = 0
    @Published var isWebSearchEnabled = false
    
    var isConnected: Bool {
        geminiService.connectionState == .connected
    }
    
    var isConnecting: Bool {
        geminiService.connectionState == .connecting
    }
    
    private var cancellables = Set<AnyCancellable>()
    
    var statusText: String {
        switch geminiService.connectionState {
            case .disconnected:
                return "Disconnected"
            case .connecting:
                return "Connecting..."
            case .connected:
                return geminiService.isModelSpeaking ? "AI Speaking" : "Listening"
            case .error(let message):
                return "Error: \(message)"
        }
    }
    
    var statusColor: Color {
        switch geminiService.connectionState {
            case .disconnected:
                return .gray
            case .connecting:
                return .yellow
            case .connected:
                return geminiService.isModelSpeaking ? .purple : .green
            case .error:
                return .red
        }
    }
    
    // MARK: - Initialization
    
    init() {
        setupCallbacks()
        setupObservers()
    }
    
    // MARK: - Setup
    
    private func setupObservers() {
        // Forward audio manager properties
        audioManager.$inputLevel
            .assign(to: &$inputLevel)
        
        audioManager.$outputLevel
            .assign(to: &$outputLevel)
        
        audioManager.$isMuted
            .assign(to: &$isMuted)
        
        // Forward gemini service properties
        geminiService.$isModelSpeaking
            .assign(to: &$isModelSpeaking)
        
        geminiService.$lastTranscription
            .assign(to: &$lastTranscription)
        
        geminiService.$totalTokenCount
            .assign(to: &$totalTokenCount)
        
        // Forward screen capture manager properties
        screenCaptureManager.$isSharing
            .assign(to: &$isScreenSharing)
        
        // Trigger objectWillChange when connection state changes
        geminiService.$connectionState
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }
    
    private func setupCallbacks() {
        // Handle audio from Gemini
        geminiService.onAudioReceived = { [weak self] audioData in
            self?.audioManager.queueAudio(audioData)
        }
        
        // Handle interruptions
        geminiService.onInterrupted = { [weak self] in
            self?.audioManager.clearPlaybackQueue()
        }
        
        // Handle errors
        geminiService.onError = { [weak self] error in
            Task { @MainActor in
                self?.errorMessage = error.localizedDescription
                self?.showError = true
            }
        }
        
        // Send captured audio to Gemini
        audioManager.onAudioCaptured = { [weak self] audioData in
            guard let self = self else { return }
            Task {
                try? await self.geminiService.sendAudio(audioData)
            }
        }
        
        // Send captured screen frames to Gemini
        screenCaptureManager.onFrameCaptured = { [weak self] imageData in
            guard let self = self else { return }
            Task {
                try? await self.geminiService.sendVideoFrame(imageData)
            }
        }
    }
    
    // MARK: - Actions
    
    func toggleConnection(withScreenSharing: Bool = false) async {
        if isConnected {
            await disconnect()
        } else {
            await connect(withScreenSharing: withScreenSharing)
        }
    }
    
    func connect(withScreenSharing: Bool = false) async {
        guard !apiKey.isEmpty else {
            errorMessage = "Please enter your Gemini API key in Settings"
            showError = true
            return
        }
        
        do {
            geminiService.configure(apiKey: apiKey, model: selectedModel)
            
            try await geminiService.connect(
                systemPrompt: systemPrompt.isEmpty ? nil : systemPrompt,
                voiceName: selectedVoice,
                mediaResolution: mediaResolution,
                enableWebSearch: isWebSearchEnabled
            )
            
            try await audioManager.startCapture()
            
            if withScreenSharing {
                await screenCaptureManager.startSharing()
            }
        } catch {
            errorMessage = error.localizedDescription
            showError = true
            // Make sure to disconnect on error
            await disconnect()
        }
    }
    
    func disconnect() async {
        audioManager.stopCapture()
        audioManager.stopPlayback()
        await screenCaptureManager.stopSharing()
        geminiService.disconnect()
    }
    
    func toggleMute() {
        audioManager.isMuted.toggle()
        
        if audioManager.isMuted {
            Task {
                try? await geminiService.sendAudioStreamEnd()
            }
        }
    }
    
    func toggleScreenSharing() async {
        if isScreenSharing {
            await screenCaptureManager.stopSharing()
        } else {
            await screenCaptureManager.startSharing()
        }
    }
    
    func toggleWebSearch() {
        isWebSearchEnabled.toggle()
        // If connected, we might want to reconnect or send a new config,
        // but for now, the setting only applies to new connections
        // as per typical WebSocket session behavior (config is sent on setup).
        // If the API supports updating tools mid-session, we could implement that,
        // but typically tools are defined at session start.
    }
}
