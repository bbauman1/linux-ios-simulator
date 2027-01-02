@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

private struct ToneKey: ContainerValueKey { static let defaultValue = "plain" }
extension ContainerValues { fileprivate var tone: String { get { self[ToneKey.self] } set { self[ToneKey.self] = newValue } } }

@MainActor struct ContainerTests {
    @Test func containersReadTheirViews() {
        struct Cards<Content: View>: View {
            @ViewBuilder var content: Content
            var body: some View {
                VStack(spacing: 0) {
                    ForEach(subviews: content) { view in HStack(spacing: 0) { Text(view.containerValues.tone); view } }
                    Group(subviews: content) { all in Text("\(all.count) cards"); if let last = all.last { last } }
                }
            }
        }
        let h = host(400, 400, Cards { Text("one"); ForEach(2..<4) { Text("item \($0)").containerValue(\.tone, "loud") } })
        #expect(h.labels == ["plain", "one", "loud", "item 2", "loud", "item 3", "3 cards", "item 3"])
    }
    @Test func aViewCanChooseWhereSettingsAreKept() {
        struct Level: View { @AppStorage("level") var level = 1; var body: some View { Button("Level \(level)") { level += 1 } } }
        let name = "chosen-\(UUID())", store = UserDefaults(suiteName: name)!
        defer { store.removePersistentDomain(forName: name) }
        store.set(7, forKey: "level")
        let h = host(400, 400, Level().defaultAppStorage(store))
        #expect(h.labels == ["Level 7"])
        // Without frameworks/, Foundation doesn't tell when a setting changes.
        #if canImport(FoundationAdditions)
        store.set(8, forKey: "level"); h.render()
        #expect(h.labels == ["Level 8"])
        #else
        h.tap(h.element(label: "Level 7"))
        #expect(h.labels == ["Level 8"] && store.integer(forKey: "level") == 8)
        #endif
    }
    @Test func containersReadTheirSections() {
        let h = host(400, 400, VStack(spacing: 0) {
            ForEach(sections: Group { Text("loose"); Section("Fruit") { Text("Pear"); Text("Fig") } }) { section in
                Text("\(section.content.count) in"); section.header; section.content
            }
        })
        #expect(h.labels == ["1 in", "loose", "2 in", "Fruit", "Pear", "Fig"])
    }
    @Test func pinchesMagnifyAndTurn() {
        var scale = 1.0, ends: [(Double?, Double?)] = [], anchor = UnitPoint.zero, old = 0.0
        let both = MagnifyGesture().onChanged { scale = $0.magnification; anchor = $0.startAnchor }.simultaneously(with: RotateGesture())
            .onEnded { ends.append(($0.first.map { Double($0.magnification) }, $0.second?.rotation.degrees)) }
        let h = host(200, 200, VStack(spacing: 0) { Color.red.frame(width: 100, height: 100).gesture(both); Color.blue.frame(width: 100, height: 100).gesture(MagnificationGesture().onChanged { old = $0 }) })
        _ = h.render()
        h.pinchBegan(at: CGPoint(x: 75, y: 50), time: 1)
        h.pinchChanged(scale: 1.5, rotation: .degrees(20), time: 1.1)
        #expect(scale == 1.5 && anchor == UnitPoint(x: 0.25, y: 0.5))
        h.pinchChanged(scale: 2, rotation: .degrees(30), time: 1.2)
        h.pinchEnded(time: 1.3)
        // One end for both gestures.
        #expect(ends.count == 1 && ends.first?.0 == 2 && abs((ends.first?.1 ?? 0) - 30) < 0.001)
        h.pinchBegan(at: CGPoint(x: 75, y: 150), time: 2); h.pinchChanged(scale: 0.5, time: 2.1); h.pinchEnded(time: 2.2)
        #expect(old == 0.5 && scale == 2)
    }
    @Test func gaugesAndStoredValues() {
        let store = UserDefaults(suiteName: "ContainerTests")!
        for key in ["name", "place"] { store.removeObject(forKey: key) }
        struct Settings: View {
            @AppStorage("name", store: UserDefaults(suiteName: "ContainerTests")!) var name: String?
            @AppStorage("place", store: UserDefaults(suiteName: "ContainerTests")!) var place: URL?
            var body: some View {
                VStack { Text(name ?? "nobody"); Text(place?.host ?? "nowhere"); Button("Set") { name = "Ada"; place = URL(string: "https://a.example/x") }; Gauge(value: 30, in: 0...120) { Text("Speed") } }
            }
        }
        let h = host(300, 300, Settings())
        #expect(h.labels.contains("nobody") && h.labels.contains("nowhere") && h.element(label: "Speed")?.value == "25%")
        _ = h.element(label: "Set").map { h.tap($0) }
        #expect(h.labels.contains("Ada") && h.labels.contains("a.example"))
    }
    @Test func customAnimationsRunTheirCourse() {
        struct Half: CustomAnimation {
            func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? {
                guard time < 1 else { return nil }
                var part = value; part.scale(by: time * time); return part
            }
        }
        let curve = Animation(Half()).curve
        #expect(abs(curve.duration - 1) < 0.01 && abs(curve.progress(0.5) - 0.25) < 0.001 && curve.progress(1.1) == 1)
        #expect(Animation(Half()) == Animation(Half()))
    }
    @Test func listsOfNumbersAndBindings() {
        struct Entry: Identifiable { let id: Int; var isOn: Bool }
        struct Page: View {
            @State var entries = [Entry(id: 1, isOn: false), Entry(id: 2, isOn: true)]
            @State var picked: Int?
            var body: some View {
                VStack {
                    List(0..<2) { Text("Number \($0)") }
                    List(5..<7, selection: $picked) { Text("Choice \($0)") }
                    List($entries) { $entry in Toggle("Entry \(entry.id)", isOn: $entry.isOn) }
                }
            }
        }
        let labels = phone(Page()).labels
        for wanted in ["Number 1", "Choice 6", "Entry 2"] { #expect(labels.contains(wanted)) }
    }
    @Test func keyboardsOutsideTheHost() {
        struct Page: View {
            @State var amount = ""
            var body: some View {
                NavigationStack {
                    VStack { TextField("Amount", text: $amount).submitLabel(.next).accessibilityIdentifier("amount"); Spacer(); Text("Below") }
                        .toolbar { ToolbarItemGroup(placement: .keyboard) { Button("Finish") {} } }
                }
            }
        }
        let h = phone(Page())
        #expect(h.wantedKeyboard == nil && !h.labels.contains("Finish"))
        h.tap(h.element(identifier: "amount"))
        #expect(h.wantedKeyboard?.returnKey == "next" && h.wantedKeyboard?.isSecure == false && h.wantedKeyboard?.isDark == false)
        h.outsideKeyboardHeight = 300
        h.advance(to: 100); h.advance(to: 102)
        #expect((h.element(label: "Finish")?.frame[1] ?? 0) > 500 && (h.element(label: "Finish")?.frame[1] ?? 999) < 574)
        #expect((h.element(label: "Below")?.frame[1] ?? 999) < 540)
        h.outsideKeyboardHeight = 0
        h.advance(to: 103); h.advance(to: 105)
        #expect(!h.labels.contains("Finish") && (h.element(label: "Below")?.frame[1] ?? 0) > 700)
    }
    /// Measured on iOS 27.2: the page's tint reaches the buttons on glass, a symbol that confirms is filled, and icons in a group are 30 points apart.
    @Test func buttonsOnGlassInTheBars() {
        struct Page: View {
            let tint: Color?
            var body: some View {
                NavigationStack {
                    Text("Page").toolbar {
                        ToolbarItem { Button("Add", systemImage: "plus") {} }
                        ToolbarItem { Button("Theme", systemImage: "star") {} }
                        ToolbarItem(placement: .confirmationAction) { Button("Done", systemImage: "checkmark") {} }
                        ToolbarItem(placement: .bottomBar) { HStack { Button("Today") {}; Button("Inbox") {} } }
                    }.tint(tint)
                }
            }
        }
        func glassTints(_ h: ViewHost) -> [Color.Resolved] {
            var found: [Color.Resolved] = []
            func visit(_ node: RenderNode) { if case .glass(let glass) = node.content, let tint = glass.tint { found.append(tint) }; node.children.forEach(visit) }
            visit(h.render())
            return found
        }
        let h = phone(Page(tint: .orange), ios: 27), plain = phone(Page(tint: nil), ios: 27)
        var env = EnvironmentValues(); env.systemVersion = 27
        #expect(glassTints(h) == [Color.orange.resolve(in: env)])
        #expect(glassTints(plain) == [Color.blue.resolve(in: env)])
        let add = h.element(label: "Add")?.frame ?? [], theme = h.element(label: "Theme")?.frame ?? [], done = h.element(label: "Done")?.frame ?? []
        #expect(abs(theme[0] - add[0] - add[2] - 30) < 0.4)
        #expect(done[2] < 48 && done[3] == 44)
        let today = h.element(label: "Today")?.frame ?? [], inbox = h.element(label: "Inbox")?.frame ?? []
        #expect(abs(inbox[0] - today[0] - today[2] - 8) < 0.4 && today[2] > 65)
    }
    @Test func labelsAboveTheKeyboardAreIcons() {
        struct Page: View {
            @State var text = ""
            var body: some View {
                NavigationStack {
                    TextField("Note", text: $text).accessibilityIdentifier("note")
                        .toolbar { ToolbarItemGroup(placement: .keyboard) { Button("A long name for bold", systemImage: "bold") {} } }
                }
            }
        }
        let h = phone(Page())
        h.tap(h.element(identifier: "note"))
        h.outsideKeyboardHeight = 300
        h.advance(to: 100); h.advance(to: 102)
        let button = h.element(label: "A long name for bold")
        #expect(button != nil && (button?.frame[2] ?? 999) < 60)
    }
    @Test func buttonsInTheBottomBar() {
        struct Page: View {
            @State var isHidden = false
            var body: some View {
                NavigationStack {
                    List { Text("Row") }.navigationTitle("Page").toolbar {
                        ToolbarItemGroup(placement: .bottomBar) { Button("Hide") { isHidden = true }; Spacer(); Button("Add", systemImage: "plus") {} }
                    }
                    .toolbar(isHidden ? .hidden : .visible, for: .tabBar, .bottomBar)
                }
            }
        }
        let h = phone(Page())
        let hide = h.element(label: "Hide")!, add = h.element(label: "Add")!
        #expect(hide.frame[0] < 30 && add.frame[0] > 330 && hide.frame[1] > 700)
        h.tap(hide)
        #expect(!h.labels.contains("Add") && h.labels.contains("Row"))
    }
    @Test func searchesAroundTabsReachTheirStacks() {
        struct Tabs: View {
            @State var text = ""
            @State var isShown = false
            var body: some View {
                TabView {
                    Tab("One", systemImage: "house") { NavigationStack { VStack { Text("has \(text)"); Button("Sheet") { isShown = true } }.navigationTitle("First") } }
                }
                .sheet(isPresented: $isShown) { NavigationStack { Text("inside").navigationTitle("Second") } }.searchable(text: $text, prompt: "Look")
            }
        }
        let h = phone(Tabs())
        _ = h.element(label: "Search").map { h.tap($0) }
        #expect(h.type("ab") && h.labels.contains("has Ab"))
        _ = h.element(label: "Sheet").map { h.tap($0) }
        // The sheet has no field of its own.
        #expect(h.labels.contains("inside") && h.labels.filter { $0 == "Search" }.count == 1)
    }
    @Test func appsStartAndEndSearches() {
        struct Search: View {
            @State var text = ""
            @FocusState var isFocused: Bool
            var body: some View {
                NavigationStack {
                    VStack { Button("Start") { isFocused = true }; Text(isFocused ? "searching" : "idle") }.navigationTitle("Find").navigationBarTitleDisplayMode(.inline)
                        .searchable(text: $text).searchFocused($isFocused).toolbarTitleMenu { Button("Rename") {} }
                }
            }
        }
        let h = phone(Search())
        _ = h.element(label: "Find, Actions Menu").map { h.tap($0) }
        #expect(h.labels.contains("Rename"))
        h.tap(at: CGPoint(x: 10, y: 800))
        _ = h.element(label: "Start").map { h.tap($0) }
        #expect(h.labels.contains("searching") && h.labels.contains("Cancel"))
        _ = h.element(label: "Cancel").map { h.tap($0) }
        #expect(h.labels.contains("idle") && !h.labels.contains("Cancel"))
    }
    @Test func suggestionsFillTheSearchField() {
        struct Search: View {
            @State var text = ""
            var body: some View {
                NavigationStack { Text("found \(text)").navigationTitle("Find").searchable(text: $text).searchSuggestions { if text.isEmpty { Text("Pears").searchCompletion("pear") } } }
            }
        }
        let h = phone(Search())
        #expect(!h.labels.contains("Pears"))
        _ = h.element(label: "Search").map { h.tap($0) }
        #expect(h.labels.contains("Pears"))
        _ = h.element(label: "Pears").map { h.tap($0) }
        #expect(h.labels.contains("found pear") && !h.labels.contains("Pears"))
        let older = phone(NavigationStack {
            Text("Inside").searchable(text: .constant(""), prompt: "Fruit") { Text("Plums") }.toolbar { ToolbarItem(placement: .destructiveAction) { Button("Discard") {} } }
        })
        #expect(older.labels.contains("Discard"))
        _ = older.element(label: "Search").map { older.tap($0) }
        #expect(older.labels.contains("Plums"))
    }
}

private struct OwnBarItem: ToolbarContent {
    @Environment(\.locale) private var locale
    @State private var count = 0
    let isExtra: Bool
    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) { Button("Add \(count)") { count += 1 } }
        if isExtra { NestedBarItem(name: "Extra \(locale.identifier.isEmpty ? "none" : "here")") }
    }
}
private struct NestedBarItem: ToolbarContent {
    let name: String
    var body: some ToolbarContent { ToolbarItem(placement: .topBarLeading) { Text(name) } }
}
private struct OwnBarScreen: View {
    @State private var isExtra = false
    @State private var kept = 0
    var body: some View {
        NavigationStack {
            VStack { Button("Toggle") { isExtra.toggle() }; Button("Kept \(kept)") { kept += 1 } }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) { Text("First") }
                    OwnBarItem(isExtra: isExtra)
                }
        }
    }
}
extension ContainerTests {
    @Test func namedToolbarItemsShow() {
        let h = phone(NavigationStack { Text("Page").toolbar(id: "bar") { ToolbarItem(id: "one", placement: .topBarTrailing) { Text("First") } } })
        #expect(h.labels.contains("First"))
    }
    @Test func appsWriteTheirOwnToolbarContent() {
        let h = phone(OwnBarScreen())
        #expect(h.labels.contains("First") && h.labels.contains("Add 0"))
        _ = h.element(label: "Add 0").map { h.tap($0) }
        _ = h.element(label: "Kept 0").map { h.tap($0) }
        #expect(h.labels.contains("Add 1") && !h.labels.contains("Extra here"))
        _ = h.element(label: "Toggle").map { h.tap($0) }
        #expect(h.labels.contains("Extra here") && h.labels.contains("Add 1") && h.labels.contains("Kept 1"))
        if let first = h.element(label: "First")?.frame, let own = h.element(label: "Add 1")?.frame { #expect(first[0] < own[0]) }
    }
}
extension ContainerTests {
    @Test func tabItemsPutThePictureAboveTheText() {
        /// The middles of the pictures and the texts at the bottom of the screen.
        func places(_ node: RenderNode, _ origin: CGFloat = 0) -> [(name: String, y: CGFloat)] {
            let y = origin + node.frame.minY, middle = y + node.frame.height / 2
            var own: [(name: String, y: CGFloat)] = []
            if case .text(let text) = node.content { own = [(text.string, middle)] }
            if case .image(.system, _) = node.content { own = [("image", middle)] }
            return (own + node.children.flatMap { places($0, y) }).filter { $0.y > 700 }
        }
        func shown(_ item: some View, ios: Int) -> [(name: String, y: CGFloat)] { places(phone(TabView { Text("Page").tabItem { item } }, ios: ios).render()).sorted { $0.y < $1.y } }
        for ios in [18, 27] {
            let label = shown(Label("Logs", systemImage: "tray"), ios: ios)
            // The glass bar draws the chosen tab once more.
            #expect(label.map(\.name) == (ios == 18 ? ["image", "Logs"] : ["image", "image", "Logs", "Logs"]))
            for other in [shown(VStack { Text("Logs"); Image(systemName: "tray") }, ios: ios), shown(Group { Image(systemName: "tray"); Text("Logs") }, ios: ios)] {
                #expect(other.map(\.name) == label.map(\.name) && other.map(\.y) == label.map(\.y))
            }
            #expect(Set(shown(Text("Logs"), ios: ios).map(\.name)) == ["Logs"])
        }
    }
}
