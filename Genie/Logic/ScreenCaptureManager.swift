//
//  ScreenCaptureManager.swift
//  Genie
//
//  Created by Genie on 12/7/25.
//

import Foundation
import ScreenCaptureKit
import CoreGraphics
import VideoToolbox
import AppKit
import Combine

@MainActor
class ScreenCaptureManager: NSObject, ObservableObject {
    @Published var isSharing = false
    @Published var error: String?
    
    private var stream: SCStream?
    private var streamOutput: CaptureOutput?
    
    var onFrameCaptured: ((Data) -> Void)?
    
    // Throttle frames to ~1 FPS to respect bandwidth and API limits for now
    private var lastCaptureTime: Date = .distantPast
    private let minimumFrameInterval: TimeInterval = 1.0
    
    func getAvailableDisplays() async throws -> [SCDisplay] {
        let content = try await SCShareableContent.current
        return content.displays
    }
    
    func getDisplayPreview(for display: SCDisplay) async -> NSImage? {
        let filter = SCContentFilter(display: display, excludingApplications: [], exceptingWindows: [])
        let config = SCStreamConfiguration()
        
        // Calculate dimensions maintaining aspect ratio
        // Use a reasonable thumbnail size (max dimension 960)
        let maxDimension = 960.0
        let aspectRatio = Double(display.width) / Double(display.height)
        
        var width: Int
        var height: Int
        
        if display.width >= display.height {
            width = Int(maxDimension)
            height = Int(maxDimension / aspectRatio)
        } else {
            height = Int(maxDimension)
            width = Int(maxDimension * aspectRatio)
        }
        
        // Ensure dimensions are even numbers (required by ScreenCaptureKit)
        config.width = width & ~1
        config.height = height & ~1
        
        config.showsCursor = false
        
        do {
            let cgImage = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
            return NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))
        } catch {
            print("Failed to capture display preview: \(error)")
            return nil
        }
    }
    
    func startSharing(display: SCDisplay? = nil) async {
        do {
            let selectedDisplay: SCDisplay
            let content = try await SCShareableContent.current
            
            if let display = display {
                selectedDisplay = display
            } else {
                guard let first = content.displays.first else {
                    error = "No display found"
                    return
                }
                selectedDisplay = first
            }
            
            // Exclude the app's own window to avoid infinity mirrors if possible
            // For simplicity, we'll just capture the whole display for now.
            // We could filter out our own applications.
            let excludedApps = content.applications.filter { $0.bundleIdentifier == Bundle.main.bundleIdentifier }
            
            let filter = SCContentFilter(display: selectedDisplay, excludingApplications: excludedApps, exceptingWindows: [])
            
            let config = SCStreamConfiguration()
            
            // Calculate dimensions maintaining aspect ratio
            let maxDimension = 1920.0
            let aspectRatio = Double(selectedDisplay.width) / Double(selectedDisplay.height)
            
            var width: Int
            var height: Int
            
            if selectedDisplay.width >= selectedDisplay.height {
                width = Int(maxDimension)
                height = Int(maxDimension / aspectRatio)
            } else {
                height = Int(maxDimension)
                width = Int(maxDimension * aspectRatio)
            }
            
            // Ensure dimensions are even numbers
            config.width = width & ~1
            config.height = height & ~1
            
            config.minimumFrameInterval = CMTime(value: 1, timescale: 1) // 1 FPS
            config.queueDepth = 5
            
            streamOutput = CaptureOutput(parent: self)
            
            stream = SCStream(filter: filter, configuration: config, delegate: nil)
            try stream?.addStreamOutput(streamOutput!, type: .screen, sampleHandlerQueue: .global(qos: .userInitiated))
            
            try await stream?.startCapture()
            isSharing = true
            error = nil
            
        } catch {
            self.error = error.localizedDescription
            self.isSharing = false
        }
    }
    
    func stopSharing() async {
        if let stream = stream {
            try? await stream.stopCapture()
        }
        stream = nil
        streamOutput = nil
        isSharing = false
    }
    
    private class CaptureOutput: NSObject, SCStreamOutput {
        weak var parent: ScreenCaptureManager?
        
        init(parent: ScreenCaptureManager) {
            self.parent = parent
        }
        
        func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
            guard type == .screen, let parent = parent else { return }
            
            // Throttle check (although SCStreamConfiguration handles this largely, manual check doesn't hurt)
            let now = Date()
            guard now.timeIntervalSince(parent.lastCaptureTime) >= parent.minimumFrameInterval else { return }
            
            guard let imageBuffer = sampleBuffer.imageBuffer else { return }
            
            // Create CIImage from CVPixelBuffer
            let ciImage = CIImage(cvImageBuffer: imageBuffer)
            let context = CIContext()
            
            // Convert to JPEG Data
            // We'll use a reasonable compression quality
            guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else { return }
            
            // Using ImageIO to create JPEG
            let options: [CFString: Any] = [
                kCGImageDestinationLossyCompressionQuality: 0.6
            ]
            
            let data = NSMutableData()
            guard let destination = CGImageDestinationCreateWithData(data as CFMutableData, "public.jpeg" as CFString, 1, nil) else { return }
            
            CGImageDestinationAddImage(destination, cgImage, options as CFDictionary)
            CGImageDestinationFinalize(destination)
            
            if data.length > 0 {
                Task { @MainActor in
                    parent.lastCaptureTime = now
                    parent.onFrameCaptured?(data as Data)
                }
            }
        }
    }
}
