import Combine
@testable @_spi(Host) import SwiftUI
import Testing

@MainActor @Suite struct AppGapTests {
    private struct Metric: View {
        @ScaledMetric var side = 20
        @ScaledMetric(relativeTo: .largeTitle) var title: CGFloat = 34
        var body: some View { VStack { Box("a", side, 10); Box("b", title, 10) } }
    }
    @Test func scaledMetricFollowsTextSize() {
        let normal = phone(Metric()), large = phone(Metric().dynamicTypeSize(.accessibility5)), limited = phone(Metric().dynamicTypeSize(...DynamicTypeSize.large).dynamicTypeSize(.accessibility5))
        #expect(normal.frame("a")![2] == 20)
        #expect(abs(large.frame("a")![2] - 20 * 62 / 22) < 0.4 && abs(large.frame("b")![2] - 34 * 70 / 41) < 0.4)
        #expect(limited.frame("a")![2] == 20)
    }

    private struct Positioned: View {
        @State var position = ScrollPosition(edge: .bottom)
        @State var count = 30
        @State var seen = ""
        var body: some View {
            VStack(spacing: 0) {
                Text(seen)
                Text(position.isPositionedByUser ? "by user" : "by app")
                HStack {
                    Button("Top") { position.scrollTo(edge: .top) }
                    Button("More") { count += 10 }
                    Button("Ten") { position.scrollTo(id: 10, anchor: .top) }
                    Button("Point") { position.scrollTo(y: 55) }
                }
                ScrollView { VStack(spacing: 0) { ForEach(0..<count, id: \.self) { Text("Row \($0)").frame(height: 40).id($0) } } }
                    .scrollPosition($position)
                    .onScrollGeometryChange(for: String.self) { "\(Int($0.contentOffset.y)) of \(Int($0.contentSize.height))" } action: { seen = $1 }
                    .accessibilityIdentifier("scroll")
            }
        }
    }
    @Test func scrollPositionGoesWhereAsked() {
        let host = host(300, 400, Positioned())
        func y(_ row: Int) -> Double { host.element(label: "Row \(row)")!.frame[1] }
        #expect(abs(y(29) + 40 - 400) < 12)
        host.tap(host.control(label: "More"))
        // Still at the end after the content grew.
        #expect(abs(y(39) + 40 - 400) < 12)
        host.tap(host.control(label: "Ten"))
        let top = y(10)
        host.tap(host.control(label: "Top"))
        #expect(abs(y(0) - top) < 11)
        #expect(host.labels.contains { $0 == "0 of 1600" })
        host.tap(host.control(label: "Point"))
        #expect(host.labels.contains { $0 == "55 of 1600" })
        #expect(host.labels.contains("by app"))
        host.touchBegan(at: CGPoint(x: 150, y: 300), time: 0)
        host.touchMoved(at: CGPoint(x: 150, y: 250), time: 0.1)
        host.touchMoved(at: CGPoint(x: 150, y: 200), time: 0.2)
        host.touchEnded(at: CGPoint(x: 150, y: 200), time: 0.6)
        #expect(host.labels.contains("by user"))
    }
    private struct ByID: View {
        @State var id: Int? = 5
        var body: some View {
            VStack(spacing: 0) {
                Text("id \(id ?? -1)")
                ScrollView { LazyVStack(spacing: 0) { ForEach(0..<30, id: \.self) { Text("Row \($0)").frame(height: 40).id($0) } }.scrollTargetLayout() }.scrollPosition(id: $id)
            }
        }
    }
    @Test func scrollPositionReportsTheFirstRow() {
        let host = host(300, 420, ByID())
        #expect(host.labels.contains("id 5"))
        #expect(abs(host.element(label: "Row 5")!.frame[1] - 30) < 12)
        host.touchBegan(at: CGPoint(x: 150, y: 300), time: 0)
        for step in 1...8 { host.touchMoved(at: CGPoint(x: 150, y: 300 - 20 * Double(step)), time: Double(step) / 10) }
        host.touchEnded(at: CGPoint(x: 150, y: 140), time: 2)
        #expect(host.labels.contains { $0 == "id 8" || $0 == "id 9" })
    }
    @Test func defaultAnchorAndStillness() {
        let rows = VStack(spacing: 0) { ForEach(0..<30) { Text("Row \($0)").frame(height: 40) } }
        let end = host(300, 400, ScrollView { rows }.defaultScrollAnchor(.bottom))
        #expect(end.element(label: "Row 29")!.frame[1] > 350)
        let short = host(300, 400, ScrollView { Text("Only") }.defaultScrollAnchor(.bottom))
        #expect(short.element(label: "Only")!.frame[1] == 380)
        let still = host(300, 400, ScrollView { rows }.scrollDisabled(true))
        still.touchBegan(at: CGPoint(x: 150, y: 300), time: 0)
        still.touchMoved(at: CGPoint(x: 150, y: 200), time: 0.2)
        still.touchEnded(at: CGPoint(x: 150, y: 200), time: 0.6)
        #expect(still.element(label: "Row 0")!.frame[1] < 20 && still.element(label: "Row 0")!.frame[1] >= 0)
    }

    @Test func gridLinesUpColumns() {
        let host = host(300, 200, Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 5) {
            GridRow { Box("a", 30, 20); Box("b", 50, 10) }
            GridRow(alignment: .bottom) { Box("c", 60, 20).gridColumnAlignment(.trailing); Box("d", 20, 10) }
            Box("line", nil, 2)
            GridRow { Box("wide", nil, 10).gridCellColumns(2) }
        }.fixedSize().frame(width: 300, height: 200, alignment: .topLeading))
        #expect(host.frame("a") == [30, 0, 30, 20])
        #expect(host.frame("b") == [70, 5, 50, 10])
        #expect(host.frame("c") == [0, 25, 60, 20])
        #expect(host.frame("d") == [70, 35, 20, 10])
        #expect(host.frame("line") == [0, 50, 120, 2])
        #expect(host.frame("wide") == [0, 57, 120, 10])
    }
    @Test func gridSharesTheWidth() {
        let host = host(300, 100, Grid(horizontalSpacing: 10, verticalSpacing: 0) { GridRow { Box("fixed", 40, 20); Box("rest", nil, 20) } })
        #expect(host.frame("fixed")![2] == 40 && host.frame("rest")![2] == 250)
    }

    private struct Pushes: View {
        struct Item: Identifiable, Hashable { let id: Int }
        @State var isOpen = false
        @State var item: Item?
        @State var cover: Item?
        var body: some View {
            NavigationStack {
                VStack { Button("Open") { isOpen = true }; Button("Item") { item = Item(id: 7) }; Button("Cover") { cover = Item(id: 3) }; Text(isOpen ? "open" : "closed") }
                    .navigationTitle("Root")
                    .navigationDestination(isPresented: $isOpen) { Button("Close it") { isOpen = false }.navigationTitle("One").navigationBarBackButtonHidden() }
                    .navigationDestination(item: $item) { Text("Item \($0.id)").navigationTitle("Two") }
                    .fullScreenCover(item: $cover) { Text("Cover \($0.id)") }
            }
        }
    }
    @Test func intervalsReadLikeRanges() {
        let start = Date(timeIntervalSince1970: 0), end = Date(timeIntervalSince1970: 3600)
        #expect(Text(DateInterval(start: start, end: end)) == Text(start...end))
    }
    /// Packages wrap both like this, which needs Apple's exact declarations.
    private struct Wrapped: View {
        @State var isOpen = false
        @State var tab: Int?
        func pushing<V: View>(_ content: some View, @ViewBuilder destination: () -> V) -> some View { content.navigationDestination(isPresented: $isOpen, destination: destination) }
        func tabs(_ selection: Binding<Int>?) -> some View { TabView(selection: selection) { Text("First page").tabItem { Text("A") }.tag(1) } }
        var body: some View {
            NavigationStack { pushing(VStack { Button("Open") { isOpen = true }; tabs(nil) }) { Text("Pushed \(isOpen ? "now" : "later")") } }
        }
    }
    @Test func wrappedDestinationsAndTabs() {
        let host = phone(Wrapped())
        #expect(host.element(label: "First page") != nil)
        host.tap(host.control(label: "Open"))
        #expect(host.element(label: "Pushed now") != nil)
    }
    @Test func screensFollowState() {
        let host = phone(Pushes())
        host.tap(host.control(label: "Open"))
        #expect(host.element(label: "Close it") != nil && host.element(label: "Root") == nil)
        host.tap(host.control(label: "Close it"))
        #expect(host.element(label: "Close it") == nil && host.element(label: "closed") != nil)
        host.tap(host.control(label: "Item"))
        #expect(host.element(label: "Item 7") != nil)
        host.tap(host.control(label: "Root"))
        #expect(host.element(label: "Item 7") == nil)
        host.tap(host.control(label: "Cover"))
        #expect(host.element(label: "Cover 3") != nil)
    }

    @Test func paddingOfTheSafeArea() {
        let host = phone(ScrollView { Box("content", nil, 20) }.safeAreaPadding(.horizontal, 20).safeAreaPadding(.top, 30))
        #expect(host.frame("content") == [20, 92, 362, 20])
    }
    @Test func visualEffectSeesItsFrame() {
        func find(_ node: RenderNode) -> RenderNode? { node.colors == nil ? node.children.lazy.compactMap(find).first : node }
        let host = host(300, 200, Color.red.frame(width: 100, height: 50).visualEffect { $0.offset(x: $1.size.width / 2).opacity(0.5).brightness(0.1).saturation(0) })
        let node = find(host.render())
        #expect(node?.transforms == [.matrix([1, 0, 0, 0, 1, 0, 50, 0, 1])] && node?.opacity == 0.5)
        // White stays white without its color, 0.1 brighter.
        let row = node!.colors!.values[0..<5]
        #expect(abs(row.reduce(0, +) - 1.1) < 0.001)
    }
    @Test func textModifiersReachEveryText() {
        func runs(_ node: RenderNode) -> [ResolvedText.Run] {
            var own: [ResolvedText.Run] = []
            if case .text(let text) = node.content { own = text.runs }
            return own + node.children.flatMap(runs)
        }
        let found = runs(host(300, 200, VStack { Text("a"); Text("b").strikethrough(false) }.strikethrough().tracking(2).italic()).render())
        #expect(found.map { $0.strikethrough != nil } == [true, false] && found.allSatisfy { $0.kerning == 2 && $0.font.isItalic })
    }

    @Test func collectByTime() async throws {
        let source = PassthroughSubject<Int, Never>(), queue = DispatchQueue(label: "collect")
        nonisolated(unsafe) var all: [[Int]] = [], pairs: [[Int]] = []
        let bag = [source.collect(.byTime(queue, .milliseconds(50))).sink { all.append($0) },
                   source.collect(.byTimeOrCount(queue, .milliseconds(50), 2)).sink { pairs.append($0) }]
        for i in 1...3 { source.send(i) }
        try await Task.sleep(for: .milliseconds(300))
        source.send(4); source.send(completion: .finished)
        queue.sync {}
        #expect(all == [[1, 2, 3], [4]] && pairs == [[1, 2], [3], [4]])
        withExtendedLifetime(bag) {}
    }

    @Test func combineLatest() {
        let a = PassthroughSubject<Int, Never>(), b = PassthroughSubject<String, Never>(), c = CurrentValueSubject<Bool, Never>(true)
        var pairs: [String] = [], triples: [String] = [], isDone = false
        let bag = [a.combineLatest(b).sink(receiveCompletion: { _ in isDone = true }) { pairs.append("\($0)\($1)") }, Publishers.CombineLatest3(a, b, c).map { "\($0)\($1)\($2)" }.sink { triples.append($0) }]
        a.send(1); a.send(2); b.send("x"); a.send(3); b.send("y"); c.send(false)
        #expect(pairs == ["2x", "3x", "3y"] && triples == ["2xtrue", "3xtrue", "3ytrue", "3yfalse"])
        a.send(completion: .finished)
        #expect(!isDone)
        b.send(completion: .finished)
        #expect(isDone)
        _ = bag
        var first: [String] = []
        let one = CurrentValueSubject<Int, Never>(1).combineLatest(CurrentValueSubject<Int, Never>(2)) { "\($0 + $1)" }.first().sink { first.append($0) }
        #expect(first == ["3"])
        _ = one
    }
    @Test func timelineAndLinks() async throws {
        final class Log { var dates: [Date] = [], urls: [URL] = [] }
        let log = Log(), start = Date()
        let host = host(300, 200, TimelineView(.periodic(from: start, by: 0.05)) { context in let _ = log.dates.append(context.date); Text("now") })
        for _ in 0..<20 { try await Task.sleep(nanoseconds: 20_000_000); _ = host.render() }
        #expect(log.dates.count > 3)
        // Tests that run at the same time share the handlers, so nothing may wait between these two.
        let links = SwiftUITests.host(300, 200, Text("links").onOpenURL { log.urls.append($0) })
        #expect(links.labels == ["links"] && ViewHost.open(URL(string: "app://page")!) && log.urls.count == 1)
    }
    @Test func asyncImageReportsFailure() async throws {
        let host = host(300, 200, AsyncImage(url: URL(fileURLWithPath: "/nothing/here.png")) { phase in Text(phase.error != nil ? "failed" : "loading") })
        #expect(host.labels == ["loading"])
        for _ in 0..<50 where host.labels != ["failed"] { try await Task.sleep(nanoseconds: 20_000_000) }
        #expect(host.labels == ["failed"])
    }
    @Test func sharingShowsASheetThatCopies() {
        let host = phone(ShareLink("Send", item: "Hello there"))
        #expect(host.element(label: "Send").map { host.tap($0) } == true)
        #expect(host.labels.contains("Hello there") && host.labels.contains("Plain Text"))
        #expect(host.element(label: "Copy").map { host.tap($0) } == true)
        #expect(TextEditing.clipboard.read() == "Hello there")
    }
    /// A sheet over a sheet has heights of its own, also when it comes from a row of a form.
    @Test func sheetsOverSheetsHaveTheirOwnHeights() {
        struct Row: View { @State var shown = false
            var body: some View { Button("Open") { shown = true }.sheet(isPresented: $shown) { Text("Upper").frame(maxHeight: .infinity, alignment: .top).presentationDetents([.height(640), .large]) } } }
        for inForm in [false, true] {
            let host = phone(Color.red.sheet(isPresented: .constant(true)) {
                Group { if inForm { NavigationStack { Form { Row() } } } else { Row() } }.presentationDetents([.medium, .large])
            })
            #expect(host.element(label: "Open").map { host.tap($0) } == true)
            _ = host.render()
            let top = host.element(label: "Upper")?.frame[1] ?? 0
            #expect(abs(top - 200) < 2, "\(top) \(inForm)")
        }
    }
    /// A root view with closures can't be compared, and once ran again whenever its own sheet had something new.
    @Test func sheetsOverPlainRootViewsSettle() {
        var runs = 0
        _ = phone(Color.red.sheet(isPresented: .constant(true)) { let _ = runs += 1; Text("x").presentationDetents([.medium]) }).render()
        #expect(runs > 0 && runs < 10)
    }
    @Test func dragsWithoutADistanceStartAtOnce() {
        var log: [String] = []
        let press = DragGesture(minimumDistance: 0).onChanged { _ in log.append("down") }.onEnded { _ in log.append("up") }
        let h = host(200, 200, VStack(spacing: 0) { Color.red.frame(width: 100, height: 100); Button("Tap") { log.append("tap") } }.gesture(press))
        _ = h.render()
        h.touchBegan(at: CGPoint(x: 100, y: 60), time: 1)
        #expect(log == ["down"])
        h.touchEnded(at: CGPoint(x: 100, y: 60), time: 1.1)
        #expect(log == ["down", "up"])
        h.touchBegan(at: CGPoint(x: 100, y: 150), time: 2); h.touchEnded(at: CGPoint(x: 100, y: 150), time: 2.05)
        #expect(log == ["down", "up", "tap"])
    }
    @Test func arrowsFollowTheReadingDirection() {
        var values = EnvironmentValues()
        #expect(values.directed("chevron.forward") == "chevron.forward")
        values.layoutDirection = .rightToLeft
        #expect(values.directed("chevron.forward") == "chevron.left" && values.directed("arrow.uturn.backward") == "arrow.uturn.right")
        #expect(values.directed("chevron.right") == "chevron.right" && values.directed("backward.fill") == "backward.fill")
    }
    @Test func swipedRowsOpenTowardsTheEndInRightToLeftLayouts() {
        var values = EnvironmentValues(), deleted = 0
        values.layoutDirection = .rightToLeft
        let h = ViewHost(size: CGSize(width: 400, height: 400), textEngine: BlockText(), environment: values, rootView: List {
            ForEach(0..<3, id: \.self) { Text("Row \($0)").accessibilityIdentifier("row\($0)") }.onDelete { _ in deleted += 1 }
        })
        _ = h.render()
        guard let before = h.frame("row0") else { Issue.record("no row"); return }
        let y = before[1] + before[3] / 2
        h.touchBegan(at: CGPoint(x: 40, y: y), time: 1)
        for i in 1...20 { h.touchMoved(at: CGPoint(x: 40 + Double(i) * 17, y: y), time: 1 + Double(i) / 20) }
        h.touchEnded(at: CGPoint(x: 380, y: y), time: 2.5)
        #expect(deleted == 0 && h.labels.contains("Delete"))
        #expect((h.frame("row0")?[0] ?? 0) > before[0])
    }
    @Test func colorPanelChangesTheColor() {
        final class Box { var color = Color.black.opacity(0.5) }
        let box = Box(), host = phone(ColorPicker("Color", selection: Binding { box.color } set: { box.color = $0 }))
        #expect(host.tap(at: CGPoint(x: 377, y: 451)))
        guard let grid = host.element(label: "Color grid")?.frame else { Issue.record("no panel"); return }
        // The last cell of the top row is black, and the first is white.
        #expect(host.tap(at: CGPoint(x: grid[0] + 5, y: grid[1] + 5)))
        let picked = box.color.resolve(in: EnvironmentValues())
        #expect(picked.red == 1 && picked.blue == 1 && picked.opacity == 0.5)
    }
    /// Only has to build.
    private struct Names: View {
        @AccessibilityFocusState var isFocused: Bool
        @State var color = Color.red
        var body: some View {
            VStack {
                ShareLink(item: URL(string: "https://example.com")!, preview: SharePreview("Page", image: Image("a"))) { Image(systemName: "square.and.arrow.up") }
                ShareLink("Send", item: "text")
                ColorPicker("Color", selection: $color)
                TextField(text: .constant(""), prompt: Text("Prompt"), axis: .vertical) { Text("Label") }.lineLimit(1...4)
                Rectangle().fill(.fill.tertiary).background(.background.secondary, in: AnyShape(Circle())).blendMode(.multiply)
                Text("x").colorEffect(ShaderLibrary.wave(.float(1), .boundingRect)).fontWidth(.condensed).foregroundStyle(.red, .blue)
            }
            .accessibilityAction(.escape) {}.accessibilityFocused($isFocused).accessibilityLabel("Names", isEnabled: false).menuOrder(.fixed)
        }
    }
    @Test func shadersKeepTheirArguments() {
        func shaders(_ view: some View) -> [ShaderEffect] {
            func all(_ node: RenderNode) -> [ShaderEffect] { node.shaders + node.children.flatMap(all) }
            return all(host(300, 200, view).render())
        }
        let shader = ShaderLibrary.wave(.float2(1, 2), .boundingRect, .colorArray([.white, .primary]), .image(Image("a")))
        let found = shaders(Color.red.distortionEffect(shader, maxSampleOffset: CGSize(width: 3, height: 4)).colorEffect(shader, isEnabled: false).environment(\.colorScheme, .dark))
        #expect(found.count == 1 && found[0].kind == .distortion && found[0].reach == CGSize(width: 3, height: 4) && found[0].shader.name == "wave")
        let white = Color.Resolved(red: 1, green: 1, blue: 1)
        #expect(found.first?.shader.values == [.floats([1, 2]), .boundingRect, .colors([white, white]), .image(.named("a"))])
        #expect(shaders(Color.red.visualEffect { $0.colorEffect(ShaderLibrary.wave(.float($1.size.width))) }).first?.shader.values == [.floats([300])])
    }
    @Test func namesBuild() { #expect(host(300, 500, Names()).labels.contains("Send")) }

    private final class Counter { var bodies = 0, mode = EditMode.inactive }
    /// An edit mode of the app's own once made the sheet update itself without end, and it was never drawn.
    @Test func sheetSettlesUnderAnAppsOwnEditMode() {
        let counter = Counter()
        struct Page: View {
            let counter: Counter
            @State var isOpen = false
            var body: some View {
                Button("Add") { isOpen = true }
                    .popover(isPresented: $isOpen) { let _ = counter.bodies += 1; Text("Title") }
                    .environment(\.editMode, Binding(get: { counter.mode }, set: { counter.mode = $0 }))
            }
        }
        let host = phone(Page(counter: counter))
        host.tap(host.control(label: "Add"))
        #expect(host.element(label: "Title") != nil)
        #expect(counter.bodies < 8)
    }
    @Test func copiesOfABindingMatch() {
        let counter = Counter()
        func make() -> Binding<Bool> { Binding(get: { counter.mode == .active }, set: { counter.mode = $0 ? .active : .inactive }) }
        let one = make(), copy = one
        #expect(valuesMatch(one, copy) && valuesMatch(Optional(one), Optional(copy)))
        #expect(!valuesMatch(one, make()))
    }
}
