import Foundation
import AppKit
import AVFoundation

/// Manages the local wallpaper library
class WallpaperLibraryManager: ObservableObject {
    static let shared = WallpaperLibraryManager()

    @Published var localWallpapers: [WallpaperItem] = []
    @Published var downloadedWallpapers: [WallpaperItem] = []

    private let fileManager = FileManager.default
    private let libraryURL: URL
    private let thumbnailsURL: URL
    private let metadataURL: URL

    private init() {
        // Setup library directories
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appFolder = appSupport.appendingPathComponent("LiveWallpaper", isDirectory: true)

        libraryURL = appFolder.appendingPathComponent("Library", isDirectory: true)
        thumbnailsURL = appFolder.appendingPathComponent("Thumbnails", isDirectory: true)
        metadataURL = appFolder.appendingPathComponent("metadata.json")

        // Create directories if needed
        try? fileManager.createDirectory(at: libraryURL, withIntermediateDirectories: true)
        try? fileManager.createDirectory(at: thumbnailsURL, withIntermediateDirectories: true)

        // Load saved metadata
        loadMetadata()
    }

    // MARK: - Library Management

    /// Add a video file to the library (copies to app's library folder)
    func addToLibrary(from sourceURL: URL, copy: Bool = true) async throws -> WallpaperItem {
        let fileName = sourceURL.lastPathComponent
        let destinationURL = libraryURL.appendingPathComponent(fileName)

        // Copy file to library if requested
        if copy && sourceURL != destinationURL {
            if fileManager.fileExists(atPath: destinationURL.path) {
                try fileManager.removeItem(at: destinationURL)
            }
            try fileManager.copyItem(at: sourceURL, to: destinationURL)
        }

        // Generate thumbnail
        let thumbnailURL = try await generateThumbnail(for: copy ? destinationURL : sourceURL)

        // Get video metadata
        let asset = AVAsset(url: copy ? destinationURL : sourceURL)
        let duration = try? await asset.load(.duration).seconds

        // Get video resolution
        var resolution: String? = nil
        if let track = try? await asset.loadTracks(withMediaType: .video).first {
            let size = try? await track.load(.naturalSize)
            if let size = size {
                resolution = "\(Int(size.width))x\(Int(size.height))"
            }
        }

        // Get file size
        let fileSize = (try? fileManager.attributesOfItem(atPath: (copy ? destinationURL : sourceURL).path)[.size] as? Int64) ?? 0

        let item = WallpaperItem(
            name: sourceURL.deletingPathExtension().lastPathComponent,
            source: .local,
            videoURL: copy ? destinationURL : sourceURL,
            thumbnailURL: thumbnailURL,
            duration: duration,
            resolution: resolution,
            fileSize: fileSize,
            dateAdded: Date()
        )

        await MainActor.run {
            localWallpapers.append(item)
        }

        saveMetadata()

        return item
    }

    /// Add a reference to a video without copying
    func addReference(to url: URL) async throws -> WallpaperItem {
        return try await addToLibrary(from: url, copy: false)
    }

    /// Remove a wallpaper from the library
    func removeFromLibrary(_ item: WallpaperItem) {
        // Remove file if it's in our library folder
        if item.videoURL.path.contains(libraryURL.path) {
            try? fileManager.removeItem(at: item.videoURL)
        }

        // Remove thumbnail
        if let thumbnailURL = item.thumbnailURL {
            try? fileManager.removeItem(at: thumbnailURL)
        }

        // Remove from list
        localWallpapers.removeAll { $0.id == item.id }
        downloadedWallpapers.removeAll { $0.id == item.id }

        saveMetadata()
    }

    /// Save a downloaded wallpaper to local library
    func saveDownloaded(_ item: WallpaperItem, videoData: Data) async throws -> WallpaperItem {
        let fileName = "\(item.name)_\(item.id.uuidString.prefix(8)).mp4"
        let destinationURL = libraryURL.appendingPathComponent(fileName)

        try videoData.write(to: destinationURL)

        // Generate thumbnail
        let thumbnailURL = try await generateThumbnail(for: destinationURL)

        let savedItem = WallpaperItem(
            id: item.id,
            name: item.name,
            source: .downloaded,
            videoURL: destinationURL,
            thumbnailURL: thumbnailURL,
            duration: item.duration,
            resolution: item.resolution,
            fileSize: Int64(videoData.count),
            dateAdded: Date(),
            author: item.author,
            authorURL: item.authorURL
        )

        await MainActor.run {
            downloadedWallpapers.append(savedItem)
        }

        saveMetadata()

        return savedItem
    }

    // MARK: - Thumbnail Generation

    private func generateThumbnail(for videoURL: URL) async throws -> URL {
        let asset = AVAsset(url: videoURL)
        let imageGenerator = AVAssetImageGenerator(asset: asset)
        imageGenerator.appliesPreferredTrackTransform = true
        imageGenerator.maximumSize = CGSize(width: 320, height: 180)

        let time = CMTime(seconds: 1, preferredTimescale: 600)
        let cgImage = try await imageGenerator.image(at: time).image

        let nsImage = NSImage(cgImage: cgImage, size: NSSize(width: cgImage.width, height: cgImage.height))

        // Save thumbnail
        let thumbnailFileName = videoURL.deletingPathExtension().lastPathComponent + "_thumb.jpg"
        let thumbnailURL = thumbnailsURL.appendingPathComponent(thumbnailFileName)

        if let tiffData = nsImage.tiffRepresentation,
           let bitmapRep = NSBitmapImageRep(data: tiffData),
           let jpegData = bitmapRep.representation(using: .jpeg, properties: [.compressionFactor: 0.8]) {
            try jpegData.write(to: thumbnailURL)
        }

        return thumbnailURL
    }

    // MARK: - Persistence

    private func loadMetadata() {
        guard fileManager.fileExists(atPath: metadataURL.path),
              let data = try? Data(contentsOf: metadataURL) else {
            return
        }

        let decoder = JSONDecoder()
        if let metadata = try? decoder.decode(LibraryMetadata.self, from: data) {
            localWallpapers = metadata.localWallpapers
            downloadedWallpapers = metadata.downloadedWallpapers
        }
    }

    private func saveMetadata() {
        let metadata = LibraryMetadata(
            localWallpapers: localWallpapers,
            downloadedWallpapers: downloadedWallpapers
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted

        if let data = try? encoder.encode(metadata) {
            try? data.write(to: metadataURL)
        }
    }

    // MARK: - Helpers

    var allWallpapers: [WallpaperItem] {
        localWallpapers + downloadedWallpapers
    }

    func formatFileSize(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }

    func formatDuration(_ seconds: TimeInterval?) -> String {
        guard let seconds = seconds else { return "--:--" }
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Metadata Storage

private struct LibraryMetadata: Codable {
    let localWallpapers: [WallpaperItem]
    let downloadedWallpapers: [WallpaperItem]
}
