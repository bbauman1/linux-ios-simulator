@testable @_spi(Host) import SwiftUI
import Testing

@MainActor @Suite struct StateTests {
    /// The app's own comparison sees the value that a binding had, although both bindings read the same place by now.
    @Test(arguments: [false, true]) func bindingsInEquatableViews(isWrapped: Bool) {
        struct Row: View, Equatable {
            @Binding var choice: Int?
            nonisolated static func == (a: Self, b: Self) -> Bool { MainActor.assumeIsolated { a.choice == b.choice } }
            var body: some View { Text("row \(choice ?? 0)") }
        }
        final class Model: ObservableObject { @Published var all: [Int] = []; var first: Int? { get { all.first } set { all = newValue.map { [$0] } ?? [] } } }
        struct Page: View {
            @StateObject var model = Model()
            let isWrapped: Bool
            var body: some View { VStack { if isWrapped { Row(choice: $model.first).equatable() } else { Row(choice: $model.first) }; Button("go") { model.first = (model.first ?? 0) + 1 } } }
        }
        let h = host(Page(isWrapped: isWrapped))
        #expect(h.labels.contains("row 0"))
        h.tap(h.element(label: "go")); #expect(h.labels.contains("row 1"))
        h.tap(h.element(label: "go")); #expect(h.labels.contains("row 2"))
    }
    /// Each view of a group gets an app's own transition, and the row still lays them out beside each other.
    @Test func transitionOfAGroup() throws {
        struct Shrink: ViewModifier { let part: Double; func body(content: Content) -> some View { content.scaleEffect(part).opacity(part) } }
        let h = host(HStack(spacing: 4) { Group { Text("One"); Text("Two") }.transition(.modifier(active: Shrink(part: 0), identity: Shrink(part: 1))) })
        let one = try #require(h.element(label: "One")).frame, two = try #require(h.element(label: "Two")).frame
        #expect(two[0] == one[0] + one[2] + 4 && one[1] == two[1], "\(one) \(two)")
    }
    @Test func stateUpdatesOnlyReaders() {
        struct Child: View { let n: Int; var body: some View { Text("child \(n)") } }
        struct Quiet: View { var body: some View { Text("quiet") } }
        struct Parent: View {
            @State var count = 0
            var body: some View { VStack { Button("add") { count += 1 }; Child(n: count / 2); Quiet() } }
        }
        let h = host(Parent())
        h.render()
        h.tap(h.element(label: "add"))
        #expect(h.bodyCount(Parent.self) == 2)
        #expect(h.bodyCount(Child.self) == 1)
        h.tap(h.element(label: "add"))
        #expect(h.bodyCount(Child.self) == 2)
        #expect(h.bodyCount(Quiet.self) == 1)
        #expect(h.labels.contains("child 1"))
    }
    // An object without @Published properties announces its changes itself.
    @Test func objectThatAnnouncesItsOwnChanges() {
        final class Loader: ObservableObject { var text = "waiting" }
        struct Page: View { @StateObject var loader: Loader; var body: some View { Text(loader.text) } }
        let loader = Loader(), h = host(Page(loader: loader))
        #expect(h.labels == ["waiting"])
        #expect(loader.objectWillChange === loader.objectWillChange)
        loader.objectWillChange.send()
        loader.text = "loaded"
        h.render()
        #expect(h.labels == ["loaded"])
        // Objects that come and go don't hand their publishers on.
        var seen = [ObservableObjectPublisher]()
        for _ in 0..<300 {
            let one = Loader(), publisher = one.objectWillChange
            #expect(!seen.contains { $0 === publisher })
            seen.append(publisher)
        }
        #expect(loader.objectWillChange === loader.objectWillChange)
    }
    @Test func bindingUpdatesChildWithoutParent() {
        struct Child: View { @Binding var on: Bool; var body: some View { Button(on ? "on" : "off") { on.toggle() } } }
        struct Parent: View { @State var on = false; var body: some View { Child(on: $on) } }
        let h = host(Parent())
        h.tap(h.element(label: "off"))
        #expect(h.labels == ["on"])
        #expect(h.bodyCount(Parent.self) == 1)
    }
    @Test func equalStateDoesNothing() {
        struct V: View { @State var s = "a"; var body: some View { Button(s) { s = "a" } } }
        let h = host(V())
        h.tap(h.element(label: "a"))
        #expect(h.bodyCount(V.self) == 1)
    }
    @Test func structuralIdentity() {
        struct Counter: View { @State var n = 0; let name: String; var body: some View { Button("\(name)\(n)") { n += 1 } } }
        struct Root: View {
            @State var flip = false
            var body: some View { VStack { Button("flip") { flip.toggle() }; if flip { Counter(name: "x") } else { Counter(name: "x") } } }
        }
        let h = host(Root())
        h.tap(h.element(label: "x0"))
        #expect(h.labels.contains("x1"))
        h.tap(h.element(label: "flip"))
        #expect(h.labels.contains("x0"))
    }
    @Test func forEachKeepsStateWhenMoved() {
        struct Row: View { let id: String; @State var n = 0; var body: some View { Button("\(id)\(n)") { n += 1 } } }
        struct Root: View {
            @State var ids = ["a", "b", "c"]
            var body: some View { VStack { Button("move") { ids = ["c", "a"] }; ForEach(ids, id: \.self) { Row(id: $0) } } }
        }
        let h = host(Root())
        h.tap(h.element(label: "a0"))
        h.tap(h.element(label: "move"))
        #expect(h.labels == ["move", "c0", "a1"])
    }
    @Test func idResetsState() {
        struct Counter: View { @State var n = 0; var body: some View { Button("n\(n)") { n += 1 } } }
        struct Root: View { @State var key = 0; var body: some View { VStack { Button("reset") { key += 1 }; Counter().id(key) } } }
        let h = host(Root())
        h.tap(h.element(label: "n0"))
        h.tap(h.element(label: "reset"))
        #expect(h.labels == ["reset", "n0"])
    }
    @Observable final class Model { var used = 0; var unused = 0 }
    @Test func observationTracksProperties() {
        struct V: View { let model: Model; var body: some View { Text("\(model.used)") } }
        let model = Model(), h = host(V(model: model))
        h.render()
        model.unused = 1
        h.render()
        #expect(h.bodyCount(V.self) == 1)
        model.used = 1234
        #expect(h.labels == ["1,234"])
    }
    /// Each read goes through a key path that holds an object of its own, so what is still observed keeps that object.
    final class Watched: Observable, @unchecked Sendable {
        final class Read: Hashable, @unchecked Sendable {
            static func == (a: Read, b: Read) -> Bool { a === b }
            func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
        }
        final class Weak { weak var read: Read?; init(_ r: Read) { read = r } }
        let registrar = ObservationRegistrar()
        var reads: [Weak] = []
        subscript(read: Read) -> Int { 1 }
        func value() -> Int {
            let read = Read()
            reads.append(Weak(read))
            registrar.access(self, keyPath: \.[read])
            return 1
        }
        var observed: Int { reads.filter { $0.read != nil }.count }
    }
    @Test func redrawnViewObservesOnce() {
        struct V: View { let model: Watched; let n: Int; var body: some View { Text("\(n + model.value())") } }
        struct Root: View { let model: Watched; @State var n = 0; var body: some View { VStack { Button("more") { n += 1 }; if n < 21 { V(model: model, n: n) } } } }
        let model = Watched(), h = host(Root(model: model))
        for _ in 0..<20 { h.tap(h.element(label: "more")) }
        #expect(h.labels == ["more", "21"])
        #expect(model.reads.count == 21)
        #expect(model.observed <= 2)
        h.tap(h.element(label: "more"))
        #expect(model.observed <= 1)
    }
    final class Legacy: ObservableObject { @Published var n = 0; nonisolated(unsafe) static var made = 0; init() { Self.made += 1 } }
    @Test func stateObjectIsMadeOnce() {
        struct V: View { @StateObject var model = Legacy(); let tag: Int; var body: some View { Button("n\(model.n)") { model.n += 1 } } }
        struct Root: View { @State var t = 0; var body: some View { VStack { Button("parent") { t += 1 }; V(tag: t) } } }
        Legacy.made = 0
        let h = host(Root())
        h.tap(h.element(label: "n0"))
        h.tap(h.element(label: "parent"))
        #expect(h.labels == ["parent", "n1"])
        #expect(Legacy.made == 1)
    }
    final class Own: ObservableObject {
        nonisolated(unsafe) static var alive = 0
        var n = 0 { willSet { objectWillChange.send() } }
        init() { Self.alive += 1 }
        deinit { objectWillChange.send(); Self.alive -= 1 }
    }
    /// Objects without @Published that announce their changes themselves
    @Test func objectsThatSayWhenTheyChange() {
        struct V: View { @ObservedObject var model: Own; var body: some View { Button("n\(model.n)") { model.n += 1 } } }
        let model = Own(), h = host(V(model: model))
        h.tap(h.element(label: "n0"))
        #expect(h.labels == ["n1"] && model.objectWillChange === model.objectWillChange)
        let before = Own.alive
        for _ in 0..<300 { let one = Own(); #expect(one.objectWillChange !== model.objectWillChange) }
        #expect(Own.alive == before)
        h.tap(h.element(label: "n1"))
        #expect(h.labels == ["n2"])
    }
    @Test func environmentReachesOnlyReaders() {
        struct Reader: View { @Environment(\.lineLimit) var limit; var body: some View { Text("limit \(limit ?? 0)") } }
        struct Other: View { var body: some View { Text("other") } }
        struct Pair: View { var body: some View { VStack { Reader(); Other() } } }
        struct Root: View { @State var n = 1; var body: some View { VStack { Button("more") { n += 1 }; Pair().lineLimit(n) } } }
        let h = host(Root())
        h.tap(h.element(label: "more"))
        #expect(h.labels == ["more", "limit 2", "other"])
        #expect(h.bodyCount(Other.self) == 1)
        #expect(h.bodyCount(Reader.self) == 2)
    }
    @Test func lifecycleOrder() async {
        final class Log { var events: [String] = [] }
        struct Root: View {
            let log: Log
            @State var shown = true
            @State var n = 0
            var body: some View {
                VStack {
                    Button("hide") { shown = false }
                    Button("add") { n += 1 }
                    if shown { Text("t").onAppear { log.events.append("appear") }.onDisappear { log.events.append("disappear") }.onChange(of: n) { log.events.append("\($0)->\($1)") } }
                }
            }
        }
        let log = Log(), h = host(Root(log: log))
        h.render()
        h.tap(h.element(label: "add"))
        h.tap(h.element(label: "hide"))
        #expect(log.events == ["appear", "0->1", "disappear"])
    }
    /// The older `onChange(of:perform:)` runs the closure from before the change, which packages use to find how much time went by.
    @Test func olderOnChangeKeepsWhatItCaptured() {
        final class Log { var events: [String] = [] }
        struct Inner: View {
            let log: Log, n: Int
            var body: some View { Text("t").onChange(of: n, perform: { log.events.append("\(n), new \($0)") }).onChange(of: n) { log.events.append("\(n)") } }
        }
        struct Root: View { let log: Log; @State var n = 0; var body: some View { VStack { Button("add") { n += 1 }; Inner(log: log, n: n) } } }
        let log = Log(), h = host(Root(log: log))
        h.render()
        h.tap(h.element(label: "add")); h.tap(h.element(label: "add"))
        #expect(log.events.sorted() == ["0, new 1", "1", "1, new 2", "2"])
    }
    @Test func severalViewsInAButtonLieSideBySide() {
        for style in [AnyView(Button {} label: { Spacer(); Text("Submit"); Spacer() }.buttonStyle(.borderedProminent)), AnyView(Button {} label: { Spacer(); Text("Submit"); Spacer() })] {
            let h = host(style.accessibilityIdentifier("b"))
            h.render()
            let frame = h.element(label: "Submit")?.frame ?? [0, 0, 0, 0]
            #expect(frame[2] > 100 && frame[3] < 60, "\(frame)")
        }
    }
    /// Pow gives each particle of a canvas a number this way.
    @Test func symbolsNumberedByAVariadicView() {
        struct Numbered: _VariadicView.MultiViewRoot {
            func body(children: _VariadicView.Children) -> some View { ForEach(Array(zip(0..., children)), id: \.1.id) { offset, child in child.tag(offset) } }
        }
        nonisolated(unsafe) var found: [CGSize?] = []
        let h = host(Canvas { c, _ in found = (0..<3).map { c.resolveSymbol(id: $0)?.size } } symbols: {
            _VariadicView.Tree(Numbered()) { Group { Color.red.frame(width: 5, height: 5); Color.red.frame(width: 6, height: 6) }.font(.title) }
        })
        h.render()
        #expect(found == [CGSize(width: 5, height: 5), CGSize(width: 6, height: 6), nil])
    }
    @Test func taskRunsAndIsCancelled() async throws {
        final class Log: @unchecked Sendable { var events: [String] = [] }
        struct Root: View {
            let log: Log
            var body: some View { Text("t").task { log.events.append("start"); try? await Task.sleep(for: .seconds(60)); log.events.append(Task.isCancelled ? "cancelled" : "done") } }
        }
        let log = Log(), h = host(Root(log: log))
        h.render()
        for _ in 0..<100 where log.events.isEmpty { try await Task.sleep(for: .milliseconds(5)) }
        h.close()
        for _ in 0..<100 where log.events.count < 2 { try await Task.sleep(for: .milliseconds(5)) }
        #expect(log.events == ["start", "cancelled"])
    }
    struct Sum: PreferenceKey { static var defaultValue: Int { 0 }; static func reduce(value: inout Int, nextValue: () -> Int) { value += nextValue() } }
    @Test func preferencesReduceUpwards() {
        struct Root: View {
            @State var total = 0
            var body: some View {
                VStack { Text("total \(total)"); Text("a").preference(key: Sum.self, value: 2); Text("b").preference(key: Sum.self, value: 3) }
                    .onPreferenceChange(Sum.self) { total = $0 }
            }
        }
        #expect(host(Root()).labels.contains("total 5"))
    }
    @Test func stylesReadTheirOwnEnvironment() {
        struct Style: ButtonStyle {
            @Environment(\.isEnabled) var isEnabled
            func makeBody(configuration: Configuration) -> some View { HStack { configuration.label; Text(isEnabled ? "yes" : "no") } }
        }
        #expect(host(Button("b") {}.buttonStyle(Style()).disabled(true)).labels == ["b, no"])
    }
    @Test func modifiersKeepState() {
        struct Tapper: ViewModifier { @State var n = 0; func body(content: Content) -> some View { VStack { content; Button("m\(n)") { n += 1 } } } }
        let h = host(Text("x").modifier(Tapper()))
        h.tap(h.element(label: "m0"))
        #expect(h.labels == ["x", "m1"])
    }
    @Test func animationIsReported() {
        struct Root: View { @State var on = false; var body: some View { Button(on ? "b" : "a") { withAnimation(.linear(duration: 2)) { on.toggle() } } } }
        let h = host(Root())
        h.render()
        #expect(h.animation == nil)
        h.tap(h.element(label: "a"))
        h.render()
        #expect(h.animation == .linear(duration: 2))
        h.render()
        #expect(h.animation == nil)
    }
    @Test func disabledButtonsIgnoreTaps() {
        struct Root: View { @State var n = 0; var body: some View { Button("n\(n)") { n += 1 }.disabled(true) } }
        let h = host(Root())
        h.tap(h.element(label: "n0"))
        #expect(h.labels == ["n0"])
    }
    @Test func scrolling() {
        let h = host(100, 100, ScrollView { ForEach(0..<20) { Box("\($0)", 50, 20) } })
        #expect(h.frame("0")?[1] == 0)
        h.scroll(at: CGPoint(x: 50, y: 50), by: CGSize(width: 0, height: -30))
        #expect(h.frame("0")?[1] == -30)
        h.scroll(at: CGPoint(x: 50, y: 50), by: CGSize(width: 0, height: -9999))
        #expect(h.frame("19")?[1] == 80)
    }
}
@MainActor func host(_ view: some View) -> ViewHost { host(300, 400, view) }
@MainActor private final class VisitLog { var events: [String] = []; func take() -> [String] { defer { events = [] }; return events } }
extension View {
    fileprivate func logged(_ name: String, _ log: VisitLog) -> some View { onAppear { log.events.append("+" + name) }.onDisappear { log.events.append("-" + name) } }
}
@MainActor @Suite struct VisitTests {
    @Test func tabsAppearWhenChosen() {
        struct Tabs: View {
            let log: VisitLog
            @State var tab = 0
            @State var count = 0
            var body: some View {
                TabView(selection: $tab) {
                    Button("Count \(count)") { count += 1 }.logged("inside", log).tabItem { Text("One") }.tag(0).logged("around", log)
                    VStack { Text("Second").logged("text", log) }.tabItem { Text("Two") }.tag(1)
                    Text("Third").logged("third", log).tag(2)
                }
            }
        }
        for ios in [18, 27] {
            let log = VisitLog(), h = phone(Tabs(log: log), ios: ios)
            func choose(_ name: String) { _ = h.element(label: name).map { h.tap($0) }; h.render(); h.render() }
            h.render()
            #expect(log.take().filter { $0 != "+third" }.sorted() == ["+around", "+inside"])
            choose("Two")
            let left = log.take()
            #expect(left.first == "+text" && left.dropFirst().sorted() == ["-around", "-inside"])
            choose("One")
            let back = log.take()
            #expect(back.prefix(2).sorted() == ["+around", "+inside"] && back.dropFirst(2) == ["-text"])
            _ = h.element(label: "Count 0").map { h.tap($0) }
            choose("Two")
            choose("One")
            #expect(h.labels.contains("Count 1"))
        }
    }
    @Test func pagesOfStacksAppearWithTheirTab() async throws {
        struct Tabs: View {
            let log: VisitLog
            @State var tab = 0
            func page(_ name: String) -> some View {
                NavigationStack { List { Text("Row of \(name)") }.logged(name, log).task { log.events.append("task \(name)") } }
            }
            var body: some View {
                TabView(selection: $tab) {
                    page("first").tabItem { Text("One") }.tag(0)
                    page("second").tabItem { Text("Two") }.tag(1)
                }
            }
        }
        let log = VisitLog(), h = phone(Tabs(log: log))
        func choose(_ name: String) async throws { _ = h.element(label: name).map { h.tap($0) }; h.render(); h.render(); try await Task.sleep(for: .milliseconds(20)) }
        try await choose("nothing")
        #expect(log.take() == ["+first", "task first"])
        for _ in 0..<2 {
            try await choose("Two")
            #expect(log.take().sorted() == ["+second", "-first", "task second"])
            try await choose("One")
            #expect(log.take().sorted() == ["+first", "-second", "task first"])
        }
    }
    @Test func screensAppearAgainWhenOthersClose() async throws {
        struct Stack: View {
            let log: VisitLog
            @State var path: [Int] = []
            var body: some View {
                NavigationStack(path: $path) {
                    VStack { Button("Open") { path = [1] }; if path.isEmpty { Text("Alone") } }.logged("root", log)
                        .task { log.events.append("task") }
                        .navigationDestination(for: Int.self) { n in VStack { Button("More") { path.append(2) }; Button("Close") { path.removeLast() } }.logged("screen \(n)", log) }
                }
            }
        }
        let log = VisitLog(), h = phone(Stack(log: log))
        func press(_ name: String) async throws { _ = h.element(label: name).map { h.tap($0) }; h.render(); h.render(); try await Task.sleep(for: .milliseconds(20)) }
        try await press("nothing")
        #expect(log.take() == ["+root", "task"])
        try await press("Open")
        #expect(log.take() == ["+screen 1", "-root"])
        try await press("More")
        #expect(log.take() == ["+screen 2", "-screen 1"])
        try await press("Close")
        #expect(log.take().sorted() == ["+screen 1", "-screen 2"])
        try await press("Close")
        #expect(log.take().sorted() == ["+root", "-screen 1", "task"])
    }
    @Test func linksReachTheFirstScreenUnderAnother() {
        struct Stack: View {
            @State var path = [1]
            var body: some View {
                NavigationStack(path: $path) { Text("Root").onOpenURL { _ in path = [7] }.navigationDestination(for: Int.self) { Text("Screen \($0)") } }
            }
        }
        let h = phone(Stack())
        h.render(); h.render()
        #expect(ViewHost.open(URL(string: "app://seven")!))
        h.render()
        #expect(h.labels.contains("Screen 7"))
    }
    /// A picture that reports its size through a binding, which the view around shows though its `==` leaves it out.
    @Test func equatableViewsFollowBindingsThatTheyLeaveOut() {
        struct Picture: View, Equatable {
            static func == (a: Self, b: Self) -> Bool { a.name == b.name }
            @Binding var size: CGSize?
            let name: String
            var body: some View {
                Color.red.frame(width: 50, height: 40).background(GeometryReader { geo in Color.clear.onAppear { size = geo.size }.onChange(of: geo.size) { _, new in size = new } })
            }
        }
        struct Around: View, Equatable {
            static func == (a: Self, b: Self) -> Bool { a.name == b.name }
            @Binding var size: CGSize?
            let name: String
            var body: some View { Picture(size: $size, name: name).overlay { Text("size \(Int(size?.width ?? -1))") } }
        }
        struct Page: View {
            @State var size: CGSize? = .zero
            var body: some View { Around(size: $size, name: "a").equatable() }
        }
        #expect(phone(Page()).labels == ["size 50"])
    }
}
