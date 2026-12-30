import SwiftUI
import UserNotifications

@main struct DemoApp: App {
    @MainActor static var isOnScreen = false  // for the unit tests
    @State private var tab = UserDefaults.standard.string(forKey: "tab") ?? "Items"
    var body: some Scene {
        WindowGroup {
            if tab == "Groups" { GroupsView() } else { tabs }
        }
    }
    private var tabs: some View {
            TabView(selection: $tab) {
                ItemsView().tabItem { Label("Items", systemImage: "list.bullet") }.tag("Items")
                FormView().tabItem { Label("Form", systemImage: "square.and.pencil") }.tag("Form")
                MoreView().tabItem { Label("More", systemImage: "ellipsis") }.tag("More")
            }
            .onAppear { Self.isOnScreen = true }
    }
}

/// Not a tab. `-tab Groups` opens it alone, to see what is left of elements that are put together.
struct GroupsView: View {
    @State private var flips = 0
    private func words(_ name: String) -> some View {
        VStack { Text("Small \(name)"); Text("Large \(name)").accessibilityIdentifier("\(name)Text"); Image(systemName: "star") }
    }
    var body: some View {
        VStack(spacing: 16) {
            words("combined").accessibilityElement(children: .combine)
            words("tapped").onTapGesture { flips += 1 }.accessibilityElement(children: .combine).accessibilityAddTraits(.isButton)
            HStack { words("busy"); Menu("Options") { Button("One") {} }.accessibilityIdentifier("options") }.accessibilityElement(children: .combine)
            words("contained").accessibilityElement(children: .contain).accessibilityIdentifier("box")
            words("ignored").accessibilityElement(children: .ignore).accessibilityLabel("Instead")
            Button { flips += 1 } label: { words("button") }
            Button { flips += 1 } label: { words("named") }.accessibilityLabel("Named").accessibilityIdentifier("namedButton")
            Text("Flips \(flips)")
        }
    }
}

struct ItemsView: View {
    @State private var items = (1...40).map { "Item \($0)" }
    @State private var added = 0
    var body: some View {
        NavigationStack {
            List {
                ForEach(items, id: \.self) { item in NavigationLink(item, value: item) }
                    .onDelete { items.remove(atOffsets: $0) }
            }
            .listStyle(.plain)
            .navigationTitle("Items")
            .navigationDestination(for: String.self) { item in
                Text("Detail of \(item)").accessibilityIdentifier("detail").navigationTitle(item).navigationBarTitleDisplayMode(.inline)
            }
            .toolbar { Button("Add") { added += 1; items.insert("New \(added)", at: 0) }.accessibilityIdentifier("add") }
        }
    }
}

struct FormView: View {
    @State private var name = ""
    @State private var password = ""
    @State private var notes = ""
    @State private var greeting = ""
    @State private var isOn = false
    @State private var volume = 0.5
    @State private var count = 0
    @State private var size = "Small"
    @State private var fruit = "Apple"
    @FocusState private var isTyping: Bool
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                TextField("Name", text: $name).accessibilityIdentifier("name").textFieldStyle(.roundedBorder).autocorrectionDisabled().focused($isTyping)
                    .onSubmit { greeting = "Submitted \(name)" }
                SecureField("Password", text: $password).accessibilityIdentifier("password").textFieldStyle(.roundedBorder)
                Button("Greet") { greeting = "Hello, \(name)!"; isTyping = false }.disabled(name.isEmpty)
                Text(greeting.isEmpty ? (ProcessInfo.processInfo.environment["START_TEXT"] ?? "Nobody yet") : greeting).accessibilityIdentifier("greeting")
                Toggle("Notify", isOn: $isOn)
                Text(isOn ? "Notifications on" : "Notifications off")
                Slider(value: $volume).accessibilityIdentifier("volume")
                Text("Volume \(Int((volume * 100).rounded()))").accessibilityIdentifier("volumeText")
                Stepper("Count \(count)", value: $count)
                Picker("Size", selection: $size) { ForEach(["Small", "Medium", "Large"], id: \.self) { Text($0) } }.pickerStyle(.segmented)
                Text("Size \(size)")
                Picker("Fruit", selection: $fruit) { ForEach(["Apple", "Banana", "Cherry", "Date"], id: \.self) { Text($0) } }.pickerStyle(.wheel).frame(height: 120).clipped()
                Text("Fruit \(fruit)")
                Color.clear.frame(height: 500)
                Text("The end").accessibilityIdentifier("end")
            }.padding()
        }
    }
}

struct MoreView: View {
    @State private var showsAlert = false
    @State private var showsSheet = false
    @State private var showsChoice = false
    @State private var answer = "No answer"
    @State private var isLoaded = false
    @State private var isLoading = false
    @State private var taps = "No gesture"
    var body: some View {
        VStack(spacing: 20) {
            Text(answer).accessibilityIdentifier("answer")
            Button("Show alert") { showsAlert = true }
                .alert("Delete everything?", isPresented: $showsAlert) {
                    Button("Delete", role: .destructive) { answer = "Deleted" }
                    Button("Cancel", role: .cancel) { answer = "Canceled" }
                } message: { Text("You can't undo this.") }
            Button("Show sheet") { showsSheet = true }
                .sheet(isPresented: $showsSheet) { VStack(spacing: 20) { Text("Inside the sheet"); Button("Close") { showsSheet = false } } }
            Button("Load") {
                isLoading = true
                Task { try? await Task.sleep(for: .seconds(1.5)); isLoading = false; isLoaded = true }
            }
            if isLoading { ProgressView().accessibilityIdentifier("spinner") }
            if isLoaded { Text("Loaded") }
            Button("Ask to notify") {
                UNUserNotificationCenter.current().requestAuthorization(options: [.alert]) { granted, _ in DispatchQueue.main.async { answer = granted ? "Allowed" : "Denied" } }
            }
            Text(taps).accessibilityIdentifier("gesture").frame(width: 240, height: 80).background(Color.yellow)
                .onTapGesture(count: 2) { taps = "Double tap" }.onLongPressGesture(minimumDuration: 0.8) { taps = "Long press" }
        }
    }
}
