@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

/// What Apple documents about controls, texts and callbacks that many open source apps use.
@MainActor @Suite struct DocumentedValuesTests {
    final class Log { var lines: [String] = [] }
    private func tap(_ h: ViewHost, _ label: String) { _ = h.tap(h.element(label: label)); _ = h.render() }

    @Test func ownStylesHearAboutPresses() {
        struct Style: ButtonStyle { let log: Log; func makeBody(configuration c: Configuration) -> some View { c.label.onChange(of: c.isPressed) { log.lines.append("\($1)") } } }
        let log = Log(), h = phone(Button("go") { log.lines.append("run") }.buttonStyle(Style(log: log))); _ = h.render()
        let f = h.element(label: "go")!.frame, p = CGPoint(x: f[0] + f[2] / 2, y: f[1] + f[3] / 2)
        h.touchBegan(at: p, time: 0); h.advance(to: 0.2); h.touchEnded(at: p, time: 0.3); h.advance(to: 1)
        #expect(Set(log.lines) == ["true", "run", "false"] && log.lines.first == "true", "\(log.lines)")
    }
    @Test func primitiveStylesDecideWhenToRun() {
        struct Style: PrimitiveButtonStyle { func makeBody(configuration c: Configuration) -> some View { c.label.onTapGesture(count: 2) { c.trigger() } } }
        let log = Log(), h = phone(Button("go", role: .destructive) { log.lines.append("run") }.buttonStyle(Style())); _ = h.render()
        let f = h.element(label: "go")!.frame, p = CGPoint(x: f[0] + f[2] / 2, y: f[1] + f[3] / 2)
        h.touchBegan(at: p, time: 0); h.touchEnded(at: p, time: 0.05); h.advance(to: 1); #expect(log.lines.isEmpty)
        for t in [2, 2.2] { h.touchBegan(at: p, time: t); h.touchEnded(at: p, time: t + 0.05) }
        #expect(log.lines == ["run"])
    }
    @Test func ownToggleStylesChangeTheValue() {
        struct Style: ToggleStyle { func makeBody(configuration c: Configuration) -> some View { Button { c.isOn.toggle() } label: { Text(c.isOn ? "on" : "off"); c.label } } }
        struct Page: View { @State var v = false; var body: some View { Toggle("x", isOn: $v).toggleStyle(Style()).accessibilityIdentifier("t"); Text("v \(v)") } }
        let h = phone(Page()); _ = h.render(); h.tap(h.element(identifier: "t")); _ = h.render()
        #expect(h.labels.contains("v true"))
    }
    @Test func togglesOverManyValues() {
        struct Page: View { @State var v = [true, false]; var body: some View { Toggle("all", sources: $v, isOn: \.self); Text("v \(v.description)") } }
        let h = phone(Page()); _ = h.render(); tap(h, "all")
        #expect(h.labels.contains("v [true, true]"), "\(h.labels)")
    }
    @Test func linksAskTheApp() {
        let log = Log()
        let h = phone(Link("site", destination: URL(string: "https://example.com/a")!).environment(\.openURL, OpenURLAction { log.lines.append($0.path); return .handled }))
        _ = h.render(); tap(h, "site"); #expect(log.lines == ["/a"])
    }
    @Test func changesTellOldAndNew() {
        struct Page: View { let log: Log; @State var n = 1; var body: some View { Button("go") { n += 1; n += 1 }.onChange(of: n, initial: true) { log.lines.append("\($0)>\($1)") } } }
        let log = Log(), h = phone(Page(log: log)); _ = h.render(); tap(h, "go")
        #expect(log.lines == ["1>1", "1>3"])
    }
    @Test func newIdentitiesStartOver() {
        struct Inner: View { let log: Log; @State var n = 0; var body: some View { Button("inner \(n)") { n += 1 }.onAppear { log.lines.append("in") }.onDisappear { log.lines.append("out") } } }
        struct Page: View { let log: Log; @State var id = 0; var body: some View { Inner(log: log).id(id); Button("new") { id += 1 } } }
        let log = Log(), h = phone(Page(log: log)); _ = h.render(); tap(h, "inner 0"); #expect(h.labels.contains("inner 1"))
        tap(h, "new"); #expect(h.labels.contains("inner 0") && log.lines.sorted() == ["in", "in", "out"])
    }
    @Test func sizesReportAtOnceAndOnChange() {
        struct Page: View { let log: Log; @State var w: CGFloat = 50; var body: some View { Color.red.frame(width: w, height: 20).onGeometryChange(for: CGFloat.self) { $0.size.width } action: { log.lines.append("\(Int($0))>\(Int($1))") }; Button("go") { w = 80 }; Button("same") { w = 80 } } }
        let log = Log(), h = phone(Page(log: log)); _ = h.render(); tap(h, "go"); tap(h, "same")
        #expect(log.lines.last == "50>80" && log.lines.count == 2, "\(log.lines)")
    }
    @Test func partsOfAContainer() {
        func width(_ v: some View) -> Double { phone(ScrollView(.horizontal) { HStack { v.accessibilityElement().accessibilityIdentifier("v") } }).frame("v")![2] }
        #expect(abs(width(Color.red.containerRelativeFrame(.horizontal, count: 4, span: 1, spacing: 10)) - (402 - 30) / 4) < 0.5)
        #expect(abs(width(Color.red.containerRelativeFrame(.horizontal, count: 4, span: 3, spacing: 10)) - ((402.0 - 30) / 4 * 3 + 20)) < 0.5)
        #expect(abs(width(Color.red.containerRelativeFrame(.horizontal) { w, _ in w / 2 }) - 201) < 0.5)
    }
    @Test func theLastViewShowsWhenNoneFits() {
        #expect(phone(ViewThatFits { Text("big").frame(width: 900); Text("less").frame(width: 800) }).labels == ["less"])
        #expect(phone(ViewThatFits(in: .vertical) { Text("big").frame(width: 900, height: 2000); Text("wide").frame(width: 800, height: 20) }).labels == ["wide"])
    }
    @Test func numbersAreTakenOnSubmit() {
        struct Page: View { @State var n = 5; var body: some View { TextField("n", value: $n, format: .number).accessibilityIdentifier("f"); Text("n \(n)") } }
        let h = phone(Page()); _ = h.render()
        h.tap(h.element(identifier: "f")); h.type("7"); _ = h.render(); #expect(h.labels.contains("n 5"), "\(h.labels)")
        h.type("\n"); _ = h.render(); #expect(h.labels.contains("n 57"), "\(h.labels)")
        h.tap(h.element(identifier: "f")); h.type("x"); h.type("\n"); _ = h.render()
        #expect(h.labels.contains("n 57") && h.element(identifier: "f")?.value == "57", "\(h.element(identifier: "f")?.value ?? "")")
    }
    @Test func steppersStopAtTheirEnds() {
        struct Page: View { @State var n = 1; var body: some View { Stepper("n", value: $n, in: 0...2, step: 2); Text("n \(n)") } }
        let h = phone(Page()); _ = h.render(); tap(h, "Increment"); #expect(h.labels.contains("n 2") || h.labels.contains("n 1"), "\(h.labels)")
    }
    @Test func textsWithForms() {
        func label(_ t: Text) -> String { phone(t).labels.first ?? "" }
        #if canImport(CoreGraphics)
        let n = 1, m = 3
        // Markdown comes with the frameworks.
        #expect(label(Text("^[\(n) apple](inflect: true)")) == "1 apple" && label(Text("^[\(m) apple](inflect: true)")) == "3 apples", "\(label(Text("^[\(m) apple](inflect: true)")))")
        #expect(label(Text("**b** and [l](https://a.b)")) == "b and l" && label(Text(verbatim: "**b**")) == "**b**")
        let s = "**b**"; #expect(label(Text(s)) == "**b**" && label(Text(LocalizedStringKey(s))) == "b")
        #endif
        #expect(label(Text("\(2.5, specifier: "%.2f") m")) == "2.50 m")
        #expect(label(Text(0.25, format: .percent)) == "25%")
        #expect(label(Text("a") + Text("b").bold()) == "ab")
        #expect(label(Text(["x", "y", "z"], format: .list(type: .and))) == "x, y, and z")
    }
    @Test func representationsReplaceWhatIsSpoken() {
        struct Page: View { @State var on = true; var body: some View { HStack { Text("a"); Text("b") }.accessibilityRepresentation { Toggle("sw", isOn: $on) } } }
        let h = phone(Page()); _ = h.render()
        #expect(h.labels == ["sw"], "\(h.labels)")
    }
    @Test func itemsGoAwayWithTheirPage() {
        struct Item: Hashable { var n: Int }
        struct Page: View { @State var item: Item?; var body: some View { NavigationStack { VStack { Button("open") { item = Item(n: 4) }; Text("item \(item?.n ?? 0)") }.navigationDestination(item: $item) { i in Inner(n: i.n) } } } }
        struct Inner: View { let n: Int; @Environment(\.dismiss) var dismiss; var body: some View { Button("close \(n)") { dismiss() } } }
        let h = phone(Page()); _ = h.render(); tap(h, "open"); #expect(h.element(label: "close 4") != nil)
        tap(h, "close 4"); #expect(h.labels.contains("item 0"), "\(h.labels)")
    }
    @Test func tasksStartOverWithTheirValue() async throws {
        struct Page: View { let log: Log; @State var n = 0; var body: some View { Button("go") { n += 1 }.task(id: n) { let mine = n; log.lines.append("start \(mine)"); do { try await Task.sleep(for: .seconds(20)) } catch { log.lines.append("cancelled \(mine)") } } } }
        let log = Log(), h = phone(Page(log: log)); _ = h.render()
        func wait(_ n: Int) async throws { for _ in 0..<100 where log.lines.count < n { try await Task.sleep(for: .milliseconds(10)) } }
        try await wait(1); tap(h, "go"); try await wait(3)
        #expect(log.lines.first == "start 0" && Set(log.lines) == ["start 0", "cancelled 0", "start 1"], "\(log.lines)")
    }
    @Test func lazyRowsSeeWhenTheyShow() {
        let log = Log()
        let h = phone(ScrollView { VStack(spacing: 0) { Color.red.frame(height: 1000); Color.blue.frame(height: 100).onScrollVisibilityChange(threshold: 0.5) { log.lines.append("\($0)") } } }.accessibilityIdentifier("s"))
        _ = h.render()
        var t = 0.0
        func drag(_ d: CGFloat) { h.touchBegan(at: CGPoint(x: 200, y: 500), time: t); for i in 1...10 { h.touchMoved(at: CGPoint(x: 200, y: 500 + d * CGFloat(i) / 10), time: t + Double(i) / 20) }; h.touchMoved(at: CGPoint(x: 200, y: 500 + d), time: t + 1); h.touchEnded(at: CGPoint(x: 200, y: 500 + d), time: t + 1.1); h.advance(to: t + 3); _ = h.render(); t += 4 }
        drag(-400); #expect(log.lines.last == "true", "\(log.lines)")
        drag(400); #expect(log.lines.last == "false", "\(log.lines)")
    }
}
