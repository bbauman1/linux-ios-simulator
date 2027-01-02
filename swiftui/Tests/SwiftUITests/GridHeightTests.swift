@_spi(Host) @testable import SwiftUI
import Testing

@MainActor struct GridHeightTests {
    /// Measured with the page layout-grids on iOS 18.0 and 27.2.
    @Test func rowsOfWideCellsShareTheHeight() throws {
        func box(_ name: String) -> some View { Color.red.accessibilityElement().accessibilityLabel(name) }
        let h = host(400, 400, Grid(horizontalSpacing: 6, verticalSpacing: 6) {
            GridRow { box("1"); box("2"); box("3").frame(width: 50) }
            GridRow { box("4").gridCellColumns(3) }
            GridRow { box("5").frame(maxWidth: 40); box("6").gridCellColumns(2) }
        }.frame(width: 300, height: 120))
        for name in ["1", "4", "5", "6"] { #expect(try #require(h.element(label: name)).frame[3] == 36, "\(name)") }
    }
}
