//
//  XAISearchService.swift
//  Genie
//
//  Created by John Bean on 12/9/25.
//

import Foundation

// MARK: - xAI API Models

struct XAIRequest: Encodable {
    let model: String
    let input: [XAIMessage]
    let tools: [XAITool]
    
    struct XAIMessage: Encodable {
        let role: String
        let content: String
    }
    
    struct XAITool: Encodable {
        let type: String
        let filters: XAISearchFilters?
        let enableImageUnderstanding: Bool?
        let enableVideoUnderstanding: Bool?
        
        enum CodingKeys: String, CodingKey {
            case type
            case filters
            case enableImageUnderstanding = "enable_image_understanding"
            case enableVideoUnderstanding = "enable_video_understanding"
        }
        
        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(type, forKey: .type)
            
            // Only encode filters if they have actual values
            if let filters = filters, filters.hasValues {
                try container.encode(filters, forKey: .filters)
            }
            
            // Encode image/video understanding at top level if not in filters
            if let enableImage = enableImageUnderstanding {
                try container.encode(enableImage, forKey: .enableImageUnderstanding)
            }
            if let enableVideo = enableVideoUnderstanding {
                try container.encode(enableVideo, forKey: .enableVideoUnderstanding)
            }
        }
    }
}

struct XAISearchFilters: Encodable {
    // Web search filters
    let allowedDomains: [String]?
    let excludedDomains: [String]?
    
    // X search filters
    let allowedXHandles: [String]?
    let excludedXHandles: [String]?
    let fromDate: String?
    let toDate: String?
    
    enum CodingKeys: String, CodingKey {
        case allowedDomains = "allowed_domains"
        case excludedDomains = "excluded_domains"
        case allowedXHandles = "allowed_x_handles"
        case excludedXHandles = "excluded_x_handles"
        case fromDate = "from_date"
        case toDate = "to_date"
    }
    
    var hasValues: Bool {
        return (allowedDomains?.isEmpty == false) ||
        (excludedDomains?.isEmpty == false) ||
        (allowedXHandles?.isEmpty == false) ||
        (excludedXHandles?.isEmpty == false) ||
        fromDate != nil ||
        toDate != nil
    }
}

struct XAIResponse: Decodable {
    let output: [OutputItem]?
    let usage: Usage?
    
    struct OutputItem: Decodable {
        let type: String?
        let role: String?
        let content: [ContentItem]?
        let status: String?
        
        struct ContentItem: Decodable {
            let type: String?
            let text: String?
            let annotations: [Annotation]?
            
            struct Annotation: Decodable {
                let type: String?
                let url: String?
                let title: String?
                let startIndex: Int?
                let endIndex: Int?
                
                enum CodingKeys: String, CodingKey {
                    case type
                    case url
                    case title
                    case startIndex = "start_index"
                    case endIndex = "end_index"
                }
            }
        }
    }
    
    struct Usage: Decodable {
        let inputTokens: Int?
        let outputTokens: Int?
        let totalTokens: Int?
        
        enum CodingKeys: String, CodingKey {
            case inputTokens = "input_tokens"
            case outputTokens = "output_tokens"
            case totalTokens = "total_tokens"
        }
    }
}

// MARK: - Search Result Models

struct SearchResult {
    let content: String
    let citations: [Citation]
    
    struct Citation {
        let url: String
        let title: String?
    }
}

// MARK: - XAI Search Service

@MainActor
final class XAISearchService {
    
    private let apiEndpoint = "https://api.x.ai/v1/responses"
    private let model = "grok-4-1-fast"
    
    // MARK: - Public Methods
    
    /// Perform a web search using xAI's agentic search
    func performWebSearch(
        query: String,
        apiKey: String,
        allowedDomains: [String]? = nil,
        excludedDomains: [String]? = nil,
        enableImageUnderstanding: Bool = false
    ) async throws -> SearchResult {
        let filters = XAISearchFilters(
            allowedDomains: allowedDomains,
            excludedDomains: excludedDomains,
            allowedXHandles: nil,
            excludedXHandles: nil,
            fromDate: nil,
            toDate: nil
        )
        
        let tool = XAIRequest.XAITool(
            type: "web_search",
            filters: filters.hasValues ? filters : nil,
            enableImageUnderstanding: enableImageUnderstanding ? true : nil,
            enableVideoUnderstanding: nil
        )
        return try await performSearch(query: query, apiKey: apiKey, tools: [tool])
    }
    
    /// Perform an X (Twitter) search using xAI's agentic search
    func performXSearch(
        query: String,
        apiKey: String,
        allowedHandles: [String]? = nil,
        excludedHandles: [String]? = nil,
        fromDate: String? = nil,
        toDate: String? = nil,
        enableImageUnderstanding: Bool = false,
        enableVideoUnderstanding: Bool = false
    ) async throws -> SearchResult {
        let filters = XAISearchFilters(
            allowedDomains: nil,
            excludedDomains: nil,
            allowedXHandles: allowedHandles,
            excludedXHandles: excludedHandles,
            fromDate: fromDate,
            toDate: toDate
        )
        
        let tool = XAIRequest.XAITool(
            type: "x_search",
            filters: filters.hasValues ? filters : nil,
            enableImageUnderstanding: enableImageUnderstanding ? true : nil,
            enableVideoUnderstanding: enableVideoUnderstanding ? true : nil
        )
        return try await performSearch(query: query, apiKey: apiKey, tools: [tool])
    }
    
    /// Perform a search with both web and X search tools
    func performCombinedSearch(
        query: String,
        apiKey: String,
        webSearchFilters: XAISearchFilters? = nil,
        xSearchFilters: XAISearchFilters? = nil,
        enableImageUnderstanding: Bool = false,
        enableVideoUnderstanding: Bool = false
    ) async throws -> SearchResult {
        var tools: [XAIRequest.XAITool] = []
        
        if let webFilters = webSearchFilters {
            tools.append(XAIRequest.XAITool(
                type: "web_search",
                filters: webFilters.hasValues ? webFilters : nil,
                enableImageUnderstanding: enableImageUnderstanding ? true : nil,
                enableVideoUnderstanding: nil
            ))
        }
        
        if let xFilters = xSearchFilters {
            tools.append(XAIRequest.XAITool(
                type: "x_search",
                filters: xFilters.hasValues ? xFilters : nil,
                enableImageUnderstanding: enableImageUnderstanding ? true : nil,
                enableVideoUnderstanding: enableVideoUnderstanding ? true : nil
            ))
        }
        
        return try await performSearch(query: query, apiKey: apiKey, tools: tools)
    }
    
    // MARK: - Private Methods
    
    private func performSearch(
        query: String,
        apiKey: String,
        tools: [XAIRequest.XAITool]
    ) async throws -> SearchResult {
        guard !apiKey.isEmpty else {
            throw XAIError.missingAPIKey
        }
        
        guard !tools.isEmpty else {
            throw XAIError.noToolsSpecified
        }
        
        // Build the request
        let request = XAIRequest(
            model: model,
            input: [XAIRequest.XAIMessage(role: "user", content: query)],
            tools: tools
        )
        
        // Create URL request
        guard let url = URL(string: apiEndpoint) else {
            throw XAIError.invalidURL
        }
        
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        
        // Encode request body
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        urlRequest.httpBody = try encoder.encode(request)
        
        // Debug: Print request
        if let requestBody = urlRequest.httpBody,
           let requestString = String(data: requestBody, encoding: .utf8) {
            print("xAI Request: \(requestString)")
        }
        
        // Perform the request
        let (data, response) = try await URLSession.shared.data(for: urlRequest)
        
        // Debug: Print response
        if let responseString = String(data: data, encoding: .utf8) {
            print("xAI Response: \(responseString.prefix(500))")
        }
        
        // Check HTTP response
        guard let httpResponse = response as? HTTPURLResponse else {
            throw XAIError.invalidResponse
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            // Try to parse error message
            if let errorString = String(data: data, encoding: .utf8) {
                print("xAI API error: \(errorString)")
            }
            throw XAIError.httpError(statusCode: httpResponse.statusCode)
        }
        
        // Parse response
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let xaiResponse = try decoder.decode(XAIResponse.self, from: data)
        
        // Find the message in the output array
        guard let outputItems = xaiResponse.output else {
            throw XAIError.emptyResponse
        }
        
        // Find the assistant message
        guard let messageItem = outputItems.first(where: { $0.type == "message" && $0.role == "assistant" }) else {
            throw XAIError.noMessageFound
        }
        
        // Extract text from content array
        guard let contentItems = messageItem.content,
              let textContent = contentItems.first(where: { $0.type == "output_text" }),
              let text = textContent.text, !text.isEmpty else {
            throw XAIError.emptyResponse
        }
        
        // Extract citations from annotations
        var citations: [SearchResult.Citation] = []
        if let annotations = textContent.annotations {
            for annotation in annotations {
                if annotation.type == "url_citation",
                   let url = annotation.url {
                    citations.append(SearchResult.Citation(url: url, title: annotation.title))
                }
            }
        }
        
        return SearchResult(content: text, citations: citations)
    }
}

// MARK: - Errors

enum XAIError: LocalizedError {

    case missingAPIKey
    case invalidURL
    case noToolsSpecified
    case invalidResponse
    case httpError(statusCode: Int)
    case emptyResponse
    case noMessageFound
    
    var errorDescription: String? {
        switch self {
            case .missingAPIKey:
                return "xAI API key is required"
            case .invalidURL:
                return "Invalid xAI API URL"
            case .noToolsSpecified:
                return "At least one search tool must be specified"
            case .invalidResponse:
                return "Invalid response from xAI API"
            case .httpError(let statusCode):
                return "xAI API returned error: HTTP \(statusCode)"
            case .emptyResponse:
                return "xAI API returned empty response"
            case .noMessageFound:
                return "No assistant message found in xAI response"
        }
    }
}
