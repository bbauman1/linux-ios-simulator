import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct ClearTouchTests {
    private final class Count { var below = 0, above = 0 }
    /// Taps the middle of `top`, which lies on a yellow square.
    private func below(_ top: (Count) -> some View) -> (Int, Int) {
        let count = Count()
        let h = host(200, 200, ZStack { Color.yellow.onTapGesture { count.below += 1 }; top(count) })
        h.tap(at: CGPoint(x: 100, y: 100))
        return (count.below, count.above)
    }
    @Test func clearLetsTouchesThrough() {
        #expect(below { _ in Color.clear } == (1, 0))
        #expect(below { c in Color.clear.onTapGesture { c.above += 1 } } == (1, 0))
        #expect(below { _ in Rectangle().foregroundColor(.clear).border(.red) } == (1, 0))
    }
    @Test func otherwiseItIsCaught() {
        #expect(below { c in Color.clear.contentShape(Rectangle()).onTapGesture { c.above += 1 } } == (0, 1))
        #expect(below { c in Color.black.opacity(0.01).onTapGesture { c.above += 1 } } == (0, 1))
    }
}
