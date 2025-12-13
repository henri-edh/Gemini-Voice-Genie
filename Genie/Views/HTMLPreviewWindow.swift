//
//  HTMLPreviewWindow.swift
//  Genie
//
//  Created by John Bean on 12/13/25.
//

import SwiftUI
import WebKit
import Combine

// MARK: - HTML Content Manager

@MainActor
final class HTMLContentManager: ObservableObject {
    
    static let shared = HTMLContentManager()
    
    @Published var htmlContent: String = defaultHTML
    @Published var isWindowOpen: Bool = false
    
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
                font-size: 2.5rem;
                margin-bottom: 1rem;
                opacity: 0.9;
            }
            p {
                font-size: 1.2rem;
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
    }
    
    func reset() {
        htmlContent = Self.defaultHTML
    }
}

// MARK: - WebView Representable

struct WebViewRepresentable: NSViewRepresentable {
    
    let htmlContent: String
    
    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.preferences.setValue(true, forKey: "developerExtrasEnabled")
        
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.setValue(false, forKey: "drawsBackground")
        return webView
    }
    
    func updateNSView(_ webView: WKWebView, context: Context) {
        webView.loadHTMLString(htmlContent, baseURL: nil)
    }
}

// MARK: - HTML Preview View

struct HTMLPreviewView: View {
    
    @ObservedObject var contentManager: HTMLContentManager
    @State private var showingCode = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            HStack {
                Image(systemName: "chevron.left.forwardslash.chevron.right")
                    .font(.title2)
                Text("HTML Preview")
                    .font(.headline)
                
                Spacer()
                
                Button(action: {
                    showingCode.toggle()
                }) {
                    Image(systemName: showingCode ? "eye" : "doc.text")
                }
                .buttonStyle(.plain)
                .help(showingCode ? "Show Preview" : "Show Code")
                
                Button(action: {
                    contentManager.reset()
                }) {
                    Image(systemName: "arrow.counterclockwise")
                }
                .buttonStyle(.plain)
                .help("Reset to default")
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            
            Divider()
            
            // Content
            if showingCode {
                codeView
            } else {
                previewView
            }
        }
    }
    
    private var previewView: some View {
        WebViewRepresentable(htmlContent: contentManager.htmlContent)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var codeView: some View {
        ScrollView {
            Text(contentManager.htmlContent)
                .font(.system(.body, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .background(Color(NSColor.textBackgroundColor))
    }
}

// MARK: - HTML Preview Window

struct HTMLPreviewWindow: View {
    
    @ObservedObject var contentManager = HTMLContentManager.shared
    
    var body: some View {
        HTMLPreviewView(contentManager: contentManager)
            .frame(minWidth: 600, minHeight: 500)
            .onAppear {
                contentManager.isWindowOpen = true
            }
            .onDisappear {
                contentManager.isWindowOpen = false
            }
    }
}
