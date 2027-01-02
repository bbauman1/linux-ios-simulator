import Foundation
import Testing
@testable @_spi(Host) import SwiftUI

@MainActor @Suite struct SubviewPreferenceTests {
    struct Gap: PreferenceKey, LayoutValueKey {
        static let defaultValue: CGFloat? = nil
        static func reduce(value: inout CGFloat?, nextValue: () -> CGFloat?) { value = [value, nextValue()].compactMap { $0 }.max() }
    }
    struct Column: Layout {
        func makeCache(subviews: Subviews) -> [CGFloat] { subviews.map { $0[Gap.self] ?? 0 } }
        func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout [CGFloat]) -> CGSize { CGSize(width: 100, height: zip(subviews, cache).map { $0.sizeThatFits(.unspecified).height + $1 }.reduce(0, +)) }
        func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout [CGFloat]) {
            var y = bounds.minY
            for (view, gap) in zip(subviews, cache) { y += gap; view.place(at: CGPoint(x: bounds.minX, y: y), proposal: .unspecified); y += view.sizeThatFits(.unspecified).height }
        }
    }
    struct Part<Content: View>: View {
        @State private var gap: CGFloat?
        let content: Content
        var body: some View { content.onPreferenceChange(Gap.self) { @MainActor value in gap = value }.layoutValue(key: Gap.self, value: gap) }
    }
    struct Stack<Content: View>: View {
        @ViewBuilder let content: Content
        var body: some View { Group(subviews: content) { children in Column { ForEach(children) { Part(content: $0) } } } }
    }
    @Test func preferencesOfSubviewsReachWhatIsAroundThem() {
        let h = host(300, 300, Stack { Text("a").preference(key: Gap.self, value: 20); VStack { Text("b").preference(key: Gap.self, value: 40) } })
        h.render()
        #expect((h.element(label: "b")?.frame[1] ?? 0) - (h.element(label: "a")?.frame[1] ?? 0) > 50)
    }
    struct Names: PreferenceKey {
        static let defaultValue: [String] = []
        static func reduce(value: inout [String], nextValue: () -> [String]) { value += nextValue() }
    }
    /// From outside the container each counts once, and changes inside are heard too.
    @Test func theyCountOnceOutside() {
        final class Log { var inner: [String] = [], outer: [String] = [] }
        struct V: View {
            let log: Log
            @State private var name = "b"
            var body: some View {
                VStack {
                    Group(subviews: Group { Text("a").preference(key: Names.self, value: ["a"]); Text("b").preference(key: Names.self, value: [name]) }) { all in
                        HStack { all[1] }.onPreferenceChange(Names.self) { value in log.inner = value }
                    }
                }.onPreferenceChange(Names.self) { value in log.outer = value }
                Button("Go") { name = "c" }
            }
        }
        let log = Log(), h = host(300, 300, V(log: log))
        h.render()
        #expect(log.inner == ["b"] && log.outer == ["a", "b"])
        h.tap(h.element(label: "Go"))
        h.render()
        #expect(log.inner == ["c"] && log.outer == ["a", "c"])
    }
}
