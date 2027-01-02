import Foundation
@_spi(Host) @testable import SwiftUI
import Testing

/// A shape that stays the same keeps its layout item between updates. What it depends on must still change it.
@MainActor @Suite struct KeptShapeTests {
    private struct Page: View {
        @State private var step = 0
        var body: some View {
            VStack {
                Rectangle().fill(.primary).frame(width: 10, height: 10).offset(x: CGFloat(step) * 20)
                RoundedRectangle(cornerRadius: CGFloat(step)).fill(step == 2 ? Color.red : .blue).frame(width: 30, height: 20 + CGFloat(step))
                Circle().foregroundStyle(step == 3 ? Color.green : .orange).frame(width: 12, height: 12)
                Button("Next") { step += 1 }
            }
        }
    }
    private func shapes(_ node: RenderNode, _ origin: CGPoint = .zero) -> [(CGRect, String)] {
        let here = CGRect(origin: CGPoint(x: origin.x + node.frame.minX, y: origin.y + node.frame.minY), size: node.frame.size)
        var all: [(CGRect, String)] = []
        // The window's own background doesn't count.
        if case .shape(let path, let paint, _) = node.content, node.frame.width < 100 { all.append((here, "\(path.boundingRect) \(paint)")) }
        return all + node.children.flatMap { shapes($0, here.origin) }
    }
    @Test func changesStillShow() {
        let h = phone(Page(), ios: 18)
        var seen = [shapes(h.update())]
        for i in 1...3 { h.tap(h.element(label: "Next")); h.advance(to: Double(i)); seen.append(shapes(h.tree)) }
        for (before, after) in zip(seen, seen.dropFirst()) { #expect(abs(after[0].0.minX - before[0].0.minX - 20) < 0.01 && after[0].1 == before[0].1) }
        #expect(seen.map { $0[1].0.height } == [20, 21, 22, 23])
        #expect(seen[1][1].1 != seen[2][1].1 && seen[2][1].1 != seen[3][1].1)
        #expect(seen[1][2].1 == seen[2][2].1 && seen[2][2].1 != seen[3][2].1)
    }
    private struct Night: View {
        @State private var isDark = false
        var body: some View {
            VStack { Rectangle().fill(.primary).frame(width: 10, height: 10); Button("Night") { isDark.toggle() } }.environment(\.colorScheme, isDark ? .dark : .light)
        }
    }
    @Test func darkColorsReachKeptShapes() {
        let h = phone(Night(), ios: 18)
        let light = shapes(h.update())[0].1
        h.tap(h.element(label: "Night")); h.advance(to: 1)
        let dark = shapes(h.tree)[0].1
        #expect(dark != light)
        h.tap(h.element(label: "Night")); h.advance(to: 2)
        #expect(shapes(h.tree)[0].1 == light)
    }
}
