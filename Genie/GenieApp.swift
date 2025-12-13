//
//  GenieApp.swift
//  Genie
//
//  Created by John Bean on 12/5/25.
//

import SwiftUI

@main
struct GenieApp: App {
    
    var body: some Scene {
        
        WindowGroup {
            ContentView()
        }
        .windowResizability(.contentSize)
        .windowStyle(.hiddenTitleBar)
        
        // HTML Preview window for Coding Agent
        WindowGroup(id: "html-preview") {
            HTMLPreviewWindow()
        }
        .windowResizability(.contentSize)
        .defaultSize(width: 800, height: 600)
        
        Settings {
            SettingsView()
        }
        
    }
    
}
