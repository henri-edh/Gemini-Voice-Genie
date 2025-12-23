//
//  IOSSettingsView.swift
//  Genie-iOS
//
//  Mobile-optimized settings screen
//

import SwiftUI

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

    // MARK: - Body

    var body: some View {
        NavigationStack {
            List {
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
                        Text("Customer Support").tag(AgentMode.customerService.rawValue)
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
                        Text("Connect to Supabase Vector Database for FlightScope product knowledge. Enable to provide accurate product information from your knowledge base.")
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
        }
    }

    // MARK: - Subviews

    private var apiKeySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                if apiKey.isEmpty {
                    Text("No API key set")
                        .foregroundColor(.red)
                } else {
                    Text("API key configured")
                        .foregroundColor(.green)
                }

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
                }
            }

            if !apiKey.isEmpty {
                Text(String(apiKey.prefix(8)) + "...")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .alert("Enter Gemini API Key", isPresented: $showAPIKeyAlert) {
            TextField("API Key", text: $temporaryAPIKey)
            Button("Save") {
                apiKey = temporaryAPIKey
                temporaryAPIKey = ""
            }
            Button("Cancel", role: .cancel) {
                temporaryAPIKey = ""
            }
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
            return "Specialized agent for customer support with order tracking."
        case .coding:
            return "Programming assistant for code generation and debugging."
        }
    }
}

// MARK: - Preview

#Preview("Settings View") {
    IOSSettingsView()
}
