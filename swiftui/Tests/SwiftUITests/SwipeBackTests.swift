@_spi(Host) @testable import SwiftUI
import Testing

@MainActor @Suite struct SwipeBackTests {
    private struct Pages: View {
        var body: some View {
            NavigationStack {
                VStack { Text("First"); NavigationLink("Open") { Text("Second").frame(maxWidth: .infinity) } }
            }
        }
    }
    private func opened(_ direction: LayoutDirection = .leftToRight) -> ViewHost {
        var environment = EnvironmentValues()
        environment.layoutDirection = direction
        let host = ViewHost(size: CGSize(width: 402, height: 874), environment: environment, rootView: Pages())
        host.update()
        let open = host.element(label: "Open")!.frame
        host.tap(at: CGPoint(x: open[0] + open[2] / 2, y: open[1] + open[3] / 2))
        return host
    }
    private func left(_ host: ViewHost, _ label: String) -> Double? { host.element(label: label)?.frame[0] }

    @Test func theScreenFollowsTheFinger() {
        let host = opened(), start = left(host, "Second")!
        #expect(left(host, "First") == nil)
        host.touchBegan(at: CGPoint(x: 5, y: 400), time: 1)
        for step in 1...10 { host.touchMoved(at: CGPoint(x: 5 + Double(step) * 10, y: 400), time: 1 + Double(step) * 0.1) }
        #expect(abs(left(host, "Second")! - start - 100) < 0.01)
        // The screen below moves in from a third of the way.
        #expect(left(host, "First") != nil)
        // Not far enough, and the finger rests: it stays.
        host.touchEnded(at: CGPoint(x: 105, y: 400), time: 3)
        #expect(left(host, "Second") == start)
    }
    @Test func aFastOrLongSwipeGoesBack() {
        for (distance, step) in [(300.0, 0.1), (90, 0.01)] {
            let host = opened()
            host.touchBegan(at: CGPoint(x: 5, y: 400), time: 1)
            for n in 1...10 { host.touchMoved(at: CGPoint(x: 5 + distance * Double(n) / 10, y: 400), time: 1 + Double(n) * step) }
            host.touchEnded(at: CGPoint(x: 5 + distance, y: 400), time: 1 + 10 * step)
            #expect(left(host, "Second") == nil && left(host, "First") != nil)
        }
    }
    @Test func itStartsAtTheOtherEdgeFromRightToLeft() {
        let host = opened(.rightToLeft), start = left(host, "Second")!, edge = host.size.width - 5
        host.touchBegan(at: CGPoint(x: edge, y: 400), time: 1)
        host.touchMoved(at: CGPoint(x: edge - 100, y: 400), time: 2)
        #expect(abs(left(host, "Second")! - start + 100) < 0.01)
        host.touchMoved(at: CGPoint(x: edge - 300, y: 400), time: 3)
        host.touchEnded(at: CGPoint(x: edge - 300, y: 400), time: 4)
        #expect(left(host, "Second") == nil)
    }
}
