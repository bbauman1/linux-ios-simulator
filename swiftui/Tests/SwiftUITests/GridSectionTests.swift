@_spi(Host) @testable import SwiftUI
import Testing

@MainActor @Suite struct GridSectionTests {
    private struct Grid: View {
        var pins: PinnedScrollableViews = [], isLong = false
        var body: some View {
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 3), spacing: 0, pinnedViews: pins) {
                    ForEach(0..<2) { section in
                        Section {
                            ForEach(0..<(isLong ? 100 : 4)) { Text(verbatim: "Cell \(section)-\($0)").frame(height: 40) }
                        } header: { Text(verbatim: "Header \(section)").frame(maxWidth: .infinity).frame(height: 30) } footer: { Text(verbatim: "Footer \(section)").frame(height: 20) }
                    }
                }
            }
        }
    }
    @Test(arguments: [PinnedScrollableViews(), .sectionHeaders, .sectionFooters, [.sectionHeaders, .sectionFooters]]) func headersHaveLinesOfTheirOwn(pins: PinnedScrollableViews) {
        let host = phone(Grid(pins: pins))
        func top(_ label: String) -> Double { host.element(label: label)!.frame[1] }
        func middle(_ label: String) -> Double { let f = host.element(label: label)!.frame; return f[0] + f[2] / 2 }
        #expect(abs(middle("Header 0") - 201) < 0.5)
        #expect(top("Cell 0-0") == top("Cell 0-2") && middle("Cell 0-0") < middle("Cell 0-1"))
        // Four cells need two lines, and the next section starts below the footer of the first.
        #expect(abs(top("Cell 0-3") - top("Cell 0-0") - 40) < 0.01 && abs(middle("Cell 0-3") - middle("Cell 0-0")) < 0.01)
        #expect(abs(top("Cell 1-0") - top("Cell 0-0") - 80 - 20 - 30) < 0.01)
        #expect(abs(middle("Footer 0") - 201) < 0.5)
    }
    @Test func headersAndFootersStayInView() {
        let host = phone(Grid(pins: [.sectionHeaders, .sectionFooters], isLong: true))
        func top(_ label: String) -> Double? { host.element(label: label)?.frame[1] }
        let header = top("Header 0")!, footer = top("Footer 0")!
        #expect(footer > 700 && footer < 852)
        host.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: -400))
        #expect(top("Header 0") == header && top("Footer 0") == footer)
        // One section has 34 lines of 40 points.
        host.scroll(at: CGPoint(x: 200, y: 400), by: CGSize(width: 0, height: -1200))
        #expect(top("Header 1") == header && top("Footer 1") == footer)
        #expect(top("Header 0").map { $0 < header } ?? true)
    }
}
