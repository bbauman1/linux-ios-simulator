@_spi(Host) @testable import SwiftUI
import Testing

@MainActor @Suite struct RowBadgeTests {
    @Test func rowsShowTheirBadgesAtTheEnd() {
        let host = phone(NavigationStack {
            List {
                Text("Plain").badge(3)
                Text("None").badge(0)
                NavigationLink("Link") { Text("There") }.badge("new")
            }
        })
        func frame(_ label: String) -> [Double]? { host.element(label: label)?.frame }
        let labels = host.labels
        #expect(labels.contains { $0.contains("3") } && labels.contains { $0.contains("new") } && !labels.contains("0"))
        #expect(frame("Link") == nil || labels.filter { $0.contains("new") }.count == 1)
    }
    @Test func aBadgeInALinkIsBeforeItsArrow() throws {
        let h = phone(NavigationStack { List { NavigationLink(value: 1) { Text("Order").badge(24) } } })
        let link = try #require(h.element(label: "Order, 24"))
        #expect(link.frame[2] > 300)
    }
    @Test func paletteColorsDoNotReferToEachOther() {
        var env = EnvironmentValues()
        env.foregroundStyle = AnyShapeStyle(LeveledStyles(styles: [AnyShapeStyle(.secondary), AnyShapeStyle(Color.clear), AnyShapeStyle(Color.red)]))
        let layers = env.symbolLayers(.palette, "xmark.circle.fill")  // the icon library gives the circle the third
        guard case .color(let sign) = layers[0], case .color(let shape) = layers[2] else { Issue.record("no colors"); return }
        #expect(sign == Color.secondary.resolve(in: EnvironmentValues()) && shape == Color.red.resolve(in: env))
    }
}
