@testable @_spi(Host) import SwiftUI
import Foundation
import Testing
#if canImport(CoreTransferable)
import FoundationAdditions
import UniformTypeIdentifiers
#endif

@MainActor @Suite struct TableRowTests {
    struct Part: Identifiable { let id: String; var size = 1; var parts: [Part]? }
    private let parts = [Part(id: "bike", parts: [Part(id: "wheel", parts: [Part(id: "spoke")]), Part(id: "bell")]), Part(id: "car")]
    private func pad(_ view: some View) -> ViewHost { host(800, 600, view.environment(\.horizontalSizeClass, .regular)) }

    @Test func columnsHideByTheirName() throws {
        var custom = TableColumnCustomization<Part>()
        func table() -> some View {
            Table(parts, columnCustomization: .constant(custom)) {
                TableColumn("Name", value: \.id).customizationID("name")
                TableColumn("Size") { Text("size \($0.size)") }.customizationID("size")
                TableColumn("Other") { _ in Text("more") }.defaultVisibility(.hidden).customizationID("other")
            }
        }
        #expect(pad(table()).labels.contains("Size") && !pad(table()).labels.contains("Other"))
        custom[visibility: "size"] = .hidden; custom[visibility: "other"] = .visible
        #expect(!pad(table()).labels.contains("Size") && pad(table()).labels.contains("Other") && custom[visibility: "name"] == .automatic)
        #expect(try JSONDecoder().decode(TableColumnCustomization<Part>.self, from: JSONEncoder().encode(custom)) == custom)
        #expect(TableColumnCustomizationBehavior.all.contains(.resize) && !TableColumnCustomizationBehavior.reorder.contains(.resize))
    }
    @Test func columnsComeFromData() {
        let host = pad(Table(parts) { TableColumnForEach(["A", "B"], id: \.self) { name in TableColumn(name) { part in Text("\(part.id) \(name)") } } })
        #expect(host.labels.contains("bike A") && host.labels.contains("car B"))
    }
    /// In a wide window the arrow leads the first column, and what is inside is further in.
    @Test func treesOpen() {
        let host = pad(Table(parts, children: \.parts) { TableColumn("Name", value: \.id); TableColumn("Size") { Text("\($0.size)") } })
        func x(_ id: String) -> Double? { host.element(label: id)?.frame[0] }
        #expect(x("bike") == x("car") && x("wheel") == nil)
        host.tap(host.control(label: "Expand")); host.advance(to: 1)
        #expect(x("wheel") == x("bike")! + 20 && x("bell") == x("wheel") && x("spoke") == nil)
        host.tap(host.control(label: "Collapse")); host.advance(to: 2)
        #expect(x("wheel") == nil)
        let small = phone(Table(parts, children: \.parts) { TableColumn("Name", value: \.id) })
        small.tap(small.element(label: "bike")); small.advance(to: 1)
        #expect(small.element(label: "bell") != nil && small.element(label: "spoke") == nil)
    }
    private struct Bound: View {
        @State var isOpen = true
        var body: some View {
            Table(of: Part.self) { TableColumn("Name", value: \.id) } rows: {
                DisclosureTableRow(Part(id: "all"), isExpanded: $isOpen) { TableRow(Part(id: "one")); TableRow(Part(id: "two")) }
            }
            .overlay { Button("Fold") { isOpen = false } }
        }
    }
    @Test func theAppOpensRows() {
        let host = pad(Bound())
        #expect(host.labels.contains("two"))
        host.tap(host.control(label: "Fold")); host.advance(to: 1)
        #expect(!host.labels.contains("two") && host.labels.contains("all"))
    }
    @Test func gridsWorkAsAnyLayout() {
        let host = host(300, 200, AnyLayout(GridLayout(alignment: .topLeading, horizontalSpacing: 10, verticalSpacing: 5)) {
            GridRow { Box("a", 50, 20); Box("b", 20, 20) }
            GridRow { Box("c", 30, 20); Box("d", 40, 20) }
        })
        #expect(host.frame("d")![0] == host.frame("b")![0] && host.frame("b")![0] == host.frame("a")![0] + 60 && host.frame("c")![1] == host.frame("a")![1] + 25)
    }
    #if canImport(CoreTransferable)
    private final class Log { var events: [String] = [] }
    @Test func rowsTakeWhatIsDropped() {
        let log = Log()
        let host = pad(VStack {
            Text("New").draggable("Zoe")
            Table(of: Part.self) { TableColumn("Name", value: \.id) } rows: {
                ForEach(parts) { TableRow($0) }.dropDestination(for: String.self) { log.events.append("\($1) at \($0)") }
            }
        })
        func middle(_ label: String) -> CGPoint { let f = host.element(label: label)!.frame; return CGPoint(x: f[0] + f[2] / 2, y: f[1] + f[3] / 2) }
        let start = middle("New"), end = middle("car")
        host.touchBegan(at: start, time: 0); host.advance(to: 0.6)
        for i in 1...10 { let t = CGFloat(i) / 10; host.touchMoved(at: CGPoint(x: start.x + (end.x - start.x) * t, y: start.y + (end.y - 6 - start.y) * t), time: 0.6 + 0.02 * Double(i)) }
        host.touchEnded(at: CGPoint(x: end.x, y: end.y - 6), time: 1)
        #expect(log.events == ["[\"Zoe\"] at 1"])
    }
    #endif
}
