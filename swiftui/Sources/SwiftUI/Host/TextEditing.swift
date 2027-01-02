import Foundation

/// The keys a text field asks for.
@_spi(Host) public enum KeyboardKind: Hashable, Sendable { case text, email, url, number, decimal, phone, punctuation, twitter, web }
/// What the focused field asks of a keyboard outside this host.
@_spi(Host) public struct WantedKeyboard: Hashable, Sendable {
    public let kind: KeyboardKind
    /// The word on the return key, such as "next".
    public let returnKey: String
    public let isSecure: Bool, capitalization: TextInputAutocapitalization
    /// iOS 27's keyboard is lower while a menu is open, without suggestions and with small letters.
    public let isUnderMenu: Bool
    /// The keys take the field's look, also where the app chose another than the system's.
    public let isDark: Bool
    /// Whether the return key is off as long as the field is empty, as in search fields.
    public let needsText: Bool
}
struct KeyboardTraits: Hashable {
    var kind = KeyboardKind.text, returnKey = SubmitLabel.return, capitalization = TextInputAutocapitalization.sentences
    var isSecure = false, isMultiline = false, needsText = false
    /// The look of iOS 26 and later.
    var usesGlass = false
    /// While a menu is open on iOS 27, the suggestions are gone, the keyboard is lower and the letters are small.
    var isUnderMenu = false
    var isDark = false
    /// Also without autocorrection, unlike in UIKit's fields. Measured on iOS 18.0 with test-apps/12-text-swiftui.
    var hasSuggestions: Bool { !hasPad && !isUnderMenu }
    /// On an iPad, how wide the keyboard is.
    var padWidth: CGFloat?
    /// Only the small bar that an iPad shows while someone types on a keyboard of their own.
    var isBarOnly = false
    /// Whether it is a pad of digits. An iPad shows the page of numbers instead.
    var hasPad: Bool { padWidth == nil && isNumeric }
    var isNumeric: Bool { [.number, .decimal, .phone].contains(kind) }
}
/// Where the text of a field was last drawn. Offsets count characters.
@MainActor final class TextGeometry {
    var text: ResolvedText?, size = CGSize.zero, origin = CGPoint.zero, isPrompt = false
    /// The field's corner in the window.
    var window = CGPoint.zero, field = CGSize.zero, viewport: ScrollViewport?
    /// The host's coordinates of the text's corner.
    func rects(_ range: Range<Int>, _ engine: any TextEngine) -> [CGRect] {
        guard let text, !isPrompt else { return [] }
        return engine.selectionRects(text, width: size.width, Self.units(range, in: text.string)).map { $0.offsetBy(dx: origin.x, dy: origin.y) }
    }
    func caret(_ offset: Int, _ engine: any TextEngine) -> CGRect? {
        guard let text else { return nil }
        let units = isPrompt ? 0 : Self.units(offset..<offset, in: text.string).lowerBound
        return engine.caret(text, width: size.width, units).offsetBy(dx: origin.x, dy: origin.y)
    }
    /// The character nearest to a point in the field's node.
    func offset(at point: CGPoint, _ engine: any TextEngine) -> Int {
        guard let text, !isPrompt else { return 0 }
        let units = engine.index(text, width: size.width, at: CGPoint(x: point.x - origin.x, y: point.y - origin.y)), string = text.string
        let index = String.Index(utf16Offset: min(units, string.utf16.count), in: string)
        return string.distance(from: string.startIndex, to: index)
    }
    static func units(_ range: Range<Int>, in string: String) -> Range<Int> {
        let start = string.index(string.startIndex, offsetBy: range.lowerBound, limitedBy: string.endIndex) ?? string.endIndex
        let end = string.index(start, offsetBy: range.count, limitedBy: string.endIndex) ?? string.endIndex
        return start.utf16Offset(in: string)..<end.utf16Offset(in: string)
    }
}

/// The text of the focused field, its selection, and the keyboard and menu that go with it.
@MainActor final class TextEditing {
    unowned let host: ViewHost
    private(set) var input: Interaction.TextInput?
    let focusedID = StateLocation<Int?>(nil)
    /// Nil is a cursor at the end.
    let selection = StateLocation<Range<Int>?>(nil)
    /// The keyboard on the screen.
    let keyboard = StateLocation<KeyboardTraits?>(nil)
    /// What the share sheet shows. It belongs to the window, because the button that opened it may be in a menu that closes.
    let shared = StateLocation<SharedItems?>(nil)
    enum Shift { case off, on, locked }
    /// Whether the menu had no room above the selection when it was last drawn.
    var menuIsBelow = false
    let shift = StateLocation(Shift.off), showsMenu = StateLocation(false)
    /// A selectable text that a finger rested on, and its place in the window. The menu then offers to copy it.
    let copied = StateLocation<Copied?>(nil)
    struct Copied: Equatable { let string: String, frame: CGRect }
    /// Whether the touch that opened that menu goes on.
    var isCopiedNew = false
    func offerCopy(_ string: String, _ frame: CGRect) {
        focus(nil)
        copied.set(Copied(string: string, frame: frame), transaction: .current)
        isCopiedNew = true
    }
    func endCopy() { if !isCopiedNew, copied.current != nil { copied.set(nil, transaction: .current) } }
    /// What the suggestions are for.
    let word = StateLocation("")
    let hasText = StateLocation(false)
    /// How much of the window a keyboard outside this host covers.
    let outsideHeight = StateLocation(CGFloat(0))
    /// Whether the field that shows this keyboard has a bar of its own above the keys. Then the app's keyboard toolbar isn't there.
    let outsideHasBar = StateLocation(false)
    /// The buttons above the keyboard, and whether they show anything.
    let bar = StateLocation<[ToolbarEntry]>([]), hasBar = StateLocation(false)
    var showsKeyboard = false { didSet { update() } }
    /// Whether an iPad shows a small bar without the keyboard.
    var showsTypingBar = false { didSet { update() } }
    /// The menus that are open, by the anchors they belong to.
    var openMenus: Set<ObjectIdentifier> = [] { didSet { if openMenus.isEmpty != oldValue.isEmpty { update() } } }
    /// Used for cut, copy and paste.
    static var clipboard: (read: () -> String, write: (String) -> Void) = {
        final class Box { var text = "" }
        let box = Box()
        return ({ box.text }, { box.text = $0 })
    }()
    init(_ host: ViewHost) { self.host = host }

    var string: String { input?.get() ?? "" }
    /// The selection, inside the text as it is now.
    var range: Range<Int> {
        let count = string.count
        return selection.current.map { min($0.lowerBound, count)..<min($0.upperBound, count) } ?? count..<count
    }
    func select(_ range: Range<Int>?) {
        selection.set(range, transaction: .current)
        refresh()
    }

    // MARK: Focus

    func focus(_ new: Interaction.TextInput?) {
        guard input?.id != new?.id else { return }
        let old = input
        input = new
        if new != nil { host.focusKeys(nil) }
        old?.focusChanged(false)
        focusedID.set(new?.id, transaction: .current)
        selection.set(nil, transaction: .current)
        showsMenu.set(false, transaction: .current)
        new?.focusChanged(true)
        update()
    }
    /// The keyboard to show for the focused field.
    func update() {
        let isOnPad = min(host.size.width, host.size.height) >= 700 || host.environment.horizontalSizeClass == .regular && host.environment.verticalSizeClass == .regular
        var new = showsKeyboard || showsTypingBar && isOnPad ? input?.traits() : nil
        if isOnPad { new?.padWidth = host.size.width; new?.isBarOnly = !showsKeyboard } else if let kind = new?.kind { new!.kind = kind == .web ? .url : [.punctuation, .twitter].contains(kind) ? .text : kind }
        // iOS 27.2 shows nothing while someone types on a keyboard of their own.
        if let bar = new, bar.isBarOnly, bar.usesGlass { new = nil }
        if new?.usesGlass == true { new!.isUnderMenu = !openMenus.isEmpty }
        if new != keyboard.current { withAnimation(.keyboard) { keyboard.set(new, transaction: .current) } }
        refresh()
    }
    /// Scrolls to the field, or in a tall one to the cursor, once the keyboard has taken its place.
    private func reveal() {
        host.scheduleAfterLayout { [weak self] in
            guard let self, let geometry = input?.geometry, let viewport = geometry.viewport else { return }
            var place = CGRect(origin: geometry.window, size: geometry.field)
            if place.height > 60, let caret = geometry.caret(range.upperBound, host.textEngine) { place = caret.offsetBy(dx: geometry.window.x, dy: geometry.window.y) }
            place = place.insetBy(dx: 0, dy: -12)
            // Only up or down, and only when it is out of sight.
            guard viewport.axes.contains(.vertical), place.minY < viewport.visible.minY || place.maxY > viewport.visible.maxY else { return }
            withAnimation(.keyboard) { viewport.show(place, at: nil) }
        }
    }
    var textBeforeCaret: String { input == nil ? "" : String(string.prefix(range.lowerBound)) }
    private func refresh() {
        guard input != nil else { return }
        reveal()
        textChanged()
    }
    /// Updates what the keyboard shows for the text.
    func textChanged() {
        guard let input else { return }
        let before = String(string.prefix(range.lowerBound)), traits = input.traits()
        word.set(traits.isSecure ? "" : String(before.reversed().prefix { $0.isLetter || $0.isNumber || "'’-".contains($0) }.reversed()), transaction: .current)
        hasText.set(!string.isEmpty, transaction: .current)
        if shift.current != .locked { shift.set(startsCapital(after: before, traits) ? .on : .off, transaction: .current) }
    }
    private func startsCapital(after before: String, _ traits: KeyboardTraits) -> Bool {
        if traits.isSecure || keyboard.current?.isUnderMenu == true { return false }
        switch traits.capitalization {
        case .never: return false
        case .characters: return true
        case .words: return before.last.map(\.isWhitespace) ?? true
        case .sentences: return before.isEmpty || before.last == "\n" || [". ", "? ", "! "].contains(String(before.suffix(2)))
        }
    }

    // MARK: Editing

    private func replace(_ range: Range<Int>, with new: String) {
        guard let input else { return }
        var text = Array(string)
        text.replaceSubrange(range, with: Array(new))
        let result = String(text)
        input.set(result)
        // The app may have changed the text on its way.
        let end = range.lowerBound + new.count, count = string.count
        selection.set(end >= count || end >= result.count ? nil : end..<end, transaction: .current)
        showsMenu.set(false, transaction: .current)
        refresh()
    }
    func insert(_ text: String) {
        guard let input else { return }
        if text == "\n", !input.traits().isMultiline {
            input.submit()
            host.update()
            // Return ends the editing, unless the app moved on to another field.
            if self.input?.id == input.id, !input.isInAlert { focus(nil) }
        } else { replace(range, with: text) }
    }
    func deleteBackward() {
        let range = range
        if !range.isEmpty { replace(range, with: "") } else if range.lowerBound > 0 { replace(range.lowerBound - 1..<range.lowerBound, with: "") }
    }
    func moveCaret(by step: Int) {
        let range = range, place = range.isEmpty ? range.lowerBound + step : step < 0 ? range.lowerBound : range.upperBound
        let new = min(max(place, 0), string.count)
        select(new == string.count ? nil : new..<new)
    }
    /// A tap puts the cursor at the nearer end of a word, a second one selects the word.
    func tap(_ new: Interaction.TextInput, at point: CGPoint, count: Int) {
        let wasFocused = input?.id == new.id
        focus(new)
        let engine = host.textEngine, offset = new.geometry.offset(at: point, engine), text = Array(new.get()), word = Self.word(at: offset, in: text)
        if count > 1, !word.isEmpty {
            select(word)
            showsMenu.set(true, transaction: .current)
            return
        }
        var place = offset
        if word.lowerBound < offset, offset < word.upperBound { place = offset - word.lowerBound < word.upperBound - offset ? word.lowerBound : word.upperBound }
        let old = range
        select(place >= text.count ? nil : place..<place)
        // Tapping the cursor itself opens the menu.
        showsMenu.set(wasFocused && old == range && !showsMenu.current, transaction: .current)
    }
    /// The word around an offset, or the one that ends there.
    static func word(at offset: Int, in text: [Character]) -> Range<Int> {
        func isPart(_ i: Int) -> Bool { text.indices.contains(i) && (text[i].isLetter || text[i].isNumber || text[i] == "'" || text[i] == "’") }
        var start = min(offset, text.count), end = start
        while isPart(start - 1) { start -= 1 }
        while isPart(end) { end += 1 }
        return start..<end
    }
    /// Any touch beside the menu closes it. One in the text itself decides about its menu when it ends.
    func closeMenu(touched: [Interaction]) {
        if showsMenu.current, !touched.contains(where: { $0.isInEditMenu || $0.text != nil }) { showsMenu.set(false, transaction: .current) }
    }
    func longPress(_ new: Interaction.TextInput) {
        focus(new)
        showsMenu.set(true, transaction: .current)
    }
    /// The menu over the text.
    enum Command: String { case cut = "Cut", copy = "Copy", paste = "Paste", select = "Select", selectAll = "Select All", autoFill = "AutoFill" }
    var commands: [Command] {
        if copied.current != nil { return [.copy] }
        let range = range, isSecure = input?.traits().isSecure == true
        if !range.isEmpty { return isSecure ? [.paste, .autoFill] : [.cut, .copy, .paste, .autoFill] }
        return string.isEmpty ? [.paste, .autoFill] : [.paste, .select, .selectAll, .autoFill]
    }
    func perform(_ command: Command) {
        if let copied = copied.current {
            Self.clipboard.write(copied.string)
            self.copied.set(nil, transaction: .current)
            return
        }
        let range = range, text = Array(string)
        switch command {
        case .cut, .copy:
            Self.clipboard.write(String(text[range]))
            if command == .cut { replace(range, with: "") }
            showsMenu.set(false, transaction: .current)
        case .paste:
            let new = Self.clipboard.read()
            if !new.isEmpty { replace(range, with: input?.traits().isMultiline == true ? new : new.replacingOccurrences(of: "\n", with: " ")) }
            showsMenu.set(false, transaction: .current)
        case .select:
            var end = range.lowerBound
            while end > 0, Self.word(at: end, in: text).isEmpty { end -= 1 }
            let word = Self.word(at: end, in: text)
            if !word.isEmpty { select(word) }
        case .selectAll: if !text.isEmpty { select(0..<text.count) }
        case .autoFill: showsMenu.set(false, transaction: .current)
        }
    }

    // MARK: Place on the screen

    /// The selection or the cursor, in the window.
    var selectionFrame: CGRect? {
        if let copied = copied.current { return copied.frame }
        guard let input else { return nil }
        let range = range, geometry = input.geometry, engine = host.textEngine
        let parts = range.isEmpty ? [geometry.caret(range.lowerBound, engine)].compactMap { $0 } : geometry.rects(range, engine)
        guard let first = parts.first else { return nil }
        return parts.dropFirst().reduce(first) { $0.union($1) }.offsetBy(dx: geometry.window.x, dy: geometry.window.y)
    }
    /// What the focused field asks of a keyboard outside this host.
    var outsideTraits: KeyboardTraits { input?.traits() ?? KeyboardTraits() }
    /// How much of the window the keyboard and its bar cover, from the bottom.
    var coveredHeight: CGFloat {
        guard let traits = keyboard.get() else {
            let outside = outsideHeight.get()
            return outside > 0 ? outside + (hasBar.get() && !outsideHasBar.get() ? KeyboardMetrics.barHeight(outsideTraits) : 0) : 0
        }
        return KeyboardMetrics.height(traits, bottomInset: host.safeAreaInsets.bottom) + (hasBar.get() ? KeyboardMetrics.barHeight(traits) : 0)
    }
}
/// Notes where a field is before the menu is placed next to it.
final class FieldPlaceItem: UnaryItem {
    let geometry: TextGeometry
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, geometry: TextGeometry) { self.geometry = geometry; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        (geometry.window, geometry.field, geometry.viewport) = (context.origin + rect.origin, rect.size, context.viewport)
        return super.render(in: rect, p, context)
    }
}
extension Animation { static var keyboard: Animation { .present } }
private struct EditingKey: EnvironmentKey { static var defaultValue: TextEditing? { nil } }
extension EnvironmentValues { var editing: TextEditing? { get { self[EditingKey.self] } set { self[EditingKey.self] = newValue } } }

extension TextEngine {
    // Coarse versions for engines that only measure.
    private func plain(_ text: ResolvedText, _ string: Substring) -> CGFloat {
        var part = text
        part.runs = text.runs.prefix(1).map { var run = $0; run.string = String(string); return run }
        return string.isEmpty ? 0 : MainActor.assumeIsolated { measure(part, in: .unspecified).size.width }
    }
    private func lines(_ text: ResolvedText) -> [(start: Int, line: Substring)] {
        var start = 0
        return text.string.split(separator: "\n", omittingEmptySubsequences: false).map { line in
            defer { start += line.utf16.count + 1 }
            return (start, line)
        }
    }
    private func height(_ text: ResolvedText) -> CGFloat {
        var line = text
        line.runs = text.runs.prefix(1).map { var run = $0; run.string = "x"; return run }
        return MainActor.assumeIsolated { measure(line, in: .unspecified).size.height }
    }
    @MainActor public func caret(_ text: ResolvedText, width: CGFloat, _ index: Int) -> CGRect {
        let lines = lines(text), height = height(text), row = lines.lastIndex { $0.start <= index } ?? 0
        let line = lines.isEmpty ? "" : lines[row].line, start = lines.isEmpty ? 0 : lines[row].start
        let end = line.utf16.index(line.startIndex, offsetBy: min(index - start, line.utf16.count))
        return CGRect(x: plain(text, line[..<end]), y: CGFloat(row) * height, width: 0, height: height)
    }
    @MainActor public func selectionRects(_ text: ResolvedText, width: CGFloat, _ range: Range<Int>) -> [CGRect] {
        let start = caret(text, width: width, range.lowerBound), end = caret(text, width: width, range.upperBound)
        if start.minY == end.minY { return [CGRect(x: start.minX, y: start.minY, width: end.minX - start.minX, height: start.height)] }
        return [CGRect(x: start.minX, y: start.minY, width: width - start.minX, height: start.height), CGRect(x: 0, y: start.maxY, width: width, height: end.minY - start.maxY), CGRect(x: 0, y: end.minY, width: end.minX, height: end.height)].filter { !$0.isEmpty }
    }
    @MainActor public func index(_ text: ResolvedText, width: CGFloat, at point: CGPoint) -> Int {
        let lines = lines(text), height = height(text)
        guard !lines.isEmpty else { return 0 }
        let (start, line) = lines[min(max(Int(point.y / max(height, 1)), 0), lines.count - 1)]
        let ends = [line.startIndex] + line.indices.map { line.index(after: $0) }
        let best = ends.min { abs(plain(text, line[..<$0]) - point.x) < abs(plain(text, line[..<$1]) - point.x) }!
        return start + line[..<best].utf16.count
    }
}
