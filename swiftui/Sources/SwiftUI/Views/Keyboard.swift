import Foundation

/// Sizes of the keyboard on an iPhone held upright, measured on iOS 18.
enum KeyboardMetrics {
    static let barHeight: CGFloat = 44, suggestionsHeight: CGFloat = 45, keysHeight: CGFloat = 216
    /// Phones without a home button have a strip with two more buttons.
    static func stripHeight(_ bottomInset: CGFloat) -> CGFloat { bottomInset > 0 ? 75 : 0 }
    static func height(_ traits: KeyboardTraits, bottomInset: CGFloat) -> CGFloat { keysHeight + stripHeight(bottomInset) + (traits.hasPad ? 0 : suggestionsHeight) }
}

// MARK: - Keys

private struct Key: Identifiable {
    enum Action { case insert(String), delete, shift, page(Int), submit, none }
    enum Look { case light, dark, accent, bare }
    var label: String, action: Action, look = Look.light
    /// The area that takes taps, and the key drawn in it.
    var cell: CGRect, face: CGRect
    var symbol: String?, text = "", fontSize: CGFloat = 25, small = ""
    var identifier: String?
    var id: String { "\(label) \(Int(cell.minX)) \(Int(cell.minY))" }
}
private struct KeyboardKeys {
    let traits: KeyboardTraits, page: Int, isCapital: Bool, isLocked: Bool, width: CGFloat
    private var unit: CGFloat { width / 10 }
    private static let rowTops: [CGFloat] = [7, 61, 115, 169]
    private func key(_ label: String, _ action: Key.Action, x: CGFloat, width: CGFloat, row: Int, face: (CGFloat, CGFloat) = (3, 3)) -> Key {
        let cell = CGRect(x: x, y: Self.rowTops[row], width: width, height: 46)
        return Key(label: label, action: action, cell: cell, face: CGRect(x: x + face.0, y: cell.minY + 1, width: width - face.0 - face.1, height: 42))
    }
    private func row(_ keys: String, _ row: Int, unit: CGFloat? = nil) -> [Key] {
        let unit = unit ?? self.unit, start = (width - unit * CGFloat(keys.count)) / 2
        return keys.enumerated().map { index, character in
            let string = String(character)
            var new = key(string, .insert(string), x: start + unit * CGFloat(index), width: unit, row: row)
            new.text = string
            new.fontSize = character.isLetter && character.isUppercase ? 22.5 : character.isLetter ? 25 : 22.5
            return new
        }
    }
    var all: [Key] { traits.hasPad ? pad : page == 0 ? letters : symbols }
    private var letters: [Key] {
        let rows = ["qwertyuiop", "asdfghjkl", "zxcvbnm"].map { isCapital ? $0.uppercased() : $0 }
        var shift = key("shift", .shift, x: 0, width: 50.33, row: 2, face: (3, 3))
        shift.look = isCapital ? .light : .dark
        shift.symbol = isLocked ? "capslock.fill" : isCapital ? "shift.fill" : "shift"
        shift.identifier = "shift"
        return row(rows[0], 0) + row(rows[1], 1) + [shift] + row(rows[2], 2) + [delete] + bottom(traits.isSecure ? ".?123" : "123", page: 1)
    }
    private var symbols: [Key] {
        let rows = page == 1 ? ["1234567890", "-/:;()$&@\"", ".,?!'"] : ["[]{}#%^*+=", "_\\|~<>€£¥•", ".,?!'"]
        var more = key(page == 1 ? "symbols" : "numbers", .page(3 - page), x: 0, width: 50.33, row: 2)
        (more.look, more.text, more.fontSize) = (.dark, page == 1 ? "#+=" : "123", 16)
        return row(rows[0], 0) + row(rows[1], 1) + [more] + row(rows[2], 2, unit: unit * 1.4) + [delete] + bottom("ABC", page: 0)
    }
    private var delete: Key {
        var new = key("delete", .delete, x: width - 50.33, width: 50.33, row: 2)
        (new.look, new.symbol, new.identifier) = (.dark, "delete.left", "delete")
        return new
    }
    private func bottom(_ title: String, page: Int) -> [Key] {
        let left = width * 0.2486, right = width * 0.2494, end = width - right
        var change = key(page == 0 ? "letters" : "numbers", .page(page), x: 0, width: left, row: 3, face: (3, 1.7))
        (change.look, change.text, change.fontSize, change.identifier) = (.dark, title, 16, "more")
        let isEmail = traits.kind == .email || traits.kind == .url
        var space = key("space", .insert(" "), x: left, width: isEmail ? width * 0.5 - left : end - left, row: 3, face: (2.67, 3))
        (space.text, space.fontSize) = ("space", 16)
        let extra: [Key] = isEmail ? zip(traits.kind == .url ? [".", "/"] : ["@", "."], [0, 1]).map { string, index in
            var new = key(string, .insert(string), x: width * 0.5 + CGFloat(index) * 49.17, width: 49.17, row: 3)
            (new.text, new.fontSize) = (string, 22.5)
            return new
        } : []
        let name = traits.returnKey.title
        var submit = key(name, .submit, x: end, width: right, row: 3)
        (submit.look, submit.text, submit.fontSize) = ([.done, .go, .send, .join, .route, .search].contains(traits.returnKey) ? .accent : .dark, name, 16)
        return [change, space] + extra + [submit]
    }
    private var pad: [Key] {
        let letters = ["", "ABC", "DEF", "GHI", "JKL", "MNO", "PQRS", "TUV", "WXYZ"], side: CGFloat = 6, gap: CGFloat = 6
        let faceWidth = (width - 2 * side - 2 * gap) / 3
        func at(_ column: Int, _ row: Int, _ label: String, _ action: Key.Action) -> Key {
            let x = side + CGFloat(column) * (faceWidth + gap), y = 6 + CGFloat(row) * 53.67
            return Key(label: label, action: action, cell: CGRect(x: x - gap / 2, y: y - 6, width: faceWidth + gap, height: 54), face: CGRect(x: x, y: y, width: faceWidth, height: 46.33), text: label, fontSize: 25)
        }
        var keys = (1...9).map { digit in
            var new = at((digit - 1) % 3, (digit - 1) / 3, "\(digit)", .insert("\(digit)"))
            new.small = letters[digit - 1]
            return new
        }
        keys.append(at(1, 3, "0", .insert("0")))
        if traits.kind == .decimal {
            var point = at(0, 3, ".", .insert("."))
            point.look = .bare
            keys.append(point)
        }
        var delete = at(2, 3, "Delete", .delete)
        (delete.look, delete.text, delete.symbol) = (.bare, "", "delete.left")
        return keys + [delete]
    }
}
extension SubmitLabel {
    fileprivate var title: String {
        switch self {
        case .done: "done"
        case .go: "go"
        case .send: "send"
        case .join: "join"
        case .route: "route"
        case .search: "search"
        case .return: "return"
        case .next: "next"
        case .continue: "continue"
        }
    }
}

// MARK: - Views

/// The keyboard for the focused field, below everything else in the tree and above it on the screen.
struct KeyboardHost: View {
    @Environment(\.editing) private var editing
    var body: some View {
        if let editing, let traits = editing.keyboard.get() {
            KeyboardView(editing: editing, traits: traits).transition(.parts(insertion: [.window(.bottom, 0.5)], removal: [.window(.bottom, 0.5)]))
        }
        if let editing, editing.showsMenu.get() { EditMenu(editing: editing).transition(.opacity) }
    }
}
private struct KeyboardView: View {
    let editing: TextEditing, traits: KeyboardTraits
    @State private var page = 0
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let isDark = scheme == .dark, inset = editing.host.safeAreaInsets.bottom, shift = editing.shift.get(), width = editing.host.size.width
        let keys = KeyboardKeys(traits: traits, page: page, isCapital: shift != .off, isLocked: shift == .locked, width: width)
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            KeyboardBar(editing: editing)
            VStack(spacing: 0) {
                if !traits.hasPad { Suggestions(editing: editing, offersPasswords: traits.isSecure || traits.kind == .email).frame(height: KeyboardMetrics.suggestionsHeight) }
                ZStack(alignment: .topLeading) {
                    Color.clear
                    ForEach(keys.all) { key in
                        KeyView(key: key) { press(key) }.offset(x: key.cell.minX, y: key.cell.minY)
                    }
                }
                .frame(height: KeyboardMetrics.keysHeight)
                if inset > 0 {
                    HStack {
                        if !traits.hasPad, !traits.isSecure { Image(systemName: isDark ? "face.smiling.fill" : "face.smiling").accessible { $0.label = "Emoji"; $0.role = "button" } }
                        Spacer()
                        if traits.kind == .text, !traits.isSecure { Image(systemName: isDark ? "mic.fill" : "mic").accessible { $0.label = "Dictate"; $0.identifier = "dictation"; $0.role = "button" } }
                    }
                    .font(.system(size: 25.5)).foregroundStyle(Color.adaptive(0x50555C, 0xFFFFFF)).padding(EdgeInsets(top: 0, leading: 28, bottom: 5, trailing: 30))
                    .frame(height: KeyboardMetrics.stripHeight(inset))
                }
            }
            .background(Color.adaptive(0xD1D4D9, 0x2B2B2B))
            // Taps between the keys do not reach what is behind.
            .contentShape(Rectangle()).interactive { $0.onTap = {} }
        }
        .environment(\.dynamicTypeSize, .large)
        .ignoresSafeArea()
    }
    private func press(_ key: Key) {
        switch key.action {
        case .insert(let string):
            editing.insert(string)
            if string == " " { page = 0 }
        case .delete: editing.deleteBackward()
        case .shift: editing.shift.set(editing.shift.current == .off ? .on : .off, transaction: .current)
        case .page(let new): page = new
        case .submit: editing.insert("\n")
        case .none: break
        }
    }
}
private struct KeyView: View {
    let key: Key, action: () -> Void
    @State private var isPressed = false
    private var fill: Color {
        switch key.look {
        case .light: isPressed ? .adaptive(0xACB1BA, 0x464646) : .adaptive(0xFFFFFF, 0x6A6A6A)
        case .dark: isPressed ? .adaptive(0xFFFFFF, 0x6A6A6A) : .adaptive(0xACB1BA, 0x464646)
        case .accent: isPressed ? .adaptive(0xFFFFFF, 0x6A6A6A) : .blue
        case .bare: .clear
        }
    }
    private var foreground: Color {
        if key.look == .accent, !isPressed { return .white }
        // Shift that is on is white in the dark too.
        return .primary
    }
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 5)
        ZStack {
            if key.look != .bare { shape.fill(Color.adaptive(0x888A8D, 0x1A1A1A)).offset(y: 1) }
            shape.fill(fill)
            VStack(spacing: -1.5) {
                if let symbol = key.symbol { Image(systemName: symbol).font(.system(size: 20)) } else {
                    Text(verbatim: key.text).font(.system(size: key.fontSize, weight: key.fontSize == 25 && key.cell.height == 46 ? .light : .regular)).offset(y: key.fontSize == 25 && (key.cell.height == 46 || !key.small.isEmpty || key.label == "1") ? -2 : 0)
                }
                if !key.small.isEmpty || key.label == "1" { Text(verbatim: key.small.isEmpty ? " " : key.small).font(.system(size: 10, weight: .bold)).kerning(2) }
            }
            .foregroundStyle(foreground)
        }
        .frame(width: key.face.width, height: key.face.height)
        .padding(EdgeInsets(top: key.face.minY - key.cell.minY, leading: key.face.minX - key.cell.minX, bottom: key.cell.maxY - key.face.maxY, trailing: key.cell.maxX - key.face.maxX))
        .contentShape(Rectangle())
        .interactive { $0.onTap = action; $0.onPress = { isPressed = $0 } }
        .accessible { $0.element = .ignoreChildren; $0.role = "button"; $0.label = key.label; $0.identifier = key.identifier; $0.fieldMargins = EdgeInsets() }
    }
}
/// The word being typed, or an offer to fill in a password. There is no dictionary to suggest others from.
private struct Suggestions: View {
    let editing: TextEditing, offersPasswords: Bool
    var body: some View {
        let word = editing.word.get(), line = Color.adaptive(0xBCBFC4, 0x404040)
        Group {
            if offersPasswords, word.isEmpty {
                HStack(spacing: 0) {
                    line.frame(width: 1, height: 25)
                    HStack(spacing: 6) { Image(systemName: "key.fill").rotationEffect(.degrees(-45)); Text(verbatim: "Passwords") }.frame(maxWidth: .infinity)
                    line.frame(width: 1, height: 25)
                }
                .padding(.horizontal, 30)
                .accessible { $0.element = .ignoreChildren; $0.role = "button"; $0.label = "Passwords" }
            } else {
                HStack(spacing: 0) {
                    Text(verbatim: word.isEmpty ? "" : "“\(word)”").lineLimit(1).frame(maxWidth: .infinity)
                    line.frame(width: 1, height: 25)
                    Color.clear.frame(maxWidth: .infinity)
                    line.frame(width: 1, height: 25)
                    Color.clear.frame(maxWidth: .infinity)
                }
            }
        }
        .font(.system(size: 17)).frame(maxHeight: .infinity).padding(.top, 6)
    }
}
/// What the app puts above the keyboard with a toolbar.
private struct KeyboardBar: View {
    let editing: TextEditing
    var body: some View {
        let items = Array(editing.bar.get().enumerated())
        let content = ForEach(items, id: \.offset) { $0.element.content }
        ChildrenReader(content) { children in
            VStack(spacing: 0) {
                if !children.isEmpty {
                    HStack(spacing: 8) { content }.frame(maxWidth: .infinity).padding(.horizontal, 24).frame(height: KeyboardMetrics.barHeight)
                        .background(Color.adaptive(0xF8F8F7, 0x121213))
                        .overlay(alignment: .top) { Color.adaptive(0xB2B2B2, 0x262626).frame(height: 1 / 3).offset(y: -1 / 3) }
                        .contentShape(Rectangle()).interactive { $0.onTap = {} }
                }
            }
            .onChange(of: children.isEmpty, initial: true) { editing.hasBar.set(!children.isEmpty, transaction: .current) }
        }
    }
}
struct KeyboardBarKey: PreferenceKey {
    static var defaultValue: [ToolbarEntry] { [] }
    static func reduce(value: inout [ToolbarEntry], nextValue: () -> [ToolbarEntry]) { value += nextValue() }
}

// MARK: - Edit menu

private struct EditMenu: View {
    let editing: TextEditing
    @Environment(\.usesGlass) private var usesGlass
    var body: some View {
        let _ = editing.selection.get()
        if usesGlass { glass } else { plain }
    }
    /// Measured on iOS 27.2 with test app 12: a capsule without an arrow.
    private var glass: some View {
        let commands = editing.commands
        return Color.clear.allowsHitTesting(false).overlay(alignment: .topLeading) {
            HStack(spacing: 0) {
                ForEach(commands, id: \.self) { command in
                    Text(verbatim: command.rawValue).font(.system(size: 15)).padding(.horizontal, 16).frame(height: 44)
                        .overlay(alignment: .leading) { if command != commands.first { Color.adaptive(0x3C3C43, 0x767680, 0.12, 0.3).frame(width: 1, height: 18) } }
                        .contentShape(Rectangle()).interactive { $0.onTap = { editing.perform(command) } }
                        .accessible { $0.element = .combineChildren; $0.role = "button" }
                }
                if commands.first == .cut {
                    // iOS has more here, such as looking the word up.
                    Image(systemName: "chevron.right").font(.system(size: 17, weight: .semibold)).frame(width: 36, height: 36).background(Color.adaptive(0x747480, 0x767680, 0.08, 0.18), in: Circle())
                        .accessible { $0.label = "Next Page"; $0.role = "button" }.padding(.leading, -2)
                }
            }
            .padding(.horizontal, 4)
            .glassEffect(.regular)
            .environment(\.dynamicTypeSize, .large)
            .modifyItems { EditMenuItem($0, id: $1, env: $2, editing: editing, isGlass: true) }
        }
    }
    @ViewBuilder private var plain: some View {
        let commands = editing.commands, isPaged = commands.first == .cut
        Color.clear.allowsHitTesting(false).overlay(alignment: .topLeading) {
            HStack(spacing: 0) {
                ForEach(commands, id: \.self) { command in
                    if command != commands.first { Color.adaptive(0xB6B6B6, 0x545454).frame(width: 1 / 3, height: 40) }
                    Text(verbatim: command.rawValue).font(.system(size: 15)).padding(.horizontal, 16).frame(height: 40)
                        .contentShape(Rectangle()).interactive { $0.onTap = { editing.perform(command) } }
                        .accessible { $0.element = .combineChildren; $0.role = "button" }
                }
                if isPaged {
                    // iOS has more here, such as looking the word up.
                    Color.adaptive(0xB6B6B6, 0x545454).frame(width: 1 / 3, height: 40)
                    Image(systemName: "chevron.right").font(.system(size: 15, weight: .semibold)).frame(width: 33.33, height: 40).accessible { $0.label = "Forward"; $0.role = "button" }
                }
            }
            .environment(\.dynamicTypeSize, .large)
            .modifyItems { EditMenuItem($0, id: $1, env: $2, editing: editing) }
        }
    }
}
/// Places the menu above the selection, with an arrow to its middle, or below where there is no room.
private final class EditMenuItem: UnaryItem {
    let editing: TextEditing, env: EnvironmentValues, isGlass: Bool
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, editing: TextEditing, isGlass: Bool = false) { (self.editing, self.env, self.isGlass) = (editing, env, isGlass); super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let host = context.host, size = base.size(.unspecified), margin: CGFloat = editing.commands.first == .cut && !isGlass ? 21.83 : 16, gap: CGFloat = isGlass ? 15.83 : 14.8
        guard let text = editing.selectionFrame else { return [] }
        let isBelow = text.minY - 14 - size.height < context.safeArea.minY
        let x = min(max(text.midX - size.width / 2, margin), max(host.size.width - margin - size.width, margin)), y = isBelow ? text.maxY + gap : text.minY - gap - size.height
        let frame = CGRect(x: x - context.origin.x, y: y - context.origin.y, width: size.width, height: size.height)
        var node = RenderNode(id: id, frame: frame)
        if isGlass {
            node.children = base.render(in: node.bounds, .unspecified, context.moved(by: frame.origin))
            return [node]
        }
        var shape = Path(roundedRect: node.bounds, cornerRadius: 13)
        let tip = min(max(text.midX - x, 22), size.width - 22), edge = isBelow ? 0 : size.height, out: CGFloat = isBelow ? -7.5 : 7.5
        shape.move(to: CGPoint(x: tip - 9, y: edge))
        shape.addLine(to: CGPoint(x: tip - 1.5, y: edge + out * 0.9))
        shape.addQuadCurve(to: CGPoint(x: tip + 1.5, y: edge + out * 0.9), control: CGPoint(x: tip, y: edge + out * 1.1))
        shape.addLine(to: CGPoint(x: tip + 9, y: edge))
        shape.closeSubpath()
        var shadow = RenderNode(id: -id - (1 << 41), frame: node.bounds), back = RenderNode(id: -id - (2 << 41), frame: node.bounds)
        shadow.content = .shape(shape, .color(.init(red: 0, green: 0, blue: 0)), ShapeDrawing())
        shadow.shadow = ShadowEffect(color: .init(red: 0, green: 0, blue: 0, opacity: 0.18), radius: 10, offset: .zero)
        back.content = .shape(shape, .color(Color.adaptive(0xF6F6F6, 0x232323).resolve(in: env)), ShapeDrawing())
        node.children = [shadow, back] + base.render(in: node.bounds, .unspecified, context.moved(by: frame.origin))
        node.contentShape = shape
        return [node]
    }
}

// MARK: - Room for the keyboard

extension View {
    /// Lays the view out above the keyboard, where that covers part of it.
    func avoidsKeyboard() -> some View { modifier(KeyboardAvoiding()) }
}
private struct KeyboardAvoiding: ViewModifier {
    @Environment(\.editing) private var editing
    func body(content: Content) -> some View {
        let height = editing?.coveredHeight ?? 0
        content.modifyItems { KeyboardAvoidingItem($0, id: $1, env: $2, covered: height) }
    }
}
private final class KeyboardAvoidingItem: UnaryItem {
    let covered: CGFloat
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, covered: CGFloat) { self.covered = covered; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        let top = context.host.size.height - covered, lost = context.origin.y + rect.maxY - top
        guard covered > 0, lost > 0, lost < rect.height else { return super.render(in: rect, p, context) }
        let free = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height - lost)
        let offer = ProposedViewSize(width: p.width, height: p.height.map { max($0 - lost, 0) }), size = base.size(offer)
        var inner = context
        inner.safeArea.size.height = min(inner.safeArea.height, top - inner.safeArea.minY)
        inner.withoutKeyboard = context.safeArea
        return base.render(in: CGRect(x: free.midX - size.width / 2, y: free.midY - size.height / 2, width: size.width, height: size.height), offer, inner)
    }
}
