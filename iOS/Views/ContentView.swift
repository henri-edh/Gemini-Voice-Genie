//
//  ContentView.swift
//  Genie
//
//  iOS Main View - Placeholder for voice chat interface
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Logo/Icon area
                Image(systemName: "waveform.circle.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.blue, Color.purple, Color.cyan],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                Text("Genie")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("Voice Assistant")
                    .font(.title2)
                    .foregroundColor(.secondary)

                // Status indicator
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 10, height: 10)
                    Text("iOS Build Active")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                // Feature preview
                VStack(spacing: 16) {
                    FeatureRow(icon: "mic.circle.fill", title: "Voice Chat", description: "Real-time conversations")
                    FeatureRow(icon: "keyboard.circle.fill", title: "Text Input", description: "Type your messages")
                    FeatureRow(icon: "photo.circle.fill", title: "Photo Sharing", description: "Share images with AI")
                }

                Spacer()

                // Coming soon badge
                Text("More features coming soon...")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .navigationTitle("Genie")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color.blue, Color.purple],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 40)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
    }
}

#Preview {
    ContentView()
}
