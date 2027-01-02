import Testing
import Foundation
@_spi(Host) @testable import SwiftUI

/// Apps make their own menus and alerts with a cover that has a clear background.
@MainActor struct ClearCoverTests {
    final class Log { var gone = 0, taps = 0 }
    struct Page: View {
        let log: Log, background: Color?
        @State private var shows = false
        var body: some View {
            VStack { Button("Open") { shows = true }; Button("Behind") { log.taps += 1 } }
                .frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(red: 1, green: 0, blue: 0)).onDisappear { log.gone += 1 }
                .fullScreenCover(isPresented: $shows) { if let background { inside.presentationBackground(background) } else { inside } }
        }
        private var inside: some View { VStack { Spacer(); Button("Close") { shows = false } } }
    }
    /// Of everything that fills most of the screen.
    private func paints(_ node: RenderNode) -> [String] {
        var all: [String] = []
        if case .shape(_, let paint, _) = node.content, node.frame.height > 700 { all = ["\(paint)"] }
        return all + node.children.flatMap(paints)
    }
    private func open(_ background: Color?) -> (ViewHost, Log, [String]) {
        let log = Log(), h = phone(Page(log: log, background: background))
        let behind = h.control(label: "Behind")
        h.tap(h.control(label: "Open")); h.advance(to: 2)
        let paints = paints(h.tree)
        h.tap(behind); h.advance(to: 3)
        return (h, log, paints)
    }
    private func isRed(_ paints: [String]) -> Bool { paints.contains { $0.contains("red: 1.0, green: 0.0, blue: 0.0") } }
    @Test func aClearBackgroundLeavesThePageInView() {
        let (h, log, after) = open(.clear)
        #expect(isRed(after), "\(after)")
        #expect(log.gone == 0 && log.taps == 0)
        h.tap(h.control(label: "Close")); h.advance(to: 5)
        #expect(h.control(label: "Close") == nil && log.gone == 0)
    }
    @Test func anOpaqueOneCoversIt() {
        let (_, log, after) = open(nil)
        #expect(!isRed(after) && log.taps == 0, "\(after)")
    }
}
