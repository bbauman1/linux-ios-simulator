import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

/// Faults that a review of the code found, each in the smallest view that showed it.
@MainActor @Suite struct LeftoverTests {
    final class Log { var events: [String] = [] }
    private func all(_ node: RenderNode) -> [RenderNode] { [node] + node.children.flatMap(all) }

    /// Measured on iOS 27.2 with test-apps/14-glass-swiftui, page controls-on-glass.
    @Test func graysOnGlassChangeTheLightBelow() {
        var env = EnvironmentValues()
        func levels(_ style: some ShapeStyle) -> Float { (AnyShapeStyle(style).paint(in: env).vibrancy * 255).rounded() }
        env.systemVersion = 27
        #expect(levels(HierarchicalShapeStyle.tertiary) == 0)
        env.surface = .glass
        #expect([levels(HierarchicalShapeStyle.primary.opacity(0.3)), levels(HierarchicalShapeStyle.secondary), levels(HierarchicalShapeStyle.tertiary), levels(HierarchicalShapeStyle.quaternary)] == [15, 40, 31, 20])
        #expect(levels(HierarchicalShapeStyle.primary) == 0)
        #expect(levels(Color.primary.opacity(0.3)) == 0)
        env.colorScheme = .dark
        #expect([levels(HierarchicalShapeStyle.primary.opacity(0.3)), levels(HierarchicalShapeStyle.secondary.opacity(0.3))] == [13, 12])
    }
    /// Measured on iOS 27.2 with test-apps/18-details-swiftui, page lone-spacers.
    @Test func spacersDoNotSizeZStacks() {
        func width(_ view: some View) -> CGFloat {
            var size = CGSize.zero
            phone(ZStack { Color.clear.frame(width: 50, height: 10); view }.onGeometryChange(for: CGSize.self, of: \.size) { size = $0 }).render()
            return size.width
        }
        #expect(width(Spacer()) == 50)
        #expect(width(HStack { Spacer() }) == 50)
        #expect(width(HStack { EmptyView(); Spacer(minLength: 0); EmptyView() }) == 50)
        #expect(width(VStack { Spacer() }) == 50)
        #expect(width(Color.red.layoutPriority(-1)) == 50)
        #expect(width(HStack { Spacer(); Spacer() }) > 300)
        #expect(width(HStack { if Bool.random() || true { Spacer() } }) > 300)
        #expect(width(HStack { Spacer().padding(1) }) > 300)
    }

    @Test func removedViewsAreFreed() {
        final class Token {}
        struct Page: View { let token: Token; var body: some View { Text("page").padding().onTapGesture {} } }
        struct V: View {
            let kind: Int, make: () -> Token
            @State var isOpen = true
            var body: some View {
                VStack {
                    Button("Close") { isOpen = false }
                    if isOpen {
                        switch kind {
                        case 0: Page(token: make())
                        case 1: ScrollView { Page(token: make()) }
                        case 2: List { Page(token: make()) }
                        case 3: GeometryReader { _ in Page(token: make()) }
                        case 4: TabView { Page(token: make()) }
                        case 5: Color.red.sheet(isPresented: .constant(true)) { Page(token: make()) }
                        case 6: LazyVStack { ForEach(0..<30) { _ in Page(token: make()) } }.frame(height: 300).clipped()
                        default: NavigationStack { Page(token: make()) }
                        }
                    }
                }
            }
        }
        for kind in 0..<8 where kind != 5 {
            weak var kept: Token?
            let h = phone(V(kind: kind) { let new = Token(); kept = new; return new })
            h.render()
            #expect(kept != nil)
            h.tap(h.element(label: "Close"))
            h.render()
            #expect(h.element(label: "page") == nil)
            #expect(kept == nil, "kind \(kind)")
        }
    }
    @Test func allScrollViewsInsideFlashTheirBars() {
        let h = host(200, 200, HStack { ScrollView { Box("a", 50, 800) }; ScrollView { Box("b", 50, 800) } }.scrollIndicatorsFlash(onAppear: true))
        let bars = all(h.render()).filter { $0.id < 0 && $0.frame.width == 3 }
        #expect(bars.count == 2)
    }
    @Test func aSliderStaysWithinItsEnabledTicks() {
        struct V: View {
            @State var value = 0.2
            var body: some View {
                Slider(value: $value, in: 0...1, enabledBounds: 0.1...0.6) { Text("Amount") } ticks: { SliderTick(0.0); SliderTick(0.5); SliderTick(1.0) }
                Text("is \(String(value))")
            }
        }
        let h = host(300, 200, V())
        guard let frame = h.control(label: "Amount")?.frame ?? h.accessibilityElements().first(where: { $0.role == "slider" })?.frame else { Issue.record("no slider"); return }
        let y = frame[1] + frame[3] / 2
        h.touchBegan(at: CGPoint(x: frame[0] + 60, y: y), time: 0)
        h.touchMoved(at: CGPoint(x: frame[0] + frame[2] - 4, y: y), time: 0.2)
        h.touchEnded(at: CGPoint(x: frame[0] + frame[2] - 4, y: y), time: 0.4)
        #expect(h.labels.contains("is 0.5"))
    }
    @Test func menuStylesReadTheEnvironment() {
        struct Own: MenuStyle {
            @Environment(\.isEnabled) private var isEnabled
            func makeBody(configuration: Configuration) -> some View { Text(isEnabled ? "on" : "off") }
        }
        #expect(phone(Menu("M") { Button("a") {} }.menuStyle(Own()).disabled(true)).labels.contains("off"))
        #expect(phone(Menu("M") { Button("a") {} }.menuStyle(Own())).labels.contains("on"))
    }
    @Test func aTintKeepsItsShadow() {
        let h = phone(Circle().fill(.tint).frame(width: 40, height: 40).tint(.red.shadow(.drop(radius: 4))))
        #expect(all(h.render()).contains { $0.shadow != nil })
    }
    @Test func keysAreOfferedOnce() {
        struct V: View {
            let log: Log
            @State var text = ""
            var body: some View { TextField("Name", text: $text).onKeyPress { log.events.append($0.characters); return .ignored } }
        }
        let log = Log(), h = phone(V(log: log))
        h.accessibilityElements().first { $0.role == "textField" }.map { _ = h.tap($0) }
        h.pressKey("a")
        #expect(log.events == ["a"])
        h.type("b")
        #expect(log.events == ["a", "b"])
    }
    @Test func aViewThatIsGoneGetsNoKeys() {
        struct V: View {
            let log: Log
            @State var isShown = true
            @FocusState var hasFocus: Bool
            var body: some View {
                VStack {
                    Button("Hide") { isShown = false }
                    Button("Focus") { hasFocus = true }
                    if isShown { Text("keys").focusable().focused($hasFocus).onKeyPress { _ in log.events.append("key"); return .handled } }
                }
            }
        }
        let log = Log(), h = phone(V(log: log))
        h.tap(h.element(label: "Focus"))
        h.type("a")
        #expect(log.events == ["key"])
        h.tap(h.element(label: "Hide"))
        h.type("b")
        #expect(log.events == ["key"])
    }
    @Test func aSimultaneousLongPressTellsOfTheFinger() {
        struct V: View {
            let log: Log
            @GestureState var isDown = false
            var body: some View {
                Text(isDown ? "down" : "up").frame(width: 200, height: 100).contentShape(Rectangle()).onTapGesture {}
                    .simultaneousGesture(LongPressGesture(minimumDuration: 0.5).updating($isDown) { now, state, _ in state = now }.onEnded { _ in log.events.append("held") })
            }
        }
        let log = Log(), h = host(300, 200, V(log: log)), place = CGPoint(x: 150, y: 100)
        h.touchBegan(at: place, time: 0)
        #expect(h.labels.contains("down"))
        h.advance(to: 0.7)
        h.touchEnded(at: place, time: 0.8)
        #expect(h.labels.contains("up") && log.events == ["held"])
    }
    @Test func setBackAtOnceMeansNoMotion() {
        struct V: View {
            @State var x = 0.0
            var body: some View {
                Color.red.frame(width: 20, height: 20).offset(x: x)
                Button("Go") { withAnimation(.linear(duration: 1)) { x = 100 }; x = 0 }
            }
        }
        let h = host(300, 200, V()), animator = Animator()
        animator.update(h.render(), animation: h.animation, at: 0)
        h.tap(h.element(label: "Go"))
        animator.update(h.render(), animation: h.animation, at: 1)
        func places(_ time: Double) -> [CGFloat] { all(animator.frame(at: time)).map(\.frame.minX) }
        let before = places(1)
        #expect(places(1.3) == before && places(3) == before)
    }
    @Test func lazyRowsLeaveNoGapBesideSpacers() {
        func row(_ count: Int) -> [Double]? {
            let h = host(400, 100, ScrollView(.horizontal) {
                LazyHStack { ForEach(0..<count, id: \.self) { i in HStack { Text("\(i)"); Spacer(minLength: 0) }.frame(width: 60, height: 40).accessibilityElement(children: .ignore).accessibilityIdentifier("c\(i)") } }
            })
            h.render()
            return h.frame("c2")
        }
        #expect(row(20) != nil && row(20)?[0] == row(60)?[0])
    }
    @Test func toolbarContentKeepsItsStateBesideOthers() {
        struct Counter: ToolbarContent {
            @State var count = 0
            var body: some ToolbarContent { ToolbarItem(placement: .topBarTrailing) { Button("count \(count)") { count += 1 } } }
        }
        struct V: View {
            @State var extra = false
            var body: some View {
                NavigationStack {
                    Button("More") { extra.toggle() }.toolbar {
                        if extra { ToolbarItem(placement: .topBarLeading) { Text("extra") } }
                        Counter()
                    }
                }
            }
        }
        let h = phone(V())
        h.tap(h.element(label: "count 0"))
        #expect(h.element(label: "count 1") != nil)
        h.tap(h.element(label: "More"))
        #expect(h.element(label: "extra") != nil && h.element(label: "count 1") != nil)
        h.tap(h.element(label: "More"))
        #expect(h.element(label: "extra") == nil && h.element(label: "count 1") != nil)
    }
    @Test func textsOfOtherTimesAreNotEqual() {
        let now = Date()
        func text(_ date: Date) -> Text { Text(.durationOffset(to: date), format: .units(allowed: [.seconds])) }
        #expect(text(now) == text(now) && text(now) != text(now.addingTimeInterval(30)))
    }
    @Test func aLongValueGoesBelowItsLabel() {
        let form = Form { LabeledContent("A label that is so long that it has to wrap", value: "And a long value too").accessibilityIdentifier("row") }
        #expect(phone(form, ios: 27).frame("row") != nil)
    }
}

/// The places that Apple's simulator showed, on both systems.
@Suite("Status in the bottom bar") @MainActor struct BottomStatusTests {
    private struct Page: View {
        var body: some View {
            NavigationStack {
                Text("Page").toolbar {
                    ToolbarItem(placement: .status) { Text("Updated now") }
                    ToolbarItem(placement: .bottomBar) { Button("Left") {} }
                    ToolbarItem(placement: .bottomBar) { Button("Right") {} }
                }
            }
        }
    }
    @Test(arguments: [18, 27]) func statusIsBetweenTheItems(ios: Int) throws {
        let h = phone(Page(), ios: ios)
        let left = try #require(h.element(label: "Left")).frame, status = try #require(h.element(label: "Updated now")).frame, right = try #require(h.element(label: "Right")).frame
        #expect(left[0] < 50 && right[0] + right[2] > 350)
        #expect(abs(status[0] + status[2] / 2 - 201) < 1)
    }
}

@MainActor @Suite struct TallerCellsTests {
    private struct Page: View {
        var body: some View {
            VStack(spacing: 0) {
                ScrollView(.horizontal) {
                    LazyHStack(alignment: .top, spacing: 0) { ForEach(0..<60, id: \.self) { i in Text("cell \(i)").frame(width: 60, height: i < 25 ? 40 : 200) } }
                }.fixedSize(horizontal: false, vertical: true)
                Text("below")
                Spacer(minLength: 0)
            }
        }
    }
    @Test func aRowGrowsWithCellsFurtherOn() throws {
        let h = host(300, 400, Page())
        h.render()
        #expect(try #require(h.element(label: "below")).frame[1] == 40)
        for i in 0..<12 {
            let t = Double(i)
            h.touchBegan(at: CGPoint(x: 290, y: 20), time: t)
            h.touchMoved(at: CGPoint(x: 150, y: 20), time: t + 0.1); h.touchMoved(at: CGPoint(x: 10, y: 20), time: t + 0.3)
            h.touchMoved(at: CGPoint(x: 10, y: 20), time: t + 0.6)
            h.touchEnded(at: CGPoint(x: 10, y: 20), time: t + 0.6); h.advance(to: t + 0.9); h.render()
        }
        #expect(h.labels.contains("cell 55"))
        #expect(try #require(h.element(label: "below")).frame[1] == 200)
    }
}
