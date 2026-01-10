//
//  GeminiLiveService.swift
//  Genie
//
//  Created by John Bean on 12/5/25.
//

import Foundation
import Combine

// MARK: - Gemini Live Service

@MainActor
final class GeminiLiveService: NSObject, ObservableObject {
    
    // MARK: - Published Properties
    
    @Published var connectionState: ConnectionState = .disconnected
    @Published var isModelSpeaking = false
    @Published var lastTranscription: String = ""
    @Published var lastInputTranscription: String = ""
    @Published var totalTokenCount: Int = 0
    @Published var currentThought: String = ""
    
    // Search state for conversation experience
    @Published var isSearching = false
    @Published var currentSearchType: String = ""
    @Published var searchStartTime: Date?
    
    // Accumulate transcription for current turn
    var currentTurnTranscription: String = ""
    
    // MARK: - Callbacks
    
    var onAudioReceived: ((Data) -> Void)?
    var onInterrupted: (() -> Void)?
    var onTurnComplete: (() -> Void)?
    var onError: ((Error) -> Void)?
    var onSearchStarted: ((String) -> Void)?  // Called with tool name when search begins
    var onSearchCompleted: ((String) -> Void)?  // Called with tool name when search ends
    
    // MARK: - Internal Properties (accessible by extensions)
    
    var webSocket: URLSessionWebSocketTask?
    var urlSession: URLSession!
    var apiKey: String = ""
    var isReceiving = false
    
    // xAI search integration
    let xaiService = XAISearchService()
    var searchProvider: String = "gemini"
    var xaiApiKey: String = ""
    var xaiNonBlocking: Bool = false
    var xaiResponseScheduling: String = "INTERRUPT"
    
    // Agent mode and managers
    var agentMode: AgentMode = .search
    var customerDataManager: CustomerDataManager?
    var htmlContentManager: HTMLContentManager?
    
    // Available models - can be set via configure()
    static let availableModels = [
        "gemini-2.5-flash-native-audio-preview-09-2025",
        "gemini-2.5-flash-native-audio-preview-12-2025"
    ]
    var model = "gemini-2.5-flash-native-audio-preview-12-2025"
    let apiVersion = "v1alpha"
    
    // Connection continuation for async/await
    var connectionContinuation: CheckedContinuation<Void, Error>?
    var setupContinuation: CheckedContinuation<Void, Error>?
    
    // MARK: - Initialization
    
    nonisolated override init() {
        super.init()
    }
    
    // MARK: - Public Send Methods
    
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
    
    // Pre-configured JSON encoder for minimal overhead
    private static let jsonEncoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        return encoder
    }()
    
    // MARK: - Internal Helper Methods
    
    func sendJSON<T: Encodable>(_ message: T) async throws {
        let data = try Self.jsonEncoder.encode(message)
        
        guard let jsonString = String(data: data, encoding: .utf8) else {
            throw GeminiError.encodingError
        }
        
        guard let webSocket = webSocket else {
            throw GeminiError.notConnected
        }
        
        try await webSocket.send(.string(jsonString))
    }
}
