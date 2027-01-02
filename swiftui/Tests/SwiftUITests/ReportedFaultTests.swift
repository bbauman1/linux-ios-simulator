@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

@MainActor @Suite struct ReportedFaultTests {
    private func tree<V: View>(_ view: V) -> [AccessibilityElement] {
        let host = ViewHost(size: CGSize(width: 390, height: 844), rootView: view)
        host.update()
        return host.accessibilityTree().children
    }
    #if canImport(FoundationAdditions)
    private func shown(_ key: LocalizedStringKey) -> String { Text(key).resolve(in: EnvironmentValues()).string }
    @Test func countedWordsFollowTheNumber() {
        for (count, text) in [(12, "12 songs"), (1, "1 song"), (0, "0 songs"), (1234, "1,234 songs")] { #expect(shown("^[\(count) song](inflect: true)") == text) }
        #expect(shown("Mix of ^[\(1) songs](inflect: true) by \("Ann")") == "Mix of 1 song by Ann")
        #expect(shown("^[\(3) piece of cake](inflect: true)") == "3 pieces of cake")
        #expect(shown("^[\(2) Category](inflect: true), ^[\(2) box](inflect: true), ^[\(2) person](inflect: true)") == "2 Categories, 2 boxes, 2 people")
        #expect(shown("^[\(2) new song](inflect: true)") == "2 new songs")
        #expect(shown("^[\(2) \("City")](inflect: true), ^[\(3) \(Text("Song"))](inflect: true)") == "2 Cities, 3 Songs")
        #expect(shown("a ^[plain mark](other: 1) b") == "a plain mark b")
        #expect(shown("^[a] (b) ^[\(2) song]( inflect : true ) ^[c") == "^[a] (b) 2 songs ^[c")
    }
    #endif
    @Test func invisibleElementsAreNotInTheTree() {
        #expect(tree(VStack { Text("Seen"); Text("Clear").opacity(0); Button("Gone") {}.opacity(0); Button("Hidden") {}.accessibilityHidden(true); HStack { Text("Inner") }.accessibilityHidden(true) }).compactMap(\.label) == ["Seen"])
        #expect(tree(HStack { Text("Named") }.accessibilityHidden(true).accessibilityIdentifier("x")).isEmpty)
        #expect(tree(HStack { Text("Named") }.accessibilityHidden(true).accessibilityLabel("x")).isEmpty)
        #expect(tree(Button { } label: { HStack { Image(systemName: "star").accessibilityHidden(true); Text("Star") } }).map(\.label) == ["Star"])
    }
    @Test func aTapBetweenIconAndTextReachesTheButton() {
        var taps: [String] = []
        func parts() -> some View { HStack(spacing: 100) { Text("a"); Text("b") } }
        let host = ViewHost(size: CGSize(width: 390, height: 844), rootView: VStack(spacing: 40) {
            Button { taps.append("default") } label: { parts() }
            Button { taps.append("plain") } label: { parts() }.buttonStyle(.plain)
            Button { taps.append("shaped") } label: { parts().contentShape(Rectangle().size(width: 10, height: 10)) }
            Button { taps.append("decorated") } label: { parts().contentShape(Rectangle().size(width: 10, height: 10)).background { Color.red.allowsHitTesting(false) } }
        })
        host.update()
        for element in host.accessibilityTree().children { host.tap(at: CGPoint(x: element.frame[0] + element.frame[2] / 2, y: element.frame[1] + element.frame[3] / 2)) }
        #expect(taps == ["default"])
    }
    @Test func aButtonsColorIsNotForItsSheet() {
        func colors(_ view: some View) -> [String: Paint] {
            var found: [String: Paint] = [:]
            func visit(_ node: RenderNode) { if case .text(let text) = node.content { for run in text.runs { found[run.string] = run.paint } }; node.children.forEach(visit) }
            visit(phone(view).render())
            return found
        }
        let sheet = Text("Open").sheet(isPresented: .constant(true)) { Text("Inside") }
        let plain = colors(sheet), inside = colors(Button {} label: { sheet }), own = colors(Button {} label: { sheet }.foregroundStyle(.red))
        #expect(inside["Inside"] == plain["Inside"] && inside["Inside"] != nil && inside["Open"] != plain["Open"])
        #expect(own["Inside"] == own["Open"])
    }
    @Test func anEndlessWidthIsNoWidth() {
        #expect(tree(Text("Wide").frame(width: .infinity, height: 40).accessibilityElement()).first?.frame == tree(Text("Wide").frame(height: 40).accessibilityElement()).first?.frame)
    }
    @Test func geometryWaitsForTheFirstSize() {
        var seen: [CGSize] = []
        let host = ViewHost(size: .zero, rootView: Color.red.padding(.bottom, 30).onGeometryChange(for: CGSize.self, of: \.size) { seen.append($0) })
        ViewHost.measured = host; host.update(); ViewHost.measured = nil
        #expect(seen.isEmpty)
        host.size = CGSize(width: 100, height: 200); _ = host.render()
        #expect(seen == [CGSize(width: 100, height: 200)])
        // A view that keeps its size tells it all the same.
        seen = []
        let fixed = ViewHost(size: .zero, rootView: Color.red.frame(width: 40, height: 50).onGeometryChange(for: CGSize.self, of: \.size) { seen.append($0) })
        ViewHost.measured = fixed; fixed.update(); ViewHost.measured = nil
        fixed.size = CGSize(width: 100, height: 200); _ = fixed.render()
        #expect(seen == [CGSize(width: 40, height: 50)])
    }
    /// In the demo app of the picture library Nuke, a small bar in a large overlay that watches its frame.
    @Test func whatWatchesItsFrameTakesNoTouches() {
        var taps = 0, frames: [CGRect] = []
        let page = Button("Below") { taps += 1 }.frame(maxWidth: .infinity, maxHeight: .infinity).overlay {
            Text("Bar").frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading).onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.append($0) }
        }
        let host = ViewHost(size: CGSize(width: 390, height: 844), rootView: page)
        host.tap(host.control(label: "Below"))
        #expect(taps == 1 && frames.last?.width == 390)
    }
    @Test func rowInsetsCanChangeOneEdge() throws {
        func sizes(_ row: some View) -> [CGSize] {
            var seen: [CGSize] = []
            _ = tree(List { row.onGeometryChange(for: CGSize.self, of: \.size) { seen.append($0) } }.listStyle(.plain))
            return seen
        }
        let row = Color.red.frame(height: 80)
        #expect(sizes(row).last?.width == 350 && sizes(row.listRowInsets(.leading, 50)).last?.width == 320)
        func height(_ row: some View) -> Double? { tree(List { row }.listStyle(.plain)).flatMap { [$0] + $0.children }.first { $0.label == "Row" }?.frame[3] }
        let text = Text("Row").frame(height: 80)
        #expect(height(text) == 102 && height(text.listRowInsets(.vertical, 0)) == 80)
    }
    @Test func lettersAfterASpaceKeepTheirPlace() throws {
        let host = ViewHost(size: CGSize(width: 390, height: 844), rootView: Text(verbatim: "12 songs").contentTransition(.numericText()))
        host.update()
        func find(_ node: RenderNode) -> RenderNode? { node.children.count == 7 ? node : node.children.lazy.compactMap(find).first }
        let letters = try #require(find(host.render())).children, whole = ViewHost(size: CGSize(width: 390, height: 844), rootView: Text(verbatim: "12 ").fixedSize())
        whole.update()
        #expect(letters[2].frame.minX > letters[1].frame.maxX + 1)
        for (a, b) in zip(letters.dropFirst(2), letters.dropFirst(3)) { #expect(abs(a.frame.maxX - b.frame.minX) < 0.5) }
    }
    @Test func glassIsPlacedByAProjection() throws {
        let glass = GlassDrawing(kind: .regular, isDark: false, shapes: [.init(rect: CGRect(x: 10, y: 20, width: 100, height: 60), cornerRadius: 10)])
        let moved = try #require(glass.projected { CGPoint(x: $0.x * 2, y: $0.y + 5) })
        #expect(moved.shapes[0].rect == CGRect(x: 20, y: 25, width: 200, height: 60))
        // The right side is further away.
        let tilted = try #require(glass.projected { CGPoint(x: $0.x / (1 + $0.x / 200), y: 50 + ($0.y - 50) / (1 + $0.x / 200)) }?.shapes[0].placedOutline)
        #expect(tilted.contains(CGPoint(x: 15, y: 30)) && !tilted.contains(CGPoint(x: 70, y: 28)) && tilted.contains(CGPoint(x: 70, y: 40)))
        #expect(glass.projected { $0.x > 50 ? nil : $0 } == nil)
    }
    @Test func glassButtonsFollowTheirSizeAndShape() throws {
        func pane(_ view: some View) -> (CGRect, GlassDrawing.Shape, Path?)? {
            let host = ViewHost(size: CGSize(width: 390, height: 844), rootView: view)
            host.update()
            func find(_ node: RenderNode) -> (CGRect, GlassDrawing.Shape, Path?)? {
                if case .glass(let glass) = node.content { return (node.frame, glass.shapes[0], node.clip) }
                return node.children.lazy.compactMap(find).first
            }
            return find(host.render())
        }
        let large = try #require(pane(Button("Play") {}.buttonStyle(.glassProminent).controlSize(.large)))
        #expect((49...52).contains(large.0.height) && large.1.cornerRadius == large.0.height / 2)
        let square = try #require(pane(Button("Play") {}.buttonStyle(.glassProminent).buttonBorderShape(.roundedRectangle(radius: 9))))
        #expect(square.1.cornerRadius == 9)
        let even = try #require(pane(Color.clear.frame(width: 100, height: 100).glassEffect(.regular, in: UnevenRoundedRectangle(topLeadingRadius: 20, topTrailingRadius: 20))))
        #expect(even.1.cornerRadius == 20 && even.1.bottomRadius == 0 && even.2 == nil)
        let side = try #require(pane(Color.clear.frame(width: 100, height: 100).glassEffect(.regular, in: UnevenRoundedRectangle(bottomTrailingRadius: 30, topTrailingRadius: 30))))
        #expect(side.1.placedOutline?.contains(CGPoint(x: 99, y: 1)) == false && side.1.placedOutline?.contains(CGPoint(x: 1, y: 1)) == true)
        // A shape that an app writes itself is known if it is a rounded rectangle, and otherwise drawn as it is.
        struct Own: Shape { let radius: CGFloat; func path(in rect: CGRect) -> Path { Path(roundedRect: rect.insetBy(dx: 2, dy: 2), cornerRadius: radius) } }
        for shape in [AnyShape(Own(radius: 12)), AnyShape(RoundedRectangle(cornerRadius: 12)), AnyShape(.rect(corners: .fixed(12)))] {
            let own = try #require(pane(Color.clear.frame(width: 100, height: 60).glassEffect(.regular, in: shape)))
            #expect(abs(own.1.cornerRadius - 12) < 0.1 && own.1.outline == nil)
        }
        let round = try #require(pane(Color.clear.frame(width: 100, height: 60).glassEffect(.regular, in: Ellipse())))
        #expect(round.1.outline != nil && round.1.rect.width == 100 && round.2 == nil)
    }
}
@MainActor @Test func picturesKnowTheirBundle() {
    let bundle = Bundle(for: ViewHost.self) == .main ? Bundle(path: "/tmp") : Bundle(path: "/usr")
    let h = phone(Image("dough/plain", bundle: bundle).resizable().frame(width: 40, height: 40))
    #expect(h.labels == ["dough/plain"])
    #expect(BundledName.split(BundledName.join("a", .main)).folder == nil)
    #expect(BundledName.split(BundledName.join("a", bundle)).folder == bundle?.bundlePath)
}
@MainActor @Test func appsBringSymbolsOfTheirOwn() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("own-symbols-\(UUID().uuidString)"), assets = folder.appendingPathComponent("Assets.simassets")
    try FileManager.default.createDirectory(at: assets, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    try Data(#"{"version": 1, "symbols": {"flavors/box": {"renditions": [{"file": "box.svg"}]}}}"#.utf8).write(to: assets.appendingPathComponent("index.json"))
    try Data("""
    <svg><g id="Guides"><line id="Baseline-M" x1="0" x2="900" y1="500" y2="500"/>
      <line id="left-margin-Regular-M" x1="190" x2="190" y1="0" y2="9"/><line id="right-margin-Regular-M" x1="310" x2="310" y1="0" y2="9"/></g>
     <g id="Symbols"><g
       id="Regular-M" transform="matrix(1 0 0 1 190 500)">
      <path class="hierarchical-0:secondary" d="M10-80h100v100H10Z"/><path class="hierarchical-1:primary" d="M20-70L40-70 40-50z"/></g></g></svg>
    """.utf8).write(to: assets.appendingPathComponent("box.svg"))
    let name = CustomSymbol.prefix + BundledName.join("flavors/box", Bundle(path: folder.path)), font = ResolvedFont(size: 20)
    let (symbol, times) = try #require(CustomSymbol.variant(SymbolRequest(name: name, font: font, scale: 2)))
    #expect(symbol.parts.map(\.level) == [1, 0] && symbol.width == 120 && symbol.ink == CGRect(x: 10, y: -80, width: 100, height: 100) && times == 0.2)
    let metrics = try #require(CustomSymbol.metrics(SymbolRequest(name: name, font: font, scale: 2), scale: 5))
    #expect(metrics.size == CGSize(width: 24, height: 22.4) && abs(metrics.baseline - 5.2) < 0.01)
    let h = phone(Image("flavors/box", bundle: Bundle(path: folder.path)))
    #expect(h.labels == ["flavors/box"])
    #expect(phone(Image("flavors/box", bundle: Bundle(path: folder.path), label: Text("A box"))).labels == ["A box"])
}

@MainActor @Test func symbolsCanShareOneDrawing() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("shared-\(UUID().uuidString)"), assets = folder.appendingPathComponent("Assets.simassets")
    try FileManager.default.createDirectory(at: assets, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    try Data(#"{"version": 1, "symbols": {"bull": {"renditions": [{"file": "bull.svg"}]}}}"#.utf8).write(to: assets.appendingPathComponent("index.json"))
    try Data("""
    <svg><defs><g id="art" fill="#000"><g><path d="M0 0h10v-10H0Z"/></g></g></defs><g id="Symbols"><g id="Regular-M" transform="matrix(1 0 0 1 100 500)">
      <use xlink:href="#art" x="5" transform="matrix(2 0 0 2 0 0)"/></g></g></svg>
    """.utf8).write(to: assets.appendingPathComponent("bull.svg"))
    let name = CustomSymbol.prefix + BundledName.join("bull", Bundle(path: folder.path))
    let (symbol, _) = try #require(CustomSymbol.variant(SymbolRequest(name: name, font: ResolvedFont(size: 20), scale: 2)))
    #expect(symbol.parts.count == 1 && symbol.ink == CGRect(x: 0, y: -20, width: 20, height: 20) && symbol.width == 20)
}

@MainActor @Test func assetCatalogsSayWhichImagesAreTemplates() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("templates-\(UUID().uuidString)"), assets = folder.appendingPathComponent("Assets.simassets")
    try FileManager.default.createDirectory(at: assets, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    try Data(#"{"version": 1, "images": {"logo": {"rendering": "template", "renditions": []}, "photo": {"renditions": []}, "badge": {"rendering": "original", "renditions": []}}}"#.utf8)
        .write(to: assets.appendingPathComponent("index.json"))
    let bundle = Bundle(path: folder.path)
    func isTinted(_ image: Image) -> Bool {
        func look(_ n: RenderNode) -> Bool { if case .image(_, let d) = n.content { d.tint != nil } else { n.children.contains(where: look) } }
        return look(phone(image.resizable().frame(width: 40, height: 40).foregroundStyle(.red)).render())
    }
    #expect(isTinted(Image("logo", bundle: bundle)))
    #expect(!isTinted(Image("logo", bundle: bundle).renderingMode(.original)))
    #expect(!isTinted(Image("photo", bundle: bundle)) && !isTinted(Image("badge", bundle: bundle)))
    #expect(isTinted(Image("photo", bundle: bundle).renderingMode(.template)))
}

@MainActor @Suite struct SampleAppTests {
    @Test func proxiesKnowTheScrollViewAroundThem() {
        var seen: CGRect?, named: CGRect?, none: CGRect? = .zero
        let h = host(200, 300, ScrollView {
            Color.red.frame(height: 50)
            GeometryReader { space in
                let _ = (seen, none, named) = (space.bounds(of: .scrollView), space.bounds(of: .named("other")), space.bounds(of: .named("page")))
                Color.blue
            }
            .frame(height: 100)
        }.coordinateSpace(.named("page")))
        _ = h.render()
        #expect(seen?.size == CGSize(width: 200, height: 300) && (seen?.minY ?? 0) < -49 && named?.size == seen?.size && none == nil)
    }
    @Test func scenePaddingAndSmallStyles() {
        let h = host(200, 100, Rectangle().fill(Gradient(colors: [.red, .blue])).clipShape(.containerRelative).accessibilityElement().accessibilityLabel("bar").frame(height: 20).scenePadding(.horizontal))
        #expect(h.element(label: "bar")?.frame == [16, 40, 168, 20])
    }
    @Test func transitionsOfEitherKindCombine() {
        let old: AnyTransition = .scale(scale: 0.5, anchor: .top).combined(with: .opacity)
        #expect(AnyTransition(.scale(0.5, anchor: .top).combined(with: .opacity)).value == old.value)
        #expect(AnyTransition(AsymmetricTransition(insertion: .move(edge: .top), removal: .opacity)).value == AnyTransition.asymmetric(insertion: .move(edge: .top), removal: .opacity).value)
        // Every form that apps write has one meaning.
        _ = VStack {
            Text("a").transition(.opacity); Text("b").transition(.scale(0.5).combined(with: .opacity)); Text("c").transition(.move(edge: .top).combined(with: .opacity))
            Text("d").transition(.blurReplace); Text("e").transition(.scale); Text("f").transition(.asymmetric(insertion: .push(from: .top), removal: .slide)); Text("g").transition(.opacity.animation(.easeIn))
            Text("h").transition(.scale(scale: 0.5).combined(with: .opacity).animation(.default)); Text("i").transition(.blurReplace(.upUp)); Text("j").transition(.identity)
        }
    }
    @Test func stacksTakeNoTouchesOutsideOfThemselves() {
        struct Page: View {
            let isInStack: Bool
            @State private var count = 0
            var body: some View {
                ZStack(alignment: .leading) {
                    Button("Tapped \(count)") { count += 1 }.frame(width: 300, height: 60)
                    let page = Text("Page").frame(maxWidth: .infinity, maxHeight: .infinity).background { Color.gray.frame(width: 1458, height: 1458).ignoresSafeArea() }
                    if isInStack { NavigationStack { page }.mask { Rectangle().ignoresSafeArea() }.offset(x: 330) } else { page.offset(x: 330) }
                }
            }
        }
        for isInStack in [true, false] {
            let h = phone(Page(isInStack: isInStack))
            _ = h.tap(at: CGPoint(x: 150, y: 451))
            #expect(h.labels.contains(isInStack ? "Tapped 1" : "Tapped 0"))
        }
    }
    @Test func aColumnWiderThanTheScreenIsMadeToFit() {
        func frame(_ item: GridItem) -> [Double]? { host(200, 100, LazyVGrid(columns: [item]) { Color.red.frame(height: 20).accessibilityElement().accessibilityLabel("cell") }).element(label: "cell")?.frame }
        #expect(frame(.init(.adaptive(minimum: 400)))?[2] == 200 && frame(.init(.adaptive(minimum: 90)))?[2] == 96)
    }
    @Test func backgroundsTakeTheShapeOfTheContainer() {
        func all(_ node: RenderNode) -> [RenderNode] { [node] + node.children.flatMap(all) }
        func shapes(_ view: some View) -> [Path] { all(host(100, 100, view).render()).compactMap { if case .shape(let path, _, _) = $0.content { path } else { nil } } }
        let box = Color.clear.frame(width: 60, height: 40)
        #expect(shapes(box.background(.red).containerShape(.rect(cornerRadius: 10))) == shapes(box.background(.red, in: .rect(cornerRadius: 10))))
        #expect(shapes(box.background(.red)) == shapes(box.background(.red, in: .rect)))
    }
    @Test func aTallPageLeavesTheTitleBarInPlace() {
        struct Page: View { let height: CGFloat; var body: some View { NavigationStack { Color.blue.frame(height: height).navigationTitle("Tall").navigationBarTitleDisplayMode(.inline) } } }
        #expect(phone(Page(height: 900)).frame(label: "Tall") == phone(Page(height: 100)).frame(label: "Tall"))
    }
    @Test func containerFramesInRowsSettle() {
        let host = phone(NavigationStack { List { Button("Wide") {}.containerRelativeFrame(.horizontal) } })
        for i in 1...4 { host.advance(to: Double(i)) }
        #expect(host.unsettledUpdates == 0 && !host.isAdvancing)
    }
    @Test func controlsStackedInARowDoNotOverlap() {
        let host = phone(List { VStack(spacing: 0) { Toggle("First", isOn: .constant(true)); Toggle("Second", isOn: .constant(true)) } })
        #expect(host.control(label: "Second")!.frame[1] >= host.control(label: "First")!.frame[1] + 31)
    }
    /// Cards in a scroll view put a shape behind their content, and equal buttons use fixedSize.
    @Test func whatFillsAStackFillsItWithoutAnOffer() {
        func fill(_ name: String) -> some View { Color.red.accessibilityElement().accessibilityLabel(name) }
        let host = phone(ScrollView {
            VStack {
                ZStack { fill("card"); Color.blue.frame(width: 60, height: 40) }
                ZStack { fill("tall"); Color.blue.frame(width: 60, height: 90) }
                HStack { fill("side").frame(width: 5); Color.blue.frame(width: 60, height: 40) }
                VStack { fill("line").frame(height: 5); Color.blue.frame(width: 70, height: 40) }.fixedSize()
                ZStack { fill("whole"); Color.blue.frame(width: 60, height: 40) }.fixedSize()
            }
        })
        let sizes = ["card", "tall", "side", "line", "whole"].map { Array(host.frame(label: $0)![2...]) }
        #expect(sizes == [[402, 40], [402, 90], [5, 40], [70, 5], [60, 40]])
    }
    @Test func aMenuRowTakesATitleAnIconAndATextBelow() {
        let host = phone(Text("Hold").contextMenu {
            Button {} label: { Text("Keep"); Image(systemName: "bookmark") }
            Button {} label: { Text("Send"); Text("To a friend") }
            Button("Last") {}
        }, ios: 18)
        let hold = host.frame(label: "Hold")!
        _ = host.longPress(at: CGPoint(x: hold[0] + 5, y: hold[1] + 5))
        #expect(host.labels == ["Keep", "Send, To a friend", "Last"])
        let keep = host.frame(label: "Keep")!, send = host.frame(label: "Send, To a friend")!
        #expect(send[1] - keep[1] < 50 && send[3] > keep[3])
    }
    /// A model that a row's closure makes for the page behind it would otherwise start over whenever a sheet opens.
    @Test func aNewEnvironmentDoesNotMakeTheRowsAgain() {
        final class Count { var rows = 0 }
        struct Row: View { @Environment(\.colorScheme) var scheme; let name: String; var body: some View { Text(name + (scheme == .dark ? " dark" : " light")) } }
        struct Opener: View { @State var isOpen = false; var body: some View { Button("Page") { isOpen = true }.sheet(isPresented: $isOpen) { VStack { Text("Inside"); Button("Close") { isOpen = false } } } } }
        for isList in [true, false] {
            let count = Count()
            struct Page: View {
                let count: Count, isList: Bool
                @State var more = false
                var rows: some View { ForEach(more ? 0..<3 : 0..<2) { i in let _ = count.rows += 1; Row(name: "Row \(i)") } }
                var body: some View { VStack { Opener(); Button("More") { more = true }; if isList { List { rows } } else { rows } } }
            }
            let host = phone(Page(count: count, isList: isList))
            _ = host.labels
            let before = count.rows
            host.updateEnvironment { $0.colorScheme = .dark }
            #expect(host.labels.contains("Row 0 dark") && host.labels.contains("Row 1 dark") && count.rows == before)
            host.tap(host.control(label: "Page"))
            #expect(host.labels.contains("Inside") && count.rows == before)
            host.tap(host.control(label: "Close"))
            host.tap(host.control(label: "More"))
            #expect(host.labels.contains("Row 2 dark") && count.rows > before)
        }
    }
    @Test func textsTakeAFormatter() {
        let days = DateFormatter(); days.dateFormat = "yyyy-MM-dd"; days.timeZone = TimeZone(identifier: "UTC")
        let percent = NumberFormatter(); percent.numberStyle = .percent; percent.locale = Locale(identifier: "en_US")
        let host = phone(VStack { Text(Date(timeIntervalSince1970: 0), formatter: days); Text(NSNumber(value: 0.5), formatter: percent) })
        #expect(host.frame(label: "1970-01-01") != nil && host.frame(label: "50%") != nil)
    }
}
