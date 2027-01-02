import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

private struct Songs: View {
    @State private var text = ""
    var body: some View {
        NavigationStack { List { Text("Song 1") }.listStyle(.plain).navigationTitle("Music").searchable(text: $text, prompt: "Songs") }
    }
}
/// Where a text is drawn, and how visible it is.
@MainActor private func place(_ node: RenderNode, _ text: String, _ at: CGPoint = .zero) -> (origin: CGPoint, opacity: Double)? {
    let at = CGPoint(x: at.x + node.frame.minX, y: at.y + node.frame.minY)
    if case .text(let drawn) = node.content, "\(drawn)".contains(text) { return (at, node.opacity) }
    for child in node.children { if let found = place(child, text, at) { return (found.origin, found.opacity * node.opacity) } }
    return nil
}
@Suite @MainActor struct SearchMotionTests {
    /// Measured on iOS 18.0: 0.3 seconds, ease in-out. The title is gone at once, and Cancel comes in beside the field.
    @Test func searchOpensAsOnIOS() throws {
        let h = phone(Songs(), ios: 18), player = Player(h)
        player.commit(at: 0)
        #expect(h.tap(h.element(label: "Search")))
        player.commit(at: 0)
        let start = player.animator.frame(at: 0), half = player.animator.frame(at: 0.15), end = player.animator.frame(at: 0.35)
        let rows = try [start, half, end].map { try #require(place($0, "Song 1")).origin.y }
        #expect(rows[0] - rows[2] > 60 && abs((rows[0] - rows[1]) / (rows[0] - rows[2]) - 0.5) < 0.03)
        #expect((place(half, "Music")?.opacity ?? 0) < 0.01)
        let cancel = try [half, end].map { try #require(place($0, "Cancel")) }, fields = try [half, end].map { try #require(place($0, "Songs")).origin.y }
        #expect(abs(cancel[0].origin.x - cancel[1].origin.x - 32) < 2 && abs(cancel[0].opacity - 0.5) < 0.05)
        #expect(abs((cancel[0].origin.y - fields[0]) - (cancel[1].origin.y - fields[1])) < 0.5)
    }
}
