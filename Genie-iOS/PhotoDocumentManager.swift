//
//  PhotoDocumentManager.swift
//  Genie-iOS
//
//  iOS-specific media sharing using photo and document pickers
//

import Foundation
import SwiftUI
import Combine
import PhotosUI
import UIKit

/// iOS-specific implementation of media sharing using photo picker and document picker
@MainActor
final class PhotoDocumentManager: NSObject, ObservableObject, MediaSharing {

    // MARK: - Published Properties

    @Published private(set) var isSharing = false
    @Published private(set) var error: String?

    // MARK: - Callbacks

    var onMediaCaptured: ((Data, MediaType) -> Void)?

    // MARK: - Private Properties

    private var currentViewController: UIViewController?
    private var imageCompressionQuality: CGFloat = 0.8

    // MARK: - Photo Picker (iOS)

    /// Present the photo picker for image selection
    func presentPhotoPicker(from viewController: UIViewController) async {
        self.currentViewController = viewController
        self.error = nil

        var configuration = PHPickerConfiguration(photoLibrary: .shared())
        configuration.selectionLimit = 1
        configuration.filter = .images

        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self

        await MainActor.run {
            viewController.present(picker, animated: true)
        }
    }

    // MARK: - Document Picker (iOS)

    /// Present the document picker for PDF/document selection
    func presentDocumentPicker(from viewController: UIViewController) async {
        self.currentViewController = viewController
        self.error = nil

        let documentTypes: [String] = [
            "com.adobe.pdf",
            "public.text",
            "com.microsoft.word.doc",
            "org.openxmlformats.openxmldocument"
        ]

        let picker = UIDocumentPickerViewController(
            documentTypes: documentTypes,
            in: .import
        )
        picker.delegate = self
        picker.allowsMultipleSelection = false

        await MainActor.run {
            viewController.present(picker, animated: true)
        }
    }

    // MARK: - Stop Sharing

    func stopSharing() async {
        isSharing = false
        currentViewController?.dismiss(animated: true)
        currentViewController = nil
    }

    // MARK: - Private Methods

    /// Process selected image and compress if needed
    private func processImage(_ item: PHPickerResult) async {
        isSharing = true
        defer { isSharing = false }

        guard item.itemProvider.hasItemConformingToTypeIdentifier(UTType.image.identifier) else {
            self.error = "Selected item is not an image"
            return
        }

        do {
            let data = try await loadImageData(from: item.itemProvider)
            let compressedData = compressImageIfNeeded(data)

            await MainActor.run {
                self.onMediaCaptured?(compressedData, .image(compressedData))
            }
        } catch {
            self.error = "Failed to load image: \(error.localizedDescription)"
        }
    }

    /// Load image data from item provider
    private func loadImageData(from provider: NSItemProvider) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            provider.loadItem(forTypeIdentifier: UTType.image.identifier, options: nil) { item, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let data = item as? Data else {
                    // UIImage might be returned instead of Data
                    if let image = item as? UIImage,
                       let imageData = image.jpegData(compressionQuality: 1.0) {
                        continuation.resume(returning: imageData)
                    } else {
                        continuation.resume(throwing: NSError(domain: "PhotoDocumentManager", code: -1, userInfo: [NSLocalizedDescriptionKey: "Unable to extract image data"]))
                    }
                    return
                }

                continuation.resume(returning: data)
            }
        }
    }

    /// Compress image if it exceeds size limit (5MB default)
    private func compressImageIfNeeded(_ data: Data, maxSize: Int = 5_000_000) -> Data {
        guard data.count > maxSize,
              let image = UIImage(data: data) else {
            return data
        }

        var compression: CGFloat = imageCompressionQuality
        var compressedData = image.jpegData(compressionQuality: compression)

        // Reduce quality until under limit or at minimum quality
        while let data = compressedData, data.count > maxSize && compression > 0.1 {
            compression -= 0.1
            compressedData = image.jpegData(compressionQuality: compression)
        }

        return compressedData ?? data
    }

    /// Process document URL and extract data
    private func processDocument(at url: URL) async {
        isSharing = true
        defer { isSharing = false }

        guard url.startAccessingSecurityScopedResource() else {
            self.error = "Cannot access the selected file"
            return
        }

        defer { url.stopAccessingSecurityScopedResource() }

        do {
            let data = try Data(contentsOf: url)
            let mediaType = determineMediaType(for: url, data: data)

            await MainActor.run {
                self.onMediaCaptured?(data, mediaType)
            }
        } catch {
            self.error = "Failed to read document: \(error.localizedDescription)"
        }
    }

    /// Determine media type based on file extension and data
    private func determineMediaType(for url: URL, data: Data) -> MediaType {
        let ext = url.pathExtension.lowercased()

        switch ext {
        case "pdf":
            return .pdf
        case "jpg", "jpeg", "png", "gif", "heic", "heif":
            return .image(data)
        default:
            return .document
        }
    }
}

// MARK: - PHPickerViewControllerDelegate

extension PhotoDocumentManager: PHPickerViewControllerDelegate {

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)

        guard let result = results.first else {
            return // User cancelled
        }

        Task {
            await processImage(result)
        }
    }
}

// MARK: - UIDocumentPickerDelegate

extension PhotoDocumentManager: UIDocumentPickerDelegate {

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }

        Task {
            await processDocument(at: url)
        }
    }

    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        // User cancelled - no action needed
    }
}

// MARK: - SwiftUI Integration

/// SwiftUI wrapper for presenting photo picker from a View
struct PhotoPickerWrapper: UIViewControllerRepresentable {

    let isPresented: Bool
    let onDismiss: () -> Void
    let manager: PhotoDocumentManager
    let viewController: UIViewController

    func makeUIViewController(context: Context) -> UIViewController {
        viewController
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {
        if isPresented {
            Task {
                await manager.presentPhotoPicker(from: uiViewController)
                await MainActor.run {
                    onDismiss()
                }
            }
        }
    }
}
