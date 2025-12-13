//
//  VoiceChatViewModel.swift
//  Genie
//
//  Created by John Bean on 12/7/25.
//

import Foundation
import SwiftUI
import Combine
import ScreenCaptureKit

@MainActor
final class VoiceChatViewModel: ObservableObject {
    
    // MARK: - Services
    
    let geminiService = GeminiLiveService()
    let audioManager = AudioManager()
    let screenCaptureManager = ScreenCaptureManager()
    
    // MARK: - Demo Agent Services
    
    let customerDataManager = CustomerDataManager()
    let htmlContentManager = HTMLContentManager.shared
    
    // MARK: - Settings (persisted)
    
    @AppStorage("gemini_api_key") var apiKey: String = ""
    @AppStorage("selected_voice") var selectedVoice: String = "Kore"
    @AppStorage("selected_model") var selectedModel: String = "gemini-2.5-flash-native-audio-preview-12-2025"
    @AppStorage("system_prompt") var systemPrompt: String = ""
    @AppStorage("media_resolution") var mediaResolution: String = "MEDIA_RESOLUTION_UNSPECIFIED"
    @AppStorage("thinking_budget") var thinkingBudget: Int = 0
    @AppStorage("enable_affective_dialog") var enableAffectiveDialog: Bool = false
    @AppStorage("enable_proactive_audio") var enableProactiveAudio: Bool = false
    
    // Agent mode
    @AppStorage("agent_mode") var agentModeRaw: String = AgentMode.search.rawValue
    
    var agentMode: AgentMode {
        AgentMode(rawValue: agentModeRaw) ?? .search
    }
    
    // Search settings
    @AppStorage("search_provider") var searchProvider: String = "gemini"
    @AppStorage("xai_api_key") var xaiApiKey: String = ""
    @AppStorage("xai_integration_mode") var xaiIntegrationMode: String = "function_calling"
    @AppStorage("xai_enable_web_search") var xaiEnableWebSearch: Bool = true
    @AppStorage("xai_enable_x_search") var xaiEnableXSearch: Bool = false
    @AppStorage("xai_non_blocking") var xaiNonBlocking: Bool = false
    @AppStorage("xai_response_scheduling") var xaiResponseScheduling: String = "INTERRUPT"
    
    // MARK: - State
    
    @Published var showError = false
    @Published var errorMessage = ""
    
    @Published var showDisplayPicker = false
    @Published var availableDisplays: [SCDisplay] = []
    @Published var displayPreviews: [UInt32: NSImage] = [:]
    
    // Forward published properties for UI observation
    @Published var inputLevel: Float = 0
    @Published var outputLevel: Float = 0
    @Published var isModelSpeaking = false
    @Published var lastTranscription: String = ""
    @Published var currentThought: String = ""
    @Published var isMuted = false
    @Published var isScreenSharing = false
    @Published var totalTokenCount = 0
    @Published var isWebSearchEnabled = true
    
    // Client-side VAD state
    private var isClientSideVADActive = false
    private var lastSpeechTime = Date()
    private let speechThreshold: Float = 0.3 // 30% input level
    private let bargeInFactor: Float = 0.8 // Scale output level to increase threshold during playback
    private let silenceDuration: TimeInterval = 1.0 // 1 second of silence to end turn
    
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
            .sink { [weak self] level in
                self?.inputLevel = level
                self?.handleClientSideVAD(level: level)
            }
            .store(in: &cancellables)
        
        audioManager.$outputLevel
            .assign(to: &$outputLevel)
        
        audioManager.$isMuted
            .assign(to: &$isMuted)
        
        // Forward gemini service properties
        geminiService.$isModelSpeaking
            .assign(to: &$isModelSpeaking)
        
        geminiService.$lastTranscription
            .assign(to: &$lastTranscription)
        
        geminiService.$currentThought
            .assign(to: &$currentThought)
        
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
    
    func getDisplayPreview(for display: SCDisplay) -> NSImage? {
        displayPreviews[display.displayID]
    }
    
    private func loadDisplayPreviews(displays: [SCDisplay]) async {
        displayPreviews.removeAll()
        for display in displays {
            if let image = await screenCaptureManager.getDisplayPreview(for: display) {
                displayPreviews[display.displayID] = image
            }
        }
    }
    
    func toggleConnection(withScreenSharing: Bool = false) async {
        if isConnected {
            await disconnect()
        } else {
            // If screen sharing is requested, check for multiple displays
            if withScreenSharing {
                do {
                    let displays = try await screenCaptureManager.getAvailableDisplays()
                    if displays.count > 1 {
                        self.availableDisplays = displays
                        await loadDisplayPreviews(displays: displays)
                        self.showDisplayPicker = true
                        // Wait for user selection. The view should handle the picker and call connect(withScreenSharing: true, display: selected)
                        return
                    }
                } catch {
                    print("Error getting displays: \(error)")
                }
            }
            await connect(withScreenSharing: withScreenSharing)
        }
    }
    
    func connect(withScreenSharing: Bool = false, display: SCDisplay? = nil) async {
        guard !apiKey.isEmpty else {
            errorMessage = "Please enter your Gemini API key in Settings"
            showError = true
            return
        }
        
        do {
            // Reset agent-specific state
            customerDataManager.reset()
            htmlContentManager.reset()
            
            geminiService.configure(apiKey: apiKey, model: selectedModel)
            
            // Determine system prompt based on agent mode
            let agentConfig = AgentConfiguration(mode: agentMode)
            let finalSystemPrompt: String
            
            if agentMode == .search {
                // For search agent, use custom prompt if set, otherwise use agent default
                finalSystemPrompt = systemPrompt.isEmpty ? agentConfig.systemPrompt : systemPrompt
            } else {
                // For demo agents, always use the agent-specific prompt
                finalSystemPrompt = agentConfig.systemPrompt
            }
            
            // Pass agent mode and managers to the service
            geminiService.customerDataManager = customerDataManager
            geminiService.htmlContentManager = htmlContentManager
            
            try await geminiService.connect(
                systemPrompt: finalSystemPrompt,
                voiceName: selectedVoice,
                mediaResolution: mediaResolution,
                enableWebSearch: isWebSearchEnabled,
                thinkingBudget: thinkingBudget,
                enableAffectiveDialog: enableAffectiveDialog,
                enableProactiveAudio: enableProactiveAudio,
                searchProvider: searchProvider,
                xaiApiKey: xaiApiKey,
                xaiEnableWebSearch: xaiEnableWebSearch,
                xaiEnableXSearch: xaiEnableXSearch,
                xaiNonBlocking: xaiNonBlocking,
                xaiResponseScheduling: xaiResponseScheduling,
                agentMode: agentMode
            )
            
            try await audioManager.startCapture()
            
            if withScreenSharing {
                await screenCaptureManager.startSharing(display: display)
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
            do {
                let displays = try await screenCaptureManager.getAvailableDisplays()
                if displays.count > 1 {
                    self.availableDisplays = displays
                    await loadDisplayPreviews(displays: displays)
                    self.showDisplayPicker = true
                    // Wait for user selection
                    return
                } else if let first = displays.first {
                    await screenCaptureManager.startSharing(display: first)
                }
            } catch {
                errorMessage = error.localizedDescription
                showError = true
            }
        }
    }
    
    func startScreenSharing(with display: SCDisplay) async {
        await screenCaptureManager.startSharing(display: display)
    }
    
    func toggleWebSearch() {
        isWebSearchEnabled.toggle()
        // If connected, we might want to reconnect or send a new config,
        // but for now, the setting only applies to new connections
        // as per typical WebSocket session behavior (config is sent on setup).
        // If the API supports updating tools mid-session, we could implement that,
        // but typically tools are defined at session start.
    }
    
    private func handleClientSideVAD(level: Float) {
        // Only run if connected (server-side VAD is always disabled now)
        guard isConnected else { return }
        
        // Dynamic thresholding for barge-in
        // Increase threshold when AI is speaking to avoid self-interruption from echo
        let effectiveThreshold = speechThreshold + (outputLevel * bargeInFactor)
        
        if level > effectiveThreshold {
            lastSpeechTime = Date()
            
            if !isClientSideVADActive {
                isClientSideVADActive = true
                Task {
                    try? await geminiService.sendActivityStart()
                }
            }
        } else if isClientSideVADActive {
            if Date().timeIntervalSince(lastSpeechTime) > silenceDuration {
                isClientSideVADActive = false
                Task {
                    try? await geminiService.sendActivityEnd()
                }
            }
        }
    }
}
