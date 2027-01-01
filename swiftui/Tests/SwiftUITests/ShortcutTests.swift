import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct ShortcutTests {
    final class Log { var events: [String] = [] }

    @Test func keysTapButtons() {
        struct V: View {
            let log: Log
            @State var text = ""
            @FocusState var isTyping: Bool
            var body: some View {
                VStack {
                    Button("Save") { log.events.append("save") }.keyboardShortcut("s")
                    Button("All") { log.events.append("all") }.keyboardShortcut("a", modifiers: [.command, .shift])
                    Button("OK") { log.events.append("ok") }.keyboardShortcut(.defaultAction)
                    Button("Cancel") { log.events.append("cancel") }.keyboardShortcut(.cancelAction)
                    Button("Off") { log.events.append("off") }.keyboardShortcut("o").disabled(true)
                    Button("Hidden") { log.events.append("hidden") }.keyboardShortcut("h").hidden()
                    TextField("Name", text: $text).focused($isTyping).onSubmit { log.events.append("submit " + text) }
                    Button("Type") { isTyping = true }
                }
            }
        }
        let log = Log(), h = phone(V(log: log))
        for key in ["command+s", "cmd+shift+a", "command+A", "return", "escape", "command+h"] { #expect(h.pressKey(key)) }
        for key in ["s", "command+a", "command+o", "up", "hyper+s", "nothing"] { #expect(!h.pressKey(key)) }
        #expect(log.events == ["save", "all", "all", "ok", "cancel", "hidden"])
        log.events = []
        h.element(label: "Type").map { _ = h.tap($0) }
        for key in ["a", "b", "left", "x", "right", "delete", "command+s", "return"] { #expect(h.pressKey(key)) }
        #expect(log.events == ["save", "submit ax"])
    }

    struct NoteKey: FocusedValueKey { typealias Value = String }
    struct NoteCommands: Commands {
        let log: Log
        @FocusedValue(\.note) private var note
        var body: some Commands {
            CommandGroup(replacing: .newItem) { Button("New") { log.events.append("new after " + (note ?? "nothing")) }.keyboardShortcut("n") }
            CommandMenu("Note") { Button("Print") { log.events.append("print") }.keyboardShortcut("p") }
        }
    }
    /// Nothing opens: the key finds the button inside.
    @Test func keysReachClosedMenusAndCommands() {
        struct V: View {
            let log: Log
            @State private var count = 0
            var body: some View {
                VStack {
                    Text("Count \(count)").focusedSceneValue(\.note, "Shopping")
                    Menu("More") {
                        Button("Add") { count += 1 }.keyboardShortcut("d")
                        Menu("Inner") { Button("Deep") { log.events.append("deep") }.keyboardShortcut("e") }
                    }
                }
            }
        }
        let log = Log(), scene = WindowGroup { V(log: log) }.commands { if let more = Optional(log) { NoteCommands(log: more) } }
        let h = phone(windowView(of: scene))
        for key in ["command+d", "command+e", "command+n", "command+p"] { #expect(h.pressKey(key)) }
        #expect(!h.pressKey("command+x"))
        #expect(log.events == ["deep", "new after Shopping", "print"])
        #expect(h.labels.contains("Count 1") && !h.labels.contains("Add"))
    }

    @Observable final class Finder { var word = "none" }
    struct FindCommands: Commands {
        let log: Log
        @FocusedValue(Finder.self) private var finder
        var body: some Commands { CommandMenu("Find") { Button("Find") { log.events.append(finder?.word ?? "nothing") }.keyboardShortcut("f") } }
    }
    @Test func objectsAreFoundByTheirClass() {
        for (finder, says) in [(Finder(), "none"), (nil, "nothing")] {
            let log = Log(), h = phone(windowView(of: WindowGroup { Text("Page").focusedSceneValue(finder) }.commands { FindCommands(log: log) }))
            #expect(h.pressKey("command+f") && log.events == [says])
        }
        #expect(GridItem(.fixed(3)) == GridItem(.fixed(3)) && GridItem() != GridItem(.adaptive(minimum: 10)))
    }

    final class Draft: ObservableObject { @Published var title = "Untitled" }
    struct DraftCommands: Commands {
        let log: Log
        @FocusedObject private var draft: Draft?
        var body: some Commands {
            CommandMenu("Draft") { Button("Rename") { $draft?.title.wrappedValue = "Plan"; log.events.append(draft?.title ?? "none") }.keyboardShortcut("r").disabled(draft == nil) }
        }
    }
    @Test func commandsGetTheObjectOfTheScene() {
        let log = Log(), draft = Draft()
        let h = phone(windowView(of: WindowGroup { Text("Page").focusedSceneObject(draft) }.commands { DraftCommands(log: log) }))
        #expect(h.pressKey("command+r") && log.events == ["Plan"] && draft.title == "Plan")
        let without = phone(windowView(of: WindowGroup { Text("Page") }.commands { DraftCommands(log: log) }))
        _ = without.pressKey("command+r")
        #expect(log.events == ["Plan"])
    }

    struct CountingCommands: Commands {
        let log: Log
        @State private var count = 0
        var body: some Commands {
            CommandMenu("Count") { Button("Next") { count += 1; log.events.append("\(count)") }.keyboardShortcut("k") }
        }
    }
    @Test func commandsKeepTheirState() {
        let log = Log(), h = phone(windowView(of: WindowGroup { Text("Page") }.commands { CountingCommands(log: log) }))
        for _ in 0..<3 { #expect(h.pressKey("command+k")) }
        #expect(log.events == ["1", "2", "3"])
    }

    @Test func imagesArePaint() {
        let h = phone(Rectangle().fill(.image(Image(systemName: "star"), sourceRect: CGRect(x: 0, y: 0, width: 0.5, height: 1), scale: 2).opacity(0.5)))
        func paints(_ node: RenderNode) -> [Paint] {
            var own: [Paint] = []
            if case .shape(_, let paint, _) = node.content { own = [paint] }
            return own + node.children.flatMap(paints)
        }
        let found = paints(h.render()).contains {
            if case .image(let image, let part, let scale, let opacity) = $0, case .system(let symbol) = image.source {
                return symbol.name == "star" && part.width == 0.5 && scale == 2 && opacity == 0.5
            }
            return false
        }
        #expect(found)
    }
}
extension FocusedValues { fileprivate var note: String? { get { self[ShortcutTests.NoteKey.self] } set { self[ShortcutTests.NoteKey.self] = newValue } } }
