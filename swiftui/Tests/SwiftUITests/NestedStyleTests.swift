@testable @_spi(Host) import SwiftUI
import Foundation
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
    @Test func textsTurnBackIntoStrings() {
        #expect((Text("One ") + Text(2.formatted())).bold()._resolveText(in: SwiftUICore.EnvironmentValues()) == "One 2")
    }
    @Test func rolesNameButtons() { #expect(words(Button(role: .cancel) {}) == ["Cancel"]) }
    @Test func titlesMakeRoomForButtons() throws {
        func bar(_ trailing: String) throws -> (title: [Double], button: [Double], width: Double) {
            let h = phone(NavigationStack { Color.red.navigationTitle("A title in the middle").navigationBarTitleDisplayMode(.inline).toolbar { Text(trailing).accessibilityIdentifier("trailing") } })
            _ = h.render()
            func find(_ e: AccessibilityElement) -> AccessibilityElement? { e.label == "A title in the middle" ? e : e.children.lazy.compactMap(find).first }
            return (try #require(h.accessibilityElements().lazy.compactMap(find).first).frame, try #require(h.frame("trailing")), 402)
        }
        let short = try bar("ok"), long = try bar("Long text")
        #expect(abs(short.title[0] + short.title[2] / 2 - short.width / 2) < 0.5)
        #expect(long.title[0] + long.title[2] <= long.button[0] && long.title[0] > 0 && long.title[2] == short.title[2])
    }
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
    @Test func pathsAsData() throws {
        var path = NavigationPath()
        path.append(3); path.append("three")
        let data = try JSONEncoder().encode(try #require(path.codable))
        #expect(NavigationPath(try JSONDecoder().decode(NavigationPath.CodableRepresentation.self, from: data)) == path)
        struct Plain: Hashable {}
        path.append(Plain())
        #expect(path.codable == nil)
    }
    @Test func foldedSections() {
        struct Page: View { @State var isOpen = true; var body: some View { List { Section("Head", isExpanded: $isOpen) { Text("row") } }.listStyle(.sidebar) } }
        let h = phone(Page())
        #expect(texts([h.render()]) == ["HEAD", "row"])

        h.tap(h.control(label: "HEAD")); h.advance(to: 1); _ = h.render(); h.advance(to: 4)
        #expect(texts([h.render()]) == ["HEAD"])
        #expect(words(List { Section("Head", isExpanded: .constant(false)) { Text("row") } }) == ["HEAD"])
    }
    @Test func placesOfWords() {
        var seen: [(CGRect, Int)] = []
        let view = VStack(spacing: 0) { Text("one"); Text("two three") }
            .overlayPreferenceValue(Text.LayoutKey.self) { layouts in
                GeometryReader { proxy in let _ = seen = layouts.map { (CGRect(origin: proxy[$0.origin], size: .zero), $0.layout.count) }; Color.clear }
            }
        let h = host(300, 200, view)
        for t in 0..<4 { _ = h.render(); h.advance(to: Double(t)) }
        #expect(seen.count == 2 && seen.last?.0.minY == 20 && seen.last?.0.minX == 0)
    }
    @Test func placesOfWordsThatLeave() {
        struct Page: View {
            @State private var isShown = true
            let seen: (Int) -> Void, hide: (@escaping () -> Void) -> Void
            var body: some View {
                VStack { if isShown { Text("one") }; Color.red.frame(width: 20, height: 20).onAppear { hide { isShown = false } } }
                    .overlayPreferenceValue(Text.LayoutKey.self) { layouts in let _ = seen(layouts.count); Color.clear }
            }
        }
        var seen: [Int] = [], hide: (() -> Void)?
        let h = host(300, 200, Page(seen: { seen.append($0) }, hide: { hide = $0 }))
        for t in 0..<6 { _ = h.render(); h.advance(to: Double(t)); if t == 3 { hide?() } }
        #expect(seen.contains(1) && seen.last == 0)
    }
    @Test func preferencesHandedOverUnread() {
        struct Height: PreferenceKey { static let defaultValue = 0; static func reduce(value: inout Int, nextValue: () -> Int) { value += nextValue() } }
        var seen: [Int] = [], made = 0
        let view = VStack {
            Height._delay { height in
                let _ = made += 1
                Color.red.preference(key: Height.self, value: 5).overlay { height._force { Text("height \($0)") } }
            }
            Text.LayoutKey._delay { layouts in
                Text("one").background { GeometryReader { _ in layouts._force { all in let _ = seen.append(all.count); Color.clear } } }
            }
        }
        let h = host(300, 200, view)
        for t in 0..<4 { _ = h.render(); h.advance(to: Double(t)) }
        #expect(texts([h.render()]).contains("height 5"))
        #expect(seen.last == 1 && seen.count < 5 && made == 1)
    }
    @Test func secondaryActionsShareAMenu() {
        let page = NavigationStack { Text("page").toolbar { ToolbarItem(placement: .secondaryAction) { Button("First") {} }; ToolbarItem(placement: .secondaryAction) { Button("Second") {} } } }
        let labels = phone(page).labels
        #expect(labels.filter { $0.contains("More") }.count == 1 && !labels.contains { $0.contains("First") })
    }
}
