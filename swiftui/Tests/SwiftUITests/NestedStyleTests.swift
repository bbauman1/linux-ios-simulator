@testable @_spi(Host) import SwiftUI
import Testing

private struct Starred: PrimitiveButtonStyle { func makeBody(configuration: Configuration) -> some View { HStack { Text("star"); Button(configuration) } } }
private struct Outer: ButtonStyle { func makeBody(configuration: Configuration) -> some View { HStack { Text("outer"); configuration.label } } }
private struct Checked: ToggleStyle { func makeBody(configuration: Configuration) -> some View { VStack { Text("check"); Toggle(configuration) } } }
private struct Above: LabeledContentStyle { func makeBody(configuration: Configuration) -> some View { VStack { configuration.content; configuration.label } } }
private struct Framed: LabeledContentStyle { func makeBody(configuration: Configuration) -> some View { VStack { Text("frame"); LabeledContent(configuration) } } }

@Suite @MainActor struct NestedStyleTests {
    private func words(_ view: some View) -> [String] { texts([host(300, 300, view).render()]) }
    private func texts(_ nodes: [RenderNode]) -> [String] { nodes.flatMap { n -> [String] in (({ if case .text(let t) = n.content { [t.string] } else { [] } }) as () -> [String])() + texts(n.children) } }

    @Test func buttonsInStylesLookAsAround() {
        var taps = 0
        let view = Button("Go") { taps += 1 }.buttonStyle(Starred()).buttonStyle(Outer())
        #expect(words(view) == ["star", "outer", "Go"])
        #expect(words(Button("Go") {}.buttonStyle(Starred())) == ["star", "Go"])
    }
    @Test func togglesInStyles() { #expect(words(Toggle("On", isOn: .constant(true)).toggleStyle(Checked())) == ["check", "On"]) }
    @Test func labeledContentStyles() {
        #expect(words(LabeledContent("Name", value: "Ann")) == ["Name", "Ann"])
        #expect(words(LabeledContent("Name", value: "Ann").labeledContentStyle(Above())) == ["Ann", "Name"])
        #expect(words(LabeledContent("Name", value: "Ann").labeledContentStyle(Framed()).labeledContentStyle(Above())) == ["frame", "Ann", "Name"])
        #expect(words(LabeledContent("Name", value: "Ann").labeledContentStyle(Framed())) == ["frame", "Name", "Ann"])
    }
    @Test func rolesNameButtons() { #expect(words(Button(role: .cancel) {}) == ["Cancel"]) }
    @Test func spatialEvents() {
        var seen: [(CGPoint, SpatialEventCollection.Event.Phase)] = [], ids: Set<SpatialEventCollection.Event.ID> = []
        func note(_ events: SpatialEventCollection) { for e in events { seen.append((e.location, e.phase)); ids.insert(e.id) } }
        let h = host(200, 200, Color.red.gesture(SpatialEventGesture().onChanged(note).onEnded(note)))
        _ = h.render()
        h.touchBegan(at: CGPoint(x: 20, y: 30), time: 0); h.touchMoved(at: CGPoint(x: 60, y: 70), time: 0.1); h.touchEnded(at: CGPoint(x: 60, y: 70), time: 0.2)
        #expect(seen.first?.0 == CGPoint(x: 20, y: 30) && seen.first?.1 == .active)
        #expect(seen.last?.0 == CGPoint(x: 60, y: 70) && seen.last?.1 == .ended)
        #expect(ids.count == 1)
    }
}
