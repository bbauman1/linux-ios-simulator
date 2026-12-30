import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

private struct Mark: TextAttribute {}
private struct Rise: TextRenderer {
    var progress: Double
    var animatableData: Double { get { progress } set { progress = newValue } }
    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        for line in layout {
            for run in line {
                if run[Mark.self] == nil { context.draw(run); continue }
                for (index, slice) in run.enumerated() {
                    var copy = context
                    copy.opacity = min(1, max(0, progress * Double(run.count) - Double(index)))
                    copy.translateBy(x: 0, y: -slice.typographicBounds.ascent)
                    copy.draw(slice)
                }
            }
        }
    }
}
extension Text.Layout { fileprivate var letters: [RunSlice] { flatMap { $0 }.flatMap { $0 } } }

@MainActor @Suite struct TextRendererTests {
    private func texts(_ node: RenderNode, _ opacity: Double = 1) -> [(String, Double)] {
        var own: [(String, Double)] = []
        if case .text(let text) = node.content { own = [(text.string, opacity * node.opacity)] }
        return own + node.children.flatMap { texts($0, opacity * node.opacity) }
    }
    @Test func drawsMarkedLettersOneByOne() {
        let text = Text("Go ") + Text("up").customAttribute(Mark())
        let h = phone(text.textRenderer(Rise(progress: 0.75)))
        let drawn = texts(h.render())
        #expect(drawn.map(\.0) == ["Go ", "u", "p"])
        #expect(drawn.map(\.1) == [1, 1, 0.5])
        #expect(h.labels == ["Go up"])
        let plain = phone(text)
        #expect(plain.element(label: "Go up")?.frame == h.element(label: "Go up")?.frame)
    }
    @Test func layoutHasLinesAndBounds() {
        struct Look: TextRenderer {
            let see: (Text.Layout) -> Void
            func draw(layout: Text.Layout, in context: inout GraphicsContext) { see(layout) }
            func sizeThatFits(proposal: ProposedViewSize, text: TextProxy) -> CGSize {
                var size = text.sizeThatFits(proposal); size.height += 30; return size
            }
        }
        var seen: Text.Layout?
        let h = phone(Text("one\ntwo two").textRenderer(Look { seen = $0 }).border(.red))
        _ = h.render()
        #expect(seen?.count == 2 && seen?.letters.count == 10 && seen?.isTruncated == false)
        #expect(seen?[1].typographicBounds.origin.y ?? 0 > seen?[0].typographicBounds.origin.y ?? 0)
        let letters = seen!.letters
        #expect(letters[1].typographicBounds.rect.minX >= letters[0].typographicBounds.rect.maxX - 0.01)
        #expect(letters[0].characterIndices[0] < letters[1].characterIndices[0])
        let plain = phone(Text("one\ntwo two")).element(label: "one\ntwo two")!.frame[3]
        #expect(h.element(label: "one\ntwo two")!.frame[3] == plain + 30)
    }
}
