//
//  MediaSharing.swift
//  Genie
//
//  Platform-agnostic protocol for media sharing (screen capture, photo picker, etc.)
//

import Foundation
import Combine

#if os(iOS)
import UIKit
#endif

/// Types of media that can be shared with the AI
enum MediaType {
    case image(Data)
    case pdf
    case document
}

/// Protocol for media sharing across platforms (macOS, iOS)
@MainActor
protocol MediaSharing: ObservableObject {

    // MARK: - Published Properties

    /// Whether media is currently being shared
    var isSharing: Bool { get }

    /// Any error that occurred during sharing
    var error: String? { get }

    // MARK: - Callbacks

    /// Called when media data is captured/selected
    var onMediaCaptured: ((Data, MediaType) -> Void)? { get set }

    // MARK: - Platform-Specific Methods

    // macOS: ScreenCaptureKit implementation
    #if os(macOS)
    /// Get available displays for screen sharing (macOS only)
    func getAvailableDisplays() async throws -> [Display]

    /// Get a preview image for a display (macOS only)
    func getDisplayPreview(for display: Display) async -> Image?

    /// Start sharing a specific display (macOS only)
    func startSharing(display: Display?) async
    #endif

    // iOS: Photo picker implementation
    #if os(iOS)
    /// Present the photo picker for image selection (iOS only)
    func presentPhotoPicker(from viewController: UIViewController) async

    /// Present the document picker for PDF/document selection (iOS only)
    func presentDocumentPicker(from viewController: UIViewController) async
    #endif

    /// Stop sharing/capture
    func stopSharing() async
}

#if os(macOS)
import AppKit
import ScreenCaptureKit

// Type alias for macOS display
typealias Display = SCDisplay
#endif
