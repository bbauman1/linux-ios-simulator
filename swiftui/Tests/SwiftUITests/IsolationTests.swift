import Foundation
@_spi(Host) @testable import SwiftUI
import Testing

// Apple's texts and pictures don't belong to the main actor, so neither do extensions of them in apps. These compile only then.
extension Text { init(shouting word: String) { self.init(verbatim: word.uppercased()) } }
extension Image { static func named(_ name: String) -> Image { Image(systemName: name) } }
nonisolated private func loud(_ word: String) -> Text { Text(shouting: word) }
nonisolated private func star() -> Image { .named("star") }

@MainActor @Suite struct IsolationTests {
    private struct Bar: View {
        var body: some View {
            NavigationStack {
                VStack { loud("hello"); star() }
                    .toolbar {
                        ToolbarItem(placement: .status) { Text("Status") }
                        ToolbarItem(placement: .bottomBar) { Button("Left") {} }
                    }
            }
        }
    }
    @Test func textsAreMadeAnywhere() { #expect(phone(Bar(), ios: 18).labels.contains("HELLO")) }
    @Test func aStatusIsInTheMiddle() {
        let h = phone(Bar(), ios: 18)
        let status = h.element(label: "Status")!.frame, left = h.element(label: "Left")!.frame
        // As in Apple's picture: in the middle of what the margin before "Left" leaves.
        #expect(abs(status[0] + status[2] / 2 - 209) < 1)
        #expect(left[0] < 30)
    }
}
