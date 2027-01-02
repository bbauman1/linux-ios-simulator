import SwiftUI

/// The calls that NavigationView came with, which many apps still use.
struct OldBarPage: View {
    let mode: NavigationBarItem.TitleDisplayMode
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationView {
            List {
                NavigationLink("Without a back button", destination: Text("Page").navigationBarTitle("No way back").navigationBarBackButtonHidden(true)).accessibilityIdentifier("no-back")
                NavigationLink("Own back button", destination: OwnBackPage()).accessibilityIdentifier("own-back")
                NavigationLink("Without a bar", destination: VStack { Text("Top"); Spacer(); Text("Bottom") }.navigationBarHidden(true)).accessibilityIdentifier("no-bar")
                NavigationLink("Without a title", destination: List { Text("Row") }).accessibilityIdentifier("no-title")
                NavigationLink("Empty title", destination: List { Text("Row") }.navigationBarTitle("", displayMode: .inline)).accessibilityIdentifier("empty-title")
            }
            .navigationBarTitle("Older calls", displayMode: mode)
            .navigationBarItems(leading: Button("Edit") {}, trailing: HStack(spacing: 16) { Button { } label: { Image(systemName: "plus") }; Button { } label: { Image(systemName: "gear") } })
        }
        .navigationViewStyle(.stack)
    }
}
private struct OwnBackPage: View {
    @Environment(\.presentationMode) private var presentation
    var body: some View {
        List { Text("Row") }.navigationBarTitle(Text("Own"), displayMode: .inline).navigationBarBackButtonHidden()
            .navigationBarItems(leading: Button { presentation.wrappedValue.dismiss() } label: { HStack(spacing: 4) { Image(systemName: "arrow.left"); Text("Go back") } }.accessibilityIdentifier("go-back"))
    }
}

struct BarColorsPage: View {
    var body: some View {
        TabView {
            NavigationStack {
                List { ForEach(0..<30) { Text("Row \($0)") } }.navigationTitle("Colors").navigationBarTitleDisplayMode(.inline)
                    .toolbar { Button("Add") {} }
                    .toolbarBackground(.orange, for: .navigationBar, .tabBar).toolbarBackground(.visible, for: .navigationBar, .tabBar).toolbarColorScheme(.dark, for: .navigationBar)
            }
            .tabItem { Label("Forced", systemImage: "star") }
            NavigationStack {
                List { ForEach(0..<30) { Text("Row \($0)") } }.navigationTitle("Large").toolbarBackground(Color.green, for: .navigationBar)
            }
            .tabItem { Label("Scrolled", systemImage: "heart") }
            NavigationStack {
                List { ForEach(0..<30) { Text("Row \($0)") } }.navigationTitle("None").navigationBarTitleDisplayMode(.inline).toolbarBackground(.hidden, for: .navigationBar).toolbar(.hidden, for: .tabBar)
            }
            .tabItem { Label("Hidden", systemImage: "bell") }
        }
    }
}

struct SchemePage: View {
    @State private var isOpen = false
    private var sample: some View { HStack { Text("Text"); Text("Second").foregroundStyle(.secondary); Button("Button") {}.buttonStyle(.bordered); Toggle("", isOn: .constant(true)).labelsHidden() }.padding().background(Color(.systemBackground)) }
    var body: some View {
        VStack(spacing: 20) {
            sample
            sample.environment(\.colorScheme, .dark)
            sample.background(.regularMaterial).environment(\.colorScheme, .dark)
            Button("Dark sheet") { isOpen = true }.accessibilityIdentifier("open")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(.secondarySystemBackground))
        .sheet(isPresented: $isOpen) { VStack { sample; Button("Close") { isOpen = false }.accessibilityIdentifier("close") }.presentationDetents([.medium]).preferredColorScheme(.dark) }
    }
}

struct SheetPage: View {
    let kind: Int
    @State private var isOpen = true
    @State private var taps = 0
    var body: some View {
        ZStack {
            LinearGradient(colors: [.orange, .blue], startPoint: .topLeading, endPoint: .bottomTrailing).ignoresSafeArea()
            VStack { Button("Taps \(taps)") { taps += 1 }.accessibilityIdentifier("behind").padding().background(.white); Text(isOpen ? "open" : "closed"); Spacer() }.padding(.top, 60)
        }
        .sheet(isPresented: $isOpen) {
            switch kind {
            case 0: Text("Thin material").presentationDetents([.medium]).presentationBackground(.thinMaterial).presentationDragIndicator(.visible)
            case 1: Text("Own color and corners").presentationDetents([.height(300)]).presentationBackground(Color.yellow).presentationCornerRadius(60).interactiveDismissDisabled()
            default: Text("Behind stays alive").presentationDetents([.height(200), .medium]).presentationBackgroundInteraction(.enabled(upThrough: .height(200)))
            }
        }
    }
}

/// Alerts and choices from before iOS 15.
struct QuestionsPage: View {
    @State private var hasAlert = false
    @State private var hasChoice = false
    @State private var hasSheet = false
    var body: some View {
        VStack(spacing: 20) {
            Button("Alert") { hasAlert = true }.accessibilityIdentifier("alert")
                .alert(isPresented: $hasAlert) { Alert(title: Text("Delete it?"), message: Text("This can't be undone."), primaryButton: .destructive(Text("Delete")), secondaryButton: .cancel()) }
            Button("Choice") { hasChoice = true }.accessibilityIdentifier("choice")
                .actionSheet(isPresented: $hasChoice) { ActionSheet(title: Text("Sort by"), message: Text("Newest is first now."), buttons: [.default(Text("Newest")), .default(Text("Oldest")), .destructive(Text("Reset")), .cancel()]) }
            Button("No title") { hasSheet = true }.accessibilityIdentifier("untitled")
                .confirmationDialog("Hidden title", isPresented: $hasSheet) { Button("First") {}; Button("Second") {} }
        }
    }
}

struct MenusPage: View {
    @State private var sort = "Name"
    private var items: some View { Group { Button("New", systemImage: "plus") {}; Button("Off") {}.disabled(true); Divider(); Button("Delete", systemImage: "trash", role: .destructive) {} } }
    var body: some View {
        VStack(spacing: 18) {
            Menu("Usual") { items }.accessibilityIdentifier("usual")
            Menu("Bordered") { items }.menuStyle(.button).buttonStyle(.bordered)
            Menu { items } label: { Label("Prominent", systemImage: "ellipsis.circle") }.menuStyle(.button).buttonStyle(.borderedProminent)
            Menu("No arrow") { items }.menuIndicator(.hidden)
            Menu("With an action") { items } primaryAction: { sort = "Date" }.accessibilityIdentifier("action")
            Menu("Sections") {
                Section("Sorted by") { Picker("Sort", selection: $sort) { Text("Name").tag("Name"); Text("Date").tag("Date") } }
                Menu("More") { Button("Deeper") {} }
                ControlGroup { Button("Cut", systemImage: "scissors") {}; Button("Copy", systemImage: "doc.on.doc") {}; Button("Paste", systemImage: "doc.on.clipboard") {} }
            }
            .menuOrder(.fixed).accessibilityIdentifier("sections")
            ControlGroup { Button("Less", systemImage: "minus") {}; Button("More", systemImage: "plus") {} }
            Picker("Sort", selection: $sort) { Text("Name").tag("Name"); Text("Date").tag("Date") }.pickerStyle(.menu)
            Text("Sorted by \(sort)").accessibilityIdentifier("sort")
        }
    }
}
