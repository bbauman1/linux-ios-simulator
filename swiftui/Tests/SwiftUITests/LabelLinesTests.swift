import Testing
import Foundation
@_spi(Host) @testable import SwiftUI

@MainActor struct LabelLinesTests {
    @Test func secondTextGoesBelowTheFirst() throws {
        let h = phone(VStack {
            LabelLines(label: Group { Text("Title"); Text("More about it") })
            LabelLines(label: Text("Alone"))
        })
        let first = try #require(h.element(label: "Title")).frame, second = try #require(h.element(label: "More about it")).frame
        #expect(first[0] == second[0] && second[1] >= first[1] + first[3] - 0.5 && second[3] < first[3], "\(first) \(second)")
        #expect(h.labels.contains("Alone"))
    }
    /// A large picture as an icon fits into the icon's column, and the row stays as high as the others.
    @Test(arguments: [18, 27]) func picturesAsIcons(ios: Int) throws {
        let large = Image(size: CGSize(width: 512, height: 512)) { $0.fill(Path(CGRect(x: 0, y: 0, width: 512, height: 512)), with: .color(.red)) }
        let h = phone(List {
            Label { Text("Jar") } icon: { large.resizable().scaledToFit() }
            Label("Star", systemImage: "star")
            Text("Last")
        }, ios: ios)
        let rows = try ["Jar", "Star", "Last"].map { try #require(h.element(label: $0)).frame[1] }
        #expect(abs(rows[1] - rows[0] - (rows[2] - rows[1])) < 2, "\(rows)")
    }
}

@MainActor struct SmallAreaTests {
    @Test func ignoringPaddingStopsAtThePaddingsEdge() throws {
        let h = phone(ZStack { Color.red.ignoresSafeArea().accessibilityElement().accessibilityLabel("out"); Color.blue.accessibilityElement().accessibilityLabel("in") }.safeAreaPadding(.horizontal, 30).frame(width: 220, height: 60))
        #expect(try #require(h.element(label: "out")).frame[2] == 220)
        #expect(try #require(h.element(label: "in")).frame[2] == 160)
        let whole = phone(Color.red.ignoresSafeArea().accessibilityElement().accessibilityLabel("out").safeAreaPadding(20))
        #expect(try #require(whole.element(label: "out")).frame[3] == 874)
    }
    @Test func smallContentIsInTheMiddleAlongBothAxes() throws {
        func place(_ axes: Axis.Set) throws -> [Double] {
            let h = phone(ScrollView(axes) { Color.red.frame(width: 40, height: 10).accessibilityElement().accessibilityLabel("box") }.frame(width: 150, height: 40).accessibilityElement(children: .contain).accessibilityLabel("scroll"))
            return try #require(h.element(label: "box")).frame
        }
        let both = try place([.horizontal, .vertical]), one = try place(.vertical)
        #expect(both[1] - one[1] == 15)
    }
}

@MainActor struct ScrollVisibilityTests {
    @Test func rowsThatAScrollViewCutsOffAreNotSeen() {
        final class Seen { var rows: Set<Int> = [] }
        let seen = Seen()
        let h = phone(ScrollView { VStack(spacing: 0) { ForEach(0..<10) { row in Color.red.frame(height: 40).onScrollVisibilityChange { if $0 { seen.rows.insert(row) } else { seen.rows.remove(row) } } } } }.frame(height: 100))
        _ = h.render(at: 0)
        #expect(seen.rows == [0, 1, 2])
    }
}
