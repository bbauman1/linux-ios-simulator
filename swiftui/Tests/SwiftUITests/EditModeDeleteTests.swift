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
        h.tap(h.element(label: "remove")); h.advance(to: 2)
        let button = h.element(label: "Delete")
        #expect(button?.role == "button" && button!.frame[2] >= 70 && button!.frame[3] >= 44)
        #expect(abs((h.element(label: "One")?.frame[0] ?? 0) - (before - button!.frame[2])) < 1)
        // A tap elsewhere closes it, the button deletes the row.
        let other = h.element(label: "Two")!.frame, point = CGPoint(x: other[0] + 5, y: other[1] + 5)
        h.touchBegan(at: point, time: 2.1); h.touchEnded(at: point, time: 2.2); h.advance(to: 4)
        #expect(h.element(label: "Delete") == nil && h.labels.contains("One"))
        h.tap(h.element(label: "remove")); h.advance(to: 6)
        h.tap(h.element(label: "Delete")); h.advance(to: 8)
        #expect(!h.labels.contains("One") && h.labels.contains("Two"))
    }
    private struct Order: View {
        @State private var rows = ["One", "Two", "Three"]
        var body: some View {
            List { ForEach(rows, id: \.self) { Text($0) }.onMove { rows.move(fromOffsets: $0, toOffset: $1) }.onDelete { _ in } }.environment(\.editMode, .constant(.active))
        }
    }
    /// Names, roles and sizes from Apple's tree of test app 18's page edit-refresh.
    @Test func marksAreNamedAndSizedAsOnIOS() throws {
        let h = phone(Order(), ios: 18)
        let sign = try #require(h.element(label: "remove")), handle = try #require(h.element(label: "Reorder")), text = try #require(h.element(label: "One"))
        #expect(sign.identifier == "minus.circle.fill" && handle.role == "button")
        #expect(abs(handle.frame[2] - 27) < 0.5 && abs(handle.frame[3] - 44) < 0.5, "\(handle.frame) \(text.frame) \(sign.frame)")
        #expect(abs(handle.frame[1] + 22 - (text.frame[1] + text.frame[3] / 2)) < 1)
        // The very top of the handle's area moves the row too.
        let x = handle.frame[0] + 13, y = handle.frame[1] + 3
        h.touchBegan(at: CGPoint(x: x, y: y), time: 1)
        for i in 1...10 { h.touchMoved(at: CGPoint(x: x, y: y + Double(i) * 9), time: 1 + Double(i) * 0.03) }
        h.touchEnded(at: CGPoint(x: x, y: y + 90), time: 1.5); h.advance(to: 3)
        #expect((h.element(label: "One")?.frame[1] ?? 0) > (h.element(label: "Two")?.frame[1] ?? 1000))
    }
}
