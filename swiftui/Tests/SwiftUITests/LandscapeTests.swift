import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct LandscapeTests {
    private func sideways(_ view: some View) -> ViewHost {
        let h = host(852, 393, view.environment(\.verticalSizeClass, .compact))
        h.safeAreaInsets = EdgeInsets(top: 0, leading: 59, bottom: 21, trailing: 59)
        return h
    }
    private func all(_ node: RenderNode, _ at: CGPoint = .zero) -> [(RenderNode, CGRect)] {
        [(node, node.frame.offsetBy(dx: at.x, dy: at.y))] + node.children.flatMap { all($0, CGPoint(x: at.x + node.frame.minX, y: at.y + node.frame.minY)) }
    }
    @Test func titlesAreSmallAndTabLabelsSitBesideTheirIcons() throws {
        let h = sideways(TabView {
            NavigationStack { List { Text("Row") }.listStyle(.plain).navigationTitle("Title") }.tabItem { Label("Shop", systemImage: "bag") }
            Text("Other").tabItem { Label("Cart", systemImage: "cart") }
        })
        let title = try #require(h.element(label: "Title")), shop = try #require(h.element(label: "Shop"))
        // 44 and 32 points high.
        #expect(abs(title.frame[1] + title.frame[3] / 2 - 22) < 1)
        #expect(abs(shop.frame[1] - 340) < 1.5 && abs(shop.frame[2] - 302) < 1)
        // Lines between rows go on to the edge of the screen.
        #expect(all(h.render()).contains { $0.1.height < 0.6 && abs($0.1.maxX - 852) < 1 && $0.1.minX > 59 })
    }
    @Test func theButtonAfterAnUntitledScreenSaysBack() {
        for ios in [18, 27] {
            let h = phone(NavigationStack { NavigationLink("Go") { Text("Two") }.navigationTitle("") }, ios: ios)
            _ = h.element(label: "Go").map { h.tap($0) }
            #expect(h.labels.contains("Back"))
        }
    }
    @Test func aStackInAStackKeepsItsTitle() {
        let h = phone(NavigationView { NavigationStack { Text("in").navigationBarTitle("Inner", displayMode: .inline) } })
        #expect(h.labels.filter { $0 == "Inner" }.count == 1)
    }
}

@MainActor @Suite struct FrameLimitTests {
    /// In a scroll view nothing proposes a height, yet a limit still holds for what is inside.
    @Test func limitsHoldWithoutAProposal() throws {
        let h = host(200, 400, ScrollView { Color.clear.aspectRatio(2, contentMode: .fit).accessibilityElement().accessibilityLabel("box").frame(maxHeight: 50) })
        let box = try #require(h.element(label: "box"))
        #expect(box.frame[2] == 100 && box.frame[3] == 50)
    }
}
