//
//  GenieSDK.swift
//  Genie-iOS SDK
//
//  Main SDK entry point for third-party apps
//

import SwiftUI

/// Genie SDK - Easy integration for AI voice chat
public struct GenieSDK {

    // MARK: - Public API

    /// Present the Genie chat interface
    /// - Parameters:
    ///   - apiKey: Your Gemini API key
    ///   - style: Presentation style
    ///   - theme: Optional custom theme
    ///   - delegate: Optional delegate for callbacks
    /// - Returns: A View representing the Genie interface
    @MainActor
    public static func chatView(
        apiKey: String,
        style: GenieStyle = .sheet,
        theme: GenieTheme? = nil,
        delegate: GenieDelegate? = nil
    ) -> some View {
        let configuration = GenieConfiguration(
            apiKey: apiKey,
            style: style,
            theme: theme
        )

        return GenieChatView(configuration: configuration, delegate: delegate)
    }

    /// Present the Genie chat interface with full configuration
    /// - Parameter configuration: Complete SDK configuration
    /// - Returns: A View representing the Genie interface
    @MainActor
    public static func chatView(
        configuration: GenieConfiguration,
        delegate: GenieDelegate? = nil
    ) -> some View {
        GenieChatView(configuration: configuration, delegate: delegate)
    }
}

// MARK: - SwiftUI View Extensions

public extension View {

    /// Present Genie as a sheet
    /// - Parameters:
    ///   - isPresented: Binding for sheet presentation
    ///   - apiKey: Your Gemini API key
    ///   - theme: Optional theme
    ///   - delegate: Optional delegate
    /// - Returns: A View that presents Genie as a sheet
    func genieSheet(
        isPresented: Binding<Bool>,
        apiKey: String,
        theme: GenieTheme? = nil,
        delegate: GenieDelegate? = nil
    ) -> some View {
        sheet(isPresented: isPresented) {
            NavigationStack {
                GenieSDK.chatView(apiKey: apiKey, theme: theme, delegate: delegate)
            }
        }
    }

    /// Present Genie as a fullscreen cover
    /// - Parameters:
    ///   - isPresented: Binding for cover presentation
    ///   - apiKey: Your Gemini API key
    ///   - theme: Optional theme
    ///   - delegate: Optional delegate
    /// - Returns: A View that presents Genie as a fullscreen cover
    func genieFullscreen(
        isPresented: Binding<Bool>,
        apiKey: String,
        theme: GenieTheme? = nil,
        delegate: GenieDelegate? = nil
    ) -> some View {
        fullScreenCover(isPresented: isPresented) {
            NavigationStack {
                GenieSDK.chatView(apiKey: apiKey, theme: theme, delegate: delegate)
            }
        }
    }
}

// MARK: - UIKit Integration

#if canImport(UIKit)
import UIKit

/// UIKit wrapper for presenting Genie from view controllers
@MainActor
public class GenieViewController: UIHostingController<AnyView> {

    /// Initialize with configuration
    /// - Parameters:
    ///   - configuration: SDK configuration
    ///   - delegate: Optional delegate
    public init(
        configuration: GenieConfiguration,
        delegate: GenieDelegate? = nil
    ) {
        let rootView = AnyView(
            GenieChatView(configuration: configuration, delegate: delegate)
        )
        super.init(rootView: rootView)
    }

    /// Initialize with API key (simplified)
    /// - Parameters:
    ///   - apiKey: Your Gemini API key
    ///   - delegate: Optional delegate
    public convenience init(
        apiKey: String,
        delegate: GenieDelegate? = nil
    ) {
        self.init(
            configuration: GenieConfiguration(apiKey: apiKey),
            delegate: delegate
        )
    }

    @MainActor required dynamic init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

/// Extension for presenting Genie from UIViewController
public extension UIViewController {

    /// Present Genie as a sheet
    /// - Parameters:
    ///   - apiKey: Your Gemini API key
    ///   - theme: Optional theme
    ///   - delegate: Optional delegate
    ///   - completion: Optional completion handler
    func presentGenie(
        apiKey: String,
        theme: GenieTheme? = nil,
        delegate: GenieDelegate? = nil,
        completion: (() -> Void)? = nil
    ) {
        let genie = GenieViewController(apiKey: apiKey, delegate: delegate)
        genie.modalPresentationStyle = .pageSheet

        present(genie, animated: true, completion: completion)
    }

    /// Present Genie with full configuration
    /// - Parameters:
    ///   - configuration: SDK configuration
    ///   - delegate: Optional delegate
    ///   - completion: Optional completion handler
    func presentGenie(
        configuration: GenieConfiguration,
        delegate: GenieDelegate? = nil,
        completion: (() -> Void)? = nil
    ) {
        let genie = GenieViewController(configuration: configuration, delegate: delegate)

        switch configuration.presentationMode {
        case .sheet:
            genie.modalPresentationStyle = .pageSheet
        case .fullscreen:
            genie.modalPresentationStyle = .fullScreen
        case .bottomSheet:
            genie.modalPresentationStyle = .pageSheet
            genie.sheetPresentationController?.detents = [.medium(), .large()]
            genie.sheetPresentationController?.prefersGrabberVisible = true
        }

        present(genie, animated: true, completion: completion)
    }
}
#endif

// MARK: - Quick Start Example

/*
 SwiftUI Example:

 ```swift
 struct ContentView: View {
     @State private var showGenie = false

     var body: some View {
         Button("Open Genie") {
             showGenie = true
         }
         .genieSheet(
             isPresented: $showGenie,
             apiKey: "YOUR_API_KEY",
             theme: .ethereal
         )
     }
 }
 ```

 UIKit Example:

 ```swift
 class ViewController: UIViewController {
     @IBAction func openGenieTapped(_ sender: UIButton) {
         presentGenie(apiKey: "YOUR_API_KEY")
     }
 }
 ```

 Delegate Example:

 ```swift
 class MyDelegate: GenieDelegate {
     func genieDidReceiveResponse(_ response: String) {
         print("AI said: \(response)")
     }

     func genieDidDismiss() {
         print("User closed Genie")
     }
 }

 // Use it:
 let delegate = MyDelegate()
 presentGenie(apiKey: "YOUR_API_KEY", delegate: delegate)
 ```
 */
