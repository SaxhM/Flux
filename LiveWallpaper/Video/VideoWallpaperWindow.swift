import AppKit
import AVFoundation

class VideoWallpaperWindow: NSWindow {
    private var playerLayer: AVPlayerLayer?
    private var queuePlayer: AVQueuePlayer?
    private var playerLooper: AVPlayerLooper?
    private var playerView: NSView?

    private(set) var isPlaying: Bool = false

    init() {
        let screen = NSScreen.main ?? NSScreen.screens[0]
        super.init(
            contentRect: screen.frame,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )

        configureWindow()
        setupPlayerView()
    }

    private func configureWindow() {
        // Set to desktop level (below icons, above actual wallpaper)
        level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))

        // Appear on all spaces and stay stationary
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]

        // Don't intercept mouse events
        ignoresMouseEvents = true

        // Transparent background
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false

        // Don't show in expose/mission control
        hidesOnDeactivate = false

        // Always order to back
        orderBack(nil)
    }

    private func setupPlayerView() {
        playerView = NSView(frame: contentView?.bounds ?? .zero)
        playerView?.wantsLayer = true
        playerView?.layer?.backgroundColor = NSColor.black.cgColor
        playerView?.autoresizingMask = [.width, .height]

        if let playerView = playerView {
            contentView?.addSubview(playerView)
        }
    }

    func playVideo(url: URL) {
        // Clean up existing player
        stop()

        // Create player item and queue player
        let asset = AVAsset(url: url)
        let playerItem = AVPlayerItem(asset: asset)
        queuePlayer = AVQueuePlayer(playerItem: playerItem)

        // Create looper for seamless looping
        playerLooper = AVPlayerLooper(player: queuePlayer!, templateItem: playerItem)

        // Create and configure player layer
        playerLayer = AVPlayerLayer(player: queuePlayer)
        playerLayer?.videoGravity = .resizeAspectFill
        playerLayer?.frame = playerView?.bounds ?? .zero
        playerLayer?.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]

        if let playerLayer = playerLayer {
            playerView?.layer?.addSublayer(playerLayer)
        }

        // Set volume
        queuePlayer?.volume = Preferences.shared.volume

        // Start playback
        queuePlayer?.play()
        isPlaying = true

        // Show window
        orderBack(nil)
    }

    func play() {
        queuePlayer?.play()
        isPlaying = true
    }

    func pause() {
        queuePlayer?.pause()
        isPlaying = false
    }

    func togglePlayPause() {
        if isPlaying {
            pause()
        } else {
            play()
        }
    }

    func stop() {
        queuePlayer?.pause()
        queuePlayer = nil
        playerLooper = nil
        playerLayer?.removeFromSuperlayer()
        playerLayer = nil
        isPlaying = false
    }

    func setVolume(_ volume: Float) {
        queuePlayer?.volume = volume
    }

    func updateFrame() {
        guard let screen = NSScreen.main else { return }
        setFrame(screen.frame, display: true)
        playerLayer?.frame = playerView?.bounds ?? .zero
    }
}
