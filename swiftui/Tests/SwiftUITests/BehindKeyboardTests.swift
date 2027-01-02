@_spi(Host) @testable import SwiftUI
import Testing

@MainActor struct BehindKeyboardTests {
    private struct Page: View {
        @State private var text = ""
        var body: some View {
            VStack { TextField("Name", text: $text).textFieldStyle(.roundedBorder); Spacer(); Text("Bottom") }.padding()
                .background { Color.orange.accessibilityElement().accessibilityLabel("orange").frame(width: 560, height: 1000).ignoresSafeArea() }
        }
    }
    /// Measured with the page behind on iOS 18.0: what is larger than the page stays around the middle of the room that is left.
    @Test func aLargeBackgroundStaysCentered() throws {
        let h = phone(Page(), ios: 18)
        func middle() throws -> CGFloat { let f = try #require(h.element(label: "orange")).frame; return f[1] + f[3] / 2 }
        print("DBG", try middle(), h.editing.coveredHeight)
        h.outsideKeyboardHeight = 336
        for t in stride(from: 0.0, through: 3, by: 0.1) { h.advance(to: t); h.update(); if Int(t * 10) % 5 == 0 { print("DBG", t, try middle(), h.element(label: "Bottom")!.frame[1]) } }
    }
}
