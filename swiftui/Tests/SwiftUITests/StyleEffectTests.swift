import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct StyleEffectTests {
    private func all(_ view: some View) -> [RenderNode] {
        func flat(_ node: RenderNode) -> [RenderNode] { [node] + node.children.flatMap(flat) + (node.mask ?? []).flatMap(flat) }
        return flat(host(200, 200, view).render())
    }
    @Test func stylesCastShadows() {
        let drop = ShadowStyle.drop(color: .red, radius: 4, y: 2)
        #expect(all(Circle().fill(.blue.shadow(drop))).compactMap(\.shadow).map(\.radius) == [4])
        #expect(all(Text("a").foregroundStyle(.blue.shadow(drop))).compactMap(\.shadow).map(\.offset.height) == [2])
        #expect(all(Text("a").background(.background.shadow(drop), in: Capsule())).compactMap(\.shadow).count == 1)
        #expect(all(Text("a").background(.shadow(drop), in: Capsule())).compactMap(\.shadow).count == 1)
        #expect(all(VStack { Text("a"); Image(systemName: "star") }.foregroundStyle(.primary.shadow(drop).shadow(.drop(radius: 1)))).compactMap(\.shadow).count == 4)
        #expect(all(Circle().fill(.regularMaterial.blendMode(.multiply))).compactMap(\.blendMode) == [.multiply])
    }
    @Test func anAccentColorLeavesBorderedButtonsGray() {
        func fills(_ view: some View) -> Set<Color.Resolved> { Set(all(view).compactMap { if case .shape(_, .color(let color), _) = $0.content { color } else { nil } }) }
        let button = Button("a") {}.buttonStyle(.bordered)
        // Neither do switches
        let toggle = Toggle("On", isOn: .constant(true))
        #expect(fills(toggle.accentColor(.red)) == fills(toggle) && fills(toggle.tint(.red)) != fills(toggle))
        #expect(fills(button.accentColor(.red)) == fills(button) && fills(button.tint(.red)) != fills(button))
        // `Color.accentColor` follows `accentColor`, not `tint`, so a title in it can be read on a button with a white tint.
        let dot = Circle().fill(Color.accentColor)
        #expect(fills(dot.tint(.red)) == fills(dot) && fills(dot.accentColor(.red).tint(.green)) == fills(dot.accentColor(.red)) && fills(dot.accentColor(.red)) != fills(dot))
    }
    @Test func innerShadowsStayInside() {
        let nodes = all(Circle().fill(.blue.shadow(.inner(radius: 3))))
        #expect(nodes.compactMap(\.shadow).isEmpty && nodes.contains { $0.compositing == .sourceOut } && nodes.contains { $0.mask?.count == 1 && $0.compositing == .group })
        #expect(Set(nodes.map(\.id)).count >= 5)
    }
    @Test func stylesMayReferToTheStyleAround() {
        func paint(_ view: some View) -> Paint? { for node in all(view) { if case .text(let text) = node.content { return text.runs[0].paint } }; return nil }
        let half = Color.primary.resolve(in: EnvironmentValues())
        guard case .color(let color) = paint(VStack { Text("a") }.foregroundStyle(HierarchicalShapeStyle.primary.opacity(0.5))) else { Issue.record(); return }
        #expect(abs(color.opacity - half.opacity / 2) < 0.01)
        #expect(paint(VStack { Text("a") }.foregroundStyle(ForegroundStyle().opacity(0.5))) != nil)
        #expect(paint(VStack { Text("a") }.foregroundStyle(HierarchicalShapeStyle.secondary.opacity(0.5))) != nil)
    }
    @Test func filtersAtRestChangeNothing() {
        for resting: ColorMatrix in [.hueRotation(0), .saturation(1), .brightness(0), .contrast(1)] { #expect(resting.changesNothing) }
        for other: ColorMatrix in [.saturation(1.01), .brightness(0.01), .hueRotation(0.01), .invert] { #expect(!other.changesNothing) }
    }
}
