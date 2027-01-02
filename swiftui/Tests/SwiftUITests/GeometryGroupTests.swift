import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

private struct Grouped: View {
    let isGroup: Bool
    @State private var isOut = false
    var body: some View {
        let inner = Color.red.frame(width: 20, height: 20).animation(.linear(duration: 2), value: isOut)
        HStack(spacing: 0) {
            Color.clear.frame(width: isOut ? 100 : 0, height: 20)
            if isGroup { inner.geometryGroup() } else { inner }
            Button("Go") { withAnimation(.linear(duration: 1)) { isOut = true } }
        }.frame(width: 300, alignment: .leading)
    }
}
private struct Editing: View {
    @State private var mode = EditMode.inactive
    var body: some View {
        VStack {
            Button("Go") { withAnimation(.linear(duration: 4)) { mode = .active } }
            List { ForEach(["Apple"], id: \.self) { Text($0) }.onDelete { _ in }.onMove { _, _ in } }.listStyle(.plain).environment(\.editMode, $mode)
        }
    }
}
@MainActor private func place(_ nodes: [RenderNode], _ x: CGFloat = 0, _ matches: (RenderNode) -> Bool) -> (x: CGFloat, opacity: Double)? {
    for node in nodes {
        let x = x + node.frame.minX
        if matches(node) { return (x, node.opacity) }
        if let found = place(node.children, x, matches) { return (found.x, found.opacity * node.opacity) }
    }
    return nil
}
@Suite @MainActor struct GeometryGroupTests {
    /// The view's own slow animation is for changes inside the group, so the group moves with the page.
    @Test(arguments: [(true, 50.0), (false, 25.0)]) func groupsMoveAsOne(isGroup: Bool, half: Double) throws {
        let h = host(300, 100, Grouped(isGroup: isGroup)), player = Player(h)
        player.commit(at: 0)
        h.tap(try #require(h.element(label: "Go")))
        player.commit(at: 0)
        let red = try #require(place([player.animator.frame(at: 0.5)]) { if case .shape = $0.content { $0.frame.size == CGSize(width: 20, height: 20) && $0.opacity > 0 } else { false } })
        #expect(abs(red.x - half) < 1)
    }
    /// The row's text and the button beside it move at the list's pace, not at the app's.
    @Test func editingSlidesIn() throws {
        let h = phone(Editing(), ios: 18), player = Player(h)
        player.commit(at: 0)
        func text() throws -> CGFloat { try #require(place([player.animator.frame(at: time)]) { if case .text = $0.content { abs($0.frame.height - 20.3) < 0.5 && $0.frame.width < 60 && $0.frame.width > 35 } else { false } }).x }
        var time = 0.0
        let start = try text()
        h.tap(try #require(h.element(label: "Go")))
        player.commit(at: 0)
        time = 0.15
        let half = try text()
        time = 0.31
        let end = try text()
        #expect(end - start > 35 && abs((half - start) / (end - start) - 0.5) < 0.05)
    }
}
