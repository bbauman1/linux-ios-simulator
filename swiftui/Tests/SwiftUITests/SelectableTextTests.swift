import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct SelectableTextTests {
    @Test func restingAFingerOffersToCopy() {
        let old = TextEditing.clipboard
        defer { TextEditing.clipboard = old }
        var copied = ""
        TextEditing.clipboard = ({ copied }, { copied = $0 })
        let h = phone(VStack(spacing: 40) { Text("Order 1234").textSelection(.enabled); Text("Plain"); Button("Other") {} })
        func middle(_ label: String) -> CGPoint { let f = h.element(label: label)!.frame; return CGPoint(x: f[0] + f[2] / 2, y: f[1] + f[3] / 2) }
        #expect(!h.longPress(at: middle("Plain")))
        let place = middle("Order 1234")
        h.touchBegan(at: place, time: 1)
        h.advance(to: 1.6)
        h.touchEnded(at: place, time: 1.7)
        _ = h.render()
        #expect(h.labels.contains("Copy") && !h.labels.contains("Paste"))
        h.element(label: "Copy").map { _ = h.tap($0) }
        #expect(copied == "Order 1234" && !h.labels.contains("Copy"))
        // Another tap closes the menu.
        h.longPress(at: place)
        #expect(h.labels.contains("Copy"))
        let empty = CGPoint(x: 200, y: 800)
        h.touchBegan(at: empty, time: 3); h.touchEnded(at: empty, time: 3.05)
        #expect(!h.labels.contains("Copy"))
    }
    @Test func accessibilityStandsForViews() {
        let h = phone(VStack {
            Color.red.frame(width: 100, height: 20).accessibilityRepresentation { Button("Volume") {} }
            Button("Quiet") {}.accessibilityRemoveTraits(.isButton)
        })
        #expect(h.element(label: "Volume")?.role == "button")
        #expect(h.element(label: "Quiet")?.role == "staticText")
    }
}
