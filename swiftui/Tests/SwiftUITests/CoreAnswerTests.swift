import Foundation
@_spi(Host) @testable import SwiftUI
import Testing

/// What test app 30 showed on iOS 18.0 and 27.2.
@MainActor @Suite struct CoreAnswerTests {
    private struct Places: View {
        let report: (String, CGRect) -> Void
        private func probe(_ name: String) -> some View {
            Color.blue.onGeometryChange(for: [CGRect].self) { [$0.frame(in: .global), $0.frame(in: .local), $0.frame(in: .named("outer"))] } action: { for (i, rect) in $0.enumerated() { report("\(name) \(i)", rect) } }
        }
        var body: some View {
            HStack(spacing: 10) {
                probe("turned").frame(width: 50, height: 30).rotationEffect(.degrees(90))
                probe("scaled").frame(width: 50, height: 30).scaleEffect(0.5)
            }
            .padding(20).coordinateSpace(.named("outer"))
        }
    }
    @Test func framesFollowTheEffectsAroundAView() {
        var found: [String: CGRect] = [:]
        let h = host(150, 70, Places { found[$0] = $1 })
        h.update()
        func near(_ name: String, _ r: CGRect) -> Bool { guard let f = found[name] else { return false }; return zip([f.minX, f.minY, f.width, f.height], [r.minX, r.minY, r.width, r.height]).allSatisfy { abs($0 - $1) < 0.01 } }
        #expect(near("turned 0", CGRect(x: 30, y: 10, width: 30, height: 50)) && near("turned 1", CGRect(x: 0, y: 0, width: 50, height: 30)) && near("turned 2", CGRect(x: 30, y: 10, width: 30, height: 50)), "\(found)")
        #expect(near("scaled 2", CGRect(x: 92.5, y: 27.5, width: 25, height: 15)), "\(found)")
    }
    /// A space inside the same effect sees nothing of it.
    @Test func spacesInsideAnEffectDontSeeIt() {
        var inner = CGRect.zero
        let h = host(100, 100, Color.red.frame(width: 20, height: 20).onGeometryChange(for: CGRect.self) { $0.frame(in: .named("in")) } action: { inner = $0 }
            .padding(10).coordinateSpace(.named("in")).scaleEffect(2))
        h.update()
        #expect(inner == CGRect(x: 10, y: 10, width: 20, height: 20), "\(inner)")
    }

    private struct Order: PreferenceKey {
        static let defaultValue = ""
        static func reduce(value: inout String, nextValue: () -> String) { value += nextValue() }
    }
    @Test func backgroundsComeFirstInPreferences() {
        var order = ""
        let h = host(100, 100, Color.clear.preference(key: Order.self, value: "2").overlay { Color.clear.preference(key: Order.self, value: "o") }.background { Color.clear.preference(key: Order.self, value: "b") }
            .onPreferenceChange(Order.self) { order = $0 })
        h.update()
        #expect(order == "b2o")
    }

    @Test func framesKeepPrioritiesInside() {
        let h = host(361, 24, HStack(spacing: 0) {
            Color.red.accessibilityElement().accessibilityLabel("a")
            Color.blue.frame(maxWidth: 70)
            Color.green.frame(minWidth: 180)
            Color.red.layoutPriority(-1).frame(minWidth: 20).accessibilityElement().accessibilityLabel("d")
        })
        #expect(h.element(label: "a").map { abs($0.frame[2] - 55.5) < 0.3 } == true, "\(String(describing: h.element(label: "a")?.frame))")
        #expect(h.element(label: "d").map { abs($0.frame[2] - 55.5) < 0.3 } == true)
    }

    @Test func aTapRunsAllPlainButtonsOfARow() throws {
        var taps: [String] = []
        let h = phone(List {
            HStack { Text("Plain"); Spacer(); Button("Third") { taps.append("3") }; Button("Fourth") { taps.append("4") } }
            HStack { Text("Styled"); Spacer(); Button("Fifth") { taps.append("5") }.buttonStyle(.borderless); Button("Sixth") { taps.append("6") }.buttonStyle(.plain) }
        })
        h.tap(try #require(h.element(label: "Third"))); h.update()
        #expect(taps == ["3", "4"])
        taps = []; h.render(at: 1)
        h.tap(try #require(h.element(label: "Plain"))); h.update()
        #expect(taps == ["3", "4"])
        taps = []
        h.tap(try #require(h.element(label: "Sixth"))); h.update()
        #expect(taps == ["6"])
        taps = []
        h.tap(try #require(h.element(label: "Styled"))); h.update()
        #expect(taps == [])
    }
    @Test func buttonsInLabelsAreElements() throws {
        var last = ""
        let h = phone(List {
            Button { last = "outer" } label: { HStack { Text("Outer"); Spacer(); Button { last = "inner" } label: { Image(systemName: "star").accessibilityLabel("Inner") }.buttonStyle(.borderless) } }
            NavigationLink { Text("Page") } label: { HStack { TextField("Name", text: .constant("")); Text("Next") } }
            Toggle(isOn: .constant(true)) { HStack { Text("Switch"); Button("Seventh") { last = "seventh" }.buttonStyle(.borderless) } }
        })
        #expect((h.element(label: "Outer")?.frame[3] ?? 0) >= 44)
        #expect(h.element(label: "Next")?.children.map(\.role) == ["textField"])
        #expect(h.element(label: "Switch")?.role == "switch")
        h.tap(h.element(label: "Inner"))
        #expect(last == "inner")
        h.tap(h.element(label: "Seventh"))
        #expect(last == "seventh")
        h.tap(h.element(label: "Outer"))
        #expect(last == "outer")
    }
    /// Libraries read sizes of fonts this way.
    @Test func fontsShowWhatTheyAreMadeOf() {
        func type(_ value: Any?) -> String { value.map { String(describing: Mirror(reflecting: $0).subjectType) } ?? "" }
        let bold = Mirror(reflecting: Font.system(size: 20, weight: .bold).italic()).descendant("provider", "base")
        #expect(type(bold) == "StaticModifierProvider<ItalicModifier>")
        let system = bold.flatMap { Mirror(reflecting: $0).descendant("base", "provider", "base") }.map(Mirror.init(reflecting:))
        #expect(system?.descendant("size") as? CGFloat == 20 && system?.descendant("weight") as? Font.Weight == .bold)
        let style = Mirror(reflecting: Font.title).descendant("provider", "base")
        #expect(type(style) == "TextStyleProvider" && style.flatMap { Mirror(reflecting: $0).descendant("style") } as? Font.TextStyle == .title)
        #expect(style.flatMap { Mirror(reflecting: $0).descendant("weight") } as? Font.Weight == nil)
        #expect(type(Mirror(reflecting: Font.body.scaled(by: 2)).descendant("provider", "base")) == "ModifierProvider<ScalePointSizeModifier>")
    }
    /// A view that only holds plain values is compared by them, whatever its `==` says, unless it has `.equatable()`.
    @Test func equatableViewsAreComparedByTheirParts() {
        struct Tens: View, Equatable {
            let value: Int
            nonisolated static func == (a: Self, b: Self) -> Bool { a.value / 10 == b.value / 10 }
            var body: some View { Text("plain \(value)") }
        }
        struct Named: View, Equatable {
            let value: Int, name: String
            nonisolated static func == (a: Self, b: Self) -> Bool { a.value / 10 == b.value / 10 }
            var body: some View { Text("\(name) \(value)") }
        }
        struct Page: View {
            @State private var value = 1
            var body: some View {
                Button("More") { value += 1 }
                Tens(value: value)
                Group { Tens(value: value).equatable() }.accessibilityHint("kept")
                Named(value: value, name: "named")
            }
        }
        let h = phone(VStack { Page() })
        h.tap(h.element(label: "More"))
        #expect(h.labels.sorted() == ["More", "named 1", "plain 1", "plain 2"])
    }
    /// A tab without a picture has its title where the others have theirs.
    @Test func titlesOfTabsWithoutPictures() throws {
        let h = phone(TabView {
            Text("One").tabItem { Text("Words") }
            Text("Two").tabItem { Label("Both", systemImage: "star") }
            Text("Three").tabItem { Image(systemName: "star"); Text("Apart") }
        })
        func texts(_ node: RenderNode, _ y: CGFloat) -> [(String, CGFloat)] {
            let top = y + node.frame.minY
            if case .text(let text) = node.content { return [(text.string, top)] }
            return node.children.flatMap { texts($0, top) }
        }
        let tops = texts(h.render(), 0).filter { ["Words", "Both", "Apart"].contains($0.0) }.map(\.1)
        #expect(tops.count == 3 && Set(tops).count == 1, "\(tops)")
    }
}
