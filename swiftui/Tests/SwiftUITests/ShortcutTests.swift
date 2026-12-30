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
