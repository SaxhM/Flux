import SwiftUI

struct LibraryView: View {
    @StateObject private var libraryManager = WallpaperLibraryManager.shared
    @StateObject private var onlineService = OnlineWallpaperService.shared

    @State private var selectedTab: LibraryTab = .local
    @State private var selectedCategory: WallpaperCategory = .all
    @State private var searchText = ""
    @State private var isSearching = false
    @State private var downloadProgress: [UUID: Double] = [:]

    var onSelectWallpaper: ((WallpaperItem) -> Void)?
    var onDismiss: (() -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView

            Divider()

            // Tab selector
            tabSelector

            Divider()

            // Content
            Group {
                switch selectedTab {
                case .local:
                    localLibraryView
                case .online:
                    onlineLibraryView
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: 700, height: 500)
    }

    // MARK: - Header

    private var headerView: some View {
        HStack {
            Text("Wallpaper Library")
                .font(.title2)
                .fontWeight(.semibold)

            Spacer()

            if selectedTab == .local {
                Button(action: addFromFile) {
                    Label("Add Video", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }

            Button(action: { onDismiss?() }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding()
    }

    // MARK: - Tab Selector

    private var tabSelector: some View {
        HStack(spacing: 0) {
            tabButton(title: "My Wallpapers", tab: .local, icon: "folder.fill")
            tabButton(title: "Online", tab: .online, icon: "globe")
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private func tabButton(title: String, tab: LibraryTab, icon: String) -> some View {
        Button(action: { selectedTab = tab }) {
            HStack {
                Image(systemName: icon)
                Text(title)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(selectedTab == tab ? Color.accentColor : Color.clear)
            .foregroundColor(selectedTab == tab ? .white : .primary)
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Local Library

    private var localLibraryView: some View {
        VStack {
            if libraryManager.allWallpapers.isEmpty {
                emptyLocalView
            } else {
                wallpaperGrid(items: libraryManager.allWallpapers, canDelete: true)
            }
        }
    }

    private var emptyLocalView: some View {
        VStack(spacing: 16) {
            Image(systemName: "film.stack")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("No Wallpapers Yet")
                .font(.title3)
                .fontWeight(.medium)

            Text("Add videos from your computer or download from online library")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button(action: addFromFile) {
                Label("Add Video", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Online Library

    private var onlineLibraryView: some View {
        VStack(spacing: 0) {
            // Search and category bar
            onlineSearchBar

            Divider()

            // Content
            if Preferences.shared.pexelsAPIKey?.isEmpty ?? true {
                apiKeyRequiredView
            } else if onlineService.isLoading {
                loadingView
            } else if let error = onlineService.error {
                errorView(error)
            } else if onlineService.onlineWallpapers.isEmpty {
                emptyOnlineView
            } else {
                wallpaperGrid(items: onlineService.onlineWallpapers, canDelete: false)
            }
        }
    }

    private var onlineSearchBar: some View {
        HStack {
            // Search field
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)

                TextField("Search wallpapers...", text: $searchText)
                    .textFieldStyle(.plain)
                    .onSubmit {
                        Task { await performSearch() }
                    }

                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(8)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)

            // Category picker
            Picker("Category", selection: $selectedCategory) {
                ForEach(WallpaperCategory.allCases, id: \.self) { category in
                    Text(category.rawValue).tag(category)
                }
            }
            .pickerStyle(.menu)
            .frame(width: 120)
            .onChange(of: selectedCategory) { _, _ in
                Task { await loadByCategory() }
            }
        }
        .padding()
    }

    private var apiKeyRequiredView: some View {
        VStack(spacing: 16) {
            Image(systemName: "key.fill")
                .font(.system(size: 48))
                .foregroundStyle(.orange)

            Text("API Key Required")
                .font(.title3)
                .fontWeight(.medium)

            Text("To browse online wallpapers, you need a free Pexels API key.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Link("Get Free API Key", destination: URL(string: "https://www.pexels.com/api/")!)
                .buttonStyle(.borderedProminent)

            Text("Then add it in Settings → API Key")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)

            Text("Loading wallpapers...")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func errorView(_ error: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 48))
                .foregroundStyle(.red)

            Text("Error")
                .font(.title3)
                .fontWeight(.medium)

            Text(error)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button("Try Again") {
                Task { await loadByCategory() }
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var emptyOnlineView: some View {
        VStack(spacing: 16) {
            Image(systemName: "globe")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("No Results")
                .font(.title3)
                .fontWeight(.medium)

            Text("Try a different search or category")
                .foregroundStyle(.secondary)

            Button("Load Popular") {
                Task { await loadByCategory() }
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Wallpaper Grid

    private func wallpaperGrid(items: [WallpaperItem], canDelete: Bool) -> some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 160, maximum: 200), spacing: 16)
            ], spacing: 16) {
                ForEach(items) { item in
                    WallpaperThumbnailView(
                        item: item,
                        downloadProgress: downloadProgress[item.id],
                        canDelete: canDelete,
                        onSelect: { selectWallpaper(item) },
                        onDownload: { downloadWallpaper(item) },
                        onDelete: { deleteWallpaper(item) }
                    )
                }
            }
            .padding()
        }
    }

    // MARK: - Actions

    private func addFromFile() {
        let openPanel = NSOpenPanel()
        openPanel.title = "Select Video File"
        openPanel.allowedContentTypes = [.movie, .mpeg4Movie, .quickTimeMovie]
        openPanel.allowsMultipleSelection = true
        openPanel.canChooseDirectories = false

        if openPanel.runModal() == .OK {
            for url in openPanel.urls {
                Task {
                    try? await libraryManager.addToLibrary(from: url)
                }
            }
        }
    }

    private func selectWallpaper(_ item: WallpaperItem) {
        onSelectWallpaper?(item)
        onDismiss?()
    }

    private func downloadWallpaper(_ item: WallpaperItem) {
        guard let downloadURL = item.downloadURL else { return }

        Task {
            do {
                downloadProgress[item.id] = 0

                let data = try await onlineService.downloadVideo(from: downloadURL) { progress in
                    Task { @MainActor in
                        downloadProgress[item.id] = progress
                    }
                }

                _ = try await libraryManager.saveDownloaded(item, videoData: data)

                await MainActor.run {
                    downloadProgress.removeValue(forKey: item.id)
                }
            } catch {
                print("Download failed: \(error)")
                await MainActor.run {
                    downloadProgress.removeValue(forKey: item.id)
                }
            }
        }
    }

    private func deleteWallpaper(_ item: WallpaperItem) {
        libraryManager.removeFromLibrary(item)
    }

    private func performSearch() async {
        guard !searchText.isEmpty else { return }

        onlineService.isLoading = true
        onlineService.error = nil

        do {
            let results = try await onlineService.searchPexels(query: searchText)
            await MainActor.run {
                onlineService.onlineWallpapers = results
                onlineService.isLoading = false
            }
        } catch {
            await MainActor.run {
                onlineService.error = error.localizedDescription
                onlineService.isLoading = false
            }
        }
    }

    private func loadByCategory() async {
        onlineService.isLoading = true
        onlineService.error = nil

        do {
            let results = try await onlineService.searchByCategory(selectedCategory)
            await MainActor.run {
                onlineService.onlineWallpapers = results
                onlineService.isLoading = false
            }
        } catch {
            await MainActor.run {
                onlineService.error = error.localizedDescription
                onlineService.isLoading = false
            }
        }
    }
}

// MARK: - Library Tab

enum LibraryTab {
    case local
    case online
}

// MARK: - Thumbnail View

struct WallpaperThumbnailView: View {
    let item: WallpaperItem
    let downloadProgress: Double?
    let canDelete: Bool
    let onSelect: () -> Void
    let onDownload: () -> Void
    let onDelete: () -> Void

    @State private var isHovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Thumbnail
            ZStack {
                if let thumbnailURL = item.thumbnailURL {
                    AsyncImage(url: thumbnailURL) { image in
                        image
                            .resizable()
                            .aspectRatio(16/9, contentMode: .fill)
                    } placeholder: {
                        Rectangle()
                            .fill(Color.gray.opacity(0.2))
                            .aspectRatio(16/9, contentMode: .fill)
                            .overlay {
                                ProgressView()
                            }
                    }
                } else {
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))
                        .aspectRatio(16/9, contentMode: .fill)
                        .overlay {
                            Image(systemName: "film")
                                .font(.largeTitle)
                                .foregroundStyle(.secondary)
                        }
                }

                // Hover overlay
                if isHovered {
                    Color.black.opacity(0.5)

                    VStack(spacing: 8) {
                        Button(action: onSelect) {
                            Label("Apply", systemImage: "checkmark.circle.fill")
                        }
                        .buttonStyle(.borderedProminent)

                        if item.source == .pexels {
                            if let progress = downloadProgress {
                                ProgressView(value: progress)
                                    .frame(width: 80)
                            } else {
                                Button(action: onDownload) {
                                    Label("Download", systemImage: "arrow.down.circle")
                                }
                                .buttonStyle(.bordered)
                            }
                        }

                        if canDelete {
                            Button(action: onDelete) {
                                Label("Delete", systemImage: "trash")
                            }
                            .buttonStyle(.bordered)
                            .tint(.red)
                        }
                    }
                }

                // Duration badge
                if let duration = item.duration {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Text(formatDuration(duration))
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.black.opacity(0.7))
                                .foregroundColor(.white)
                                .cornerRadius(4)
                        }
                    }
                    .padding(6)
                }
            }
            .frame(height: 100)
            .clipped()
            .cornerRadius(8)
            .onHover { isHovered = $0 }

            // Info
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(.caption)
                    .fontWeight(.medium)
                    .lineLimit(1)

                HStack {
                    if let resolution = item.resolution {
                        Text(resolution)
                    }
                    if let author = item.author {
                        Text("by \(author)")
                    }
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
        }
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
