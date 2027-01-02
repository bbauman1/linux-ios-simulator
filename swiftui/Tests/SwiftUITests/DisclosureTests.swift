@testable @_spi(Host) import SwiftUI
import Testing

@MainActor @Suite struct DisclosureTests {
    struct Item: Identifiable { let id: String; var parts: [Item]? }
    @Test func outlinesOpenAndClose() {
        let items = [Item(id: "fruit", parts: [Item(id: "apple"), Item(id: "berries", parts: [Item(id: "cherry")])]), Item(id: "tea")]
        let host = phone(List(items, children: \.parts) { Text($0.id) })
        #expect(host.labels.contains("fruit") && !host.labels.contains("apple"))
        host.tap(host.control(label: "fruit"))
        host.tap(host.control(label: "berries"))
        #expect(host.labels.contains("cherry"))
        host.tap(host.control(label: "fruit"))
        #expect(!host.labels.contains("apple") && !host.labels.contains("cherry") && host.labels.contains("tea"))
    }
    @Test func outlinesStartFromOneRoot() {
        let root = Item(id: "fruit", parts: [Item(id: "apple"), Item(id: "berries", parts: [Item(id: "cherry")])])
        let outline: OutlineGroup<[Item], String, Text, Text, DisclosureGroup<Text, OutlineSubgroupChildren>> = OutlineGroup(root, children: \.parts) { Text($0.id) }
        let host = phone(List { outline })
        #expect(host.labels.contains("fruit") && !host.labels.contains("apple"))
        host.tap(host.control(label: "fruit"))
        host.tap(host.control(label: "berries"))
        #expect(host.labels.contains("cherry"))
    }
    @Test func headersStayUntilTheirSectionEnds() {
        let host = host(200, 200, ScrollView {
            LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) {
                ForEach(0..<2) { n in Section { Box("body\(n)", 200, 300) } header: { Box("head\(n)", 200, 40) } }
            }
        })
        func scroll(_ y: CGFloat) { host.scroll(at: CGPoint(x: 100, y: 150), by: CGSize(width: 0, height: -y)) }
        #expect(host.frame("head0")![1] == 0)
        scroll(100)
        #expect(host.frame("head0")![1] == 0 && host.frame("body0")![1] == -60)
        // The next header pushes it out.
        scroll(220)
        #expect(host.frame("head1")![1] == 20 && host.frame("head0")![1] == -20)
        scroll(60)
        #expect(host.frame("head1")![1] == 0)
    }
}
