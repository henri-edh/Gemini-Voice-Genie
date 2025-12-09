//
//  GeminiLiveService.swift
//  Genie
//
//  Created by John Bean on 12/5/25.
//

import Foundation
import Combine

// MARK: - Gemini Live API Models

/// Configuration for the Gemini Live session
struct GeminiSessionConfig: Encodable {
    let model: String
    let generationConfig: GenerationConfig
    let systemInstruction: SystemInstruction?
    let realtimeInputConfig: RealtimeInputConfig?
    let outputAudioTranscription: AudioTranscriptionConfig?
    let inputAudioTranscription: AudioTranscriptionConfig?
    let tools: [Tool]?
    let contextWindowCompression: ContextWindowCompressionConfig?
    let proactivity: ProactivityConfig?
    
    struct GenerationConfig: Encodable {
        let responseModalities: [String]
        let speechConfig: SpeechConfig?
        let thinkingConfig: ThinkingConfig?
        let mediaResolution: String?
        let enableAffectiveDialog: Bool?
    }
    
    struct ProactivityConfig: Encodable {
        let proactiveAudio: Bool
    }
    
    struct ThinkingConfig: Encodable {
        let thinkingBudget: Int
        let includeThoughts: Bool?
    }
    
    struct SpeechConfig: Encodable {
        let voiceConfig: VoiceConfig
        
        struct VoiceConfig: Encodable {
            let prebuiltVoiceConfig: PrebuiltVoiceConfig
            
            struct PrebuiltVoiceConfig: Encodable {
                let voiceName: String
            }
        }
    }
    
    struct SystemInstruction: Encodable {
        let parts: [Part]
        
        struct Part: Encodable {
            let text: String
        }
    }
    
    struct RealtimeInputConfig: Encodable {
        let automaticActivityDetection: AutomaticActivityDetection?
        
        struct AutomaticActivityDetection: Encodable {
            let disabled: Bool?
        }
    }
    
    struct AudioTranscriptionConfig: Encodable {
        // Empty config to enable transcription
    }
    
    struct Tool: Encodable {
        let googleSearch: GoogleSearch?
        let functionDeclarations: [FunctionDeclaration]?
        
        struct GoogleSearch: Encodable {}
        
        struct FunctionDeclaration: Encodable {
            let name: String
            let description: String
            let parameters: Parameters?
            let behavior: String?
            
            struct Parameters: Encodable {
                let type: String
                let properties: [String: Property]
                let required: [String]?
                
                struct Property: Encodable {
                    let type: String
                    let description: String
                }
            }
        }
    }
    
    struct ContextWindowCompressionConfig: Encodable {
        let slidingWindow: SlidingWindow
        
        struct SlidingWindow: Encodable {}
    }
}

/// Setup message sent to establish the session
struct SetupMessage: Encodable {
    let setup: GeminiSessionConfig
}

/// Real-time audio input message
struct RealtimeInputMessage: Encodable {
    let realtimeInput: RealtimeInput
    
    struct RealtimeInput: Encodable {
        let audio: AudioBlob?
        let mediaChunks: [MediaChunk]?
        let audioStreamEnd: Bool?
        let activityStart: ActivityStart?
        let activityEnd: ActivityEnd?
        
        struct AudioBlob: Encodable {
            let data: String // Base64 encoded PCM audio
            let mimeType: String
        }
        
        struct MediaChunk: Encodable {
            let mimeType: String
            let data: String
        }
        
        struct ActivityStart: Encodable {}
        struct ActivityEnd: Encodable {}
    }
}

/// Client content message for text input
struct ClientContentMessage: Encodable {
    let clientContent: ClientContent
    
    struct ClientContent: Encodable {
        let turns: [Turn]
        let turnComplete: Bool
        
        struct Turn: Encodable {
            let role: String
            let parts: [Part]
            
            struct Part: Encodable {
                let text: String?
            }
        }
    }
}

/// Tool response message
struct ToolResponseMessage: Encodable {
    let toolResponse: ToolResponse
    
    struct ToolResponse: Encodable {
        let functionResponses: [FunctionResponse]
        
        struct FunctionResponse: Encodable {
            let id: String
            let name: String
            let response: Response
            
            struct Response: Encodable {
                let result: String
                let citations: [Citation]?
                let scheduling: String?
                
                struct Citation: Encodable {
                    let url: String
                    let title: String?
                }
            }
        }
    }
}

// MARK: - Server Response Models

struct ServerMessage: Decodable {
    let setupComplete: SetupComplete?
    let serverContent: ServerContent?
    let toolCall: ToolCall?
    let toolCallCancellation: ToolCallCancellation?
    let usageMetadata: UsageMetadata?
    
    struct SetupComplete: Decodable {}
    
    struct ServerContent: Decodable {
        let modelTurn: ModelTurn?
        let turnComplete: Bool?
        let interrupted: Bool?
        let generationComplete: Bool?
        let inputTranscription: Transcription?
        let outputTranscription: Transcription?
        
        struct ModelTurn: Decodable {
            let parts: [Part]?
            
            struct Part: Decodable {
                let text: String?
                let inlineData: InlineData?
                let thought: Bool?
                
                struct InlineData: Decodable {
                    let mimeType: String?
                    let data: String? // Base64 encoded audio
                }
            }
        }
        
        struct Transcription: Decodable {
            let text: String?
        }
    }
    
    struct ToolCall: Decodable {
        let functionCalls: [FunctionCall]?
        
        struct FunctionCall: Decodable {
            let id: String?
            let name: String?
            let args: [String: String]?
        }
    }
    
    struct ToolCallCancellation: Decodable {
        let ids: [String]?
    }
    
    struct UsageMetadata: Decodable {
        let totalTokenCount: Int?
        let promptTokenCount: Int?
        let responseTokenCount: Int?
    }
}

// MARK: - Connection State

enum ConnectionState: Equatable {
    case disconnected
    case connecting
    case connected
    case error(String)
}

// MARK: - Gemini Live Service

@MainActor
final class GeminiLiveService: NSObject, ObservableObject {
    
    // MARK: - Published Properties
    
    @Published private(set) var connectionState: ConnectionState = .disconnected
    @Published private(set) var isModelSpeaking = false
    @Published private(set) var lastTranscription: String = ""
    @Published private(set) var lastInputTranscription: String = ""
    @Published private(set) var totalTokenCount: Int = 0
    @Published private(set) var currentThought: String = ""
    
    // Accumulate transcription for current turn
    private var currentTurnTranscription: String = ""
    
    // MARK: - Callbacks
    
    var onAudioReceived: ((Data) -> Void)?
    var onInterrupted: (() -> Void)?
    var onTurnComplete: (() -> Void)?
    var onError: ((Error) -> Void)?
    
    // MARK: - Private Properties
    
    private var webSocket: URLSessionWebSocketTask?
    private var urlSession: URLSession!
    private var apiKey: String = ""
    private var isReceiving = false
    
    // xAI search integration
    private let xaiService = XAISearchService()
    private var searchProvider: String = "gemini"
    private var xaiApiKey: String = ""
    private var xaiNonBlocking: Bool = false
    private var xaiResponseScheduling: String = "INTERRUPT"
    
    // Available models - can be set via configure()
    static let availableModels = [
        "gemini-2.5-flash-native-audio-preview-09-2025"
    ]
    private var model = "gemini-2.5-flash-native-audio-preview-09-2025"
    private let apiVersion = "v1alpha"
    
    // Connection continuation for async/await
    private var connectionContinuation: CheckedContinuation<Void, Error>?
    private var setupContinuation: CheckedContinuation<Void, Error>?
    
    // MARK: - Initialization
    
    nonisolated override init() {
        super.init()
    }
    
    // MARK: - Public Methods
    
    /// Configure the service with an API key and optional model
    func configure(apiKey: String, model: String? = nil) {
        self.apiKey = apiKey
        if let model = model, GeminiLiveService.availableModels.contains(model) {
            self.model = model
        }
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 300
        self.urlSession = URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }
    
    /// Connect to the Gemini Live API
    func connect(
        systemPrompt: String? = nil,
        voiceName: String = "Kore",
        mediaResolution: String? = nil,
        enableWebSearch: Bool = false,
        thinkingBudget: Int = 0,
        enableAffectiveDialog: Bool = false,
        enableProactiveAudio: Bool = false,
        searchProvider: String = "gemini",
        xaiApiKey: String = "",
        xaiEnableWebSearch: Bool = true,
        xaiEnableXSearch: Bool = false,
        xaiNonBlocking: Bool = false,
        xaiResponseScheduling: String = "INTERRUPT"
    ) async throws {
        guard !apiKey.isEmpty else {
            throw GeminiError.missingAPIKey
        }
        
        // Store xAI settings
        self.searchProvider = searchProvider
        self.xaiApiKey = xaiApiKey
        self.xaiNonBlocking = xaiNonBlocking
        self.xaiResponseScheduling = xaiResponseScheduling
        
        connectionState = .connecting
        totalTokenCount = 0
        
        // Build WebSocket URL
        let urlString = "wss://generativelanguage.googleapis.com/ws/google.ai.generativelanguage.\(apiVersion).GenerativeService.BidiGenerateContent?key=\(apiKey)"
        
        guard let url = URL(string: urlString) else {
            connectionState = .error("Invalid URL")
            throw GeminiError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        
        // Create and start WebSocket task
        webSocket = urlSession.webSocketTask(with: request)
        webSocket?.resume()
        
        // Wait for WebSocket connection to establish
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            self.connectionContinuation = continuation
            
            // Set a timeout for the connection
            Task {
                try? await Task.sleep(nanoseconds: 10_000_000_000) // 10 second timeout
                if let cont = self.connectionContinuation {
                    self.connectionContinuation = nil
                    cont.resume(throwing: GeminiError.connectionFailed)
                }
            }
        }
        
        print("WebSocket connection established, sending setup...")
        
        // Configure tools based on search provider
        var tools: [GeminiSessionConfig.Tool]? = nil
        
        if enableWebSearch {
            if searchProvider == "gemini" {
                // Use Gemini's built-in Google Search
                tools = [GeminiSessionConfig.Tool(googleSearch: GeminiSessionConfig.Tool.GoogleSearch(), functionDeclarations: nil)]
            } else if searchProvider == "xai" {
                // Use xAI agentic search via function calling
                var functionDeclarations: [GeminiSessionConfig.Tool.FunctionDeclaration] = []
                
                let behavior = xaiNonBlocking ? "NON_BLOCKING" : nil
                
                if xaiEnableWebSearch {
                    let webSearchFunc = GeminiSessionConfig.Tool.FunctionDeclaration(
                        name: "web_search",
                        description: "Search the web for current information, news, and facts.",
                        parameters: GeminiSessionConfig.Tool.FunctionDeclaration.Parameters(
                            type: "object",
                            properties: [
                                "query": GeminiSessionConfig.Tool.FunctionDeclaration.Parameters.Property(
                                    type: "string",
                                    description: "The search query"
                                )
                            ],
                            required: ["query"]
                        ),
                        behavior: behavior
                    )
                    functionDeclarations.append(webSearchFunc)
                }
                
                if xaiEnableXSearch {
                    let xSearchFunc = GeminiSessionConfig.Tool.FunctionDeclaration(
                        name: "x_search",
                        description: "Search X (Twitter) for recent posts, trends, and social media discussions.",
                        parameters: GeminiSessionConfig.Tool.FunctionDeclaration.Parameters(
                            type: "object",
                            properties: [
                                "query": GeminiSessionConfig.Tool.FunctionDeclaration.Parameters.Property(
                                    type: "string",
                                    description: "The search query"
                                )
                            ],
                            required: ["query"]
                        ),
                        behavior: behavior
                    )
                    functionDeclarations.append(xSearchFunc)
                }
                
                if !functionDeclarations.isEmpty {
                    tools = [GeminiSessionConfig.Tool(googleSearch: nil, functionDeclarations: functionDeclarations)]
                }
            }
        }
        
        // Send setup message
        let config = GeminiSessionConfig(
            model: "models/\(model)",
            generationConfig: GeminiSessionConfig.GenerationConfig(
                responseModalities: ["AUDIO"],
                speechConfig: GeminiSessionConfig.SpeechConfig(
                    voiceConfig: GeminiSessionConfig.SpeechConfig.VoiceConfig(
                        prebuiltVoiceConfig: GeminiSessionConfig.SpeechConfig.VoiceConfig.PrebuiltVoiceConfig(
                            voiceName: voiceName
                        )
                    )
                ),
                thinkingConfig: thinkingBudget > 0 ? GeminiSessionConfig.ThinkingConfig(
                    thinkingBudget: thinkingBudget,
                    includeThoughts: true
                ) : nil,
                mediaResolution: mediaResolution == "MEDIA_RESOLUTION_UNSPECIFIED" ? nil : mediaResolution,
                enableAffectiveDialog: enableAffectiveDialog
            ),
            systemInstruction: systemPrompt.map { prompt in
                GeminiSessionConfig.SystemInstruction(
                    parts: [GeminiSessionConfig.SystemInstruction.Part(text: prompt)]
                )
            },
            realtimeInputConfig: GeminiSessionConfig.RealtimeInputConfig(
                automaticActivityDetection: GeminiSessionConfig.RealtimeInputConfig.AutomaticActivityDetection(
                    disabled: true
                )
            ),
            outputAudioTranscription: GeminiSessionConfig.AudioTranscriptionConfig(),
            inputAudioTranscription: GeminiSessionConfig.AudioTranscriptionConfig(),
            tools: tools,
            contextWindowCompression: GeminiSessionConfig.ContextWindowCompressionConfig(
                slidingWindow: GeminiSessionConfig.ContextWindowCompressionConfig.SlidingWindow()
            ),
            proactivity: enableProactiveAudio ? GeminiSessionConfig.ProactivityConfig(proactiveAudio: true) : nil
        )
        
        print("Sending setup for model: models/\(model)")
        
        let setupMessage = SetupMessage(setup: config)
        
        // Start receiving messages before sending setup
        startReceiving()
        
        // Send setup and wait for setupComplete
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            self.setupContinuation = continuation
            
            // Set a timeout for the connection
            Task {
                try? await Task.sleep(nanoseconds: 10_000_000_000) // 10 second timeout
                if let cont = self.setupContinuation {
                    self.setupContinuation = nil
                    cont.resume(throwing: GeminiError.connectionFailed)
                }
            }
            
            Task {
                do {
                    try await self.sendJSON(setupMessage)
                } catch {
                    if let cont = self.setupContinuation {
                        self.setupContinuation = nil
                        cont.resume(throwing: error)
                    }
                }
            }
        }
        print("Gemini Live session fully established")
    }
    
    /// Disconnect from the API
    func disconnect() {
        isReceiving = false
        webSocket?.cancel(with: .normalClosure, reason: nil)
        webSocket = nil
        connectionState = .disconnected
        isModelSpeaking = false
        currentTurnTranscription = ""
        lastTranscription = ""
        
        // Cancel any pending continuations
        connectionContinuation?.resume(throwing: GeminiError.connectionFailed)
        connectionContinuation = nil
        setupContinuation?.resume(throwing: GeminiError.connectionFailed)
        setupContinuation = nil
    }
    
    /// Send audio data to the API
    /// - Parameter audioData: Raw PCM audio data (16-bit, little-endian, 16kHz)
    func sendAudio(_ audioData: Data) async throws {
        guard connectionState == .connected else { return }
        guard audioData.count > 0 else { return }
        
        let base64Audio = audioData.base64EncodedString()
        
        let message = RealtimeInputMessage(
            realtimeInput: RealtimeInputMessage.RealtimeInput(
                audio: RealtimeInputMessage.RealtimeInput.AudioBlob(
                    data: base64Audio,
                    mimeType: "audio/pcm;rate=16000"
                ),
                mediaChunks: nil,
                audioStreamEnd: nil,
                activityStart: nil,
                activityEnd: nil
            )
        )
        
        do {
            try await sendJSON(message)
        } catch {
            // Log but don't throw for audio send failures - connection will handle itself
            print("Audio send failed: \(error.localizedDescription)")
        }
    }
    
    /// Send video frame data to the API
    /// - Parameter imageData: JPEG encoded image data
    func sendVideoFrame(_ imageData: Data) async throws {
        guard connectionState == .connected else { return }
        guard imageData.count > 0 else { return }
        
        let base64Image = imageData.base64EncodedString()
        
        let message = RealtimeInputMessage(
            realtimeInput: RealtimeInputMessage.RealtimeInput(
                audio: nil,
                mediaChunks: [
                    RealtimeInputMessage.RealtimeInput.MediaChunk(
                        mimeType: "image/jpeg",
                        data: base64Image
                    )
                ],
                audioStreamEnd: nil,
                activityStart: nil,
                activityEnd: nil
            )
        )
        
        try await sendJSON(message)
    }
    
    /// Signal that the audio stream has ended (e.g., microphone turned off)
    func sendAudioStreamEnd() async throws {
        guard connectionState == .connected else { return }
        
        let message = RealtimeInputMessage(
            realtimeInput: RealtimeInputMessage.RealtimeInput(
                audio: nil,
                mediaChunks: nil,
                audioStreamEnd: true,
                activityStart: nil,
                activityEnd: nil
            )
        )
        
        try await sendJSON(message)
    }
    
    /// Send activity start signal (for manual VAD)
    func sendActivityStart() async throws {
        guard connectionState == .connected else { return }
        
        // Clear previous thought when starting new activity
        await MainActor.run {
            self.currentThought = ""
        }
        
        let message = RealtimeInputMessage(
            realtimeInput: RealtimeInputMessage.RealtimeInput(
                audio: nil,
                mediaChunks: nil,
                audioStreamEnd: nil,
                activityStart: RealtimeInputMessage.RealtimeInput.ActivityStart(),
                activityEnd: nil
            )
        )
        
        try await sendJSON(message)
    }
    
    /// Send activity end signal (for manual VAD)
    func sendActivityEnd() async throws {
        guard connectionState == .connected else { return }
        
        let message = RealtimeInputMessage(
            realtimeInput: RealtimeInputMessage.RealtimeInput(
                audio: nil,
                mediaChunks: nil,
                audioStreamEnd: nil,
                activityStart: nil,
                activityEnd: RealtimeInputMessage.RealtimeInput.ActivityEnd()
            )
        )
        
        try await sendJSON(message)
    }
    
    /// Send a text message
    func sendText(_ text: String) async throws {
        guard connectionState == .connected else { return }
        
        let message = ClientContentMessage(
            clientContent: ClientContentMessage.ClientContent(
                turns: [
                    ClientContentMessage.ClientContent.Turn(
                        role: "user",
                        parts: [ClientContentMessage.ClientContent.Turn.Part(text: text)]
                    )
                ],
                turnComplete: true
            )
        )
        
        try await sendJSON(message)
    }
    
    /// Send tool response (for function calling)
    func sendToolResponse(
        functionCallId: String,
        functionName: String,
        result: String,
        citations: [ToolResponseMessage.ToolResponse.FunctionResponse.Response.Citation]? = nil,
        scheduling: String? = nil
    ) async throws {
        guard connectionState == .connected else { return }
        
        let message = ToolResponseMessage(
            toolResponse: ToolResponseMessage.ToolResponse(
                functionResponses: [
                    ToolResponseMessage.ToolResponse.FunctionResponse(
                        id: functionCallId,
                        name: functionName,
                        response: ToolResponseMessage.ToolResponse.FunctionResponse.Response(
                            result: result,
                            citations: citations,
                            scheduling: scheduling
                        )
                    )
                ]
            )
        )
        
        try await sendJSON(message)
    }
    
    // MARK: - Private Methods
    
    private func sendJSON<T: Encodable>(_ message: T) async throws {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        let data = try encoder.encode(message)
        
        guard let jsonString = String(data: data, encoding: .utf8) else {
            throw GeminiError.encodingError
        }
        
        guard let webSocket = webSocket else {
            throw GeminiError.notConnected
        }
        
        try await webSocket.send(.string(jsonString))
    }
    
    private func startReceiving() {
        guard !isReceiving else { return }
        isReceiving = true
        
        Task { [weak self] in
            await self?.receiveLoop()
        }
    }
    
    private func receiveLoop() async {
        while isReceiving, let webSocket = webSocket {
            do {
                let message = try await webSocket.receive()
                await handleMessage(message)
            } catch {
                if isReceiving {
                    await MainActor.run {
                        self.connectionState = .error(error.localizedDescription)
                        self.isReceiving = false
                        self.onError?(error)
                    }
                }
                break
            }
        }
    }
    
    private func handleMessage(_ message: URLSessionWebSocketTask.Message) async {
        switch message {
            case .string(let text):
                await parseServerMessage(text)
            case .data(let data):
                if let text = String(data: data, encoding: .utf8) {
                    await parseServerMessage(text)
                }
            @unknown default:
                break
        }
    }
    
    private func parseServerMessage(_ jsonString: String) async {
        guard let data = jsonString.data(using: .utf8) else { return }
        
        do {
            let decoder = JSONDecoder()
            let serverMessage = try decoder.decode(ServerMessage.self, from: data)
            
            await MainActor.run {
                // Handle setup complete
                if serverMessage.setupComplete != nil {
                    self.connectionState = .connected
                    print("Gemini Live setup complete received")
                    
                    // Resume setup continuation
                    if let cont = self.setupContinuation {
                        self.setupContinuation = nil
                        cont.resume()
                    }
                }
                
                // Handle server content
                if let content = serverMessage.serverContent {
                    // Handle audio data
                    if let modelTurn = content.modelTurn,
                       let parts = modelTurn.parts {
                        for part in parts {
                            if let inlineData = part.inlineData,
                               let base64Data = inlineData.data,
                               let audioData = Data(base64Encoded: base64Data) {
                                self.isModelSpeaking = true
                                self.onAudioReceived?(audioData)
                                
                                // Clear thought when audio starts
                                self.currentThought = ""
                            }
                            
                            // Handle thoughts
                            if part.thought == true, let thoughtText = part.text {
                                self.currentThought += thoughtText
                            }
                        }
                    }
                    
                    // Handle interruption
                    if content.interrupted == true {
                        self.isModelSpeaking = false
                        self.onInterrupted?()
                        // Clear accumulated transcription on interruption
                        self.currentTurnTranscription = ""
                        self.lastTranscription = ""
                        self.currentThought = ""
                        print("Model interrupted")
                    }
                    
                    // Handle turn complete
                    if content.turnComplete == true {
                        self.isModelSpeaking = false
                        self.onTurnComplete?()
                        // Clear accumulated transcription for next turn
                        self.currentTurnTranscription = ""
                        self.currentThought = ""
                        print("Turn complete")
                    }
                    
                    // Handle transcriptions - accumulate for current turn
                    if let outputTranscript = content.outputTranscription?.text {
                        // Accumulate the text for the current turn
                        self.currentTurnTranscription += outputTranscript
                        self.lastTranscription = self.currentTurnTranscription
                    }
                    
                    if let inputTranscript = content.inputTranscription?.text {
                        self.lastInputTranscription = inputTranscript
                    }
                }
                
                // Log usage metadata
                if let usage = serverMessage.usageMetadata,
                   let total = usage.totalTokenCount {
                    self.totalTokenCount = total
                }
                
                // Handle tool calls
                if let toolCall = serverMessage.toolCall {
                    Task {
                        await self.handleToolCall(toolCall)
                    }
                }
            }
        } catch {
            print("Failed to parse server message: \(error)")
            print("Raw message: \(jsonString.prefix(500))")
        }
    }
    
    private func handleToolCall(_ toolCall: ServerMessage.ToolCall) async {
        guard searchProvider == "xai" else {
            print("Received tool call but xAI search is not enabled")
            return
        }
        
        guard let functionCalls = toolCall.functionCalls else {
            print("Tool call received but no function calls found")
            return
        }
        
        for functionCall in functionCalls {
            guard let id = functionCall.id,
                  let name = functionCall.name else {
                print("Function call missing id or name")
                continue
            }
            
            // Extract query from args
            guard let args = functionCall.args,
                  let query = args["query"] else {
                print("Function call missing query argument")
                continue
            }
            
            print("Handling tool call: \(name) with query: \(query)")
            
            do {
                let result: SearchResult
                
                switch name {
                    case "web_search":
                        result = try await xaiService.performWebSearch(
                            query: query,
                            apiKey: xaiApiKey
                        )
                        
                    case "x_search":
                        result = try await xaiService.performXSearch(
                            query: query,
                            apiKey: xaiApiKey
                        )
                        
                    default:
                        print("Unknown function: \(name)")
                        continue
                }
                
                // Convert citations to the message format
                let citations = result.citations.map { citation in
                    ToolResponseMessage.ToolResponse.FunctionResponse.Response.Citation(
                        url: citation.url,
                        title: citation.title
                    )
                }
                
                // Determine scheduling for non-blocking calls
                let scheduling = xaiNonBlocking ? xaiResponseScheduling : nil
                
                // Send the result back to Gemini
                try await sendToolResponse(
                    functionCallId: id,
                    functionName: name,
                    result: result.content,
                    citations: citations,
                    scheduling: scheduling
                )
                
                print("Tool response sent successfully")
                
            } catch {
                print("Error handling tool call: \(error.localizedDescription)")
                
                // Send error response
                let scheduling = xaiNonBlocking ? xaiResponseScheduling : nil
                try? await sendToolResponse(
                    functionCallId: id,
                    functionName: name,
                    result: "Error performing search: \(error.localizedDescription)",
                    scheduling: scheduling
                )
            }
        }
    }
}

// MARK: - URLSessionWebSocketDelegate

extension GeminiLiveService: URLSessionWebSocketDelegate {
    nonisolated func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didOpenWithProtocol protocol: String?
    ) {
        print("WebSocket didOpen callback")
        Task { @MainActor in
            // Resume connection continuation
            if let cont = self.connectionContinuation {
                self.connectionContinuation = nil
                cont.resume()
            }
        }
    }
    
    nonisolated func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didCloseWith closeCode: URLSessionWebSocketTask.CloseCode,
        reason: Data?
    ) {
        let reasonString = reason.flatMap { String(data: $0, encoding: .utf8) } ?? "unknown"
        print("WebSocket didClose: \(closeCode), reason: \(reasonString)")
        
        Task { @MainActor in
            self.connectionState = .disconnected
            self.isReceiving = false
            
            // Fail any pending continuations
            if let cont = self.connectionContinuation {
                self.connectionContinuation = nil
                cont.resume(throwing: GeminiError.connectionFailed)
            }
            if let cont = self.setupContinuation {
                self.setupContinuation = nil
                cont.resume(throwing: GeminiError.connectionFailed)
            }
        }
    }
    
    nonisolated func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        didCompleteWithError error: Error?
    ) {
        if let error = error {
            print("URLSession task completed with error: \(error.localizedDescription)")
            Task { @MainActor in
                self.connectionState = .error(error.localizedDescription)
                self.isReceiving = false
                
                // Fail any pending continuations
                if let cont = self.connectionContinuation {
                    self.connectionContinuation = nil
                    cont.resume(throwing: error)
                }
                if let cont = self.setupContinuation {
                    self.setupContinuation = nil
                    cont.resume(throwing: error)
                }
            }
        }
    }
}

// MARK: - Errors

enum GeminiError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case encodingError
    case connectionFailed
    case notConnected
    
    var errorDescription: String? {
        switch self {
            case .missingAPIKey:
                return "API key is required"
            case .invalidURL:
                return "Invalid WebSocket URL"
            case .encodingError:
                return "Failed to encode message"
            case .connectionFailed:
                return "Failed to connect to Gemini"
            case .notConnected:
                return "Not connected to Gemini"
        }
    }
}
