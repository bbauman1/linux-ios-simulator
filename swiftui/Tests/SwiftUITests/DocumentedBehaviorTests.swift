@testable @_spi(Host) import SwiftUI
import Foundation
import Testing
#if canImport(CoreGraphics)
import CoreGraphics
#endif

/// What Apple documents about names that many open source apps use.
@MainActor @Suite struct DocumentedBehaviorTests {
    nonisolated static let run = UUID().uuidString
    final class Log { var lines: [String] = [] }
    private func all(_ node: RenderNode, _ origin: CGPoint = .zero) -> [(RenderNode, CGPoint)] { let here = origin + node.frame.origin; return [(node, here)] + node.children.flatMap { all($0, here) } }
    /// The frames of plain boxes in this color.
    private func boxes(_ h: ViewHost, _ color: Color) -> [CGRect] {
        let wanted = color.resolve(in: EnvironmentValues())
        return all(h.render()).compactMap { node, at in if case .shape(_, .color(let c), _) = node.content, abs(c.red - wanted.red) + abs(c.green - wanted.green) + abs(c.blue - wanted.blue) < 0.01, c.opacity > 0.5 { CGRect(origin: at, size: node.frame.size) } else { nil } }
    }

    // MARK: Gestures
    @Test func oneTapWaitsForTwo() {
        let log = Log()
        let h = phone(Color.red.gesture(TapGesture(count: 2).onEnded { log.lines.append("two") }.exclusively(before: TapGesture().onEnded { log.lines.append("one") })))
        _ = h.render()
        let p = CGPoint(x: 200, y: 400)
        func tap(_ t: Double) { h.touchBegan(at: p, time: t); h.touchEnded(at: p, time: t + 0.05) }
        tap(0); tap(0.2); _ = h.render(at: 2)
        #expect(log.lines == ["two"])
        tap(3); h.advance(to: 4)
        #expect(log.lines == ["two", "one"])
    }
    @Test func anOuterTapWaitsForAnInnerDoubleTap() {
        let log = Log()
        let h = phone(Color.red.onTapGesture(count: 2) { log.lines.append("two") }.onTapGesture { log.lines.append("one") })
        _ = h.render()
        let p = CGPoint(x: 200, y: 400)
        func tap(_ t: Double) { h.touchBegan(at: p, time: t); h.touchEnded(at: p, time: t + 0.05) }
        tap(0); #expect(log.lines.isEmpty && h.isAdvancing)
        tap(0.2); h.advance(to: 2); #expect(log.lines == ["two"])
        tap(3); h.advance(to: 3.5); #expect(log.lines == ["two", "one"] && !h.isAdvancing)
        tap(4); tap(5); h.advance(to: 6); #expect(log.lines == ["two", "one", "one", "one"])
        h.tap(at: p); #expect(log.lines.count == 5 && log.lines.last == "one")
    }
    /// As on Apple's simulator: the single tap inside waits for the double tap outside, and a button doesn't.
    @Test func anInnerTapWaitsForAnOuterDoubleTap() {
        let log = Log(), p = CGPoint(x: 200, y: 400)
        let h = phone(Color.red.onTapGesture { log.lines.append("one") }.onTapGesture(count: 2) { log.lines.append("two") }); _ = h.render()
        func tap(_ h: ViewHost, _ t: Double) { h.touchBegan(at: p, time: t); h.touchEnded(at: p, time: t + 0.05) }
        tap(h, 0); #expect(log.lines.isEmpty); h.advance(to: 1); #expect(log.lines == ["one"])
        tap(h, 2); tap(h, 2.2); h.advance(to: 3); #expect(log.lines == ["one", "two"])
        let b = phone(Button { log.lines.append("button") } label: { Color.red }.onTapGesture(count: 2) { log.lines.append("two") }); _ = b.render()
        tap(b, 0); #expect(log.lines.last == "button")
    }
    /// iOS 18 tells a single tap only when no second one came, or together with the double one.
    @Test func simultaneousSingleTapsAreLateOnIOS18() {
        let log = Log(), p = CGPoint(x: 200, y: 400)
        for ios in [18, 27] {
            log.lines = []
            let h = phone(Color.red.gesture(TapGesture(count: 2).onEnded { log.lines.append("two") }.simultaneously(with: TapGesture().onEnded { log.lines.append("one") })), ios: ios); _ = h.render()
            func tap(_ t: Double) { h.touchBegan(at: p, time: t); h.touchEnded(at: p, time: t + 0.05) }
            tap(0); #expect(log.lines.isEmpty == (ios == 18)); h.advance(to: 1); #expect(log.lines == ["one"])
            tap(2); tap(2.2); h.advance(to: 3); #expect(log.lines == ["one", "one", "two"])
        }
    }
    @Test func simultaneousTapsBothCount() {
        let log = Log()
        let h = phone(Color.red.gesture(TapGesture(count: 2).onEnded { log.lines.append("two") }.simultaneously(with: TapGesture().onEnded { log.lines.append("one") })))
        _ = h.render()
        for t in [0, 0.2] { h.touchBegan(at: CGPoint(x: 200, y: 400), time: t); h.touchEnded(at: CGPoint(x: 200, y: 400), time: t + 0.05) }
        #expect(log.lines == ["one", "two"])
    }
    /// Without `.subviews` the gestures inside go on all the same, and so do buttons. Measured on iOS 18.0 and 27.2.
    @Test(arguments: [(3, "in"), (1, "in"), (2, "in"), (0, "in")]) func masksLeaveTheGesturesInside(_ mask: UInt32, _ expected: String) {
        let log = Log()
        let h = phone(Color.red.onTapGesture { log.lines.append("in") }.gesture(TapGesture().onEnded { log.lines.append("out") }, including: GestureMask(rawValue: mask)))
        _ = h.render()
        h.touchBegan(at: CGPoint(x: 200, y: 400), time: 0); h.touchEnded(at: CGPoint(x: 200, y: 400), time: 0.05)
        #expect(log.lines.joined() == expected)
    }
    @Test func exclusiveValuesSayWhichWon() {
        let log = Log()
        let g = LongPressGesture(minimumDuration: 0.5).exclusively(before: TapGesture()).onEnded { switch $0 { case .first: log.lines.append("first"); case .second: log.lines.append("second") } }
        let h = phone(Color.red.gesture(g)); _ = h.render()
        let p = CGPoint(x: 200, y: 400)
        h.touchBegan(at: p, time: 0); h.touchEnded(at: p, time: 0.1); h.advance(to: 0.5)
        #expect(log.lines == ["second"])
        h.touchBegan(at: p, time: 1); h.advance(to: 1.7); h.touchEnded(at: p, time: 1.8)
        #expect(log.lines == ["second", "first"])
    }
    @Test func flicksPredictWhereTheyEnd() throws {
        final class Box { var last: DragGesture.Value? }
        let box = Box(), h = phone(Color.red.gesture(DragGesture().onEnded { box.last = $0 })); _ = h.render()
        h.touchBegan(at: CGPoint(x: 100, y: 400), time: 0)
        for i in 1...6 { h.touchMoved(at: CGPoint(x: 100 + 20 * Double(i), y: 400), time: Double(i) / 60) }
        h.touchEnded(at: CGPoint(x: 220, y: 400), time: 6.0 / 60)
        let fast = try #require(box.last)
        #expect(fast.predictedEndTranslation.width > fast.translation.width + 50 && fast.velocity.width > 500)
        #expect(abs(fast.predictedEndLocation.x - fast.startLocation.x - fast.predictedEndTranslation.width) < 0.01)
        h.touchBegan(at: CGPoint(x: 100, y: 400), time: 2)
        for i in 1...6 { h.touchMoved(at: CGPoint(x: 100 + 20 * Double(i), y: 400), time: 2 + Double(i) / 60) }
        h.touchMoved(at: CGPoint(x: 220, y: 400), time: 3); h.touchEnded(at: CGPoint(x: 220, y: 400), time: 3.1)
        let still = try #require(box.last)
        #expect(abs(still.predictedEndTranslation.width - still.translation.width) < 2)
    }

    // MARK: Animation
    @Test func disabledAnimationsJump() {
        struct Page: View { @State var on = false; var body: some View { VStack { Button("go") { var t = Transaction(animation: .linear(duration: 1)); t.disablesAnimations = true; withTransaction(t) { on = true } }; Color.red.frame(width: on ? 200 : 100, height: 50).animation(.linear(duration: 1), value: on) } } }
        let h = phone(Page()), player = Player(h)
        h.tap(h.element(label: "go")); player.commit(at: 1)
        // An explicit animation still counts, one inside of the view doesn't.
        _ = player
        #expect(boxes(h, .red).first?.width == 200)
    }
    @Test func ownShapesAnimateWithPairs() {
        struct Bar: Shape { var a: CGFloat, b: CGFloat
            var animatableData: AnimatablePair<CGFloat, CGFloat> { get { .init(a, b) } set { (a, b) = (newValue.first, newValue.second) } }
            func path(in r: CGRect) -> Path { Path(CGRect(x: 0, y: 0, width: a, height: b)) } }
        var x = AnimatablePair<CGFloat, CGFloat>(10, 20), y = AnimatablePair<CGFloat, CGFloat>(1, 2)
        x += y; #expect(x.first == 11 && x.second == 22)
        y.scale(by: 3); #expect(y.first == 3 && y.second == 6 && abs(y.magnitudeSquared - 45) < 1e-9)
        var bar = Bar(a: 0, b: 0); bar.animatableData = x; #expect(bar.b == 22)
    }

    // MARK: Environment
    @Test func oldTextSizesCount() {
        func height(_ c: ContentSizeCategory) -> Double { let h = phone(Text("Ag").accessibilityIdentifier("t").environment(\.sizeCategory, c)); return h.frame("t")![3] }
        #expect(height(.extraSmall) < height(.large) && height(.large) < height(.accessibilityExtraExtraExtraLarge))
        #expect(ContentSizeCategory.accessibilityMedium.isAccessibilityCategory && !ContentSizeCategory.extraExtraExtraLarge.isAccessibilityCategory)
        #expect(DynamicTypeSize.accessibility1.isAccessibilitySize && !DynamicTypeSize.xxxLarge.isAccessibilitySize)
    }
    @Test func bothTextSizesAgree() {
        struct Say: View { @Environment(\.sizeCategory) var old; @Environment(\.dynamicTypeSize) var new; var body: some View { Text("\(old == .accessibilityLarge) \(new == .accessibility2)") } }
        #expect(phone(Say().environment(\.sizeCategory, .accessibilityLarge)).labels == ["true true"])
        #expect(phone(Say().dynamicTypeSize(.accessibility2)).labels == ["true true"])
    }
    @Test func boldTextCounts() {
        struct Say: View { @Environment(\.legibilityWeight) var w; var body: some View { Text(w == .bold ? "bold" : "regular") } }
        #expect(phone(Say()).labels == ["regular"] && phone(Say().environment(\.legibilityWeight, .bold)).labels == ["bold"])
    }
    @Test func symbolVariantsFromTheEnvironment() {
        struct Say: View { @Environment(\.symbolVariants) var v; var body: some View { Text("\(v == .fill) \(v.contains(.circle))") } }
        #expect(phone(Say().environment(\.symbolVariants, .fill)).labels == ["true false"])
        #expect(phone(Say().symbolVariant(.circle.fill)).labels == ["false true"])
    }
    @Test func redactedViewsCanAsk() {
        struct Say: View { @Environment(\.redactionReasons) var r; var body: some View { Text(r.contains(.placeholder) ? "hidden" : r.isEmpty ? "shown" : "other").unredacted() } }
        #expect(phone(Say()).labels == ["shown"] && phone(Say().redacted(reason: .placeholder)).labels == ["hidden"])
        #expect(phone(Say().redacted(reason: .privacy)).labels == ["other"])
    }
    @Test func dismissClosesWithTheOldName() {
        struct Inner: View { @Environment(\.presentationMode) var mode; var body: some View { Text(mode.wrappedValue.isPresented ? "up" : "root"); Button("close") { mode.wrappedValue.dismiss() } } }
        struct Page: View { @State var open = false; var body: some View { Button("open") { open = true }.sheet(isPresented: $open) { Inner() }; Text("is \(open)") } }
        #expect(phone(Inner()).labels.contains("root"))
        let h = phone(Page()); h.tap(h.element(label: "open")); _ = h.render()
        #expect(h.labels.contains("up"))
        h.tap(h.element(label: "close")); _ = h.render()
        #expect(h.labels.contains("is false"))
    }

    // MARK: Lists
    @Test func lowestRowHeights() {
        func height(_ least: CGFloat?) -> Double { let list = List { Text("a").listRowInsets(EdgeInsets()).listRowBackground(Color.red) }; let h = least.map { phone(list.environment(\.defaultMinListRowHeight, $0)) } ?? phone(list); return Double(boxes(h, .red).first?.height ?? 0) }
        #expect(abs(height(nil) - 44) < 0.5 && abs(height(100) - 100) < 0.5 && abs(height(10) - 20.33) < 1.2, "\(height(nil)) \(height(100)) \(height(10))")
    }
    @Test func someRowsStay() {
        struct Page: View { @State var items = ["a", "b"]; var body: some View { List { ForEach(items, id: \.self) { Text($0).deleteDisabled($0 == "a").moveDisabled($0 == "b") }.onDelete { items.remove(atOffsets: $0) }.onMove { items.move(fromOffsets: $0, toOffset: $1) } }.environment(\.editMode, .constant(.active)) } }
        let h = phone(Page()); _ = h.render()
        let text = String(describing: h.accessibilityTree())
        #expect(text.components(separatedBy: "\"remove\"").count == 2, "one minus mark")
        let g = phone(Page()); _ = g.render(); g.swipeToDelete(at: CGPoint(x: 200, y: g.element(label: "a")!.frame[1] + 8)); _ = g.render()
        #expect(g.labels.contains("a"))
    }
    @Test func someRowsCannotBeSelected() {
        struct Page: View { @State var chosen: String?; var body: some View { List(["a", "b"], id: \.self, selection: $chosen) { Text($0).selectionDisabled($0 == "a") }; Text("chose \(chosen ?? "none")") } }
        let h = phone(Page()); _ = h.render()
        h.tap(h.element(label: "a")); _ = h.render(); #expect(h.labels.contains("chose none"))
        h.tap(h.element(label: "b")); _ = h.render(); #expect(h.labels.contains("chose b"))
    }

    // MARK: Drawing and layout
#if canImport(CoreGraphics)
    @Test func transformEffectsMoveWithoutLayout() {
        let h = phone(VStack(spacing: 0) { Color.red.frame(width: 50, height: 50).transformEffect(.init(translationX: 30, y: 10)); Color.blue.frame(width: 50, height: 50) })
        #expect(boxes(h, .blue).first.map { abs($0.midX - h.size.width / 2) < 0.5 } == true, "\(boxes(h, .blue)) \(boxes(h, .red))")
        let taps = Log(), t = phone(Color.red.frame(width: 50, height: 50).onTapGesture { taps.lines.append("t") }.transformEffect(.init(translationX: 100, y: 0)))
        let middle = CGPoint(x: t.size.width / 2, y: 59 + (t.size.height - 59 - 34) / 2)
        t.tap(at: middle); #expect(taps.lines.isEmpty)
        t.tap(at: CGPoint(x: middle.x + 100, y: middle.y)); #expect(taps.lines == ["t"])
    }
#endif
    @Test func preferencesReachABackground() {
        struct Key: PreferenceKey { static let defaultValue = 0; static func reduce(value: inout Int, nextValue: () -> Int) { value += nextValue() } }
        let h = phone(VStack { Text("x").preference(key: Key.self, value: 2); Text("y").preference(key: Key.self, value: 3) }.backgroundPreferenceValue(Key.self) { Text("sum \($0)") })
        _ = h.render(); #expect(h.labels.contains("sum 5"))
    }
    @Test func menusStayOpenWhenAsked() {
        struct Page: View { @State var n = 0; var body: some View { Menu("Options") { Button("more") { n += 1 }.menuActionDismissBehavior(.disabled); Button("once") { n += 10 } }; Text("n \(n)") } }
        let h = phone(Page()); _ = h.render(); h.tap(h.element(label: "Options")); _ = h.render()
        h.tap(h.element(label: "more")); _ = h.render(); h.tap(h.element(label: "more")); _ = h.render()
        #expect(h.element(label: "once") != nil)
        h.tap(h.element(label: "once")); _ = h.render()
        #expect(h.labels.contains("n 12") && h.element(label: "once") == nil)
    }
    @Test func labelsShowTheirParts() {
        func parts(_ v: some View) -> (Bool, Bool) { let n = all(phone(v).render()).map(\.0.content); return (n.contains { if case .image = $0 { true } else { false } }, n.contains { if case .text = $0 { true } else { false } }) }
        let label = Label("Star", systemImage: "star")
        #expect(parts(label.labelStyle(.titleOnly)) == (false, true) && parts(label.labelStyle(.titleAndIcon)) == (true, true) && parts(label.labelStyle(.iconOnly)) == (true, false))
    }
    @Test func sceneStorageKeepsValuesApart() {
        struct Page: View { @SceneStorage(DocumentedBehaviorTests.run + "a") var a = 1; @SceneStorage(DocumentedBehaviorTests.run + "b") var b = "x"; @SceneStorage(DocumentedBehaviorTests.run + "c") var c: Int?; var body: some View { Button("go") { a += 1; b += "y"; c = 7 }; Text("\(a) \(b) \(c ?? 0)") } }
        let h = phone(Page()); _ = h.render()
        #expect(h.labels.contains("1 x 0"))
        h.tap(h.element(label: "go")); _ = h.render(); #expect(h.labels.contains("2 xy 7"))
    }
    @Test func separatorsStartWhereAskedFor() {
        func starts(_ row: some View) -> Set<Int> { Set(all(phone(List { row; row }.listStyle(.plain)).render()).compactMap { n, at in if case .shape = n.content, n.frame.height > 0, n.frame.height < 0.6, n.frame.width > 100 { Int(at.x.rounded()) } else { nil } }) }
        #expect(starts(Text("a").alignmentGuide(.listRowSeparatorLeading) { _ in 40 }).contains(60), "\(starts(Text("a").alignmentGuide(.listRowSeparatorLeading) { _ in 40 }))")
        #expect(starts(Text("a")).contains(20), "\(starts(Text("a")))")
    }
}
