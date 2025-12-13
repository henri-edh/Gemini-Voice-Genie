//
//  AgentConfiguration.swift
//  Genie
//
//  Created by John Bean on 12/13/25.
//

import Foundation

// MARK: - Agent Mode

enum AgentMode: String, CaseIterable, Identifiable {
    case search = "search"
    case customerService = "customer_service"
    case coding = "coding"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
            case .search:
                return "Search Agent"
            case .customerService:
                return "Customer Service"
            case .coding:
                return "Coding Agent"
        }
    }
    
    var icon: String {
        switch self {
            case .search:
                return "magnifyingglass"
            case .customerService:
                return "person.crop.circle.badge.questionmark"
            case .coding:
                return "chevron.left.forwardslash.chevron.right"
        }
    }
}

// MARK: - Agent Configuration

struct AgentConfiguration {
    let mode: AgentMode
    
    var systemPrompt: String {
        switch mode {
            case .search:
                return "You are a helpful and compliant AI assistant"
                
            case .customerService:
                return """
            You are an Apple customer service representative. Help customers with their Apple products, orders, and account issues. Be professional, friendly, and solution-oriented.
            
            Use the available tools to:
            - Look up customer information by ID or email
            - Update customer details when requested
            - Search for product images to show customers
            - Display relevant images in the panel
            
            Always confirm changes with the customer before making updates.
            """
                
            case .coding:
                return """
            You are a web development assistant. Help users build HTML pages by editing the live preview.
            
            Use the update_html tool to modify the page content. When the user describes what they want, generate complete HTML with inline CSS styling.
            
            Start with a basic HTML structure and iteratively improve based on user feedback.
            """
        }
    }
    
    /// Returns tool declarations for the Gemini API based on agent mode
    func getToolDeclarations(xaiNonBlocking: Bool) -> [GeminiSessionConfig.Tool.FunctionDeclaration] {
        let behavior = xaiNonBlocking ? "NON_BLOCKING" : nil
        
        switch mode {
            case .search:
                // Search agent uses the existing search tools configured in settings
                return []
                
            case .customerService:
                return getCustomerServiceTools(behavior: behavior)
                
            case .coding:
                return getCodingTools(behavior: behavior)
        }
    }
    
    private func getCustomerServiceTools(behavior: String?) -> [GeminiSessionConfig.Tool.FunctionDeclaration] {
        return [
            // Customer lookup tool
            GeminiSessionConfig.Tool.FunctionDeclaration(
                name: "lookup_customer",
                description: "Look up customer information by customer ID or email address. Returns customer details including name, email, phone, address, membership status, and order history.",
                parameters: GeminiSessionConfig.Tool.FunctionDeclaration.Parameters(
                    type: "object",
                    properties: [
                        "query": GeminiSessionConfig.Tool.FunctionDeclaration.Parameters.Property(
                            type: "string",
                            description: "Customer ID or email address to search for"
                        )
                    ],
                    required: ["query"]
                ),
                behavior: behavior
            ),
            
            // Customer update tool
            GeminiSessionConfig.Tool.FunctionDeclaration(
                name: "update_customer",
                description: "Update customer information. Can update name, email, phone, address, or membership status.",
                parameters: GeminiSessionConfig.Tool.FunctionDeclaration.Parameters(
                    type: "object",
                    properties: [
                        "customer_id": GeminiSessionConfig.Tool.FunctionDeclaration.Parameters.Property(
                            type: "string",
                            description: "The customer ID to update"
                        ),
                        "field": GeminiSessionConfig.Tool.FunctionDeclaration.Parameters.Property(
                            type: "string",
                            description: "The field to update: name, email, phone, address, or membership_status"
                        ),
                        "value": GeminiSessionConfig.Tool.FunctionDeclaration.Parameters.Property(
                            type: "string",
                            description: "The new value for the field"
                        )
                    ],
                    required: ["customer_id", "field", "value"]
                ),
                behavior: behavior
            ),
            
            // Image search tool
            GeminiSessionConfig.Tool.FunctionDeclaration(
                name: "search_images",
                description: "Search for product images related to Apple products. Returns a list of image URLs.",
                parameters: GeminiSessionConfig.Tool.FunctionDeclaration.Parameters(
                    type: "object",
                    properties: [
                        "query": GeminiSessionConfig.Tool.FunctionDeclaration.Parameters.Property(
                            type: "string",
                            description: "Search query for images (e.g., 'iPhone 15 Pro')"
                        )
                    ],
                    required: ["query"]
                ),
                behavior: behavior
            ),
            
            // Display image tool
            GeminiSessionConfig.Tool.FunctionDeclaration(
                name: "display_image",
                description: "Display an image in the customer service panel. Use this to show product images to the customer.",
                parameters: GeminiSessionConfig.Tool.FunctionDeclaration.Parameters(
                    type: "object",
                    properties: [
                        "url": GeminiSessionConfig.Tool.FunctionDeclaration.Parameters.Property(
                            type: "string",
                            description: "The URL of the image to display"
                        ),
                        "title": GeminiSessionConfig.Tool.FunctionDeclaration.Parameters.Property(
                            type: "string",
                            description: "Optional title/caption for the image"
                        )
                    ],
                    required: ["url"]
                ),
                behavior: behavior
            )
        ]
    }
    
    private func getCodingTools(behavior: String?) -> [GeminiSessionConfig.Tool.FunctionDeclaration] {
        return [
            // HTML update tool
            GeminiSessionConfig.Tool.FunctionDeclaration(
                name: "update_html",
                description: "Update the HTML content of the preview window. Provide complete HTML including doctype, head, and body. Use inline CSS for styling.",
                parameters: GeminiSessionConfig.Tool.FunctionDeclaration.Parameters(
                    type: "object",
                    properties: [
                        "html": GeminiSessionConfig.Tool.FunctionDeclaration.Parameters.Property(
                            type: "string",
                            description: "The complete HTML content to display"
                        )
                    ],
                    required: ["html"]
                ),
                behavior: behavior
            )
        ]
    }
}
