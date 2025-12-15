import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @AppStorage("clockWidgetEnabled") private var clockWidgetEnabled = true
    @AppStorage("clockStyle") private var clockStyle = 0
    @AppStorage("showSeconds") private var showSeconds = true
    @AppStorage("volume") private var volume: Double = 0.0
    @AppStorage("launchAtLogin") private var launchAtLogin = false
    @AppStorage("pexelsAPIKey") private var pexelsAPIKey = ""

    var body: some View {
        TabView {
            GeneralSettingsView(
                clockWidgetEnabled: $clockWidgetEnabled,
                clockStyle: $clockStyle,
                showSeconds: $showSeconds,
                launchAtLogin: $launchAtLogin
            )
            .tabItem {
                Label("General", systemImage: "gear")
            }

            VideoSettingsView(volume: $volume)
                .tabItem {
                    Label("Video", systemImage: "play.rectangle")
                }

            OnlineSettingsView(pexelsAPIKey: $pexelsAPIKey)
                .tabItem {
                    Label("Online Library", systemImage: "globe")
                }

            AboutView()
                .tabItem {
                    Label("About", systemImage: "info.circle")
                }
        }
        .frame(width: 450, height: 350)
    }
}

struct GeneralSettingsView: View {
    @Binding var clockWidgetEnabled: Bool
    @Binding var clockStyle: Int
    @Binding var showSeconds: Bool
    @Binding var launchAtLogin: Bool

    var body: some View {
        Form {
            Section {
                Toggle("Show Clock Widget", isOn: $clockWidgetEnabled)

                if clockWidgetEnabled {
                    Picker("Clock Style", selection: $clockStyle) {
                        Text("Analog").tag(0)
                        Text("Digital").tag(1)
                    }
                    .pickerStyle(.segmented)

                    if clockStyle == 1 {
                        Toggle("Show Seconds", isOn: $showSeconds)
                    }
                }
            } header: {
                Text("Clock Widget")
            }

            Section {
                Toggle("Launch at Login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, newValue in
                        updateLaunchAtLogin(enabled: newValue)
                    }
            } header: {
                Text("Startup")
            }
        }
        .formStyle(.grouped)
        .padding()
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

struct VideoSettingsView: View {
    @Binding var volume: Double

    var body: some View {
        Form {
            Section {
                HStack {
                    Image(systemName: "speaker.fill")
                    Slider(value: $volume, in: 0...1)
                    Image(systemName: "speaker.wave.3.fill")
                }

                Text("Volume: \(Int(volume * 100))%")
                    .foregroundStyle(.secondary)
            } header: {
                Text("Audio")
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

struct OnlineSettingsView: View {
    @Binding var pexelsAPIKey: String

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Pexels API Key")
                        .fontWeight(.medium)

                    SecureField("Enter your API key", text: $pexelsAPIKey)
                        .textFieldStyle(.roundedBorder)

                    Text("Get a free API key from pexels.com/api")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Link("Get Free API Key", destination: URL(string: "https://www.pexels.com/api/")!)
                        .font(.caption)
                }
            } header: {
                Text("Online Wallpaper Library")
            } footer: {
                Text("The API key is stored locally and used to browse and download free wallpapers from Pexels.")
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}

struct AboutView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "play.rectangle.fill")
                .font(.system(size: 64))
                .foregroundStyle(.blue)

            Text("Flux")
                .font(.title)
                .fontWeight(.semibold)

            Text("Version 1.0.0")
                .foregroundStyle(.secondary)

            Text("A native macOS app for live video wallpapers and desktop widgets.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            Text("by: Sax")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer()

            Text("Made with Swift and SwiftUI")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding()
    }
}

#Preview {
    SettingsView()
}
