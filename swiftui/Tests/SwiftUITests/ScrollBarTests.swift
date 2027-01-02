@testable @_spi(Host) import SwiftUI
import Testing

@MainActor @Suite struct ScrollBarTests {
    private func bars(_ node: RenderNode) -> [RenderNode] {
        var own: [RenderNode] = []
        if case .shape = node.content, node.id < 0, min(node.frame.width, node.frame.height) == 3 { own = [node] }
        return own + node.children.flatMap(bars)
    }
    private func long(_ axes: Axis.Set = .vertical, shows: Bool = true) -> ViewHost { host(200, 206, ScrollView(axes, showsIndicators: shows) { Box("tall", 200, 824) }) }
    private func drag(_ host: ViewHost) {
        host.touchBegan(at: CGPoint(x: 100, y: 150), time: 1)
        host.touchMoved(at: CGPoint(x: 100, y: 100), time: 1.2)
    }
    /// A finger, its momentum, a stretched end and the way back from it all show the content on whole pixels, so that what was drawn stays sharp.
    @Test func contentMovesByWholePixels() {
        let host = long(), animator = Animator(), scale = host.environment.displayScale
        func top(_ node: RenderNode) -> CGFloat? { node.interaction?.onScroll != nil ? node.children.first?.frame.minY : node.children.lazy.compactMap(top).first }
        func show(_ time: Double) -> CGFloat {
            host.advance(to: time)
            animator.update(host.render(at: time), animation: host.animation, at: time)
            return top(animator.frame(at: time)) ?? .nan
        }
        func isWhole(_ value: CGFloat) -> Bool { abs(value * scale - (value * scale).rounded()) < 1e-6 }
        var places = [show(0)]
        host.touchBegan(at: CGPoint(x: 100, y: 150), time: 1)
        for i in 1...20 { host.touchMoved(at: CGPoint(x: 100, y: 150 - 2.71 * CGFloat(i)), time: 1 + 0.01 * Double(i)); places.append(show(1 + 0.01 * Double(i))) }
        // Nothing is lost on the way.
        #expect(abs(places.last! + 54.2 - 10) < 1)
        host.touchEnded(at: CGPoint(x: 100, y: 95.8), time: 1.2)
        for i in 1...60 { places.append(show(1.2 + Double(i) / 60)) }
        #expect(places.last! < places[20] - 20)
        host.scroll(at: CGPoint(x: 100, y: 100), by: CGSize(width: 0, height: 2000))
        places.append(show(9))
        host.touchBegan(at: CGPoint(x: 100, y: 50), time: 10)
        for i in 1...20 { host.touchMoved(at: CGPoint(x: 100, y: 50 + 5.13 * CGFloat(i)), time: 10 + 0.02 * Double(i)); places.append(show(10 + 0.02 * Double(i))) }
        #expect(places.last! > 10)
        host.touchEnded(at: CGPoint(x: 100, y: 152.6), time: 11)
        for i in 1...60 { places.append(show(11 + Double(i) / 60)) }
        #expect(places.last! == 0 && places.allSatisfy(isWhole))
        #expect(Set(places).count > 60)
    }
    @Test func aBarShowsWhileAFingerScrolls() {
        let host = long()
        #expect(bars(host.render()).isEmpty)
        drag(host)
        let bar = bars(host.render())
        #expect(bar.count == 1 && bar[0].opacity == 1)
        // Scrolling starts 10 points behind the finger. A quarter of the content shows, on a track of 200 points.
        #expect(bar[0].frame.maxX == 197 && bar[0].frame.height == 50)
        #expect(abs(bar[0].frame.minY - (3 + 150 * 40 / 618)) < 0.01)
    }
    @Test func theBarFadesAndGoes() {
        let host = long()
        drag(host)
        host.touchEnded(at: CGPoint(x: 100, y: 100), time: 2)
        #expect(host.isAdvancing)
        host.advance(to: 2.3)
        #expect(bars(host.render()).first?.opacity == 1)
        host.advance(to: 2.525)
        #expect(abs((bars(host.render()).first?.opacity ?? 0) - 0.5) < 0.01)
        host.advance(to: 2.7)
        #expect(bars(host.render()).isEmpty && !host.isAdvancing)
    }
    @Test func theAppCanFlashTheBars() {
        let host = self.host(200, 206, ScrollView { Box("tall", 200, 824) }.scrollIndicatorsFlash(onAppear: true))
        #expect(bars(host.render()).count == 1 && host.isAdvancing)
        host.advance(to: 5)
        #expect(bars(host.render()).count == 1)
        host.advance(to: 6.1)
        #expect(bars(host.render()).isEmpty && !host.isAdvancing)
    }
    @Test func marginsMoveTheBars() {
        func frame(_ placement: ContentMarginPlacement) -> CGRect? {
            bars(host(200, 206, ScrollView { Box("tall", 200, 824) }.contentMargins(.vertical, 20, for: placement).scrollIndicatorsFlash(onAppear: true)).render()).first?.frame
        }
        #expect(frame(.scrollContent)?.minY == 3 && frame(.scrollIndicators)?.minY == 23 && frame(.automatic)?.minY == 23)
    }
    @Test func hiddenBarsStayAway() {
        let host = long(shows: false)
        drag(host)
        #expect(bars(host.render()).isEmpty)
        let other = self.host(200, 206, ScrollView { Box("tall", 200, 824) }.scrollIndicators(.hidden))
        drag(other)
        #expect(bars(other.render()).isEmpty)
    }
    private func host(_ width: CGFloat, _ height: CGFloat, _ view: some View) -> ViewHost { SwiftUITests.host(width, height, view) }
}
