import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

private struct Page: View {
    let log: (String) -> Void
    @State private var position = ScrollPosition()
    var body: some View {
        VStack {
            Button("Down") { withAnimation(.linear(duration: 0.1)) { position.scrollTo(y: 300) } }
            Button("Jump") { position.scrollTo(y: 600) }
            ScrollView { VStack(spacing: 0) { ForEach(0..<20) { Text("row \($0)").frame(height: 100) } } }
                .scrollPosition($position)
                .onScrollPhaseChange { old, new in log("\(old) \(new)") }
        }
    }
}
@MainActor @Suite struct ScrollPhaseTests {
    @Test func animatedScrollingHasItsPhase() async throws {
        var log: [String] = []
        let h = phone(Page { log.append($0) })
        h.element(label: "Jump").map { _ = h.tap($0) }
        _ = h.render()
        #expect(log == ["idle idle"])
        log = []
        h.element(label: "Down").map { _ = h.tap($0) }
        _ = h.render()
        #expect(log == ["idle animating"])
        try await Task.sleep(for: .seconds(0.4))
        #expect(log == ["idle animating", "animating idle"])
    }
}
