import Foundation

/// Service for fetching wallpapers from online APIs
class OnlineWallpaperService: ObservableObject {
    static let shared = OnlineWallpaperService()

    @Published var onlineWallpapers: [WallpaperItem] = []
    @Published var isLoading = false
    @Published var error: String?

    // API Keys - Users should replace with their own keys
    // Get free API key from: https://www.pexels.com/api/
    private var pexelsAPIKey: String {
        Preferences.shared.pexelsAPIKey ?? ""
    }

    private let session = URLSession.shared

    private init() {}

    // MARK: - Pexels API

    /// Search for videos on Pexels
    func searchPexels(query: String, page: Int = 1, perPage: Int = 20) async throws -> [WallpaperItem] {
        guard !pexelsAPIKey.isEmpty else {
            throw OnlineServiceError.missingAPIKey
        }

        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let urlString = "https://api.pexels.com/videos/search?query=\(encodedQuery)&page=\(page)&per_page=\(perPage)&orientation=landscape"

        guard let url = URL(string: urlString) else {
            throw OnlineServiceError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue(pexelsAPIKey, forHTTPHeaderField: "Authorization")

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw OnlineServiceError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            if httpResponse.statusCode == 401 {
                throw OnlineServiceError.invalidAPIKey
            }
            throw OnlineServiceError.httpError(httpResponse.statusCode)
        }

        let pexelsResponse = try JSONDecoder().decode(PexelsVideoResponse.self, from: data)

        return pexelsResponse.videos.compactMap { video -> WallpaperItem? in
            // Find the best quality video file (HD or SD)
            guard let videoFile = video.video_files.first(where: { $0.quality == "hd" })
                    ?? video.video_files.first(where: { $0.quality == "sd" })
                    ?? video.video_files.first,
                  let videoURL = URL(string: videoFile.link) else {
                return nil
            }

            let thumbnailURL = URL(string: video.image)
            let resolution = "\(videoFile.width)x\(videoFile.height)"

            return WallpaperItem(
                name: "Pexels #\(video.id)",
                source: .pexels,
                videoURL: videoURL,
                thumbnailURL: thumbnailURL,
                duration: TimeInterval(video.duration),
                resolution: resolution,
                author: video.user.name,
                authorURL: URL(string: video.user.url),
                downloadURL: videoURL
            )
        }
    }

    /// Get popular videos from Pexels
    func getPopularPexels(page: Int = 1, perPage: Int = 20) async throws -> [WallpaperItem] {
        guard !pexelsAPIKey.isEmpty else {
            throw OnlineServiceError.missingAPIKey
        }

        let urlString = "https://api.pexels.com/videos/popular?page=\(page)&per_page=\(perPage)"

        guard let url = URL(string: urlString) else {
            throw OnlineServiceError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue(pexelsAPIKey, forHTTPHeaderField: "Authorization")

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw OnlineServiceError.invalidResponse
        }

        let pexelsResponse = try JSONDecoder().decode(PexelsVideoResponse.self, from: data)

        return pexelsResponse.videos.compactMap { video -> WallpaperItem? in
            guard let videoFile = video.video_files.first(where: { $0.quality == "hd" })
                    ?? video.video_files.first(where: { $0.quality == "sd" })
                    ?? video.video_files.first,
                  let videoURL = URL(string: videoFile.link) else {
                return nil
            }

            let thumbnailURL = URL(string: video.image)
            let resolution = "\(videoFile.width)x\(videoFile.height)"

            return WallpaperItem(
                name: "Pexels #\(video.id)",
                source: .pexels,
                videoURL: videoURL,
                thumbnailURL: thumbnailURL,
                duration: TimeInterval(video.duration),
                resolution: resolution,
                author: video.user.name,
                authorURL: URL(string: video.user.url),
                downloadURL: videoURL
            )
        }
    }

    /// Download a video from URL
    func downloadVideo(from url: URL, progressHandler: ((Double) -> Void)? = nil) async throws -> Data {
        let (asyncBytes, response) = try await session.bytes(from: url)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw OnlineServiceError.downloadFailed
        }

        let contentLength = httpResponse.expectedContentLength
        var data = Data()
        data.reserveCapacity(Int(contentLength))

        var downloadedBytes: Int64 = 0

        for try await byte in asyncBytes {
            data.append(byte)
            downloadedBytes += 1

            if contentLength > 0 {
                let progress = Double(downloadedBytes) / Double(contentLength)
                progressHandler?(progress)
            }
        }

        return data
    }

    // MARK: - Category Search

    func searchByCategory(_ category: WallpaperCategory) async throws -> [WallpaperItem] {
        let query: String
        switch category {
        case .all:
            return try await getPopularPexels()
        case .nature:
            query = "nature landscape"
        case .abstract:
            query = "abstract animation"
        case .space:
            query = "space galaxy stars"
        case .city:
            query = "city night cityscape"
        case .ocean:
            query = "ocean waves beach"
        case .animals:
            query = "animals wildlife"
        case .minimal:
            query = "minimal geometric"
        case .neon:
            query = "neon lights cyberpunk"
        case .anime:
            query = "anime animation"
        }

        return try await searchPexels(query: query)
    }
}

// MARK: - Errors

enum OnlineServiceError: LocalizedError {
    case missingAPIKey
    case invalidAPIKey
    case invalidURL
    case invalidResponse
    case httpError(Int)
    case downloadFailed

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "API key not configured. Please add your Pexels API key in Settings."
        case .invalidAPIKey:
            return "Invalid API key. Please check your Pexels API key in Settings."
        case .invalidURL:
            return "Invalid URL"
        case .invalidResponse:
            return "Invalid response from server"
        case .httpError(let code):
            return "HTTP error: \(code)"
        case .downloadFailed:
            return "Failed to download video"
        }
    }
}

// MARK: - Pexels API Response Models

struct PexelsVideoResponse: Codable {
    let page: Int
    let per_page: Int
    let total_results: Int
    let videos: [PexelsVideo]
}

struct PexelsVideo: Codable {
    let id: Int
    let width: Int
    let height: Int
    let duration: Int
    let image: String
    let video_files: [PexelsVideoFile]
    let user: PexelsUser
}

struct PexelsVideoFile: Codable {
    let id: Int
    let quality: String
    let file_type: String
    let width: Int
    let height: Int
    let link: String
}

struct PexelsUser: Codable {
    let id: Int
    let name: String
    let url: String
}
