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
    /// The rows between the old and the new place move up to close the one gap and open the other.
    @Test func rowsMakeRoom() {
        let host = phone(Reorder()), ann = middle(host, "Ann"), bob = middle(host, "Bob"), cid = middle(host, "Cid"), dee = middle(host, "Dee")
        drag(host, ann, CGPoint(x: cid.x, y: cid.y + 12), drops: false)
        for i in 0..<60 { host.advance(to: 1 + Double(i) / 60) }
        #expect(middle(host, "Bob").y == ann.y && middle(host, "Cid").y == bob.y && middle(host, "Dee").y == dee.y)
        host.touchEnded(at: CGPoint(x: cid.x, y: cid.y + 12), time: 2.1)
        #expect(host.labels.filter { $0.count == 3 } == ["Bob", "Cid", "Ann", "Dee"])
        #expect(middle(host, "Ann").y == cid.y)
    }
    @Test func rowsWithTheirOwnItemsStillMove() {
        var inserted = 0
        let host = phone(Both { inserted += 1 }), end = middle(host, "Cid")
        drag(host, middle(host, "Ann"), CGPoint(x: end.x, y: end.y + 12))
        #expect(host.labels.filter { $0.count == 3 } == ["Bob", "Cid", "Ann"] && inserted == 0)
    }
    private struct Token: Identifiable { let id: Int; var name: String }
    private struct Moving: View {
        @State var up = [Token(id: 1, name: "Ann"), Token(id: 2, name: "Bob"), Token(id: 3, name: "Cid")]
        @State var down = [Token(id: 4, name: "Dee")]
        let log: Log
        var isEnabled = true
        var body: some View {
            VStack {
                HStack { ForEach(up) { token in Button(token.name) { log.events.append("tapped") }.frame(width: 60, height: 50) }.reorderable(collectionID: "up") }
                HStack { ForEach(down) { Text($0.name).frame(width: 60, height: 50) }.reorderable(collectionID: "down") }
            }
            .reorderContainer(for: Token.self, in: String.self, isEnabled: isEnabled) { change in
                log.events.append("\(change.sources) \(change.destination.collectionID) \(change.destination.position)")
                let moved = up.filter { change.sources.contains($0.id) }
                up.removeAll { change.sources.contains($0.id) }
                func insert(_ list: inout [Token]) {
                    if case .before(let id) = change.destination.position, let i = list.firstIndex(where: { $0.id == id }) { list.insert(contentsOf: moved, at: i) } else { list += moved }
                }
                if change.destination.collectionID == "up" { insert(&up) } else { insert(&down) }
            }
        }
    }
    @Test func itemsMoveInAndBetweenCollections() {
        let log = Log(), host = phone(Moving(log: log))
        func names() -> [String] { host.labels.filter { $0.count == 3 } }
        drag(host, middle(host, "Ann"), middle(host, "Bob"))
        #expect(log.events == ["[1] up before(3)"] && names() == ["Bob", "Ann", "Cid", "Dee"])
        drag(host, middle(host, "Bob"), middle(host, "Cid"))
        #expect(log.events.last == "[2] up end" && names() == ["Ann", "Cid", "Bob", "Dee"])
        drag(host, middle(host, "Bob"), middle(host, "Ann"))
        #expect(log.events.last == "[2] up before(1)" && names() == ["Bob", "Ann", "Cid", "Dee"])
        drag(host, middle(host, "Ann"), middle(host, "Dee"))
        #expect(log.events.last == "[1] down before(4)" && names() == ["Bob", "Cid", "Ann", "Dee"])
        // Buttons still work, and a container that is off moves nothing.
        host.tap(at: middle(host, "Bob"))
        #expect(log.events.last == "tapped" && log.events.count == 5)
        let off = phone(Moving(log: log, isEnabled: false))
        drag(off, middle(off, "Ann"), middle(off, "Bob"))
        #expect(log.events.count == 5)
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
    /// One finger on a selected item carries all that are selected, and on another one only that.
    @Test func containersCarryTheSelection() {
        let log = Log()
        let host = host(100, 200, VStack(spacing: 0) {
            VStack(spacing: 0) { ForEach(["a", "b", "c"], id: \.self) { Box($0, 100, 50).draggable(containerItemID: $0) } }
                .dragContainer(for: Card.self) { (ids: [String]) in ids.map { Card(name: $0.uppercased()) } }
                .dragContainerSelection(["a", "c"])
            Box("cards", 100, 50).dropDestination(for: Card.self) { items, _ in log.events.append(items.map(\.name).joined()); return true }
        })
        drag(host, CGPoint(x: 50, y: 25), CGPoint(x: 50, y: 175))
        drag(host, CGPoint(x: 50, y: 75), CGPoint(x: 50, y: 175))
        #expect(log.events == ["AC", "B"])
    }
    private struct Book: Codable, Identifiable, Transferable {
        var id: Int
        static var transferRepresentation: some TransferRepresentation { CodableRepresentation(contentType: .json) }
    }
    /// Both ends hear how a drag goes, and a drop that the source doesn't allow is refused.
    @Test(arguments: [true, false]) func sessionsAreFollowed(allowsMove: Bool) {
        let log = Log(), drops = Log(), taken = Log()
        let host = host(100, 150, VStack(spacing: 0) {
            Box("book", 100, 50).draggable(Book(id: 7))
                .dragConfiguration(DragConfiguration(allowMove: allowsMove))
                .onDragSessionUpdated { session in
                    let name = "\(session.phase)"
                    if log.events.last != name { log.events.append(name) }
                    #expect(session.draggedItemIDs(for: Int.self) == [7] && session.draggedItemIDs(for: String.self).isEmpty && session.draggedItemIndex == 0)
                }
            Box("space", 100, 50)
            Box("books", 100, 50)
                .dropDestination(for: Book.self) { items, session in taken.events.append("\(items.map(\.id)) \(Int(session.location.y)) \(Int(session.size.width))") }
                .dropConfiguration { _ in DropConfiguration(operation: .move) }
                .onDropSessionUpdated { session in
                    let name = "\(session.phase)"
                    if drops.events.last != name { drops.events.append(name) }
                    #expect(session.itemsCount == 1 && session.suggestedOperations.contains(.move) == allowsMove && session.localSession?.draggedItemIDs(for: Int.self) == [7])
                }
        })
        drag(host, CGPoint(x: 50, y: 25), CGPoint(x: 50, y: 120))
        let operation = allowsMove ? "SwiftUI.DropOperation.move" : "SwiftUI.DropOperation.forbidden"
        #expect(log.events == ["initial", "active", "ending(\(operation))", "ended(\(operation))"] + (allowsMove ? ["dataTransferCompleted"] : []))
        #expect(drops.events == ["entering", "active", "ended(\(operation))"] + (allowsMove ? ["dataTransferCompleted"] : []))
        #expect(taken.events == (allowsMove ? ["[7] 20 100"] : []))
        // Away again, and let go over nothing.
        log.events = []; drops.events = []
        drag(host, CGPoint(x: 50, y: 25), CGPoint(x: 50, y: 120), drops: false)
        host.touchMoved(at: CGPoint(x: 50, y: 75), time: 1); host.touchEnded(at: CGPoint(x: 50, y: 75), time: 1.1)
        #expect(drops.events == ["entering", "active", "exiting"] && log.events.last == "ended(SwiftUI.DropOperation.cancel)")
    }
    /// A named thing takes the others of its container along, and a source without a thing isn't lifted.
    @Test func namedThingsUseTheirContainer() {
        let log = Log()
        let host = host(100, 200, VStack(spacing: 0) {
            VStack(spacing: 0) {
                ForEach([1, 2], id: \.self) { Box("\($0)", 100, 50).draggable(Book.self, item: Book(id: $0)) }
                Box("none", 100, 50).draggable(Book.self) { nil }
            }
            .dragContainer(for: Book.self) { ids in ids.map { Book(id: $0 * 10) } }
            .dragContainerSelection([2, 1])
            .onDragSessionUpdated { if $0.phase == .initial { log.events.append("\($0.draggedItemIDs(for: Int.self)) \($0.draggedItemIndex)") } }
            Box("books", 100, 50).dropDestination(for: Book.self, isEnabled: true) { items, _ in log.events.append("\(items.map(\.id))") }
        })
        drag(host, CGPoint(x: 50, y: 25), CGPoint(x: 50, y: 175))
        #expect(log.events == ["[2, 1] 1", "[20, 10]"])
        drag(host, CGPoint(x: 50, y: 125), CGPoint(x: 50, y: 175))
        #expect(log.events.count == 2)
    }
    /// A container of items that can be moved also takes things from elsewhere, and says where the finger was.
    @Test func thingsFromElsewhereGetAPlace() {
        let log = Log()
        let host = host(100, 200, VStack(spacing: 0) {
            Box("book", 100, 50).draggable(Book(id: 7))
            VStack(spacing: 0) {
                ForEach([Token(id: 1, name: "Ann"), Token(id: 2, name: "Bob")]) { Box($0.name, 100, 50) }.reorderable()
                Color.red.frame(height: 50)
            }
            .reorderContainer(for: Token.self) { _ in }
            .dropDestination(for: Book.self) { _, session in
                switch session.reorderDestination(for: Token.self)?.position {
                case .before(let id): log.events.append("before \(id)")
                case .end: log.events.append("end")
                case nil: log.events.append("nowhere")
                }
            }
        })
        drag(host, CGPoint(x: 50, y: 25), CGPoint(x: 50, y: 60))
        drag(host, CGPoint(x: 50, y: 25), CGPoint(x: 50, y: 95))
        drag(host, CGPoint(x: 50, y: 25), CGPoint(x: 50, y: 145))
        #expect(log.events == ["before 1", "before 2", "end"])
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
