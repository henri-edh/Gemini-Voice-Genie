//
//  WebScraper.swift
//  Genie
//
//  Web scraping functionality for knowledge base
//

import Foundation
import Combine

#if canImport(JavaScriptCore)
import JavaScriptCore
#endif

// MARK: - Web Scraper

@MainActor
final class WebScraper: ObservableObject {

    static let shared = WebScraper()

    @Published var isScraping = false
    @Published var currentURL: String = ""
    @Published var progress: Double = 0

    private init() {}

    // MARK: - Scrape Website

    /// Scrape a website and extract knowledge chunks
    func scrapeWebsite(url: String) async throws -> [KnowledgeChunk] {
        guard let validURL = URL(string: url) else {
            throw NSError(domain: "WebScraper", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
        }

        isScraping = true
        currentURL = url
        defer { isScraping = false }

        // Fetch HTML content
        let html = try await fetchHTML(url: validURL)

        // Parse HTML and extract content
        let chunks = try await parseHTMLContent(html, from: url)

        return chunks
    }

    // MARK: - Fetch HTML

    private func fetchHTML(url: URL) async throws -> String {
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw NSError(domain: "WebScraper", code: -1, userInfo: [NSLocalizedDescriptionKey: "HTTP error"])
        }

        guard let html = String(data: data, encoding: .utf8) else {
            throw NSError(domain: "WebScraper", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to decode HTML"])
        }

        return html
    }

    // MARK: - Parse HTML Content

    private func parseHTMLContent(_ html: String, from url: String) async throws -> [KnowledgeChunk] {
        var chunks: [KnowledgeChunk] = []

        // Extract meaningful content from HTML
        // Remove scripts, styles, nav, footer, etc.
        let cleanedHTML = removeUnwantedHTML(html)

        // Extract text content
        let contentRanges = extractMainContent(from: cleanedHTML)

        // Split into chunks
        let chunkSize = 500
        let overlap = 50

        for (index, range) in contentRanges.enumerated() {
            let text = String(cleanedHTML[range]).trimmingCharacters(in: .whitespacesAndNewlines)

            if text.count > 50 { // Skip very short snippets
                let chunk = KnowledgeChunk(
                    id: UUID().uuidString,
                    content: text,
                    source: url,
                    sourceType: .website,
                    metadata: [
                        "url": url,
                        "chunkIndex": "\(index)"
                    ]
                )
                chunks.append(chunk)
            }
        }

        return chunks
    }

    // MARK: - HTML Cleaning

    private func removeUnwantedHTML(_ html: String) -> String {
        var cleaned = html

        // Remove script tags and content
        cleaned = cleaned.replacingOccurrences(of: "<script[^>]*>.*?</script>", with: "", options: .regularExpression)
        cleaned = cleaned.replacingOccurrences(of: "<style[^>]*>.*?</style>", with: "", options: .regularExpression)

        // Remove nav, header, footer, aside (navigation and boilerplate)
        cleaned = cleaned.replacingOccurrences(of: "<nav[^>]*>.*?</nav>", with: "", options: .regularExpression, range: nil)
        cleaned = cleaned.replacingOccurrences(of: "<header[^>]*>.*?</header>", with: "", options: .regularExpression, range: nil)
        cleaned = cleaned.replacingOccurrences(of: "<footer[^>]*>.*?</footer>", with: "", options: .regularExpression, range: nil)
        cleaned = cleaned.replacingOccurrences(of: "<aside[^>]*>.*?</aside>", with: "", options: .regularExpression, range: nil)

        // Remove comments
        cleaned = cleaned.replacingOccurrences(of: "<!--.*?-->", with: "", options: .regularExpression)

        return cleaned
    }

    // MARK: - Extract Main Content

    private func extractMainContent(from html: String) -> [Range<String.Index>] {
        var ranges: [Range<String.Index>] = []

        // Look for common content containers
        let patterns = [
            "<main[^>]*>(.*?)</main>",
            "<article[^>]*>(.*?)</article>",
            "<div[^>]*class=\"[^\"]*content[^\"]*\"[^>]*>(.*?)</div>",
            "<div[^>]*id=\"[^\"]*content[^\"]*\"[^>]*>(.*?)</div>",
            "<h[1-6][^>]*>(.*?)</h[1-6]>",
            "<p[^>]*>(.*?)</p>",
            "<li[^>]*>(.*?)</li>"
        ]

        for pattern in patterns {
            let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators, .caseInsensitive])
            let matches = regex?.matches(in: html, options: [], range: NSRange(html.startIndex..., in: html)) ?? []

            for match in matches {
                if let range = Range(match.range(at: 1), in: html) {
                    ranges.append(range)
                }
            }
        }

        return ranges
    }

    // MARK: - Sitemap Crawling (Advanced)

    /// Crawl multiple pages from a sitemap
    func crawlSitemap(sitemapURL: String, maxPages: Int = 50) async throws -> [KnowledgeChunk] {
        guard let url = URL(string: sitemapURL) else {
            throw NSError(domain: "WebScraper", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid sitemap URL"])
        }

        let xml = try await fetchHTML(url: url)
        let urls = extractURLsFromSitemap(xml)

        let limitedURLs = Array(urls.prefix(maxPages))

        var allChunks: [KnowledgeChunk] = []

        for (index, pageURL) in limitedURLs.enumerated() {
            progress = Double(index) / Double(limitedURLs.count)

            do {
                let chunks = try await scrapeWebsite(url: pageURL)
                allChunks.append(contentsOf: chunks)
            } catch {
                print("Failed to scrape \(pageURL): \(error)")
            }
        }

        progress = 1.0
        return allChunks
    }

    private func extractURLsFromSitemap(_ xml: String) -> [String] {
        var urls: [String] = []

        // Extract loc tags from sitemap
        let pattern = "<loc>(.*?)</loc>"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return urls }

        let matches = regex.matches(in: xml, range: NSRange(xml.startIndex..., in: xml))

        for match in matches {
            if let range = Range(match.range(at: 1), in: xml) {
                let url = String(xml[range])
                urls.append(url)
            }
        }

        return urls
    }

    // MARK: - FlightScope Specific

    /// Scrape FlightScope website with predefined knowledge areas
    func scrapeFlightScope() async throws -> [KnowledgeChunk] {
        var allChunks: [KnowledgeChunk] = []

        // Key FlightScope pages to scrape
        let pages = [
            "https://flightscope.com",
            "https://flightscope.com/products",
            "https://flightscope.com/mevo",
            "https://flightscope.com/support",
            "https://flightscope.com/resources"
        ]

        for (index, page) in pages.enumerated() {
            progress = Double(index) / Double(pages.count)

            do {
                let chunks = try await scrapeWebsite(url: page)
                allChunks.append(contentsOf: chunks)
            } catch {
                print("Failed to scrape \(page): \(error)")
            }
        }

        progress = 1.0
        return allChunks
    }
}
