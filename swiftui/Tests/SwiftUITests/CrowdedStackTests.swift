@_spi(Host) @testable import SwiftUI
import Testing

@MainActor struct CrowdedStackTests {
    /// Measured with the page labels of 30-core-swiftui on iOS 18.0: a child that can't be as small as its share is offered no more than that.
    @Test func textsBesideATallViewAreCut() throws {
        let h = host(400, 300, VStack(spacing: 0) {
            HStack { Text("one\ntwo"); Color.red.frame(width: 50, height: 250) }
            ForEach(0..<9) { _ in Color.blue.frame(height: 20) }
        })
        #expect(try #require(h.element(label: "one\ntwo")).frame[3] == 20)
    }
}
