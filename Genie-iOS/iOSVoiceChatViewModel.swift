//
//  iOSVoiceChatViewModel.swift
//  Genie-iOS
//
//  iOS-specific ViewModel coordinating voice chat services
//

import Foundation
import SwiftUI
import Combine
import AVFoundation
import Speech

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
    @AppStorage("use_server_vad") var useServerVAD: Bool = true  // Server-side VAD is faster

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
    @AppStorage("xai_non_blocking") var xaiNonBlocking: Bool = true  // Enable non-blocking for better conversation flow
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

    // Chat-based UI support
    @Published var conversationMessages: [ChatMessage] = []

    // Live Mode State (bi-directional audio)
    @Published var isLiveModeActive = false
    @Published var isVoiceDetected = false  // True when user's voice is above threshold
    
    // Audio Output Routing
    @Published var isSpeakerOutput = true  // true = speaker, false = earpiece
    
    // Search State (for conversation experience)
    @Published var isSearching = false
    @Published var searchType: String = ""
    @Published var searchStartTime: Date?
    
    // Voice-to-Text (Dictation) State
    @Published var isDictating = false
    @Published var dictatedText = ""
    
    // Speech Recognition
    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var dictationAudioEngine: AVAudioEngine?

    // Client-side VAD state (backup when server VAD unavailable)
    private var isClientSideVADActive = false
    private var lastSpeechTime = Date()
    private let speechThreshold: Float = 0.10 // 10% input level - sensitive detection
    private let bargeInFactor: Float = 0.8 // Scale output level to increase threshold during playback
    private let silenceDuration: TimeInterval = 0.3 // 300ms silence = end of turn (matches server)
    
    // Barge-in (interruption) state - OPTIMIZED
    private var bargeInStartTime: Date?
    private let bargeInDuration: TimeInterval = 0.6 // 600ms of speech to interrupt (faster!)
    
    // Echo cancellation - prevent AI from hearing itself
    private var modelStoppedSpeakingTime: Date?
    private let echoGuardDuration: TimeInterval = 0.3 // 300ms cooldown after AI stops speaking
    private let playbackThresholdMultiplier: Float = 2.0 // 2x higher threshold when AI is speaking (speak ~40% louder to interrupt)
    
    // Calibrated threshold from Settings (with default fallback)
    @AppStorage("calibrated_voice_threshold") private var calibratedVoiceThreshold: Double = 0.12
    @AppStorage("voice_calibration_completed") private var voiceCalibrationCompleted: Bool = false
    
    /// Returns the threshold for barge-in detection
    /// Uses calibrated value if available, otherwise falls back to default
    private var bargeInThreshold: Float {
        Float(calibratedVoiceThreshold)
    }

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
            return "Offline"
        case .connecting:
            return "Connecting..."
        case .connected:
            if isLiveModeActive {
                return geminiService.isModelSpeaking ? "AI Speaking" : "Listening"
            } else {
                return "Online"
            }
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
        setupSpeechRecognition()
    }

    // MARK: - Setup

    private func setupObservers() {
        // Forward audio manager properties (only when live mode is active)
        audioManager.$inputLevel
            .sink { [weak self] level in
                guard let self = self else { return }
                self.inputLevel = level
                if self.isLiveModeActive {
                    self.handleClientSideVAD(level: level)
                    self.handleBargeIn(level: level)
                    self.updateVoiceDetection(level: level)
                } else {
                    self.isVoiceDetected = false
                }
            }
            .store(in: &cancellables)

        audioManager.$outputLevel
            .assign(to: &$outputLevel)

        audioManager.$isMuted
            .assign(to: &$isMuted)
        
        // Forward speaker output state from audio manager
        audioManager.$isSpeakerOutput
            .assign(to: &$isSpeakerOutput)

        // Forward gemini service properties
        geminiService.$isModelSpeaking
            .sink { [weak self] isSpeaking in
                guard let self = self else { return }
                self.isModelSpeaking = isSpeaking
                
                // Track when model stops speaking for echo guard
                if !isSpeaking {
                    self.modelStoppedSpeakingTime = Date()
                }
            }
            .store(in: &cancellables)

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
        
        // Forward search state from Gemini service
        geminiService.$isSearching
            .assign(to: &$isSearching)
        
        geminiService.$currentSearchType
            .assign(to: &$searchType)
        
        geminiService.$searchStartTime
            .assign(to: &$searchStartTime)
    }

    private func setupCallbacks() {
        // Handle audio from Gemini (only play when in live mode or for TTS)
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

        // Send captured audio to Gemini (only when live mode is active)
        // ECHO CANCELLATION: Smart gating to prevent feedback while allowing barge-in
        audioManager.onAudioCaptured = { [weak self] audioData in
            guard let self = self, self.isLiveModeActive else { return }
            
            // During AI playback, only send audio if user is actively attempting barge-in
            // This prevents echo while still allowing intentional interruptions
            if self.isModelSpeaking {
                // Check if this is a barge-in attempt (user speaking loudly)
                // If bargeInStartTime is set, user is attempting to interrupt
                if self.bargeInStartTime != nil {
                    // Allow audio through during active barge-in attempt
                    Task {
                        try? await self.geminiService.sendAudio(audioData)
                    }
                }
                // Otherwise, don't send audio during playback (prevents echo)
                return
            }
            
            // Wait for echo guard period after AI stops speaking
            if let stoppedTime = self.modelStoppedSpeakingTime {
                let elapsed = Date().timeIntervalSince(stoppedTime)
                if elapsed < self.echoGuardDuration {
                    // Still in echo guard period - don't send audio
                    return
                }
            }
            
            // Normal operation - send audio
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
                    await MainActor.run {
                        self.errorMessage = "Document sharing coming soon"
                        self.showError = true
                    }
                }
            }
        }
        
        // Handle search started - add conversation filler message
        geminiService.onSearchStarted = { [weak self] toolName in
            Task { @MainActor in
                guard let self = self else { return }
                let filler = ConversationFillerService.getFiller(for: toolName)
                self.addAssistantMessage(filler)
            }
        }
        
        // Handle search completed - could add completion feedback for long searches
        geminiService.onSearchCompleted = { [weak self] toolName in
            Task { @MainActor in
                guard let self = self else { return }
                // Check if search took more than 3 seconds
                if let startTime = self.searchStartTime {
                    let duration = Date().timeIntervalSince(startTime)
                    if duration > 3.0 {
                        // Optional: Add a completion acknowledgment for long searches
                        // let completion = ConversationFillerService.getCompletionFiller()
                        // self.addAssistantMessage(completion)
                    }
                }
            }
        }
    }

    private func setupForegroundObserver() {
        NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)
            .sink { [weak self] _ in
                self?.isInForeground = true
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)
            .sink { [weak self] _ in
                self?.isInForeground = false
            }
            .store(in: &cancellables)
    }
    
    private func setupSpeechRecognition() {
        speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    }

    // MARK: - Client-side VAD

    private func handleClientSideVAD(level: Float) {
        // Skip client-side VAD if server-side VAD is enabled
        guard isLiveModeActive && !useServerVAD else { return }
        
        let threshold = speechThreshold * (geminiService.isModelSpeaking ? (1 + bargeInFactor) : 1)

        if level > threshold {
            lastSpeechTime = Date()
            if !isClientSideVADActive {
                isClientSideVADActive = true
                Task {
                    try? await geminiService.sendActivityStart()
                }
            }
        } else if isClientSideVADActive {
            let silenceTime = Date().timeIntervalSince(lastSpeechTime)
            if silenceTime > silenceDuration {
                isClientSideVADActive = false
                Task {
                    try? await geminiService.sendActivityEnd()
                }
            }
        }
    }
    
    // MARK: - Barge-In (Interruption) Handling
    
    private func handleBargeIn(level: Float) {
        // Only handle barge-in when AI is speaking
        guard isLiveModeActive && isModelSpeaking else {
            bargeInStartTime = nil
            return
        }
        
        // Use elevated threshold during playback to prevent echo triggering barge-in
        // User must speak significantly louder than the AI to interrupt
        let bargeInDetectionThreshold = bargeInThreshold * playbackThresholdMultiplier
        
        // Check if user is speaking above the elevated barge-in threshold
        if level > bargeInDetectionThreshold {
            // Start tracking barge-in attempt if not already
            if bargeInStartTime == nil {
                bargeInStartTime = Date()
            }
            
            // Check if user has been speaking long enough to trigger barge-in
            if let startTime = bargeInStartTime {
                let speakingDuration = Date().timeIntervalSince(startTime)
                if speakingDuration >= bargeInDuration {
                    // Trigger interruption!
                    performBargeIn()
                }
            }
        } else {
            // User stopped speaking or not loud enough, reset barge-in timer
            bargeInStartTime = nil
        }
    }
    
    private func performBargeIn() {
        // Clear the playback queue immediately - this stops the AI audio
        audioManager.clearPlaybackQueue()
        
        // Reset barge-in state
        bargeInStartTime = nil
        
        // Note: With server-side VAD enabled, Gemini will automatically:
        // 1. Detect the user's speech
        // 2. Stop generating new audio  
        // 3. Send an "interrupted" message (which triggers onInterrupted callback)
        // 4. Process the user's new speech as a new turn
        // 
        // If server-side VAD is disabled, client-side VAD will handle the turn-taking
    }
    
    // MARK: - Voice Detection (Visual Feedback)
    
    /// Check if we're in the "echo guard" period where audio input should be ignored
    private var isInEchoGuardPeriod: Bool {
        // During AI playback - always guard
        if isModelSpeaking {
            return true
        }
        
        // After AI playback - guard for echoGuardDuration
        if let stoppedTime = modelStoppedSpeakingTime {
            let elapsed = Date().timeIntervalSince(stoppedTime)
            if elapsed < echoGuardDuration {
                return true
            }
        }
        
        return false
    }
    
    /// Get the effective threshold for voice detection, accounting for echo cancellation
    private var effectiveVoiceThreshold: Float {
        let baseThreshold = bargeInThreshold
        
        // During AI playback, require much louder voice to be detected
        // This prevents the AI's own audio from triggering voice detection
        if isModelSpeaking {
            return baseThreshold * playbackThresholdMultiplier
        }
        
        return baseThreshold
    }
    
    private func updateVoiceDetection(level: Float) {
        // Don't show voice detection during echo guard period
        if isInEchoGuardPeriod {
            // During playback, only show detection for very loud sounds (intentional interrupts)
            let detected = level > effectiveVoiceThreshold
            if detected != isVoiceDetected {
                isVoiceDetected = detected
            }
            return
        }
        
        // Normal voice detection using calibrated threshold
        let detected = level > bargeInThreshold
        
        // Only update if changed to reduce UI updates
        if detected != isVoiceDetected {
            isVoiceDetected = detected
        }
    }

    // MARK: - Connection Management (Text Chat)

    func connect() async {
        guard !apiKey.isEmpty else {
            errorMessage = "Please enter your Gemini API key in Settings"
            showError = true
            return
        }

        // Configure the Gemini service
        geminiService.configure(apiKey: apiKey, model: selectedModel)

        // Configure agent mode and managers
        geminiService.agentMode = agentMode
        geminiService.customerDataManager = customerDataManager

        if agentMode == .coding {
            geminiService.htmlContentManager = htmlContentManager
        }

        if agentMode == .customerService && ragEnabled && !ragEndpointURL.isEmpty && !ragApiKey.isEmpty {
            ragService.configure(endpointURL: ragEndpointURL, apiKey: ragApiKey)
        }

        // Determine system prompt
        let agentConfig = AgentConfiguration(mode: agentMode)
        let finalSystemPrompt: String

        if agentMode == .search {
            finalSystemPrompt = systemPrompt.isEmpty ? agentConfig.systemPrompt : systemPrompt
        } else if agentMode == .customerService {
            let basePrompt = systemPrompt.isEmpty ? agentConfig.systemPrompt : systemPrompt
            if ragEnabled && ragService.configuration != nil {
                finalSystemPrompt = """
                \(basePrompt)

                You have access to the FlightScope knowledge base with comprehensive product information, FAQs, and support documentation.
                When answering questions about FlightScope products, use the information from the knowledge base.
                """
            } else {
                finalSystemPrompt = basePrompt
            }
        } else {
            finalSystemPrompt = agentConfig.systemPrompt
        }

        // Connect to Gemini (without starting audio capture - that's for Live Mode)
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
        }
    }

    func disconnect() async {
        // Stop live mode if active
        if isLiveModeActive {
            await stopLiveMode()
        }
        
        await geminiService.disconnect()
        await mediaManager.stopSharing()
    }

    // MARK: - Live Voice Mode (Bi-directional Audio)
    
    func startLiveMode() async {
        guard isConnected else {
            errorMessage = "Please connect first"
            showError = true
            return
        }
        
        // Request microphone permission and start audio capture
        do {
            try await audioManager.startCapture()
            isLiveModeActive = true
        } catch {
            errorMessage = "Failed to start microphone: \(error.localizedDescription)"
            showError = true
        }
    }
    
    func stopLiveMode() async {
        isLiveModeActive = false
        isClientSideVADActive = false
        isVoiceDetected = false  // Clear visual indicator
        bargeInStartTime = nil   // Reset barge-in state
        audioManager.stopCapture()
        audioManager.clearPlaybackQueue()
    }
    
    func toggleLiveMode() async {
        if isLiveModeActive {
            await stopLiveMode()
        } else {
            await startLiveMode()
        }
    }

    // MARK: - Audio Output Routing
    
    func toggleAudioOutput() {
        audioManager.toggleSpeakerOutput()
    }

    // MARK: - Voice-to-Text (Dictation)
    
    func startDictation(onTextUpdate: @escaping (String) -> Void) {
        // Check authorization
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            DispatchQueue.main.async {
                guard status == .authorized else {
                    self?.errorMessage = "Speech recognition not authorized. Please enable in Settings."
                    self?.showError = true
                    return
                }
                
                Task { @MainActor in
                    self?.performDictation(onTextUpdate: onTextUpdate)
                }
            }
        }
    }
    
    private func performDictation(onTextUpdate: @escaping (String) -> Void) {
        guard let speechRecognizer = speechRecognizer, speechRecognizer.isAvailable else {
            errorMessage = "Speech recognition not available"
            showError = true
            return
        }
        
        // Stop any existing recognition
        stopDictation()
        
        dictationAudioEngine = AVAudioEngine()
        guard let audioEngine = dictationAudioEngine else { return }
        
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else { return }
        
        recognitionRequest.shouldReportPartialResults = true
        
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
            recognitionRequest.append(buffer)
        }
        
        recognitionTask = speechRecognizer.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            DispatchQueue.main.async {
                if let result = result {
                    let text = result.bestTranscription.formattedString
                    self?.dictatedText = text
                    onTextUpdate(text)
                }
                
                if error != nil || result?.isFinal == true {
                    self?.stopDictation()
                }
            }
        }
        
        do {
            // Configure audio session for recording
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetooth])
            try session.setActive(true)
            
            audioEngine.prepare()
            try audioEngine.start()
            isDictating = true
        } catch {
            errorMessage = "Failed to start dictation: \(error.localizedDescription)"
            showError = true
            stopDictation()
        }
    }
    
    func stopDictation() {
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        
        recognitionTask?.cancel()
        recognitionTask = nil
        
        dictationAudioEngine?.stop()
        dictationAudioEngine?.inputNode.removeTap(onBus: 0)
        dictationAudioEngine = nil
        
        isDictating = false
    }
    
    func toggleDictation(onTextUpdate: @escaping (String) -> Void) {
        if isDictating {
            stopDictation()
        } else {
            startDictation(onTextUpdate: onTextUpdate)
        }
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
        addUserMessage(text)
        try? await geminiService.sendText(text)
    }

    // MARK: - Audio Controls

    func toggleMute() {
        audioManager.isMuted.toggle()
    }

    func clearPlayback() {
        audioManager.clearPlaybackQueue()
    }

    // MARK: - Chat Message Management

    func addMessage(role: MessageRole, content: String) {
        let message = ChatMessage(role: role, content: content, timestamp: Date())
        conversationMessages.append(message)

        if conversationMessages.count > 500 {
            conversationMessages.removeFirst(conversationMessages.count - 500)
        }
    }

    func addUserMessage(_ content: String) {
        addMessage(role: .user, content: content)
    }

    func addAssistantMessage(_ content: String) {
        addMessage(role: .assistant, content: content)
    }

    func clearMessages() {
        conversationMessages.removeAll()
    }
}
