//
//  GenieConfiguration.swift
//  Genie-iOS SDK
//
//  Configuration for the Genie SDK
//

import Foundation

/// Configuration options for the Genie SDK
public struct GenieConfiguration {

    // MARK: - Required

    /// Your Gemini API key
    public let apiKey: String

    // MARK: - Optional

    /// Display style for the SDK
    public let style: GenieStyle

    /// Presentation mode (sheet, fullscreen, etc.)
    public let presentationMode: GeniePresentationMode

    /// Theme colors
    public let theme: GenieTheme?

    /// Voice selection
    public let voice: String?

    /// Agent mode
    public let agentMode: GenieAgentMode

    /// Custom system prompt
    public let systemPrompt: String?

    /// Enable haptic feedback
    public let enableHaptics: Bool

    /// Initial message to display
    public let welcomeMessage: String?

    // MARK: - Initializer

    public init(
        apiKey: String,
        style: GenieStyle = .sheet,
        presentationMode: GeniePresentationMode = .sheet,
        theme: GenieTheme? = nil,
        voice: String? = nil,
        agentMode: GenieAgentMode = .search,
        systemPrompt: String? = nil,
        enableHaptics: Bool = true,
        welcomeMessage: String? = nil
    ) {
        self.apiKey = apiKey
        self.style = style
        self.presentationMode = presentationMode
        self.theme = theme
        self.voice = voice
        self.agentMode = agentMode
        self.systemPrompt = systemPrompt
        self.enableHaptics = enableHaptics
        self.welcomeMessage = welcomeMessage
    }
}

// MARK: - Supporting Types

/// Display style for the SDK
public enum GenieStyle {
    case sheet
    case fullscreen
    case bottomSheet
}

/// How to present the SDK
public enum GeniePresentationMode {
    case sheet
    case fullscreen
    case bottomSheet
}

/// Agent modes available
public enum GenieAgentMode: String {
    case search
    case customerService
    case coding

    var internalMode: AgentMode {
        switch self {
        case .search: return .search
        case .customerService: return .customerService
        case .coding: return .coding
        }
    }
}

/// Theme customization
public struct GenieTheme {
    public let primaryColor: Color
    public let secondaryColor: Color
    public let backgroundColor: Color
    public let textColor: Color

    public init(
        primaryColor: Color,
        secondaryColor: Color,
        backgroundColor: Color,
        textColor: Color
    ) {
        self.primaryColor = primaryColor
        self.secondaryColor = secondaryColor
        self.backgroundColor = backgroundColor
        self.textColor = textColor
    }

    /// Default ethereal theme
    public static let ethereal = GenieTheme(
        primaryColor: Color(red: 0.3, green: 0.5, blue: 1.0),
        secondaryColor: Color(red: 0.5, green: 0.3, blue: 1.0),
        backgroundColor: Color(red: 0.05, green: 0.05, blue: 0.15),
        textColor: .white
    )
}

// MARK: - Color Helper

#if canImport(SwiftUI)
import SwiftUI

public extension Color {
    init(red: Double, green: Double, blue: Double) {
        self.init(red: red, green: green, blue: blue, opacity: 1.0)
    }
}
#endif
