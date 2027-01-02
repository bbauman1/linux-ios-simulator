import Foundation
@_spi(Host) @testable import SwiftUI
import Testing

/// Measured on iOS 18.0 and 27.2 with test app 18, pages split-set and split-column.
@MainActor @Suite struct StackedSplitTests {
    private struct ThreeColumns: View {
        @State private var shown = NavigationSplitViewVisibility.automatic
        var body: some View {
            NavigationSplitView(columnVisibility: $shown) { Text("First") } content: { Text("Row").navigationTitle("List").toolbar { Button("New", systemImage: "square.and.pencil") {} } } detail: { Text("Detail") }
        }
    }
    /// The bar of a closed column lies beside the window with it, and isn't taken for one of a page that comes in.
    @Test func aClosedColumnTakesItsBarAlong() {
        var wide = EnvironmentValues()
        (wide.systemVersion, wide.isWideWindow, wide.horizontalSizeClass) = (18, true, .regular)
        let h = ViewHost(size: CGSize(width: 834, height: 1210), safeAreaInsets: EdgeInsets(top: 24, leading: 0, bottom: 20, trailing: 0), environment: wide, rootView: ThreeColumns())
        func symbols(_ node: RenderNode, _ x: CGFloat) -> [CGFloat] {
            var found = node.children.flatMap { symbols($0, x + node.frame.minX) }
            if case .image = node.content { found.append(x + node.frame.minX) }
            return found
        }
        h.advance(to: 2)
        #expect(symbols(h.render(), 0).filter { $0 > 40 }.isEmpty)
    }
    private struct ConstantPage: View {
        @State private var isOpen = true
        var body: some View {
            NavigationSplitView(columnVisibility: .constant(isOpen ? .all : .detailOnly)) { Button("In the sidebar") {} } detail: { Button("Change") { isOpen.toggle() } }
        }
    }
    /// The button works although nothing keeps what it writes, until the app asks for something else.
    @Test(arguments: [18, 27]) func aConstantDoesNotLockTheSidebar(version: Int) {
        var wide = EnvironmentValues()
        (wide.systemVersion, wide.isWideWindow, wide.horizontalSizeClass) = (version, true, .regular)
        let h = ViewHost(size: CGSize(width: 1210, height: 834), safeAreaInsets: EdgeInsets(top: 24, leading: 0, bottom: 20, trailing: 0), environment: wide, rootView: ConstantPage())
        h.advance(to: 1); #expect(h.labels.contains("In the sidebar"))
        h.tap(h.element(label: "Hide Sidebar")); h.advance(to: 3); #expect(!h.labels.contains("In the sidebar"))
        h.tap(h.element(label: "Show Sidebar")); h.advance(to: 5); #expect(h.labels.contains("In the sidebar"))
        h.tap(h.element(label: "Change")); h.advance(to: 7); #expect(!h.labels.contains("In the sidebar"))
    }
    private struct SetPage: View {
        @State private var many: Set<Int> = []
        var body: some View {
            NavigationSplitView { List(0..<5, id: \.self, selection: $many) { Text("Row \($0)") } } detail: { Text("Chosen \(many.sorted().map(String.init).joined(separator: ","))") }
        }
    }
    @Test func aTapOpensTheDetailForASetToo() {
        let h = phone(SetPage())
        h.tap(h.element(label: "Row 2")); h.advance(to: 3)
        #expect(h.labels.contains("Chosen 2"))
    }
    private struct ColumnPage: View {
        @State private var column = NavigationSplitViewColumn.sidebar
        @State private var one: Int?
        var body: some View {
            NavigationSplitView(preferredCompactColumn: $column) {
                List(0..<3, id: \.self, selection: $one) { Text("Row \($0)") }.onChange(of: one) { _, new in if new == 2 { column = .detail } }
            } content: { Text("Content \(one ?? -1)") } detail: { Text("Detail \(one ?? -1)") }
        }
    }
    @Test(arguments: [(1, "Content 1"), (2, "Detail 2")]) func theAppsColumnWins(row: Int, shown: String) {
        let h = phone(ColumnPage())
        h.tap(h.element(label: "Row \(row)")); h.advance(to: 3)
        #expect(h.labels.contains(shown))
    }
}
