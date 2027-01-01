import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct SegmentRoomTests {
    private struct Page: View {
        @State var choice = 0
        var body: some View {
            HStack {
                Picker("Size", selection: $choice) { Text("i").tag(0); Text("i").tag(1) }.pickerStyle(.segmented)
                Text("Beside")
            }
        }
    }
    /// A segmented picker takes all the room that its neighbors leave.
    @Test func segmentsLeaveOthersTheirRoom() throws {
        let h = phone(Page(), ios: 18), text = try #require(h.element(label: "Beside"))
        #expect(abs(text.frame[0] + text.frame[2] - 402) < 0.5)
    }
    @Test func narrowSegments() throws {
        for (version, widths) in [(18, 21.0...24.0), (27, 32.0...32.0)] {
            let h = phone(Picker("Size", selection: .constant(0)) { Text("i").tag(0); Text("j").tag(1) }.pickerStyle(.segmented).fixedSize(), ios: version)
            #expect(widths.contains(try #require(h.element(label: "j")).frame[2]))
        }
    }
    /// The page below a full sheet keeps the window's color, although the window behind it turns black.
    @Test func pagesBelowSheetsKeepTheirColor() throws {
        struct Page: View {
            @State var isOpen = false
            var body: some View { Button("Open") { isOpen = true }.sheet(isPresented: $isOpen) { Text("Sheet") } }
        }
        let h = phone(Page(), ios: 18)
        h.tap(h.element(label: "Open")); h.advance(to: 5)
        func card(_ node: RenderNode) -> RenderNode? { node.clip != nil && node.transforms.contains { if case .scale(let x, _, _) = $0 { x < 0.95 } else { false } } ? node : node.children.lazy.compactMap(card).first }
        let back = try #require(card(h.render(at: 5))).children[0]
        guard case .shape(_, .color(let color), _) = back.content else { Issue.record("\(back.content)"); return }
        #expect(back.opacity == 1 && color.red == 1 && color.opacity == 1)
    }
}
