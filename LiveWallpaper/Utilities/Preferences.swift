import Foundation
import CoreGraphics

class Preferences {
    static let shared = Preferences()

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let selectedVideoPath = "selectedVideoPath"
        static let clockWidgetEnabled = "clockWidgetEnabled"
        static let clockWidgetX = "clockWidgetX"
        static let clockWidgetY = "clockWidgetY"
        static let clockStyle = "clockStyle"
        static let volume = "volume"
        static let launchAtLogin = "launchAtLogin"
        static let showSeconds = "showSeconds"
        static let pexelsAPIKey = "pexelsAPIKey"
    }

    private init() {
        // Register defaults
        defaults.register(defaults: [
            Keys.clockWidgetEnabled: true,
            Keys.clockStyle: ClockStyle.analog.rawValue,
            Keys.volume: 0.0,
            Keys.launchAtLogin: false,
            Keys.showSeconds: true,
            Keys.clockWidgetX: 100.0,
            Keys.clockWidgetY: 100.0
        ])
    }

    var selectedVideoPath: String? {
        get { defaults.string(forKey: Keys.selectedVideoPath) }
        set { defaults.set(newValue, forKey: Keys.selectedVideoPath) }
    }

    var clockWidgetEnabled: Bool {
        get { defaults.bool(forKey: Keys.clockWidgetEnabled) }
        set { defaults.set(newValue, forKey: Keys.clockWidgetEnabled) }
    }

    var clockWidgetPosition: CGPoint {
        get {
            CGPoint(
                x: defaults.double(forKey: Keys.clockWidgetX),
                y: defaults.double(forKey: Keys.clockWidgetY)
            )
        }
        set {
            defaults.set(newValue.x, forKey: Keys.clockWidgetX)
            defaults.set(newValue.y, forKey: Keys.clockWidgetY)
        }
    }

    var clockStyle: ClockStyle {
        get {
            let rawValue = defaults.integer(forKey: Keys.clockStyle)
            return ClockStyle(rawValue: rawValue) ?? .analog
        }
        set {
            defaults.set(newValue.rawValue, forKey: Keys.clockStyle)
        }
    }

    var volume: Float {
        get { defaults.float(forKey: Keys.volume) }
        set { defaults.set(newValue, forKey: Keys.volume) }
    }

    var launchAtLogin: Bool {
        get { defaults.bool(forKey: Keys.launchAtLogin) }
        set { defaults.set(newValue, forKey: Keys.launchAtLogin) }
    }

    var showSeconds: Bool {
        get { defaults.bool(forKey: Keys.showSeconds) }
        set { defaults.set(newValue, forKey: Keys.showSeconds) }
    }

    var pexelsAPIKey: String? {
        get { defaults.string(forKey: Keys.pexelsAPIKey) }
        set { defaults.set(newValue, forKey: Keys.pexelsAPIKey) }
    }
}

enum ClockStyle: Int {
    case analog = 0
    case digital = 1
}
