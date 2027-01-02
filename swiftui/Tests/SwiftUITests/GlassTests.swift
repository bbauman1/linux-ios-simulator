@testable @_spi(Host) import SwiftUI
import Testing

@MainActor private func glassPhone(_ view: some View) -> ViewHost { phone(view, ios: 27) }
@MainActor private func swipeUp(_ host: ViewHost) {
    host.touchBegan(at: CGPoint(x: 200, y: 600), time: 1)
    for i in 1...10 { host.touchMoved(at: CGPoint(x: 200, y: 600 - 20 * Double(i)), time: 1 + Double(i) / 10) }
    host.touchEnded(at: CGPoint(x: 200, y: 400), time: 3); host.render(); host.render()
}
private func panes(_ node: RenderNode) -> [GlassDrawing] {
    let node = node.collectingGlass()
    guard node.opacity > 0 else { return [] }
    var own: [GlassDrawing] = []
    if case .glass(let drawing) = node.content, drawing.light != .only { own = [drawing] }
    return own + node.children.flatMap(panes)
}
extension RenderNode {
    fileprivate var collectedEverywhere: RenderNode { var node = collectingGlass(); node.children = node.children.map(\.collectedEverywhere); return node }
}
private struct TwoTabs: View {
    @State private var tab = 0
    var body: some View {
        TabView(selection: $tab) {
            Text("Shop page").tabItem { Label("Shop", systemImage: "bag") }.tag(0)
            Text("Cart page").tabItem { Label("Cart", systemImage: "cart") }.tag(1)
        }
    }
}
private struct Opening: View {
    @Namespace private var space
    @State private var isOpen = false
    var body: some View {
        GlassEffectContainer(spacing: 20) {
            HStack(spacing: 10) {
                Button { withAnimation(.linear(duration: 1)) { isOpen.toggle() } } label: { Box("toggle", 50, 50) }.buttonStyle(.plain).glassEffect().glassEffectID("toggle", in: space)
                if isOpen { Box("extra", 50, 50).glassEffect().glassEffectID("extra", in: space) }
            }
        }
        .frame(width: 200, alignment: .leading)
    }
}
private struct Shrinking: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") { ScrollView { Color.red.frame(height: 3000) } }
            Tab(role: .search) { Text("Search page") }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .tabViewBottomAccessory { Text("Playing") }
    }
}
private struct Bars: View {
    var body: some View {
        NavigationStack {
            Text("Page").navigationTitle("A title").navigationBarTitleDisplayMode(.inline).toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Like", systemImage: "heart") {} }
                ToolbarItem(placement: .topBarTrailing) { Button("Share", systemImage: "square.and.arrow.up") {} }
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
                ToolbarItem(placement: .topBarTrailing) { Button("Done") {}.buttonStyle(.glassProminent) }
            }
        }
    }
}
private struct Actions: View {
    @State private var done = "Nothing"
    @State private var asks = false
    var body: some View {
        VStack(spacing: 40) {
            Text(done)
            Menu("Options") {
                Section { Button("Copy") { done = "Copied" }; Button("Move") {} }
                Button("Delete", role: .destructive) {}
            }
            Button("Ask") { asks = true }.confirmationDialog("Sure?", isPresented: $asks) {
                Button("Save") { done = "Saved" }
                Button("Cancel", role: .cancel) { done = "Cancelled" }
            }
        }
    }
}
private struct Resizing: View {
    let detents: Set<PresentationDetent>
    var body: some View { Text("Behind").sheet(isPresented: .constant(true)) { Box("card").ignoresSafeArea().presentationDetents(detents) } }
}

@MainActor @Suite struct GlassTests {
    @Test func aMenuGrowsOverItsButton() {
        let host = glassPhone(Actions().padding(.bottom, 40)), animator = Animator()
        let button = host.frame(label: "Options")!
        animator.update(host.render(), animation: nil, at: 0)
        host.tap(host.element(label: "Options"))
        animator.update(host.render(), animation: .linear(duration: 1), at: 1)
        // It starts as a drop no larger than the button.
        #expect(panes(animator.frame(at: 1)).first?.shapes.first.map { $0.rect.width <= button[3] + 0.5 && $0.rect.height <= button[3] + 0.5 } == true)
        let glass = panes(host.render())
        // Two groups: three rows, a line with its margins, and the ends.
        #expect(glass.map(\.kind) == [.frosted] && glass.first?.shapes.first?.rect.size == CGSize(width: 250, height: 3 * 42 + 21 + 20))
        #expect(abs(host.frame(label: "Copy")![1] - button[1] - 10) < 0.01, "\(host.frame(label: "Copy")!) \(button)")
        host.tap(host.element(label: "Copy"))
        #expect(host.labels.contains("Copied") && panes(host.render()).isEmpty)
    }
    /// Compared by hand with the recordings of test-apps/09-menus-swiftui.
    @Test func aMenuFallsOutOfItsButton() throws {
        let host = glassPhone(Actions().padding(.bottom, 40)), animator = Animator()
        func drop(_ time: Double) -> CGRect? { panes(animator.frame(at: time)).first?.shapes.first?.rect }
        animator.update(host.render(), animation: nil, at: 0)
        host.tap(host.element(label: "Options"))
        animator.update(host.render(), animation: host.animation, at: 1)
        let open = try #require(panes(host.render()).first?.shapes.first?.rect), early = try #require(drop(1.06)), low = try #require(drop(1.2)), late = try #require(drop(1.7))
        #expect(early.width < open.width / 2 && early.height > early.width * open.height / open.width)
        #expect(low.midY > open.midY + 25 && abs(late.midY - open.midY) < 2, "\(low) \(late) \(open)")
        // Closing it half way goes on from where it is.
        let before = try #require(drop(1.15))
        host.tap(at: CGPoint(x: 200, y: 800))
        animator.update(host.render(), animation: host.animation, at: 1.15)
        let after = try #require(drop(1.151))
        #expect(abs(after.midY - before.midY) < 3 && abs(after.width - before.width) < 6, "\(before) \(after)")
        #expect(drop(2.2) == nil)
    }
    @Test func choicesPointAtTheirButtonAndATapElsewhereCancels() {
        let host = glassPhone(Actions())
        host.tap(host.element(label: "Ask"))
        #expect(host.element(label: "Cancel") == nil)
        #expect(panes(host.render()).first?.shapes.first.map { $0.rect.width == 240 && $0.arrow?.side == 2 } == true)
        host.tap(at: CGPoint(x: 200, y: 800))
        #expect(host.labels.contains("Cancelled") && panes(host.render()).isEmpty)
        host.tap(host.element(label: "Ask"))
        host.tap(host.element(label: "Save"))
        #expect(host.labels.contains("Saved"))
    }
    @Test func aSheetThatIsNotFullFloats() {
        let half = glassPhone(Resizing(detents: [.medium])), card = half.frame("card")!
        #expect(abs(card[0] - 8) < 0.01 && abs(card[2] - 386) < 0.01 && abs(card[1] + card[3] - 866) < 0.01, "\(card)")
        #expect(panes(half.render()).first?.shapes.first?.bottomRadius.map { abs($0 - 54 * 402 / 386) < 0.01 } == true)
        let full = glassPhone(Resizing(detents: [.large]))
        #expect(full.frame("card") == [0, 62, 402, 812] && panes(full.render()).isEmpty, "\(full.frame("card")!)")
    }
    @Test func aNewPieceComesOutOfItsNeighbourAndGoesBack() {
        let view = host(300, 200, Opening()), animator = Animator()
        func xs(_ time: Double) -> [CGFloat] { panes(animator.frame(at: time)).flatMap { $0.shapes.map { $0.rect.midX } } }
        func change(_ time: Double) { view.tap(at: CGPoint(x: 75, y: 100)); animator.update(view.render(), animation: view.animation, at: time) }
        animator.update(view.render(), animation: nil, at: 0)
        #expect(xs(0).count == 1)
        change(1)
        for (time, distance) in [(1.0, 0.0), (1.5, 30), (1.9, 54)] {
            let x = xs(time)
            // One pane, so that the shapes merge.
            #expect(panes(animator.frame(at: time)).count == 1)
            #expect(x.count == 2 && abs(x[1] - x[0] - distance) < 0.5, "\(time): \(x)")
        }
        change(3)
        let x = xs(3.5)
        #expect(x.count == 2 && abs(abs(x[1] - x[0]) - 30) < 0.5, "\(x)")
        #expect(xs(4.1).count == 1)
    }
    /// A row that arrives as a whole does what its pieces do, also when each is clipped to its own shape.
    @Test func aRowOfGlassComesOutOfItsNeighbour() {
        let view = host(300, 200, OpeningRow()), animator = Animator()
        func shapes(_ time: Double) -> [CGRect] { panes(animator.frame(at: time)).flatMap { $0.shapes.map(\.rect) }.sorted { $0.midX < $1.midX } }
        animator.update(view.render(), animation: nil, at: 0)
        #expect(shapes(0).count == 1)
        view.tap(at: CGPoint(x: 150, y: 100))
        animator.update(view.render(), animation: view.animation, at: 1)
        for time in [1.0, 1.5] {
            // One pane, and nothing in it is faded.
            #expect(panes(animator.frame(at: time)).count == 1, "\(time)")
            #expect(shapes(time).count == 3, "\(shapes(time))")
        }
        let start = shapes(1), half = shapes(1.5), end = shapes(3)
        // The button that they come out of swells for a moment.
        #expect(half.contains { $0.width > 55 } && end.allSatisfy { abs($0.width - 50) < 0.5 }, "\(half) \(end)")
        guard start.count == 3, end.count == 3 else { return }
        #expect(start.allSatisfy { abs($0.midX - start[0].midX) < 0.5 } && end[2].midX - end[0].midX > 100, "\(start) \(end)")
        view.tap(at: CGPoint(x: 88, y: 100))
        animator.update(view.render(), animation: view.animation, at: 4)
        #expect(shapes(4.5).count == 3 && shapes(6).count == 1)
    }
    @Test func glassFurtherAwayThanTheSpacingFadesInPlace() {
        let view = host(300, 200, OpeningRow(gap: 30)), animator = Animator()
        animator.update(view.render(), animation: nil, at: 0)
        view.tap(at: CGPoint(x: 150, y: 100))
        animator.update(view.render(), animation: view.animation, at: 1)
        let half = panes(animator.frame(at: 1.5)), end = panes(animator.frame(at: 3)).flatMap(\.shapes).map(\.rect.midX).sorted()
        #expect(half.first?.shapes.count == 1 && end.count == 3 && abs(end[2] - end[0] - 160) < 0.5, "\(half) \(end)")
    }
    /// What counts for a piece that comes is how near it was laid out, for one that goes how near it is seen.
    @Test func glassMovedByAnOffsetComesOutOfItsNeighbour() {
        let view = host(300, 200, OpeningRow(shift: 30)), animator = Animator()
        animator.update(view.render(), animation: nil, at: 0)
        view.tap(at: CGPoint(x: 150, y: 100))
        animator.update(view.render(), animation: view.animation, at: 1)
        #expect(panes(animator.frame(at: 1.5)).map(\.shapes.count) == [3])
        view.tap(at: CGPoint(x: 88, y: 100))
        animator.update(view.render(), animation: view.animation, at: 4)
        #expect(panes(animator.frame(at: 4.5)).first?.shapes.count == 1)
    }
    @Test func glassTurnsIntoAnotherViewWithItsID() {
        let view = host(300, 200, Turning()), animator = Animator()
        func shapes(_ time: Double) -> [CGRect] { panes(animator.frame(at: time)).flatMap { $0.shapes.map(\.rect) } }
        func names(_ time: Double) -> [String] {
            func find(_ node: RenderNode) -> [String] {
                guard node.opacity > 0.3 else { return [] }
                if case .image(.system(let request), _) = node.content { return [request.name] }
                return node.children.flatMap(find)
            }
            return find(animator.frame(at: time))
        }
        animator.update(view.render(), animation: nil, at: 0)
        view.tap(at: CGPoint(x: 230, y: 130))
        animator.update(view.render(), animation: view.animation, at: 1)
        #expect(shapes(1).map(\.width) == [40], "\(shapes(1))")
        // From the middle of the button, at the lower right of where the card will be.
        #expect(abs(shapes(1)[0].midX - 180) < 0.5 && abs(shapes(1)[0].midY - 80) < 0.5, "\(shapes(1))")
        #expect(names(1.2) == ["trash"], "What was on the button goes along.")
        #expect(shapes(1.5).count == 1 && abs((shapes(1.5).first?.width ?? 0) - 120) < 1, "\(shapes(1.5))")
        #expect(shapes(3).map(\.width) == [200])
    }
    @Test func theTabBarShrinksWhenThePageScrollsDown() {
        let host = glassPhone(Shrinking())
        func widths() -> [CGFloat] { panes(host.render()).flatMap { $0.shapes.map(\.rect.width) }.sorted() }
        #expect(widths() == [48, 360, 360])
        host.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: -100))
        #expect(widths() == [48, 48, 222])
        // Scrolling back does not bring it back, and a tap on what is left of it does.
        host.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: 50))
        #expect(widths() == [48, 48, 222])
        host.tap(at: CGPoint(x: 52, y: 822))
        #expect(widths() == [48, 360, 360])
    }
    @Test func aSpacerSplitsTheButtonsInABar() {
        let glass = panes(glassPhone(Bars()).render())
        #expect(glass.count == 2)
        #expect(glass.map { $0.tint != nil } == [false, true])
        #expect(glass.allSatisfy { $0.shapes.first?.rect.height == 44 })
        // In the iOS 18 look, only the button that asks for glass has some.
        #expect(panes(phone(Bars()).render()).count == 1)
    }
    @Test func glassSitsBehindItsContentAtItsSize() {
        let glass = panes(host(300, 200, Color.clear.frame(width: 100, height: 40).glassEffect(.clear.tint(.red))).render())
        #expect(glass.count == 1)
        #expect(glass.first?.kind == .clear)
        #expect(glass.first?.tint != nil)
        #expect(glass.first?.shapes.map(\.rect.size) == [CGSize(width: 100, height: 40)])
        #expect(glass.first?.shapes.first?.cornerRadius == 20)
    }
    @Test func theLightOfGlassLiesOverWhatFillsIt() {
        func lights(_ node: RenderNode) -> [GlassDrawing.Light] {
            var own: [GlassDrawing.Light] = []
            if case .glass(let drawing) = node.content { own = [drawing.light] }
            return own + node.children.flatMap(lights)
        }
        #expect(lights(host(300, 200, Color.red.frame(width: 100, height: 40).glassEffect()).render()) == [.left, .only])
        #expect(lights(host(300, 200, Color.red.frame(width: 60, height: 20).padding(10).glassEffect()).render()) == [.included])
        #expect(lights(host(300, 200, Text("A").frame(width: 100, height: 40).glassEffect()).render()) == [.included])
        #expect(!lights(glassPhone(TwoTabs()).render()).contains(.only))
        let joined = host(300, 200, GlassEffectContainer { Color.red.frame(width: 100, height: 40).glassEffect() }).render()
        #expect(lights(joined.collectedEverywhere) == [.included])
    }
    /// Measured on iOS 27.2 with test-apps/14-glass-swiftui, page sheet-colors.
    @Test func secondaryTextIsALabelOfTheGlass() {
        func labels(_ view: some View) -> [Bool] {
            func all(_ node: RenderNode) -> [Bool] {
                var own: [Bool] = []
                if case .text(let text) = node.content { own = text.runs.map(\.paint.isGlassLabel) }
                return own + node.children.flatMap(all)
            }
            return all(glassPhone(view).render())
        }
        #expect(labels(Text("A").foregroundStyle(.secondary)) == [true])
        #expect(labels(Text("A").foregroundStyle(.secondary).foregroundStyle(.red)) == [true])
        #expect(labels(Group { Text("A").foregroundStyle(.secondary) }.foregroundStyle(.red)) == [false] && labels(Text("A")) == [false])
    }
    @Test func prominentButtonsTurnGrayBehindAPopover() {
        func fill(_ isOpen: Bool) -> Color.Resolved? {
            let host = glassPhone(Button("Open") {}.buttonStyle(.borderedProminent).popover(isPresented: .constant(isOpen)) { Text("In it").presentationCompactAdaptation(.popover) })
            for _ in 0..<3 { host.update() }
            func all(_ node: RenderNode) -> [Color.Resolved] {
                var own: [Color.Resolved] = []
                if case .shape(_, .color(let c), _) = node.content, node.frame.height > 30, node.frame.height < 40, c.opacity > 0.5 { own = [c] }
                return own + node.children.flatMap(all)
            }
            return all(host.render()).first
        }
        #expect(fill(false).map { $0.blue > 0.9 && $0.red < 0.1 } == true)
        #expect(fill(true).map { $0.blue == $0.red && abs($0.opacity - 0.79) < 0.01 && abs($0.red * $0.opacity * 255 - 108) < 2 } == true)
    }
    @Test func onlyTheSystemsColorsFollowTheGlass() {
        func follow(_ view: some View) -> Bool {
            func paints(_ node: RenderNode) -> [Bool] {
                var own: [Bool] = []
                if case .shape(_, .color(let color), _) = node.content { own = [color.followsGlass] }
                if case .text(let text) = node.content { own = text.runs.map { $0.paint.followsGlass } }
                return own + node.children.flatMap(paints)
            }
            return paints(glassPhone(view).render()).contains(true)
        }
        #expect(follow(Text("A").foregroundStyle(.blue)) && follow(Rectangle().fill(.gray)))
        #expect(!follow(Color.red) && !follow(Color.red.opacity(0.95)) && !follow(Color(red: 1, green: 0, blue: 0)) && !follow(Color.white))
        #expect(!follow(Text("A").foregroundStyle(.tint)) && !follow(Rectangle().fill(.tint).tint(.red)) && !follow(Color.accentColor))
        func glassBelow(_ node: RenderNode) -> [Bool] { (node.glassBelow.map { [$0] } ?? []) + node.children.flatMap(glassBelow) }
        #expect(glassBelow(glassPhone(Color.red.glassEffect().environment(\.colorScheme, .dark)).render()) == [true])
        #expect(glassBelow(glassPhone(Color.red.glassEffect(.identity)).render()).isEmpty)
        // It isn't part of what an app can see.
        let env = glassPhone(Color.red).environment
        #expect(Color.red.resolve(in: env) == Color.red.steady.resolve(in: env))
    }
    @Test func menusOpenUpwardsFromLowButtons() {
        struct Page: View {
            let y: CGFloat, order: MenuOrder
            var body: some View {
                Menu("More") { Button("First") {}; Button("Second") {} }.menuOrder(order).position(x: 200, y: y).ignoresSafeArea()
            }
        }
        func rows(_ y: CGFloat, _ order: MenuOrder = .automatic) -> (first: Double, second: Double) {
            let host = glassPhone(Page(y: y, order: order))
            host.render()
            host.tap(host.control(label: "More"))
            host.render()
            return (host.control(label: "First")?.frame[1] ?? 0, host.control(label: "Second")?.frame[1] ?? 0)
        }
        let high = rows(376), low = rows(590), fixed = rows(590, .fixed)
        #expect(high.second - high.first == 42 && abs(high.first - 375.33) < 1, "\(high)")
        #expect(low.first - low.second == 42 && abs(low.first - 548.33) < 1, "\(low)")
        #expect(fixed.second - fixed.first == 42 && abs(fixed.second - 548.33) < 1, "\(fixed)")
    }
    @Test func aLowPickerKeepsItsOrder() {
        struct Page: View {
            @State private var choice = 1
            var body: some View {
                Picker("Size", selection: $choice) { Text("Small").tag(1); Text("Large").tag(2) }.pickerStyle(.menu).position(x: 200, y: 590).ignoresSafeArea()
            }
        }
        let host = glassPhone(Page())
        host.render()
        host.tap(at: CGPoint(x: 200, y: 590))
        host.render()
        let small = host.control(label: "Small")?.frame[1] ?? 0, large = host.control(label: "Large")?.frame[1] ?? 0
        #expect(large - small == 42, "\(small) \(large)")
    }
    @Test func menusLeaveBarsWithoutGlassAlone() {
        struct Page: View {
            var body: some View {
                HStack { Menu("More") { Button("First") {} }; Text("Beside") }.frame(height: 50).glassEffect(.identity)
            }
        }
        let host = glassPhone(Page())
        host.render()
        host.tap(host.control(label: "More"))
        func shows(_ node: RenderNode) -> Bool {
            if node.opacity == 0 { return false }
            if case .text(let text) = node.content, text.string == "Beside" { return true }
            return node.children.contains(where: shows)
        }
        #expect(shows(host.render()))
    }
    @Test func glassCanBeTurnedOff() {
        #expect(panes(host(300, 200, Box("a", 50, 50).glassEffect(.identity)).render()).isEmpty)
        #expect(panes(host(300, 200, Box("a", 50, 50).glassEffect(isEnabled: false)).render()).isEmpty)
    }
    @Test func aContainerDrawsItsGlassAsOnePane() {
        let row = HStack(spacing: 10) { Box("a", 50, 50).glassEffect(); Box("b", 50, 50).glassEffect() }
        #expect(panes(host(300, 200, row).render()).count == 2)
        let glass = panes(host(300, 200, GlassEffectContainer(spacing: 30) { row }).render())
        #expect(glass.count == 1)
        #expect(glass.first?.shapes.count == 2)
        #expect(glass.first?.spacing == 30)
    }
    @Test func theTabBarIsGlassOnlyInTheNewLook() {
        #expect(panes(phone(TwoTabs()).render()).isEmpty)
        let glass = panes(glassPhone(TwoTabs()).render())
        #expect(glass.count == 1)
        let size = glass.first?.shapes.first?.rect.size ?? .zero
        #expect(abs(size.width - 188.67) < 0.4 && size.height == 62)
    }
    @Test func theSelectionLiftsIntoALensThatFollowsTheFinger() {
        let host = glassPhone(TwoTabs())
        let y = 874 - 34 - 49 + 31.0, first = CGPoint(x: 157.7, y: y), second = CGPoint(x: 244.3, y: y)
        func selected() -> Int { host.render(); return host.element(label: "Cart page") != nil ? 1 : 0 }
        #expect(selected() == 0)
        host.touchBegan(at: first, time: 1)
        #expect(panes(host.render()).map(\.kind) == [.regular, .lensBelow, .lens])
        for i in 1...10 { host.touchMoved(at: CGPoint(x: first.x + (second.x - first.x) * Double(i) / 10, y: y), time: 1 + Double(i) / 60) }
        // The page changes when the finger lifts.
        #expect(selected() == 0)
        #expect(panes(host.render()).map(\.kind) == [.regular, .lensBelow, .lens])
        host.touchEnded(at: second, time: 2)
        #expect(selected() == 1)
        #expect(panes(host.render()).map(\.kind) == [.regular])
        host.touchBegan(at: first, time: 3)
        host.touchEnded(at: first, time: 3.2)
        #expect(selected() == 0)
    }
    @Test func systemColorsFollowTheLook() {
        var env = EnvironmentValues()
        #expect(Color.blue.resolve(in: env).green == Float(122) / 255)
        env.systemVersion = 27
        #expect(Color.blue.resolve(in: env).green == Float(136) / 255)
    }
    @Test func aStackInAColumnKeepsItsSearchAndToolbarToItself() {
        struct Split: View {
            @State var text = ""
            @State var top = NavigationSplitViewColumn.detail
            var body: some View {
                NavigationSplitView(preferredCompactColumn: $top) { Text("Side") } detail: {
                    NavigationStack { Text("Main").navigationTitle("Orders").searchable(text: $text).toolbar { ToolbarItem(placement: .bottomBar) { Button("Below") {} } } }
                }
            }
        }
        let host = glassPhone(Split())
        host.render()
        #expect(host.labels.filter { $0 == "Search" }.count == 1 && host.labels.filter { $0 == "Below" }.count == 1)
    }
    @Test func anOldActionSheetOpensAtItsButton() {
        struct Old: View {
            @State var shows = false
            @State var item: Named?
            @State var result = ""
            struct Named: Identifiable { let id: String }
            var body: some View {
                List {
                    Button("Open") { shows = true }.actionSheet(isPresented: $shows) { ActionSheet(title: Text("Sort"), buttons: [.default(Text("Score")) { result = "score" }, .cancel()]) }
                    Button("Item") { item = Named(id: "x") }.actionSheet(item: $item) { ActionSheet(title: Text("Named \($0.id)"), buttons: [.default(Text("Fine")) { result = "fine" }]) }
                    Text("got \(result)")
                }
            }
        }
        let host = glassPhone(Old())
        for (button, title, choice, result) in [("Open", "Sort", "Score", "got score"), ("Item", "Named x", "Fine", "got fine")] {
            host.tap(host.element(label: button)); host.render()
            #expect(host.labels.contains(title) && !panes(host.render()).isEmpty)
            host.tap(host.element(label: choice)); host.render()
            #expect(host.labels.contains(result) && !host.labels.contains(title))
        }
    }
    @Test func theSearchFieldIsGlass() {
        struct Fruit: View {
            @State private var query = ""
            var body: some View {
                NavigationStack { List { Text(query.isEmpty ? "all" : query) }.listStyle(.plain).navigationTitle("Fruit").searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always)) }
            }
        }
        let host = glassPhone(Fruit())
        let field = panes(host.render()).flatMap(\.shapes).map(\.rect)
        #expect(field.count == 1 && field[0].height == 44 && field[0].width == 370)
        #expect(host.tap(host.control(label: "Search"))); host.render()
        // The field makes room for a round button that ends the search.
        let row = panes(host.render()).flatMap(\.shapes).map(\.rect).filter { $0.height == 44 }.sorted { $0.minX < $1.minX }
        #expect(row.count == 2 && row[1].width == 44)
        #expect(host.element(label: "Close") != nil)
    }
    private struct Finding: View {
        @State private var query = ""
        var body: some View { NavigationStack { ScrollView { Text("Page"); Color.red.frame(height: 3000) }.navigationTitle("Title").navigationBarTitleDisplayMode(.inline).searchable(text: $query) } }
    }
    @Test func searchFloatsAtTheBottomWithoutTabs() {
        let host = glassPhone(Finding())
        func field() -> [Double] { host.render(); return host.control(label: "Search")?.frame ?? [] }
        #expect(abs(field()[1] - 803) < 6)
        let sizes = panes(host.render()).flatMap(\.shapes).map(\.rect.size)
        #expect(sizes.count == 1 && abs(sizes[0].width - 346) < 0.1 && sizes[0].height == 48, "\(sizes)")
        host.showsKeyboard = true
        #expect(host.tap(host.control(label: "Search")))
        // The title goes away, and the field moves above the keyboard.
        #expect(host.element(label: "Title") == nil && field()[1] < 600)
        // Nothing to search for yet.
        #expect(host.tap(host.control(label: "search")) && host.element(label: "Title") == nil)
        #expect(host.tap(host.element(label: "close")))
        #expect(host.element(label: "Title") != nil && field()[1] > 790)
    }
    @Test func hiddenTabsAreLeftOut() {
        struct Page: View {
            @State private var tab = 2
            @Environment(\.appearsActive) private var isActive
            var body: some View {
                TabView(selection: $tab) {
                    Tab("Home", systemImage: "house", value: 1) { Text("Home page") }.hidden()
                    Tab("Library", systemImage: "books.vertical", value: 2) { Text(isActive ? "Library page" : "Asleep") }.hidden(false).customizationID("library")
                }
            }
        }
        let host = glassPhone(Page())
        #expect(host.control(label: "Home") == nil && host.control(label: "Library") != nil && host.element(label: "Library page") != nil)
    }
    @Test func searchTabTurnsTheBarIntoAField() {
        struct Page: View {
            @State private var query = ""
            var body: some View {
                TabView {
                    Tab("Home", systemImage: "house") { NavigationStack { Text("Home page") } }
                    Tab("Library", systemImage: "books.vertical") { Text("Library page") }
                    Tab(role: .search) { NavigationStack { Text("Results for [\(query)]").navigationTitle("Everything").navigationBarTitleDisplayMode(.inline) } }
                }
                .searchable(text: $query, prompt: "Find").tabViewSearchActivation(.searchTabSelection)
            }
        }
        let host = glassPhone(Page())
        func place(_ label: String) -> [Double] { host.control(label: label)?.frame ?? [] }
        var now = 1.0
        func tap(_ x: Double) {
            host.touchBegan(at: CGPoint(x: x, y: 822), time: now); host.touchEnded(at: CGPoint(x: x, y: 822), time: now + 0.05)
            now += 10; host.advance(to: now); host.render(); host.advance(to: now + 5); host.render(); now += 10
        }
        // The places are Apple's, from test app 14.
        func hasButton() -> Bool {
            func has(_ e: AccessibilityElement) -> Bool { e.label == "Search" && e.frame == [319, 791, 62, 62] || e.children.contains(where: has) }
            return has(host.accessibilityTree())
        }
        #expect(hasButton())
        tap(350)
        #expect(place("Home") == [28, 798, 48, 48] && place("Close") == [326, 798, 48, 48], "\(place("Home")) \(place("Close"))")
        #expect(place("Search").first == 88, "\(place("Search"))")
        #expect(host.element(label: "Everything") == nil)
        host.type("ab", capitalizes: false)
        #expect(host.element(label: "Results for [ab]") != nil)
        // The close button goes back to the tab before, and ends the search.
        tap(350)
        #expect(host.element(label: "Home page") != nil && hasButton())
        host.showsKeyboard = true
        tap(350)
        #expect(host.element(label: "Results for []") != nil)
        let top = 874 - host.keyboardFrame.height - 56
        #expect(place("Close").first == 346 && abs(place("Close")[1] - top) < 0.01, "\(place("Close"))")
        // The small button of the tab before goes back too, once the keyboard is away.
        host.showsKeyboard = false
        tap(52)
        #expect(host.element(label: "Home page") != nil)
    }
    /// Measured on iOS 27.2: with a menu open, the bar above the keyboard is 27 points lower and the letters are small.
    @Test func slidersTurnGrayBehindAlertsAndTextDoesNot() throws {
        var env = EnvironmentValues()
        env.systemVersion = 27
        let blue = TintShapeStyle().paint(in: env)
        #expect(ControlTintShapeStyle().paint(in: env) == blue)
        env.areControlsDimmed = true
        #expect(ControlTintShapeStyle().paint(in: env) == .color(Color.adaptive(0x999999, 0x7B7B7B).resolve(in: env)))
        #expect(TintShapeStyle().paint(in: env) == blue)
    }
    @Test func menusLowerTheKeyboard() throws {
        struct V: View {
            @State private var text = ""
            var body: some View {
                Color.clear.safeAreaInset(edge: .bottom) { HStack { TextField("Say", text: $text).accessibilityIdentifier("say"); Menu("More") { Button("One") {} } }.frame(height: 44) }
            }
        }
        let host = glassPhone(V())
        host.showsKeyboard = true
        host.render()
        #expect(host.tap(host.element(identifier: "say")))
        #expect(host.keyboardFrame.height == 328 && host.control(label: "Q") != nil)
        #expect(host.tap(host.element(label: "More")))
        #expect(host.keyboardFrame.height == 301 && host.control(label: "Q") == nil && host.control(label: "q")?.frame[1] == 597)
        #expect(host.tap(host.element(label: "One")))
        #expect(host.keyboardFrame.height == 328 && host.control(label: "Q") != nil)
    }
    /// As in an app on iOS 27.2: the text field's glass, and all in it, is gone while the menu shows, and comes back.
    @Test func aMenuTakesThePlaceOfTheGlassBarAroundIt() {
        struct Bar: View {
            @State private var text = ""
            var body: some View {
                VStack {
                    Spacer()
                    Text("Card").frame(width: 300, height: 60).glassEffect()
                    HStack { Menu("More") { Button("One") {} }; TextField("Say", text: $text) }.frame(height: 50).glassEffect()
                }
            }
        }
        let host = glassPhone(Bar())
        #expect(panes(host.render()).map(\.kind) == [.regular, .regular])
        #expect(host.tap(host.element(label: "More")))
        #expect(panes(host.render()).map(\.kind) == [.regular, .frosted])
        #expect(host.tap(host.element(label: "One")))
        #expect(panes(host.render()).map(\.kind) == [.regular, .regular])
    }
    @Test func keyboardIsGlass() {
        struct Page: View {
            @State private var amount = ""
            @State private var name = ""
            var body: some View {
                VStack { TextField("Name", text: $name).accessibilityIdentifier("name"); TextField("Amount", text: $amount).keyboardKind(.decimal).accessibilityIdentifier("amount"); Text("[\(name)] [\(amount)]"); Spacer() }
                    .toolbar { ToolbarItemGroup(placement: .keyboard) { if !amount.isEmpty { Spacer(); Button("Done") {} } } }
            }
        }
        let host = glassPhone(Page())
        host.showsKeyboard = true
        host.render()
        #expect(host.tap(host.element(identifier: "name")))
        #expect(host.keyboardFrame.height == 328)
        #expect(panes(host.render()).contains { $0.kind == .keyboard && $0.shapes[0].cornerRadius == 28 })
        // Measured on iOS 27.2: areas without gaps, from 4 2/3 points.
        let q = host.control(label: "Q")?.frame ?? [], p = host.control(label: "P")?.frame ?? []
        #expect(q.count == 4 && abs(q[0] - 4.67) < 0.01 && q[1] == 597 && q[3] == 54 && abs(p[0] + p[2] - 399.67) < 0.01, "\(q) \(p)")
        #expect(host.tap(host.element(identifier: "amount")))
        #expect(host.keyboardFrame.height == 302)
        #expect(host.tap(host.control(label: "7")))
        // The app's own button floats above it.
        let done = host.control(label: "Done")?.frame ?? []
        #expect(host.element(label: "[] [7]") != nil && host.keyboardFrame.height == 350 && done.count == 4 && done[1] > 524 && done[1] < 572, "\(done)")
    }
    @Test func whatIsPresentedBringsNoKeyboardOfItsOwn() {
        struct Page: View {
            @State private var text = ""
            @State private var showsSheet = false
            var body: some View {
                VStack {
                    Spacer()
                    HStack {
                        Menu { Button("First") {}; Button("Second") {} } label: { Image(systemName: "plus").frame(width: 44, height: 44) }.accessibilityIdentifier("more")
                        TextField("Message", text: $text).accessibilityIdentifier("field")
                        Button("Open") { showsSheet = true }
                    }
                }
                .sheet(isPresented: $showsSheet) { TextField("In the sheet", text: $text).accessibilityIdentifier("inner") }
            }
        }
        let host = glassPhone(Page())
        host.showsKeyboard = true
        host.render()
        func keyboards(_ nodes: [AccessibilityElement]) -> Int { nodes.reduce(0) { $0 + ($1.label?.lowercased() == "q" ? 1 : 0) + keyboards($1.children ?? []) } }
        host.tap(host.element(identifier: "field"))
        #expect(keyboards([host.accessibilityTree()]) == 1)
        host.tap(host.element(identifier: "more"))
        host.render()
        let first = host.control(label: "First")?.frame ?? []
        #expect(first.first == 16, "\(first)")
        // It ends 8 points above the keyboard, as in an app on iOS 27.2, and begins there.
        #expect(first.count == 4 && abs(first[1] + first[3] + 10 - (874 - host.keyboardFrame.height - 8)) < 1, "\(first)")
        #expect((host.control(label: "Second")?.frame[1] ?? 999) < (first.count == 4 ? first[1] : 0))
        #expect(keyboards([host.accessibilityTree()]) == 1)
        host.tap(host.control(label: "First"))
        host.render()
        host.tap(host.control(label: "Open"))
        host.render()
        host.tap(host.element(identifier: "inner"))
        #expect(host.keyboardFrame.height > 200 && keyboards([host.accessibilityTree()]) == 1)
    }
    @Test func aControlGroupIsARowInAMenu() {
        let host = glassPhone(Menu("Edit") {
            ControlGroup { Button("Cut", systemImage: "scissors") {}; Button("Copy", systemImage: "doc.on.doc") {} }
            Button("Select all") {}
        }.padding(.bottom, 40))
        host.tap(host.element(label: "Edit"))
        // The row takes the place of the margin at the top. The menu is in the middle, like its button.
        let menu = panes(host.render()).first?.shapes.first?.rect ?? .zero
        #expect(menu.size == CGSize(width: 250, height: 77 + 11 + 42 + 10), "\(menu)")
        let rows = ["Cut", "Copy", "Select all"].compactMap { name in host.labels.first { $0.hasSuffix(name) }.flatMap { host.frame(label: $0) } }
        #expect(rows.count == 3 && rows[0][1] == rows[1][1] && rows[0][2] == 117 && rows[1][0] == rows[0][0] + 117 && rows[2][1] == rows[0][1] + 88, "\(rows)")
        #expect(abs(rows[0][0] + 117 - 201) < 1, "\(rows)")
    }
    @Test func bottomBarGroupsItsButtons() {
        struct Page: View {
            @State private var isShown = true
            var body: some View {
                NavigationStack {
                    ScrollView { Button("Toggle") { isShown.toggle() }; Color.red.frame(height: 2000) }
                        .toolbar {
                            ToolbarItemGroup(placement: .bottomBar) { Button("Like", systemImage: "heart") {}; Button("Share", systemImage: "square.and.arrow.up") {} }
                            ToolbarSpacer(.flexible, placement: .bottomBar)
                            ToolbarItem(placement: .bottomBar) { Button("Select") {} }
                            ToolbarSpacer(.fixed, placement: .bottomBar)
                            ToolbarItem(placement: .bottomBar) { Button("New", systemImage: "plus") {} }
                        }
                        .toolbar(isShown ? .automatic : .hidden, for: .bottomBar)
                }
            }
        }
        let host = glassPhone(Page())
        func places() -> [Double] { ["Like", "Share", "Select", "New"].compactMap { host.control(label: $0)?.frame.first } }
        // Like and Share share a piece, the space pushes the others to the end, and a fixed space keeps those two apart.
        #expect(panes(host.render()).filter { $0.kind == .regular }.flatMap(\.shapes).count == 3)
        #expect(places().count == 4 && places() == places().sorted() && places()[1] < 140 && places()[2] > 200, "\(places())")
        host.tap(host.element(label: "Toggle"))
        #expect(places().isEmpty && !panes(host.render()).contains { $0.kind == .regular })
    }
    @Test func bottomBarKeepsToItsButtons() {
        func bar(ios: Int = 27, _ item: some ToolbarContent) -> [GlassDrawing] {
            panes(phone(NavigationStack { Color.red.toolbar { item } }, ios: ios).render()).filter { $0.kind == .regular && $0.opacity > 0 }
        }
        let shown = bar(ToolbarItem(placement: .bottomBar) { Button("Done") {}.buttonStyle(.glassProminent) })
        #expect(shown.count == 1 && shown[0].tint != nil)
        // A hidden button takes its glass along, and a fading one fades it.
        #expect(bar(ToolbarItem(placement: .bottomBar) { Button("Done") {}.buttonStyle(.glassProminent).hidden() }).isEmpty)
        #expect(bar(ToolbarItem(placement: .bottomBar) { Button("Done") {}.buttonStyle(.glassProminent).opacity(0.5) }).first.map { abs($0.opacity - 0.5) < 0.01 } == true)
        // Without the shared background there is no glass at all.
        #expect(bar(ToolbarItem(placement: .bottomBar) { Button("Done") {} }).count == 1)
        #expect(bar(ToolbarItem(placement: .bottomBar) { Button("Done") {} }.sharedBackgroundVisibility(.hidden)).isEmpty)
        #expect(bar(ToolbarItem(placement: .topBarLeading) { Button("Done") {} }).count == 1)
        #expect(bar(ToolbarItem(placement: .topBarLeading) { Button("Done") {} }.sharedBackgroundVisibility(.hidden)).isEmpty)
        // The old look has no glass in its bars, so buttons draw their own.
        #expect(!panes(phone(NavigationStack { Color.red.toolbar { ToolbarItem(placement: .bottomBar) { Button("Done") {}.buttonStyle(.glassProminent) } } }, ios: 18).render()).isEmpty)
    }
    /// Measured on iOS 27.2, page wide-symbols of test app 14: 46 points around eye.fill (34), 58 around person.3.fill (46), and circles in the bottom bar.
    @Test func glassAroundOneWideSymbol() {
        func width(_ symbol: CGFloat, _ place: ToolbarItemPlacement) -> CGFloat {
            panes(glassPhone(NavigationStack { Color.red.toolbar { ToolbarItem(placement: place) { Button {} label: { Color.black.frame(width: symbol, height: 20) } } } }).render()).filter { $0.kind == .regular }.first?.shapes.first?.rect.width ?? 0
        }
        #expect(width(34, .topBarLeading) == 46 && width(46, .topBarLeading) == 58)
        #expect(width(28, .topBarLeading) == 44 && width(32, .bottomBar) == 48)
    }
    /// From white to black between a yellow of 0.74 and a gray of 0.8 (page between-tints).
    @Test func darkLabelsOnLightTintsInBars() {
        #expect(!Color.Resolved(red: 1, green: 0.74, blue: 0).takesBlackInBars && Color.Resolved(red: 0.8, green: 0.8, blue: 0.8).takesBlackInBars)
    }
    @Test func emptyTitlesTakeNoRoom() {
        func top(_ title: String) -> Double {
            let host = glassPhone(NavigationStack { ScrollView { Text("First") }.navigationTitle(Text(verbatim: title)) }); host.render()
            return host.element(label: "First")?.frame[1] ?? 0
        }
        // Not even for a bar: 54 for that and 52 for the large title.
        #expect(abs(top("Title") - top("") - 106) < 0.5, "\(top("Title")) \(top(""))")
    }
    @Test func aColorForTheBarAloneMakesNoBar() {
        func top(_ page: some View) -> Double { let host = glassPhone(NavigationStack { page }); host.render(); return host.element(label: "First")?.frame[1] ?? 0 }
        let page = ScrollView { Text("First") }
        #expect(top(page.toolbarBackground(.red, for: .navigationBar)) == top(page) && top(page.toolbarBackground(.hidden, for: .navigationBar)) == top(page))
        #expect(top(page.toolbarBackground(.red, for: .navigationBar).toolbarBackground(.visible, for: .navigationBar)) > top(page) + 50)
    }
    @Test(arguments: [nil, Set([PresentationDetent.medium, .large])]) func tabsInACardStayInside(detents: Set<PresentationDetent>?) {
        struct Page: View {
            let detents: Set<PresentationDetent>?
            var body: some View { Color.white.sheet(isPresented: .constant(true)) { if let detents { tabs.presentationDetents(detents, selection: .constant(.large)) } else { tabs } } }
            private var tabs: some View { TabView { ForEach(0..<3) { i in Color.red.accessibilityElement().accessibilityLabel("page \(i)").tabItem { Label("T\(i)", systemImage: "star") }.tag(i) } } }
        }
        var wide = EnvironmentValues()
        (wide.horizontalSizeClass, wide.verticalSizeClass, wide.systemVersion) = (.regular, .regular, 27)
        let host = ViewHost(size: CGSize(width: 834, height: 1210), environment: wide, rootView: Page(detents: detents))
        host.update(); host.advance(to: 1)
        let bar = host.control(label: "T1")?.frame ?? [], page = host.element(label: "page 0")?.frame ?? []
        // As far from the lower edge as from the sides.
        #expect(bar.count == 4 && page.count == 4 && (detents == nil ? 935 : 1210) - (bar[1] + bar[3]) == 21, "\(bar) \(page)")
    }
    @Test func rowIconsDoNotMakeRowsTaller() {
        struct Rows: View {
            var body: some View {
                List {
                    Text("Start")
                    Label { Text("Icon") } icon: { Color.red.frame(width: 24, height: 24) }
                    Text("End")
                }
            }
        }
        let host = glassPhone(Rows()); host.render()
        let y = ["Start", "Icon", "End"].compactMap { host.element(label: $0)?.frame }
        #expect(y.count == 3 && abs(y[2][1] - y[0][1] - 104) < 0.7, "\(y)")
    }
    @Test func menusKeepSixteenPointsFromTheSide() {
        let host = glassPhone(HStack { Menu("+") { Button("One") {} }.padding(.leading, 20); Spacer() })
        host.tap(host.element(label: "+"))
        #expect(panes(host.render()).first?.shapes.first?.rect.minX == 0 || (host.frame(label: "One")?[0] ?? 0) == 16, "\(host.frame(label: "One") ?? [])")
    }
    @Test func softEdgesReplaceTheBarsVeil() {
        func veils(_ style: ScrollEdgeEffectStyle) -> (materials: Int, blurs: Int) {
            let host = glassPhone(NavigationStack { ScrollView { Color.red.frame(height: 3000) }.scrollEdgeEffectStyle(style, for: .top).navigationTitle("Title").navigationBarTitleDisplayMode(.inline) })
            host.render(); swipeUp(host)
            func count(_ node: RenderNode) -> (Int, Int) {
                var own = (0, node.softEdge != nil ? 1 : 0)
                if case .shape(_, .material, _) = node.content { own.0 = 1 }
                return node.children.reduce(own) { let next = count($1); return ($0.0 + next.0, $0.1 + next.1) }
            }
            return count(host.render())
        }
        let hard = veils(.hard), soft = veils(.soft)
        #expect(hard.materials == 1 && hard.blurs == 0 && soft.materials == 0 && soft.blurs > 0, "\(hard) \(soft)")
    }
    @Test func bottomBarGlassFlowsWhenItemsChange() {
        struct Page: View {
            @State private var isSelecting = false
            var body: some View {
                NavigationStack {
                    Button("Toggle") { withAnimation { isSelecting.toggle() } }
                        .toolbar {
                            if isSelecting { ToolbarItem(placement: .bottomBar) { Button("Finished") {}.buttonStyle(.glassProminent) } }
                            else { ToolbarItem(placement: .bottomBar) { Button("New", systemImage: "plus") {} } }
                        }
                }
            }
        }
        let host = glassPhone(Page()), animator = Animator()
        func bar(_ time: Double) -> [(width: CGFloat, tint: Float)] {
            panes(animator.frame(at: time)).filter { $0.kind == .regular }.flatMap { pane in pane.shapes.map { ($0.rect.width, pane.tint?.opacity ?? 0) } }
        }
        animator.update(host.render(), animation: nil, at: 0)
        let before = bar(0)
        host.tap(host.element(label: "Toggle"))
        animator.update(host.render(), animation: .spring(duration: 0.35), at: 1)
        let during = bar(1.08), after = bar(5)
        #expect(before.count == 1 && during.count == 1 && after.count == 1, "\(before) \(during) \(after)")
        #expect(before[0].tint == 0 && after[0].tint == 1 && during[0].tint > 0 && during[0].tint < 1)
        #expect(during[0].width > before[0].width && during[0].width < after[0].width, "\(before) \(during) \(after)")
    }
    @Test func editMenuIsGlass() {
        struct Page: View {
            @State private var text = "some words here"
            var body: some View { VStack { Spacer(); TextField("Words", text: $text).accessibilityIdentifier("words"); Spacer() } }
        }
        let host = glassPhone(Page())
        #expect(host.tap(host.element(identifier: "words")))
        let field = host.element(identifier: "words")!.frame, at = CGPoint(x: field[0] + 5, y: field[1] + 10)
        for time in [5, 5.2] { host.touchBegan(at: at, time: time); host.touchEnded(at: at, time: time + 0.05) }
        host.render()
        let copy = host.control(label: "Copy")?.frame ?? [], next = host.control(label: "Next Page")?.frame ?? []
        #expect(copy.count == 4 && copy[3] == 44 && next.count == 4 && next[2] == 36 && next[1] == copy[1] + 4, "\(copy) \(next)")
        #expect(panes(host.render()).contains { $0.kind == .regular && $0.shapes[0].cornerRadius == 22 })
        #expect(host.element(label: "Forward") == nil)
    }
    @Test func searchInATabFoldsAway() {
        let host = glassPhone(TabView { Finding().tabItem { Text("One") } })
        host.render()
        // Gray and not glass until someone searches.
        #expect(host.control(label: "Search") != nil && panes(host.render()).count == 1)
        host.touchBegan(at: CGPoint(x: 200, y: 600), time: 1)
        for i in 1...10 { host.touchMoved(at: CGPoint(x: 200, y: 600 - 20 * Double(i)), time: 1 + Double(i) / 10) }
        host.touchEnded(at: CGPoint(x: 200, y: 400), time: 3); host.render(); host.render()
        #expect(host.control(label: "Search") == nil && host.element(label: "Title") != nil)
    }
    @Test func glassLightsUpUnderAFinger() {
        struct Pieces: View {
            @State private var taps = 0
            var body: some View {
                ScrollView {
                    VStack(spacing: 40) {
                        Button("Taps \(taps)") { taps += 1 }.buttonStyle(.plain).padding().glassEffect(.regular.interactive()).frame(height: 100)
                        Text("Still").padding().glassEffect().frame(height: 100)
                        Button("Glass") {}.buttonStyle(.glass).frame(height: 100)
                        Color.gray.frame(height: 3000)
                    }
                }
            }
        }
        func lights(_ node: RenderNode) -> Int { (node.blendMode == .plusLighter ? 1 : 0) + node.children.map(lights).reduce(0, +) }
        let host = glassPhone(Pieces())
        host.render()
        func middle(_ label: String) -> CGPoint { host.element(label: label).map { CGPoint(x: $0.frame[0] + $0.frame[2] / 2, y: $0.frame[1] + $0.frame[3] / 2) } ?? .zero }
        let (taps, still, glass) = (middle("Taps 0"), middle("Still"), middle("Glass"))
        #expect(lights(host.render()) == 0)
        host.touchBegan(at: taps, time: 1); host.advance(to: 1.3)
        #expect(lights(host.render()) == 1)
        host.touchEnded(at: taps, time: 1.4)
        #expect(lights(host.render()) == 0 && host.element(label: "Taps 1") != nil)
        host.touchBegan(at: still, time: 3); host.advance(to: 3.3)
        #expect(lights(host.render()) == 0)
        host.touchEnded(at: still, time: 3.4)
        host.touchBegan(at: glass, time: 5); host.advance(to: 5.3)
        #expect(lights(host.render()) == 1)
        host.touchEnded(at: glass, time: 5.4)
        // Scrolling puts the light out while the finger is still down.
        host.touchBegan(at: taps, time: 7); host.advance(to: 7.02)
        #expect(lights(host.render()) == 1)
        for i in 1...5 { host.touchMoved(at: CGPoint(x: taps.x, y: taps.y - 10 * Double(i)), time: 7.02 + Double(i) / 60) }
        #expect(lights(host.render()) == 0)
        host.touchEnded(at: CGPoint(x: taps.x, y: taps.y - 50), time: 7.3)
    }
    @Test func theLightFadesOutWhereItWas() throws {
        let host = glassPhone(Text("Glass").frame(width: 60, height: 60).glassEffect(.regular.interactive(), in: .circle)), animator = Animator()
        func commit(_ time: Double) { animator.update(host.render(), animation: host.animation, at: time) }
        func lights(_ node: RenderNode, _ origin: CGPoint = .zero) -> [CGPoint] {
            let start = CGPoint(x: origin.x + node.frame.minX, y: origin.y + node.frame.minY)
            var own: [CGPoint] = []
            if case .shape(_, .color(let color), _) = node.content, color.red == 1, color.green == 1, color.opacity == 1 { own = [CGPoint(x: start.x + node.frame.width / 2, y: start.y + node.frame.height / 2)] }
            return own + node.children.flatMap { lights($0, start) }
        }
        commit(0)
        let frame = try #require(host.element(label: "Glass")).frame, middle = CGPoint(x: frame[0] + frame[2] / 2, y: frame[1] + frame[3] / 2)
        host.touchBegan(at: middle, time: 1); commit(1); host.advance(to: 1.5); commit(1.5)
        host.touchEnded(at: middle, time: 2); commit(2); host.advance(to: 2.05); commit(2.05)
        let fading = lights(animator.frame(at: 2.1))
        #expect(fading.count == 2 && fading.allSatisfy { abs($0.x - middle.x) < 1 && abs($0.y - middle.y) < 1 }, "\(fading) \(middle)")
    }
    @Test func rowsAreTallerInTheNewLook() {
        struct Rows: View {
            var body: some View { List { ForEach(0..<3) { Text("Row \($0)") } }.listStyle(.plain) }
        }
        func step(_ host: ViewHost) -> Double {
            host.render()
            guard let a = host.element(label: "Row 0"), let b = host.element(label: "Row 1") else { return 0 }
            return b.frame[1] - a.frame[1]
        }
        #expect(abs(step(glassPhone(Rows())) - 52) < 0.7)
        #expect(abs(step(phone(Rows(), ios: 18)) - 44) < 0.7)
    }
    @Test func largeValuesGoBelowTheirTitles() {
        func height(_ size: DynamicTypeSize) -> Double {
            let host = glassPhone(LabeledContent("Network", value: "Home").accessibilityIdentifier("row").dynamicTypeSize(size)); host.render()
            return host.element(identifier: "row")?.frame[3] ?? 0
        }
        #expect(height(.accessibility1) > 1.8 * height(.large))
    }
}

/// System button styles go wherever a primitive style is asked for, as in Apple's SwiftUI.
@MainActor private func styled(_ style: some PrimitiveButtonStyle) -> some View { Button("Go") {}.buttonStyle(style) }
@MainActor @Test func systemButtonStylesArePrimitive() {
    _ = [AnyView(styled(.glass)), AnyView(styled(.glassProminent)), AnyView(styled(.plain)), AnyView(styled(.borderless)), AnyView(styled(.bordered)), AnyView(styled(.borderedProminent)), AnyView(styled(.automatic))]
}

private struct OpeningRow: View {
    var gap: CGFloat = 12, shift: CGFloat = 0
    @State private var isOpen = false
    var body: some View {
        GlassEffectContainer(spacing: 20) {
            HStack(spacing: gap) {
                Button { withAnimation(.linear(duration: 1)) { isOpen.toggle() } } label: { Color.clear.frame(width: 50, height: 50).glassEffect().clipShape(Circle()) }.buttonStyle(.plain)
                if isOpen {
                    HStack(spacing: gap) { ForEach(0..<2) { _ in Color.clear.frame(width: 50, height: 50).glassEffect(.regular.interactive()).clipShape(Circle()) } }.offset(x: shift)
                }
            }
        }
    }
}
private struct Turning: View {
    @State private var isOpen = false
    @Namespace private var names
    var body: some View {
        GlassEffectContainer(spacing: 20) {
            if isOpen {
                Text("Card").frame(width: 200, height: 100).glassEffect(in: .rect(cornerRadius: 20)).glassEffectID("a", in: names)
            } else {
                Button { withAnimation(.linear(duration: 1)) { isOpen = true } } label: { Image(systemName: "trash").frame(width: 40, height: 40) }.buttonStyle(.plain)
                    .glassEffect(.regular.interactive()).glassEffectID("a", in: names)
            }
        }
        .frame(width: 200, height: 100, alignment: .bottomTrailing)
    }
}
