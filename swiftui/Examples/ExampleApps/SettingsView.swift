import SwiftUI

public final class SettingsModel: ObservableObject {
    @Published public var name = "Ada"
    @Published public var volume = 0.5
    @Published public var guests = 2
    public init() {}
}

/// ObservableObject, form controls and tabs.
public struct SettingsView: View {
    @StateObject private var model = SettingsModel()
    @State private var isDark = false
    @State private var size = "Medium"
    @State private var tab = "form"
    public init() {}
    public var body: some View {
        TabView(selection: $tab) {
            Form {
                Section("Profile") {
                    TextField("Name", text: $model.name).accessibilityIdentifier("name")
                    Toggle("Dark mode", isOn: $isDark).accessibilityIdentifier("dark")
                }
                Section("Options") {
                    Slider(value: $model.volume).accessibilityIdentifier("volume")
                    Stepper("Guests: \(model.guests)", value: $model.guests, in: 1...4)
                    Picker("Size", selection: $size) {
                        ForEach(["Small", "Medium", "Large"], id: \.self) { Text($0) }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .tabItem { Label("Settings", systemImage: "gear") }
            .tag("form")
            ProfileCard().environmentObject(model)
                .tabItem { Label("Profile", systemImage: "person") }
                .tag("card")
        }
        .environment(\.colorScheme, isDark ? .dark : .light)
    }
}

struct ProfileCard: View {
    @EnvironmentObject private var model: SettingsModel
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(model.name).font(.title).bold()
                Text("\(model.guests) guests").font(.caption).foregroundStyle(.secondary)
            }
            GeometryReader { proxy in
                Capsule().fill(.tint).frame(width: proxy.size.width * model.volume).accessibilityElement().accessibilityIdentifier("bar")
            }
            .frame(height: 8)
            Text(scheme == .dark ? "Dark" : "Light").accessibilityIdentifier("scheme")
        }
        .padding(20)
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .shadow(radius: 8, y: 2)
        .padding()
    }
}
