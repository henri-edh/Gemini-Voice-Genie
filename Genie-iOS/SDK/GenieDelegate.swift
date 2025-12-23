//
//  GenieDelegate.swift
//  Genie-iOS SDK
//
//  Delegate protocol for SDK callbacks
//

import Foundation

/// Delegate protocol for receiving events from the Genie SDK
public protocol GenieDelegate: AnyObject {

    /// Called when the SDK is dismissed
    func genieDidDismiss()

    /// Called when an error occurs
    /// - Parameter error: The error that occurred
    func genieDidEncounterError(_ error: Error)

    /// Called when the user sends a message
    /// - Parameter message: The message text
    func genieDidSendMessage(_ message: String)

    /// Called when the AI responds
    /// - Parameter response: The AI's response
    func genieDidReceiveResponse(_ response: String)
}

// MARK: - Optional Methods

public extension GenieDelegate {

    func genieDidDismiss() {
        // Optional implementation
    }

    func genieDidEncounterError(_ error: Error) {
        // Optional implementation
    }

    func genieDidSendMessage(_ message: String) {
        // Optional implementation
    }

    func genieDidReceiveResponse(_ response: String) {
        // Optional implementation
    }
}

// MARK: - SDK Errors

public enum GenieError: LocalizedError {
    case missingAPIKey
    case invalidConfiguration
    case connectionFailed(String)
    case microphoneDenied
    case initializationFailed

    public var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "API key is required. Please provide your Gemini API key."
        case .invalidConfiguration:
            return "Invalid SDK configuration."
        case .connectionFailed(let message):
            return "Connection failed: \(message)"
        case .microphoneDenied:
            return "Microphone permission was denied."
        case .initializationFailed:
            return "Failed to initialize the Genie SDK."
        }
    }
}
