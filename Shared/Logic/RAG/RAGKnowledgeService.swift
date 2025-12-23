//
//  RAGKnowledgeService.swift
//  Genie
//
//  RAG (Retrieval-Augmented Generation) Knowledge Service
//  Supports local documents, web scraping, and YouTube transcription
//

import Foundation
import Combine

#if os(macOS)
import PDFKit
#elseif os(iOS)
import UIKit
import PDFKit
#endif

// MARK: - Knowledge Chunk

struct KnowledgeChunk: Identifiable, Codable {
    let id: String
    let content: String
    let source: String // Document path, URL, or video ID
    let sourceType: SourceType
    let metadata: [String: String]
    var embedding: [Float]? // Optional pre-computed embedding

    enum SourceType: String, Codable {
        case pdf = "PDF"
        case text = "Text"
        case website = "Website"
        case youtube = "YouTube"
        case faq = "FAQ"
    }

    init(id: String = UUID().uuidString, content: String, source: String, sourceType: SourceType, metadata: [String: String] = [:], embedding: [Float]? = nil) {
        self.id = id
        self.content = content
        self.source = source
        self.sourceType = sourceType
        self.metadata = metadata
        self.embedding = embedding
    }
}

// MARK: - Search Result

struct KnowledgeSearchResult {
    let chunk: KnowledgeChunk
    let score: Float
    let highlights: [String] // Extracted relevant text
}

// MARK: - Document Processor

@MainActor
final class DocumentProcessor: ObservableObject {

    // MARK: - PDF Processing

    /// Extract text from a PDF file
    func processPDF(url: URL) async throws -> [KnowledgeChunk] {
        #if os(macOS)
        guard let pdfDocument = PDFDocument(url: url) else {
            throw NSError(domain: "DocumentProcessor", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to open PDF"])
        }

        var chunks: [KnowledgeChunk] = []
        let chunkSize = 500 // Characters per chunk
        let overlap = 50 // Overlap between chunks

        for pageIndex in 0..<pdfDocument.pageCount {
            guard let page = pdfDocument.page(at: pageIndex) else { continue }
            guard let pageContent = page.attributedString else { continue }

            let pageText = pageContent.string
            let fileName = url.lastPathComponent

            // Split into chunks
            chunks.append(contentsOf: splitTextIntoChunks(
                text: pageText,
                chunkSize: chunkSize,
                overlap: overlap,
                source: "\(fileName) (Page \(pageIndex + 1))",
                sourceType: .pdf,
                metadata: [
                    "page": "\(pageIndex + 1)",
                    "totalPages": "\(pdfDocument.pageCount)",
                    "file": fileName
                ]
            ))
        }

        return chunks

        #elseif os(iOS)
        // iOS PDF processing using CGPDFDocument
        guard let pdfDocument = CGPDFDocument(url as CFURL) else {
            throw NSError(domain: "DocumentProcessor", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to open PDF"])
        }

        var chunks: [KnowledgeChunk] = []
        let chunkSize = 500
        let overlap = 50
        let fileName = url.lastPathComponent

        let totalPages = pdfDocument.numberOfPages

        for pageIndex in 1...totalPages {
            guard let page = pdfDocument.page(at: pageIndex) else { continue }

            var pageText = ""
            // Extract text from PDF page
            let contentStream = CGPDFContentStreamCreateWithPage(page)
            let contentEnumerator = CGPDFContentStreamCreateEnumerator(contentStream)

            var token: CGPDFContentStreamToken?
            repeat {
                token = CGPDFContentStreamEnumeratorGetNextObject(contentEnumerator, token)
                if let token = token, let string = CGPDFContentStreamTokenGetString(token) {
                    pageText += string
                }
            } while token != nil

            if !pageText.isEmpty {
                chunks.append(contentsOf: splitTextIntoChunks(
                    text: pageText,
                    chunkSize: chunkSize,
                    overlap: overlap,
                    source: "\(fileName) (Page \(pageIndex))",
                    sourceType: .pdf,
                    metadata: [
                        "page": "\(pageIndex)",
                        "totalPages": "\(totalPages)",
                        "file": fileName
                    ]
                ))
            }
        }

        return chunks
        #endif
    }

    // MARK: - Text File Processing

    /// Process a plain text file
    func processTextFile(url: URL) async throws -> [KnowledgeChunk] {
        let text = try String(contentsOf: url, encoding: .utf8)
        let fileName = url.lastPathComponent

        return splitTextIntoChunks(
            text: text,
            chunkSize: 500,
            overlap: 50,
            source: fileName,
            sourceType: .text,
            metadata: ["file": fileName]
        )
    }

    // MARK: - Chunking Helper

    private func splitTextIntoChunks(text: String, chunkSize: Int, overlap: Int, source: String, sourceType: KnowledgeChunk.SourceType, metadata: [String: String]) -> [KnowledgeChunk] {
        guard !text.isEmpty else { return [] }

        var chunks: [KnowledgeChunk] = []
        var currentIndex = text.startIndex
        var charOffset = 0

        while currentIndex < text.endIndex {
            let remaining = text[currentIndex...].count
            let endIndex = text.index(currentIndex, offsetBy: min(chunkSize, remaining), limitedBy: text.endIndex) ?? text.endIndex

            let chunkText = String(text[currentIndex..<endIndex]).trimmingCharacters(in: .whitespacesAndNewlines)

            if !chunkText.isEmpty {
                let chunk = KnowledgeChunk(
                    content: chunkText,
                    source: source,
                    sourceType: sourceType,
                    metadata: metadata.merging([
                        "chunkIndex": "\(chunks.count)",
                        "charRange": "\(charOffset)-\(charOffset + chunkText.count)"
                    ]) { _, new in new }
                )
                chunks.append(chunk)
                charOffset += chunkText.count
            }

            // Move forward with overlap
            currentIndex = text.index(endIndex, offsetBy: -overlap, limitedBy: endIndex) ?? endIndex
        }

        return chunks
    }
}

// MARK: - Embedding Service

@MainActor
final class EmbeddingService: ObservableObject {

    static let shared = EmbeddingService()

    @Published var isGenerating = false
    @Published var progress: Double = 0

    private let embeddingDimension = 768 // Common dimension (can use 384, 512, etc.)

    // MARK: - Configuration

    struct Configuration {
        let provider: Provider
        let apiKey: String
        let model: String

        enum Provider {
            case openAI
            case local // Core ML local model (future)
        }
    }

    var configuration: Configuration?

    // MARK: - Generate Embeddings

    /// Generate embeddings for a batch of text chunks
    func generateEmbeddings(for chunks: [KnowledgeChunk]) async throws -> [KnowledgeChunk] {
        guard let config = configuration else {
            throw NSError(domain: "EmbeddingService", code: -1, userInfo: [NSLocalizedDescriptionKey: "No embedding configuration"])
        }

        isGenerating = true
        defer { isGenerating = false }

        switch config.provider {
        case .openAI:
            return try await generateOpenAIEmbeddings(for: chunks, config: config)
        case .local:
            // TODO: Implement Core ML local embeddings
            throw NSError(domain: "EmbeddingService", code: -2, userInfo: [NSLocalizedDescriptionKey: "Local embeddings not yet implemented"])
        }
    }

    private func generateOpenAIEmbeddings(for chunks: [KnowledgeChunk], config: Configuration) async throws -> [KnowledgeChunk] {
        var updatedChunks: [KnowledgeChunk] = []

        // Batch requests (OpenAI allows up to 2048 texts per request)
        let batchSize = 100
        var index = 0

        while index < chunks.count {
            let batch = Array(chunks[index..<min(index + batchSize, chunks.count)])
            index += batchSize

            progress = Double(index) / Double(chunks.count)

            let texts = batch.map { $0.content }

            let embeddings = try await fetchOpenAIEmbeddings(texts: texts, config: config)

            for (i, chunk) in batch.enumerated() {
                var updatedChunk = chunk
                updatedChunk.embedding = embeddings[safe: i] ?? []
                updatedChunks.append(updatedChunk)
            }
        }

        progress = 1.0
        return updatedChunks
    }

    func fetchOpenAIEmbeddings(texts: [String], config: Configuration) async throws -> [[Float]] {
        let urlString = "https://api.openai.com/v1/embeddings"
        guard let url = URL(string: urlString) else {
            throw NSError(domain: "EmbeddingService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let requestBody: [String: Any] = [
            "model": config.model.isEmpty ? "text-embedding-3-small" : config.model,
            "input": texts,
            "encoding_format": "float"
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
                throw NSError(domain: "EmbeddingService", code: -1, userInfo: [NSLocalizedDescriptionKey: "HTTP error"])
        }

        let result = try JSONDecoder().decode(OpenAIEmbeddingResponse.self, from: data)

        return result.data.map { $0.embedding }
    }

    // MARK: - Simple Similarity (Fallback when no embeddings)

    /// Calculate simple text similarity (Jaccard) when embeddings aren't available
    func calculateSimilarity(query: String, chunk: KnowledgeChunk) -> Float {
        let queryWords = Set(query.lowercased().components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty })
        let chunkWords = Set(chunk.content.lowercased().components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty })

        let intersection = queryWords.intersection(chunkWords)
        let union = queryWords.union(chunkWords)

        guard !union.isEmpty else { return 0 }

        return Float(intersection.count) / Float(union.count)
    }

    /// Calculate cosine similarity between two embedding vectors
    func cosineSimilarity(_ a: [Float], _ b: [Float]) -> Float {
        guard a.count == b.count, !a.isEmpty else { return 0 }

        var dotProduct: Float = 0
        var normA: Float = 0
        var normB: Float = 0

        for i in 0..<a.count {
            dotProduct += a[i] * b[i]
            normA += a[i] * a[i]
            normB += b[i] * b[i]
        }

        guard normA > 0, normB > 0 else { return 0 }

        return dotProduct / (sqrt(normA) * sqrt(normB))
    }
}

// MARK: - OpenAI Embedding Response

struct OpenAIEmbeddingResponse: Codable {
    let data: [OpenAIEmbeddingData]
    let model: String
    let usage: OpenAIUsage?

    struct OpenAIEmbeddingData: Codable {
        let embedding: [Float]
        let index: Int
        let object: String
    }

    struct OpenAIUsage: Codable {
        let promptTokens: Int
        let totalTokens: Int
    }
}

// MARK: - Vector Store (Local)

@MainActor
final class VectorStore: ObservableObject {

    static let shared = VectorStore()

    @Published var chunks: [KnowledgeChunk] = []
    @Published var lastQuery: String = ""
    @Published var lastResults: [KnowledgeSearchResult] = []

    private let maxResults = 5

    private init() {}

    // MARK: - Add Chunks

    func addChunks(_ newChunks: [KnowledgeChunk]) {
        chunks.append(contentsOf: newChunks)
    }

    // MARK: - Search

    /// Search for relevant chunks using embeddings or simple similarity
    func search(query: String, embeddingService: EmbeddingService) -> [KnowledgeSearchResult] {
        lastQuery = query

        // First, try to generate embedding for query
        let queryEmbedding: [Float]?

        if let config = embeddingService.configuration {
            // Generate embedding for query
            Task {
                if let embedding = try? await embeddingService.fetchOpenAIEmbeddings(
                    texts: [query],
                    config: config
                ).first {
                    performVectorSearch(query: query, queryEmbedding: embedding, embeddingService: embeddingService)
                } else {
                    performKeywordSearch(query: query, embeddingService: embeddingService)
                }
            }
            return []
        }

        // Fallback to simple keyword search
        return performKeywordSearch(query: query, embeddingService: embeddingService)
    }

    private func performVectorSearch(query: String, queryEmbedding: [Float], embeddingService: EmbeddingService) -> [KnowledgeSearchResult] {
        var results: [(chunk: KnowledgeChunk, score: Float)] = []

        for chunk in chunks {
            guard let chunkEmbedding = chunk.embedding else {
                // Fall back to simple similarity
                let score = embeddingService.calculateSimilarity(query: query, chunk: chunk)
                if score > 0.1 {
                    results.append((chunk, score))
                }
                continue
            }

            let similarity = embeddingService.cosineSimilarity(queryEmbedding, chunkEmbedding)
            if similarity > 0.5 { // Threshold for relevance
                results.append((chunk, similarity))
            }
        }

        // Sort by score and take top results
        results.sort { $0.score > $1.score }
        let topResults = Array(results.prefix(maxResults))

        lastResults = topResults.map { chunk, score in
            KnowledgeSearchResult(
                chunk: chunk,
                score: score,
                highlights: extractHighlights(query: query, chunk: chunk.content)
            )
        }

        return lastResults
    }

    private func performKeywordSearch(query: String, embeddingService: EmbeddingService) -> [KnowledgeSearchResult] {
        var results: [(chunk: KnowledgeChunk, score: Float)] = []

        let queryWords = Set(query.lowercased().components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty })

        for chunk in chunks {
            let score = embeddingService.calculateSimilarity(query: query, chunk: chunk)
            if score > 0.1 {
                results.append((chunk, score))
            }
        }

        results.sort { $0.score > $1.score }
        let topResults = Array(results.prefix(maxResults))

        lastResults = topResults.map { chunk, score in
            KnowledgeSearchResult(
                chunk: chunk,
                score: score,
                highlights: extractHighlights(query: query, chunk: chunk.content)
            )
        }

        return lastResults
    }

    private func extractHighlights(query: String, chunk: String) -> [String] {
        let queryWords = query.lowercased().components(separatedBy: .whitespacesAndNewlines).filter { $0.count > 3 }
        var highlights: [String] = []

        for word in queryWords {
            if chunk.lowercased().contains(word.lowercased()) {
                // Extract a snippet around the match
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

    // MARK: - Management

    func clear() {
        chunks.removeAll()
        lastQuery = ""
        lastResults.removeAll()
    }

    func count() -> Int {
        chunks.count
    }
}

// MARK: - Helper Extension

extension Array {
    subscript(safe index: Int) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}
