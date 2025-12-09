//
//  GeminiLiveService+Handling.swift
//  Genie
//
//  Created by John Bean on 12/5/25.
//

import Foundation
import Combine

extension GeminiLiveService {
    
    // MARK: - Message Handling
    
    func startReceiving() {
        guard !isReceiving else { return }
        isReceiving = true
        
        Task { [weak self] in
            await self?.receiveLoop()
        }
    }
    
    func receiveLoop() async {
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
    
    func handleMessage(_ message: URLSessionWebSocketTask.Message) async {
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
    
    func parseServerMessage(_ jsonString: String) async {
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
    
    func handleToolCall(_ toolCall: ServerMessage.ToolCall) async {
        guard searchProvider == "xai" || searchProvider == "auto" else {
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
