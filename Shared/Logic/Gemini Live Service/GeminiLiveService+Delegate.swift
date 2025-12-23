//
//  GeminiLiveService+Delegate.swift
//  Genie
//
//  Created by John Bean on 12/5/25.
//

import Foundation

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
