import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

@MainActor @Suite struct DrawingNameTests {
    private let env = EnvironmentValues()
    @Test func exposureDoublesTheLight() {
        let gray = Color(.sRGBLinear, white: 0.2), brighter = gray.exposureAdjust(1).resolve(in: env)
        #expect(abs(brighter.linearRed - 0.4) < 0.001)
        #expect(gray.resolveHDR(in: env).headroom == nil)
        #expect(gray.headroom(2).resolveHDR(in: env).headroom == 2)
        #expect(gray.headroom(2).exposureAdjust(1).resolveHDR(in: env).headroom == 4)
        #expect(gray.headroom(2).resolve(in: env) == gray.resolve(in: env))
    }
    @Test func shapesFindTheirPlace() {
        let rect = CGRect(x: 0, y: 0, width: 100, height: 60)
        #expect(Rectangle().size(width: 20, height: 10, anchor: .bottomTrailing).path(in: rect).boundingRect == CGRect(x: 80, y: 50, width: 20, height: 10))
        #expect(Rectangle().size(width: 20, height: 10).path(in: rect).boundingRect == CGRect(x: 0, y: 0, width: 20, height: 10))
        #if canImport(CoreGraphics)
        #expect(Rectangle().transform(CGAffineTransform(translationX: 5, y: 6)).path(in: rect).boundingRect == rect.offsetBy(dx: 5, dy: 6))
        #endif
    }
    @Test func cornersFollowTheContainer() throws {
        final class Log { var radii: RectangleCornerRadii?, outside: RectangleCornerRadii? }
        let log = Log()
        let h = host(200, 200, VStack(spacing: 0) {
            GeometryReader { proxy in let _ = log.radii = proxy.concentricCornerRadii; Color.red }.padding(8).frame(width: 100, height: 100).containerShape(RoundedRectangle(cornerRadius: 20))
            GeometryReader { proxy in let _ = log.outside = proxy.concentricCornerRadii; Color.red }.frame(height: 20)
        })
        _ = h.render()
        #expect(log.radii == RectangleCornerRadii(topLeading: 12, bottomLeading: 12, bottomTrailing: 12, topTrailing: 12))
        #expect(log.outside == nil)
    }
    @Test func theAppSaysWhenAnAnimationCountsAsOver() {
        let slow = Animation.linear(duration: 3).logicallyComplete(after: 1)
        #expect(slow.end(.logicallyComplete) == 1 && slow.end(.removed) == 3)
        #expect(Animation.linear(duration: 0.5).logicallyComplete(after: 1).end(.logicallyComplete) == 0.5)
    }
    @Test func smallAnswers() {
        #expect(SymbolVariants.fill.circle.contains(.fill) && !SymbolVariants.fill.contains(.circle))
        let edge = ScrollTransitionConfiguration.interactive(timingCurve: .linear), closer = edge.threshold(.visible.inset(by: 20))
        // Wholly visible, but 10 points from the end.
        #expect(edge.distance(from: 160, 30, in: 0, 200).0 == 0)
        #expect(closer.distance(from: 160, 30, in: 0, 200).0 > 0.3)
    }
}
