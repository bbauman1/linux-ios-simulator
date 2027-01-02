import Testing
@_spi(Host) @testable import SwiftUI

/// What controls and pictures are called for agents and UI tests, as measured with test app 31.
@MainActor @Suite struct NamedControlTests {
    private func elements(_ view: some View) -> [AccessibilityElement] { phone(view).accessibilityElements() }
    @Test func labelsThatAreNotDrawnNameTheirControls() {
        let all = elements(VStack {
            Slider(value: .constant(0.3)) { Text("Volume") }
            Toggle("Quiet", isOn: .constant(true)).labelsHidden()
            Toggle(isOn: .constant(true)) { Label("Star", systemImage: "star") }.labelsHidden()
        })
        #expect(all.map(\.label) == ["Volume", "Quiet", "Star"])
        #expect(all.map(\.role) == ["slider", "switch", "switch"])
    }
    @Test func progressIsOneElement() {
        let all = elements(ProgressView(value: 7, total: 10) { Text("Files") } currentValueLabel: { Text("7 of 10") })
        #expect(all.count == 1 && all[0].label == "Files, 7 of 10" && all[0].value == "70%" && all[0].role == "progressIndicator")
    }
    @Test func symbolsIdentifyTheirButtons() {
        let all = elements(VStack {
            Image(systemName: "trash").accessibilityLabel("Bin")
            Button {} label: { Image(systemName: "plus") }.accessibilityLabel("Add")
            Button {} label: { Image(systemName: "gear") }.accessibilityIdentifier("own")
            Button {} label: { Image(systemName: "star"); Text("Mine").accessibilityIdentifier("text") }
            Button("Plain") {}
        })
        #expect(all.map(\.identifier) == ["trash", "plus", "own", "text", nil])
    }
    @Test func buttonsInACombinedViewStayByThemselves() {
        let all = elements(HStack { Text("One"); Text("Two"); Button("Three") {} }.accessibilityElement(children: .combine))
        #expect(all.count == 1 && all[0].label == "One, Two" && all[0].role == "button" && all[0].children.map(\.label) == ["Three"])
    }
}
