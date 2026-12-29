@testable @_spi(Host) import SwiftUI
import Testing

@MainActor private func glassPhone(_ view: some View) -> ViewHost { phone(view.environment(\.systemVersion, 27)) }
private func panes(_ node: RenderNode) -> [GlassDrawing] {
    var own: [GlassDrawing] = []
    if case .glass(let drawing) = node.content { own = [drawing] }
    return own + node.children.flatMap(panes)
}
private struct TwoTabs: View {
    @State private var tab = 0
    var body: some View {
        TabView(selection: $tab) {
            Color.white.tabItem { Label("Shop", systemImage: "bag") }.tag(0)
            Color.white.tabItem { Label("Cart", systemImage: "cart") }.tag(1)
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
    @Test func systemColorsFollowTheLook() {
        var env = EnvironmentValues()
        #expect(Color.blue.resolve(in: env).green == Float(122) / 255)
        env.systemVersion = 27
        #expect(Color.blue.resolve(in: env).green == Float(136) / 255)
    }
}
