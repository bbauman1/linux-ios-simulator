import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

private struct Pulse: View {
    let index: Int, usesTask: Bool
    @State private var opacity = 0.0
    private func start() {
        opacity = 1
        withAnimation(.linear(duration: 1).repeatForever(autoreverses: true).delay(Double(index) / 4)) { opacity = 0.2 }
    }
    private var bar: some View { Color.red.frame(width: 10 + CGFloat(index), height: 10).opacity(opacity) }
    var body: some View { if usesTask { bar.task { start() } } else { bar.onAppear { start() } } }
}
/// What is drawn over time, as an app's window would draw it.
@MainActor private func opacities(_ view: some View, width: CGFloat, at times: [Double]) async -> [Double] {
    let h = host(100, 100, view), animator = Animator()
    animator.update(h.render(at: 0), animation: h.animation, at: 0)
    try? await Task.sleep(for: .milliseconds(50))
    animator.update(h.render(at: 0), animation: h.animation, at: 0)
    func find(_ node: RenderNode, _ opacity: Double) -> Double? {
        if node.frame.width == width, case .shape = node.content { return opacity * node.opacity }
        return node.children.lazy.compactMap { find($0, opacity * node.opacity) }.first
    }
    return times.map { find(animator.frame(at: $0), 1) ?? -1 }
}
/// A value that is set twice, first at once and then with an animation, moves from the first to the second.
@MainActor @Test(arguments: [true, false]) func aValueSetTwiceMovesBetweenTheTwo(usesTask: Bool) async {
    let seen = await opacities(ZStack { Pulse(index: 0, usesTask: usesTask); Pulse(index: 2, usesTask: usesTask) }, width: 10, at: [0, 0.5, 1, 1.5])
    #expect(zip(seen, [1, 0.6, 0.2, 0.6]).allSatisfy { abs($0 - $1) < 0.01 }, "\(seen)")
    let late = await opacities(ZStack { Pulse(index: 0, usesTask: usesTask); Pulse(index: 2, usesTask: usesTask) }, width: 12, at: [0.25, 1, 1.5])
    #expect(zip(late, [1, 0.6, 0.2]).allSatisfy { abs($0 - $1) < 0.01 }, "\(late)")
}
private struct Two: View {
    @State var width = 10.0
    @State var x = 0.0
    let isPlainFirst: Bool
    var body: some View {
        Color.red.frame(width: width, height: 10).offset(x: x).onTapGesture {
            if isPlainFirst { width = 20; withAnimation(.linear(duration: 1)) { x = 10 } } else { withAnimation(.linear(duration: 1)) { x = 10 }; width = 20 }
        }
    }
}
/// Only what changes inside `withAnimation` moves. The rest is there at once.
@MainActor @Test(arguments: [true, false]) func plainChangesStayPlainNextToAnimatedOnes(isPlainFirst: Bool) {
    let h = host(100, 100, Two(isPlainFirst: isPlainFirst)), animator = Animator()
    animator.update(h.render(at: 0), animation: h.animation, at: 0)
    h.tap(at: CGPoint(x: 50, y: 50))
    animator.update(h.render(at: 0), animation: h.animation, at: 0)
    func find(_ node: RenderNode, _ x: CGFloat) -> (CGFloat, CGFloat)? {
        if case .shape = node.content, node.frame.width < 50 { return (x + node.frame.minX, node.frame.width) }
        return node.children.lazy.compactMap { find($0, x + node.frame.minX) }.first
    }
    let half = find(animator.frame(at: 0.5), 0)
    #expect(half.map { abs($0.0 - 45) < 0.01 && $0.1 == 20 } == true)
}
/// Pagers in a scroll view ask for 15 points before they move. Scrolling starts earlier, also when the finger comes in large steps.
@MainActor @Test(arguments: [(15.0, true), (15.0, false), (10.0, true)]) func scrollingStartsBeforeAPatientDrag(distance: Double, isVertical: Bool) {
    final class Log { var drags = 0 }
    let log = Log()
    let h = host(200, 200, ScrollView { VStack(spacing: 0) { Color.red.frame(height: 200).gesture(DragGesture(minimumDistance: distance).onChanged { _ in log.drags += 1 }); Text("End").frame(height: 400) } })
    let before = h.element(label: "End")!.frame[1]
    h.touchBegan(at: CGPoint(x: 100, y: 150), time: 1)
    for n in 1...4 { h.touchMoved(at: isVertical ? CGPoint(x: 100, y: 150 - 25 * n) : CGPoint(x: 100 - 20 * n, y: 150), time: 1 + Double(n) * 0.05) }
    let scrolls = distance > 10 && isVertical
    #expect((h.element(label: "End")!.frame[1] < before - 50) == scrolls && (log.drags == 0) == scrolls)
}
