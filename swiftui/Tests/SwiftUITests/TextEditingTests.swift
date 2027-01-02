@testable @_spi(Host) import SwiftUI
import Testing

@MainActor @Suite struct TextEditingTests {
    private struct Page: View {
        enum Field { case name, notes }
        @State var name = ""
        @State var notes = "one two three"
        @FocusState var focus: Field?
        var body: some View {
            VStack(spacing: 10) {
                TextField("Name", text: $name).focused($focus, equals: .name).onSubmit { focus = .notes }.submitLabel(.next).accessibilityIdentifier("name")
                TextField("Notes", text: $notes, axis: .vertical).focused($focus, equals: .notes).accessibilityIdentifier("notes")
                Text("[\(notes)] \(focus == .notes ? "in notes" : focus == .name ? "in name" : "no field")")
                Spacer()
                Text("bottom")
            }
            .toolbar { ToolbarItemGroup(placement: .keyboard) { if focus == .notes { Button("Hide") { focus = nil } } } }
        }
    }
    private func has(_ host: ViewHost, _ text: String) -> Bool { host.labels.contains { $0.hasPrefix(text) } }

    @Test func typingReplacesTheSelection() {
        let host = phone(Page()), editing = host.editing!
        host.tap(host.element(identifier: "notes"))
        #expect(editing.input != nil)
        editing.select(4..<7)
        host.type("2", capitalizes: false)
        #expect(has(host, "[one 2 three]"))
        host.moveCaret(by: -1)
        host.type("\u{8}x\ny", capitalizes: false)
        #expect(has(host, "[onex\ny2 three]"))
        editing.perform(.selectAll); editing.perform(.cut)
        #expect(has(host, "[]"))
        editing.perform(.paste); editing.perform(.paste)
        #expect(has(host, "[onex\ny2 threeonex\ny2 three]"))
    }
    /// A long address moves to the side, so that its end and the cursor are seen.
    @Test func aLongLineFollowsTheCursor() throws {
        let host = phone(Page()), editing = host.editing!
        host.tap(host.element(identifier: "name"))
        host.type("https://example.com/a/rather/long/address/that/does/not/fit/in/the/field", capitalizes: false)
        let field = host.element(identifier: "name")!.frame, end = try #require(editing.selectionFrame)
        #expect(abs(end.minY - field[1]) < 4 && end.minX > field[0] + field[2] - 20 && end.maxX <= field[0] + field[2] + 1)
        for _ in 0..<200 { host.moveCaret(by: -1) }
        #expect(abs(try #require(editing.selectionFrame).minX - field[0]) < 2)
    }
    @Test func commandKeysSelectCutAndPaste() {
        let host = phone(Page())
        host.tap(host.element(identifier: "notes"))
        for key in ["command+a", "command+x"] { #expect(host.pressKey(key)) }
        #expect(has(host, "[]"))
        for key in ["command+v", "command+a", "command+c", "command+v", "command+v"] { #expect(host.pressKey(key)) }
        #expect(has(host, "[one two threeone two three]"))
        #expect(!host.pressKey("command+k"))
    }
    @Test func tapsPlaceTheCursorBetweenWords() {
        let host = phone(Page()), editing = host.editing!
        let frame = host.element(identifier: "notes")!.frame
        func tap(_ x: Double, _ time: Double) { host.touchBegan(at: CGPoint(x: x, y: frame[1] + 10), time: time); host.touchEnded(at: CGPoint(x: x, y: frame[1] + 10), time: time + 0.05) }
        tap(frame[0] + frame[2] - 2, 0)
        #expect(editing.range == 13..<13)
        tap(frame[0] + 1, 1)
        #expect(editing.range == 0..<0)
        tap(frame[0] + 5, 1.2)
        #expect(editing.range == 0..<3 && host.element(label: "Copy") != nil)
    }
    @Test func keyboardShowsAndMakesRoom() {
        let host = phone(Page())
        let bottom = host.element(label: "bottom")!.frame[1]
        host.showsKeyboard = true
        #expect(host.keyboardFrame.height == 0)
        host.tap(host.element(identifier: "name"))
        #expect(host.keyboardFrame.height > 200 && host.element(label: "bottom")!.frame[1] < bottom - 180)
        // It starts with capitals.
        host.tap(host.control(label: "H")); host.tap(host.control(label: "i"))
        #expect(host.element(identifier: "name")?.value == "Hi" && host.element(label: "Hide") == nil)
        let height = host.keyboardFrame.height
        host.tap(host.control(label: "next"))
        #expect(has(host, "[one two three] in notes") && host.keyboardFrame.height == height + 44)
        host.tap(host.control(label: "return")); host.tap(host.control(label: "numbers")); host.tap(host.control(label: "7")); host.tap(host.control(label: "delete")); host.tap(host.control(label: "8"))
        #expect(has(host, "[one two three\n8]"))
        host.tap(host.control(label: "Hide"))
        #expect(has(host, "[one two three\n8] no field") && host.keyboardFrame.height == 0 && host.element(label: "bottom")!.frame[1] == bottom)
    }
    @Test func anIPadHasItsOwnKeys() {
        struct Two: View {
            @State var name = ""; @State var code = ""
            var body: some View { VStack { TextField("a", text: $name).accessibilityIdentifier("name"); TextField("b", text: $code).keyboardKind(.number).accessibilityIdentifier("code"); Spacer() } }
        }
        let host = host(834, 1210, Two())
        host.showsKeyboard = true
        host.tap(host.element(identifier: "name"))
        #expect(host.keyboardFrame.height == 340 && host.element(label: "Emoji") != nil)
        host.tap(host.control(label: "H")); host.tap(host.control(label: "i"))
        // Shift is for the other sign on a key with two, and tab goes to the next field.
        host.tap(host.control(label: ",")); host.tap(host.element(identifier: "shift")); host.tap(host.control(label: "!"))
        host.tap(host.control(label: "Caps Lock")); host.tap(host.control(label: "A")); host.tap(host.control(label: "B")); host.tap(host.control(label: "Caps Lock"))
        #expect(host.element(identifier: "name")?.value == "Hi,!AB")
        // It has no pad of digits, but starts with the page that has them.
        host.tap(host.element(identifier: "code"))
        host.tap(host.control(label: "7")); host.tap(host.control(label: "%"))
        #expect(host.element(identifier: "code")?.value == "7%")
        host.tap(host.control(label: "Hide keyboard"))
        #expect(host.keyboardFrame.height == 0)
        // With a keyboard on the desk there is only a small bar.
        host.showsKeyboard = false
        host.showsTypingBar = true
        host.tap(host.element(identifier: "name"))
        #expect(host.element(label: "Dictation") != nil && host.element(label: "Emoji") == nil)
    }
    @Test func returnEndsTheEditing() {
        struct One: View { @State var text = ""; @FocusState var isOn: Bool; var body: some View { VStack { TextField("a", text: $text).focused($isOn).accessibilityIdentifier("a"); Text(isOn ? "on" : "off") } } }
        let host = phone(One())
        host.tap(host.element(identifier: "a"))
        #expect(host.labels.contains("on"))
        host.type("b\n")
        #expect(host.labels.contains("off") && !host.type("c"))
    }
}

@Test func fontsResolveInAContext() {
    var environment = EnvironmentValues()
    #expect(Font.body.resolve(in: environment.fontResolutionContext).pointSize == 17)
    environment.dynamicTypeSize = .xxxLarge
    let font = Font.body.bold().italic().smallCaps().resolve(in: environment.fontResolutionContext)
    #expect(font.pointSize == 23 && font.isBold && font.isItalic && font.isLowercaseSmallCaps && !font.isMonospaced)
}
