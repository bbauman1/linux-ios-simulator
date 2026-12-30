import Testing
@_spi(Host) @testable import SwiftUI

private struct Fruit: Identifiable { let id: Int, name: String, weight: Double }
@MainActor @Suite struct TableTests {
    private struct Page: View {
        @State var order = [KeyPathComparator(\Fruit.name)]
        @State var chosen = Set<Int>()
        let fruits = [Fruit(id: 1, name: "Pear", weight: 3), Fruit(id: 2, name: "Apple", weight: 5)]
        var body: some View {
            Table(selection: $chosen, sortOrder: $order) {
                TableColumn("Name", value: \.name)
                TableColumn("Weight", value: \.weight) { Text("\(Int($0.weight)) kg") }
                TableColumn("More") { fruit in Text("more \(fruit.id)") }.width(80)
            } rows: {
                Section("Fruit") { ForEach(fruits.sorted(using: order)) { fruit in TableRow(fruit) } }
            }
        }
    }
    @Test func columnsNeedNoOrder() {
        let h = phone(Table([Fruit(id: 1, name: "Pear", weight: 3)], selection: .constant(Int?.none)) { TableColumn("Name") { fruit in HStack { Text(fruit.name) } } })
        #expect(h.labels.contains("Pear"))
    }
    @Test func aPhoneShowsTheFirstColumn() {
        let h = phone(Page().environment(\.horizontalSizeClass, .compact))
        #expect(h.labels.contains("Pear") && h.labels.contains("Fruit") && !h.labels.contains("3 kg") && !h.labels.contains("Weight"))
    }
    @Test func aWideTableSortsByItsHeaders() throws {
        let h = host(900, 600, Page().environment(\.horizontalSizeClass, .regular))
        func y(_ label: String) throws -> Double { try #require(h.element(label: label)).frame[1] }
        #expect(try y("Apple") < y("Pear"))
        #expect(try y("3 kg") == y("Pear"))
        #expect(try #require(h.element(label: "more 1")).frame[0] == 900 - 20 - 80)
        _ = h.element(label: "Weight").map { h.tap($0) }
        #expect(try y("Apple") > y("Pear"))
        _ = h.element(label: "Weight").map { h.tap($0) }
        #expect(try y("Apple") < y("Pear"))
    }
}
