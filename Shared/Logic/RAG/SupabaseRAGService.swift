//
//  SupabaseRAGService.swift
//  Genie
//
//  RAG Service using Supabase Vector Database (pgvector)
//

import Foundation
import Combine

// MARK: - Supabase Vector Store Client

@MainActor
final class SupabaseRAGService: ObservableObject {

    static let shared = SupabaseRAGService()

    // MARK: - Configuration

    struct Configuration {
        var endpointURL: String // Your custom RAG endpoint
        var apiKey: String
        var embeddingModel: String = "text-embedding-3-small"
        var matchCount: Int = 5
        var matchThreshold: Float = 0.7

        // Legacy support - if you have Supabase URL directly
        var supabaseURL: String?
        var supabaseKey: String?
        var rpcName: String = "match_documents"
    }

    var configuration: Configuration?

    // MARK: - Published State

    @Published var isSearching = false
    @Published var lastQuery: String = ""
    @Published var lastResults: [KnowledgeSearchResult] = []

    // MARK: - Dependencies

    private let embeddingService = EmbeddingService.shared

    private init() {}

    // MARK: - Configure

    /// Configure with your custom RAG endpoint
    func configure(endpointURL: String, apiKey: String) {
        configuration = Configuration(
            endpointURL: endpointURL,
            apiKey: apiKey
        )

        // Configure embedding service
        embeddingService.configuration = EmbeddingService.Configuration(
            provider: .openAI,
            apiKey: apiKey,
            model: "text-embedding-3-small"
        )
    }

    /// Configure with Supabase directly (if you want raw DB access)
    func configureSupabase(supabaseURL: String, supabaseKey: String, rpcName: String = "match_documents") {
        configuration = Configuration(
            endpointURL: "\(supabaseURL)/rest/v1/rpc/\(rpcName)",
            apiKey: supabaseKey,
            supabaseURL: supabaseURL,
            supabaseKey: supabaseKey,
            rpcName: rpcName
        )

        embeddingService.configuration = EmbeddingService.Configuration(
            provider: .openAI,
            apiKey: supabaseKey,
            model: "text-embedding-3-small"
        )
    }

    // MARK: - Search Knowledge Base

    /// Search using your custom RAG endpoint
    func search(query: String) async throws -> [KnowledgeSearchResult] {
        guard let config = configuration else {
            throw NSError(domain: "SupabaseRAGService", code: -1, userInfo: [NSLocalizedDescriptionKey: "RAG service not configured"])
        }

        isSearching = true
        lastQuery = query
        defer { isSearching = false }

        // Call your custom endpoint - it handles embedding + search server-side
        let results = try await searchCustomEndpoint(query: query, config: config)

        lastResults = results
        return results
    }

    // MARK: - Search Custom Endpoint

    private func searchCustomEndpoint(query: String, config: Configuration) async throws -> [KnowledgeSearchResult] {
        guard let url = URL(string: config.endpointURL) else {
            throw NSError(domain: "SupabaseRAGService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid endpoint URL"])
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Send query to your endpoint - your server handles embedding + vector search
        let requestBody: [String: Any] = [
            "query": query,
            "match_count": config.matchCount,
            "match_threshold": Float(config.matchThreshold)
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            let errorData = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw NSError(domain: "SupabaseRAGService", code: -1, userInfo: [NSLocalizedDescriptionKey: "RAG endpoint error: \(errorData)"])
        }

        // Parse your response format
        let decoder = JSONDecoder()
        let chunks = try decoder.decode([SupabaseKnowledgeChunk].self, from: data)

        return chunks.map { chunk in
            KnowledgeSearchResult(
                chunk: KnowledgeChunk(
                    id: chunk.id,
                    content: chunk.content,
                    source: chunk.source ?? "Knowledge Base",
                    sourceType: parseSourceType(chunk.sourceType),
                    metadata: chunk.metadata ?? [:],
                    embedding: nil
                ),
                score: chunk.similarity ?? 1.0,
                highlights: extractHighlights(query: query, chunk: chunk.content)
            )
        }
    }

    // MARK: - Generate Query Embedding (for local fallback)

    private func generateQueryEmbedding(query: String) async throws -> [Float] {
        guard let config = configuration else {
            throw NSError(domain: "SupabaseRAGService", code: -1, userInfo: [NSLocalizedDescriptionKey: "RAG service not configured"])
        }

        let embeddings = try await embeddingService.fetchOpenAIEmbeddings(
            texts: [query],
            config: EmbeddingService.Configuration(
                provider: .openAI,
                apiKey: config.apiKey,
                model: config.embeddingModel
            )
        )

        guard let embedding = embeddings.first else {
            throw NSError(domain: "SupabaseRAGService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to generate embedding"])
        }

        return embedding
    }

    // MARK: - Direct Supabase RPC (if needed for raw DB access)

    private func searchSimilarChunks(embedding: [Float], config: Configuration) async throws -> [KnowledgeSearchResult] {
        // Only used if you have direct Supabase RPC access
        let rpcName = config.rpcName
        let urlString = (config.supabaseURL ?? config.endpointURL) + "/rest/v1/rpc/\(rpcName)"

        guard let url = URL(string: urlString) else {
            throw NSError(domain: "SupabaseRAGService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid Supabase URL"])
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("apikey", forHTTPHeaderField: config.apiKey)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Build request body
        let requestBody: [String: Any] = [
            "query_embedding": embedding,
            "match_count": config.matchCount,
            "match_threshold": config.matchThreshold
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        // Execute request
        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            let errorData = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw NSError(domain: "SupabaseRAGService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Supabase error: \(errorData)"])
        }

        // Parse response
        let decoder = JSONDecoder()
        let chunks = try decoder.decode([SupabaseKnowledgeChunk].self, from: data)

        // Convert to search results
        return chunks.map { chunk in
            KnowledgeSearchResult(
                chunk: KnowledgeChunk(
                    id: chunk.id,
                    content: chunk.content,
                    source: chunk.source ?? "Unknown",
                    sourceType: parseSourceType(chunk.sourceType),
                    metadata: chunk.metadata ?? [:],
                    embedding: nil
                ),
                score: chunk.similarity ?? 0,
                highlights: extractHighlights(query: lastQuery, chunk: chunk.content)
            )
        }
    }

    // MARK: - Helpers

    private func parseSourceType(_ type: String?) -> KnowledgeChunk.SourceType {
        guard let type = type else { return .text }
        switch type.lowercased() {
        case "pdf": return .pdf
        case "website": return .website
        case "youtube": return .youtube
        case "faq": return .faq
        default: return .text
        }
    }

    private func extractHighlights(query: String, chunk: String) -> [String] {
        let queryWords = query.lowercased().components(separatedBy: .whitespacesAndNewlines).filter { $0.count > 3 }
        var highlights: [String] = []

        for word in queryWords {
            if chunk.lowercased().contains(word.lowercased()) {
                if let range = chunk.lowercased().range(of: word.lowercased()) {
                    let start = chunk.index(range.lowerBound, offsetBy: -50, limitedBy: chunk.startIndex) ?? chunk.startIndex
                    let end = chunk.index(range.upperBound, offsetBy: 50, limitedBy: chunk.endIndex) ?? chunk.endIndex
                    let snippet = String(chunk[start..<end]).trimmingCharacters(in: .whitespacesAndNewlines)
                    highlights.append("...\(snippet)...")
                }
            }
        }

        return Array(Set(highlights)).prefix(3).map { $0 }
    }

    // MARK: - Knowledge Retrieval for Gemini

    /// Retrieve relevant knowledge and format for Gemini context
    func retrieveKnowledgeForGemini(query: String, maxResults: Int = 3) async -> String {
        guard let config = configuration, !config.apiKey.isEmpty else {
            return ""
        }

        do {
            let results = try await search(query: query)
            let topResults = Array(results.prefix(maxResults))

            if topResults.isEmpty {
                return ""
            }

            var context = "\n--- Relevant Knowledge from FlightScope Database ---\n"

            for (index, result) in topResults.enumerated() {
                context += "\n[Source \(index + 1): \(result.chunk.source)]\n"
                context += "\(result.chunk.content)\n"

                if !result.highlights.isEmpty {
                    context += "Key excerpts: \(result.highlights.joined(separator: "; "))\n"
                }

                context += "\n"
            }

            context += "--- End of Knowledge Base ---\n"

            return context

        } catch {
            print("Failed to retrieve knowledge: \(error)")
            return ""
        }
    }

    /// Get enhanced system prompt with RAG context
    func getEnhancedSystemPrompt(basePrompt: String, query: String) async -> String {
        let knowledgeContext = await retrieveKnowledgeForGemini(query: query)

        if knowledgeContext.isEmpty {
            return basePrompt
        }

        return """
        \(basePrompt)

        You have access to the FlightScope knowledge base with comprehensive product information, FAQs, and support documentation.

        When answering questions about FlightScope products (especially Mevo Gen2), use the information from the knowledge base. Always cite your sources when providing product-specific information.

        \(knowledgeContext)

        Instructions for using knowledge base:
        - When product information is available in the knowledge base, use it
        - Always mention the source when providing specific product details
        - For general golf questions not covered in the knowledge base, you can use your training data
        - If unsure about a specific product feature, recommend checking FlightScope.com or contacting support
        """
    }

    // MARK: - Health Check

    /// Check if RAG service connection is working
    func healthCheck() async throws -> Bool {
        guard let config = configuration else {
            throw NSError(domain: "SupabaseRAGService", code: -1, userInfo: [NSLocalizedDescriptionKey: "RAG service not configured"])
        }

        guard let url = URL(string: config.endpointURL) else {
            throw NSError(domain: "SupabaseRAGService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid endpoint URL"])
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Send a minimal test query
        let requestBody: [String: Any] = [
            "query": "test",
            "match_count": 1,
            "match_threshold": 0.0
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        let (_, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NSError(domain: "SupabaseRAGService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])
        }

        return (200...299).contains(httpResponse.statusCode)
    }
}

// MARK: - Supabase Knowledge Chunk Model

struct SupabaseKnowledgeChunk: Codable {
    let id: String
    let content: String
    let source: String?
    let sourceType: String?
    let metadata: [String: String]?
    let embedding: [Float]?
    let similarity: Float?

    enum CodingKeys: String, CodingKey {
        case id, content, source, sourceType, metadata, embedding, similarity
    }
}
