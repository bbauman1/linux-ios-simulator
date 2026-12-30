import Testing
@_spi(Host) @testable import SwiftUI

/// Smaller texts under navigation titles.
@MainActor struct SubtitleTests {
    private func screen(_ mode: NavigationBarItem.TitleDisplayMode, isOwn: Bool = false) -> some View {
        NavigationStack {
            List(1..<60, id: \.self) { Text("Row \($0)") }
                .navigationTitle("Harbor").navigationBarTitleDisplayMode(mode)
                .navigationSubtitle("12 boats")
                .toolbar {
                    if isOwn {
                        ToolbarItem(placement: .subtitle) { Text("small") }
                        ToolbarItem(placement: .largeSubtitle) { Text("large") }
                        ToolbarItem(placement: .largeTitle) { Text("Own title") }
                    }
                }
        }
    }
    @Test func aLargeTitleHasItsSubtitleBelow() throws {
        let h = phone(screen(.large), ios: 27)
        let title = try #require(h.element(label: "Harbor")), small = try #require(h.element(label: "12 boats"))
        // As on iOS 27.2: 38.3 points between their tops, and the list 26.3 below the subtitle's.
        #expect(abs(small.frame[1] - title.frame[1] - 38.33) < 0.5 && small.frame[0] == title.frame[0])
        let row = try #require(h.element(label: "Row 1"))
        #expect(row.frame[1] > small.frame[1] + small.frame[3])
    }
    @Test func aSmallTitleHasItsSubtitleInTheMiddle() throws {
        let h = phone(screen(.inline), ios: 27)
        let title = try #require(h.element(label: "Harbor")), small = try #require(h.element(label: "12 boats"))
        #expect(abs(title.frame[0] + title.frame[2] / 2 - small.frame[0] - small.frame[2] / 2) < 1)
        #expect(small.frame[1] > title.frame[1])
    }
    @Test func viewsOfTheAppReplaceTheTexts() {
        let large = phone(screen(.large, isOwn: true), ios: 27).labels, small = phone(screen(.inline, isOwn: true), ios: 27).labels
        #expect(large.contains("large") && large.contains("Own title") && !large.contains("small") && !large.contains("12 boats") && !large.contains("Harbor"))
        #expect(small.contains("small") && small.contains("Harbor") && !small.contains("large") && !small.contains("12 boats"))
    }
    @Test func theTitleMakesRoomForAHighView() throws {
        func top(_ height: CGFloat) throws -> Double {
            let view = NavigationStack { List(1..<60, id: \.self) { Text("Row \($0)") }.navigationTitle("Harbor").toolbar { ToolbarItem(placement: .largeSubtitle) { Text("own").frame(height: height) } } }
            return try #require(phone(view, ios: 27).element(label: "Row 1")).frame[1]
        }
        #expect(try abs(top(60) - top(26) - 34) < 0.01)
    }
    @Test func iOS18HasNoSubtitles() { #expect(!phone(screen(.large), ios: 18).labels.contains("12 boats")) }
}
