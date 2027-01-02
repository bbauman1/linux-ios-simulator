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
    /// Measured with the page "grid-spans".
    @Test func cellsOverAllColumnsDontHoldTheOthersBack() {
        func box(_ name: String) -> some View { Color.red.accessibilityElement().accessibilityLabel(name) }
        let h = host(300, 50, Grid(horizontalSpacing: 4, verticalSpacing: 4) {
            GridRow { box("1"); box("2").frame(width: 50, height: 20) }
            GridRow { box("3").gridCellColumns(2) }
        })
        #expect(h.element(label: "1")?.frame == [0, 0, 246, 23]); #expect(h.element(label: "3")?.frame == [0, 27, 300, 23])
    }
    /// Measured with the page "list-widths" on iOS 18.0. On iOS 27.2 the margins stay the same.
    @Test(arguments: [(320.0, 16.0, 32.0), (360, 20, 36), (374, 20, 40)]) func narrowListsHaveSmallerMargins(_ width: Double, _ card: Double, _ text: Double) throws {
        let h = host(CGFloat(width), 200, List { Text("Row").listRowBackground(Color.red.accessibilityElement().accessibilityLabel("card")) }); h.update(); h.update()
        #expect(h.element(label: "card")?.frame[0] == card); #expect(h.element(label: "Row")?.frame[0] == text)
    }
}
