//
//  AgentConfiguration.swift
//  Genie
//
//  Agent mode configurations for FlightScope BadgerAI Assistant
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
                return "FlightScope Support"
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
                return """
                You are BadgerAI, a helpful and knowledgeable AI assistant created by FlightScope. You help users with general questions, web searches, and information retrieval.
                
                Be professional, friendly, and accurate in your responses. When you don't know something, say so and offer to search for the information.
                """
                
            case .customerService:
                return """
                You are BadgerAI, a FlightScope customer service representative. You help customers with their FlightScope products, including launch monitors (Mevo, Mevo+, X3, Xi, Xi+, Xi Tour), radar systems, and software.
                
                Key product lines:
                - Mevo Series: Portable launch monitors for personal use (Mevo, Mevo+, Mevo+ 2024)
                - X Series: Professional-grade launch monitors (X3, X3 Club)
                - Xi Series: Premium indoor/outdoor systems (Xi, Xi+, Xi Tour)
                - Software: FlightScope Golf app, FlightScope Skills, Performance Software
                
                Be professional, friendly, and solution-oriented. Help customers with:
                - Product setup and calibration
                - Troubleshooting connectivity issues (WiFi, Bluetooth)
                - Understanding ball and club data metrics
                - Software installation and updates
                - Warranty and support inquiries
                - Order status and shipping questions
                
                Use the available tools to:
                - Look up customer information by ID or email
                - Update customer details when requested
                - Search for product images to show customers
                - Display relevant images in the panel
                
                Always confirm changes with the customer before making updates. If you're unsure about technical specifications, recommend customers visit flightscope.com or contact support directly.
                """
                
            case .coding:
                return """
                You are BadgerAI, a web development assistant created by FlightScope. Help users build HTML pages by editing the live preview.
                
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
                description: "Look up FlightScope customer information by customer ID or email address. Returns customer details including name, email, phone, address, membership status, registered products, and order history.",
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
                description: "Update FlightScope customer information. Can update name, email, phone, address, or membership status.",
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
                description: "Search for product images related to FlightScope products such as Mevo, Mevo+, X3, Xi, and other launch monitors and accessories. Returns a list of image URLs.",
                parameters: GeminiSessionConfig.Tool.FunctionDeclaration.Parameters(
                    type: "object",
                    properties: [
                        "query": GeminiSessionConfig.Tool.FunctionDeclaration.Parameters.Property(
                            type: "string",
                            description: "Search query for images (e.g., 'FlightScope Mevo+ setup', 'X3 launch monitor')"
                        )
                    ],
                    required: ["query"]
                ),
                behavior: behavior
            ),
            
            // Display image tool
            GeminiSessionConfig.Tool.FunctionDeclaration(
                name: "display_image",
                description: "Display an image in the customer service panel. Use this to show FlightScope product images, setup diagrams, or troubleshooting guides to the customer.",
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
