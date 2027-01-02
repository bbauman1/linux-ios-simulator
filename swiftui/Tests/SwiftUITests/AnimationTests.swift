@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

/// A host and the animator that a screen would use, on a clock that the test sets.
@MainActor private final class Player {
    let host: ViewHost, animator = Animator()
    init(_ host: ViewHost) { self.host = host; commit(at: 0) }
    func commit(at time: Double) { let tree = host.render(); animator.update(tree, animation: host.animation, at: time) }
    func color(_ time: Double) -> [(frame: CGRect, opacity: Double)] {
        var found: [(CGRect, Double)] = []
        func walk(_ node: RenderNode, _ origin: CGPoint, _ opacity: Double) {
            let start = origin + node.frame.origin, opacity = opacity * node.opacity
            if case .shape(_, .color(let c), _) = node.content, c.red > 0.9, c.green < 0.5 { found.append((CGRect(origin: start, size: node.frame.size), opacity)) }
            node.children.forEach { walk($0, start, opacity) }
        }
        walk(animator.frame(at: time), .zero, 1)
        return found
    }
}
@MainActor @Observable private final class Model { var isOn = false; var other = 0.0 }

@MainActor @Suite struct AnimationTests {
    @Test func curves() {
        #expect(abs(Animation.linear(duration: 2).progress(at: 0.5) - 0.25) < 1e-6)
        #expect(Animation.easeIn(duration: 1).progress(at: 0.25) < 0.25)
        #expect(Animation.linear(duration: 1).delay(1).progress(at: 1.5) == Animation.linear(duration: 1).progress(at: 0.5))
        #expect(abs(Animation.linear(duration: 1).speed(2).progress(at: 0.25) - 0.5) < 1e-6)
        #expect(abs(Animation.linear(duration: 1).repeatForever().progress(at: 1.25) - 0.75) < 1e-6)
        #expect(Animation.linear.repeatForever().duration == .infinity)
        // A bouncy spring overshoots, a smooth one does not.
        let times = stride(from: 0, through: 1.5, by: 0.01)
        #expect(times.map(Animation.bouncy.progress).max()! > 1.01)
        #expect(times.map(Animation.smooth.progress).max()! <= 1)
        for spring in [Animation.bouncy, .smooth, .spring(response: 0.5, dampingFraction: 2)] { #expect(abs(spring.progress(at: spring.duration * 0.999) - 1) < 0.002) }
    }

    @Test func movesAndResizes() {
        let model = Model()
        struct Content: View { let model: Model; var body: some View { Color.red.frame(width: model.isOn ? 100 : 50, height: 20).frame(maxWidth: .infinity, alignment: .leading).offset(x: model.isOn ? 40 : 0) } }
        let player = Player(host(300, 20, Content(model: model)))
        withAnimation(.linear(duration: 1)) { model.isOn = true }
        player.commit(at: 10)
        #expect(player.color(10)[0].frame == CGRect(x: 0, y: 0, width: 50, height: 20))
        let half = player.color(10.5)[0].frame
        #expect(abs(half.minX - 20) < 1e-3 && abs(half.width - 75) < 1e-3)
        #expect(player.color(11)[0].frame == CGRect(x: 40, y: 0, width: 100, height: 20))
        #expect(!player.animator.isAnimating)
        // Without a transaction the change is immediate.
        model.isOn = false
        player.commit(at: 12)
        #expect(!player.animator.isAnimating && player.color(12)[0].frame.width == 50)
    }

    /// Something new that is changed in an animation at once starts from what it was made with.
    @Test func newThingsMoveFromTheirFirstValues() throws {
        struct Ring: Identifiable { let id = UUID(); var opacity = 1.0, scale: CGFloat = 0 }
        struct Page: View {
            let color: Color
            @State private var rings: [Ring] = []
            var body: some View {
                ZStack {
                    Color.black
                    ForEach(rings) { ring in
                        Circle().stroke(color, lineWidth: 2).frame(width: 100 * ring.scale, height: 100 * ring.scale).position(x: 200, y: 200)
                            .opacity(ring.opacity).animation(.linear(duration: 1), value: ring.scale)
                    }
                }
                .gesture(DragGesture(minimumDistance: 0).onChanged { _ in
                    guard rings.isEmpty else { return }
                    rings.append(Ring())
                    withAnimation(.linear(duration: 1)) { rings[0].scale = 1; rings[0].opacity = 0 }
                })
            }
        }
        let player = Player(phone(Page(color: .red)))
        player.commit(at: 9)
        player.host.touchBegan(at: CGPoint(x: 200, y: 400), time: 10)
        player.commit(at: 10)
        let half = try #require(player.color(10.5).first)
        #expect(abs(half.opacity - 0.5) < 0.01 && abs(half.frame.width - 50) < 1)
    }

    /// Bars learn their titles and buttons from their content. That comes before `onAppear`, so an endless animation started there leaves them alone.
    @Test func barsDontJoinTheFirstAnimation() {
        struct Page: View {
            @State private var isOn = false
            var body: some View {
                VStack {
                    NavigationStack { Color.clear.navigationTitle("Title").navigationBarTitleDisplayMode(.inline).toolbar { Button("Right") {} } }
                    Color.red.frame(width: 50, height: 50).opacity(isOn ? 0 : 1)
                        .onAppear { withAnimation(.linear(duration: 1).repeatForever()) { isOn = true } }
                    TabView { Color.clear.tabItem { Label("One", systemImage: "star") }; Color.clear.tabItem { Label("Two", systemImage: "person") } }.frame(height: 80)
                }
            }
        }
        let player = Player(phone(Page()))
        player.commit(at: 0)
        func strength(_ text: String, _ node: RenderNode, _ above: Double = 1) -> Double? {
            let now = above * node.opacity
            if case .text(let layout) = node.content, layout.string == text { return now }
            return node.children.lazy.compactMap { strength(text, $0, now) }.first
        }
        let half = player.animator.frame(at: 0.5)
        for text in ["Title", "Right", "One", "Two"] { #expect(strength(text, half) == 1, "\(text)") }
    }

    @Test func interruptionContinuesFromTheCurrentPlace() {
        let model = Model()
        struct Content: View { let model: Model; var body: some View { Color.red.frame(width: 10, height: 10).offset(x: model.other) } }
        let player = Player(host(10, 10, Content(model: model)))
        withAnimation(.linear(duration: 1)) { model.other = 100 }
        player.commit(at: 0)
        #expect(abs(player.color(0.5)[0].frame.minX - 50) < 1e-3)
        withAnimation(.linear(duration: 1)) { model.other = 0 }
        player.commit(at: 0.5)
        #expect(abs(player.color(0.5)[0].frame.minX - 50) < 1e-3)
        #expect(player.color(1.5)[0].frame.minX == 0)
    }

    @Test func animationModifierOnlyFollowsItsValue() {
        let model = Model()
        struct Content: View {
            let model: Model
            var body: some View { Color.red.frame(width: 10, height: 10).offset(x: model.isOn ? 100 : 0, y: model.other).animation(.linear(duration: 1), value: model.isOn) }
        }
        let player = Player(host(10, 10, Content(model: model)))
        model.other = 50
        player.commit(at: 0)
        #expect(!player.animator.isAnimating)
        model.isOn = true
        player.commit(at: 1)
        #expect(abs(player.color(1.5)[0].frame.minX - 50) < 1e-3)
        // A later change of something else must not pick the animation up again.
        model.other = 80
        player.commit(at: 3)
        #expect(!player.animator.isAnimating)
    }

    @Test func transactionOnlyFollowsItsValue() {
        let model = Model()
        struct Content: View {
            let model: Model
            var body: some View { Color.red.frame(width: 10, height: 10).offset(x: model.isOn ? 100 : 0, y: model.other).transaction(value: model.isOn) { $0.animation = .linear(duration: 1) } }
        }
        let player = Player(host(10, 10, Content(model: model)))
        model.other = 50
        player.commit(at: 0)
        #expect(!player.animator.isAnimating)
        model.isOn = true
        player.commit(at: 1)
        #expect(abs(player.color(1.5)[0].frame.minX - 50) < 1e-3)
    }

    /// animation(_:body:) moves what the body adds, and what is inside keeps the animation around it.
    @Test func animationForOneModifier() {
        let model = Model()
        struct Content: View {
            let model: Model
            var body: some View {
                Color.red.frame(width: model.isOn ? 100 : 50, height: 20)
                    .animation(.linear(duration: 2)) { $0.opacity(model.isOn ? 0.5 : 1) }
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        let player = Player(host(300, 20, Content(model: model)))
        model.isOn = true
        player.commit(at: 10)
        #expect(player.color(10)[0].frame.width == 100 && abs(player.color(10)[0].opacity - 1) < 1e-3)
        #expect(abs(player.color(11)[0].opacity - 0.75) < 1e-3)
        #expect(abs(player.color(12)[0].opacity - 0.5) < 1e-3)
        withAnimation(.linear(duration: 1)) { model.isOn = false }
        player.commit(at: 20)
        #expect(abs(player.color(20.5)[0].frame.width - 75) < 1e-3 && abs(player.color(20.5)[0].opacity - 0.625) < 1e-3)
    }

    @Test func transitions() {
        let model = Model()
        struct Content: View {
            let model: Model
            var body: some View { ZStack(alignment: .topLeading) { Color.clear; if model.isOn { Color.red.frame(width: 40, height: 40).transition(.move(edge: .leading).combined(with: .opacity)).padding(5) } } }
        }
        let player = Player(host(200, 200, Content(model: model)))
        withAnimation(.linear(duration: 1)) { model.isOn = true }
        player.commit(at: 0)
        #expect(player.color(0)[0].opacity == 0)
        let half = player.color(0.5)[0]
        #expect(abs(half.opacity - 0.5) < 1e-3 && abs(half.frame.minX - (5 - 20)) < 1e-3)
        #expect(player.color(1)[0].opacity == 1)
        // It leaves the view tree at once but stays in the drawing until it has faded.
        withAnimation(.linear(duration: 1)) { model.isOn = false }
        player.commit(at: 2)
        #expect(player.color(2)[0].opacity == 1)
        #expect(abs(player.color(2.5)[0].opacity - 0.5) < 1e-3)
        #expect(player.color(3).isEmpty && !player.animator.isAnimating)
    }

    @Test func endlessAnimationStopsAtTheNextChange() {
        let model = Model()
        struct Content: View { let model: Model; var body: some View { Color.red.frame(width: 10, height: 10).offset(x: model.other) } }
        let player = Player(host(10, 10, Content(model: model)))
        withAnimation(.linear(duration: 1).repeatForever()) { model.other = 100 }
        player.commit(at: 0)
        #expect(abs(player.color(5.25)[0].frame.minX - 75) < 1e-2)
        model.other = 0
        player.commit(at: 6)
        #expect(player.color(6.5)[0].frame.minX == 0 && !player.animator.isAnimating)
    }

    @Test func customShapesAnimateTheirData() {
        struct Bar: Shape {
            var amount: Double
            var animatableData: Double { get { amount } set { amount = newValue } }
            func path(in rect: CGRect) -> Path { Path(CGRect(x: 0, y: 0, width: rect.width * amount * amount, height: rect.height)) }
        }
        let model = Model()
        struct Content: View { let model: Model; var body: some View { Bar(amount: model.isOn ? 1 : 0).fill(.red) } }
        let player = Player(host(100, 10, Content(model: model)))
        withAnimation(.linear(duration: 1)) { model.isOn = true }
        player.commit(at: 0)
        var width: CGFloat = 0
        func walk(_ node: RenderNode) { if case .shape(let path, .color(let c), _) = node.content, c.red > 0.9 { width = path.boundingRect.width }; node.children.forEach(walk) }
        walk(player.animator.frame(at: 0.5))
        // A blend of the two paths would give 50.
        #expect(abs(width - 25) < 0.01)
        #expect(abs(Circle().trim(from: 0, to: 0.5).path(in: CGRect(x: 0, y: 0, width: 10, height: 10)).boundingRect.height - 5) < 0.1)
    }

    @Test func pushedScreenSlidesOverTheOneBehind() {
        struct Content: View {
            var body: some View { NavigationStack { VStack { Color.red.frame(width: 50, height: 50); NavigationLink("Go") { Color.red.frame(width: 60, height: 60) } } } }
        }
        let player = Player(phone(Content()))
        #expect(player.host.tap(player.host.element(label: "Go")))
        player.commit(at: 0)
        let start = player.color(0), middle = player.color(0.1)
        #expect(start.count == 2 && middle.count == 2)
        #expect(start[1].frame.minX > 402 && middle[1].frame.minX < start[1].frame.minX && middle[0].frame.minX < start[0].frame.minX)
        #expect(player.color(5).count == 1)
        #expect(player.host.tap(player.host.control(label: "Back")))
        player.commit(at: 6)
        #expect(player.color(6.1).count == 2)
        #expect(player.color(9).count == 1 && player.color(9)[0].frame.width == 50)
    }

    @Test func sheetSlidesUpAndDown() {
        struct Content: View {
            @State var isShown = false
            var body: some View { Button("Show") { isShown = true }.sheet(isPresented: $isShown) { VStack { Color.red.frame(width: 60, height: 60); Button("Hide") { isShown = false } } } }
        }
        let player = Player(phone(Content()))
        player.host.tap(player.host.element(label: "Show"))
        player.commit(at: 0)
        #expect(player.color(0)[0].frame.minY > 874)
        // The screen behind shrinks into a card gradually.
        func scale(_ time: Double) -> CGFloat {
            var result: CGFloat = 1
            func walk(_ node: RenderNode) { for case .scale(let x, _, _) in node.transforms { result = min(result, x) }; node.children.forEach(walk) }
            walk(player.animator.frame(at: time))
            return result
        }
        #expect(scale(0) == 1)
        let rest = player.color(5)[0].frame.minY
        #expect(rest < 874)
        player.host.tap(player.host.element(label: "Hide"))
        player.commit(at: 6)
        #expect(player.color(6)[0].frame.minY == rest && player.color(6.1)[0].frame.minY > rest)
        #expect(player.color(9).isEmpty)
    }

    @Test func sheetsFromABarShowWholeLabels() {
        struct Content: View {
            @State var isShown = false
            var body: some View {
                NavigationStack {
                    Text("Page").toolbar {
                        Button("Show") { isShown = true }.sheet(isPresented: $isShown) { Label { Color.red.frame(width: 60, height: 60) } icon: { Color.clear.frame(width: 5, height: 5) } }
                    }
                }
            }
        }
        let player = Player(phone(Content()))
        player.host.tap(player.host.element(label: "Show"))
        player.commit(at: 0)
        #expect(player.color(5).count == 1)
    }

    @Test func sheetsWithABackgroundSettle() {
        final class Counter { var updates = 0 }
        struct Page: View {
            let counter: Counter
            // Everything in the environment, so any change around the page counts
            @Environment(\.self) private var environment
            var body: some View { let _ = counter.updates += 1; let _ = environment.isEnabled; Color.red.frame(width: 60, height: 60).presentationBackground(isBlue ? Color.blue : .green); Button("Blue") { isBlue = true } }
            @State private var isBlue = false
        }
        struct Content: View {
            let counter: Counter
            @State var isShown = false
            var body: some View { Button("Show") { isShown = true }.sheet(isPresented: $isShown) { VStack { Page(counter: counter) } } }
        }
        let counter = Counter(), player = Player(phone(Content(counter: counter)))
        player.host.tap(player.host.element(label: "Show"))
        player.commit(at: 0)
        for _ in 0..<10 { _ = player.host.render() }
        let before = counter.updates
        for _ in 0..<10 { _ = player.host.render() }
        #expect(counter.updates == before && before < 8)
        func background() -> Bool {
            var found = false
            func walk(_ node: RenderNode) { if case .shape(_, .color(let color), _) = node.content, color.blue > 0.9, color.red < 0.2, node.frame.height > 400 { found = true }; node.children.forEach(walk) }
            walk(player.host.render())
            return found
        }
        #expect(!background())
        player.host.tap(player.host.element(label: "Blue"))
        #expect(background(), "a new background shows")
    }

    @Test func sheetsRestAtTheirHeights() {
        struct Content: View {
            @State var isShown = false
            @State var detent = PresentationDetent.medium
            var body: some View {
                Button("Show") { isShown = true }.sheet(isPresented: $isShown) {
                    Color.red.ignoresSafeArea().presentationDetents([.height(200), .medium, .large], selection: $detent)
                }
                Text(detent == .large ? "large" : detent == .medium ? "medium" : "small")
            }
        }
        let host = phone(VStack { Content() })
        func top() -> CGFloat {
            var found: CGFloat = -1
            func walk(_ node: RenderNode, _ y: CGFloat) {
                if case .shape(_, .color(let color), _) = node.content, color.red > 0.9, color.green < 0.4 { found = y + node.frame.minY }
                for child in node.children { walk(child, y + node.frame.minY) }
            }
            walk(host.render(), 0)
            return found
        }
        func drag(_ from: CGFloat, _ to: CGFloat, at time: Double) {
            host.touchBegan(at: CGPoint(x: 200, y: from), time: time)
            for i in 1...10 { host.touchMoved(at: CGPoint(x: 200, y: from + (to - from) * CGFloat(i) / 10), time: time + Double(i) / 10) }
            host.touchEnded(at: CGPoint(x: 200, y: to), time: time + 1.5)
            host.advance(to: time + 3)
        }
        host.tap(host.element(label: "Show"))
        // The large height is 768 here, from 10 below the top safe area down to the bottom one.
        #expect(abs(top() - (840 - 430)) < 0.4 && host.labels.contains("medium"))
        drag(430, 640, at: 1)
        #expect(top() == 640 && host.labels.contains("small"))
        drag(660, 90, at: 5)
        #expect(top() == 72 && host.labels.contains("large"))
        drag(90, 800, at: 10)
        #expect(top() == -1)
    }

    // MARK: Values and transitions of the app's own

    private struct Shift: ViewModifier, Animatable {
        var x: Double
        nonisolated var animatableData: Double { get { x } set { x = newValue } }
        func body(content: Content) -> some View { content.offset(x: x * x) }
    }
    @Test func animatableModifierRunsForEveryFrame() {
        let model = Model()
        struct Content: View { let model: Model; var body: some View { Color.red.frame(width: 10, height: 10).modifier(Shift(x: model.isOn ? 10 : 0)) } }
        let host = ViewHost(size: CGSize(width: 200, height: 200), rootView: Content(model: model))
        host.playsAnimatedValues = true
        func x(_ time: Double) -> CGFloat {
            host.advance(to: time)
            var found: CGFloat = 0
            func walk(_ node: RenderNode, _ x: CGFloat) {
                if case .shape = node.content, node.frame.width == 10 { found = x + node.frame.minX }
                node.children.forEach { walk($0, x + node.frame.minX) }
            }
            walk(host.render(at: time), 0)
            return found
        }
        let start = x(0)
        withAnimation(.linear(duration: 1)) { model.isOn = true }
        #expect(x(1) == start)
        // The body squares the value, which blending the final positions would not show.
        #expect(abs(x(1.5) - start - 25) < 0.01)
        #expect(host.isAdvancing)
        #expect(abs(x(2) - start - 100) < 0.01)
        #expect(!host.isAdvancing)
        // Without a host that plays them, values arrive at once.
        host.playsAnimatedValues = false
        withAnimation(.linear(duration: 1)) { model.isOn = false }
        #expect(x(3) == start)
    }
    private struct Away: ViewModifier { let isAway: Bool; func body(content: Content) -> some View { content.offset(x: isAway ? 80 : 0).opacity(isAway ? 0 : 1) } }
    @Test func customTransitionBlendsItsTwoStates() {
        struct Example: View {
            let model: Model
            var body: some View { ZStack { if model.isOn { Color.red.frame(width: 10, height: 10).transition(.modifier(active: Away(isAway: true), identity: Away(isAway: false))) } }.frame(width: 100, height: 100) }
        }
        let model = Model(), player = Player(ViewHost(size: CGSize(width: 200, height: 200), rootView: Example(model: model)))
        withAnimation(.linear(duration: 1)) { model.isOn = true }
        player.commit(at: 0)
        let half = player.color(0.5), end = player.color(1)
        #expect(half.count == 1 && end.count == 1)
        #expect(abs(half[0].opacity - 0.5) < 0.01)
        #expect(abs(half[0].frame.minX - end[0].frame.minX - 40) < 0.01)
        withAnimation(.linear(duration: 1)) { model.isOn = false }
        player.commit(at: 2)
        #expect(abs((player.color(2.25).first?.frame.minX ?? 0) - end[0].frame.minX - 20) < 0.01)
        #expect(player.color(3.1).isEmpty)
    }
    /// The views have left by then, but the transition lays them out again with another size for each frame.
    @Test func whatReadsItsSizeIsDrawnWhileItLeaves() {
        struct Wider: ViewModifier, Animatable {
            var animatableData: Double
            func body(content: Content) -> some View { content.frame(width: 50 + animatableData * 50, height: 100) }
        }
        struct Example: View {
            let model: Model
            var body: some View {
                ZStack {
                    if model.isOn {
                        GeometryReader { place in ScrollView { Color.red.frame(width: place.size.width, height: 40).animation(.linear, value: place.size.width) } }
                            .transition(.modifier(active: Wider(animatableData: 0), identity: Wider(animatableData: 1)))
                    }
                }.frame(width: 100, height: 100)
            }
        }
        let model = Model(), player = Player(ViewHost(size: CGSize(width: 200, height: 200), rootView: Example(model: model)))
        model.isOn = true
        player.commit(at: 0)
        #expect(player.color(0.1).count == 1)
        withAnimation(.linear(duration: 1)) { model.isOn = false }
        player.commit(at: 1)
        for part in 1...9 { #expect(player.color(1 + Double(part) / 10).count == 1) }
        #expect(player.color(2.1).isEmpty)
    }
    private struct Dots: ViewModifier {
        var progress: Double
        func body(content: Content) -> some View { content.visualEffect { [progress] view, proxy in view.layerEffect(ShaderLibrary.dots(.float2(proxy.size), .float(progress), .color(.red)), maxSampleOffset: .zero) } }
    }
    @Test func numbersForShadersAnimate() {
        struct Example: View {
            let model: Model
            var body: some View {
                VStack {
                    if model.isOn { Color.red.frame(width: 10, height: 10).transition(.modifier(active: Dots(progress: 0), identity: Dots(progress: 1))) }
                    Color.blue.frame(width: 20, height: 20).colorEffect(ShaderLibrary.wave(.float(model.other), .floatArray([Float(model.other)]), .color(model.isOn ? .white : .black)))
                }
            }
        }
        let model = Model(), player = Player(ViewHost(size: CGSize(width: 200, height: 200), rootView: Example(model: model)))
        func value(_ name: String, _ index: Int, _ time: Double) -> Float? {
            func all(_ node: RenderNode) -> [ShaderEffect] { node.shaders + node.children.flatMap(all) }
            guard case .floats(let v)? = all(player.animator.frame(at: time)).first(where: { $0.shader.name == name })?.shader.values[index] else { return nil }
            return v[0]
        }
        withAnimation(.linear(duration: 1)) { model.isOn = true; model.other = 8 }
        player.commit(at: 0)
        #expect(abs((value("dots", 1, 0.25) ?? 0) - 0.25) < 0.01 && value("dots", 0, 0.25) == 10)
        #expect(abs((value("wave", 0, 0.25) ?? 0) - 2) < 0.01)
        func all(_ node: RenderNode) -> [ShaderEffect] { node.shaders + node.children.flatMap(all) }
        let wave = all(player.animator.frame(at: 0.21)).first { $0.shader.name == "wave" }?.shader.values
        #expect(wave?[1] == .array([8]), "arrays jump")
        if case .colors(let c)? = wave?[2] { #expect(abs(c[0].red * 255 - 127) < 1, "colors mix in linear light") } else { Issue.record("no color") }
        #expect(value("dots", 1, 1.1) == 1 && value("wave", 0, 1.1) == 8)
    }
    /// As packages such as Pow write them: the body of an animatable modifier runs for each frame, and masks move too.
    @Test func transitionsOfAnimatableModifiers() {
        struct Slats: Shape {
            let open: Double
            func path(in rect: CGRect) -> Path { Path(CGRect(x: 0, y: 0, width: rect.width * open, height: rect.height)) }
        }
        struct Steps: ViewModifier, Animatable {
            var animatableData: Double
            func body(content: Content) -> some View {
                content.opacity(animatableData * animatableData).mask { Slats(open: animatableData) }
                    .overlay { if animatableData > 0.4, animatableData < 0.6 { Color.green.frame(width: 7, height: 7) } }
            }
        }
        struct Reveal: ViewModifier {
            let part: Double
            func body(content: Content) -> some View { content.mask { Color.black.frame(width: 100 * part, height: 20) } }
        }
        struct Example: View {
            let model: Model, transition: AnyTransition
            var body: some View { ZStack { if model.isOn { Color.red.frame(width: 100, height: 20).transition(transition) } } }
        }
        func look(_ transition: AnyTransition, _ part: Double, isLeaving: Bool) -> (opacity: Double, mask: CGFloat, hasMark: Bool) {
            let model = Model(); model.isOn = isLeaving
            let player = Player(ViewHost(size: CGSize(width: 200, height: 200), rootView: Example(model: model, transition: transition)))
            withAnimation(.linear(duration: 1)) { model.isOn.toggle() }
            player.commit(at: 0)
            var result = (opacity: 0.0, mask: CGFloat(-1), hasMark: false)
            func walk(_ node: RenderNode, _ opacity: Double) {
                let opacity = opacity * node.opacity
                if case .shape(let path, .color(let c), _) = node.content {
                    if c.red > 0.9, node.frame.width == 100 { result.opacity = opacity }
                    if path.boundingRect.width == 7 { result.hasMark = true }
                }
                func width(_ node: RenderNode) -> CGFloat? {
                    if case .shape(let path, _, _) = node.content { return path.boundingRect.width }
                    return node.children.lazy.compactMap(width).first
                }
                if let mask = node.mask, let w = mask.lazy.compactMap(width).first { result.mask = w }
                node.children.forEach { walk($0, opacity) }
            }
            walk(player.animator.frame(at: part), 1)
            return result
        }
        for isLeaving in [false, true] {
            let half = look(.modifier(active: Steps(animatableData: 0), identity: Steps(animatableData: 1)), 0.5, isLeaving: isLeaving)
            // With an animation of its own, twice as long, in one half of a transition inside another one
            let slow = AnyTransition.modifier(active: Steps(animatableData: 0).transaction { $0.animation = .linear(duration: 2) }, identity: Steps(animatableData: 1).transaction { $0.animation = .linear(duration: 2) })
            let own = look(isLeaving ? .asymmetric(insertion: .opacity.animation(.linear(duration: 9)), removal: .asymmetric(insertion: .identity, removal: slow)) : .asymmetric(insertion: slow, removal: .opacity), 1, isLeaving: isLeaving)
            #expect(own.hasMark && abs(own.opacity - 0.25) < 0.01, "\(own)")
            #expect(look(.modifier(active: Steps(animatableData: 0).concat(Reveal(part: 1)), identity: Steps(animatableData: 1).concat(Reveal(part: 1))), 0.5, isLeaving: isLeaving).hasMark)
            #expect(abs(half.opacity - 0.25) < 1e-3 && abs(half.mask - 50) < 1e-3 && half.hasMark, "\(half)")
            let early = look(.modifier(active: Steps(animatableData: 0), identity: Steps(animatableData: 1)), 0.3, isLeaving: isLeaving)
            #expect(abs(early.mask - (isLeaving ? 70 : 30)) < 1e-3 && !early.hasMark, "\(early)")
            #expect(abs(look(.modifier(active: Reveal(part: 0), identity: Reveal(part: 1)), 0.25, isLeaving: isLeaving).mask - (isLeaving ? 75 : 25)) < 1e-3, "other modifiers move by their ends")
        }
    }
    /// The numbers were read on iOS 18.0, a third of the way.
    @Test func colorsMixInOklab() {
        let pairs: [(Color, Color, [Int])] = [
            (.black, .white, [54, 54, 54]), (Color(red: 1, green: 0, blue: 0), Color(red: 0, green: 1, blue: 0), [229, 135, 0]),
            (Color(red: 1, green: 0, blue: 0), Color(red: 0, green: 0, blue: 1), [179, 79, 128]), (Color(white: 0.2), Color(white: 0.8), [98, 98, 98]),
            (Color(.displayP3, red: 1, green: 0, blue: 0), Color(.displayP3, red: 0, green: 1, blue: 0), [237, 134, 0]),
        ]
        struct Example: View {
            let model: Model, from: Color, to: Color
            var body: some View { Rectangle().fill(model.isOn ? to : from).frame(width: 20, height: 20) }
        }
        func third(_ from: Color, _ to: Color) -> Color.Resolved? {
            let model = Model(), player = Player(ViewHost(size: CGSize(width: 200, height: 200), rootView: Example(model: model, from: from, to: to)))
            withAnimation(.linear(duration: 1)) { model.isOn = true }
            player.commit(at: 0)
            func all(_ node: RenderNode) -> [Color.Resolved] {
                var found = node.children.flatMap(all)
                if case .shape(_, .color(let c), _) = node.content, node.frame.width == 20 { found.append(c) }
                return found
            }
            return all(player.animator.frame(at: 85 / 255)).first
        }
        for (from, to, wanted) in pairs {
            let c = third(from, to), read = [c?.red, c?.green, c?.blue].map { Int((min(max($0 ?? -1, 0), 1) * 255).rounded()) }
            #expect(zip(read, wanted).allSatisfy { abs($0 - $1) <= 2 }, "\(read), not \(wanted)")
        }
        for clear in [Color.clear, .black.opacity(0)] {
            let c = third(clear, .white)
            #expect(abs((c?.opacity ?? 0) - 1 / 3) < 0.01 && (c?.red ?? 0) > 0.99, "a color fades in from clear as itself")
        }
    }
    /// As the package Inferno writes its transitions: the old view waits under the new one.
    @Test func oneSidedShaderTransitions() {
        struct Example: View {
            let model: Model
            static let dots = AnyTransition.asymmetric(insertion: .modifier(active: Dots(progress: 0), identity: Dots(progress: 1)), removal: .scale(scale: 1 + Double.ulpOfOne))
            var body: some View {
                VStack {
                    if model.isOn { Color.red.frame(width: 10, height: 10).opacity(1).drawingGroup().transition(Self.dots) } else { Color.blue.frame(width: 10, height: 10).opacity(1).drawingGroup().transition(Self.dots) }
                    Button("Toggle") {}
                }
            }
        }
        let model = Model(), player = Player(ViewHost(size: CGSize(width: 200, height: 200), rootView: Example(model: model)))
        func values(_ time: Double) -> [Float] {
            func all(_ node: RenderNode) -> [Float] { node.shaders.compactMap { if case .floats(let v) = $0.shader.values[1] { v[0] } else { nil } } + node.children.flatMap(all) }
            return all(player.animator.frame(at: time))
        }
        #expect(values(0) == [1])
        withAnimation(.linear(duration: 1)) { model.isOn = true }
        player.commit(at: 0)
        #expect(values(0.25) == [1, 0.25])
        #expect(values(1.1) == [1])
    }
    /// As the package Pow writes its rings: they come in without withAnimation, and the modifier around them animates them.
    @Test func ringsFromAnAnimatedModifier() {
        struct Ring: ViewModifier, Animatable {
            var animatableData: CGFloat
            var done: () -> Void = {}
            func body(content: Content) -> some View {
                content.background { Capsule().inset(by: -animatableData * 100).fill(.pink).opacity(0.33 - asin(.pi * Double(animatableData) / 2)) }
                    .animation(nil, value: animatableData)
                    .onChange(of: animatableData == 1) { if $0 { done() } }
            }
        }
        struct Rings: ViewModifier {
            let model: Model
            func body(content: Content) -> some View {
                content.background {
                    GeometryReader { _ in
                        ZStack {
                            ForEach(model.isOn ? [1] : [], id: \.self) { _ in
                                Capsule().fill(.clear).transition(.asymmetric(insertion: .modifier(active: Ring(animatableData: 0), identity: Ring(animatableData: 1) { model.other = 9 }), removal: .identity))
                            }
                        }.compositingGroup()
                    }
                }
            }
        }
        struct Erased: ViewModifier { let inside: (Content) -> AnyView; func body(content: Content) -> AnyView { inside(content) } }
        struct Example: View {
            let model: Model
            var body: some View { let rings = Rings(model: model); Color.blue.frame(width: 40, height: 20).modifier(Erased { AnyView($0.modifier(rings)) }.animation(.linear(duration: 4))) }
        }
        let model = Model(), player = Player(ViewHost(size: CGSize(width: 200, height: 200), rootView: Example(model: model)))
        func pink(_ time: Double) -> [(Double, Double)] {
            func all(_ node: RenderNode, _ opacity: Double) -> [(Double, Double)] {
                let own = opacity * node.opacity
                var wide: [(Double, Double)] = []
                if case .shape(let path, _, _) = node.content, path.boundingRect.width > 41, path.boundingRect.width < 199 { wide = [(path.boundingRect.width, own)] }
                return wide + node.children.flatMap { all($0, own) }
            }
            return all(player.animator.frame(at: time), 1)
        }
        model.isOn = true
        player.commit(at: 0)
        let early = pink(0.4)
        #expect(early.contains { abs($0.0 - 60) < 1 && abs($0.1 - 0.17) < 0.02 }, "\(early)")
        _ = player.animator.frame(at: 4.1)
        player.commit(at: 4.1)
        #expect(model.other == 9, "it says when it is in place")
    }
    /// As the package Pow writes its shine: data of its own, moved by the animation of the modifier or view around it.
    @Test func animatableDataFollowsTheAnimationAroundIt() {
        struct Bar: ViewModifier, Animatable {
            var animatableData: CGFloat
            func body(content: Content) -> some View { content.overlay { GeometryReader { _ in Color.red.frame(width: 100 * animatableData, height: 5) } }.animation(nil, value: animatableData) }
        }
        struct Example: View {
            let model: Model, kind: Int
            var body: some View {
                let blue = Color.blue.frame(width: 100, height: 20), bar = Bar(animatableData: model.isOn ? 1 : 0)
                switch kind {
                case 0: blue.modifier(bar.animation(.linear(duration: 1)))
                case 1: blue.modifier(bar).animation(.linear(duration: 1))
                case 2: blue.modifier(bar).transaction { $0.animation = $0.animation?.speed(0.5) }
                default: blue.animation(.linear(duration: 9)) { $0.modifier(bar) }.animation(.linear(duration: 1))
                }
            }
        }
        for (kind, wanted) in [(0, 50.0), (1, 50), (2, 25), (3, 500 / 90)] {
            let model = Model(), host = ViewHost(size: CGSize(width: 200, height: 200), rootView: Example(model: model, kind: kind)), animator = Animator()
            host.playsAnimatedValues = true
            animator.update(host.render(at: 0), animation: nil, at: 0)
            if kind == 2 { withAnimation(.linear(duration: 1)) { model.isOn = true } } else { model.isOn = true }
            for time in [0, 0.5] { host.advance(to: time); animator.update(host.render(at: time), animation: host.animation, at: time) }
            func red(_ node: RenderNode) -> [Double] { var found = node.children.flatMap(red); if case .shape(_, .color(let c), _) = node.content, c.red > 0.9, c.green < 0.5 { found.append(node.frame.width) }; return found }
            let width = red(animator.frame(at: 0.5)).first ?? -1
            #expect(abs(width - wanted) < 1, "kind \(kind): \(width)")
        }
    }
    /// A field in a box that moves, with an effect that has its own animation, stays in its box.
    @Test func placesDontFollowAModifiersOwnAnimation() {
        for kind in 0..<3 {
            struct Content: View {
                let model: Model, kind: Int
                var body: some View {
                    let box = Color.red.frame(width: 20, height: 10)
                    VStack(spacing: 0) {
                        Color.clear.frame(height: model.other)
                        switch kind {
                        case 0: box.modifier(_ScaleEffect(scale: CGSize(width: 1, height: 1)).animation(nil))
                        case 1: box.modifier(_ScaleEffect(scale: CGSize(width: 1, height: 1)).animation(.linear(duration: 4)))
                        default: box.animation(nil) { $0.opacity(0.9) }
                        }
                    }
                }
            }
            let model = Model(), player = Player(ViewHost(size: CGSize(width: 100, height: 300), rootView: Content(model: model, kind: kind).frame(maxHeight: .infinity, alignment: .top)))
            func top(_ node: RenderNode, _ y: Double = 0) -> [Double] { var out = node.children.flatMap { top($0, y + node.frame.minY) }; if case .shape(_, .color(let c), _) = node.content, c.red > 0.9, c.green < 0.5 { out.append(y + node.frame.minY) }; return out }
            withAnimation(.linear(duration: 1)) { model.other = 100 }
            player.commit(at: 0)
            let y = top(player.animator.frame(at: 0.5)).first ?? -1
            #expect(abs(y - 50) < 1, "kind \(kind): \(y)")
        }
    }
    @Test func numbersRollDigitByDigit() {
        struct Content: View { let model: Model; var body: some View { Text(verbatim: String(Int(model.other))).contentTransition(.numericText(value: model.other)) } }
        let model = Model()
        model.other = 41
        let player = Player(ViewHost(size: CGSize(width: 200, height: 200), rootView: Content(model: model)))
        func texts(_ time: Double) -> [String] {
            var found: [String] = []
            func walk(_ node: RenderNode) { if case .text(let text) = node.content { found.append(text.string) }; node.children.forEach(walk) }
            walk(player.animator.frame(at: time))
            return found
        }
        withAnimation { model.other = 42 }
        player.commit(at: 0)
        #expect(texts(0.1).sorted() == ["1", "2", "4"])
        #expect(texts(3) == ["4", "2"])
        #expect(player.host.accessibilityElements().map(\.label) == ["42"])
    }
    @Test func springsAndCurves() {
        for spring in [Spring(duration: 1, bounce: 0), Spring(duration: 1, bounce: 0.3), Spring(response: 0.6, dampingRatio: 2)] {
            for t in [0.1, 0.4, 0.9] { #expect(abs(spring.value(target: 1.0, time: t) - Animation.spring(spring).progress(at: t)) < 1e-9) }
        }
        #expect(abs(UnitCurve.easeInOut.value(at: 0.5) - 0.5) < 1e-6)
        #expect(abs(UnitCurve.easeIn.inverse.value(at: UnitCurve.easeIn.value(at: 0.3)) - 0.3) < 1e-6)
    }

    /// Apple's sheets, covers, alerts and choices, frame by frame: springs without a bounce, at 18 and 22.5.
    @Test func presentationsMoveAsOnIOS() {
        struct Page: View { let model: Model, kind: Int
            var body: some View {
                Color.clear
                    .fullScreenCover(isPresented: Binding { kind == 0 && model.isOn } set: { _ in }) { Text("Here") }
                    .confirmationDialog("Which", isPresented: Binding { kind == 1 && model.isOn } set: { _ in }, titleVisibility: .visible) { Button("Here") {}; Button("Two") {} }
            }
        }
        for (kind, w) in [(0, 18.0), (1, 22.5)] {
            let model = Model(), player = Player(phone(Page(model: model, kind: kind)))
            model.isOn = true
            player.commit(at: 1)
            func top(_ time: Double) -> CGFloat? {
                var found: CGFloat?
                func walk(_ node: RenderNode, _ y: CGFloat) {
                    if case .text(let text) = node.content, text.string == "Here" { found = found ?? y + node.frame.minY }
                    node.children.forEach { walk($0, y + node.frame.minY) }
                }
                walk(player.animator.frame(at: time), 0)
                return found
            }
            let times = [0, 0.05, 0.1, 0.2, 3], tops = times.map { top(1 + $0)! }, end = tops[4], start = tops[0] - end
            #expect(kind == 0 ? abs(start - 874) < 1 : start > 180 && start < 320, "\(start)")
            for (t, y) in zip(times, tops) where t > 0 && t < 1 { #expect(abs((y - end) / start - (1 + w * t) * exp(-w * t)) < 0.01, "\(kind) \(t): \(tops)") }
        }
    }
    @Test(arguments: [18, 27]) func rowsMoveAtTheListsPace(ios: Int) throws {
        struct Page: View { let model: Model
            var body: some View { List { if model.isOn { Text("New") }; Text("Old").opacity(model.isOn ? 0.5 : 1) } }
        }
        let model = Model(), player = Player(phone(Page(model: model), ios: ios))
        withAnimation(.linear(duration: 2)) { model.isOn = true }
        player.commit(at: 1)
        func old(_ time: Double) -> (y: CGFloat, opacity: Double)? {
            var found: (CGFloat, Double)?
            func walk(_ node: RenderNode, _ y: CGFloat, _ opacity: Double) {
                if case .text(let text) = node.content, text.string == "Old" { found = (y + node.frame.minY, opacity * node.opacity) }
                node.children.forEach { walk($0, y + node.frame.minY, opacity * $0.opacity) }
            }
            walk(player.animator.frame(at: time), 0, 1)
            return found
        }
        let start = try #require(old(1)), middle = try #require(old(1.15)), late = try #require(old(1.6)), end = try #require(old(4))
        let way = end.y - start.y, part = (middle.y - start.y) / way
        #expect(way > 40 && abs(late.y - end.y) < 0.2)
        // An angular frequency of 21 without a bounce, or half of an even curve.
        #expect(abs(part - (ios == 27 ? 1 - (1 + .pi) * exp(-.pi) : 0.5)) < 0.01, "\(part)")
        // What is in the row goes on with the app's animation.
        #expect(late.opacity > 0.5 && late.opacity < 0.95 && start.opacity > end.opacity)
    }
    /// The numbers are read off Apple's recording of test app 11: the top of the sheet, and the top and side of the screen behind it.
    @Test(arguments: [(323, 13, 4.67), (231, 29, 9.67), (121, 49, 14.0)]) func screensSinkBackWithTheFinger(top: Double, down: Double, side: Double) throws {
        struct Page: View { var body: some View { Color.red.sheet(isPresented: .constant(true)) { Text("Here").frame(maxWidth: .infinity, maxHeight: .infinity).presentationDetents([.medium, .large]) } } }
        var environment = EnvironmentValues()
        environment.systemVersion = 18
        let h = ViewHost(size: CGSize(width: 393, height: 852), safeAreaInsets: EdgeInsets(top: 59, leading: 0, bottom: 34, trailing: 0), environment: environment, rootView: Page())
        func card() -> CGRect? {
            func find(_ node: RenderNode, _ y: CGFloat) -> CGRect? {
                if case .scale(let x, _, .top)? = node.transforms.first, node.frame.width == 393, node.clip != nil { return CGRect(x: 393 * (1 - x) / 2, y: y + node.frame.minY, width: 0, height: 0) }
                for child in node.children { if let found = find(child, y + node.frame.minY) { return found } }
                return nil
            }
            return find(h.render(), 0)
        }
        #expect(card()?.origin == .zero)
        // At medium height, the sheet begins at 396.
        h.touchBegan(at: CGPoint(x: 200, y: 450), time: 1)
        for step in 1...10 { h.touchMoved(at: CGPoint(x: 200, y: 450 - (396 - top) * Double(step) / 10), time: 1 + Double(step) / 10) }
        let place = try #require(card())
        #expect(abs(place.minY - down) < 2.5 && abs(place.minX - side) < 0.7, "\(place)")
        h.touchEnded(at: CGPoint(x: 200, y: 200), time: 5)
        h.advance(to: 9)
        #expect(card().map { [0, 59].contains($0.minY) } == true)
    }
    /// Measured on iOS: in half a second it grows by 7 percent, and by 13 once the menu is open.
    @Test(arguments: [18, 27]) func heldViewsGrowBeforeTheirMenuOpens(ios: Int) throws {
        let h = phone(Color.teal.frame(width: 200, height: 120).contextMenu { Button("Copy") {} }, ios: ios), middle = CGPoint(x: 201, y: 450)
        func scales(_ node: RenderNode) -> [CGFloat] {
            node.transforms.compactMap { if case .scale(let x, _, _) = $0, x != 1 { x } else { nil } } + node.children.flatMap(scales)
        }
        #expect(scales(h.update()).isEmpty)
        h.touchBegan(at: middle, time: 0)
        h.advance(to: 0.05)
        #expect(scales(h.update()).isEmpty)
        h.advance(to: 0.15)
        #expect(scales(h.update()) == [1.07])
        h.touchMoved(at: CGPoint(x: 201, y: 500), time: 0.2)
        #expect(scales(h.update()).isEmpty)
        h.touchEnded(at: CGPoint(x: 201, y: 500), time: 0.3)
        h.touchBegan(at: middle, time: 1)
        h.advance(to: 1.2)
        #expect(scales(h.update()) == [1.07])
        h.advance(to: 1.6)
        #expect(h.element(label: "Copy") != nil)
        #expect(scales(h.update()).contains { abs($0 - 1.13) < 0.001 })
        #expect(!scales(h.update()).contains(1.07))
    }
    /// On iOS 27 a sheet is glass until halfway to its full height, and then turns solid by itself.
    @Test func sheetsTurnSolidHalfwayUp() throws {
        struct Page: View { @State var isShown = true; var body: some View { Color.clear.sheet(isPresented: $isShown) { Text("In").presentationDetents([.medium, .large]) } } }
        let h = phone(Page(), ios: 27)
        func solid() -> Double {
            var most = 0.0
            func walk(_ node: RenderNode, _ opacity: Double) {
                let opacity = opacity * node.opacity
                if case .shape(_, .color(let c), _) = node.content, c.red == 1, c.green == 1, c.blue == 1, node.frame.width > 350, node.frame.height > 300, node.frame.height < 830 { most = max(most, opacity * Double(c.opacity)) }
                node.children.forEach { walk($0, opacity) }
            }
            walk(h.update(), 1)
            return most
        }
        #expect(solid() == 0)
        h.touchBegan(at: CGPoint(x: 200, y: 470), time: 0)
        h.touchMoved(at: CGPoint(x: 200, y: 350), time: 0.3)
        #expect(solid() == 0)
        h.touchMoved(at: CGPoint(x: 200, y: 220), time: 0.6)
        #expect(solid() == 1)
    }
    /// On iOS 18 an open submenu goes into the button by itself, faster than the menu below it would take it there.
    @Test func submenusCloseIntoTheButton() throws {
        struct Page: View {
            var body: some View { Menu("Open") { Button("One") {}; Button("Two") {}; Menu("More") { Button("Inner") {}; Button("Last") {} } }.frame(maxHeight: .infinity, alignment: .top) }
        }
        let h = phone(Page(), ios: 18), player = Player(h)
        func tap(_ label: String, at time: Double) throws { h.tap(try #require(h.element(label: label))); player.commit(at: time) }
        func top(of text: String, _ time: Double) -> CGFloat? {
            func find(_ node: RenderNode, _ y: CGFloat) -> CGFloat? {
                if case .text(let t) = node.content, t.string == text { return y + node.frame.minY }
                for child in node.children.reversed() { if let found = find(child, y + node.frame.minY) { return found } }
                return nil
            }
            return find(player.animator.frame(at: time), 0)
        }
        try tap("Open", at: 1)
        try tap("More", at: 3)
        // The submenu unrolls from the row that was tapped: its rows stay in place, and more of them shows.
        func shown(_ time: Double) -> CGFloat? {
            func has(_ node: RenderNode, _ label: String) -> Bool { if case .text(let text) = node.content, text.string == label { return true }; return node.children.contains { has($0, label) } }
            var least: CGFloat?
            func walk(_ node: RenderNode) {
                if let clip = node.clip, node.frame.height > 50, node.frame.height < 300, has(node, "Last"), !has(node, "One") { least = min(least ?? .infinity, clip.boundingRect.height) }
                node.children.forEach(walk)
            }
            walk(player.animator.frame(at: time))
            return least
        }
        let early = try #require(shown(3.02)), half = try #require(shown(3.1)), full = try #require(shown(5))
        #expect(early < half - 10 && half < full, "\(early) \(half) \(full)")
        let one = try #require(top(of: "One", 5)), open = try #require(top(of: "Inner", 5))
        try tap("Inner", at: 6)
        let later = try #require(top(of: "Inner", 6.1))
        #expect(abs(try #require(top(of: "One", 6.1)) - one) < 1)
        #expect(later < open - 20)
        #expect(top(of: "Inner", 8) == nil)
    }
    /// On glass, an open submenu goes along in the drop of its menu: it shrinks as a whole, without glass of its own.
    @Test func submenusCloseInTheDropOfTheirMenu() throws {
        struct Page: View {
            var body: some View { Menu("Open") { Button("One") {}; Button("Two") {}; Menu("More") { Button("Inner") {}; Button("Last") {} } }.frame(maxHeight: .infinity, alignment: .top) }
        }
        let h = phone(Page(), ios: 27), player = Player(h)
        func tap(_ label: String, at time: Double) throws { h.tap(try #require(h.element(label: label))); player.commit(at: time) }
        /// How large and how visible the glass and the text of the submenu are.
        func look(_ time: Double) -> (glass: Double, text: Double, scale: CGFloat)? {
            func has(_ node: RenderNode, _ label: String) -> Bool { if case .text(let text) = node.content, text.string == label { return true }; return node.children.contains { has($0, label) } }
            func find(_ node: RenderNode, _ opacity: Double, _ scale: CGFloat) -> (glass: Double, text: Double, scale: CGFloat)? {
                var scale = scale
                for case .scale(let x, _, _) in node.transforms { scale *= x }
                let opacity = opacity * node.opacity
                if let first = node.children.first, case .glass = first.content, has(node, "Last"), !has(node, "One") { return (opacity * first.opacity, opacity, scale) }
                for child in node.children.reversed() { if let found = find(child, opacity, scale) { return found } }
                return nil
            }
            return find(player.animator.frame(at: time), 1, 1)
        }
        try tap("Open", at: 1)
        try tap("More", at: 3)
        let open = try #require(look(5))
        #expect(open.glass == 1 && open.scale > 0.99)
        try tap("Inner", at: 6)
        let early = try #require(look(6.05)), later = try #require(look(6.1))
        #expect(early.scale < 0.95 && early.glass > 0.3 && early.text == 1, "\(early)")
        #expect(later.scale < early.scale - 0.1 && later.glass < 0.1 && later.text > 0.9, "\(later)")
        #expect(look(8) == nil)
    }
    @Test func lastRowsOfMenusComeLater() throws {
        struct Page: View { var body: some View { Menu("Open") { Button("One") {}; Button("Two") {}; Button("Three") {} }.frame(maxHeight: .infinity, alignment: .top) } }
        let h = phone(Page()), player = Player(h)
        let button = try #require(h.element(label: "Open")).frame
        h.tap(at: CGPoint(x: button[0] + 5, y: button[1] + 5))
        player.commit(at: 1)
        // How much of the menu's panel its clip leaves over.
        func shown(_ time: Double) -> CGFloat? {
            func has(_ node: RenderNode) -> Bool { if case .text(let text) = node.content, text.string == "Three" { return true }; return node.children.contains(where: has) }
            var least: CGFloat?
            func walk(_ node: RenderNode) {
                if let clip = node.clip, node.frame.height > 100, node.frame.height < 300, has(node) { least = min(least ?? 2, clip.boundingRect.height / node.frame.height) }
                node.children.forEach(walk)
            }
            walk(player.animator.frame(at: time))
            return least
        }
        let early = try #require(shown(1.03)), later = try #require(shown(1.1)), end = try #require(shown(4))
        #expect(early < 0.7 && early < later && later < 1 && abs(end - 1) < 0.01, "\(early) \(later) \(end)")
    }
    @Test(arguments: [(18, 18.0), (27, 22)]) func pagesMoveAsOnIOS(ios: Int, w: Double) {
        struct Page: View { let model: Model
            var body: some View { NavigationStack { Color.clear.navigationDestination(isPresented: Binding { model.isOn } set: { _ in }) { Text("Here") } } }
        }
        let model = Model(), player = Player(phone(Page(model: model), ios: ios))
        model.isOn = true
        player.commit(at: 1)
        func leading(_ time: Double) -> CGFloat? {
            var found: CGFloat?
            func walk(_ node: RenderNode, _ x: CGFloat) {
                if case .text(let text) = node.content, text.string == "Here" { found = found ?? x + node.frame.minX }
                node.children.forEach { walk($0, x + node.frame.minX) }
            }
            walk(player.animator.frame(at: time), 0)
            return found
        }
        let times = [0, 0.05, 0.1, 0.2, 3], places = times.map { leading(1 + $0)! }, end = places[4], way = places[0] - end
        #expect(abs(way - 402) < 1)
        for (t, x) in zip(times, places) where t > 0 && t < 1 { #expect(abs((x - end) / way - (1 + w * t) * exp(-w * t)) < 0.01, "\(t): \(places)") }
    }
    /// Buttons fade in place, the title comes part of the way, and the large title turns into the back button's label. Fitted to a recording.
    @Test func barsStayWhilePagesMove() {
        struct Page: View { let model: Model
            var body: some View {
                NavigationStack {
                    List { Text("Row") }.navigationTitle("Contacts").toolbar { Button("Hide") {} }
                        .navigationDestination(isPresented: Binding { model.isOn } set: { _ in }) { Text("Here").navigationTitle("Ada").navigationBarTitleDisplayMode(.inline) }
                }
            }
        }
        let model = Model(), player = Player(phone(Page(model: model), ios: 18))
        /// Middle, height and strength of each drawing of a text.
        func find(_ string: String, _ time: Double) -> [(x: CGFloat, y: CGFloat, strength: Double, scale: CGFloat)] {
            var found: [(x: CGFloat, y: CGFloat, strength: Double, scale: CGFloat)] = []
            func walk(_ node: RenderNode, _ origin: CGPoint, _ opacity: Double, _ scale: CGFloat) {
                let origin = CGPoint(x: origin.x + node.frame.minX, y: origin.y + node.frame.minY), opacity = opacity * node.opacity
                var scale = scale
                for case .scale(let x, _, _) in node.transforms { scale *= x }
                if case .text(let text) = node.content, text.string == string { found.append((origin.x + node.frame.width / 2, origin.y + node.frame.height / 2, opacity, scale)) }
                node.children.forEach { walk($0, origin, opacity, scale) }
            }
            walk(player.animator.frame(at: time), .zero, 1, 1)
            return found
        }
        let hide = find("Hide", 0)[0], large = find("Contacts", 0)[0]
        model.isOn = true
        player.commit(at: 1)
        let way = (1 + 18 * 0.1) * exp(-1.8), titles = find("Contacts", 1.1), title = find("Ada", 1.1)[0], fading = find("Hide", 1.1)[0]
        #expect(abs(fading.x - hide.x) < 0.1 && abs(fading.strength - way) < 0.01)
        #expect(titles.count == 2 && abs(titles[0].strength + titles[1].strength - 1) < 0.01 && titles[0].scale < 1 && titles[1].scale > 1, "\(titles)")
        let end = find("Contacts", 4)[0], ada = find("Ada", 4)[0]
        #expect(end.y < large.y - 30 && end.strength == 1 && end.scale == 1)
        #expect(abs(titles[0].y - (large.y * way + end.y * (1 - way))) < 1, "\(titles) \(large) \(end)")
        #expect(abs(title.x - ada.x - 402 * 0.65 * way) < 1)
    }
    /// On iOS 27 the glass buttons stay in place and change over in the second half of the way, and the page has round corners.
    @Test func glassButtonsStayWhilePagesMove() {
        struct Page: View { let model: Model
            var body: some View {
                NavigationStack {
                    List { Text("Row") }.navigationTitle("Contacts").toolbar { Button("Hide") {} }
                        .navigationDestination(isPresented: Binding { model.isOn } set: { _ in }) { Text("Here").toolbar { Button("Edit") {} } }
                }
            }
        }
        let model = Model(), player = Player(phone(Page(model: model), ios: 27))
        func find(_ string: String, _ time: Double) -> (x: CGFloat, strength: Double, blur: CGFloat, isClipped: Bool)? {
            var found: (x: CGFloat, strength: Double, blur: CGFloat, isClipped: Bool)?
            func walk(_ node: RenderNode, _ x: CGFloat, _ opacity: Double, _ blur: CGFloat, _ isClipped: Bool) {
                let x = x + node.frame.minX, opacity = opacity * node.opacity, blur = blur + node.blurRadius, isClipped = isClipped || node.clip.map { $0.boundingRect.height == 874 && !$0.contains(CGPoint(x: $0.boundingRect.minX + 2, y: $0.boundingRect.minY + 2)) } ?? false
                if case .text(let text) = node.content, text.string == string { found = (x + node.frame.width / 2, opacity, blur, isClipped) }
                node.children.forEach { walk($0, x, opacity, blur, isClipped) }
            }
            walk(player.animator.frame(at: time), 0, 1, 0, false)
            return found
        }
        let hide = find("Hide", 0)!
        func check(_ start: Double, going: String, coming: String) {
            let early = find(going, start + 0.03)!, late = find(coming, start + 0.13)!
            #expect(abs(early.x - hide.x) < 4 && early.strength == 1 && early.blur == 0 && find(coming, start + 0.03) == nil, "\(early)")
            #expect(abs(late.x - hide.x) < 4 && late.strength > 0.1 && late.strength < 1 && late.blur > 0, "\(late)")
        }
        model.isOn = true
        player.commit(at: 1)
        check(1, going: "Hide", coming: "Edit")
        #expect(find("Here", 1.1)?.isClipped == true)
        #expect(find("Here", 4)?.isClipped == false && find("Edit", 4)?.strength == 1)
        model.isOn = false
        player.commit(at: 5)
        check(5, going: "Edit", coming: "Hide")
    }
}
