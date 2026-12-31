import Foundation
@_spi(Host) @testable import SwiftUI
import Testing

/// Measured on iOS 18.0 and 27.2 with test app 18, pages split-set and split-column.
@MainActor @Suite struct StackedSplitTests {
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
