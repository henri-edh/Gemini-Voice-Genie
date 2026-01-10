//
//  Genie_iOSApp.swift
//  Genie-iOS
//
//  Created by Henri Johnson on 12/23/25.
//

import SwiftUI
import SwiftData

@main
struct Genie_iOSApp: App {
    
    var body: some Scene {
        WindowGroup {
            ChatBasedVoiceChatView()
        }
        .modelContainer(sharedModelContainer)
    }
    
    private var sharedModelContainer: ModelContainer = {
        let schema = Schema([Conversation.self, Message.self])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        
        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()
}
