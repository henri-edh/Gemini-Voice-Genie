//
//  GeminiModels.swift
//  Genie
//
//  Created by John Bean on 12/5/25.
//

import Foundation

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
            let startOfSpeechSensitivity: String?  // "START_SENSITIVITY_HIGH" or "START_SENSITIVITY_LOW"
            let endOfSpeechSensitivity: String?    // "END_SENSITIVITY_HIGH" or "END_SENSITIVITY_LOW"
            let prefixPaddingMs: Int?              // Padding before speech (default 300ms)
            let silenceDurationMs: Int?            // Silence to end turn (default 1000ms) - KEY FOR RESPONSE TIME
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
