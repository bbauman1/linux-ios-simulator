import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

/// Numbers from the pages `layout-grids` and `layout-fits` of test-apps/18-details-swiftui on iOS 18.0.
@MainActor @Suite struct GridShareTests {
    private func box(_ name: String) -> some View { Color.red.accessibilityElement().accessibilityLabel(name) }
    private func close(_ a: [Double]?, _ x: Double, _ width: Double) -> Bool { a.map { abs($0[0] - x) < 0.5 && abs($0[2] - width) < 0.5 } ?? false }

    @Test func spanningCellsMakeTheirColumnsFlexible() {
        let h = host(300, 120, Grid(horizontalSpacing: 6, verticalSpacing: 6) {
            GridRow { box("1"); box("2"); box("3").frame(width: 50) }
            GridRow { box("4").gridCellColumns(3) }
            GridRow { box("5").frame(maxWidth: 40); box("6").gridCellColumns(2) }
        })
        #expect(close(h.element(label: "1")?.frame, 0, 111.33) && close(h.element(label: "2")?.frame, 117.33, 111.33))
        #expect(close(h.element(label: "3")?.frame, 242.33, 50) && close(h.element(label: "4")?.frame, 0, 300) && close(h.element(label: "6")?.frame, 117.33, 182.67))
    }
    @Test func aFixedColumnLeavesTheRestToTheOthers() {
        let h = host(300, 50, Grid(horizontalSpacing: 10) { GridRow { box("1"); box("2").frame(width: 50) } })
        #expect(close(h.element(label: "1")?.frame, 0, 240) && close(h.element(label: "2")?.frame, 250, 50))
    }
    /// As wide as the texts became, not as they were offered.
    @Test func columnsAreAsWideAsTheirCells() {
        struct Steps: Layout {
            func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { CGSize(width: (min(proposal.width ?? 200, 200) / 40).rounded(.down) * 40, height: 10) }
            func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { for view in subviews { view.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size)) } }
        }
        let h = host(210, 50, Grid(horizontalSpacing: 10) { GridRow { Steps { box("1") }; box("2").frame(width: 100) } })
        #expect(close(h.element(label: "1")?.frame, 10, 80) && close(h.element(label: "2")?.frame, 100, 100))
    }
    @Test func viewThatFitsMeasuresAtTheWidthItHas() {
        let text = "This one has several lines when the room is narrow"
        let h = host(120, 45, ViewThatFits(in: .vertical) { Text(text); Text("One line") })
        #expect(h.labels.contains("One line") && !h.labels.contains(text))
        #expect(host(120, 200, ViewThatFits(in: .vertical) { Text(text); Text("One line") }).labels.contains(text))
    }
    /// A row aligned to baselines takes the one of the view that fits, not of those left out.
    @Test func viewThatFitsHasTheBaselineOfItsChoice() {
        let h = host(200, 100, HStack(alignment: .firstTextBaseline) { Text("A"); ViewThatFits(in: .horizontal) { Text("B").frame(width: 500); Text("C") } })
        let a = h.element(label: "A")?.frame, c = h.element(label: "C")?.frame
        #expect(a != nil && a?[1] == c?[1] && abs((a?[1] ?? 0) + (a?[3] ?? 0) / 2 - 50) < 2)
    }
    /// The views that weren't chosen are there as well, but only one popover opens.
    @Test func viewThatFitsPresentsOnce() {
        struct Choices: View {
            @State var isOpen = false
            func row(_ width: CGFloat) -> some View { Button("Open \(Int(width))") { isOpen = true }.frame(width: width, height: 20).sheet(isPresented: $isOpen) { Text("Tip \(Int(width))") } }
            var body: some View { ViewThatFits(in: .horizontal) { row(500); ForEach([450, 400, 200, 100], id: \.self) { row($0) } } }
        }
        let h = host(390, 700, Choices())
        h.tap(h.control(label: "Open 200"))
        #expect(h.labels.filter { $0.hasPrefix("Tip") } == ["Tip 200"])
    }
}
