import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

@MainActor @Suite struct SafeAreaBarTests {
    private func page(isBar: Bool) -> some View {
        let rows = ScrollView { VStack(spacing: 0) { ForEach(0..<40) { Text("row \($0)").frame(height: 50) } } }
        return Group {
            if isBar { rows.safeAreaBar(edge: .bottom) { Button("Go") {}.frame(maxWidth: .infinity, minHeight: 60) } } else { rows.safeAreaInset(edge: .bottom) { Button("Go") {}.frame(maxWidth: .infinity, minHeight: 60) } }
        }
    }
    private func all(_ node: RenderNode) -> [RenderNode] { [node] + node.children.flatMap(all) }
    @Test func contentGoesOnUnderTheBar() throws {
        for (isBar, end) in [(true, 780.0), (false, 772.0)] {
            let h = phone(page(isBar: isBar).environment(\.systemVersion, 27))
            let nodes = all(h.render())
            // The scroll view reaches the end of the screen, and fades only under a bar.
            #expect(nodes.contains { $0.interaction?.onScroll != nil && abs($0.frame.height - 874) < 1 })
            #expect(nodes.contains { if case .shape(_, .material, _) = $0.content { true } else { false } } == isBar)
            #expect(all(phone(page(isBar: isBar).scrollEdgeEffectStyle(.soft, for: .bottom).environment(\.systemVersion, 27)).render()).contains { $0.softEdge != nil } == isBar)
            #expect(h.accessibilityElements().description.components(separatedBy: "row 14").count == 2)
            _ = h.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: -5000))
            let last = try #require(h.element(label: "row 39"))
            // The text is in the middle of its row.
            #expect(abs(last.frame[1] + last.frame[3] / 2 + 25 - end) < 1)
            #expect(all(phone(page(isBar: isBar)).render()).allSatisfy { $0.blurRadius == 0 })
        }
    }
    @Test func disabledPlainButtonsFade() {
        let nodes = all(phone(VStack { Button("A") {}.buttonStyle(.plain).disabled(true) }).render())
        #expect(nodes.contains { $0.opacity == 0.5 })
    }
    @Test func menuStylesAndImageRenderers() {
        struct Boxed: MenuStyle { func makeBody(configuration: Configuration) -> some View { HStack { Text("before"); Menu(configuration) } } }
        struct V: View {
            @StateObject private var renderer = ImageRenderer(content: Text("x"))
            var body: some View {
                VStack {
                    Text("scale \(Int(renderer.scale))").onTapGesture { renderer.scale = 3 }
                    Menu("Open") { Button("Item") {} }.menuStyle(Boxed())
                    Menu("Plain") { Button("Item") {} }.menuStyle(.button).buttonStyle(.borderless)
                }
            }
        }
        let h = phone(V())
        h.element(label: "scale 1").map { _ = h.tap($0) }
        #expect(h.labels.contains("scale 3") && h.labels.contains("before") && h.labels.contains("Plain"))
        h.element(label: "Open").map { _ = h.tap($0) }
        #expect(h.labels.contains("Item"))
    }
}
