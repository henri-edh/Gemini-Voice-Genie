//
//  SettingsView.swift
//  Genie
//
//  Created by John Bean on 12/7/25.
//

import SwiftUI
import AVFoundation
import CoreAudio

/// Represents an audio output device
struct AudioOutputDevice: Identifiable, Hashable {
    let id: AudioDeviceID
    let uniqueID: String
    let name: String
}

struct SettingsView: View {
    
    @AppStorage("gemini_api_key") private var apiKey: String = ""
    @AppStorage("selected_voice") private var selectedVoice: String = "Leda"
    @AppStorage("selected_model") private var selectedModel: String = "gemini-2.5-flash-native-audio-preview-12-2025"
    @AppStorage("system_prompt") private var systemPrompt: String = ""
    @AppStorage("media_resolution") private var mediaResolution: String = "MEDIA_RESOLUTION_UNSPECIFIED"
    @AppStorage("enable_affective_dialog") private var enableAffectiveDialog: Bool = false
    @AppStorage("enable_proactive_audio") private var enableProactiveAudio: Bool = false
    
    // Demo Agent Mode
    @AppStorage("agent_mode") private var agentModeRaw: String = AgentMode.search.rawValue
    
    // Audio Input Settings
    @AppStorage("selected_audio_input") private var selectedAudioInput: String = "default"
    @State private var inputDevices: [AVCaptureDevice] = []
    
    // Audio Output Settings
    @AppStorage("selected_audio_output") private var selectedAudioOutput: String = "default"
    @State private var outputDevices: [AudioOutputDevice] = []
    
    // Search settings
    @AppStorage("search_provider") private var searchProvider: String = "gemini"
    @AppStorage("xai_api_key") private var xaiApiKey: String = ""
    @AppStorage("xai_integration_mode") private var xaiIntegrationMode: String = "function_calling"
    @AppStorage("xai_enable_web_search") private var xaiEnableWebSearch: Bool = true
    @AppStorage("xai_enable_x_search") private var xaiEnableXSearch: Bool = false
    @AppStorage("xai_non_blocking") private var xaiNonBlocking: Bool = false
    @AppStorage("xai_response_scheduling") private var xaiResponseScheduling: String = "INTERRUPT"
    
    private let availableVoices = [
        "Zephyr", "Puck", "Charon", "Kore", "Fenrir", "Leda", "Orus", "Aoede", "Callirrhoe",
        "Autonoe", "Enceladus", "Iapetus", "Umbriel", "Algieba", "Despina", "Erinome", "Algenib",
        "Rasalgethi", "Laomedeia", "Achernar", "Alnilam", "Schedar", "Cacrux", "Pulcherrima",
        "Achird", "Zubenelgenubi", "Vindemiatrix", "Sadachbia", "Sadaltager","Sulafat"
    ]
    
    private let availableModels = [
        ("gemini-2.5-flash-native-audio-preview-09-2025", "Gemini 2.5 Native Audio (Sep 2025)"),
        ("gemini-2.5-flash-native-audio-preview-12-2025", "Gemini 2.5 Native Audio (Dec 2025)")
    ]
    
    private let resolutionOptions = [
        ("MEDIA_RESOLUTION_UNSPECIFIED", "Default"),
        ("MEDIA_RESOLUTION_LOW", "Low"),
        ("MEDIA_RESOLUTION_MEDIUM", "Medium"),
        ("MEDIA_RESOLUTION_HIGH", "High")
    ]
    
    private let searchProviderOptions = [
        ("gemini", "Gemini Google Search"),
        ("xai", "xAI Agentic Search"),
        ("auto", "Auto (Best Tool)")
    ]
    
    private let integrationModeOptions = [
        ("function_calling", "Function Calling"),
        ("preprocessing", "Preprocessing"),
        ("hybrid", "Hybrid Interactive")
    ]
    
    private let responseSchedulingOptions = [
        ("INTERRUPT", "Interrupt"),
        ("WHEN_IDLE", "When Idle"),
        ("SILENT", "Silent")
    ]
    
    private var agentMode: Binding<AgentMode> {
        Binding(
            get: { AgentMode(rawValue: agentModeRaw) ?? .search },
            set: { agentModeRaw = $0.rawValue }
        )
    }
    
    var body: some View {
        TabView {
            generalSettingsView
                .tabItem {
                    Label("General", systemImage: "gear")
                }
            
            voiceSettingsView
                .tabItem {
                    Label("Voice", systemImage: "waveform")
                }
            
            searchSettingsView
                .tabItem {
                    Label("Tools", systemImage: "wrench.adjustable")
                }
            
            systemSettingsView
                .tabItem {
                    Label("System", systemImage: "text.bubble")
                }
            
            demoSettingsView
                .tabItem {
                    Label("Demo", systemImage: "theatermasks")
                }
        }
        .frame(width: 500, height: 400)
    }
    
    private var generalSettingsView: some View {
        Form {
            Section {
                SecureField("API Key", text: $apiKey)
                    .textFieldStyle(.roundedBorder)
                
                Text("Get your API key from [Google AI Studio](https://aistudio.google.com/app/apikey)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } header: {
                Text("Gemini API")
            }
        }
        .formStyle(.grouped)
        .padding()
    }
    
    private var voiceSettingsView: some View {
        Form {
            Section {
                Picker("Model", selection: $selectedModel) {
                    ForEach(availableModels, id: \.0) { model in
                        Text(model.1).tag(model.0)
                    }
                }
                
                Picker("Voice", selection: $selectedVoice) {
                    ForEach(availableVoices, id: \.self) { voice in
                        Text(voice).tag(voice)
                    }
                }
                
                Picker("Media Resolution", selection: $mediaResolution) {
                    ForEach(resolutionOptions, id: \.0) { option in
                        Text(option.1).tag(option.0)
                    }
                }
                
                Picker("Microphone", selection: $selectedAudioInput) {
                    Text("System Default").tag("default")
                    ForEach(inputDevices, id: \.uniqueID) { device in
                        Text(device.localizedName).tag(device.uniqueID)
                    }
                }
                
                Picker("Speaker", selection: $selectedAudioOutput) {
                    Text("System Default").tag("default")
                    ForEach(outputDevices) { device in
                        Text(device.name).tag(device.uniqueID)
                    }
                }
                
                Toggle("Affective Dialog (Preview)", isOn: $enableAffectiveDialog)
                Toggle("Proactive Audio (Preview)", isOn: $enableProactiveAudio)
            } header: {
                Text("Configuration")
            }
        }
        .formStyle(.grouped)
        .padding()
        .onAppear {
            fetchInputDevices()
            fetchOutputDevices()
        }
    }
    
    private func fetchInputDevices() {
        let discoverySession = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInMicrophone, .externalUnknown],
            mediaType: .audio,
            position: .unspecified
        )
        self.inputDevices = discoverySession.devices
    }
    
    private func fetchOutputDevices() {
        var propertyAddress = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDevices,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
        
        var dataSize: UInt32 = 0
        var status = AudioObjectGetPropertyDataSize(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            0,
            nil,
            &dataSize
        )
        
        guard status == noErr else { return }
        
        let deviceCount = Int(dataSize) / MemoryLayout<AudioDeviceID>.size
        var deviceIDs = [AudioDeviceID](repeating: 0, count: deviceCount)
        
        status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject),
            &propertyAddress,
            0,
            nil,
            &dataSize,
            &deviceIDs
        )
        
        guard status == noErr else { return }
        
        var devices: [AudioOutputDevice] = []
        
        for deviceID in deviceIDs {
            // Check if device has output streams
            var outputStreamAddress = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyStreams,
                mScope: kAudioDevicePropertyScopeOutput,
                mElement: kAudioObjectPropertyElementMain
            )
            
            var streamDataSize: UInt32 = 0
            status = AudioObjectGetPropertyDataSize(deviceID, &outputStreamAddress, 0, nil, &streamDataSize)
            
            // Skip devices without output streams
            guard status == noErr && streamDataSize > 0 else { continue }
            
            // Get device name
            var nameAddress = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyDeviceNameCFString,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain
            )
            
            var name: CFString = "" as CFString
            var nameSize = UInt32(MemoryLayout<CFString>.size)
            status = AudioObjectGetPropertyData(deviceID, &nameAddress, 0, nil, &nameSize, &name)
            
            guard status == noErr else { continue }
            
            // Get device UID
            var uidAddress = AudioObjectPropertyAddress(
                mSelector: kAudioDevicePropertyDeviceUID,
                mScope: kAudioObjectPropertyScopeGlobal,
                mElement: kAudioObjectPropertyElementMain
            )
            
            var uid: CFString = "" as CFString
            var uidSize = UInt32(MemoryLayout<CFString>.size)
            status = AudioObjectGetPropertyData(deviceID, &uidAddress, 0, nil, &uidSize, &uid)
            
            guard status == noErr else { continue }
            
            devices.append(AudioOutputDevice(
                id: deviceID,
                uniqueID: uid as String,
                name: name as String
            ))
        }
        
        self.outputDevices = devices
    }
    
    private var searchSettingsView: some View {
        Form {
            Section {
                Picker("Search Provider", selection: $searchProvider) {
                    ForEach(searchProviderOptions, id: \.0) { option in
                        Text(option.1).tag(option.0)
                    }
                }
            } header: {
                Text("SearchProvider")
            } footer: {
                Text("Choose between Gemini's built-in Google Search, xAI's agentic search, or let the model decide")
            }
            
            if searchProvider == "xai" || searchProvider == "auto" {
                Section {
                    SecureField("xAI API Key", text: $xaiApiKey)
                        .textFieldStyle(.roundedBorder)
                    
                    Text("Get your API key from [xAI Console](https://console.x.ai)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } header: {
                    Text("xAI API")
                }
                
                Section {
                    Picker("Integration Mode", selection: $xaiIntegrationMode) {
                        ForEach(integrationModeOptions, id: \.0) { option in
                            Text(option.1).tag(option.0)
                        }
                    }
                    
                    Toggle("Enable Web Search", isOn: $xaiEnableWebSearch)
                    Toggle("Enable X Search", isOn: $xaiEnableXSearch)
                } header: {
                    Text("xAI Configuration")
                } footer: {
                    Text(integrationModeDescription)
                }
                
                Section {
                    Toggle("Non-Blocking Function Calls", isOn: $xaiNonBlocking)
                    
                    if xaiNonBlocking {
                        Picker("Response Scheduling", selection: $xaiResponseScheduling) {
                            ForEach(responseSchedulingOptions, id: \.0) { option in
                                Text(option.1).tag(option.0)
                            }
                        }
                    }
                } header: {
                    Text("Function Behavior")
                } footer: {
                    Text(nonBlockingDescription)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }
    
    private var integrationModeDescription: String {
        switch xaiIntegrationMode {
            case "function_calling":
                return "Gemini calls xAI as a tool when search is needed"
            case "preprocessing":
                return "Search is performed before sending to Gemini"
            case "hybrid":
                return "Pause/resume Gemini generation for search"
            default:
                return ""
        }
    }
    
    private var nonBlockingDescription: String {
        if xaiNonBlocking {
            switch xaiResponseScheduling {
                case "INTERRUPT":
                    return "Non-blocking: Gemini continues speaking while search runs. Results interrupt current response."
                case "WHEN_IDLE":
                    return "Non-blocking: Gemini continues speaking. Results are incorporated when Gemini finishes current thought."
                case "SILENT":
                    return "Non-blocking: Gemini continues speaking. Results are used silently in future responses."
                default:
                    return ""
            }
        } else {
            return "Blocking: Gemini waits for search results before responding."
        }
    }
    
    private var systemSettingsView: some View {
        Form {
            Section {
                TextEditor(text: $systemPrompt)
                    .font(.body)
                    .frame(minHeight: 150)
            } header: {
                Text("System Prompt")
            } footer: {
                Text("Customize the AI's behavior and personality")
            }
        }
        .formStyle(.grouped)
        .padding()
    }
    
    private var demoSettingsView: some View {
        Form {
            Section {
                Picker("Agent Mode", selection: agentMode) {
                    ForEach(AgentMode.allCases) { mode in
                        Label(mode.displayName, systemImage: mode.icon)
                            .tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            } header: {
                Text("Demo Agent")
            } footer: {
                Text(agentModeDescription)
            }
            
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Features")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    ForEach(agentModeFeatures, id: \.self) { feature in
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                                .font(.caption)
                            Text(feature)
                                .font(.caption)
                        }
                    }
                }
            } header: {
                Text("Capabilities")
            }
        }
        .formStyle(.grouped)
        .padding()
    }
    
    private var agentModeDescription: String {
        switch agentMode.wrappedValue {
            case .search:
                return "General-purpose assistant with web search capabilities"
            case .customerService:
                return "Apple customer service demo with customer lookup and image display"
            case .coding:
                return "Web development assistant with live HTML preview"
        }
    }
    
    private var agentModeFeatures: [String] {
        switch agentMode.wrappedValue {
            case .search:
                return [
                    "Google Search integration",
                    "xAI agentic search",
                    "Real-time information access"
                ]
            case .customerService:
                return [
                    "Customer information lookup",
                    "Customer data editing",
                    "Product image search",
                    "Image display panel",
                    "Web search for product info"
                ]
            case .coding:
                return [
                    "Live HTML preview window",
                    "Real-time code updates",
                    "Inline CSS styling"
                ]
        }
    }
}
