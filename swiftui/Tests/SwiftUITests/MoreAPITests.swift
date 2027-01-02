@testable @_spi(Host) import SwiftUI
import Testing

@MainActor @Suite struct MoreAPITests {
    private struct SheetForm: View {
        @State private var name = ""
        @State var isAdding = true
        var body: some View {
            Text("Page").sheet(isPresented: $isAdding) {
                NavigationStack {
                    Form { TextField("Name", text: $name).accessibilityIdentifier("name") }
                        .toolbar { Button("Save") { isAdding = false }.disabled(name.isEmpty) }
                }
            }
        }
    }
    @Test func toolbarInSheetFollowsState() {
        let host = phone(SheetForm())
        #expect(host.element(label: "Save")?.enabled == false)
        host.tap(host.element(identifier: "name"))
        host.type("Meditate")
        #expect(host.element(label: "Save")?.enabled != false)
    }

    private struct Rows: View {
        var isList = false
        var body: some View {
            ScrollViewReader { proxy in
                VStack {
                    Button("Go") { proxy.scrollTo(70, anchor: .top) }
                    Button("See") { proxy.scrollTo("end") }
                    if isList { List { rows } } else { ScrollView { LazyVStack { rows } } }
                }
            }
        }
        @ViewBuilder var rows: some View { ForEach(0..<100) { Text("Row \($0)").frame(height: 40) }; Text("End").id("end") }
    }
    @Test(arguments: [false, true]) func readerScrollsToIDs(isList: Bool) {
        let host = phone(Rows(isList: isList))
        func y(_ label: String) -> Double { host.element(label: label)!.frame[1] }
        let top = y("Row 0")
        host.tap(host.control(label: "Go"))
        #expect(abs(y("Row 70") - top) < 60)
        host.tap(host.control(label: "See"))
        #expect(y("End") > 700 && y("End") < 860)
    }

    private struct BoundsKey: PreferenceKey { static var defaultValue: [Anchor<CGRect>] { [] }; static func reduce(value: inout [Anchor<CGRect>], nextValue: () -> [Anchor<CGRect>]) { value += nextValue() } }
    private struct Anchored: View {
        @State var gap: CGFloat = 10
        var body: some View {
            VStack(spacing: gap) {
                Color.red.frame(width: 50, height: 20)
                Color.blue.frame(width: 80, height: 30).anchorPreference(key: BoundsKey.self, value: .bounds) { [$0] }
                Button("More") { gap = 40 }
            }
            .overlayPreferenceValue(BoundsKey.self) { anchors in GeometryReader { proxy in ForEach(0..<anchors.count, id: \.self) { i in let r = proxy[anchors[i]]; Text("at \(Int(r.minY)) \(Int(r.width))x\(Int(r.height))") } } }
        }
    }
    @Test func anchorsFollowTheLayout() {
        let host = phone(Anchored())
        #expect(host.labels.contains("at 30 80x30"))
        host.tap(host.control(label: "More"))
        #expect(host.labels.contains("at 60 80x30"))
    }
    /// Such as a comment in a list, whose answers are rows of their own.
    private struct Several: View { var body: some View { Color.red.frame(width: 50, height: 20); Color.blue.frame(width: 80, height: 30) } }
    @Test func eachOfSeveralViewsHasAnAnchor() {
        struct Page: View {
            var body: some View {
                VStack(spacing: 10) { Several().anchorPreference(key: BoundsKey.self, value: .bounds) { [$0] } }
                    .overlayPreferenceValue(BoundsKey.self) { anchors in GeometryReader { proxy in Text(anchors.map { let r = proxy[$0]; return "\(Int(r.minY)) \(Int(r.width))x\(Int(r.height))" }.joined(separator: ", ")) } }
            }
        }
        #expect(phone(Page()).labels.contains("0 50x20, 30 80x30"))
    }
    @Test func linesKeepTheirRoom() {
        let host = phone(VStack { Text("a").lineLimit(3, reservesSpace: true).accessibilityIdentifier("a"); Text("b").lineLimit(2...4).accessibilityIdentifier("b"); Text("x\nx\nx").accessibilityIdentifier("three"); Text("x\nx").accessibilityIdentifier("two") })
        func height(_ id: String) -> Double { host.element(identifier: id)!.frame[3] }
        #expect(height("a") == height("three") && height("b") == height("two"))
    }
    private struct Slide: GeometryEffect {
        var animatableData: CGFloat
        nonisolated func effectValue(size: CGSize) -> ProjectionTransform { var t = ProjectionTransform(); t.m31 = animatableData * size.width; return t }
    }
    private struct Blink: AnimatableModifier { var animatableData: CGFloat; func body(content: Content) -> some View { content.opacity(1 - Double(animatableData)) } }
    @Test func geometryEffectMovesDrawingAndTouches() {
        var taps = 0
        let host = phone(Button("Tap") { taps += 1 }.frame(width: 100, height: 40).contentShape(Rectangle()).modifier(Slide(animatableData: 1)).modifier(Blink(animatableData: 0.5)))
        #expect(!host.tap(at: CGPoint(x: host.size.width / 2, y: host.size.height / 2)) || taps == 0)
        #expect(host.render().contentFrame.width > 0)
    }
    @Test func projectionsInvert() {
        var t = ProjectionTransform()
        (t.m11, t.m12, t.m31, t.m13) = (2, 0.5, 7, 0.001)
        let one = t.concatenating(t.inverted())
        #expect(zip(one.values, ProjectionTransform().values).allSatisfy { abs($0 - $1) < 1e-9 })
    }
    private struct Tabs: View {
        @State var tab: Int? = 1
        var body: some View {
            TabView(selection: $tab) {
                Tab("One", systemImage: "star", value: 1) { Text("First") }
                Tab(String("Two"), systemImage: "heart", value: 2, role: nil) { ContentUnavailableView("Nothing", systemImage: "tray", description: Text("Come back later")) }
                Tab(value: 3, role: .search) { ContentUnavailableView.search }
            }
        }
    }
    private enum Page { case home, news, more }
    /// The values have no type of their own; the selection gives it to them, also through `badge` and conditions.
    private struct TypedTabs: View {
        @State var page = Page.news
        let hasMore: Bool
        var body: some View {
            TabView(selection: $page) {
                Tab("Home", systemImage: "house", value: .home) { Text("Home page") }
                Tab("News", systemImage: "newspaper", value: .news) { Text("News page") }.badge(page != .home ? Text("7") : nil)
                if hasMore { Tab("More", systemImage: "star", value: .more) { Text("More page") }.badge(0) }
                Text("Old page").tabItem { Text("Old") }.tag(Page.more)
            }
            .toolbarMinimizationBehavior(.never, for: .navigationBar)
        }
    }
    @Test func tabValuesTakeTheirTypeFromTheSelection() {
        #expect(phone(TypedTabs(hasMore: true)).labels.contains("News page"))
        #expect(phone(TypedTabs(hasMore: false)).labels.contains("Old"))
    }
    @Test func tabsWithDefaultLabels() {
        let host = phone(Tabs())
        #expect(host.labels.contains("First"))
        host.tap(host.control(label: "Two"))
        #expect(host.labels.contains("Nothing") && host.labels.contains("Come back later"))
        host.tap(host.control(label: "Search"))
        #expect(host.labels.contains("No Results"))
    }

    private struct Pages: View {
        var body: some View {
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    Text("Page").containerRelativeFrame(.horizontal).accessibilityIdentifier("page")
                    Text("Third").containerRelativeFrame(.horizontal, count: 3, spacing: 10)
                }
            }.frame(width: 310, height: 100)
        }
    }
    @Test func framesFollowTheScrollView() {
        let host = phone(Pages())
        let frames = (host.element(label: "Page")!.frame, host.element(label: "Third")!.frame)
        // The middles of the two frames are half of each apart.
        #expect(abs((frames.1[0] + frames.1[2] / 2) - (frames.0[0] + frames.0[2] / 2) - (310.0 + 290.0 / 3) / 2) < 1)
    }
    private struct LongForm: View {
        @State var text = ""
        var body: some View { Form { ForEach(0..<12) { Text("Row \($0)") }; TextField("Last", text: $text).accessibilityIdentifier("last"); ForEach(20..<30) { Text("Row \($0)") } } }
    }
    @Test func fieldsMoveAboveTheKeyboard() {
        let host = phone(LongForm())
        host.showsKeyboard = true
        let before = host.element(identifier: "last")!.frame
        host.tap(host.element(identifier: "last"))
        let after = host.element(identifier: "last")!.frame
        #expect(before[1] > host.keyboardFrame.minY && after[1] + after[3] <= host.keyboardFrame.minY)
        // Scrolling closes the keyboard.
        host.touchBegan(at: CGPoint(x: 200, y: 400), time: 1)
        host.touchMoved(at: CGPoint(x: 200, y: 370), time: 1.1)
        host.touchMoved(at: CGPoint(x: 200, y: 350), time: 1.2)
        #expect(host.keyboardFrame.height == 0)
        host.touchEnded(at: CGPoint(x: 200, y: 350), time: 1.3)
    }
    private struct Dark: View { @Environment(\.colorScheme) var scheme; var body: some View { Text(scheme == .dark ? "dark" : "light") } }
    @Test func preferredSchemeReachesTheWindow() {
        #expect(phone(VStack { Dark(); Text("a").preferredColorScheme(.dark) }).labels.contains("dark"))
        #expect(phone(Dark()).labels.contains("light"))
    }

    #if canImport(Symbols)
    private struct Bouncing: View {
        @State var count = 0
        @State var isLive = false
        var body: some View {
            VStack {
                Image(systemName: "star").symbolEffect(.bounce, value: count)
                Image(systemName: "heart").symbolEffect(.pulse, isActive: isLive)
                Button("Bounce") { count += 1 }
                Button("Live") { isLive.toggle() }
            }
        }
    }
    private func drawings(_ host: ViewHost, _ animator: Animator, _ times: [Double]) -> Set<String> {
        func describe(_ node: RenderNode) -> String {
            var moment = ""
            if case .image(_, let drawing) = node.content { moment = "\(drawing.effectsNow.plays.map(\.time))" }
            return "\(node.opacity) \(node.transforms) \(moment)" + node.children.map(describe).joined()
        }
        return Set(times.map {
            host.advanceValues(to: $0)
            animator.update(host.render(at: $0), animation: host.animation, at: $0)
            return describe(animator.frame(at: $0))
        })
    }
    @Test func symbolEffectsPlay() {
        let host = phone(Bouncing()), animator = Animator()
        host.playsAnimatedValues = true
        _ = drawings(host, animator, [0, 1])
        #expect(drawings(host, animator, [2, 2.1, 2.2]).count == 1)
        host.tap(host.control(label: "Bounce"))
        #expect(drawings(host, animator, [3, 3.1, 3.2, 3.3]).count > 2)
        #expect(drawings(host, animator, [6, 6.2, 6.4]).count == 1)
        host.tap(host.control(label: "Live"))
        #expect(drawings(host, animator, [10, 10.2, 10.4, 15.3]).count > 2)
        host.tap(host.control(label: "Live"))
        // The round that has begun ends.
        #expect(drawings(host, animator, [20, 20.2, 20.4]).count > 2)
        #expect(drawings(host, animator, [25, 25.2, 25.4]).count == 1)
    }
    #endif

    private struct ChosenKey: PreferenceKey { static let defaultValue: Anchor<CGRect>? = nil; static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = value ?? nextValue() } }
    @Test func overlaysNeverSeeTheDefaultValueFirst() {
        final class Record { var missing = 0 }
        let record = Record()
        _ = host(200, 100, HStack { ForEach(0..<3) { i in Color.red.anchorPreference(key: ChosenKey.self, value: .bounds) { i == 1 ? $0 : nil } } }
            .overlayPreferenceValue(ChosenKey.self) { anchor in GeometryReader { _ in let _ = anchor == nil ? record.missing += 1 : (); Color.clear } })
        #expect(record.missing == 0)
    }
    @Test func scaledFonts() {
        let env = EnvironmentValues()
        #expect(Font.body.scaled(by: 2).resolve(in: env).size == 34)
        #expect(Font.system(size: 10).scaled(by: 0.5).scaled(by: 3).bold().resolve(in: env).size == 15)
    }
    private struct Library: LibraryContentProvider {
        @LibraryContentBuilder var views: [LibraryItem] {
            LibraryItem(Text("One"), title: "One", category: .controls)
            LibraryItem(Color.red)
        }
        func modifiers(base: Text) -> [LibraryItem] { LibraryItem(base.bold(), category: .effects) }
    }
    @Test func appsNameTheTypesOfEnvironmentModifiers() {
        struct Size: View { @Environment(\.lineLimit) var lines; var body: some View { Text("lines \(lines ?? 0)") } }
        func two(_ view: some View) -> ModifiedContent<some View, _EnvironmentKeyTransformModifier<Int?>> { view.modifier(_EnvironmentKeyTransformModifier(keyPath: \.lineLimit) { $0 = ($0 ?? 1) * 2 }) }
        let h = phone(two(Size()).modifier(_EnvironmentKeyWritingModifier(keyPath: \.lineLimit, value: 3)))
        #expect(h.labels.contains("lines 6"))
        #expect(Library().views.count == 2 && Library().modifiers(base: Text("a")).count == 1)
    }
}
struct SegmentWidthTests {
    /// As wide as the widest title and room on both sides, for each segment.
    @Test(arguments: [18, 27]) @MainActor func segmentsHaveAWidthOfTheirOwn(ios: Int) {
        struct Page: View {
            @State private var choice = 0
            var body: some View { Picker("Size", selection: $choice) { Text("One").tag(0); Text("Three").tag(1) }.pickerStyle(.segmented).fixedSize() }
        }
        let h = phone(Page(), ios: ios), one = h.element(label: "One")!.frame, three = h.element(label: "Three")!.frame
        #expect(abs(one[2] - three[2]) < 0.5 && one[2] > 45 && one[2] < 75, "\(one) \(three)")
        h.tap(h.element(label: "Three"))
        #expect(h.element(label: "Three")?.value == "1")
    }
}
