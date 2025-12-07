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
        
        Settings {
            SettingsView()
        }
        
    }
    
}
