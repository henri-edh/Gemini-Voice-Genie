//
//  RAGService.swift
//  Genie
//
//  Main RAG Service orchestrating knowledge retrieval and integration
//

import Foundation
import Combine

// MARK: - RAG Service

@MainActor
final class RAGService: ObservableObject {

    static let shared = RAGService()

    // MARK: - Dependencies

    private let documentProcessor = DocumentProcessor()
    private let embeddingService = EmbeddingService.shared
    private let vectorStore = VectorStore.shared
    private let webScraper = WebScraper.shared
    private let youtubeTranscriber = YouTubeTranscriber.shared

    // MARK: - Published State

    @Published var isIndexing = false
    @Published var indexingProgress: Double = 0
    @Published var totalChunks = 0
    @Published var lastIndexed: Date?

    // MARK: - Configuration

    struct Configuration {
        var openAIAPIKey: String = ""
        var assemblyAPIKey: String = ""
        var useEmbeddings: Bool = true
        var autoIndexOnStartup: Bool = false
    }

    var configuration = Configuration()

    // MARK: - Knowledge Base Status

    struct KnowledgeStats {
        var totalChunks: Int
        var sources: [String: Int] // source type -> count
        var lastUpdated: Date?
    }

    func getKnowledgeStats() -> KnowledgeStats {
        var sources: [String: Int] = [:]

        for chunk in vectorStore.chunks {
            let type = chunk.sourceType.rawValue
            sources[type, default: 0] += 1
        }

        return KnowledgeStats(
            totalChunks: vectorStore.count(),
            sources: sources,
            lastUpdated: lastIndexed
        )
    }

    // MARK: - Index Documents

    /// Index local documents from a folder
    func indexDocuments(from folderURL: URL) async throws {
        isIndexing = true
        defer { isIndexing = false }

        // Configure embedding service
        if configuration.useEmbeddings && !configuration.openAIAPIKey.isEmpty {
            embeddingService.configuration = EmbeddingService.Configuration(
                provider: .openAI,
                apiKey: configuration.openAIAPIKey,
                model: "text-embedding-3-small"
            )
        }

        // Get all PDF and text files
        let files = try getFiles(from: folderURL)

        var allChunks: [KnowledgeChunk] = []

        for (index, file) in files.enumerated() {
            indexingProgress = Double(index) / Double(files.count)

            do {
                let chunks: [KnowledgeChunk]

                if file.pathExtension.lowercased() == "pdf" {
                    chunks = try await documentProcessor.processPDF(url: file)
                } else if file.pathExtension.lowercased() == "txt" || file.pathExtension.lowercased() == "md" {
                    chunks = try await documentProcessor.processTextFile(url: file)
                } else {
                    continue
                }

                allChunks.append(contentsOf: chunks)
            } catch {
                print("Failed to process \(file.lastPathComponent): \(error)")
            }
        }

        // Generate embeddings if configured
        if configuration.useEmbeddings && !configuration.openAIAPIKey.isEmpty {
            let chunksWithEmbeddings = try await embeddingService.generateEmbeddings(for: allChunks)
            vectorStore.addChunks(chunksWithEmbeddings)
        } else {
            vectorStore.addChunks(allChunks)
        }

        totalChunks = vectorStore.count()
        lastIndexed = Date()
        indexingProgress = 1.0
    }

    // MARK: - Index Website

    /// Index a website by scraping its pages
    func indexWebsite(url: String) async throws {
        isIndexing = true
        defer { isIndexing = false }

        let chunks = try await webScraper.scrapeWebsite(url: url)

        if configuration.useEmbeddings && !configuration.openAIAPIKey.isEmpty {
            let chunksWithEmbeddings = try await embeddingService.generateEmbeddings(for: chunks)
            vectorStore.addChunks(chunksWithEmbeddings)
        } else {
            vectorStore.addChunks(chunks)
        }

        totalChunks = vectorStore.count()
        lastIndexed = Date()
    }

    // MARK: - Index YouTube Videos

    /// Index YouTube videos
    func indexYouTubeVideos(videoIDs: [String]) async throws {
        isIndexing = true
        defer { isIndexing = false }

        let chunks = try await youtubeTranscriber.processVideos(videoIDs: videoIDs)

        if configuration.useEmbeddings && !configuration.openAIAPIKey.isEmpty {
            let chunksWithEmbeddings = try await embeddingService.generateEmbeddings(for: chunks)
            vectorStore.addChunks(chunksWithEmbeddings)
        } else {
            vectorStore.addChunks(chunks)
        }

        totalChunks = vectorStore.count()
        lastIndexed = Date()
    }

    // MARK: - Quick Start (FlightScope)

    /// Quick start: Index FlightScope knowledge
    func indexFlightScopeKnowledge() async throws {
        isIndexing = true
        defer { isIndexing = false }

        var allChunks: [KnowledgeChunk] = []

        // 1. Scrape FlightScope website
        indexingProgress = 0.1
        let websiteChunks = try await webScraper.scrapeFlightScope()
        allChunks.append(contentsOf: websiteChunks)

        // 2. Add FlightScope FAQs (built-in for now)
        indexingProgress = 0.5
        let faqChunks = createFlightScopeFAQs()
        allChunks.append(contentsOf: faqChunks)

        // 3. Process YouTube videos if available
        indexingProgress = 0.8
        let videoIDs = YouTubeTranscriber.flightScopeMevoGen2Videos()
        if !videoIDs.isEmpty {
            let videoChunks = try await youtubeTranscriber.processVideos(videoIDs: videoIDs)
            allChunks.append(contentsOf: videoChunks)
        }

        // Generate embeddings if configured
        if configuration.useEmbeddings && !configuration.openAIAPIKey.isEmpty {
            let chunksWithEmbeddings = try await embeddingService.generateEmbeddings(for: allChunks)
            vectorStore.addChunks(chunksWithEmbeddings)
        } else {
            vectorStore.addChunks(allChunks)
        }

        totalChunks = vectorStore.count()
        lastIndexed = Date()
        indexingProgress = 1.0
    }

    // MARK: - Built-in FAQs

    private func createFlightScopeFAQs() -> [KnowledgeChunk] {
        let faqs = [
            FAQ(
                question: "What is FlightScope Mevo Gen2?",
                answer: "The FlightScope Mevo Gen2 is a portable launch monitor designed for golfers. It provides accurate ball flight data, club head measurements, and video capture capabilities in a compact, battery-powered device. It features built-in Wi-Fi for connecting to iOS and Android apps, allowing real-time data display and video analysis."
            ),
            FAQ(
                question: "How do I pair my FlightScope Mevo Gen2 with my phone?",
                answer: "To pair your Mevo Gen2: 1) Ensure the device is charged and turned on. 2) Enable Bluetooth and Wi-Fi on your phone. 3) Open the FlightScope Mevo app. 4) Select 'Pair Device' from the settings menu. 5) Choose 'Mevo Gen2' from the list of available devices. 6) Follow the on-screen prompts to complete pairing. The LED indicator will turn solid blue when successfully connected."
            ),
            FAQ(
                question: "What data does the Mevo Gen2 measure?",
                answer: "The FlightScope Mevo Gen2 measures: Ball Speed, Launch Angle, Spin Rate, Spin Axis, Club Speed, Smash Factor, Carry Distance, and Total Distance. It also provides video capture at up to 240fps for swing analysis. The data is displayed in real-time on your connected mobile device."
            ),
            FAQ(
                question: "How long does the Mevo Gen2 battery last?",
                answer: "The FlightScope Mevo Gen2 battery lasts approximately 2 hours of continuous use. It charges via USB-C in about 2 hours. For extended sessions, consider keeping the device plugged into a portable power bank. The battery status is displayed in the Mevo app."
            ),
            FAQ(
                question: "Is the Mevo Gen2 compatible with iPhone and Android?",
                answer: "Yes, the FlightScope Mevo Gen2 is compatible with both iOS (iPhone/iPad) and Android devices. The FlightScope Mevo app is available on the Apple App Store and Google Play Store. It requires iOS 13+ or Android 8+ for optimal performance."
            ),
            FAQ(
                question: "What's the difference between Mevo and Mevo Gen2?",
                answer: "The Mevo Gen2 offers several improvements over the original Mevo: enhanced accuracy, faster data processing, improved battery life, better outdoor visibility, and support for more data parameters. The Gen2 also features a redesigned case with integrated tripod mount and includes updated app features like automated video capture and sharing."
            ),
            FAQ(
                question: "How do I update my Mevo Gen2 firmware?",
                answer: "Firmware updates for the Mevo Gen2 are delivered through the FlightScope Mevo app. When an update is available, you'll receive a notification. To update: 1) Ensure your Mevo is charged and paired. 2) Open the Mevo app and go to Settings. 3) Select 'Check for Updates'. 4) Follow the prompts to update. Do not disconnect the device during the update process."
            ),
            FAQ(
                question: "Can I use Mevo Gen2 indoors?",
                answer: "Yes, the Mevo Gen2 can be used both indoors and outdoors. For indoor use, ensure you have adequate ceiling height (at least 8-9 feet) and enough space for your swing. The device works well in hitting bays, golf simulators, and indoor ranges. Metal detectors and other electronic devices nearby may cause interference."
            ),
            FAQ(
                question: "What is the warranty on FlightScope Mevo Gen2?",
                answer: "The FlightScope Mevo Gen2 comes with a 1-year limited warranty covering manufacturing defects and workmanship under normal use. The warranty does not cover physical damage, water damage, or unauthorized modifications. Extended warranty options may be available at purchase."
            ),
            FAQ(
                question: "How accurate is the Mevo Gen2?",
                answer: "The FlightScope Mevo Gen2 provides tour-level accuracy with ball speed data within ±1 mph and club speed within ±2 mph. Launch angle and spin rate measurements are also highly accurate. The device uses Doppler radar technology, the same technology used in professional launch monitors. Regular firmware updates ensure continued accuracy improvements."
            ),
            FAQ(
                question: "Troubleshooting: Mevo Gen2 won't connect to my phone",
                answer: "If your Mevo Gen2 won't connect: 1) Ensure Bluetooth and Wi-Fi are enabled on your phone. 2) Close and reopen the Mevo app. 3) Restart your Mevo Gen2 by holding the power button for 10 seconds. 4) Forget the device in your phone's Bluetooth settings and re-pair. 5) Check for firmware updates in the app. 6) Ensure no other devices are connected to the Mevo."
            ),
            FAQ(
                question: "Can I share my Mevo Gen2 data on social media?",
                answer: "Yes, the FlightScope Mevo app allows you to share your session data and videos to social media platforms including Facebook, Twitter, and Instagram. You can also share via email, messaging apps, or save to your camera roll. The app automatically generates summary graphics with your key statistics."
            ),
            FAQ(
                question: "Does Mevo Gen2 work with golf simulation software?",
                answer: "Yes, the Mevo Gen2 is compatible with many golf simulation platforms including E6 Connect, The Golf Club Game, and Awesome Golf. Check the FlightScope website for the full list of compatible partners. Integration may require a PC connection and compatible simulation software."
            ),
            FAQ(
                question: "How far should I place the Mevo Gen2 from the ball?",
                answer: "For optimal accuracy, place your Mevo Gen2: 1) 4-5 feet behind the ball for iron shots. 2) 5-6 feet behind for driver/woods. 3) 6-8 feet away when using indoors. Ensure the device is aligned with your target line and at the same height as the ball. The Mevo app provides visual guides for proper placement."
            ),
            FAQ(
                question: "What should I do if my Mevo Gen2 shows no data?",
                answer: "If you're not seeing data: 1) Check device placement (4-8 feet behind ball). 2) Ensure the LED is solid blue (connected). 3) Verify you're hitting balls toward the target. 4) Check for bright sunlight directly on the sensor (reposition if needed). 5) Ensure adequate lighting conditions. 6) Restart the app and device. 7) Contact FlightScope support if issues persist."
            )
        ]

        var chunks: [KnowledgeChunk] = []

        for faq in faqs {
            let content = """
            Q: \(faq.question)
            A: \(faq.answer)
            """

            let chunk = KnowledgeChunk(
                content: content,
                source: "FlightScope FAQ",
                sourceType: .faq,
                metadata: [
                    "type": "faq",
                    "question": faq.question
                ]
            )
            chunks.append(chunk)
        }

        return chunks
    }

    // MARK: - Knowledge Retrieval for Gemini

    /// Retrieve relevant knowledge chunks for a query (to be injected into Gemini context)
    func retrieveKnowledge(for query: String, maxResults: Int = 3) -> String {
        guard vectorStore.count() > 0 else {
            return ""
        }

        let results = vectorStore.search(query: query, embeddingService: embeddingService)

        let topResults = Array(results.prefix(maxResults))

        if topResults.isEmpty {
            return ""
        }

        // Format results for injection into Gemini context
        var context = "\n--- Relevant Knowledge Base Results ---\n"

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
    }

    /// Get enhanced system prompt with knowledge base
    func getEnhancedSystemPrompt(basePrompt: String, query: String) -> String {
        let knowledgeContext = retrieveKnowledge(for: query)

        if knowledgeContext.isEmpty {
            return basePrompt
        }

        return """
        \(basePrompt)

        You have access to a knowledge base with relevant information. When answering questions, use the information from the knowledge base when available. Always cite your sources.

        \(knowledgeContext)

        When using information from the knowledge base, mention the source. If the knowledge base doesn't contain relevant information, you can use your general training while noting that the information isn't from your specific knowledge base.
        """
    }

    // MARK: - File Helper

    private func getFiles(from folderURL: URL) throws -> [URL] {
        let fileManager = FileManager.default
        guard fileManager.fileExists(atPath: folderURL.path) else {
            throw NSError(domain: "RAGService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Folder does not exist"])
        }

        var files: [URL] = []

        guard let enumerator = fileManager.enumerator(at: folderURL, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles]) else {
            return files
        }

        for case let fileURL as URL in enumerator {
            let pathExtension = fileURL.pathExtension.lowercased()
            if ["pdf", "txt", "md", "text"].contains(pathExtension) {
                files.append(fileURL)
            }
        }

        return files
    }

    // MARK: - Management

    func clearKnowledge() {
        vectorStore.clear()
        totalChunks = 0
        lastIndexed = nil
    }

    func exportKnowledgeStats() -> String {
        let stats = getKnowledgeStats()

        var result = "Knowledge Base Statistics\n"
        result += "========================\n"
        result += "Total Chunks: \(stats.totalChunks)\n"
        result += "Sources:\n"

        for (source, count) in stats.sources.sorted(by: { $0.key < $1.key }) {
            result += "  - \(source): \(count) chunks\n"
        }

        if let lastUpdated = stats.lastUpdated {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            result += "Last Updated: \(formatter.string(from: lastUpdated))\n"
        }

        return result
    }
}

// MARK: - FAQ Model

struct FAQ {
    let question: String
    let answer: String
}
