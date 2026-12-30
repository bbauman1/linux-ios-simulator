import Testing
@_spi(Host) @testable import SwiftUI

/// Taps on views that are turned in space.
@MainActor struct TiltedTapTests {
    private struct Card: View {
        let angle: Double, perspective: Double
        @State private var left = 0
        @State private var right = 0
        var body: some View {
            HStack(spacing: 0) {
                Color.red.frame(width: 100, height: 200).onTapGesture { left += 1 }
                Color.blue.frame(width: 100, height: 200).onTapGesture { right += 1 }
            }
            .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: perspective)
            .overlay(alignment: .top) { Text("\(left) \(right)").allowsHitTesting(false) }
            .frame(width: 400, height: 400)
        }
    }

    @Test func aNarrowerViewTakesTapsWhereItIsDrawn() {
        // At 60 degrees and from far away, it is half as wide: from 150 to 250.
        let h = host(400, 400, Card(angle: 60, perspective: 0))
        h.tap(at: CGPoint(x: 120, y: 200))
        h.tap(at: CGPoint(x: 280, y: 200))
        #expect(h.labels.contains("0 0"))
        h.tap(at: CGPoint(x: 160, y: 200))
        h.tap(at: CGPoint(x: 240, y: 200))
        #expect(h.labels.contains("1 1"))
    }
    @Test func aTurnedCardHasItsSidesSwapped() {
        let h = host(400, 400, Card(angle: 180, perspective: 1))
        h.tap(at: CGPoint(x: 120, y: 200))
        #expect(h.labels.contains("0 1"))
    }
    @Test func tapsFollowThePerspective() {
        // The left side is nearer: at x 90.6 and 309 high. The right side is farther: at x 252.2 and 148 high.
        let view = Color.red.frame(width: 200, height: 200).onTapGesture {}
            .rotation3DEffect(.degrees(45), axis: (x: 0, y: 1, z: 0), perspective: 1).frame(width: 400, height: 400)
        let node = host(400, 400, view).render()
        func isHit(_ x: Double, _ y: Double) -> Bool { node.hitTest(CGPoint(x: x, y: y))?.isEmpty == false }
        #expect(isHit(93, 200) && !isHit(88, 200) && isHit(250, 200) && !isHit(255, 200))
        #expect(isHit(93, 52) && !isHit(93, 40) && isHit(250, 130) && !isHit(250, 120))
    }
}
