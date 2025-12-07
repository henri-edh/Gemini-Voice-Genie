//
//  SettingsView.swift
//  Genie
//
//  Created by John Bean on 12/7/25.
//

import SwiftUI

struct SettingsView: View {
    
    @AppStorage("gemini_api_key") private var apiKey: String = ""
    @AppStorage("selected_voice") private var selectedVoice: String = "Kore"
    @AppStorage("selected_model") private var selectedModel: String = "gemini-2.0-flash-live-001"
    @AppStorage("system_prompt") private var systemPrompt: String = ""
    
    private let availableVoices = [
        "Kore", "Charon", "Fenrir", "Aoede", "Puck",
        "Orbit", "Vale", "Zephyr", "Nova", "Sage"
    ]
    
    private let availableModels = [
        ("gemini-2.0-flash-live-001", "Gemini 2.0 Flash Live"),
        ("gemini-2.5-flash-native-audio-preview-09-2025", "Gemini 2.5 Native Audio (Preview)")
    ]
    
    var body: some View {
        Form {
            Section {
                SecureField("API Key", text: $apiKey)
                
                Text("Get your API key from [Google AI Studio](https://aistudio.google.com/app/apikey)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } header: {
                Text("Gemini API")
            }
            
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
            } header: {
                Text("Voice Settings")
            }
            
            Section {
                TextEditor(text: $systemPrompt)
                    .frame(minHeight: 100)
                    .font(.body)
            } header: {
                Text("System Prompt (Optional)")
            } footer: {
                Text("Customize the AI's behavior and personality")
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 450, minHeight: 400)
    }
}
