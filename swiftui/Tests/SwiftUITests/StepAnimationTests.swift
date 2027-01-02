import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

@MainActor @Suite struct StepAnimationTests {
    private struct Values { var scale = 1.0, offset = CGSize.zero }
    @Test func keyframesFollowTheirTracks() {
        let timeline = KeyframeTimeline(initialValue: Values()) {
            KeyframeTrack(\.scale) { LinearKeyframe(2, duration: 1); LinearKeyframe(0, duration: 0.5); MoveKeyframe(5) }
            KeyframeTrack(\.offset) { CubicKeyframe(CGSize(width: 10, height: 0), duration: 1); CubicKeyframe(CGSize(width: 20, height: 0), duration: 1); SpringKeyframe(.zero, duration: 1) }
        }
        #expect(timeline.duration == 3)
        #expect(timeline.value(time: 0.5).scale == 1.5 && timeline.value(time: 1.25).scale == 1 && timeline.value(time: 3).scale == 5)
        #expect(abs(timeline.value(time: 1).offset.width - 10) < 0.001 && abs(timeline.value(time: 2).offset.width - 20) < 0.001 && timeline.value(time: 3).offset == .zero)
        // Smooth where two stretches meet.
        let before = timeline.value(time: 1).offset.width - timeline.value(time: 0.99).offset.width, after = timeline.value(time: 1.01).offset.width - timeline.value(time: 1).offset.width
        #expect(abs(before - after) < 0.01 && before > 0.05)
        #expect(KeyframeTimeline(initialValue: 0.0) { LinearKeyframe(4.0, duration: 2) }.value(progress: 0.5) == 2)
    }
    @Test func phasesRunOnceForEachTrigger() async throws {
        struct V: View {
            @State var taps = 0
            let seen: (Int) -> Void
            var body: some View { Button("Go") { taps += 1 }.phaseAnimator([0, 1, 2], trigger: taps) { view, phase in let _ = seen(phase); view.opacity(phase == 1 ? 0.5 : 1) } animation: { _ in .linear(duration: 0.06) } }
        }
        var seen: [Int] = []
        let host = ViewHost(size: CGSize(width: 200, height: 200), rootView: V { if seen.last != $0 { seen.append($0) } })
        host.update()
        #expect(seen == [0])
        host.tap(host.element(label: "Go"))
        for _ in 0..<200 where seen.count < 4 { try await Task.sleep(for: .milliseconds(5)); host.update() }
        #expect(seen == [0, 1, 2, 0])
    }
    private struct Falling: View {
        let index: Int, grows: Bool
        @State private var isDown = false
        var body: some View {
            Rectangle().fill(.red).frame(width: 10, height: grows && isDown ? 20 : 10).offset(x: isDown ? 100 : 0)
                .onAppear { withAnimation(.linear(duration: 1).delay(Double(index) * 0.1)) { isDown = true } }
        }
    }
    private func starts(_ count: Int, grows: Bool) -> (host: ViewHost, animator: Animator) {
        let h = host(300, 600, VStack(spacing: 0) { ForEach(0..<count, id: \.self) { Falling(index: $0, grows: grows) } }), animator = Animator()
        animator.update(h.render(), animation: h.animation, at: 0)
        return (h, animator)
    }
    /// Views that start one after the other need one layout, and each moves with its own delay.
    @Test func staggeredStartsShareALayout() {
        let (h, animator) = starts(30, grows: false)
        #expect(h.layoutCount <= 3)
        func places(_ time: Double) -> [CGFloat] { shapes(animator.frame(at: time)).sorted { $0.minY < $1.minY }.map(\.minX) }
        let (start, later, end) = (places(0), places(1), places(5))
        #expect(start.count == 30 && Set(start).count == 1)
        for index in 0..<30 { #expect(abs(later[index] - start[index] - max(0, 100 - 10 * Double(index))) < 0.01 && abs(end[index] - start[index] - 100) < 0.01) }
    }
    /// What moves others is still laid out for each animation.
    @Test func growingViewsAreLaidOutOneByOne() {
        #expect(starts(5, grows: true).host.layoutCount >= 5)
    }
    @Test func aSecondChangeOfAViewThatStartsApartCounts() {
        struct Part: View {
            let index: Int
            @State private var x = 0.0
            @State private var y = 0.0
            var body: some View {
                Rectangle().fill(.red).frame(width: 10, height: 10).offset(x: x, y: y).onAppear {
                    withAnimation(.linear(duration: 1)) { x = 100 }
                    withAnimation(.linear(duration: 2)) { y = 100 }
                }
            }
        }
        let h = host(300, 300, HStack(spacing: 0) { Part(index: 0); Part(index: 1) }), animator = Animator()
        animator.update(h.render(), animation: h.animation, at: 0)
        let (start, later) = (shapes(animator.frame(at: 0)), shapes(animator.frame(at: 1)))
        #expect(start.count == 2)
        for (a, b) in zip(start, later) { #expect(abs(b.minX - a.minX - 100) < 0.01 && abs(b.minY - a.minY - 50) < 0.01) }
    }
    private struct Tabs: View {
        @State var isRight = false
        @Namespace var space
        let content: Bool
        var body: some View {
            HStack(spacing: 0) {
                VStack { Button("Left") { withAnimation(.linear(duration: 1)) { isRight = false } }; if !isRight { bar(40) } }.frame(width: 100, height: 100, alignment: .top)
                VStack { Button("Right") { withAnimation(.linear(duration: 1)) { isRight = true } }; if isRight { bar(80) } }.frame(width: 100, height: 100, alignment: .top)
            }
        }
        @ViewBuilder func bar(_ width: CGFloat) -> some View {
            if content, width > 50 { Text("Wide").frame(width: width, height: 10).matchedGeometryEffect(id: "bar", in: space) } else { Rectangle().fill(.red).frame(width: width, height: 10).matchedGeometryEffect(id: "bar", in: space) }
        }
    }
    private func shapes(_ node: RenderNode, _ origin: CGPoint = .zero) -> [CGRect] {
        let frame = node.frame.offsetBy(dx: origin.x, dy: origin.y)
        if case .shape = node.content, node.frame.height == 10 { return [frame] }
        return node.children.flatMap { shapes($0, frame.origin) }
    }
    @Test func loopsDontCountAsChanges() async throws {
        struct Page: View {
            @State var taps = 0
            var body: some View { VStack { Button("Tap \(taps)") { taps += 1 }; Color.red.phaseAnimator([1.0, 0.5]) { $0.opacity($1) } animation: { _ in .linear(duration: 0.01) } } }
        }
        let host = phone(Page())
        host.render()
        #expect(!host.isOnlyLooping)
        for _ in 0..<200 where !host.needsUpdate { try await Task.sleep(for: .milliseconds(5)) }
        host.render()
        #expect(host.isOnlyLooping)
        host.tap(host.element(label: "Tap 0"))
        host.render()
        #expect(!host.isOnlyLooping)
    }
    @Test func colorSchemesFillTheWindowAtOnce() {
        struct Page: View {
            @State var moves = false
            var body: some View { Color.red.frame(width: 50, height: moves ? 10 : 20).preferredColorScheme(.dark).onAppear { withAnimation(.linear(duration: 1).repeatForever()) { moves = true } } }
        }
        let host = phone(Page()), animator = Animator()
        animator.update(host.render(at: 0), animation: host.animation, at: 0)
        func backdrops(_ node: RenderNode) -> [Double] {
            var own: [Double] = []
            if case .shape(_, .color(let color), _) = node.content, node.frame.size == host.size, color.opacity == 1, node.opacity == 1 { own = [Double(color.red)] }
            return own + node.children.flatMap(backdrops)
        }
        #expect(backdrops(animator.frame(at: 0.3)) == [0])
        #expect(animator.isAnimating)
    }
    @Test func viewsHearOfEachPhase() {
        final class Log { var phases: [ScenePhase] = [] }
        struct Page: View {
            let log: Log
            @Environment(\.scenePhase) var phase
            var body: some View { Text("\(phase)").onChange(of: phase) { log.phases.append($1) } }
        }
        let log = Log(), h = phone(Page(log: log))
        h.enter(.active)
        #expect(log.phases == [])
        h.enter(.inactive); h.enter(.background)
        #expect(log.phases == [.inactive, .background])
        #expect(h.labels == ["background"])
    }
    @Test func changesInOnAppearAnimate() {
        struct Letter: View {
            @State var isGone = false
            var body: some View {
                Color.red.frame(width: 50, height: 10).opacity(isGone ? 0 : 1).animation(.linear(duration: 1).delay(1).repeatForever(autoreverses: false), value: isGone).onAppear { isGone = true }
            }
        }
        struct Page: View {
            @State var shows = false
            var body: some View { VStack { Button("Show") { shows = true }; if shows { Letter() } } }
        }
        func opacity(_ node: RenderNode) -> Double { node.children.reduce(node.frame.height == 10 ? node.opacity : 1) { min($0, opacity($1)) } }
        for page in [AnyView(Letter()), AnyView(Page())] {
            let host = phone(page), animator = Animator()
            animator.update(host.render(at: 0), animation: host.animation, at: 0)
            if let button = host.element(label: "Show") {
                host.tap(button)
                animator.update(host.render(at: 0), animation: host.animation, at: 0)
            }
            #expect([0.5, 1.5, 2.5, 3.5].map { opacity(animator.frame(at: $0)) } == [1, 0.5, 1, 0.5])
        }
    }
    @Test func matchedViewsMoveBetweenPlaces() throws {
        let host = ViewHost(size: CGSize(width: 200, height: 100), rootView: Tabs(content: false)), animator = Animator()
        animator.update(host.render(), animation: nil, at: 0)
        #expect(shapes(animator.frame(at: 0)).map(\.minX) == [30])
        host.tap(host.element(label: "Right"))
        animator.update(host.render(), animation: .linear(duration: 1), at: 0)
        let middle = shapes(animator.frame(at: 0.5))
        // One bar, halfway in place and width: from 30...70 to 110...190.
        #expect(middle.count == 1 && abs(middle[0].minX - 70) < 0.5 && abs(middle[0].width - 60) < 0.5)
        #expect(shapes(animator.frame(at: 2)).map(\.minX) == [110])
    }
    @Test func matchedViewsWithOtherContentCrossOver() {
        let host = ViewHost(size: CGSize(width: 200, height: 100), rootView: Tabs(content: true)), animator = Animator()
        animator.update(host.render(), animation: nil, at: 0)
        host.tap(host.element(label: "Right"))
        animator.update(host.render(), animation: .linear(duration: 1), at: 0)
        #expect(shapes(animator.frame(at: 0.5)).count == 1)   // the old one, on its way out
        #expect(shapes(animator.frame(at: 2)).isEmpty)
    }
    @Test func followersTakeTheFrameOfTheSource() {
        struct V: View {
            @Namespace var space
            var body: some View {
                ZStack(alignment: .topLeading) {
                    Rectangle().fill(.red).matchedGeometryEffect(id: "a", in: space, isSource: false)
                    Color.clear.frame(width: 30, height: 10).matchedGeometryEffect(id: "a", in: space).padding(.leading, 50).padding(.top, 20)
                }
            }
        }
        let host = ViewHost(size: CGSize(width: 200, height: 100), rootView: V())
        host.update(); host.update()
        #expect(shapes(host.render()).contains { $0.width == 30 && $0.height == 10 })
    }
}
