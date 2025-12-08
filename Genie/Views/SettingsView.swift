//
//  SettingsView.swift
//  Genie
//
//  Created by John Bean on 12/7/25.
//

import SwiftUI

struct SettingsView: View {
    
    @AppStorage("gemini_api_key") private var apiKey: String = ""
    @AppStorage("selected_voice") private var selectedVoice: String = "Leda"
    @AppStorage("selected_model") private var selectedModel: String = "gemini-2.5-flash-native-audio-preview-09-2025"
    @AppStorage("system_prompt") private var systemPrompt: String = ""
    @AppStorage("media_resolution") private var mediaResolution: String = "MEDIA_RESOLUTION_UNSPECIFIED"
    @AppStorage("enable_affective_dialog") private var enableAffectiveDialog: Bool = false
    @AppStorage("enable_proactive_audio") private var enableProactiveAudio: Bool = false
    
    private let availableVoices = [
        "Zephyr", "Puck", "Charon", "Kore", "Fenrir", "Leda", "Orus", "Aoede", "Callirrhoe",
        "Autonoe", "Enceladus", "Iapetus", "Umbriel", "Algieba", "Despina", "Erinome", "Algenib",
        "Rasalgethi", "Laomedeia", "Achernar", "Alnilam", "Schedar", "Cacrux", "Pulcherrima",
        "Achird", "Zubenelgenubi", "Vindemiatrix", "Sadachbia", "Sadaltager","Sulafat"
    ]
    
    private let availableModels = [
        ("gemini-2.5-flash-native-audio-preview-09-2025", "Gemini 2.5 Native Audio (Preview)")
    ]
    
    private let resolutionOptions = [
        ("MEDIA_RESOLUTION_UNSPECIFIED", "Default"),
        ("MEDIA_RESOLUTION_LOW", "Low"),
        ("MEDIA_RESOLUTION_MEDIUM", "Medium"),
        ("MEDIA_RESOLUTION_HIGH", "High")
    ]
    
    var body: some View {
        TabView {
            GeneralSettingsView
                .tabItem {
                    Label("General", systemImage: "gear")
                }
            
            VoiceSettingsView
                .tabItem {
                    Label("Voice", systemImage: "waveform")
                }
            
            SystemSettingsView
                .tabItem {
                    Label("System", systemImage: "text.bubble")
                }
        }
        .frame(width: 500, height: 300)
    }
    
    private var GeneralSettingsView: some View {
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
    
    private var VoiceSettingsView: some View {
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
                
                Toggle("Affective Dialog (Preview)", isOn: $enableAffectiveDialog)
                Toggle("Proactive Audio (Preview)", isOn: $enableProactiveAudio)
            } header: {
                Text("Configuration")
            }
        }
        .formStyle(.grouped)
        .padding()
    }
    
    private var SystemSettingsView: some View {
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
}
