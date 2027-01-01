import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

@MainActor @Suite struct SegmentTests {
    private struct Page: View {
        let inBar: Bool
        @State private var choice = 0
        private var picker: some View {
            Picker("Map", selection: $choice) { Text(verbatim: "A").tag(0); Text(verbatim: "Longer").tag(1) }.pickerStyle(.segmented)
        }
        var body: some View {
            if inBar {
                NavigationStack { Text(verbatim: "page \(choice)").navigationTitle("T").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .topBarTrailing) { picker } } }
            } else { VStack { Text(verbatim: "page \(choice)"); picker } }
        }
    }
    /// Both are as wide as the wider label and 20 points.
    @Test(arguments: [18, 27]) func segmentsInAToolbarHaveRoomForTheirLabels(ios: Int) throws {
        let h = phone(Page(inBar: true), ios: ios)
        let a = try #require(h.element(label: "A")), long = try #require(h.element(label: "Longer"))
        #expect(abs(a.frame[2] - long.frame[2]) < 1 && a.frame[2] > 50 && a.frame[2] < 80, "\(a.frame) \(long.frame)")
        h.tap(at: CGPoint(x: long.frame[0] + 10, y: long.frame[1] + 10))
        #expect(h.element(label: "page 1") != nil)
    }
    @Test(arguments: [18, 27]) func segmentsOnAPageFillIt(ios: Int) throws {
        let h = phone(Page(inBar: false), ios: ios)
        let a = try #require(h.element(label: "A")), long = try #require(h.element(label: "Longer"))
        #expect(a.frame[2] > 190 && long.frame[0] + long.frame[2] > 390, "\(a.frame) \(long.frame)")
        h.tap(at: CGPoint(x: long.frame[0] + 10, y: long.frame[1] + 10))
        #expect(h.element(label: "page 1") != nil)
    }
}
