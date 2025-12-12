//
//  AudioManager.swift
//  Genie
//
//  Created by John Bean on 12/5/25.
//

import Foundation
import AVFoundation
import Combine
import CoreAudio
import AudioToolbox

/// Manages audio capture from the microphone and playback of AI responses
@MainActor
final class AudioManager: ObservableObject {
    
    // MARK: - Published Properties
    
    /// Current input audio level (0.0 to 1.0)
    @Published private(set) var inputLevel: Float = 0
    
    /// Current output audio level (0.0 to 1.0)
    @Published private(set) var outputLevel: Float = 0
    
    /// Whether the microphone is currently capturing
    @Published private(set) var isCapturing = false
    
    /// Whether audio is currently playing
    @Published private(set) var isPlaying = false
    
    /// Whether the microphone is muted
    @Published var isMuted = false {
        didSet {
            stateLock.lock()
            _isMutedAtomic = isMuted
            stateLock.unlock()
        }
    }
    
    // MARK: - Callbacks
    
    /// Called when audio data is captured from the microphone
    var onAudioCaptured: ((Data) -> Void)?
    
    // MARK: - Private Properties
    
    private var captureEngine: AVAudioEngine?
    private var playbackEngine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    
    // Audio format constants
    private let inputSampleRate: Double = 16000  // Gemini expects 16kHz input
    private let outputSampleRate: Double = 24000 // Gemini outputs 24kHz
    private let bytesPerSample = 2 // 16-bit PCM
    
    // Audio buffers for playback
    private var audioBufferQueue: [Data] = []
    private var isSchedulingBuffers = false
    private let bufferLock = NSLock()
    
    // Thread-safe state
    private let stateLock = NSLock()
    private var _isMutedAtomic = false
    
    // Audio accumulator for batching sends
    private var audioAccumulator = Data()
    private let minSendSize = 3200 // ~100ms of 16kHz 16-bit mono audio (16000 * 0.1 * 2)
    
    // Level metering
    private var levelUpdateTimer: Timer?
    
    // MARK: - Initialization
    
    init() {}
    
    // MARK: - Audio Capture
    
    /// Start capturing audio from the microphone
    func startCapture() async throws {
        guard !isCapturing else { return }
        
        // Request microphone permission
        let permission = await requestMicrophonePermission()
        guard permission else {
            throw AudioError.permissionDenied
        }
        
        // Create separate engines for capture and playback to avoid conflicts
        captureEngine = AVAudioEngine()
        playbackEngine = AVAudioEngine()
        
        guard let captureEngine = captureEngine,
              let playbackEngine = playbackEngine else {
            throw AudioError.engineCreationFailed
        }
        
        // Setup playback FIRST
        playerNode = AVAudioPlayerNode()
        if let playerNode = playerNode {
            playbackEngine.attach(playerNode)
            
            // Configure output device if selected
            if let selectedOutputID = UserDefaults.standard.string(forKey: "selected_audio_output"),
               selectedOutputID != "default",
               !selectedOutputID.isEmpty {
                try? setOutputDevice(uniqueID: selectedOutputID, on: playbackEngine)
            }
            
            // Create output format (24kHz for Gemini output)
            guard let outputFormat = AVAudioFormat(
                commonFormat: .pcmFormatFloat32,
                sampleRate: outputSampleRate,
                channels: 1,
                interleaved: false
            ) else {
                throw AudioError.formatCreationFailed
            }
            
            // Get the output node's format (hardware format)
            let hardwareOutputFormat = playbackEngine.outputNode.outputFormat(forBus: 0)
            print("Hardware output format: \(hardwareOutputFormat.sampleRate)Hz, \(hardwareOutputFormat.channelCount) channels")
            
            // Connect player to mixer with our 24kHz format
            playbackEngine.connect(playerNode, to: playbackEngine.mainMixerNode, format: outputFormat)
            
            // Connect mixer to output node with hardware format (engine will handle conversion)
            playbackEngine.connect(playbackEngine.mainMixerNode, to: playbackEngine.outputNode, format: hardwareOutputFormat)
            
            // Install tap on mixer for level metering
            let tapFormat = playbackEngine.mainMixerNode.outputFormat(forBus: 0)
            playbackEngine.mainMixerNode.installTap(onBus: 0, bufferSize: 1024, format: tapFormat) { [weak self] buffer, _ in
                guard let self = self else { return }
                let level = self.calculateLevel(buffer: buffer)
                DispatchQueue.main.async {
                    self.outputLevel = level
                }
            }
            
            do {
                try playbackEngine.start()
                print("Playback engine started successfully")
            } catch {
                print("Playback engine failed to start: \(error)")
                throw AudioError.engineCreationFailed
            }
        }
        
        // Setup capture
        let inputNode = captureEngine.inputNode
        
        // Configure input device if selected
        if let selectedInputID = UserDefaults.standard.string(forKey: "selected_audio_input"),
           selectedInputID != "default",
           !selectedInputID.isEmpty {
            try? setInputDevice(uniqueID: selectedInputID, on: inputNode)
        }
        
        let hardwareFormat = inputNode.inputFormat(forBus: 0)
        
        // Validate hardware format
        guard hardwareFormat.sampleRate > 0, hardwareFormat.channelCount > 0 else {
            print("Invalid hardware format: \(hardwareFormat)")
            throw AudioError.inputNodeUnavailable
        }
        
        print("Hardware format: \(hardwareFormat.sampleRate)Hz, \(hardwareFormat.channelCount) channels")
        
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
        
        // Calculate buffer size for ~50ms of audio at hardware rate
        let bufferSize = AVAudioFrameCount(hardwareFormat.sampleRate * 0.05)
        
        // Install tap on input node - process on audio thread, dispatch results
        inputNode.installTap(onBus: 0, bufferSize: bufferSize, format: hardwareFormat) { [weak self] buffer, _ in
            guard let self = self else { return }
            
            // Skip if muted (check atomically)
            let muted = DispatchQueue.main.sync { self.isMuted }
            if muted { return }
            
            // Convert buffer on audio thread
            guard let convertedData = self.convertBufferSync(buffer, using: converter, to: targetFormat) else {
                return
            }
            
            // Calculate level on audio thread
            let level = self.calculateLevel(buffer: buffer)
            
            // Dispatch to main thread for UI and callback
            DispatchQueue.main.async {
                self.inputLevel = level
                self.accumulateAndSend(convertedData)
            }
        }
        
        // Start the capture engine
        do {
            try captureEngine.start()
            isCapturing = true
            startLevelMetering()
        } catch {
            print("Failed to start capture engine: \(error)")
            throw AudioError.engineCreationFailed
        }
    }
    
    /// Stop capturing audio
    func stopCapture() {
        guard isCapturing else { return }
        captureEngine?.inputNode.removeTap(onBus: 0)
        captureEngine?.stop()
        captureEngine = nil
        isCapturing = false
        inputLevel = 0
        audioAccumulator.removeAll()
        stopLevelMetering()
        print("Audio capture stopped")
    }
    
    // MARK: - Audio Playback
    
    /// Queue audio data for playback
    /// - Parameter audioData: Raw PCM audio data (16-bit, little-endian, 24kHz)
    func queueAudio(_ audioData: Data) {
        // Ensure data size is valid (must be even number of bytes for Int16)
        guard audioData.count > 0 && audioData.count % bytesPerSample == 0 else {
            print("Invalid audio data size: \(audioData.count)")
            return
        }
        
        // Convert Data to AVAudioPCMBuffer
        guard let buffer = createPCMBuffer(from: audioData) else {
            print("Failed to create PCM buffer from \(audioData.count) bytes")
            return
        }
        
        // Ensure player is playing
        if playerNode?.isPlaying != true {
            playerNode?.play()
            isPlaying = true
        }
        
        // Schedule buffer immediately - player handles the queue
        playerNode?.scheduleBuffer(buffer, completionHandler: nil)
    }
    
    /// Clear the audio playback queue and stop playing
    func clearPlaybackQueue() {
        playerNode?.stop()
        isPlaying = false
        outputLevel = 0
    }
    
    /// Stop audio playback
    func stopPlayback() {
        clearPlaybackQueue()
        playbackEngine?.mainMixerNode.removeTap(onBus: 0)
        playbackEngine?.stop()
        playbackEngine = nil
        playerNode = nil
    }
    
    // MARK: - Private Methods
    
    private func requestMicrophonePermission() async -> Bool {
        return await withCheckedContinuation { continuation in
            AVCaptureDevice.requestAccess(for: .audio) { granted in
                continuation.resume(returning: granted)
            }
        }
    }
    
    /// Accumulate audio data and send when we have enough
    private func accumulateAndSend(_ data: Data) {
        audioAccumulator.append(data)
        
        // Send when we have accumulated enough data
        if audioAccumulator.count >= minSendSize {
            let dataToSend = audioAccumulator
            audioAccumulator.removeAll(keepingCapacity: true)
            onAudioCaptured?(dataToSend)
        }
    }
    
    /// Convert audio buffer synchronously (called from audio thread)
    private nonisolated func convertBufferSync(
        _ buffer: AVAudioPCMBuffer,
        using converter: AVAudioConverter,
        to targetFormat: AVAudioFormat
    ) -> Data? {
        // Calculate output frame capacity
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
        
        // Extract Int16 data
        guard let int16Data = outputBuffer.int16ChannelData else {
            return nil
        }
        
        let frameLength = Int(outputBuffer.frameLength)
        return Data(bytes: int16Data[0], count: frameLength * bytesPerSample)
    }
    
    /// Calculate audio level from buffer (called from audio thread)
    private nonisolated func calculateLevel(buffer: AVAudioPCMBuffer) -> Float {
        guard let channelData = buffer.floatChannelData, buffer.frameLength > 0 else {
            return 0
        }
        
        let channelDataValue = channelData.pointee
        var sum: Float = 0
        let stride = buffer.stride
        let frameLength = Int(buffer.frameLength)
        
        // Optimize: verify buffer size before iterating
        guard frameLength > 0 else { return 0 }
        
        for i in Swift.stride(from: 0, to: frameLength, by: stride) {
            let sample = channelDataValue[i]
            sum += sample * sample
        }
        
        let rms = sqrt(sum / Float(frameLength / stride))
        let avgPower = 20 * log10(max(rms, 0.0001))
        
        // Convert to 0-1 range (assuming -50dB to 0dB range)
        return max(0, min(1, (avgPower + 50) / 50))
    }
    
    private nonisolated func createPCMBuffer(from data: Data) -> AVAudioPCMBuffer? {
        // Ensure we have at least one sample
        guard data.count >= bytesPerSample, data.count % bytesPerSample == 0 else {
            return nil
        }
        
        // Calculate frame count (number of samples)
        let frameCount = data.count / bytesPerSample
        
        // Create format for 24kHz Float32 (the format AVAudioPlayerNode expects)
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
        
        // Convert little-endian Int16 PCM to Float32
        let floatData = floatChannelData[0]
        
        // Read Int16 values directly (Data handles little-endian conversion)
        data.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
            guard let baseAddress = bytes.baseAddress else { return }
            let int16Pointer = baseAddress.assumingMemoryBound(to: Int16.self)
            
            for i in 0..<frameCount {
                // Read little-endian Int16 and convert to Float32 in [-1.0, 1.0]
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
                // Decay levels when not actively updated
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
    
    private func getAudioDeviceID(from uniqueID: String) -> AudioDeviceID? {
        var deviceID = kAudioObjectUnknown
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyTranslateUIDToDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        
        var uid: CFString = uniqueID as CFString
        let qualifierDataSize = UInt32(MemoryLayout<CFString>.size)
        var dataSize = UInt32(MemoryLayout<AudioDeviceID>.size)
        
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            qualifierDataSize,
            &uid,
            &dataSize,
            &deviceID
        )
        
        return status == noErr ? deviceID : nil
    }
    
    private func setInputDevice(uniqueID: String, on inputNode: AVAudioInputNode) throws {
        guard let deviceID = getAudioDeviceID(from: uniqueID) else {
            print("Could not find audio device with UID: \(uniqueID)")
            return
        }
        
        if let audioUnit = inputNode.audioUnit {
            var deviceIDAny: AudioDeviceID = deviceID
            let error = AudioUnitSetProperty(
                audioUnit,
                kAudioOutputUnitProperty_CurrentDevice,
                kAudioUnitScope_Global,
                0,
                &deviceIDAny,
                UInt32(MemoryLayout<AudioDeviceID>.size)
            )
            
            if error != noErr {
                print("Error setting input audio device: \(error)")
            } else {
                print("Successfully set input audio device to ID: \(deviceID)")
            }
        }
    }
    
    private func setOutputDevice(uniqueID: String, on engine: AVAudioEngine) throws {
        guard let deviceID = getAudioDeviceID(from: uniqueID) else {
            print("Could not find audio output device with UID: \(uniqueID)")
            return
        }
        
        if let audioUnit = engine.outputNode.audioUnit {
            var deviceIDAny: AudioDeviceID = deviceID
            let error = AudioUnitSetProperty(
                audioUnit,
                kAudioOutputUnitProperty_CurrentDevice,
                kAudioUnitScope_Global,
                0,
                &deviceIDAny,
                UInt32(MemoryLayout<AudioDeviceID>.size)
            )
            
            if error != noErr {
                print("Error setting output audio device: \(error)")
            } else {
                print("Successfully set output audio device to ID: \(deviceID)")
            }
        }
    }
}

// MARK: - Errors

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
