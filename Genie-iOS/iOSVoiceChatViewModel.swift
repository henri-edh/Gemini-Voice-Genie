//
//  iOSVoiceChatViewModel.swift
//  Genie-iOS
//
//  iOS-specific ViewModel coordinating voice chat services
//

import Foundation
import SwiftUI
import Combine

@MainActor
final class iOSVoiceChatViewModel: ObservableObject {

    // MARK: - Services

    let geminiService = GeminiLiveService()
    let audioManager = iOSAudioManager()
    let mediaManager = PhotoDocumentManager()

    // MARK: - Demo Agent Services

    let customerDataManager = CustomerDataManager()
    let htmlContentManager = HTMLContentManager.shared
    let ragService = SupabaseRAGService.shared

    // MARK: - Settings (persisted)

    @AppStorage("gemini_api_key") var apiKey: String = ""
    @AppStorage("selected_voice") var selectedVoice: String = "Aoede"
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

    // RAG settings
    @AppStorage("rag_enabled") var ragEnabled: Bool = false
    @AppStorage("rag_endpoint_url") var ragEndpointURL: String = ""
    @AppStorage("rag_api_key") var ragApiKey: String = ""

    // MARK: - State

    @Published var showError = false
    @Published var errorMessage = ""

    @Published var showPhotoPicker = false
    @Published var showDocumentPicker = false

    // Forward published properties for UI observation
    @Published var inputLevel: Float = 0
    @Published var outputLevel: Float = 0
    @Published var isModelSpeaking = false
    @Published var lastTranscription: String = ""
    @Published var currentThought: String = ""
    @Published var isMuted = false
    @Published var isMediaSharing = false
    @Published var totalTokenCount: Int = 0
    @Published var isWebSearchEnabled = true

    // Client-side VAD state
    private var isClientSideVADActive = false
    private var lastSpeechTime = Date()
    private let speechThreshold: Float = 0.3 // 30% input level
    private let bargeInFactor: Float = 0.8 // Scale output level to increase threshold during playback
    private let silenceDuration: TimeInterval = 1.0 // 1 second of silence to end turn

    // iOS lifecycle
    @Published var isInForeground = true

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
        setupForegroundObserver()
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

        // Forward media manager properties
        mediaManager.$isSharing
            .assign(to: &$isMediaSharing)

        mediaManager.$error
            .compactMap { $0 }
            .sink { [weak self] error in
                self?.errorMessage = error
                self?.showError = true
            }
            .store(in: &cancellables)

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

        // Send captured media to Gemini
        mediaManager.onMediaCaptured = { [weak self] data, mediaType in
            guard let self = self else { return }
            Task {
                switch mediaType {
                case .image(let imageData):
                    try? await self.geminiService.sendVideoFrame(imageData)
                case .pdf, .document:
                    // TODO: Implement PDF/document sending to Gemini
                    await MainActor.run {
                        self.errorMessage = "Document sharing coming soon"
                        self.showError = true
                    }
                }
            }
        }
    }

    private func setupForegroundObserver() {
        // Observe app lifecycle for iOS
        NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)
            .sink { [weak self] _ in
                self?.isInForeground = true
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)
            .sink { [weak self] _ in
                self?.isInForeground = false
                // Optionally pause connection when in background
                // self?.handleDidEnterBackground()
            }
            .store(in: &cancellables)
    }

    // MARK: - Client-side VAD

    private func handleClientSideVAD(level: Float) {
        // Calculate threshold - increase when model is speaking
        let threshold = speechThreshold * (geminiService.isModelSpeaking ? (1 + bargeInFactor) : 1)

        if level > threshold {
            lastSpeechTime = Date()
            if !isClientSideVADActive {
                isClientSideVADActive = true
                // Send activity start
                Task {
                    try? await geminiService.sendActivityStart()
                }
            }
        } else if isClientSideVADActive {
            // Check for silence duration
            let silenceTime = Date().timeIntervalSince(lastSpeechTime)
            if silenceTime > silenceDuration {
                isClientSideVADActive = false
                // Send activity end
                Task {
                    try? await geminiService.sendActivityEnd()
                }
            }
        }
    }

    // MARK: - Connection Management

    func connect() async {
        guard !apiKey.isEmpty else {
            errorMessage = "Please enter your Gemini API key in settings"
            showError = true
            return
        }

        // Configure the Gemini service
        geminiService.configure(apiKey: apiKey, model: selectedModel)

        // Configure agent mode and managers
        geminiService.agentMode = agentMode
        geminiService.customerDataManager = customerDataManager

        // Set HTML content manager for coding mode
        if agentMode == .coding {
            geminiService.htmlContentManager = htmlContentManager
        }

        // Configure RAG service for customer service mode
        if agentMode == .customerService && ragEnabled && !ragEndpointURL.isEmpty && !ragApiKey.isEmpty {
            ragService.configure(endpointURL: ragEndpointURL, apiKey: ragApiKey)
        }

        // Determine system prompt based on agent mode
        let agentConfig = AgentConfiguration(mode: agentMode)
        let finalSystemPrompt: String

        if agentMode == .search {
            // For search agent, use custom prompt if set, otherwise use agent default
            finalSystemPrompt = systemPrompt.isEmpty ? agentConfig.systemPrompt : systemPrompt
        } else if agentMode == .customerService {
            // For customer service, use RAG-enhanced prompt if enabled
            let basePrompt = systemPrompt.isEmpty ? agentConfig.systemPrompt : systemPrompt
            if ragEnabled && ragService.configuration != nil {
                // Add RAG instructions to system prompt (knowledge retrieved per-query during conversation)
                finalSystemPrompt = """
                \(basePrompt)

                You have access to the FlightScope knowledge base with comprehensive product information, FAQs, and support documentation.

                When answering questions about FlightScope products (especially Mevo Gen2), use the information from the knowledge base. Always cite your sources when providing product-specific information.

                Instructions for using knowledge base:
                - When product information is available in the knowledge base, use it
                - Always mention the source when providing specific product details
                - For general golf questions not covered in the knowledge base, you can use your training data
                - If unsure about a specific product feature, recommend checking FlightScope.com or contacting support
                """
            } else {
                finalSystemPrompt = basePrompt
            }
        } else {
            // For demo agents, always use the agent-specific prompt
            finalSystemPrompt = agentConfig.systemPrompt
        }

        // Start audio capture
        do {
            try await audioManager.startCapture()
        } catch {
            errorMessage = "Failed to start microphone: \(error.localizedDescription)"
            showError = true
            return
        }

        // Connect to Gemini
        do {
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
        } catch {
            errorMessage = "Failed to connect: \(error.localizedDescription)"
            showError = true
            await audioManager.stopCapture()
        }
    }

    func disconnect() async {
        await geminiService.disconnect()
        audioManager.stopCapture()
        audioManager.stopPlayback()
        await mediaManager.stopSharing()
    }

    func reconnect() async {
        await disconnect()
        try? await Task.sleep(nanoseconds: 500_000_000) // 0.5 second delay
        await connect()
    }

    // MARK: - Media Actions

    func presentPhotoPicker(from viewController: UIViewController) {
        Task {
            await mediaManager.presentPhotoPicker(from: viewController)
        }
    }

    func presentDocumentPicker(from viewController: UIViewController) {
        Task {
            await mediaManager.presentDocumentPicker(from: viewController)
        }
    }

    func stopMediaSharing() async {
        await mediaManager.stopSharing()
    }

    // MARK: - Text Input

    func sendText(_ text: String) async {
        guard !text.isEmpty else { return }
        try? await geminiService.sendText(text)
    }

    // MARK: - Audio Controls

    func toggleMute() {
        audioManager.isMuted.toggle()
    }

    func clearPlayback() {
        audioManager.clearPlaybackQueue()
    }
}
