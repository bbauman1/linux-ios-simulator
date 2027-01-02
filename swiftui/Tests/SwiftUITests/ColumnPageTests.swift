@testable @_spi(Host) import SwiftUI
import Testing

/// Several views in a page without a stack are below each other.
@MainActor struct ColumnPageTests {
    private struct Lines: View { var body: some View { Text("a"); Text("b"); Text("c") } }
    private func check<V: View>(_ view: V, _ comment: Comment) throws {
        let host = phone(view)
        host.render(); host.render()
        let frames = try ["a", "b", "c"].map { try #require(host.element(label: $0), comment).frame }
        let gaps = (0..<2).map { frames[$0 + 1][1] - frames[$0][1] - frames[$0][3] }  // x, y, width, height
        #expect(gaps.allSatisfy { (0..<20).contains($0) } && abs(gaps[0] - gaps[1]) < 0.01, comment)
    }
    @Test func severalViewsAreAColumn() throws {
        try check(Lines(), "window")
        try check(NavigationStack { Lines().navigationTitle("Title") }, "stack")
        try check(NavigationStack(path: .constant([1])) { Text("root").navigationDestination(for: Int.self) { _ in Lines() } }, "pushed")
        try check(TabView { Tab("Tab", systemImage: "star") { Lines() } }, "tab")
        try check(Text("root").sheet(isPresented: .constant(true)) { Lines() }, "sheet")
        try check(Text("root").fullScreenCover(isPresented: .constant(true)) { Lines() }, "cover")
    }
}

/// Labeled content as a stored value of a class outside the main actor
final class SettingsOutsideTheMainActor {
    let version = LabeledContent("Version", value: "1.0")
}
