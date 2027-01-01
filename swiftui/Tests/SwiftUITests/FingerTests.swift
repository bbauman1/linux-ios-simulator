import Testing
import Foundation
@_spi(Host) @testable import SwiftUI

@MainActor struct FingerTests {
    private struct Pads: View {
        @State var down: Set<Int> = []
        @State var tapped = 0
        @State var scale = 1.0
        let pinches: Bool
        var body: some View {
            let pads = VStack {
                HStack { ForEach(0..<3) { i in
                    Text("Pad \(i)").frame(width: 100, height: 60).background(.gray)
                        .gesture(DragGesture(minimumDistance: 0).onChanged { _ in down.insert(i) }.onEnded { _ in down.remove(i) })
                } }
                Button("Tap") { tapped += 1 }
                Text("down \(down.sorted()) tapped \(tapped) scale \(scale)")
            }
            if pinches { pads.gesture(MagnifyGesture().onChanged { scale = $0.magnification }) } else { pads }
        }
    }
    private func middle(_ label: String, _ h: ViewHost) -> CGPoint { let f = h.frame(label: label)!; return CGPoint(x: f[0] + f[2] / 2, y: f[1] + f[3] / 2) }
    private func state(_ h: ViewHost) -> String { h.labels.first { $0.hasPrefix("down") }! }
    @Test func severalViewsAreHeldAtOnce() {
        let h = phone(Pads(pinches: false)), pads = (0..<3).map { middle("Pad \($0)", h) }
        for i in 0..<3 { h.fingerBegan(i + 5, at: pads[i], time: Double(i) / 10) }
        #expect(state(h) == "down [0, 1, 2] tapped 0 scale 1.000000")
        h.advance(to: 1)
        h.fingerMoved(6, to: CGPoint(x: pads[1].x + 3, y: pads[1].y), time: 1)
        h.fingerEnded(5, at: pads[0], time: 1.1)
        #expect(state(h) == "down [1, 2] tapped 0 scale 1.000000")
        // A new finger on the free pad, and a button beside the held ones.
        h.fingerBegan(9, at: pads[0], time: 1.2)
        h.fingerBegan(10, at: middle("Tap", h), time: 1.2); h.fingerEnded(10, at: middle("Tap", h), time: 1.3)
        #expect(state(h) == "down [0, 1, 2] tapped 1 scale 1.000000")
        for (id, i) in [(7, 2), (6, 1), (9, 0)] { h.fingerEnded(id, at: pads[i], time: 1.4) }
        #expect(state(h) == "down [] tapped 1 scale 1.000000")
    }
    @Test func aSecondFingerOnTheSameViewDoesNothing() {
        let h = phone(Pads(pinches: false)), pad = middle("Pad 1", h)
        h.fingerBegan(1, at: pad, time: 0); h.fingerBegan(2, at: CGPoint(x: pad.x + 20, y: pad.y), time: 0.1)
        h.fingerEnded(2, at: pad, time: 0.2)
        #expect(state(h).hasPrefix("down [1]"))
        h.fingerEnded(1, at: pad, time: 0.3)
        #expect(state(h).hasPrefix("down []"))
    }
    @Test func twoFingersPinchWhereAViewAroundThemTakesIt() {
        let h = phone(Pads(pinches: true)), a = middle("Pad 0", h), b = middle("Pad 2", h)
        h.fingerBegan(1, at: a, time: 0); h.fingerBegan(2, at: b, time: 0.1)
        h.fingerMoved(2, to: CGPoint(x: a.x + (b.x - a.x) / 2, y: b.y), time: 0.2)
        #expect(state(h).hasSuffix("scale 0.500000"))
        h.fingerEnded(2, at: b, time: 0.3); h.fingerMoved(1, to: b, time: 0.4); h.fingerEnded(1, at: b, time: 0.5)
        h.fingerBegan(3, at: middle("Tap", h), time: 1); h.fingerEnded(3, at: middle("Tap", h), time: 1.1)
        #expect(state(h).contains("tapped 1 "))
    }
    @Test func twoFingersScrollAListOnce() {
        let h = phone(ScrollView { VStack { ForEach(0..<60) { i in Button("row \(i)") {}.frame(height: 40) } } })
        let a = middle("row 5", h), b = middle("row 9", h), before = h.frame(label: "row 9")![1]
        h.fingerBegan(1, at: a, time: 0); h.fingerBegan(2, at: b, time: 0)
        for i in 1...5 { for (id, p) in [(1, a), (2, b)] { h.fingerMoved(id, to: CGPoint(x: p.x, y: p.y - CGFloat(i) * 20), time: Double(i) / 10) } }
        #expect(abs(before - 100 - h.frame(label: "row 9")![1]) < 1)
    }
}
