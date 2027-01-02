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
