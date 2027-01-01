import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct SegmentWidthTests {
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
        for (version, width) in [(18, 22.0), (27, 32.0)] {
            let h = phone(Picker("Size", selection: .constant(0)) { Text("i").tag(0); Text("j").tag(1) }.pickerStyle(.segmented).fixedSize(), ios: version)
            #expect(try #require(h.element(label: "j")).frame[2] == width)
        }
    }
}
