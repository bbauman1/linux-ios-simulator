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
    @Test func onlyProminentBadgesAreRed() throws {
        let h = phone(NavigationStack {
            List {
                Text("First").badge(3).badgeProminence(.increased)
                NavigationLink("Second") { Text("There") }.badge(4)
                Text("Third").badge(5).badgeProminence(.standard)
            }.badgeProminence(.increased)
        })
        let red = Color.red.resolve(in: EnvironmentValues())
        func reds(_ node: RenderNode) -> Int {
            let own = if case .shape(_, .color(let color), _) = node.content, color == red { 1 } else { 0 }
            return node.children.reduce(own) { $0 + reds($1) }
        }
        #expect(reds(h.render(at: 0)) == 2)
        #expect(h.labels.contains { $0.contains("3") } && h.labels.contains { $0.contains("5") })
    }
    @Test func weatherHasColorsOfItsOwn() {
        let env = EnvironmentValues()
        func colors(_ name: String) -> [Color.Resolved] { env.symbolLayers(.multicolor, name).compactMap { if case .color(let c) = $0 { c } else { nil } } }
        let (white, yellow, cyan) = (Color.white.resolve(in: env), Color.yellow.resolve(in: env), Color.cyan.resolve(in: env))
        #expect(colors("cloud.sun.fill") == [white, yellow] && colors("cloud.sun.rain.fill") == [white, yellow, cyan] && colors("sun.max.fill") == [yellow, yellow])
        #expect(colors("cloud.circle.fill").first == white && env.symbolLayers(.multicolor, "house.fill").isEmpty)
    }
    @Test func paletteColorsDoNotReferToEachOther() {
        var env = EnvironmentValues()
        env.foregroundStyle = AnyShapeStyle(LeveledStyles(styles: [AnyShapeStyle(.secondary), AnyShapeStyle(Color.clear), AnyShapeStyle(Color.red)]))
        let layers = env.symbolLayers(.palette, "xmark.circle.fill")  // the icon library gives the circle the third
        guard case .color(let sign) = layers[0], case .color(let shape) = layers[2] else { Issue.record("no colors"); return }
        #expect(sign == Color.secondary.resolve(in: EnvironmentValues()) && shape == Color.red.resolve(in: env))
    }
}
