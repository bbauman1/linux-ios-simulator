import SwiftUI

@main
struct SettingsApp: App {
    var body: some Scene {
        WindowGroup { SettingsView() }
    }
}

enum Theme: String, CaseIterable, Identifiable {
    case auto = "Auto", light = "Light", dark = "Dark"
    var id: Self { self }
}

struct Settings: Equatable {
    var name = ""
    var wifi = true
    var volume = 0.5
    var copies = 1
    var theme = Theme.auto
    var language = "English"
    var date = Date(timeIntervalSince1970: 1_767_225_600) // 1 January 2026
}

/// One row for each common control, in a grouped form.
struct SettingsView: View {
    @State private var settings = Settings()
    @State private var confirmsReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Profile") {
                    TextField("Your name", text: $settings.name)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .accessibilityIdentifier("name")
                }
                ConnectionSection(wifi: $settings.wifi)
                ControlsSection(settings: $settings)
                Section {
                    Button("Reset All Settings", role: .destructive) { confirmsReset = true }
                        .accessibilityIdentifier("reset")
                }
            }
            .navigationTitle("Settings")
            .alert("Reset All Settings?", isPresented: $confirmsReset) {
                Button("Cancel", role: .cancel) {}
                Button("Reset", role: .destructive) { settings = Settings() }
            } message: {
                Text("Every value on this screen returns to its default.")
            }
        }
    }
}

struct ConnectionSection: View {
    @Binding var wifi: Bool

    var body: some View {
        Section("Connection") {
            Toggle("Wi-Fi", isOn: $wifi).accessibilityIdentifier("wifi")
            LabeledContent("Network", value: wifi ? "Home" : "Off").accessibilityIdentifier("network")
        }
    }
}

struct ControlsSection: View {
    @Binding var settings: Settings

    var body: some View {
        Section("Controls") {
            HStack {
                Text("Volume \(Int((settings.volume * 100).rounded()))%").accessibilityIdentifier("volumeLabel")
                Spacer()
                Slider(value: $settings.volume).frame(width: 180).accessibilityIdentifier("volume")
            }
            Stepper("Copies: \(settings.copies)", value: $settings.copies, in: 1...9).accessibilityIdentifier("copies")
            Picker("Theme", selection: $settings.theme) {
                ForEach(Theme.allCases) { Text($0.rawValue) }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("theme")
            Picker("Language", selection: $settings.language) {
                ForEach(["English", "Français", "日本語"], id: \.self) { Text(verbatim: $0) }
            }
            .accessibilityIdentifier("language")
            DatePicker("Start date", selection: $settings.date, displayedComponents: .date)
                .environment(\.timeZone, TimeZone(identifier: "UTC")!)
                .accessibilityIdentifier("date")
            ProgressView(value: 0.3).accessibilityIdentifier("progress")
        }
    }
}
