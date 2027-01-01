@testable @_spi(Host) import SwiftUI
import Testing

@MainActor @Suite struct RowEdgeTests {
    private struct Rows: View {
        var length: CGFloat?
        var body: some View { List { VStack(alignment: .leading) { Text("a"); Text("b") }.listRowInsets(.leading, length).listRowInsets(.vertical, 0) } }
    }
    @Test func insetsOfSomeEdges() {
        let usual = phone(Rows()).element(label: "b")!.frame, wide = phone(Rows(length: 50)).element(label: "b")!.frame
        #expect(wide[0] == usual[0] + 30, "\(usual) \(wide)")
    }
    @Test func lineHeights() {
        func height(_ rule: AttributedString.LineHeight?) -> Double { phone(Text("a\nb").font(.system(size: 20)).lineHeight(rule).accessibilityIdentifier("t")).element(label: "a\nb")!.frame[3] }
        #expect(height(.multiple(factor: 2)) - height(nil) == 16 && height(.normal) == height(nil) && height(.loose) > height(.normal))
    }
    @Test func pagesWithoutATitle() {
        struct Page: View {
            let kind: ToolbarDefaultItemKind?
            var body: some View { NavigationStack { Text("a").navigationTitle("Title").navigationBarTitleDisplayMode(.inline).toolbar(removing: kind) } }
        }
        #expect(phone(Page(kind: nil)).element(label: "Title") != nil && phone(Page(kind: .search)).element(label: "Title") != nil)
        #expect(phone(Page(kind: .title)).element(label: "Title") == nil)
    }
    @Test func itemsWithNames() {
        let item: ToolbarItem<(), Text> = ToolbarItem(placement: .topBarTrailing) { Text("a") }
        #expect(item._entries.list.count == 1 && ToolbarItem(id: "b") { Text("b") }.id == "b")
        _ = Menu(String("Title"), systemImage: "tag") { Text("a") }
    }
}
