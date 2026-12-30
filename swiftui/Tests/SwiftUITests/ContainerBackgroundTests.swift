import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct ContainerBackgroundTests {
    @Test func storesDrawThemBehindAll() throws {
        let h = host(200, 300, VStack(spacing: 0) {
            Text("Header").containerBackground(for: .subscriptionStoreFullHeight) { Color.red.accessibilityElement().accessibilityLabel("sky") }
            Spacer()
        }.frame(maxWidth: .infinity)._showsContainerBackgrounds(for: [.subscriptionStoreFullHeight]))
        h.render()
        #expect(try #require(h.element(label: "sky")).frame == [0, 0, 200, 300])
    }
    @Test func onlyTheirOwn() {
        let h = host(200, 300, Text("Header").containerBackground(for: .subscriptionStoreFullHeight) { Text("sky") }
            ._showsContainerBackgrounds(for: [.subscriptionStoreHeader]))
        h.render()
        #expect(h.labels == ["Header"])
    }
}
