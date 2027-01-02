import Testing
@_spi(Host) @testable import SwiftUI

/// Measured with the pages "grids" and "grids-words" of test-apps/30-core-swiftui on iOS 18.0 and 27.2.
@MainActor @Suite struct GridOfferTests {
    @MainActor private final class Offers { var all: [String] = [] }
    private struct Cell: Layout {
        let offers: Offers, name: String, least: CGFloat, ideal: CGFloat, most: CGFloat, words: Bool
        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
            func short(_ v: CGFloat?) -> String { v.map { "\(Double($0))" } ?? "nil" }
            MainActor.assumeIsolated { offers.all.append("\(name) \(short(proposal.width)) \(short(proposal.height))") }
            let width = min(max(proposal.width ?? ideal, least), most)
            return CGSize(width: width, height: words ? (most / max(width, 1)).rounded(.up) * 10 : 20)
        }
        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {}
    }
    private func two(_ o: Offers) -> some View {
        Grid(horizontalSpacing: 1, verticalSpacing: 1) {
            GridRow { Cell(offers: o, name: "a", least: 50, ideal: 80, most: 80, words: true) {}; Cell(offers: o, name: "b", least: 60, ideal: 90, most: 90, words: true) {} }
            GridRow { Cell(offers: o, name: "c", least: 30, ideal: 70, most: 70, words: true) {}; Cell(offers: o, name: "d", least: 90, ideal: 320, most: 320, words: true) {} }
        }
    }
    private func after(_ offers: Offers) -> [String] { offers.all.filter { !$0.hasSuffix("0.0 0.0") && !$0.contains("inf inf") } }

    @Test func cellsChooseOneAfterTheOther() {
        let offers = Offers(), h = host(301, 90, two(offers)); h.update()
        #expect(Array(after(offers).prefix(4)) == ["a 150.0 44.5", "b 150.0 44.5", "c 150.0 44.5", "d 220.0 79.0"])
    }
    @Test func withoutAHeight() {
        let offers = Offers(), h = host(301, 90, two(offers).fixedSize(horizontal: false, vertical: true)); h.update()
        #expect(Array(after(offers).prefix(4)) == ["a 150.0 nil", "b 150.0 nil", "c 150.0 nil", "d 220.0 nil"])
    }
}
