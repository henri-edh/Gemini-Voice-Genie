//
//  AudioManaging.swift
//  Genie
//
//  Platform-agnostic protocol for audio capture and playback
//

import Foundation
import Combine

/// Protocol for audio management across platforms (macOS, iOS)
@MainActor
protocol AudioManaging: ObservableObject {

    // MARK: - Published Properties

    /// Current input audio level (0.0 to 1.0)
    var inputLevel: Float { get }

    /// Current output audio level (0.0 to 1.0)
    var outputLevel: Float { get }

    /// Whether the microphone is currently capturing
    var isCapturing: Bool { get }

    /// Whether audio is currently playing
    var isPlaying: Bool { get }

    /// Whether the microphone is muted
    var isMuted: Bool { get set }

    // MARK: - Callbacks

    /// Called when audio data is captured from the microphone
    var onAudioCaptured: ((Data) -> Void)? { get set }

    // MARK: - Audio Capture

    /// Start capturing audio from the microphone
    func startCapture() async throws

    /// Stop capturing audio
    func stopCapture()

    // MARK: - Audio Playback

    /// Queue audio data for playback
    /// - Parameter audioData: Raw PCM audio data (format varies by platform)
    func queueAudio(_ audioData: Data)

    /// Clear the audio playback queue and stop playing
    func clearPlaybackQueue()

    /// Stop audio playback completely
    func stopPlayback()
}

/// Common audio errors across platforms
enum AudioError: LocalizedError {
    case permissionDenied
    case engineCreationFailed
    case inputNodeUnavailable
    case formatCreationFailed
    case converterCreationFailed
    case bufferCreationFailed

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Microphone permission was denied"
        case .engineCreationFailed:
            return "Failed to create audio engine"
        case .inputNodeUnavailable:
            return "Audio input is unavailable"
        case .formatCreationFailed:
            return "Failed to create audio format"
        case .converterCreationFailed:
            return "Failed to create audio converter"
        case .bufferCreationFailed:
            return "Failed to create audio buffer"
        }
    }
}
