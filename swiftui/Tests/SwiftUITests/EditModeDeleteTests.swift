import Foundation
@_spi(Host) @testable import SwiftUI
import Testing

@MainActor @Suite struct EditModeDeleteTests {
    private struct Page: View {
        @State private var rows = ["One", "Two"]
        var body: some View {
            List { ForEach(rows, id: \.self) { Text($0) }.onDelete { rows.remove(atOffsets: $0) } }.environment(\.editMode, .constant(.active))
        }
    }
    @Test func theRedSignShowsAButtonBesideTheRow() {
        let h = phone(Page(), ios: 18)
        let before = h.element(label: "One")?.frame[0] ?? 0
        h.tap(h.element(label: "Remove")); h.advance(to: 2)
        let button = h.element(label: "Delete")
        #expect(button?.role == "button" && button!.frame[2] >= 70 && button!.frame[3] >= 44)
        #expect(abs((h.element(label: "One")?.frame[0] ?? 0) - (before - button!.frame[2])) < 1)
        // A tap elsewhere closes it, the button deletes the row.
        let other = h.element(label: "Two")!.frame, point = CGPoint(x: other[0] + 5, y: other[1] + 5)
        h.touchBegan(at: point, time: 2.1); h.touchEnded(at: point, time: 2.2); h.advance(to: 4)
        #expect(h.element(label: "Delete") == nil && h.labels.contains("One"))
        h.tap(h.element(label: "Remove")); h.advance(to: 6)
        h.tap(h.element(label: "Delete")); h.advance(to: 8)
        #expect(!h.labels.contains("One") && h.labels.contains("Two"))
    }
}
