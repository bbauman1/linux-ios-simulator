import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

@MainActor @Suite struct AccessibilityActionTests {
    private struct Row: View {
        @State var log: [String] = []
        @State var stars = 2
        var body: some View {
            VStack {
                Text("Mail").accessibilityAction(named: "Archive") { log.append("archive") }.accessibilityAction { log.append("open") }
                Text("Stars").accessibilityValue("\(stars)").accessibilityAdjustableAction { stars += $0 == .increment ? 1 : -1 }
                Text("Song").accessibilityActions {
                    Button("Play") { log.append("play") }
                    if stars > 2 { Button("Share") { log.append("share") } }
                    Button("Off") {}.disabled(true)
                }
                Text(log.joined(separator: " ")).accessibilityIdentifier("log")
            }
        }
    }
    @Test func actionsAreListedAndRun() throws {
        let h = host(300, 300, Row())
        func names(_ label: String) -> [String]? { h.element(label: label)?.actions.map(\.name) }
        #expect(names("Mail") == ["default", "Archive"])
        #expect(names("Song") == ["Play"])
        #expect(h.perform("Archive", on: h.element(label: "Mail")))
        #expect(h.perform("Play", on: h.element(label: "Song")))
        #expect(!h.perform("Share", on: h.element(label: "Song")))
        #expect(h.element(identifier: "log")?.label == "archive play")
        #expect(h.perform("increment", on: h.element(label: "Stars")))
        #expect(h.element(label: "Stars")?.value == "3")
        #expect(names("Song") == ["Play", "Share"])
        // The buttons aren't on the screen.
        #expect(h.element(label: "Play") == nil)
    }
    @Test func combiningKeepsActionsAndSortsParts() throws {
        let h = host(300, 300, VStack {
            VStack {
                Text("Second")
                Text("First").accessibilitySortPriority(1).accessibilityAction(named: "Flag") {}
            }.accessibilityElement(children: .combine)
            Text("Last").accessibilitySortPriority(-1)
            Text("Middle")
        })
        let all = h.accessibilityElements()
        #expect(all.compactMap(\.label) == ["First, Second", "Middle", "Last"])
        #expect(all.first?.actions.map(\.name) == ["Flag"])
    }
    @Test func hintsAndSwitchedOffModifiers() throws {
        let h = host(300, 300, VStack {
            Button("Send") {}.accessibilityHint("Sends the mail").accessibilityInputLabels(["Send", "Mail it"])
            Text("A").accessibilityHint("no", isEnabled: false).accessibilityHidden(true, isEnabled: false).accessibilityIdentifier("a", isEnabled: false)
            Text("B").accessibilityHidden(true, isEnabled: true)
        })
        let send = try #require(h.element(label: "Send"))
        #expect(send.hint == "Sends the mail" && send.inputLabels == ["Send", "Mail it"])
        let a = try #require(h.element(label: "A"))
        #expect(a.hint == nil && a.identifier == nil)
        #expect(h.element(label: "B") == nil)
    }
}
