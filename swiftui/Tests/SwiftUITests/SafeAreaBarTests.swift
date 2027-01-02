import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

@MainActor @Suite struct SafeAreaBarTests {
    private func page(isBar: Bool) -> some View {
        let rows = ScrollView { VStack(spacing: 0) { ForEach(0..<40) { Text("row \($0)").frame(height: 50) } } }
        return Group {
            if isBar { rows.safeAreaBar(edge: .bottom) { Button("Go") {}.frame(maxWidth: .infinity, minHeight: 60) } } else { rows.safeAreaInset(edge: .bottom) { Button("Go") {}.frame(maxWidth: .infinity, minHeight: 60) } }
        }
    }
    private func all(_ node: RenderNode) -> [RenderNode] { [node] + node.children.flatMap(all) }
    @Test func contentGoesOnUnderTheBar() throws {
        for (isBar, end) in [(true, 780.0), (false, 772.0)] {
            let h = phone(page(isBar: isBar).environment(\.systemVersion, 27))
            let nodes = all(h.render())
            // The scroll view reaches the end of the screen, and fades only under a bar.
            #expect(nodes.contains { $0.interaction?.onScroll != nil && abs($0.frame.height - 874) < 1 })
            #expect(nodes.contains { if case .shape(_, .material, _) = $0.content { true } else { false } } == isBar)
            #expect(all(phone(page(isBar: isBar).scrollEdgeEffectStyle(.soft, for: .bottom).environment(\.systemVersion, 27)).render()).contains { $0.softEdge != nil } == isBar)
            #expect(h.accessibilityElements().description.components(separatedBy: "row 14").count == 2)
            _ = h.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: -5000))
            let last = try #require(h.element(label: "row 39"))
            // The text is in the middle of its row.
            #expect(abs(last.frame[1] + last.frame[3] / 2 + 25 - end) < 1)
            #expect(all(phone(page(isBar: isBar)).render()).allSatisfy { $0.blurRadius == 0 })
        }
    }
    /// As in an app with a small player above its tab bar: the rows go on under both, so the tab bar needs its background.
    @Test func tabBarUnderAnInset() {
        func hasBackground(_ h: ViewHost) -> Bool { all(h.render()).contains { if case .shape(_, .material, _) = $0.content { true } else { false } } }
        for inset in [nil, 0, 16] as [CGFloat?] {
            let rows = List(0..<40) { Text("row \($0)") }
            let h = phone(TabView {
                NavigationSplitView { if let inset { rows.safeAreaInset(edge: .bottom) { Spacer().frame(height: inset) } } else { rows } } detail: { Text("Detail") }
                    .tabItem { Label("Rows", systemImage: "star") }
            })
            #expect(hasBackground(h), "\(inset ?? -1)")
            _ = h.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: -5000))
            #expect(!hasBackground(h), "\(inset ?? -1) at its end")
        }
    }
    /// Measured on iOS 18.0 and 27.2 with a view of 130 points.
    @Test func fixedHeightsMoveUpToTheEdge() throws {
        let box = Color.red.frame(height: 130).accessibilityElement().accessibilityLabel("Box").ignoresSafeArea(.container, edges: .top)
        let rows = ScrollView { Color.green.frame(height: 2000) }
        for page in [AnyView(rows.ignoresSafeArea(.container, edges: .top).overlay(alignment: .top) { box }), AnyView(rows.overlay(alignment: .top) { box }), AnyView(VStack(spacing: 0) { box; Text("Below").frame(maxHeight: .infinity, alignment: .top) })] {
            let h = phone(page), frame = try #require(h.element(label: "Box")).frame
            #expect(frame[1] == 0 && frame[3] == 130)
            // Its room stays where it was.
            if let below = h.element(label: "Below") { #expect(below.frame[1] == 192) }
        }
    }
    /// The usual way to color the bar of a NavigationView: a color as high as the safe area, moved up under the bar. Bars often end
    /// at a third of a point, and such heights don't add up exactly.
    @Test func colorsBehindBars() throws {
        for height in [44, 90, 90 + 1 / 3.0, 90 + 2 / 3.0, 96.1, 101.7] as [CGFloat] {
            let color = GeometryReader { g in
                Color.red.frame(height: g.safeAreaInsets.top).accessibilityElement().accessibilityLabel("Box").edgesIgnoringSafeArea(.top)
            }
            for page in [AnyView(color), AnyView(color.edgesIgnoringSafeArea(.bottom)), AnyView(ZStack { Color.green; VStack { color } })] {
                let h = phone(page.safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: height) })
                let frame = try #require(h.element(label: "Box")).frame
                #expect(abs(frame[1]) < 0.01 && abs(frame[3] - 62 - height) < 0.01, "\(height): \(frame)")
            }
        }
    }
    /// Measured on iOS 27.2: a page that starts under the bar gets the tint without scrolling. On 18.0 it doesn't.
    @Test func barsOverPagesThatStartUnderThem() {
        func isTinted(_ ignores: Bool, ios: Int) -> Bool {
            let rows = ScrollView { Color.green.frame(height: 2000) }
            let h = phone(NavigationStack { Group { if ignores { rows.ignoresSafeArea(.container, edges: .top) } else { rows } }.navigationTitle("T").navigationBarTitleDisplayMode(.inline) }, ios: ios)
            return all(h.render()).contains { if case .shape(_, .material, _) = $0.content { $0.frame.height < 200 } else { false } }
        }
        #expect(isTinted(true, ios: 27) && !isTinted(false, ios: 27) && !isTinted(true, ios: 18))
    }
    @Test func touchesReachWhatFades() {
        var row = RenderNode(id: 1, frame: CGRect(x: 0, y: 100, width: 300, height: 300))
        row.contentShape = Path(CGRect(x: 0, y: 0, width: 300, height: 300))
        row.interaction = Interaction()
        var whole = RenderNode(id: 2, frame: CGRect(x: 0, y: 0, width: 300, height: 800))
        whole.children = EdgeFade.apply([row], in: whole.frame, top: .init(length: 148), bottom: nil, id: 3)
        #expect(whole.children.count == 2)
        #expect([130, 300, 500].map { whole.hitTest(CGPoint(x: 50, y: $0))?.count ?? 0 } == [1, 1, 0])  // the first is in the fade
    }
    /// Measured on iOS 27.2: an empty bar of 164 points leaves the fade 120 long, and capsules 143 points up push it about 53 further in.
    @Test func contentsOfABarPushTheFade() throws {
        func begins(_ bar: some View) throws -> CGFloat {
            let page = ScrollView { VStack(spacing: 0) { ForEach(0..<40) { Text("row \($0)").frame(height: 50) } } }.safeAreaBar(edge: .bottom) { bar }
            return 874 - (try #require(all(phone(page.scrollEdgeEffectStyle(.soft, for: .bottom).environment(\.systemVersion, 27)).render()).compactMap(\.softEdge).first)).area.minY
        }
        #expect(try begins(Color.clear.frame(width: 60, height: 130).border(Color.red)) == 120)
        #expect(try begins(Color.clear.frame(width: 60, height: 20)) == 94)
        // A label in an overlay that reaches out of the bar doesn't count.
        #expect(try begins(Color.clear.frame(width: 60, height: 130).overlay(alignment: .top) { Capsule().frame(width: 40, height: 30).offset(y: -20) }) == 120)
        #expect(try abs(begins(VStack(spacing: 12) { Capsule().frame(width: 80, height: 38); Capsule().frame(height: 50) }.padding(.bottom, 8)) - 172) <= 1)
    }
    @Test func fadesOfScrollViewsInsideAPage() throws {
        // Between two boxes neither the status bar nor the rest of the screen counts.
        let rows = ScrollView { VStack(spacing: 0) { ForEach(0..<40) { Text("row \($0)").frame(height: 50) } } }
        func edges(_ view: some View) -> [SoftEdge] { all(phone(view.scrollEdgeEffectStyle(.soft, for: .all).environment(\.systemVersion, 27)).render()).compactMap(\.softEdge) }
        let button = Capsule().frame(height: 50)
        let low = edges(VStack(spacing: 0) { rows.safeAreaBar(edge: .bottom) { button }; Color.red.frame(height: 400) })
        #expect(low.map(\.area.height) == [90])
        let high = edges(VStack(spacing: 0) { Color.red.frame(height: 200); rows.safeAreaBar(edge: .top) { Color.clear.frame(height: 130) } })
        #expect(high.map(\.area.height) == [120])
        // A bar inside a bar: the status bar still takes 62 points, and the fade is at its full length.
        #expect(edges(rows.safeAreaBar(edge: .top) { Color.clear.frame(height: 80) }.safeAreaBar(edge: .top) { Color.clear.frame(height: 80) }).map(\.area.height) == [182])
    }
    @Test func onlyRectanglesClipAsRectangles() {
        let box = CGRect(x: 0, y: 0, width: 100, height: 100)
        #expect(Path(box).plainRect == box)
        #expect(Path(roundedRect: box, cornerRadius: 0.001).plainRect != nil)
        #expect(Path(roundedRect: box, cornerRadius: 5).plainRect == nil && Path(ellipseIn: box).plainRect == nil)
        var bowed = Path()
        bowed.move(to: .zero)
        bowed.addLine(to: CGPoint(x: 100, y: 0))
        bowed.addQuadCurve(to: CGPoint(x: 0, y: 100), control: CGPoint(x: 100, y: 100))
        bowed.closeSubpath()
        #expect(bowed.plainRect == nil)
    }
    @Test func disabledPlainButtonsFade() {
        let nodes = all(phone(VStack { Button("A") {}.buttonStyle(.plain).disabled(true) }).render())
        #expect(nodes.contains { $0.opacity == 0.5 })
    }
    @Test func menuStylesAndImageRenderers() {
        struct Boxed: MenuStyle { func makeBody(configuration: Configuration) -> some View { HStack { Text("before"); Menu(configuration) } } }
        struct V: View {
            @StateObject private var renderer = ImageRenderer(content: Text("x"))
            var body: some View {
                VStack {
                    Text("scale \(Int(renderer.scale))").onTapGesture { renderer.scale = 3 }
                    Menu("Open") { Button("Item") {} }.menuStyle(Boxed())
                    Menu("Plain") { Button("Item") {} }.menuStyle(.button).buttonStyle(.borderless)
                }
            }
        }
        let h = phone(V())
        h.element(label: "scale 1").map { _ = h.tap($0) }
        #expect(h.labels.contains("scale 3") && h.labels.contains("before") && h.labels.contains("Plain"))
        h.element(label: "Open").map { _ = h.tap($0) }
        #expect(h.labels.contains("Item"))
    }
    @Test func aUIKitViewIsToldHowFarBarsVeilIt() {
        let plain = Color.clear._tellingCoveredEdges().ignoresSafeArea()
        func veiled(_ v: some View) -> VeiledEdges? { all(phone(v.environment(\.systemVersion, 27)).render()).compactMap(\.veiledEdges).first }
        let bar = Color.red.frame(height: 60)
        #expect(veiled(plain) == nil && veiled(plain.safeAreaInset(edge: .bottom) { bar }) == nil)
        let bottom = veiled(plain.safeAreaBar(edge: .bottom) { bar }), top = veiled(plain.safeAreaBar(edge: .top) { bar })
        #expect(bottom?.top == 0 && bottom?.bottom == 94 && top?.bottom == 0 && (top?.top ?? 0) > 110 && top?.ownTop == 60 && bottom?.ownTop == 0)
        #expect(veiled(plain.safeAreaBar(edge: .bottom) { bar }.scrollEdgeEffectHidden(for: .bottom)) == nil)
    }
    @Test func barsKeepClearOfTheStatusBarInsideIgnoresSafeArea() {
        struct Page: View { var body: some View { NavigationStack { List { Text("Row") }.navigationTitle("Title") } } }
        struct Tabs: View { var body: some View { TabView { Page().tabItem { Text("One") } } } }
        for ios in [18, 27] {
            for (plain, ignoring) in [(phone(Page(), ios: ios), phone(Page().ignoresSafeArea(), ios: ios)), (phone(Tabs(), ios: ios), phone(Tabs().edgesIgnoringSafeArea(.all), ios: ios))] {
                for label in ["Title", "Row"] { #expect(plain.frame(label: label) == ignoring.frame(label: label)) }
                #expect(plain.frame(label: "One") == ignoring.frame(label: "One"))
            }
        }
    }
    /// Seen on iOS 27.2: a page whose optional button was an `EmptyView`, with a background behind the button, was blank under its title.
    @Test func anEmptyBarWithABackgroundCoversThePage() throws {
        struct Foot<Content: View>: View { let content: Content; var body: some View { content } }
        struct Padded: ViewModifier { func body(content: Content) -> some View { content.padding(.horizontal, 14).font(.body) } }
        let back = Color.red.accessibilityElement().accessibilityLabel("Back")
        func frame(_ bar: some View, edge: VerticalEdge = .bottom, spacing: CGFloat = 0) -> [Double]? {
            phone(ScrollView { Text("Page") }.safeAreaInset(edge: edge, spacing: spacing) { bar }).element(label: "Back")?.frame
        }
        // All between the status bar and the end of the safe area
        let all = [0.0, 62, 402, 778]
        #expect(frame(EmptyView().padding(.top, 18).frame(maxWidth: .infinity).background(back)) == all)
        #expect(frame(EmptyView().background(back), edge: .top, spacing: 8) == [0, 62, 402, 770])
        #expect(frame(Foot(content: EmptyView()).modifier(Padded()).background(back), spacing: 8) == [0, 70, 402, 770])
        #expect(frame(back) == all)
        // Anything else is as high as it is, and no view at all is no bar.
        #expect(frame(Text("Go").frame(maxWidth: .infinity, minHeight: 60).background(back)) == [0, 780, 402, 60])
        #expect(frame(VStack { EmptyView().background(back); Text("Go") }) == nil)
        #expect(frame(HStack { EmptyView().frame(height: 20).background(back) }) == nil)
        #expect(frame(Text("Go").background { EmptyView().background(back) }) == nil)
        #expect(frame(Group { if false { Text("Go") } }.background(back)) == nil)
    }
}
