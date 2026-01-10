//
//  IOSSettingsView.swift
//  Genie-iOS
//
//  Mobile-optimized settings screen with permission management
//

import SwiftUI
import AVFoundation
import Speech

/// iOS settings view for Genie configuration
struct IOSSettingsView: View {

    // MARK: - Environment

    @Environment(\.dismiss) private var dismiss

    // MARK: - Settings (bound to ViewModel's @AppStorage)

    @AppStorage("gemini_api_key") private var apiKey: String = ""
    @AppStorage("selected_voice") private var selectedVoice: String = "Aoede"
    @AppStorage("selected_model") private var selectedModel: String = "gemini-2.5-flash-native-audio-preview-12-2025"
    @AppStorage("system_prompt") private var systemPrompt: String = ""
    @AppStorage("agent_mode") private var agentModeRaw: String = AgentMode.search.rawValue
    @AppStorage("search_provider") private var searchProvider: String = "gemini"
    @AppStorage("xai_api_key") private var xaiApiKey: String = ""
    @AppStorage("thinking_budget") private var thinkingBudget: Int = 0
    @AppStorage("enable_affective_dialog") private var enableAffectiveDialog: Bool = false
    @AppStorage("enable_proactive_audio") private var enableProactiveAudio: Bool = false

    // RAG settings
    @AppStorage("rag_enabled") private var ragEnabled: Bool = false
    @AppStorage("rag_endpoint_url") private var ragEndpointURL: String = ""
    @AppStorage("rag_api_key") private var ragApiKey: String = ""

    // MARK: - State

    @State private var showAPIKeyAlert = false
    @State private var temporaryAPIKey = ""
    @State private var microphonePermissionStatus: AVAudioSession.RecordPermission = .undetermined
    @State private var speechPermissionStatus: SFSpeechRecognizerAuthorizationStatus = .notDetermined
    @State private var showVoiceCalibration = false
    
    // Voice calibration (read-only display)
    @AppStorage("calibrated_voice_threshold") private var calibratedThreshold: Double = 0.12
    @AppStorage("voice_calibration_completed") private var calibrationCompleted: Bool = false

    // MARK: - Body

    var body: some View {
        NavigationStack {
            List {
                // Permissions Section (at the top for visibility)
                Section {
                    permissionsSection
                } header: {
                    Text("Permissions")
                } footer: {
                    Text("Microphone is required for Live Voice Mode. Speech Recognition is required for Voice-to-Text dictation.")
                }
                
                // Voice Calibration Section
                Section {
                    voiceCalibrationSection
                } header: {
                    Text("Voice Calibration")
                } footer: {
                    Text("Calibrate your voice level so the AI can distinguish your speech from background noise during interruptions.")
                }
                
                // API Configuration
                Section {
                    apiKeySection
                } header: {
                    Text("API Configuration")
                }

                // Voice Settings
                Section {
                    Picker("Voice", selection: $selectedVoice) {
                        ForEach(voices, id: \.self) { voice in
                            Text(voice).tag(voice)
                        }
                    }
                } header: {
                    Text("Voice")
                }

                // Model Settings
                Section {
                    Picker("Model", selection: $selectedModel) {
                        ForEach(models, id: \.self) { model in
                            Text(displayName(for: model)).tag(model)
                        }
                    }
                } header: {
                    Text("Model")
                }

                // Agent Mode
                Section {
                    Picker("Agent Mode", selection: $agentModeRaw) {
                        Text("Search Assistant").tag(AgentMode.search.rawValue)
                        Text("FlightScope Support").tag(AgentMode.customerService.rawValue)
                        Text("Coding Assistant").tag(AgentMode.coding.rawValue)
                    }
                } header: {
                    Text("Agent Mode")
                } footer: {
                    Text(description(for: AgentMode(rawValue: agentModeRaw) ?? .search))
                }

                // Search Settings
                Section {
                    Picker("Search Provider", selection: $searchProvider) {
                        Text("Google Gemini").tag("gemini")
                        Text("xAI (Grok)").tag("xai")
                    }

                    if searchProvider == "xai" {
                        LabeledContent("xAI API Key") {
                            SecureField("Enter xAI API key", text: $xaiApiKey)
                                .labelsHidden()
                        }
                    }
                } header: {
                    Text("Search")
                }

                // RAG Knowledge Base (Customer Support only)
                if AgentMode(rawValue: agentModeRaw) == .customerService {
                    Section {
                        Toggle("Enable Knowledge Base", isOn: $ragEnabled)

                        if ragEnabled {
                            LabeledContent("RAG Endpoint URL") {
                                TextField("https://...", text: $ragEndpointURL)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .labelsHidden()
                            }

                            LabeledContent("RAG API Key") {
                                SecureField("Enter RAG API key", text: $ragApiKey)
                                    .labelsHidden()
                            }
                        }
                    } header: {
                        Text("Knowledge Base (RAG)")
                    } footer: {
                        Text("Connect to Supabase Vector Database for FlightScope product knowledge.")
                    }
                }

                // Advanced Settings
                Section {
                    Toggle("Affective Dialog", isOn: $enableAffectiveDialog)
                    Toggle("Proactive Audio", isOn: $enableProactiveAudio)

                    LabeledContent("Thinking Budget") {
                        HStack {
                            Slider(value: Binding(
                                get: { Double(thinkingBudget) },
                                set: { thinkingBudget = Int($0) }
                            ), in: 0...30, step: 5)
                            Text("\(thinkingBudget)s")
                                .foregroundColor(.secondary)
                                .frame(width: 40)
                        }
                    }
                } header: {
                    Text("Advanced")
                } footer: {
                    Text("Affective dialog enables emotional responses. Proactive audio allows the AI to speak without prompts.")
                }

                // Custom System Prompt
                Section {
                    TextEditor(text: $systemPrompt)
                        .frame(minHeight: 100)
                        .scrollContentBackground(.hidden)
                        .background(.clear)
                } header: {
                    Text("Custom System Prompt")
                } footer: {
                    Text("Leave empty to use the default prompt for the selected agent mode.")
                }

                // About
                Section {
                    LabeledContent("Version") {
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }

                    Link(destination: URL(string: "https://github.com")!) {
                        Label("View on GitHub", systemImage: "link")
                    }
                } header: {
                    Text("About")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                checkPermissions()
            }
            .sheet(isPresented: $showVoiceCalibration) {
                VoiceCalibrationView()
            }
        }
    }

    // MARK: - Permissions Section
    
    private var permissionsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Microphone Permission
            HStack {
                Image(systemName: microphonePermissionIcon)
                    .foregroundColor(microphonePermissionColor)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Microphone")
                        .font(.body)
                    Text("For Live Voice Mode")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Text(microphonePermissionText)
                    .font(.caption)
                    .foregroundColor(microphonePermissionColor)
            }
            
            if microphonePermissionStatus == .denied {
                Button(action: openAppSettings) {
                    Label("Open Settings", systemImage: "gear")
                        .font(.subheadline)
                }
            } else if microphonePermissionStatus == .undetermined {
                Button(action: requestMicrophonePermission) {
                    Label("Request Access", systemImage: "mic.fill")
                        .font(.subheadline)
                }
            }
            
            Divider()
            
            // Speech Recognition Permission
            HStack {
                Image(systemName: speechPermissionIcon)
                    .foregroundColor(speechPermissionColor)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Speech Recognition")
                        .font(.body)
                    Text("For Voice-to-Text")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Text(speechPermissionText)
                    .font(.caption)
                    .foregroundColor(speechPermissionColor)
            }
            
            if speechPermissionStatus == .denied || speechPermissionStatus == .restricted {
                Button(action: openAppSettings) {
                    Label("Open Settings", systemImage: "gear")
                        .font(.subheadline)
                }
            } else if speechPermissionStatus == .notDetermined {
                Button(action: requestSpeechPermission) {
                    Label("Request Access", systemImage: "waveform")
                        .font(.subheadline)
                }
            }
        }
    }
    
    // MARK: - Microphone Permission Helpers
    
    private var microphonePermissionIcon: String {
        switch microphonePermissionStatus {
        case .granted: return "checkmark.circle.fill"
        case .denied: return "xmark.circle.fill"
        case .undetermined: return "questionmark.circle.fill"
        @unknown default: return "questionmark.circle.fill"
        }
    }
    
    private var microphonePermissionColor: Color {
        switch microphonePermissionStatus {
        case .granted: return .green
        case .denied: return .red
        case .undetermined: return .orange
        @unknown default: return .gray
        }
    }
    
    private var microphonePermissionText: String {
        switch microphonePermissionStatus {
        case .granted: return "Granted"
        case .denied: return "Denied"
        case .undetermined: return "Not Requested"
        @unknown default: return "Unknown"
        }
    }
    
    // MARK: - Speech Permission Helpers
    
    private var speechPermissionIcon: String {
        switch speechPermissionStatus {
        case .authorized: return "checkmark.circle.fill"
        case .denied, .restricted: return "xmark.circle.fill"
        case .notDetermined: return "questionmark.circle.fill"
        @unknown default: return "questionmark.circle.fill"
        }
    }
    
    private var speechPermissionColor: Color {
        switch speechPermissionStatus {
        case .authorized: return .green
        case .denied, .restricted: return .red
        case .notDetermined: return .orange
        @unknown default: return .gray
        }
    }
    
    private var speechPermissionText: String {
        switch speechPermissionStatus {
        case .authorized: return "Granted"
        case .denied: return "Denied"
        case .restricted: return "Restricted"
        case .notDetermined: return "Not Requested"
        @unknown default: return "Unknown"
        }
    }
    
    // MARK: - Permission Actions
    
    private func checkPermissions() {
        microphonePermissionStatus = AVAudioSession.sharedInstance().recordPermission
        speechPermissionStatus = SFSpeechRecognizer.authorizationStatus()
    }
    
    private func requestMicrophonePermission() {
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            DispatchQueue.main.async {
                self.microphonePermissionStatus = granted ? .granted : .denied
            }
        }
    }
    
    private func requestSpeechPermission() {
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                self.speechPermissionStatus = status
            }
        }
    }
    
    private func openAppSettings() {
        if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(settingsURL)
        }
    }
    
    // MARK: - Voice Calibration Section
    
    private var voiceCalibrationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Calibration status
            HStack {
                Image(systemName: calibrationCompleted ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                    .foregroundColor(calibrationCompleted ? .green : .orange)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Interruption Threshold")
                        .font(.body)
                    Text(calibrationCompleted ? "Calibrated" : "Not calibrated")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if calibrationCompleted {
                    Text(String(format: "%.0f%%", calibratedThreshold * 100))
                        .font(.headline)
                        .foregroundColor(.blue)
                }
            }
            
            // Threshold explanation
            if calibrationCompleted {
                HStack(spacing: 4) {
                    Image(systemName: "info.circle")
                        .font(.caption)
                    Text("Sounds below \(String(format: "%.0f%%", calibratedThreshold * 100)) will be ignored during AI speech")
                        .font(.caption)
                }
                .foregroundColor(.secondary)
            }
            
            // Calibrate button
            Button(action: { showVoiceCalibration = true }) {
                HStack {
                    Image(systemName: "waveform.circle")
                    Text(calibrationCompleted ? "Recalibrate Voice" : "Calibrate Voice")
                }
                .font(.subheadline)
            }
        }
    }

    // MARK: - API Key Section

    private var apiKeySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: apiKey.isEmpty ? "xmark.circle.fill" : "checkmark.circle.fill")
                    .foregroundColor(apiKey.isEmpty ? .red : .green)
                    .frame(width: 24)
                
                Text("Gemini API Key")
                
                Spacer()

                Button(action: {
                    if apiKey.isEmpty {
                        showAPIKeyAlert = true
                    } else {
                        apiKey = ""
                    }
                }) {
                    Text(apiKey.isEmpty ? "Set Key" : "Remove")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            }

            if !apiKey.isEmpty {
                Text(String(apiKey.prefix(8)) + "..." + String(apiKey.suffix(4)))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .alert("Enter Gemini API Key", isPresented: $showAPIKeyAlert) {
            TextField("API Key", text: $temporaryAPIKey)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button("Save") {
                apiKey = temporaryAPIKey
                temporaryAPIKey = ""
            }
            Button("Cancel", role: .cancel) {
                temporaryAPIKey = ""
            }
        } message: {
            Text("Enter your Google Gemini API key to enable AI features.")
        }
    }

    // MARK: - Data

    private var voices: [String] {
        ["Aoede", "Puck", "Kore", "Charon", "Fenrir", "Zephyr", "Leda", "Cymbeline"]
    }

    private var models: [String] {
        GeminiLiveService.availableModels
    }

    // MARK: - Helpers

    private func displayName(for model: String) -> String {
        if model.contains("12-2025") {
            return "Gemini 2.5 Flash (Latest)"
        } else if model.contains("09-2025") {
            return "Gemini 2.5 Flash (Previous)"
        }
        return model
    }

    private func description(for mode: AgentMode) -> String {
        switch mode {
        case .search:
            return "General-purpose AI assistant with web search capabilities."
        case .customerService:
            return "FlightScope product support with customer lookup and order tracking."
        case .coding:
            return "Programming assistant for code generation and debugging."
        }
    }
}

// MARK: - Preview

#Preview("Settings View") {
    IOSSettingsView()
}
