import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

/// What was measured on Apple's simulator with test-apps/29-used-swiftui.
@MainActor private final class Log { var events: [String] = [] }
private final class Model: ObservableObject { @Published var count = 0 }
private struct Names: PreferenceKey {
    static let defaultValue: [String] = []
    static func reduce(value: inout [String], nextValue: () -> [String]) { value += nextValue() }
}
private struct ChangesPage: View {
    let log: Log
    @StateObject private var model = Model()
    var body: some View {
        Button("Count") { model.count += 1; log.events.append("action ends") }
            .preference(key: Names.self, value: ["a"])
            .onPreferenceChange(Names.self) { log.events.append("names \($0)") }
            .onReceive(model.$count) { log.events.append("received \($0), model has \(model.count)") }
            .onChange(of: model.count, initial: true) { old, new in log.events.append("count \(old) to \(new)") }
    }
}
private struct SchemePage: View {
    @Environment(\.colorScheme) private var scheme
    let name: String
    var body: some View { Text("\(name) \(scheme)") }
}
@MainActor @Suite struct UsedFeaturesTests {
    @Test func whatIsReceivedWaitsForTheAction() {
        let log = Log(), h = phone(ChangesPage(log: log))
        _ = h.render()
        #expect(log.events == ["names [\"a\"]", "received 0, model has 0", "count 0 to 0"])
        log.events = []
        h.element(label: "Count").map { _ = h.tap($0) }
        #expect(log.events == ["action ends", "received 1, model has 1", "count 0 to 1"])
    }
    @Test func gesturesNextToOthersComeFirst() {
        let log = Log(), h = phone(Button("Tap") { log.events.append("button") }.simultaneousGesture(TapGesture().onEnded { log.events.append("gesture") }))
        h.element(label: "Tap").map { _ = h.tap($0) }
        #expect(log.events == ["gesture", "button"])
    }
    @Test(arguments: [false, true]) func dragsInScrollViews(usesGlass: Bool) {
        let log = Log()
        let h = phone(ScrollView { Color.red.frame(height: 3000).simultaneousGesture(DragGesture().onEnded { log.events.append("\(Int($0.translation.height))") }) }
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, new in log.events.append("scrolled") }, ios: usesGlass ? 27 : 18)
        _ = h.render()
        log.events = []
        h.touchBegan(at: CGPoint(x: 200, y: 500), time: 1)
        for i in 1...10 { h.touchMoved(at: CGPoint(x: 200, y: 500 - 12 * CGFloat(i)), time: 1 + 0.02 * Double(i)) }
        h.touchEnded(at: CGPoint(x: 200, y: 380), time: 1.4)
        if usesGlass { #expect(log.events == ["-120"]) } else { #expect(log.events.filter { $0 != "scrolled" } == ["-12"] && log.events.count > 5) }
    }
    @Test func marginsAreInsets() throws {
        var found: ScrollGeometry?
        let h = phone(ScrollView { Color.red.frame(height: 3000) }.contentMargins(.vertical, 12).onScrollGeometryChange(for: ScrollGeometry.self) { $0 } action: { _, new in found = new })
        _ = h.render()
        let g = try #require(found)
        #expect(g.contentSize.height == 3000 && g.contentInsets.top == h.safeAreaInsets.top + 12 && g.contentOffset.y == -g.contentInsets.top)
        #expect(g.containerSize.height == h.size.height - g.contentInsets.top - g.contentInsets.bottom && g.visibleRect.height == h.size.height)
    }
    @Test func aDarkSheetLeavesThePageLight() {
        let h = phone(SchemePage(name: "page").sheet(isPresented: .constant(true)) { SchemePage(name: "sheet").preferredColorScheme(.dark) })
        _ = h.render()
        let labels = String(describing: h.accessibilityElements())
        #expect(labels.contains("sheet dark") && !labels.contains("page dark"))
    }
    @Test func scrollingToARowTakesTheTitleAway() throws {
        struct Page: View {
            var body: some View {
                NavigationStack { ScrollViewReader { proxy in
                    List { ForEach(0..<60) { Text("Row \($0)") } }.navigationTitle("Rows").safeAreaInset(edge: .bottom) { Button("Go") { proxy.scrollTo(30, anchor: .top) } }
                } }
            }
        }
        let h = phone(Page())
        _ = h.render()
        h.element(label: "Go").map { _ = h.tap($0) }
        for _ in 0..<3 { _ = h.render() }
        let row = try #require(h.element(label: "Row 30")), bar = h.safeAreaInsets.top + 44 - 16 / 3
        #expect(row.frame[1] < bar + 20, "\(row.frame) \(bar)")
        #expect(row.frame[1] >= bar - 1)
    }
    @Test func aRowComesBeforeTheSectionWithItsID() throws {
        let h = phone(ScrollViewReader { proxy in
            List { ForEach(0..<4) { s in Section("Section \(s)") { ForEach(0..<10) { Text("Row \(s * 10 + $0)").id(s * 10 + $0) } } } }.safeAreaInset(edge: .bottom) { Button("Go") { proxy.scrollTo(1, anchor: .top) } }
        })
        _ = h.render()
        h.element(label: "Go").map { _ = h.tap($0) }
        for _ in 0..<3 { _ = h.render() }
        #expect(h.element(label: "Row 0") == nil || h.element(label: "Row 0")!.frame[1] < 62)
        #expect(try #require(h.element(label: "Row 1")).frame[1] < 90)
    }
    @Test(arguments: [false, true]) func aDarkSheetIsRaised(isPageDark: Bool) throws {
        let page = Color.white.sheet(isPresented: .constant(true)) { Text("sheet").presentationDetents([.medium]).preferredColorScheme(isPageDark ? nil : .dark) }
        let h = isPageDark ? phone(page.preferredColorScheme(.dark)) : phone(page)
        var fills: [Double] = []
        func walk(_ node: RenderNode) {
            if case .shape(_, .color(let c), _) = node.content, node.frame.width > 380, c.opacity > 0.9 { fills.append(Double(c.red) * 255) }
            node.children.forEach(walk)
        }
        for _ in 0..<2 { fills = []; walk(h.render()) }
        #expect(fills.contains { abs($0 - 28) < 0.5 })
    }
    @Test(arguments: [18, 27]) func aPageOfAStackCoversTheWholeScreen(ios: Int) {
        var fills: [CGRect] = []
        func walk(_ node: RenderNode, _ y: CGFloat) {
            let y = y + node.frame.minY
            if case .shape(_, .color(let c), _) = node.content, node.opacity > 0.9, c.opacity > 0.9, c.red > 0.9, c.blue > 0.9 { fills.append(CGRect(x: 0, y: y, width: node.frame.width, height: node.frame.height)) }
            node.children.forEach { walk($0, y) }
        }
        walk(phone(ZStack { Color.red.ignoresSafeArea(); NavigationStack { Text("page") } }, ios: ios).render(), 0)
        #expect(fills.contains { $0.minY == 0 && $0.height > 850 })
    }
    /// Apple's pictures: page list-behind of test app 30.
    @Test(arguments: [18, 27]) func aPlainListShowsWhatIsBehindIt(ios: Int) {
        func heights<S: ListStyle>(_ style: S) -> [CGFloat] {
            var found: [CGFloat] = []
            func walk(_ node: RenderNode) {
                if case .shape(_, .color(let c), _) = node.content, node.frame.width > 300, c.opacity > 0.9, c.blue > 0.9 { found.append(node.frame.height) }
                node.children.forEach(walk)
            }
            walk(phone(ZStack { Color.orange; List { Text("row") }.listStyle(style).frame(height: 300) }, ios: ios).render())
            return found
        }
        #expect(heights(.plain).contains { $0 > 40 } && !heights(.plain).contains { $0 > 60 && $0 < 400 })
        #expect(heights(.insetGrouped).contains { $0 >= 300 && $0 < 400 })
    }
    @Test func aDarkHalfSheetStaysGlass() throws {
        struct Page: View {
            @State private var isOpen = false
            var body: some View {
                Button("Open") { isOpen = true }.sheet(isPresented: $isOpen) { Text("sheet").presentationDetents([.medium]).preferredColorScheme(.dark) }
            }
        }
        let h = phone(Page(), ios: 27), player = Player(h)
        h.element(label: "Open").map { _ = h.tap($0) }
        for time in stride(from: 1.0, to: 5, by: 0.25) { h.advance(to: time); player.commit(at: time) }
        var fills = 0, glass = 0
        func walk(_ node: RenderNode) {
            if case .shape(_, .color(let c), _) = node.content, node.frame.width > 400, c.opacity > 0.9, abs(c.red - 28 / 255) < 0.01 { fills += 1 }
            if case .glass = node.content { glass += 1 }
            node.children.forEach(walk)
        }
        walk(player.animator.frame(at: 6))
        #expect(fills == 0 && glass == 1)
    }
    @Test func linesBelongToBothRows() {
        func lines(_ h: ViewHost) -> Int { String(describing: h.render()).components(separatedBy: "red: 1.0, green: 0.0, blue: 0.0").count - 1 }
        let red = Color(red: 1, green: 0, blue: 0)
        #expect(lines(phone(List { Text("a"); Text("b").listRowSeparatorTint(red); Text("c") })) == 2)
        #expect(lines(phone(List { Text("a"); Text("b").listRowSeparatorTint(red, edges: .top); Text("c") })) == 1)
        #expect(lines(phone(List { Text("a").listRowSeparatorTint(red); Text("b").listRowSeparator(.hidden, edges: .top) })) == 0)
    }
    @Test func sectionsShareTheirSpacing() {
        for (ios, gap) in [(18, 12.0), (27, 6 + 17 + 2.0 / 3)] {
            let h = phone(List { Section { Text("a") }.listSectionSpacing(.compact); Section { Text("b") } }, ios: ios)
            _ = h.render()
            guard let a = h.element(label: "a"), let b = h.element(label: "b") else { Issue.record("no rows"); return }
            #expect(abs(b.frame[1] - a.frame[1] - (ios == 27 ? 52 : 44) - gap) < 0.5)
        }
    }
    @Test func linesOfButtonLabelsAreCentered() throws {
        struct Own: ButtonStyle { func makeBody(configuration: Configuration) -> some View { configuration.label } }
        final class Seen { var sides: [String: TextAlignment] = [:] }
        struct Probe: View {
            let name: String, seen: Seen
            @Environment(\.multilineTextAlignment) private var side
            var body: some View { let _ = seen.sides[name] = side; Text(name) }
        }
        let seen = Seen()
        let h = phone(VStack {
            Button {} label: { Probe(name: "automatic", seen: seen) }.multilineTextAlignment(.trailing)
            Button {} label: { Probe(name: "plain", seen: seen) }.buttonStyle(.plain)
            Button {} label: { Probe(name: "bordered", seen: seen) }.buttonStyle(.bordered)
            Button {} label: { Probe(name: "own", seen: seen) }.buttonStyle(Own())
            Menu { Text("one") } label: { Probe(name: "menu", seen: seen) }
            List {
                Button {} label: { Probe(name: "row", seen: seen) }
                Button {} label: { Probe(name: "bordered row", seen: seen) }.buttonStyle(.bordered)
            }
        }, ios: 18)
        h.update()
        #expect(seen.sides == ["automatic": .center, "plain": .leading, "bordered": .center, "own": .leading, "menu": .center, "row": .leading, "bordered row": .center])
    }
    @Test func aSlowDragDoesNotCoast() throws {
        /// How far the rows come up by themselves after a drag over 120 points.
        func coasted(seconds: Double) throws -> CGFloat {
            let h = phone(ScrollView { VStack(spacing: 0) { ForEach(0..<60) { Text("row \($0)").frame(height: 50) } } }, ios: 18)
            h.update()
            h.touchBegan(at: CGPoint(x: 200, y: 500), time: 1)
            for i in 1...20 { h.touchMoved(at: CGPoint(x: 200, y: 500 - 6 * CGFloat(i)), time: 1 + seconds * Double(i) / 20) }
            let before = try #require(h.element(label: "row 12")).frame[1]
            h.touchEnded(at: CGPoint(x: 200, y: 380), time: 1 + seconds)
            for i in 1...300 { h.advance(to: 1 + seconds + Double(i) / 60) }
            return before - (try #require(h.element(label: "row 12")).frame[1])
        }
        #expect(try coasted(seconds: 1) == 0)
        #expect(try coasted(seconds: 0.4) > 100)
    }
}
