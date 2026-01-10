//
//  ConversationFillerService.swift
//  Genie-iOS
//
//  Service to provide conversational fillers during search operations
//  Improves user experience by maintaining engagement during wait times
//

import Foundation

/// Service that provides context-aware conversation fillers during search operations
struct ConversationFillerService {
    
    // MARK: - Filler Categories
    
    /// Generic search acknowledgment phrases
    private static let genericFillers = [
        "Let me look that up for you.",
        "I'll search for that information.",
        "One moment while I find that.",
        "Let me check on that.",
        "I'm searching for that now.",
        "Let me find that for you."
    ]
    
    /// Web search specific phrases
    private static let webSearchFillers = [
        "Let me search the web for that.",
        "I'll look that up online.",
        "Searching the web for you.",
        "Let me find that information online."
    ]
    
    /// X/Twitter search specific phrases
    private static let xSearchFillers = [
        "Let me check X for recent posts about that.",
        "I'll search X for the latest on that.",
        "Checking social media for that.",
        "Let me see what people are saying about that."
    ]
    
    /// Google Search specific phrases
    private static let googleSearchFillers = [
        "Let me search Google for that.",
        "I'll look that up for you.",
        "Searching for that now.",
        "Let me find the latest information."
    ]
    
    /// Customer lookup specific phrases
    private static let customerLookupFillers = [
        "Let me look up that customer information.",
        "I'm checking our records now.",
        "One moment while I find that account.",
        "Let me pull up those details."
    ]
    
    /// Image search specific phrases
    private static let imageSearchFillers = [
        "Let me find some images for you.",
        "I'll search for product images.",
        "Looking for images now."
    ]
    
    /// Phrases for when search takes longer than expected
    private static let longWaitFillers = [
        "Thanks for waiting.",
        "Still searching...",
        "Almost there.",
        "Just a moment longer."
    ]
    
    /// Phrases when search completes
    private static let completionFillers = [
        "Here's what I found.",
        "I found some information.",
        "Here are the results."
    ]
    
    // MARK: - Public Methods
    
    /// Get a random generic filler phrase
    static func getRandomFiller() -> String {
        return genericFillers.randomElement() ?? "Let me check on that."
    }
    
    /// Get a context-aware filler based on the tool/search type
    /// - Parameter toolName: The name of the tool being executed
    /// - Returns: An appropriate filler phrase
    static func getFiller(for toolName: String) -> String {
        switch toolName.lowercased() {
        case "web_search":
            return webSearchFillers.randomElement() ?? getRandomFiller()
            
        case "x_search":
            return xSearchFillers.randomElement() ?? getRandomFiller()
            
        case "googlesearch", "google_search":
            return googleSearchFillers.randomElement() ?? getRandomFiller()
            
        case "lookup_customer":
            return customerLookupFillers.randomElement() ?? getRandomFiller()
            
        case "search_images":
            return imageSearchFillers.randomElement() ?? getRandomFiller()
            
        default:
            return getRandomFiller()
        }
    }
    
    /// Get a filler for long-running searches
    static func getLongWaitFiller() -> String {
        return longWaitFillers.randomElement() ?? "Still searching..."
    }
    
    /// Get a completion filler
    static func getCompletionFiller() -> String {
        return completionFillers.randomElement() ?? "Here's what I found."
    }
    
    /// Determine if a filler should be spoken based on search duration
    /// - Parameter duration: Time elapsed since search started
    /// - Returns: Optional filler phrase, nil if no filler needed
    static func getFillerForDuration(_ duration: TimeInterval) -> String? {
        if duration > 3.0 {
            return getLongWaitFiller()
        }
        return nil
    }
    
    // MARK: - Search Type Detection
    
    /// Identifies the type of search for better UI feedback
    enum SearchType: String {
        case web = "Web Search"
        case social = "Social Media"
        case google = "Google Search"
        case customer = "Customer Lookup"
        case image = "Image Search"
        case general = "Searching"
        
        var icon: String {
            switch self {
            case .web: return "globe"
            case .social: return "at"
            case .google: return "magnifyingglass"
            case .customer: return "person.crop.circle"
            case .image: return "photo"
            case .general: return "magnifyingglass"
            }
        }
    }
    
    /// Get the search type from a tool name
    static func getSearchType(for toolName: String) -> SearchType {
        switch toolName.lowercased() {
        case "web_search":
            return .web
        case "x_search":
            return .social
        case "googlesearch", "google_search":
            return .google
        case "lookup_customer":
            return .customer
        case "search_images":
            return .image
        default:
            return .general
        }
    }
}
