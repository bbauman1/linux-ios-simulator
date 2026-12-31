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
    @Test func givenToTheStoreItself() throws {
        let h = host(200, 300, Text("Header").frame(maxWidth: .infinity, maxHeight: .infinity)._showsContainerBackgrounds(for: [.subscriptionStoreFullHeight])
            .containerBackground(for: .subscriptionStoreFullHeight) { Color.red.accessibilityElement().accessibilityLabel("sky") })
        h.render()
        #expect(try #require(h.element(label: "sky")).frame == [0, 0, 200, 300])
        #expect(h.labels.filter { $0 == "sky" }.count == 1)
    }
    @Test func onlyTheirOwn() {
        let h = host(200, 300, Text("Header").containerBackground(for: .subscriptionStoreFullHeight) { Text("sky") }
            ._showsContainerBackgrounds(for: [.subscriptionStoreHeader]))
        h.render()
        #expect(h.labels == ["Header"])
    }
    @Test func settles() {
        struct Page<Content: View>: View {
            let content: Content
            @State private var count = 0
            var body: some View { ScrollView { content }._showsContainerBackgrounds(for: [.subscriptionStoreFullHeight]).onAppear { count += 1 } }
        }
        struct Marketing: View {
            let isLarge: Bool, act: () -> Void
            var body: some View { Text("Header").containerBackground(for: .subscriptionStoreFullHeight) { Button("sky", action: act) } }
        }
        var made = 0
        let h = host(200, 300, Page(content: Marketing(isLarge: true, act: { made += 1 })))
        h.render()
        let evaluations = h.bodyCounts.values.reduce(0, +)
        h.render(); h.render()
        #expect(h.bodyCounts.values.reduce(0, +) == evaluations && h.labels.contains("sky") && evaluations < 60)
    }
}
