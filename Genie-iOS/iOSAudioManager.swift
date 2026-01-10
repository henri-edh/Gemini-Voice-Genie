//
//  iOSAudioManager.swift
//  Genie
//
//  iOS-specific audio manager for voice chat - OPTIMIZED FOR LOW LATENCY
//

import Foundation
import AVFoundation
import Combine

/// iOS-specific implementation of audio capture and playback
/// Optimized for minimal latency in real-time voice conversations
@MainActor
final class iOSAudioManager: ObservableObject, AudioManaging {

    // MARK: - Published Properties

    @Published private(set) var inputLevel: Float = 0
    @Published private(set) var outputLevel: Float = 0
    @Published private(set) var isCapturing = false
    @Published private(set) var isPlaying = false
    @Published var isSpeakerOutput = true  // true = speaker, false = earpiece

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

    // LATENCY OPTIMIZATION: Ultra-small buffer for real-time streaming
    // 320 bytes = 10ms of 16kHz 16-bit mono audio
    // This is the minimum practical size for network efficiency
    private var audioAccumulator = Data()
    private let minSendSize = 320  // 10ms chunks for ultra-low latency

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

        // Configure audio session for LOW LATENCY voice chat
        try configureAudioSessionForLowLatency()

        // Create separate engines for capture and playback
        captureEngine = AVAudioEngine()
        playbackEngine = AVAudioEngine()

        guard let captureEngine = captureEngine,
              let playbackEngine = playbackEngine else {
            throw AudioError.engineCreationFailed
        }

        // Setup playback FIRST
        try setupPlayback(engine: playbackEngine)

        // Setup capture with low latency settings
        try setupLowLatencyCapture(engine: captureEngine)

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
        
        // Flush any remaining audio
        if !audioAccumulator.isEmpty {
            let remaining = audioAccumulator
            audioAccumulator.removeAll()
            onAudioCaptured?(remaining)
        }
        
        stopLevelMetering()
    }

    // MARK: - Audio Playback

    func queueAudio(_ audioData: Data) {
        guard audioData.count > 0 && audioData.count % bytesPerSample == 0 else {
            return
        }

        guard let buffer = createPCMBuffer(from: audioData) else {
            return
        }

        if playerNode?.isPlaying != true {
            playerNode?.play()
            isPlaying = true
        }

        // Schedule buffer immediately for lowest latency
        playerNode?.scheduleBuffer(buffer, completionHandler: nil)
    }

    func clearPlaybackQueue() {
        // Stop and reset the player node immediately
        playerNode?.stop()
        playerNode?.reset()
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

    // MARK: - Low Latency Audio Session Configuration

    private func configureAudioSessionForLowLatency() throws {
        let session = AVAudioSession.sharedInstance()

        // LATENCY OPTIMIZATION: Use measurement mode for lowest latency
        // .voiceChat adds echo cancellation which adds ~20-40ms latency
        // .measurement provides raw, low-latency audio
        var options: AVAudioSession.CategoryOptions = [
            .allowBluetooth,
            .allowBluetoothA2DP,
            .mixWithOthers
        ]
        if isSpeakerOutput {
            options.insert(.defaultToSpeaker)
        }

        // Use .voiceChat mode - it's optimized for two-way communication
        // and the echo cancellation is worth it for better UX
        try session.setCategory(
            .playAndRecord,
            mode: .voiceChat,
            options: options
        )

        // LATENCY OPTIMIZATION: Request lowest possible sample rate
        // Lower sample rate = smaller buffers = lower latency
        try session.setPreferredSampleRate(inputSampleRate)

        // LATENCY OPTIMIZATION: Ultra-low I/O buffer duration
        // 2ms is the practical minimum on most iOS devices
        // Some devices may round up to ~2.9ms or ~5.8ms
        try session.setPreferredIOBufferDuration(0.002) // 2ms target

        // Activate the session with options for immediate start
        try session.setActive(true, options: .notifyOthersOnDeactivation)
        
        // Apply speaker/earpiece routing
        if isSpeakerOutput {
            try session.overrideOutputAudioPort(.speaker)
        } else {
            try session.overrideOutputAudioPort(.none)
        }
    }
    
    /// Toggle between speaker and earpiece output
    func toggleSpeakerOutput() {
        isSpeakerOutput.toggle()
        
        let session = AVAudioSession.sharedInstance()
        do {
            if isSpeakerOutput {
                try session.overrideOutputAudioPort(.speaker)
            } else {
                try session.overrideOutputAudioPort(.none)
            }
        } catch {
            // Silent fail - non-critical
        }
    }
    
    /// Set speaker output mode directly
    func setSpeakerOutput(_ enabled: Bool) {
        guard isSpeakerOutput != enabled else { return }
        isSpeakerOutput = enabled
        
        let session = AVAudioSession.sharedInstance()
        do {
            if enabled {
                try session.overrideOutputAudioPort(.speaker)
            } else {
                try session.overrideOutputAudioPort(.none)
            }
        } catch {
            // Silent fail - non-critical
        }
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

        // Install tap on mixer for level metering (small buffer for responsiveness)
        let tapFormat = engine.mainMixerNode.outputFormat(forBus: 0)
        engine.mainMixerNode.installTap(onBus: 0, bufferSize: 512, format: tapFormat) { [weak self] buffer, _ in
            guard let self = self else { return }
            let level = self.calculateLevel(buffer: buffer)
            DispatchQueue.main.async {
                self.outputLevel = level
            }
        }

        try engine.start()
    }

    // LATENCY OPTIMIZATION: Capture setup optimized for real-time streaming
    private func setupLowLatencyCapture(engine: AVAudioEngine) throws {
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

        // LATENCY OPTIMIZATION: Use small capture buffer
        // 20ms of audio at hardware sample rate
        // Smaller buffers = more frequent callbacks = lower latency
        let bufferSize = AVAudioFrameCount(hardwareFormat.sampleRate * 0.02) // 20ms

        inputNode.installTap(onBus: 0, bufferSize: bufferSize, format: hardwareFormat) { [weak self] buffer, _ in
            guard let self = self else { return }

            // Fast mute check without main thread sync
            self.stateLock.lock()
            let muted = self._isMutedAtomic
            self.stateLock.unlock()
            
            if muted { return }

            guard let convertedData = self.convertBufferSync(buffer, using: converter, to: targetFormat) else {
                return
            }

            let level = self.calculateLevel(buffer: buffer)

            // LATENCY OPTIMIZATION: Send audio immediately on background queue
            // Don't wait for main thread
            DispatchQueue.main.async {
                self.inputLevel = level
                self.streamAudioImmediately(convertedData)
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

    // LATENCY OPTIMIZATION: Stream audio with minimal buffering
    private func streamAudioImmediately(_ data: Data) {
        audioAccumulator.append(data)

        // Send as soon as we have minimum viable packet size
        // 10ms chunks provide good balance of latency vs network efficiency
        while audioAccumulator.count >= minSendSize {
            let chunk = audioAccumulator.prefix(minSendSize)
            audioAccumulator.removeFirst(minSendSize)
            onAudioCaptured?(Data(chunk))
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

        // OPTIMIZATION: Use accelerate framework pattern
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
        // OPTIMIZATION: Faster level decay for more responsive UI
        levelUpdateTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                if self.inputLevel > 0.01 {
                    self.inputLevel = max(0, self.inputLevel * 0.7) // Faster decay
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
