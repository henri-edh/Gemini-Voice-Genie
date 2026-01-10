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
            
            let args = functionCall.args ?? [:]
            print("Handling tool call: \(name) with args: \(args)")
            
            // Mark search as started for conversation experience
            await MainActor.run {
                self.isSearching = true
                self.currentSearchType = name
                self.searchStartTime = Date()
            }
            self.onSearchStarted?(name)
            
            do {
                let resultText: String
                var citations: [ToolResponseMessage.ToolResponse.FunctionResponse.Response.Citation]? = nil
                
                switch name {
                        // Search tools
                    case "web_search":
                        guard let query = args["query"] else {
                            throw ToolCallError.missingArgument("query")
                        }
                        let result = try await xaiService.performWebSearch(
                            query: query,
                            apiKey: xaiApiKey
                        )
                        resultText = result.content
                        citations = result.citations.map { citation in
                            ToolResponseMessage.ToolResponse.FunctionResponse.Response.Citation(
                                url: citation.url,
                                title: citation.title
                            )
                        }
                        
                    case "x_search":
                        guard let query = args["query"] else {
                            throw ToolCallError.missingArgument("query")
                        }
                        let result = try await xaiService.performXSearch(
                            query: query,
                            apiKey: xaiApiKey
                        )
                        resultText = result.content
                        citations = result.citations.map { citation in
                            ToolResponseMessage.ToolResponse.FunctionResponse.Response.Citation(
                                url: citation.url,
                                title: citation.title
                            )
                        }
                        
                        // Customer Service tools
                    case "lookup_customer":
                        guard let query = args["query"] else {
                            throw ToolCallError.missingArgument("query")
                        }
                        resultText = await handleLookupCustomer(query: query)
                        
                    case "update_customer":
                        guard let customerId = args["customer_id"] else {
                            throw ToolCallError.missingArgument("customer_id")
                        }
                        guard let field = args["field"] else {
                            throw ToolCallError.missingArgument("field")
                        }
                        guard let value = args["value"] else {
                            throw ToolCallError.missingArgument("value")
                        }
                        resultText = await handleUpdateCustomer(customerId: customerId, field: field, value: value)
                        
                    case "search_images":
                        guard let query = args["query"] else {
                            throw ToolCallError.missingArgument("query")
                        }
                        resultText = await handleSearchImages(query: query)
                        
                    case "display_image":
                        guard let url = args["url"] else {
                            throw ToolCallError.missingArgument("url")
                        }
                        let title = args["title"]
                        resultText = await handleDisplayImage(url: url, title: title)

                    // Coding tools
                    case "update_html":
                        guard let html = args["html"] else {
                            throw ToolCallError.missingArgument("html")
                        }
                        resultText = await handleUpdateHTML(html: html)
                        
                    default:
                        print("Unknown function: \(name)")
                        continue
                }
                
                // Determine scheduling for non-blocking calls
                let scheduling = xaiNonBlocking ? xaiResponseScheduling : nil
                
                // Send the result back to Gemini
                try await sendToolResponse(
                    functionCallId: id,
                    functionName: name,
                    result: resultText,
                    citations: citations,
                    scheduling: scheduling
                )
                
                print("Tool response sent successfully for \(name)")
                
                // Mark search as completed
                await MainActor.run {
                    self.isSearching = false
                    self.currentSearchType = ""
                    self.searchStartTime = nil
                }
                self.onSearchCompleted?(name)
                
            } catch {
                print("Error handling tool call \(name): \(error.localizedDescription)")
                
                // Send error response
                let scheduling = xaiNonBlocking ? xaiResponseScheduling : nil
                try? await sendToolResponse(
                    functionCallId: id,
                    functionName: name,
                    result: "Error: \(error.localizedDescription)",
                    scheduling: scheduling
                )
                
                // Mark search as completed even on error
                await MainActor.run {
                    self.isSearching = false
                    self.currentSearchType = ""
                    self.searchStartTime = nil
                }
                self.onSearchCompleted?(name)
            }
        }
    }
    
    // MARK: - Customer Service Tool Handlers
    
    private func handleLookupCustomer(query: String) async -> String {
        guard let manager = customerDataManager else {
            return "Error: Customer data manager not available"
        }
        
        if let customer = manager.lookupCustomer(query: query) {
            return manager.formatCustomerInfo(customer)
        } else {
            return "No customer found matching '\(query)'. Available test customers: Mike Thompson (FS-001), Sarah Chen (FS-002), David Park (FS-003), Jennifer Williams (FS-004)"
        }
    }
    
    private func handleUpdateCustomer(customerId: String, field: String, value: String) async -> String {
        guard let manager = customerDataManager else {
            return "Error: Customer data manager not available"
        }
        
        if manager.updateCustomer(customerId: customerId, field: field, value: value) {
            return "Successfully updated \(field) to '\(value)' for customer \(customerId)"
        } else {
            return "Failed to update customer. Please check the customer ID and field name."
        }
    }
    
    private func handleSearchImages(query: String) async -> String {
        // For demo purposes, return mock FlightScope product image URLs
        let mockImages = [
            ("https://flightscope.com/wp-content/uploads/2024/01/mevo-plus-2024.png", "Mevo+ Launch Monitor 2024"),
            ("https://flightscope.com/wp-content/uploads/2023/06/x3-launch-monitor.png", "X3 Launch Monitor"),
            ("https://flightscope.com/wp-content/uploads/2023/09/xi-tour-system.png", "Xi Tour System"),
            ("https://flightscope.com/wp-content/uploads/2022/04/mevo-portable.png", "Mevo Portable Launch Monitor"),
            ("https://flightscope.com/wp-content/uploads/2023/11/flightscope-app.png", "FlightScope Golf App")
        ]
        
        var result = "Found FlightScope images for '\(query)':\n"
        for (index, (url, title)) in mockImages.prefix(3).enumerated() {
            result += "\(index + 1). \(title)\n   URL: \(url)\n"
        }
        result += "\nUse the display_image tool to show any of these images to the customer."
        
        return result
    }
    
    private func handleDisplayImage(url: String, title: String?) async -> String {
        guard let manager = customerDataManager else {
            return "Error: Customer data manager not available"
        }
        
        manager.displayImage(url: url, title: title)
        return "Image displayed successfully" + (title != nil ? ": \(title!)" : "")
    }

    // MARK: - Coding Tool Handlers

    private func handleUpdateHTML(html: String) async -> String {
        guard let manager = htmlContentManager else {
            return "Error: HTML content manager not available"
        }

        manager.updateHTML(html)
        return "HTML preview updated successfully. The user can now see the changes in the preview window."
    }
}

// MARK: - Tool Call Error

enum ToolCallError: LocalizedError {
    case missingArgument(String)
    
    var errorDescription: String? {
        switch self {
            case .missingArgument(let arg):
                return "Missing required argument: \(arg)"
        }
    }
}
