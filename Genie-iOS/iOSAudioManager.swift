//
//  iOSAudioManager.swift
//  Genie
//
//  iOS-specific audio manager for voice chat
//

import Foundation
import AVFoundation
import Combine

/// iOS-specific implementation of audio capture and playback
@MainActor
final class iOSAudioManager: ObservableObject, AudioManaging {

    // MARK: - Published Properties

    @Published private(set) var inputLevel: Float = 0
    @Published private(set) var outputLevel: Float = 0
    @Published private(set) var isCapturing = false
    @Published private(set) var isPlaying = false

    @Published var isMuted = false {
        didSet {
            stateLock.lock()
            _isMutedAtomic = isMuted
            stateLock.unlock()
        }
    }

    // MARK: - Callbacks

    var onAudioCaptured: ((Data) -> Void)?

    // MARK: - Private Properties

    private var captureEngine: AVAudioEngine?
    private var playbackEngine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?

    // Audio format constants for Gemini API
    private let inputSampleRate: Double = 16000  // Gemini expects 16kHz input
    private let outputSampleRate: Double = 24000 // Gemini outputs 24kHz
    private let bytesPerSample = 2 // 16-bit PCM

    // Audio buffers for playback
    private var audioBufferQueue: [Data] = []
    private let bufferLock = NSLock()

    // Thread-safe state
    private let stateLock = NSLock()
    private var _isMutedAtomic = false

    // Audio accumulator for batching sends
    private var audioAccumulator = Data()
    private let minSendSize = 3200 // ~100ms of 16kHz 16-bit mono audio

    // Level metering
    private var levelUpdateTimer: Timer?

    // MARK: - Initialization

    init() {}

    // MARK: - Audio Capture

    func startCapture() async throws {
        guard !isCapturing else { return }

        // Request microphone permission
        let permission = await requestMicrophonePermission()
        guard permission else {
            throw AudioError.permissionDenied
        }

        // Configure audio session for voice chat
        try configureAudioSession()

        // Create separate engines for capture and playback
        captureEngine = AVAudioEngine()
        playbackEngine = AVAudioEngine()

        guard let captureEngine = captureEngine,
              let playbackEngine = playbackEngine else {
            throw AudioError.engineCreationFailed
        }

        // Setup playback FIRST
        try setupPlayback(engine: playbackEngine)

        // Setup capture
        try setupCapture(engine: captureEngine)

        isCapturing = true
        startLevelMetering()
    }

    func stopCapture() {
        guard isCapturing else { return }
        captureEngine?.inputNode.removeTap(onBus: 0)
        captureEngine?.stop()
        captureEngine = nil
        isCapturing = false
        inputLevel = 0
        audioAccumulator.removeAll()
        stopLevelMetering()
    }

    // MARK: - Audio Playback

    func queueAudio(_ audioData: Data) {
        guard audioData.count > 0 && audioData.count % bytesPerSample == 0 else {
            print("Invalid audio data size: \(audioData.count)")
            return
        }

        guard let buffer = createPCMBuffer(from: audioData) else {
            print("Failed to create PCM buffer from \(audioData.count) bytes")
            return
        }

        if playerNode?.isPlaying != true {
            playerNode?.play()
            isPlaying = true
        }

        playerNode?.scheduleBuffer(buffer, completionHandler: nil)
    }

    func clearPlaybackQueue() {
        playerNode?.stop()
        isPlaying = false
        outputLevel = 0
    }

    func stopPlayback() {
        clearPlaybackQueue()
        playbackEngine?.mainMixerNode.removeTap(onBus: 0)
        playbackEngine?.stop()
        playbackEngine = nil
        playerNode = nil
    }

    // MARK: - Private Methods

    private func configureAudioSession() throws {
        let session = AVAudioSession.sharedInstance()

        // Configure for voice chat with optimal settings for iOS
        try session.setCategory(
            .playAndRecord,
            mode: .voiceChat,
            options: [.allowBluetooth, .allowBluetoothA2DP, .mixWithOthers]
        )

        // Set preferred sample rate (will use hardware rate if available)
        try session.setPreferredSampleRate(inputSampleRate)

        // Set preferred I/O buffer duration
        try session.setPreferredIOBufferDuration(0.005) // 5ms

        // Activate the session
        try session.setActive(true)
    }

    private func setupPlayback(engine: AVAudioEngine) throws {
        playerNode = AVAudioPlayerNode()
        guard let playerNode = playerNode else {
            throw AudioError.engineCreationFailed
        }

        engine.attach(playerNode)

        // Create output format (24kHz for Gemini output)
        guard let outputFormat = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: outputSampleRate,
            channels: 1,
            interleaved: false
        ) else {
            throw AudioError.formatCreationFailed
        }

        let hardwareOutputFormat = engine.outputNode.outputFormat(forBus: 0)

        // Connect player to mixer with our 24kHz format
        engine.connect(playerNode, to: engine.mainMixerNode, format: outputFormat)
        engine.connect(engine.mainMixerNode, to: engine.outputNode, format: hardwareOutputFormat)

        // Install tap on mixer for level metering
        let tapFormat = engine.mainMixerNode.outputFormat(forBus: 0)
        engine.mainMixerNode.installTap(onBus: 0, bufferSize: 1024, format: tapFormat) { [weak self] buffer, _ in
            guard let self = self else { return }
            let level = self.calculateLevel(buffer: buffer)
            DispatchQueue.main.async {
                self.outputLevel = level
            }
        }

        try engine.start()
    }

    private func setupCapture(engine: AVAudioEngine) throws {
        let inputNode = engine.inputNode
        let hardwareFormat = inputNode.inputFormat(forBus: 0)

        guard hardwareFormat.sampleRate > 0, hardwareFormat.channelCount > 0 else {
            throw AudioError.inputNodeUnavailable
        }

        // Create target format (16kHz mono for Gemini input)
        guard let targetFormat = AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: inputSampleRate,
            channels: 1,
            interleaved: true
        ) else {
            throw AudioError.formatCreationFailed
        }

        // Create audio converter
        guard let converter = AVAudioConverter(from: hardwareFormat, to: targetFormat) else {
            throw AudioError.converterCreationFailed
        }

        // Calculate buffer size for ~50ms of audio
        let bufferSize = AVAudioFrameCount(hardwareFormat.sampleRate * 0.05)

        inputNode.installTap(onBus: 0, bufferSize: bufferSize, format: hardwareFormat) { [weak self] buffer, _ in
            guard let self = self else { return }

            let muted = DispatchQueue.main.sync { self.isMuted }
            if muted { return }

            guard let convertedData = self.convertBufferSync(buffer, using: converter, to: targetFormat) else {
                return
            }

            let level = self.calculateLevel(buffer: buffer)

            DispatchQueue.main.async {
                self.inputLevel = level
                self.accumulateAndSend(convertedData)
            }
        }

        try engine.start()
    }

    private func requestMicrophonePermission() async -> Bool {
        return await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    private func accumulateAndSend(_ data: Data) {
        audioAccumulator.append(data)

        if audioAccumulator.count >= minSendSize {
            let dataToSend = audioAccumulator
            audioAccumulator.removeAll(keepingCapacity: true)
            onAudioCaptured?(dataToSend)
        }
    }

    private nonisolated func convertBufferSync(
        _ buffer: AVAudioPCMBuffer,
        using converter: AVAudioConverter,
        to targetFormat: AVAudioFormat
    ) -> Data? {
        let ratio = targetFormat.sampleRate / buffer.format.sampleRate
        let outputFrameCapacity = max(1, AVAudioFrameCount(Double(buffer.frameLength) * ratio))

        guard let outputBuffer = AVAudioPCMBuffer(
            pcmFormat: targetFormat,
            frameCapacity: outputFrameCapacity
        ) else {
            return nil
        }

        var error: NSError?
        var inputConsumed = false

        let status = converter.convert(to: outputBuffer, error: &error) { _, outStatus in
            if inputConsumed {
                outStatus.pointee = .noDataNow
                return nil
            }
            inputConsumed = true
            outStatus.pointee = .haveData
            return buffer
        }

        guard status != .error, error == nil, outputBuffer.frameLength > 0 else {
            return nil
        }

        guard let int16Data = outputBuffer.int16ChannelData else {
            return nil
        }

        let frameLength = Int(outputBuffer.frameLength)
        return Data(bytes: int16Data[0], count: frameLength * bytesPerSample)
    }

    private nonisolated func calculateLevel(buffer: AVAudioPCMBuffer) -> Float {
        guard let channelData = buffer.floatChannelData, buffer.frameLength > 0 else {
            return 0
        }

        let channelDataValue = channelData.pointee
        var sum: Float = 0
        let stride = buffer.stride
        let frameLength = Int(buffer.frameLength)

        guard frameLength > 0 else { return 0 }

        for i in Swift.stride(from: 0, to: frameLength, by: stride) {
            let sample = channelDataValue[i]
            sum += sample * sample
        }

        let rms = sqrt(sum / Float(frameLength / stride))
        let avgPower = 20 * log10(max(rms, 0.0001))

        return max(0, min(1, (avgPower + 50) / 50))
    }

    private nonisolated func createPCMBuffer(from data: Data) -> AVAudioPCMBuffer? {
        guard data.count >= bytesPerSample, data.count % bytesPerSample == 0 else {
            return nil
        }

        let frameCount = data.count / bytesPerSample

        guard let format = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: outputSampleRate,
            channels: 1,
            interleaved: false
        ) else {
            return nil
        }

        guard let buffer = AVAudioPCMBuffer(
            pcmFormat: format,
            frameCapacity: AVAudioFrameCount(frameCount)
        ) else {
            return nil
        }

        buffer.frameLength = AVAudioFrameCount(frameCount)

        guard let floatChannelData = buffer.floatChannelData else {
            return nil
        }

        let floatData = floatChannelData[0]

        data.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
            guard let baseAddress = bytes.baseAddress else { return }
            let int16Pointer = baseAddress.assumingMemoryBound(to: Int16.self)

            for i in 0..<frameCount {
                let int16Value = Int16(littleEndian: int16Pointer[i])
                floatData[i] = Float(int16Value) / 32768.0
            }
        }

        return buffer
    }

    private func startLevelMetering() {
        levelUpdateTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                if self.inputLevel > 0.01 {
                    self.inputLevel = max(0, self.inputLevel * 0.8)
                } else {
                    self.inputLevel = 0
                }
            }
        }
    }

    private func stopLevelMetering() {
        levelUpdateTimer?.invalidate()
        levelUpdateTimer = nil
    }
}
