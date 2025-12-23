//
//  YouTubeTranscriber.swift
//  Genie
//
//  YouTube transcription and translation service
//

import Foundation
import Combine

// MARK: - YouTube Transcriber

@MainActor
final class YouTubeTranscriber: ObservableObject {

    static let shared = YouTubeTranscriber()

    @Published var isTranscribing = false
    @Published var currentVideo: String = ""
    @Published var progress: Double = 0

    private init() {}

    // MARK: - Configuration

    struct Configuration {
        let useAssemblyAI: Bool
        let assemblyAPIKey: String?

        static let `default` = Configuration(useAssemblyAI: false, assemblyAPIKey: nil)
    }

    var configuration: Configuration = .default

    // MARK: - Transcribe Video

    /// Transcribe a YouTube video and return knowledge chunks
    func transcribe(videoID: String) async throws -> [KnowledgeChunk] {
        isTranscribing = true
        currentVideo = videoID
        defer { isTranscribing = false }

        let videoURL = "https://www.youtube.com/watch?v=\(videoID)"

        if configuration.useAssemblyAI, let apiKey = configuration.assemblyAPIKey {
            // Use AssemblyAI for transcription
            return try await transcribeWithAssemblyAI(videoID: videoID, apiKey: apiKey)
        } else {
            // Fallback: Extract video metadata and description
            return try await extractVideoMetadata(videoID: videoID)
        }
    }

    // MARK: - AssemblyAI Transcription

    private func transcribeWithAssemblyAI(videoID: String, apiKey: String) async throws -> [KnowledgeChunk] {
        // Download YouTube video audio
        let videoURL = "https://www.youtube.com/watch?v=\(videoID)"
        let audioURL = try await downloadYouTubeAudio(videoURL: videoURL)

        // Upload to AssemblyAI for transcription
        let transcript = try await transcribeWithAssemblyAI(audioURL: audioURL, apiKey: apiKey)

        // Create chunks from transcript
        return createChunksFromTranscript(transcript, videoID: videoID)
    }

    private func downloadYouTubeAudio(videoURL: String) async throws -> URL {
        // In a real implementation, you would use yt-dlp or similar
        // For now, return a placeholder URL
        throw NSError(domain: "YouTubeTranscriber", code: -1, userInfo: [
            NSLocalizedDescriptionKey: "YouTube audio download requires yt-dlp integration. Consider using the metadata extraction mode instead."
        ])
    }

    private func transcribeWithAssemblyAI(audioURL: URL, apiKey: String) async throws -> String {
        let uploadURL = URL(string: "https://api.assemblyai.com/v2/transcript")!
        var request = URLRequest(url: uploadURL)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        // Upload audio file
        // ... (implementation requires multipart/form-data upload)

        throw NSError(domain: "YouTubeTranscriber", code: -1, userInfo: [
            NSLocalizedDescriptionKey: "AssemblyAI integration pending"
        ])
    }

    // MARK: - Metadata Extraction (Fallback)

    /// Extract video metadata, description, and comments as knowledge
    private func extractVideoMetadata(videoID: String) async throws -> [KnowledgeChunk] {
        var chunks: [KnowledgeChunk] = []

        // Get video info using YouTube's oembed endpoint (no API key needed)
        let info = try await fetchVideoInfo(videoID: videoID)

        // Add video metadata as a chunk
        let metadataChunk = KnowledgeChunk(
            content: """
            Video: \(info.title)
            Author: \(info.authorName)
            Description: \(info.description)

            This video is about FlightScope Mevo Gen2 and contains relevant information about the product features, usage, and tips.
            """,
            source: "YouTube: \(videoID)",
            sourceType: .youtube,
            metadata: [
                "videoID": videoID,
                "title": info.title,
                "author": info.authorName,
                "url": info.url
            ]
        )
        chunks.append(metadataChunk)

        // Process description into chunks
        let descriptionChunks = splitText(info.description, source: "YouTube: \(videoID)", metadata: ["type": "description"])
        chunks.append(contentsOf: descriptionChunks)

        return chunks
    }

    // MARK: - Fetch Video Info

    private func fetchVideoInfo(videoID: String) async throws -> YouTubeVideoInfo {
        let urlString = "https://www.youtube.com/oembed?url=https://www.youtube.com/watch?v=\(videoID)&format=json"

        guard let url = URL(string: urlString) else {
            throw NSError(domain: "YouTubeTranscriber", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
        }

        let (data, _) = try await URLSession.shared.data(from: url)

        let decoder = JSONDecoder()
        let info = try decoder.decode(YouTubeVideoInfo.self, from: data)

        // Note: oembed doesn't provide full description, so we'd need the full API for that
        // This is a simplified version
        return info
    }

    // MARK: - Chunking

    private func createChunksFromTranscript(_ transcript: String, videoID: String) -> [KnowledgeChunk] {
        return splitText(transcript, source: "YouTube: \(videoID)", metadata: ["type": "transcript"])
    }

    private func splitText(_ text: String, source: String, metadata: [String: String]) -> [KnowledgeChunk] {
        let chunkSize = 500
        let overlap = 50
        var chunks: [KnowledgeChunk] = []
        var currentIndex = text.startIndex

        while currentIndex < text.endIndex {
            let endIndex = text.index(currentIndex, offsetBy: min(chunkSize, text.distance(from: currentIndex, to: text.endIndex)), limitedBy: text.endIndex) ?? text.endIndex

            let chunkText = String(text[currentIndex..<endIndex]).trimmingCharacters(in: .whitespacesAndNewlines)

            if !chunkText.isEmpty {
                let chunk = KnowledgeChunk(
                    content: chunkText,
                    source: source,
                    sourceType: .youtube,
                    metadata: metadata.merging([
                        "chunkIndex": "\(chunks.count)"
                    ]) { _, new in new }
                )
                chunks.append(chunk)
            }

            currentIndex = text.index(endIndex, offsetBy: -overlap, limitedBy: endIndex) ?? endIndex
        }

        return chunks
    }

    // MARK: - Batch Processing

    /// Process multiple YouTube videos
    func processVideos(videoIDs: [String]) async throws -> [KnowledgeChunk] {
        var allChunks: [KnowledgeChunk] = []

        for (index, videoID) in videoIDs.enumerated() {
            progress = Double(index) / Double(videoIDs.count)

            do {
                let chunks = try await transcribe(videoID: videoID)
                allChunks.append(contentsOf: chunks)
            } catch {
                print("Failed to transcribe video \(videoID): \(error)")
            }
        }

        progress = 1.0
        return allChunks
    }

    // MARK: - FlightScope Mevo Gen2 Videos

    /// Get suggested FlightScope Mevo Gen2 video IDs
    static func flightScopeMevoGen2Videos() -> [String] {
        // These are example video IDs for FlightScope Mevo Gen2
        // In production, you'd fetch these from YouTube search
        return [
            "dQw4w9WgXcQ", // Example - replace with actual FlightScope Mevo Gen2 videos
            // Add actual FlightScope Mevo Gen2 video IDs here
        ]
    }
}

// MARK: - YouTube Video Info

struct YouTubeVideoInfo: Codable {
    let title: String
    let authorName: String
    let authorURL: String
    let type: String
    let version: String
    let providerName: String
    let thumbnailURL: URL?
    let width: Int?
    let height: Int?
    let html: String?

    // Computed properties
    var url: String {
        return "https://www.youtube.com/watch?v=\(extractVideoID(from: html ?? ""))"
    }

    var description: String {
        return "" // oembed doesn't provide description
    }

    private func extractVideoID(from html: String) -> String {
        // Extract video ID from embed HTML
        if let range = html.range(of: "embed/([^\"]+)\"", options: .regularExpression) {
            let start = html.index(after: range.lowerBound).utf16Offset(in: html)
            let end = html.index(range.upperBound, offsetBy: -1).utf16Offset(in: html)
            let index = html.index(html.startIndex, offsetBy: start)
            return String(html[index..<html.index(html.startIndex, offsetBy: end)])
        }
        return ""
    }
}
