import Foundation
@_spi(Host) @testable import SwiftUI
import Testing

@MainActor @Suite struct GroupBoxTests {
    @Test func aBoxTakesTheBackgroundStyle() {
        func paints(_ node: RenderNode) -> [Paint] {
            var found: [Paint] = []
            if case .shape(_, let paint, _) = node.content { found.append(paint) }
            return found + node.children.flatMap(paints)
        }
        let h = host(200, 200, GroupBox("A") { Text("B") }.backgroundStyle(Color(red: 1, green: 0, blue: 0)))
        #expect(paints(h.render()).contains(.color(Color.Resolved(red: 1, green: 0, blue: 0))))
    }
}
