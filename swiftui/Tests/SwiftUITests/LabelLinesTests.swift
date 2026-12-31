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
}
