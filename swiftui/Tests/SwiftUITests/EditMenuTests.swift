import Testing
@_spi(Host) @testable import SwiftUI

/// The menu over a field's text closes with any touch outside of it, and that touch still does its work.
@MainActor struct EditMenuTests {
    struct Page: View {
        @State private var text = ""
        @State private var taps = 0
        var body: some View { VStack(spacing: 40) { TextField("Find", text: $text).accessibilityIdentifier("field"); Button("Tapped \(taps)") { taps += 1 } } }
    }
    @Test(arguments: [18, 27]) func aTouchElsewhereClosesIt(ios: Int) {
        let h = phone(Page(), ios: ios)
        var time = 0.0
        func later() { time += 2; h.advance(to: time) }
        func open() { h.tap(h.element(identifier: "field")); later() }
        open(); open()
        #expect(h.labels.contains("Paste"))
        h.tap(h.control(label: "Tapped 0")); later()
        #expect(h.labels.contains("Tapped 1") && !h.labels.contains("Paste"))
        open()
        #expect(h.labels.contains("Paste"))
        h.tap(h.element(label: "AutoFill")); later()
        #expect(!h.labels.contains("Paste"))
    }
}
