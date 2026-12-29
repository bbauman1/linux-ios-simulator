@testable @_spi(Host) import SwiftUI
import Testing

@MainActor private func glassPhone(_ view: some View) -> ViewHost { phone(view.environment(\.systemVersion, 27)) }
private func panes(_ node: RenderNode) -> [GlassDrawing] {
    let node = node.collectingGlass()
    guard node.opacity > 0 else { return [] }
    var own: [GlassDrawing] = []
    if case .glass(let drawing) = node.content { own = [drawing] }
    return own + node.children.flatMap(panes)
}
private struct TwoTabs: View {
    @State private var tab = 0
    var body: some View {
        TabView(selection: $tab) {
            Text("Shop page").tabItem { Label("Shop", systemImage: "bag") }.tag(0)
            Text("Cart page").tabItem { Label("Cart", systemImage: "cart") }.tag(1)
        }
    }
}

@MainActor @Suite struct GlassTests {
    @Test func glassSitsBehindItsContentAtItsSize() {
        let glass = panes(host(300, 200, Color.clear.frame(width: 100, height: 40).glassEffect(.clear.tint(.red))).render())
        #expect(glass.count == 1)
        #expect(glass.first?.kind == .clear)
        #expect(glass.first?.tint != nil)
        #expect(glass.first?.shapes.map(\.rect.size) == [CGSize(width: 100, height: 40)])
        #expect(glass.first?.shapes.first?.cornerRadius == 20)
    }
    @Test func glassCanBeTurnedOff() {
        #expect(panes(host(300, 200, Box("a", 50, 50).glassEffect(.identity)).render()).isEmpty)
        #expect(panes(host(300, 200, Box("a", 50, 50).glassEffect(isEnabled: false)).render()).isEmpty)
    }
    @Test func aContainerDrawsItsGlassAsOnePane() {
        let row = HStack(spacing: 10) { Box("a", 50, 50).glassEffect(); Box("b", 50, 50).glassEffect() }
        #expect(panes(host(300, 200, row).render()).count == 2)
        let glass = panes(host(300, 200, GlassEffectContainer(spacing: 30) { row }).render())
        #expect(glass.count == 1)
        #expect(glass.first?.shapes.count == 2)
        #expect(glass.first?.spacing == 30)
    }
    @Test func theTabBarIsGlassOnlyInTheNewLook() {
        #expect(panes(phone(TwoTabs()).render()).isEmpty)
        let glass = panes(glassPhone(TwoTabs()).render())
        #expect(glass.count == 1)
        let size = glass.first?.shapes.first?.rect.size ?? .zero
        #expect(abs(size.width - 188.67) < 0.4 && size.height == 62)
    }
    @Test func theSelectionLiftsIntoALensThatFollowsTheFinger() {
        let host = glassPhone(TwoTabs())
        let y = 874 - 34 - 49 + 31.0, first = CGPoint(x: 157.7, y: y), second = CGPoint(x: 244.3, y: y)
        func selected() -> Int { host.render(); return host.element(label: "Cart page") != nil ? 1 : 0 }
        #expect(selected() == 0)
        host.touchBegan(at: first, time: 1)
        #expect(panes(host.render()).map(\.kind) == [.regular, .lens])
        for i in 1...10 { host.touchMoved(at: CGPoint(x: first.x + (second.x - first.x) * Double(i) / 10, y: y), time: 1 + Double(i) / 60) }
        // The page changes when the finger lifts.
        #expect(selected() == 0)
        #expect(panes(host.render()).map(\.kind) == [.regular, .lens])
        host.touchEnded(at: second, time: 2)
        #expect(selected() == 1)
        #expect(panes(host.render()).map(\.kind) == [.regular])
        host.touchBegan(at: first, time: 3)
        host.touchEnded(at: first, time: 3.2)
        #expect(selected() == 0)
    }
    @Test func systemColorsFollowTheLook() {
        var env = EnvironmentValues()
        #expect(Color.blue.resolve(in: env).green == Float(122) / 255)
        env.systemVersion = 27
        #expect(Color.blue.resolve(in: env).green == Float(136) / 255)
    }
}
