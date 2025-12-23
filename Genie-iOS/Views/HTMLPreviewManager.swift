//
//  HTMLPreviewManager.swift
//  Genie-iOS
//
//  HTML preview functionality for iOS Coding Agent
//

import SwiftUI
import WebKit
import Combine

// MARK: - HTML Content Manager

@MainActor
final class HTMLContentManager: ObservableObject {

    static let shared = HTMLContentManager()

    @Published var htmlContent: String = HTMLContentManager.defaultHTML
    @Published var isShowingPreview: Bool = false

    private static let defaultHTML = """
    <!DOCTYPE html>
    <html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Preview</title>
        <style>
            * {
                margin: 0;
                padding: 0;
                box-sizing: border-box;
            }
            body {
                font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, sans-serif;
                display: flex;
                justify-content: center;
                align-items: center;
                min-height: 100vh;
                background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                color: white;
            }
            .container {
                text-align: center;
                padding: 40px;
            }
            h1 {
                font-size: 2rem;
                margin-bottom: 1rem;
                opacity: 0.9;
            }
            p {
                font-size: 1.1rem;
                opacity: 0.8;
            }
        </style>
    </head>
    <body>
        <div class="container">
            <h1>HTML Preview</h1>
            <p>Ask the coding agent to build something!</p>
        </div>
    </body>
    </html>
    """

    private init() {}

    func updateHTML(_ html: String) {
        htmlContent = html
        // Auto-show preview when HTML is updated
        if !isShowingPreview {
            isShowingPreview = true
        }
    }

    func reset() {
        htmlContent = Self.defaultHTML
    }
}

// MARK: - WebView Representable (iOS)

struct iOSWebViewRepresentable: UIViewRepresentable {

    let htmlContent: String

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.dataDetectorTypes = []

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.scrollView.isScrollEnabled = true
        webView.scrollView.bounces = true
        webView.backgroundColor = .clear
        webView.isOpaque = false

        // Enable developer extras for debugging
        configuration.preferences.setValue(true, forKey: "developerExtrasEnabled")

        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        webView.loadHTMLString(htmlContent, baseURL: nil)
    }
}

// MARK: - HTML Preview View

struct HTMLPreviewView: View {

    @ObservedObject var contentManager: HTMLContentManager
    @State private var showingCode = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Content
                if showingCode {
                    codeView
                } else {
                    previewView
                }
            }
            .navigationTitle("HTML Preview")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .primaryAction) {
                    HStack(spacing: 16) {
                        Button(action: {
                            showingCode.toggle()
                        }) {
                            Image(systemName: showingCode ? "eye" : "doc.text")
                                .font(.body)
                        }

                        Button(action: {
                            contentManager.reset()
                        }) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.body)
                        }
                    }
                }
            }
        }
    }

    private var previewView: some View {
        iOSWebViewRepresentable(htmlContent: contentManager.htmlContent)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(UIColor.systemBackground))
    }

    private var codeView: some View {
        ScrollView {
            Text(contentManager.htmlContent)
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .background(Color(UIColor.systemBackground))
    }
}

// MARK: - HTML Preview Sheet (for presenting from main view)

struct HTMLPreviewSheet: View {

    @ObservedObject var contentManager = HTMLContentManager.shared
    @Binding var isPresented: Bool

    var body: some View {
        HTMLPreviewView(contentManager: contentManager)
            .interactiveDismissDisabled(false)
            .onDisappear {
                isPresented = false
                contentManager.isShowingPreview = false
            }
    }
}

// MARK: - Preview

#Preview("HTML Preview View") {
    HTMLPreviewView(contentManager: HTMLContentManager.shared)
}
