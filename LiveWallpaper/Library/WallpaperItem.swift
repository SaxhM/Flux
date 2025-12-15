import Foundation
import AppKit

/// Represents a wallpaper item (local or online)
struct WallpaperItem: Identifiable, Codable, Hashable {
    let id: UUID
    let name: String
    let source: WallpaperSource
    let videoURL: URL
    let thumbnailURL: URL?
    let duration: TimeInterval?
    let resolution: String?
    let fileSize: Int64?
    let dateAdded: Date

    // Online-specific metadata
    let author: String?
    let authorURL: URL?
    let downloadURL: URL?

    init(
        id: UUID = UUID(),
        name: String,
        source: WallpaperSource,
        videoURL: URL,
        thumbnailURL: URL? = nil,
        duration: TimeInterval? = nil,
        resolution: String? = nil,
        fileSize: Int64? = nil,
        dateAdded: Date = Date(),
        author: String? = nil,
        authorURL: URL? = nil,
        downloadURL: URL? = nil
    ) {
        self.id = id
        self.name = name
        self.source = source
        self.videoURL = videoURL
        self.thumbnailURL = thumbnailURL
        self.duration = duration
        self.resolution = resolution
        self.fileSize = fileSize
        self.dateAdded = dateAdded
        self.author = author
        self.authorURL = authorURL
        self.downloadURL = downloadURL
    }

    /// Create from local file URL
    static func fromLocalFile(url: URL) -> WallpaperItem {
        let name = url.deletingPathExtension().lastPathComponent

        // Get file size
        let fileSize = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0

        return WallpaperItem(
            name: name,
            source: .local,
            videoURL: url,
            fileSize: fileSize,
            dateAdded: Date()
        )
    }
}

enum WallpaperSource: String, Codable {
    case local      // User's own files
    case pexels     // From Pexels API
    case pixabay    // From Pixabay API
    case downloaded // Downloaded from online, now local
}

/// Category for organizing wallpapers
enum WallpaperCategory: String, CaseIterable, Codable {
    case all = "All"
    case nature = "Nature"
    case abstract = "Abstract"
    case space = "Space"
    case city = "City"
    case ocean = "Ocean"
    case animals = "Animals"
    case minimal = "Minimal"
    case neon = "Neon"
    case anime = "Anime"
}
