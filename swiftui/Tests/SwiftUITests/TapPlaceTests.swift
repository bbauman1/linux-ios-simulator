@testable @_spi(Host) import SwiftUI
import Foundation
import Testing

@MainActor struct TapPlaceTests {
    @Test func tapsSayWhereTheyWere() {
        var local = CGPoint.zero, global = CGPoint.zero
        let h = host(200, 200, VStack(spacing: 0) {
            Color.red.frame(width: 100, height: 50).onTapGesture { local = $0 }
            Color.blue.frame(width: 100, height: 50).gesture(SpatialTapGesture(coordinateSpace: .global).onEnded { global = $0.location })
        })
        _ = h.render()
        for p in [CGPoint(x: 60, y: 70), CGPoint(x: 80, y: 120)] { h.touchBegan(at: p, time: 1); h.touchEnded(at: p, time: 1.05) }
        #expect(local == CGPoint(x: 10, y: 20) && global == CGPoint(x: 80, y: 120))
    }
    @Test func textsCanBeReadOutDifferently() {
        let text = Text("a ") + Text("👋🏽").accessibilityLabel("wave") + Text(" b")
        let resolved = text.resolve(in: EnvironmentValues())
        #expect(resolved.spoken == "a wave b" && resolved.string == "a 👋🏽 b")
    }
    @Test func backgroundsTakeTheStyleThatIsSet() {
        var env = EnvironmentValues()
        let plain = BackgroundStyle().paint(in: env)
        env.backgroundStyle = AnyShapeStyle(Color.red)
        #expect(BackgroundStyle().paint(in: env) == AnyShapeStyle(Color.red).paint(in: env) && plain != AnyShapeStyle(Color.red).paint(in: env))
    }
}
