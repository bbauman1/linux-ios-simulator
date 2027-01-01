import Testing
import Foundation
#if canImport(FoundationAdditions)
import FoundationAdditions
#endif
@_spi(Host) @testable import SwiftUI

@MainActor struct SelectionMenuTests {
    private struct Rows: View {
        @State var chosen: Set<Int> = [1, 2]
        @State var log = ""
        let isEditing: Bool
        var body: some View {
            VStack {
                Text("log \(log)")
                List(selection: $chosen) { ForEach(1..<5) { Text("row \($0)") } }
                    .contextMenu(forSelectionType: Int.self) { items in
                        if items.count == 1 { Button("One") { log = "one \(items)" } } else { Button("Several") { log = "several \(items.sorted())" } }
                    } primaryAction: { log = "opened \($0)" }
                    .environment(\.editMode, .constant(isEditing ? .active : .inactive))
            }
        }
    }
    private func hold(_ label: String, _ h: ViewHost) { let f = h.frame(label: label)!; #expect(h.longPress(at: CGPoint(x: f[0] + 5, y: f[1] + 5))) }
    @Test func menuGetsTheHeldOrChosenRows() {
        let h = phone(Rows(isEditing: false))
        hold("row 3", h)
        // The preview has the row's menu in it, which must not open once more.
        #expect(h.unsettledUpdates == 0)
        h.tap(h.element(label: "One"))
        #expect(h.labels.contains("log one [3]"))
        hold("row 2", h)
        h.tap(h.element(label: "Several"))
        #expect(h.labels.contains("log several [1, 2]"))
    }
    @Test func tapsOpenRowsUnlessTheListIsEdited() {
        let h = phone(Rows(isEditing: false))
        h.tap(h.element(label: "row 4"))
        #expect(h.labels.contains("log opened [4]"))
        let edited = phone(Rows(isEditing: true))
        edited.tap(edited.element(label: "row 4"))
        #expect(edited.labels.contains("log "))
    }
    @Test func listsWithoutASelectionHaveNoSuchMenu() {
        let h = phone(List { ForEach(1..<3) { Text("row \($0)") } }.contextMenu(forSelectionType: Int.self) { _ in Button("One") {} })
        let f = h.frame(label: "row 1")!
        _ = h.longPress(at: CGPoint(x: f[0] + 5, y: f[1] + 5))
        #expect(!h.labels.contains("One"))
    }
    #if canImport(FoundationAdditions)
    @Test func viewsUndoThroughTheEnvironment() {
        final class Model: ObservableObject { @Published var count = 0
            func change(by step: Int, _ undo: UndoManager?) { count += step; undo?.registerUndo(withTarget: self) { $0.change(by: -step, undo) } }
        }
        struct Page: View {
            @StateObject var model = Model()
            @Environment(\.undoManager) var undo
            var body: some View { VStack { Text("count \(model.count)"); Button("Add") { model.change(by: 1, undo) }; Button("Undo") { undo?.undo() } } }
        }
        let h = phone(Page())
        h.tap(h.element(label: "Add"))
        #expect(h.labels.contains("count 1"))
        h.tap(h.element(label: "Undo"))
        #expect(h.labels.contains("count 0"))
        #expect(h.pressKey("command+shift+z") && h.labels.contains("count 1"))
        #expect(h.pressKey("command+z") && h.labels.contains("count 0"))
        #expect(!h.pressKey("command+z"))
    }
    #endif
}
