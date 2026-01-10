//
//  VoiceCalibrationView.swift
//  Genie-iOS
//
//  Voice calibration for setting interruption threshold
//

import SwiftUI
import AVFoundation

struct VoiceCalibrationView: View {
    @Environment(\.dismiss) private var dismiss
    
    // Calibration result stored in AppStorage
    @AppStorage("calibrated_voice_threshold") private var calibratedThreshold: Double = 0.12
    @AppStorage("voice_calibration_completed") private var calibrationCompleted: Bool = false
    
    // Calibration state
    @State private var isCalibrating = false
    @State private var calibrationPhase: CalibrationPhase = .ready
    @State private var currentLevel: Float = 0
    @State private var peakLevels: [Float] = []
    @State private var countdownSeconds = 3
    @State private var recordingSeconds = 0
    
    // Audio capture
    @State private var audioEngine: AVAudioEngine?
    @State private var levelTimer: Timer?
    @State private var countdownTimer: Timer?
    
    private let recordingDuration = 5 // seconds
    
    enum CalibrationPhase {
        case ready
        case countdown
        case recording
        case complete
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "waveform.circle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.blue)
                    
                    Text("Voice Calibration")
                        .font(.title2.bold())
                    
                    Text("Calibrate your voice level to enable accurate interruption detection")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                .padding(.top, 20)
                
                Spacer()
                
                // Level indicator
                VStack(spacing: 16) {
                    // Visual level meter
                    ZStack {
                        // Background circle
                        Circle()
                            .stroke(Color.gray.opacity(0.3), lineWidth: 12)
                            .frame(width: 180, height: 180)
                        
                        // Level indicator
                        Circle()
                            .trim(from: 0, to: CGFloat(currentLevel))
                            .stroke(
                                levelColor,
                                style: StrokeStyle(lineWidth: 12, lineCap: .round)
                            )
                            .frame(width: 180, height: 180)
                            .rotationEffect(.degrees(-90))
                            .animation(.easeOut(duration: 0.1), value: currentLevel)
                        
                        // Center content
                        VStack(spacing: 4) {
                            if calibrationPhase == .countdown {
                                Text("\(countdownSeconds)")
                                    .font(.system(size: 48, weight: .bold, design: .rounded))
                                    .foregroundColor(.orange)
                            } else if calibrationPhase == .recording {
                                Text("\(recordingSeconds)s")
                                    .font(.system(size: 36, weight: .bold, design: .rounded))
                                    .foregroundColor(.red)
                                Text("SPEAK NOW")
                                    .font(.caption.bold())
                                    .foregroundColor(.red)
                            } else if calibrationPhase == .complete {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 48, weight: .bold))
                                    .foregroundColor(.green)
                            } else {
                                Text("\(Int(currentLevel * 100))%")
                                    .font(.system(size: 36, weight: .bold, design: .rounded))
                                    .foregroundColor(.primary)
                            }
                        }
                    }
                    
                    // Status text
                    Text(statusText)
                        .font(.headline)
                        .foregroundColor(statusColor)
                        .multilineTextAlignment(.center)
                }
                
                Spacer()
                
                // Calibration result (if completed)
                if calibrationCompleted {
                    VStack(spacing: 8) {
                        HStack {
                            Text("Current Threshold:")
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(String(format: "%.0f%%", calibratedThreshold * 100))
                                .font(.headline)
                                .foregroundColor(.blue)
                        }
                        
                        Text("Sounds below this level will be ignored during AI speech")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }
                
                // Instructions
                VStack(alignment: .leading, spacing: 8) {
                    Label("Find a quiet environment", systemImage: "speaker.slash")
                    Label("Speak at your normal volume", systemImage: "person.wave.2")
                    Label("Say a few sentences naturally", systemImage: "text.bubble")
                }
                .font(.subheadline)
                .foregroundColor(.secondary)
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Calibrate button
                Button(action: startCalibration) {
                    HStack {
                        Image(systemName: buttonIcon)
                        Text(buttonText)
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(buttonColor)
                    .cornerRadius(12)
                }
                .disabled(isCalibrating && calibrationPhase != .complete)
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        stopCalibration()
                        dismiss()
                    }
                }
            }
        }
        .onDisappear {
            stopCalibration()
        }
    }
    
    // MARK: - Computed Properties
    
    private var levelColor: Color {
        if currentLevel < 0.1 {
            return .gray
        } else if currentLevel < 0.3 {
            return .green
        } else if currentLevel < 0.6 {
            return .yellow
        } else {
            return .red
        }
    }
    
    private var statusText: String {
        switch calibrationPhase {
        case .ready:
            return calibrationCompleted ? "Tap to recalibrate" : "Tap Start to begin"
        case .countdown:
            return "Get ready to speak..."
        case .recording:
            return "Speak normally now!"
        case .complete:
            return "Calibration complete!"
        }
    }
    
    private var statusColor: Color {
        switch calibrationPhase {
        case .ready: return .secondary
        case .countdown: return .orange
        case .recording: return .red
        case .complete: return .green
        }
    }
    
    private var buttonText: String {
        switch calibrationPhase {
        case .ready:
            return calibrationCompleted ? "Recalibrate" : "Start Calibration"
        case .countdown, .recording:
            return "Calibrating..."
        case .complete:
            return "Done"
        }
    }
    
    private var buttonIcon: String {
        switch calibrationPhase {
        case .ready: return "mic.fill"
        case .countdown, .recording: return "waveform"
        case .complete: return "checkmark.circle.fill"
        }
    }
    
    private var buttonColor: Color {
        switch calibrationPhase {
        case .ready: return .blue
        case .countdown, .recording: return .gray
        case .complete: return .green
        }
    }
    
    // MARK: - Calibration Methods
    
    private func startCalibration() {
        if calibrationPhase == .complete {
            dismiss()
            return
        }
        
        guard !isCalibrating else { return }
        
        isCalibrating = true
        calibrationPhase = .countdown
        countdownSeconds = 3
        peakLevels = []
        
        // Request microphone permission and start
        Task {
            do {
                try await setupAudioCapture()
                startCountdown()
            } catch {
                print("Failed to setup audio: \(error)")
                isCalibrating = false
                calibrationPhase = .ready
            }
        }
    }
    
    private func startCountdown() {
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { timer in
            if countdownSeconds > 1 {
                countdownSeconds -= 1
            } else {
                timer.invalidate()
                startRecording()
            }
        }
    }
    
    private func startRecording() {
        calibrationPhase = .recording
        recordingSeconds = 0
        
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { timer in
            recordingSeconds += 1
            if recordingSeconds >= recordingDuration {
                timer.invalidate()
                finishCalibration()
            }
        }
    }
    
    private func finishCalibration() {
        calibrationPhase = .complete
        
        // Calculate threshold from peak levels
        if !peakLevels.isEmpty {
            // Sort levels and take the median of the top 50%
            let sortedLevels = peakLevels.sorted()
            let topHalf = sortedLevels.suffix(sortedLevels.count / 2)
            
            if !topHalf.isEmpty {
                // Calculate average of top half
                let averageLevel = topHalf.reduce(0, +) / Float(topHalf.count)
                
                // Set threshold to 40% of average speaking level
                // This allows some margin for background noise while still detecting speech
                let threshold = averageLevel * 0.4
                
                // Clamp to reasonable range (5% to 50%)
                let clampedThreshold = max(0.05, min(0.5, threshold))
                
                calibratedThreshold = Double(clampedThreshold)
                calibrationCompleted = true
                
                print("Calibration complete: average=\(averageLevel), threshold=\(clampedThreshold)")
            }
        }
        
        stopAudioCapture()
        isCalibrating = false
    }
    
    private func stopCalibration() {
        countdownTimer?.invalidate()
        countdownTimer = nil
        stopAudioCapture()
        isCalibrating = false
        if calibrationPhase != .complete {
            calibrationPhase = .ready
        }
    }
    
    // MARK: - Audio Capture
    
    private func setupAudioCapture() async throws {
        let session = AVAudioSession.sharedInstance()
        
        // Request permission
        let granted = await withCheckedContinuation { continuation in
            session.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
        
        guard granted else {
            throw CalibrationError.permissionDenied
        }
        
        // Configure session
        try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker])
        try session.setActive(true)
        
        // Setup audio engine
        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [self] buffer, _ in
            let level = calculateLevel(buffer: buffer)
            
            DispatchQueue.main.async {
                self.currentLevel = level
                
                // Collect peak levels during recording phase
                if self.calibrationPhase == .recording && level > 0.05 {
                    self.peakLevels.append(level)
                }
            }
        }
        
        try engine.start()
        audioEngine = engine
    }
    
    private func stopAudioCapture() {
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine?.stop()
        audioEngine = nil
        currentLevel = 0
    }
    
    private func calculateLevel(buffer: AVAudioPCMBuffer) -> Float {
        guard let channelData = buffer.floatChannelData, buffer.frameLength > 0 else {
            return 0
        }
        
        let channelDataValue = channelData.pointee
        var sum: Float = 0
        let frameLength = Int(buffer.frameLength)
        
        for i in 0..<frameLength {
            let sample = channelDataValue[i]
            sum += sample * sample
        }
        
        let rms = sqrt(sum / Float(frameLength))
        let avgPower = 20 * log10(max(rms, 0.0001))
        
        return max(0, min(1, (avgPower + 50) / 50))
    }
}

enum CalibrationError: Error {
    case permissionDenied
}

// MARK: - Preview

#Preview {
    VoiceCalibrationView()
}
