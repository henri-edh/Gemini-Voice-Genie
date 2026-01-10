//
//  GeminiLiveService+Connection.swift
//  Genie
//
//  Created by John Bean on 12/5/25.
//

import Foundation
import Combine

extension GeminiLiveService {
    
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
        xaiResponseScheduling: String = "INTERRUPT",
        agentMode: AgentMode = .search
    ) async throws {
        guard !apiKey.isEmpty else {
            throw GeminiError.missingAPIKey
        }
        
        // Store xAI settings
        self.searchProvider = searchProvider
        self.xaiApiKey = xaiApiKey
        self.xaiNonBlocking = xaiNonBlocking
        self.xaiResponseScheduling = xaiResponseScheduling
        self.agentMode = agentMode
        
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
        
        // Configure tools based on agent mode and search provider
        var tools: [GeminiSessionConfig.Tool]? = nil
        
        switch agentMode {
            case .search:
                // Search agent: use search provider settings
                tools = buildSearchTools(
                    enableWebSearch: enableWebSearch,
                    searchProvider: searchProvider,
                    xaiEnableWebSearch: xaiEnableWebSearch,
                    xaiEnableXSearch: xaiEnableXSearch,
                    xaiNonBlocking: xaiNonBlocking
                )
                
            case .customerService:
                // Customer service agent: use agent-specific tools + Google Search
                let agentConfig = AgentConfiguration(mode: .customerService)
                let agentTools = agentConfig.getToolDeclarations(xaiNonBlocking: xaiNonBlocking)
                tools = [GeminiSessionConfig.Tool(
                    googleSearch: GeminiSessionConfig.Tool.GoogleSearch(),
                    functionDeclarations: agentTools
                )]
                
            case .coding:
                // Coding agent: use agent-specific tools only
                let agentConfig = AgentConfiguration(mode: .coding)
                let agentTools = agentConfig.getToolDeclarations(xaiNonBlocking: xaiNonBlocking)
                tools = [GeminiSessionConfig.Tool(
                    googleSearch: nil,
                    functionDeclarations: agentTools
                )]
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
                thinkingConfig: thinkingBudget != 0 ? GeminiSessionConfig.ThinkingConfig(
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
                    disabled: false,
                    startOfSpeechSensitivity: "START_SENSITIVITY_HIGH",  // Detect speech immediately
                    endOfSpeechSensitivity: "END_SENSITIVITY_HIGH",      // Detect end of speech quickly  
                    prefixPaddingMs: 50,                                  // Minimal padding (50ms)
                    silenceDurationMs: 300                                // 300ms silence = end of turn (FAST!)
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
    
    // MARK: - Private Helpers
    
    private func buildSearchTools(
        enableWebSearch: Bool,
        searchProvider: String,
        xaiEnableWebSearch: Bool,
        xaiEnableXSearch: Bool,
        xaiNonBlocking: Bool
    ) -> [GeminiSessionConfig.Tool]? {
        guard enableWebSearch else { return nil }
        
        if searchProvider == "gemini" {
            // Use Gemini's built-in Google Search
            return [GeminiSessionConfig.Tool(googleSearch: GeminiSessionConfig.Tool.GoogleSearch(), functionDeclarations: nil)]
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
                return [GeminiSessionConfig.Tool(googleSearch: nil, functionDeclarations: functionDeclarations)]
            }
            return nil
        } else if searchProvider == "auto" {
            // Use both tools: Gemini's built-in Google Search AND xAI agentic search
            var functionDeclarations: [GeminiSessionConfig.Tool.FunctionDeclaration] = []
            
            let behavior = xaiNonBlocking ? "NON_BLOCKING" : nil
            
            if xaiEnableWebSearch {
                let webSearchFunc = GeminiSessionConfig.Tool.FunctionDeclaration(
                    name: "web_search",
                    description: "Use this tool ONLY for complex queries that require agentic search capabilities, such as multi-step research, reasoning across multiple sources, or iterative investigation. For simple, factual queries, prefer the built-in Google Search tool.",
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
            
            // Configure both Google Search and function declarations
            if !functionDeclarations.isEmpty {
                return [GeminiSessionConfig.Tool(
                    googleSearch: GeminiSessionConfig.Tool.GoogleSearch(),
                    functionDeclarations: functionDeclarations
                )]
            } else {
                // Fallback to just Google Search if no xAI tools enabled
                return [GeminiSessionConfig.Tool(googleSearch: GeminiSessionConfig.Tool.GoogleSearch(), functionDeclarations: nil)]
            }
        }
        
        return nil
    }
}
