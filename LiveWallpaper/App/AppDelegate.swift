import AppKit
import AVFoundation
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    private var menuBarManager: MenuBarManager?
    private var videoWallpaperWindow: VideoWallpaperWindow?
    private var clockWidgetWindow: ClockWidgetWindow?
    private var libraryWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Initialize menu bar
        menuBarManager = MenuBarManager()
        menuBarManager?.delegate = self

        // Initialize video wallpaper window
        videoWallpaperWindow = VideoWallpaperWindow()

        // Initialize clock widget if enabled
        if Preferences.shared.clockWidgetEnabled {
            showClockWidget()
        }

        // Load last video if available
        if let videoPath = Preferences.shared.selectedVideoPath,
           FileManager.default.fileExists(atPath: videoPath) {
            let url = URL(fileURLWithPath: videoPath)
            videoWallpaperWindow?.playVideo(url: url)
        }

        // Observe screen changes
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )

        // Observe sleep/wake
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(willSleep),
            name: NSWorkspace.willSleepNotification,
            object: nil
        )

        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(didWake),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )

        // Observe clock style changes
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(clockStyleDidChange),
            name: .clockStyleDidChange,
            object: nil
        )
    }

    @objc private func clockStyleDidChange() {
        clockWidgetWindow?.updateClockStyle()
    }

    func applicationWillTerminate(_ notification: Notification) {
        videoWallpaperWindow?.stop()
    }

    @objc private func screenParametersChanged() {
        videoWallpaperWindow?.updateFrame()
        clockWidgetWindow?.constrainToScreen()
    }

    @objc private func willSleep() {
        videoWallpaperWindow?.pause()
    }

    @objc private func didWake() {
        if Preferences.shared.selectedVideoPath != nil {
            videoWallpaperWindow?.play()
        }
    }

    private func showClockWidget() {
        if clockWidgetWindow == nil {
            clockWidgetWindow = ClockWidgetWindow()
        }
        clockWidgetWindow?.show()
    }

    private func hideClockWidget() {
        clockWidgetWindow?.hide()
    }

    private func showLibrary() {
        if libraryWindow == nil {
            let libraryView = LibraryView(
                onSelectWallpaper: { [weak self] item in
                    self?.applyWallpaper(item)
                },
                onDismiss: { [weak self] in
                    self?.libraryWindow?.close()
                }
            )

            libraryWindow = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 700, height: 500),
                styleMask: [.titled, .closable, .resizable],
                backing: .buffered,
                defer: false
            )
            libraryWindow?.title = "Flux Library"
            libraryWindow?.contentView = NSHostingView(rootView: libraryView)
            libraryWindow?.center()
        }

        libraryWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func applyWallpaper(_ item: WallpaperItem) {
        Preferences.shared.selectedVideoPath = item.videoURL.path
        videoWallpaperWindow?.playVideo(url: item.videoURL)
    }
}

// MARK: - MenuBarManagerDelegate
extension AppDelegate: MenuBarManagerDelegate {
    func menuBarDidSelectVideo(url: URL) {
        Preferences.shared.selectedVideoPath = url.path
        videoWallpaperWindow?.playVideo(url: url)
    }

    func menuBarDidTogglePlayPause() {
        videoWallpaperWindow?.togglePlayPause()
    }

    func menuBarDidToggleClockWidget(enabled: Bool) {
        Preferences.shared.clockWidgetEnabled = enabled
        if enabled {
            showClockWidget()
        } else {
            hideClockWidget()
        }
    }

    func menuBarDidChangeVolume(_ volume: Float) {
        Preferences.shared.volume = volume
        videoWallpaperWindow?.setVolume(volume)
    }

    func menuBarDidRequestQuit() {
        NSApplication.shared.terminate(nil)
    }

    func menuBarDidRequestLibrary() {
        showLibrary()
    }

    func menuBarDidChangeClockPosition(_ position: ClockPosition) {
        clockWidgetWindow?.setPosition(position)
    }

    var isPlaying: Bool {
        videoWallpaperWindow?.isPlaying ?? false
    }

    var currentVolume: Float {
        Preferences.shared.volume
    }

    var isClockWidgetEnabled: Bool {
        Preferences.shared.clockWidgetEnabled
    }
}
