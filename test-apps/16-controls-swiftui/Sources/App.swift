import SwiftUI

/// Controls and bars that the other apps leave out. The page comes from the launch argument `-page <name>`.
@main struct ControlsApp: App {
    var body: some Scene {
        WindowGroup {
            switch UserDefaults.standard.string(forKey: "page") ?? "gauges" {
            case "groups": GroupsPage()
            case "bar": BarPage(kind: 0)
            case "bar-single": BarPage(kind: 1)
            case "bar-group": BarPage(kind: 2)
            case "bar-status": BarPage(kind: 3)
            case "title-menu": TitleMenuPage()
            case "suggestions": SuggestionsPage()
            default: GaugesPage()
            }
        }
    }
}

struct GaugesPage: View {
    var body: some View {
        VStack(spacing: 24) {
            Gauge(value: 0.4) { Text("Fuel") }
            Gauge(value: 0.4) { Text("Fuel") } currentValueLabel: { Text("40%") } minimumValueLabel: { Text("E") } maximumValueLabel: { Text("F") }
            Gauge(value: 0.4) { Text("Fuel") } currentValueLabel: { Text("40%") }.gaugeStyle(.linearCapacity).tint(.green)
            Gauge(value: 0.4) { Text("Fuel") } currentValueLabel: { Text("40") } minimumValueLabel: { Text("0") } maximumValueLabel: { Text("9") }.gaugeStyle(.accessoryLinear)
            Gauge(value: 0.4) { Text("Fuel") } currentValueLabel: { Text("40") }.gaugeStyle(.accessoryLinearCapacity)
            HStack(spacing: 24) {
                Gauge(value: 0.7) { Text("km") } currentValueLabel: { Text("70") }.gaugeStyle(.accessoryCircular)
                Gauge(value: 62, in: 50...80) { Text("F") } currentValueLabel: { Text("62") } minimumValueLabel: { Text("50") } maximumValueLabel: { Text("80") }.gaugeStyle(.accessoryCircular).tint(.orange)
                Gauge(value: 0.7) { Text("km") } currentValueLabel: { Text("70") }.gaugeStyle(.accessoryCircularCapacity)
            }
        }
        .padding()
    }
}

struct GroupsPage: View {
    @State private var color = Color.orange
    var body: some View {
        VStack(spacing: 24) {
            ControlGroup { Button("Bold", systemImage: "bold") {}; Button("Italic", systemImage: "italic") {}; Button("Underline", systemImage: "underline") {} }
            ControlGroup { Button("Cut") {}; Button("Copy") {} }
            ColorPicker("Color", selection: $color)
            Menu("Edit") {
                ControlGroup { Button("Cut", systemImage: "scissors") {}; Button("Copy", systemImage: "doc.on.doc") {}; Button("Paste", systemImage: "doc.on.clipboard") {} }
                Button("Select all") {}
            }
            Spacer()
        }
        .padding()
    }
}

/// Four ways to fill the bar at the bottom: with a spacer, a single button, buttons without spacers, and a text in the middle.
struct BarPage: View {
    let kind: Int
    var body: some View {
        NavigationStack {
            List(0..<30) { Text("Row \($0)") }
                .navigationTitle("Bar")
                .toolbar {
                    ToolbarItemGroup(placement: .bottomBar) {
                        switch kind {
                        case 0:
                            Button("Like", systemImage: "heart") {}
                            Spacer()
                            Button("Select") {}
                        case 1: Button("New", systemImage: "square.and.pencil") {}
                        case 2:
                            Button("Like", systemImage: "heart") {}
                            Button("Share", systemImage: "square.and.arrow.up") {}
                            Button("Select") {}
                        default:
                            Button("Like", systemImage: "heart") {}
                            Spacer()
                            Text("30 rows").font(.footnote)
                            Spacer()
                            Button("New", systemImage: "square.and.pencil") {}
                        }
                    }
                }
        }
    }
}

struct TitleMenuPage: View {
    var body: some View {
        NavigationStack {
            List(0..<5) { Text("Row \($0)") }.navigationTitle("Document").navigationBarTitleDisplayMode(.inline)
                .toolbarTitleMenu { Button("Rename", systemImage: "pencil") {}; Button("Move", systemImage: "folder") {} }
        }
    }
}

struct SuggestionsPage: View {
    @State private var query = ""
    var body: some View {
        NavigationStack {
            List(0..<5) { Text("Row \($0) \(query)") }.navigationTitle("Fruit").searchable(text: $query)
                .searchSuggestions {
                    ForEach(["Apple", "Apricot", "Banana"].filter { query.isEmpty || $0.hasPrefix(query) }, id: \.self) { Text($0).searchCompletion($0) }
                }
        }
    }
}
