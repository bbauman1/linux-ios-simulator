#if canImport(CoreTransferable)
@testable @_spi(Host) import SwiftUI
import FoundationAdditions
import Testing
import UniformTypeIdentifiers

@MainActor @Suite struct DragTests {
    /// Rests for a moment, moves in steps and lets go.
    private func drag(_ host: ViewHost, _ a: CGPoint, _ b: CGPoint, rest: Double = 0.6, drops: Bool = true) {
        host.touchBegan(at: a, time: 0)
        host.advance(to: rest)
        for i in 1...10 { let t = CGFloat(i) / 10; host.touchMoved(at: CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t), time: rest + 0.02 * Double(i)) }
        if drops { host.touchEnded(at: b, time: rest + 0.3) }
    }
    private func middle(_ host: ViewHost, _ label: String) -> CGPoint { let f = host.element(label: label)!.frame; return CGPoint(x: f[0] + f[2] / 2, y: f[1] + f[3] / 2) }

    private struct Reorder: View {
        @State var names = ["Ann", "Bob", "Cid", "Dee"]
        var body: some View { List { ForEach(names, id: \.self) { Text($0) }.onDelete { names.remove(atOffsets: $0) }.onMove { names.move(fromOffsets: $0, toOffset: $1) } } }
    }
    @Test func rowsMove() {
        let host = phone(Reorder())
        let end = middle(host, "Cid")
        drag(host, middle(host, "Ann"), CGPoint(x: end.x, y: end.y + 12))
        #expect(host.labels.filter { $0.count == 3 } == ["Bob", "Cid", "Ann", "Dee"])
        // Without a rest it scrolls.
        drag(host, middle(host, "Bob"), middle(host, "Dee"), rest: 0.05)
        #expect(host.labels.filter { $0.count == 3 } == ["Bob", "Cid", "Ann", "Dee"])
    }
    private struct Both: View {
        @State var names = ["Ann", "Bob", "Cid"]
        let inserted: () -> Void
        var body: some View {
            List { ForEach(names, id: \.self) { name in Text(name).onDrag { NSItemProvider(object: name) } }.onInsert(of: [.text]) { _, _ in inserted() }.onMove { names.move(fromOffsets: $0, toOffset: $1) } }
        }
    }
    @Test func rowsWithTheirOwnItemsStillMove() {
        var inserted = 0
        let host = phone(Both { inserted += 1 }), end = middle(host, "Cid")
        drag(host, middle(host, "Ann"), CGPoint(x: end.x, y: end.y + 12))
        #expect(host.labels.filter { $0.count == 3 } == ["Bob", "Cid", "Ann"] && inserted == 0)
    }
    private final class Log { var events: [String] = [] }
    private struct Delegate: DropDelegate {
        let log: Log
        func dropEntered(info: DropInfo) { log.events.append("entered") }
        func dropUpdated(info: DropInfo) -> DropProposal? { DropProposal(operation: info.location.x < 25 ? .forbidden : .move) }
        func dropExited(info: DropInfo) { log.events.append("exited") }
        func performDrop(info: DropInfo) -> Bool { log.events.append("dropped \(info.itemProviders(for: [.plainText]).count)"); return true }
    }
    private struct Delegated: View {
        let log: Log
        var body: some View {
            HStack(spacing: 0) {
                Box("source", 50, 50).onDrag { NSItemProvider(object: "hello") }
                Box("space", 50, 50)
                Box("target", 50, 50).onDrop(of: [.text], delegate: Delegate(log: log))
                Box("wrong", 50, 50).onDrop(of: [.image], isTargeted: nil) { _ in log.events.append("wrong"); return true }
            }
        }
    }
    @Test func delegatesHearEverything() {
        let log = Log(), host = host(200, 50, Delegated(log: log))
        drag(host, CGPoint(x: 25, y: 25), CGPoint(x: 130, y: 25))
        #expect(log.events == ["entered", "dropped 1"])
        log.events = []
        drag(host, CGPoint(x: 25, y: 25), CGPoint(x: 175, y: 25))
        #expect(log.events == ["entered", "exited"])
        log.events = []
        drag(host, CGPoint(x: 25, y: 25), CGPoint(x: 110, y: 25))
        #expect(log.events == ["entered", "exited"])
        #expect(host.dragSession == nil)
    }
    private struct Card: Codable, Hashable, Transferable {
        var name: String
        static var transferRepresentation: some TransferRepresentation { CodableRepresentation(contentType: .json); ProxyRepresentation(exporting: \.name) }
    }
    private struct Typed: View {
        let log: Log
        @State var isOver = false
        var body: some View {
            VStack(spacing: 0) {
                Box("card", 100, 50).draggable(Card(name: "Ann"))
                Box(isOver ? "over" : "cards", 100, 50).dropDestination(for: Card.self) { items, place in log.events.append("\(items[0].name) at \(Int(place.y))"); return true } isTargeted: { isOver = $0 }
                Box("text", 100, 50).dropDestination(for: String.self) { items, _ in log.events += items; return true }
            }
        }
    }
    @Test func valuesArriveInTheirTypes() async throws {
        let log = Log(), host = host(100, 150, Typed(log: log))
        drag(host, CGPoint(x: 50, y: 25), CGPoint(x: 50, y: 70), drops: false)
        #expect(host.frame("over") != nil)
        host.touchEnded(at: CGPoint(x: 50, y: 70), time: 2)
        #expect(log.events == ["Ann at 20"] && host.frame("cards") != nil)
        drag(host, CGPoint(x: 50, y: 25), CGPoint(x: 50, y: 125))
        for _ in 0..<100 where log.events.count == 1 { try await Task.sleep(for: .milliseconds(10)) }
        #expect(log.events == ["Ann at 20", "Ann"])
    }
    private struct Inserting: View {
        @State var names = ["Ann", "Bob"]
        var body: some View {
            VStack {
                Text("New").draggable("Zoe")
                List { ForEach(names, id: \.self) { Text($0) }.dropDestination(for: String.self) { names.insert(contentsOf: $0, at: $1) } }
            }
        }
    }
    @Test func listsTakeItemsBetweenRows() {
        let host = phone(Inserting()), end = middle(host, "Bob")
        drag(host, middle(host, "New"), CGPoint(x: end.x, y: end.y - 8))
        #expect(host.labels.filter { $0.count == 3 } == ["New", "Ann", "Zoe", "Bob"])
    }
    private struct Long: View {
        @State var names = (0..<60).map { "Row \($0)" }
        var body: some View { List { ForEach(names, id: \.self) { Text($0) }.onMove { names.move(fromOffsets: $0, toOffset: $1) } } }
    }
    @Test func listsScrollUnderTheFinger() {
        let host = phone(Long()), start = middle(host, "Row 1")
        drag(host, start, CGPoint(x: start.x, y: 830), drops: false)
        for i in 0..<200 { host.advance(to: 1 + Double(i) / 60) }
        #expect(host.element(label: "Row 40") != nil)
        host.touchCancelled()
        #expect(host.dragSession == nil)
    }
}
#endif
