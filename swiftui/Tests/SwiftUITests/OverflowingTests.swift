@_spi(Host) @testable import SwiftUI
import Foundation
import Testing

/// Measured with the page overflowing of 18-details-swiftui on iOS 18.0: a view that ignores the safe area is centered in the room that is
/// free, then gets the room beyond where it reaches an edge, and starts at the top of that.
@MainActor struct OverflowingTests {
    struct Page: View {
        var body: some View {
            HStack(spacing: 2) {
                ForEach([400, 600, 800, 1000], id: \.self) { height in
                    Color.clear.frame(width: 28).overlay { box("fixed \(height)").frame(height: CGFloat(height)).ignoresSafeArea() }
                }
                ForEach([500, 800], id: \.self) { height in
                    Color.clear.frame(width: 28).overlay { box("fill \(height)").aspectRatio(28 / CGFloat(height), contentMode: .fill).ignoresSafeArea() }
                }
            }
        }
        func box(_ name: String) -> some View { Color.red.accessibilityElement().accessibilityLabel(name) }
    }
    private func check(_ h: ViewHost, _ name: String, _ y: CGFloat, _ height: CGFloat) throws {
        let f = try #require(h.element(label: name)).frame
        #expect(abs(f[1] - y) < 1 && abs(f[3] - height) < 1, "\(name): \(f)")
    }
    @Test func withoutKeyboard() throws {
        let h = host(393, 852, Page()); h.safeAreaInsets = EdgeInsets(top: 59, leading: 0, bottom: 34, trailing: 0); h.update()
        try check(h, "fixed 400", 238.5, 400); try check(h, "fixed 800", 0, 800); try check(h, "fixed 1000", -61.5, 1000)
        try check(h, "fill 500", 0, 852); try check(h, "fill 800", 0, 811)
    }
    @Test func withKeyboard() throws {
        let h = host(393, 852, Page()); h.safeAreaInsets = EdgeInsets(top: 59, leading: 0, bottom: 34, trailing: 0); h.outsideKeyboardHeight = 336; h.update(); h.advance(to: 3); h.update()
        try check(h, "fixed 400", 87.5, 400); try check(h, "fixed 600", -12.5, 600); try check(h, "fixed 1000", -212.5, 1000)
        try check(h, "fill 500", 0, 809); try check(h, "fill 800", -112.5, 800)
    }
}
@MainActor struct DrawnImageLookTests {
    /// Measured on iOS 18.0 with the page behind-filled of 18-details-swiftui.
    @Test func anImageIsDrawnAgainForDarkMode() throws {
        let light = PixelImage(width: 1, height: 1, rgba: Data(count: 4)), dark = PixelImage(width: 1, height: 1, rgba: Data(count: 4))
        light.drawDark = { dark }
        #expect(light.look(.light) === light && light.look(.dark) === dark && dark.look(.dark) === dark)
    }
}

@MainActor @Suite struct PixelatedImageTests {
    @Test func onlyImagesWithoutInterpolationKeepTheirPixels() {
        #expect(Image("a").interpolation(.none).isPixelated)
        #expect(!Image("a").interpolation(.high).isPixelated)
        #expect(!Image("a").interpolation(.none).interpolation(.low).isPixelated)
    }
}

@MainActor @Suite struct ThrownSpringTests {
    @Test(arguments: [0.3, 1, 1.4]) func startsWithItsSpeedAndEndsInPlace(damping: Double) {
        let spring = Spring(response: 0.5, dampingRatio: damping)
        let thrown = Animation.interpolatingSpring(spring, initialVelocity: 8), still = Animation.interpolatingSpring(spring)
        #expect(abs(thrown.progress(at: 0.001) / 0.001 - 8) < 0.3)
        for time in [0.1, 0.25, 0.6] {
            #expect(abs(thrown.progress(at: time) - spring.value(target: 1.0, initialVelocity: 8.0, time: time)) < 0.002)
            #expect(thrown.progress(at: time) != still.progress(at: time))
        }
        #expect(abs(thrown.progress(at: thrown.duration * 0.999) - 1) < 0.003)
    }
}
