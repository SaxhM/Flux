import AppKit
import ServiceManagement
import UniformTypeIdentifiers

enum ClockPosition: String, CaseIterable {
    case topLeft = "Top Left"
    case topCenter = "Top Center"
    case topRight = "Top Right"
    case centerLeft = "Center Left"
    case center = "Center"
    case centerRight = "Center Right"
    case bottomLeft = "Bottom Left"
    case bottomCenter = "Bottom Center"
    case bottomRight = "Bottom Right"
}

protocol MenuBarManagerDelegate: AnyObject {
    func menuBarDidSelectVideo(url: URL)
    func menuBarDidTogglePlayPause()
    func menuBarDidToggleClockWidget(enabled: Bool)
    func menuBarDidChangeVolume(_ volume: Float)
    func menuBarDidRequestQuit()
    func menuBarDidRequestLibrary()
    func menuBarDidChangeClockPosition(_ position: ClockPosition)

    var isPlaying: Bool { get }
    var currentVolume: Float { get }
    var isClockWidgetEnabled: Bool { get }
}

class MenuBarManager: NSObject {
    weak var delegate: MenuBarManagerDelegate?

    private var statusItem: NSStatusItem?
    private var playPauseMenuItem: NSMenuItem?
    private var clockWidgetMenuItem: NSMenuItem?
    private var volumeSlider: NSSlider?

    override init() {
        super.init()
        setupStatusItem()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "play.rectangle.fill", accessibilityDescription: "Live Wallpaper")
            button.image?.isTemplate = true
        }

        setupMenu()
    }

    private func setupMenu() {
        let menu = NSMenu()

        // Play/Pause
        playPauseMenuItem = NSMenuItem(
            title: "Play",
            action: #selector(togglePlayPause),
            keyEquivalent: "p"
        )
        playPauseMenuItem?.target = self
        menu.addItem(playPauseMenuItem!)

        menu.addItem(NSMenuItem.separator())

        // Wallpaper Library
        let libraryItem = NSMenuItem(
            title: "Wallpaper Library...",
            action: #selector(openLibrary),
            keyEquivalent: "l"
        )
        libraryItem.target = self
        menu.addItem(libraryItem)

        // Select Video
        let selectVideoItem = NSMenuItem(
            title: "Select Video File...",
            action: #selector(selectVideo),
            keyEquivalent: "o"
        )
        selectVideoItem.target = self
        menu.addItem(selectVideoItem)

        menu.addItem(NSMenuItem.separator())

        // Clock Widget Toggle
        clockWidgetMenuItem = NSMenuItem(
            title: "Show Clock Widget",
            action: #selector(toggleClockWidget),
            keyEquivalent: "c"
        )
        clockWidgetMenuItem?.target = self
        clockWidgetMenuItem?.state = Preferences.shared.clockWidgetEnabled ? .on : .off
        menu.addItem(clockWidgetMenuItem!)

        // Clock Style Submenu
        let clockStyleMenu = NSMenu()

        let analogItem = NSMenuItem(
            title: "Analog",
            action: #selector(setAnalogStyle),
            keyEquivalent: ""
        )
        analogItem.target = self
        analogItem.state = Preferences.shared.clockStyle == .analog ? .on : .off
        clockStyleMenu.addItem(analogItem)

        let digitalItem = NSMenuItem(
            title: "Digital",
            action: #selector(setDigitalStyle),
            keyEquivalent: ""
        )
        digitalItem.target = self
        digitalItem.state = Preferences.shared.clockStyle == .digital ? .on : .off
        clockStyleMenu.addItem(digitalItem)

        let clockStyleSubmenu = NSMenuItem(title: "Clock Style", action: nil, keyEquivalent: "")
        clockStyleSubmenu.submenu = clockStyleMenu
        menu.addItem(clockStyleSubmenu)

        // Clock Position Submenu
        let clockPositionMenu = NSMenu()
        for position in ClockPosition.allCases {
            let positionItem = NSMenuItem(
                title: position.rawValue,
                action: #selector(setClockPosition(_:)),
                keyEquivalent: ""
            )
            positionItem.target = self
            positionItem.representedObject = position
            clockPositionMenu.addItem(positionItem)
        }

        let clockPositionSubmenu = NSMenuItem(title: "Clock Position", action: nil, keyEquivalent: "")
        clockPositionSubmenu.submenu = clockPositionMenu
        menu.addItem(clockPositionSubmenu)

        menu.addItem(NSMenuItem.separator())

        // Volume
        let volumeItem = NSMenuItem(title: "Volume", action: nil, keyEquivalent: "")

        let volumeView = NSView(frame: NSRect(x: 0, y: 0, width: 180, height: 30))

        let volumeLabel = NSTextField(labelWithString: "Volume:")
        volumeLabel.frame = NSRect(x: 10, y: 5, width: 50, height: 20)
        volumeView.addSubview(volumeLabel)

        volumeSlider = NSSlider(value: Double(Preferences.shared.volume), minValue: 0, maxValue: 1, target: self, action: #selector(volumeChanged))
        volumeSlider?.frame = NSRect(x: 65, y: 5, width: 100, height: 20)
        volumeView.addSubview(volumeSlider!)

        volumeItem.view = volumeView
        menu.addItem(volumeItem)

        menu.addItem(NSMenuItem.separator())

        // Launch at Login
        let launchAtLoginItem = NSMenuItem(
            title: "Launch at Login",
            action: #selector(toggleLaunchAtLogin),
            keyEquivalent: ""
        )
        launchAtLoginItem.target = self
        launchAtLoginItem.state = Preferences.shared.launchAtLogin ? .on : .off
        menu.addItem(launchAtLoginItem)

        menu.addItem(NSMenuItem.separator())

        // About
        let aboutItem = NSMenuItem(
            title: "About Flux",
            action: #selector(showAbout),
            keyEquivalent: ""
        )
        aboutItem.target = self
        menu.addItem(aboutItem)

        menu.addItem(NSMenuItem.separator())

        // Quit
        let quitItem = NSMenuItem(
            title: "Quit",
            action: #selector(quit),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem?.menu = menu
    }

    @objc private func togglePlayPause() {
        delegate?.menuBarDidTogglePlayPause()
        updatePlayPauseState()
    }

    @objc private func openLibrary() {
        delegate?.menuBarDidRequestLibrary()
    }

    @objc private func selectVideo() {
        let openPanel = NSOpenPanel()
        openPanel.title = "Select Video File"
        openPanel.allowedContentTypes = [.movie, .mpeg4Movie, .quickTimeMovie]
        openPanel.allowsMultipleSelection = false
        openPanel.canChooseDirectories = false

        if openPanel.runModal() == .OK, let url = openPanel.url {
            delegate?.menuBarDidSelectVideo(url: url)
            updatePlayPauseState()
        }
    }

    @objc private func toggleClockWidget() {
        let newState = !Preferences.shared.clockWidgetEnabled
        clockWidgetMenuItem?.state = newState ? .on : .off
        delegate?.menuBarDidToggleClockWidget(enabled: newState)
    }

    @objc private func setAnalogStyle() {
        Preferences.shared.clockStyle = .analog
        updateClockStyleMenu()
        NotificationCenter.default.post(name: .clockStyleDidChange, object: nil)
    }

    @objc private func setDigitalStyle() {
        Preferences.shared.clockStyle = .digital
        updateClockStyleMenu()
        NotificationCenter.default.post(name: .clockStyleDidChange, object: nil)
    }

    @objc private func setClockPosition(_ sender: NSMenuItem) {
        guard let position = sender.representedObject as? ClockPosition else { return }
        delegate?.menuBarDidChangeClockPosition(position)
    }

    @objc private func volumeChanged() {
        guard let slider = volumeSlider else { return }
        let volume = Float(slider.doubleValue)
        delegate?.menuBarDidChangeVolume(volume)
    }

    @objc private func toggleLaunchAtLogin(_ sender: NSMenuItem) {
        let newState = !Preferences.shared.launchAtLogin
        Preferences.shared.launchAtLogin = newState
        sender.state = newState ? .on : .off

        // Update launch at login using SMAppService (macOS 13+)
        updateLaunchAtLogin(enabled: newState)
    }

    @objc private func showAbout() {
        let alert = NSAlert()
        alert.messageText = "Flux"
        alert.informativeText = "A native macOS app for live video wallpapers and desktop widgets.\n\nby: Sax\n\nVersion 1.0.0"
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    @objc private func quit() {
        delegate?.menuBarDidRequestQuit()
    }

    private func updatePlayPauseState() {
        let isPlaying = delegate?.isPlaying ?? false
        playPauseMenuItem?.title = isPlaying ? "Pause" : "Play"
    }

    private func updateClockStyleMenu() {
        guard let menu = statusItem?.menu else { return }

        for item in menu.items {
            if item.title == "Clock Style", let submenu = item.submenu {
                for subItem in submenu.items {
                    if subItem.title == "Analog" {
                        subItem.state = Preferences.shared.clockStyle == .analog ? .on : .off
                    } else if subItem.title == "Digital" {
                        subItem.state = Preferences.shared.clockStyle == .digital ? .on : .off
                    }
                }
            }
        }
    }

    private func updateLaunchAtLogin(enabled: Bool) {
        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                print("Failed to update launch at login: \(error)")
            }
        }
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let clockStyleDidChange = Notification.Name("clockStyleDidChange")
}
