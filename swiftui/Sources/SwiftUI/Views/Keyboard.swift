import Foundation

/// Sizes of the keyboard on an iPhone held upright, measured on iOS 18 and, for glass, iOS 27.2.
enum KeyboardMetrics {
    static let keysHeight: CGFloat = 216
    static func keysHeight(_ traits: KeyboardTraits) -> CGFloat { traits.padWidth.map(PadKeyboard.keysHeight) ?? keysHeight }
    static func barHeight(_ traits: KeyboardTraits) -> CGFloat { traits.usesGlass ? 48 : 44 }
    /// The suggestions, or the room above the keys that a pad on glass has instead.
    static func topHeight(_ traits: KeyboardTraits) -> CGFloat { traits.padWidth != nil ? PadKeyboard.barHeight : traits.usesGlass ? (traits.hasPad ? 18 : traits.hasSuggestions ? 44 : 17) : traits.hasSuggestions ? 45 : 0 }
    /// Phones without a home button have a strip with two more buttons.
    static func stripHeight(_ traits: KeyboardTraits, bottomInset: CGFloat) -> CGFloat { traits.padWidth != nil ? 0 : bottomInset > 0 ? (traits.usesGlass ? 68 : 75) : 0 }
    static func height(_ traits: KeyboardTraits, bottomInset: CGFloat) -> CGFloat { traits.isBarOnly ? 69 : topHeight(traits) + keysHeight(traits) + stripHeight(traits, bottomInset: bottomInset) }
}

// MARK: - Keys

struct KeyboardKey: Identifiable {
    enum Action { case insert(String), delete, shift, lock, tab, page(Int), submit, hide, none }
    enum Look { case light, dark, accent, off, bare }
    var label: String, action: Action, look = Look.light
    /// The area that takes taps, and the key drawn in it.
    var cell: CGRect, face: CGRect
    var symbol: String?, text = "", fontSize: CGFloat = 25, small = ""
    var identifier: String?
    /// On an iPad: the sign above the letter, and the lower corner that the text of a special key is in: -1 for the left one.
    var hint = "", corner = 0, hasTwoSigns = false, isFaint = false, pad: PadKeyboard.Look?
    /// From the top of the key to the text, on glass.
    var baseline: CGFloat = 27
    var id: String { "\(label) \(Int(cell.minX)) \(Int(cell.minY))" }
}
private typealias Key = KeyboardKey
private struct KeyboardKeys {
    let traits: KeyboardTraits, page: Int, isCapital: Bool, isLocked: Bool, isShifted: Bool, canSubmit: Bool, width: CGFloat
    private var isGlass: Bool { traits.usesGlass }
    private var unit: CGFloat { isGlass ? (width - Self.edge - 2 - 1 / 3) / 10 : width / 10 }
    /// Left of the rows on glass, where a key is 2 points from the left of its area and 4 from the right.
    private static let edge: CGFloat = 4 + 2 / 3
    private static let rowTops: [CGFloat] = [7, 61, 115, 169]
    private func key(_ label: String, _ action: Key.Action, x: CGFloat, width: CGFloat, row: Int, face: (CGFloat, CGFloat) = (3, 3)) -> Key {
        if isGlass {
            let cell = CGRect(x: x, y: Self.rowTops[row], width: width, height: 54)
            return Key(label: label, action: action, cell: cell, face: CGRect(x: x + 2, y: cell.minY + 1, width: width - 6, height: 43))
        }
        let cell = CGRect(x: x, y: Self.rowTops[row], width: width, height: 46)
        return Key(label: label, action: action, cell: cell, face: CGRect(x: x + face.0, y: cell.minY + 1, width: width - face.0 - face.1, height: 42))
    }
    private func row(_ keys: String, _ row: Int, unit: CGFloat? = nil) -> [Key] {
        let unit = unit ?? self.unit, start = (isGlass ? Self.edge : 0) + (10 * self.unit - unit * CGFloat(keys.count)) / 2
        return keys.enumerated().map { index, character in
            let string = String(character)
            var new = key(string, .insert(string), x: start + unit * CGFloat(index), width: unit, row: row)
            new.text = string
            if isGlass { new.baseline = 28 }
            new.fontSize = isGlass ? (character.isLowercase ? 24 : 22) : character.isLowercase ? 25 : 22.5
            return new
        }
    }
    var all: [Key] { traits.padWidth != nil ? PadKeyboard(traits: traits, page: page, isCapital: isCapital, isLocked: isLocked, isShifted: isShifted, canSubmit: canSubmit, width: width).keys : traits.hasPad ? pad : page == 0 ? letters : symbols }
    private var letters: [Key] {
        let rows = ["qwertyuiop", "asdfghjkl", "zxcvbnm"].map { isCapital ? $0.uppercased() : $0 }
        var shift = side("shift", .shift)
        shift.look = isCapital ? .light : .dark
        shift.symbol = isLocked ? "capslock.fill" : isCapital ? "shift.fill" : "shift"
        shift.identifier = "shift"
        return row(rows[0], 0) + row(rows[1], 1) + [shift] + row(rows[2], 2) + [delete] + bottom(traits.isSecure ? ".?123" : "123", page: 1)
    }
    private var symbols: [Key] {
        let rows = page == 1 ? ["1234567890", "-/:;()$&@\"", ".,?!'"] : ["[]{}#%^*+=", "_\\|~<>€£¥•", ".,?!'"]
        var more = side(page == 1 ? "symbols" : "numbers", .page(3 - page))
        (more.look, more.text, more.fontSize) = (.dark, page == 1 ? "#+=" : "123", 16)
        return row(rows[0], 0) + row(rows[1], 1) + [more] + row(rows[2], 2, unit: unit * 1.4) + [delete] + bottom("ABC", page: 0)
    }
    /// At the left or right end of the third row.
    private func side(_ label: String, _ action: Key.Action, isLast: Bool = false) -> Key {
        if isGlass { return key(label, action, x: isLast ? width - 54 : Self.edge, width: 51 + 1 / 3, row: 2) }
        return key(label, action, x: isLast ? width - 50.33 : 0, width: 50.33, row: 2)
    }
    private var delete: Key {
        var new = side("delete", .delete, isLast: true)
        (new.look, new.symbol, new.identifier) = (.dark, "delete.left", "delete")
        return new
    }
    private func bottom(_ title: String, page: Int) -> [Key] {
        // On glass every key begins where the one before it ends.
        let start = isGlass ? Self.edge : 0, left = isGlass ? 98 + 2 / 3 : width * 0.2486, right = isGlass ? 99 : width * 0.2494, end = width - right - (isGlass ? 2 + 1 / 3 : 0)
        var change = key(page == 0 ? "letters" : "numbers", .page(page), x: start, width: left, row: 3, face: (3, 1.7))
        (change.look, change.text, change.fontSize, change.identifier) = (.dark, title, isGlass ? 18 : 16, "more")
        let isEmail = traits.kind == .email || traits.kind == .url
        let middle = isGlass ? end - 98 - 2 / 3 : width * 0.5, half = isGlass ? 49 + 1 / 3 : 49.17
        var space = key("space", .insert(" "), x: start + left, width: isEmail ? middle - start - left : end - start - left, row: 3, face: (2.67, 3))
        (space.text, space.fontSize) = (isGlass ? "" : "space", 16)
        let extra: [Key] = isEmail ? zip(traits.kind == .url ? [".", "/"] : ["@", "."], [0, 1]).map { string, index in
            var new = key(string, .insert(string), x: middle + CGFloat(index) * half, width: half, row: 3)
            (new.text, new.fontSize) = (string, !isGlass ? 22.5 : string == "@" ? 20 : 18)
            return new
        } : []
        let name = traits.returnKey.title
        var submit = key(name, .submit, x: end, width: right, row: 3)
        (submit.look, submit.text, submit.fontSize) = (!canSubmit ? .off : [.done, .go, .send, .join, .route, .search].contains(traits.returnKey) ? .accent : .dark, name, 16)
        if isGlass { submit.symbol = traits.returnKey.symbol }
        return [change, space] + extra + [submit]
    }
    private var pad: [Key] {
        let letters = ["", "ABC", "DEF", "GHI", "JKL", "MNO", "PQRS", "TUV", "WXYZ"], side: CGFloat = 6, gap: CGFloat = 6
        let faceWidth = (width - 2 * side - 2 * gap) / 3
        func at(_ column: Int, _ row: Int, _ label: String, _ action: Key.Action) -> Key {
            if isGlass {
                let step = (width - Self.edge) / 3, x = Self.edge + CGFloat(column) * step, cell = CGRect(x: x, y: 6 + CGFloat(row) * 54, width: step, height: 54)
                return Key(label: label, action: action, cell: cell, face: CGRect(x: x, y: cell.minY, width: step - 6, height: 48), text: label, fontSize: 22, baseline: 26 + 2 / 3)
            }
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
            point.baseline = 29 + 1 / 3
            keys.append(point)
        }
        var delete = at(2, 3, "Delete", .delete)
        (delete.look, delete.text, delete.symbol) = (.bare, "", "delete.left")
        return keys + [delete]
    }
}
extension SubmitLabel {
    var title: String {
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
    /// On glass.
    var symbol: String {
        switch self {
        case .done: "checkmark"
        case .go, .route, .join: "arrow.right"
        case .send: "arrow.up"
        case .search: "magnifyingglass"
        case .return: "return"
        case .next, .continue: "chevron.right"
        }
    }
}

// MARK: - Views

/// The keyboard for the focused field, below everything else in the tree and above it on the screen.
struct KeyboardHost: View {
    @Environment(\.editing) private var editing
    var body: some View {
        if let editing, let traits = editing.keyboard.get(), traits.isBarOnly {
            VStack(spacing: 0) { Spacer(minLength: 0); KeyboardBar(editing: editing, traits: traits); TypingBar(editing: editing, traits: traits).padding(.bottom, 23.5) }.environment(\.dynamicTypeSize, .large).ignoresSafeArea().transition(.opacity)
        } else if let editing, let traits = editing.keyboard.get() {
            KeyboardView(editing: editing, traits: traits).transition(.parts(insertion: [.window(.bottom, 0.5)], removal: [.window(.bottom, 0.5)]))
        } else if let editing, case let height = editing.outsideHeight.get(), height > 0, !editing.outsideHasBar.get() {
            VStack(spacing: 0) { Spacer(minLength: 0); KeyboardBar(editing: editing, traits: editing.outsideTraits); Color.clear.frame(height: height) }.ignoresSafeArea()
        }
        if let editing, editing.showsMenu.get() || editing.copied.get() != nil { EditMenu(editing: editing).modifyItems { EditMenuMotion($0, id: $1, env: $2, editing: editing) } }
    }
}
private struct KeyboardView: View {
    let editing: TextEditing, traits: KeyboardTraits
    @State private var chosenPage: Int?
    /// Whether someone tapped shift, instead of a sentence beginning.
    @State private var isShifted = false
    private var page: Int { chosenPage ?? (traits.padWidth != nil && (traits.isNumeric || traits.kind == .punctuation) ? 1 : 0) }
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let isDark = scheme == .dark, inset = editing.host.safeAreaInsets.bottom, shift = editing.shift.get(), width = editing.host.size.width
        let keys = KeyboardKeys(traits: traits, page: page, isCapital: shift != .off, isLocked: shift == .locked, isShifted: isShifted && shift != .off, canSubmit: !traits.needsText || editing.hasText.get(), width: width), usesGlass = traits.usesGlass
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            KeyboardBar(editing: editing, traits: traits)
            VStack(spacing: 0) {
                if traits.padWidth != nil { PadBar(editing: editing, traits: traits).frame(height: PadKeyboard.barHeight) } else if traits.hasSuggestions { Suggestions(editing: editing, offersPasswords: traits.isSecure || traits.kind == .email, usesGlass: usesGlass).frame(height: KeyboardMetrics.topHeight(traits)) } else { Color.clear.contentShape(Rectangle()).frame(height: KeyboardMetrics.topHeight(traits)) }
                ZStack(alignment: .topLeading) {
                    Color.clear.contentShape(Rectangle())
                    if usesGlass { KeyPlates(faces: keys.all.filter { $0.look == .light || $0.look == .dark }.map(\.face), radius: traits.padWidth != nil ? 10 : 8) }
                    ForEach(keys.all) { key in
                        KeyView(key: key, usesGlass: usesGlass) { press(key) }.offset(x: key.cell.minX, y: key.cell.minY)
                    }
                }
                .frame(height: KeyboardMetrics.keysHeight(traits))
                if inset > 0, traits.padWidth == nil {
                    HStack {
                        if !traits.hasPad, !traits.isSecure { Image(systemName: isDark ? "face.smiling.fill" : "face.smiling").accessible { $0.label = "Emoji"; $0.role = "button" } }
                        Spacer()
                        if usesGlass ? !traits.hasPad && !traits.isSecure : traits.kind == .text && !traits.isSecure { Image(systemName: isDark ? "mic.fill" : "mic").accessible { $0.label = "Dictate"; $0.identifier = "dictation"; $0.role = "button" } }
                    }
                    .font(.system(size: 25.5)).foregroundStyle(usesGlass ? Color.primary : .adaptive(0x50555C, 0xFFFFFF)).padding(usesGlass ? EdgeInsets(top: 0, leading: 29, bottom: 12, trailing: 33) : EdgeInsets(top: 0, leading: 28, bottom: 5, trailing: 30))
                    .frame(height: KeyboardMetrics.stripHeight(traits, bottomInset: inset))
                }
            }
            // The keys of an English keyboard stay in their order.
            .environment(\.layoutDirection, .leftToRight)
            .background {
                if usesGlass { Color.clear.glassEffect(.keyboard, in: SheetShape(radius: 28, bottomRadius: inset <= 0 ? 0 : traits.padWidth == nil ? 62.5 : 28, extra: 0)) } else if traits.padWidth == nil { Rectangle().fill(Material.keyboard) } else { Color.adaptive(0xD0D3DA, 0x2B2B2B) }
            }
            // Taps between the keys do not reach what is behind.
            .contentShape(Rectangle()).interactive { $0.onTap = {} }
            .testContainer("keyboard")
        }
        .environment(\.dynamicTypeSize, .large)
        .ignoresSafeArea()
    }
    private func press(_ key: Key) {
        guard key.look != .off else { return }
        switch key.action {
        case .insert(let string):
            editing.insert(string)
            isShifted = false
            if string == " " { chosenPage = 0 }
        case .delete: editing.deleteBackward()
        case .shift:
            isShifted = editing.shift.current == .off
            editing.shift.set(isShifted ? .on : .off, transaction: .current)
        case .lock:
            isShifted = false
            editing.shift.set(editing.shift.current == .locked ? .off : .locked, transaction: .current)
        case .tab: _ = editing.host.pressKey("tab")
        case .page(let new): chosenPage = new
        case .hide: editing.focus(nil)
        case .submit: editing.insert("\n")
        case .none: break
        }
    }
}
/// The keys that are lighter glass, in one piece because each piece needs a drawing layer of its own.
private struct KeyPlates: View {
    let faces: [CGRect], radius: CGFloat
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let path = Path { path in for face in faces { path.addRoundedRect(in: face, cornerSize: CGSize(width: radius, height: radius)) } }
        if scheme == .dark { path.fill(Color(white: 0.72).opacity(0.245)) } else { path.fill(Color(white: 0.19)).blendMode(.plusLighter) }
    }
}
private struct KeyView: View {
    let key: Key, usesGlass: Bool, action: () -> Void
    @State private var isPressed = false
    @Environment(\.colorScheme) private var scheme
    private var fill: Color {
        switch key.look {
        case .light: isPressed ? .adaptive(0xACB1BA, 0x464646) : .adaptive(0xFFFFFF, 0x6A6A6A)
        case .dark: isPressed ? .adaptive(0xFFFFFF, 0x6A6A6A) : .adaptive(key.pad != nil ? 0xA9AFBC : 0xACB1BA, 0x464646)
        case .off: .adaptive(0xACB1BA, 0x464646)
        case .accent: isPressed ? .adaptive(0xFFFFFF, 0x6A6A6A) : .blue
        case .bare: .clear
        }
    }
    /// Over the plate. How a pressed key looks on glass is a guess, no capture shows one.
    private var glassFill: Color {
        switch key.look {
        case .light, .dark: isPressed ? .adaptive(0x000000, 0xFFFFFF, 0.12, 0.2) : .clear
        case .accent: .blue.opacity(isPressed ? 0.7 : 1)
        case .off: .adaptive(0x000000, 0xFFFFFF, 0.153, 0.4)
        case .bare: .clear
        }
    }
    private var foreground: Color {
        if key.look == .off { return usesGlass ? .adaptive(0x000000, 0xFFFFFF, 0.1, 0.1) : .white.opacity(0.35) }
        if key.look == .accent, !isPressed { return .white }
        return isShiftOn && scheme == .dark ? .black : .primary
    }
    var body: some View {
        if let look = key.pad { PadKeyFace(key: key, look: look, fill: usesGlass ? glassFill : fill, ink: foreground, usesGlass: usesGlass).modifier(KeyBehavior(key: key, isPressed: $isPressed, action: action)) } else if usesGlass { glass } else { plain }
    }
    private var isShiftOn: Bool { key.identifier == "shift" && key.look == .light && !isPressed }
    private var showsPage: Bool {
        guard !usesGlass, key.pad == nil else { return false }
        if scheme == .dark { return key.look != .bare && (key.look != .accent || isPressed) }
        return key.look == .off || key.look == .dark && !isPressed
    }
    /// In the dark, letters are white at 30% and the other keys a gray at 25%. Measured over black, orange and green on iOS 18.0.
    private var isBright: Bool { (key.look == .light) != isPressed && key.look != .off || key.look == .accent }
    private var symbolSize: CGFloat { key.symbol == "checkmark" ? 18 : key.look == .bare || key.symbol == "return" ? 24 : 20 }
    private var glass: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 8).fill(glassFill)
            if let symbol = key.symbol { Image(systemName: symbol).font(.system(size: symbolSize, weight: symbol == "chevron.right" ? .light : .regular)).frame(maxHeight: .infinity) } else {
                Text(verbatim: key.text).font(.system(size: key.fontSize)).alignmentGuide(.top) { $0[.firstTextBaseline] - key.baseline }
            }
            if !key.small.isEmpty { Text(verbatim: key.small).font(.system(size: 9.5, weight: .medium)).kerning(2).alignmentGuide(.top) { $0[.firstTextBaseline] - 42 } }
        }
        .foregroundStyle(foreground)
        .modifier(KeyBehavior(key: key, isPressed: $isPressed, action: action))
    }
    private var plain: some View {
        let shape = RoundedRectangle(cornerRadius: 5)
        return ZStack {
            if showsPage {
                // Darkens what is behind it, which a plain color wouldn't.
                if scheme == .light { shape.fill(Color(white: 0.5495)).blendMode(.colorBurn) } else {
                    shape.fill(isBright ? Color.white.opacity(isShiftOn ? 0.8 : 0.303) : Color(white: 0.585).opacity(0.254))
                }
                LowerEdge(radius: 5).fill(scheme == .light ? Color.adaptive(0x888A8D, 0x888A8D) : .black.opacity(0.4))
            } else {
                if key.look != .bare { shape.fill(Color.adaptive(0x888A8D, 0x1A1A1A)).offset(y: 1) }
                shape.fill(fill)
            }
            VStack(spacing: -1.5) {
                if let symbol = key.symbol { Image(systemName: symbol).font(.system(size: 20)) } else {
                    Text(verbatim: key.text).font(.system(size: key.fontSize, weight: key.fontSize == 25 && key.cell.height == 46 ? .light : .regular)).offset(y: key.fontSize == 25 && (key.cell.height == 46 || !key.small.isEmpty || key.label == "1") ? -2 : 0)
                }
                if !key.small.isEmpty || key.label == "1" { Text(verbatim: key.small.isEmpty ? " " : key.small).font(.system(size: 10, weight: .bold)).kerning(2) }
            }
            .foregroundStyle(foreground)
        }
        .modifier(KeyBehavior(key: key, isPressed: $isPressed, action: action))
    }
}
/// The point below a rounded rectangle that its shadow shows.
private struct LowerEdge: Shape {
    let radius: CGFloat
    func path(in rect: CGRect) -> Path {
        var path = Path()
        func curve(_ y: CGFloat, from left: Bool) {
            let low = rect.maxY + y, near = left ? rect.minX : rect.maxX, far = left ? rect.maxX : rect.minX
            path.addArc(tangent1End: CGPoint(x: near, y: low), tangent2End: CGPoint(x: rect.midX, y: low), radius: radius)
            path.addArc(tangent1End: CGPoint(x: far, y: low), tangent2End: CGPoint(x: far, y: rect.minY), radius: radius)
        }
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY - radius))
        curve(0, from: true)
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY + 1 - radius))
        curve(1, from: false)
        path.closeSubpath()
        return path
    }
}
private struct KeyBehavior: ViewModifier {
    let key: Key
    @Binding var isPressed: Bool
    let action: () -> Void
    func body(content: Content) -> some View {
        content
        .frame(width: key.face.width, height: key.face.height)
        .padding(EdgeInsets(top: key.face.minY - key.cell.minY, leading: key.face.minX - key.cell.minX, bottom: key.cell.maxY - key.face.maxY, trailing: key.cell.maxX - key.face.maxX))
        .contentShape(Rectangle())
        .interactive { $0.onTap = action; $0.onPress = { isPressed = $0 } }
        .accessible { $0.element = .ignoreChildren; $0.role = "button"; $0.label = key.label; $0.identifier = key.identifier; $0.fieldMargins = EdgeInsets(); $0.details = .init(type: { if case .insert = key.action { true } else { false } }() ? "key" : nil) }
    }
}
/// The word being typed, or an offer to fill in a password. There is no dictionary to suggest others from.
struct Suggestions: View {
    let editing: TextEditing, offersPasswords: Bool, usesGlass: Bool
    var lineHeight: CGFloat?
    var body: some View {
        let word = editing.word.get(), line = SuggestionLine(usesGlass: usesGlass), top: CGFloat = usesGlass ? 0 : 6, high: CGFloat = lineHeight ?? (usesGlass ? 23.67 : 25)
        Group {
            if offersPasswords, word.isEmpty {
                HStack(spacing: 0) {
                    line.frame(width: 1, height: high)
                    HStack(spacing: 6) { Image(systemName: "key.fill").font(.system(size: usesGlass ? 21 : 17)).turned(.degrees(-45)); Text(verbatim: "Passwords") }.frame(maxWidth: .infinity)
                    line.frame(width: 1, height: high)
                }
                .padding(.horizontal, 30)
                .accessible { $0.element = .ignoreChildren; $0.role = "button"; $0.label = "Passwords" }
            } else if word.isEmpty, !editing.hasText.get(), !offersPasswords {
                // What an empty field starts with, the same on iOS 18.0 and 27.2.
                row(line.frame(width: 1, height: high)) { first("I") } middle: { first("The") } last: { first("I’m") }
            } else {
                row(line.frame(width: 1, height: high)) { Text(verbatim: word.isEmpty ? "" : "“\(word)”").lineLimit(1).frame(maxWidth: .infinity) } middle: {
                    Color.clear.frame(maxWidth: .infinity)
                } last: { Color.clear.frame(maxWidth: .infinity) }
            }
        }
        .font(.system(size: 17)).foregroundStyle(usesGlass ? Color.adaptive(0x4A4A4C, 0xA2A2A2) : .primary).frame(maxHeight: .infinity).padding(.top, top).offset(y: usesGlass ? 3.33 : 0)
    }
}
/// Between two suggestions. Without glass it darkens or lightens what is behind the keyboard.
private struct SuggestionLine: View {
    let usesGlass: Bool
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        if usesGlass { Color.adaptive(0x000000, 0xFFFFFF, 0.066, 0.076) } else if scheme == .dark { Color.white.opacity(0.1) } else { Rectangle().fill(Color(white: 0.686)).blendMode(.colorBurn) }
    }
}
extension Suggestions {
    /// Without glass a line lies at the end of its third, as measured on iOS 18.0.
    @ViewBuilder private func row<A: View, B: View, C: View>(_ line: some View, first: () -> A, middle: () -> B, last: () -> C) -> some View {
        if usesGlass { HStack(spacing: 0) { first(); line; middle(); line; last() } } else {
            HStack(spacing: 0) { first().overlay(alignment: .trailing) { line }; middle().overlay(alignment: .trailing) { line }; last() }
        }
    }
    private func first(_ word: String) -> some View {
        Text(verbatim: word).frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
            .interactive { $0.onTap = { editing.insert(word + " ") } }
            .accessible { $0.element = .ignoreChildren; $0.role = usesGlass ? "button" : "genericElement"; $0.label = word }
    }
}
/// What the app puts above the keyboard with a toolbar.
private struct KeyboardBar: View {
    let editing: TextEditing, traits: KeyboardTraits
    var body: some View {
        let items = Array(editing.bar.get().enumerated())
        // As in every other bar, a label shows its icon alone.
        let content = ForEach(items, id: \.offset) { $0.element.content }.environment(\.labelStyle, AnyLabelStyle(kind: .iconOnly))
        // These children are only drawn on glass.
        ChildrenReader(content.tint(Color.primary).environment(\.fontWeight, .medium)) { children in
            VStack(spacing: 0) {
                if !children.isEmpty, traits.usesGlass {
                    // What is between two spacers shares a piece of glass.
                    HStack(spacing: 0) {
                        ForEach(Array(Self.groups(children).enumerated()), id: \.offset) { _, group in
                            if group[0].traits.isSpacer { Spacer(minLength: 0) } else {
                                HStack(spacing: 20) { ForEach(group) { $0 } }.padding(.horizontal, 16.5).frame(minWidth: 48).frame(height: 48).glassEffect(.bar)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity).padding(.horizontal, 16)
                } else if !children.isEmpty {
                    HStack(spacing: 8) { content }.frame(maxWidth: .infinity).padding(.horizontal, 24).frame(height: KeyboardMetrics.barHeight(traits))
                        .background(Color.adaptive(0xF8F8F7, 0x121213))
                        .overlay(alignment: .top) { Color.adaptive(0xB2B2B2, 0x262626).frame(height: 1 / 3).offset(y: -1 / 3) }
                        .contentShape(Rectangle()).interactive { $0.onTap = {} }
                }
            }
            .onChange(of: children.isEmpty, initial: true) { editing.hasBar.set(!children.isEmpty, transaction: .current) }
        }
    }
    /// Spacers by themselves, and what is between them together.
    private static func groups(_ children: [ChildView]) -> [[ChildView]] {
        children.reduce(into: []) { groups, child in
            if let last = groups.last, !last[0].traits.isSpacer, !child.traits.isSpacer { groups[groups.count - 1].append(child) } else { groups.append([child]) }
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
                        .contentShape(Rectangle()).interactive { $0.isInEditMenu = true; $0.onTap = { editing.perform(command) } }
                        .accessible { $0.element = .combineChildren; $0.role = "button" }
                }
                if commands.first == .cut {
                    // iOS has more here, such as looking the word up.
                    Image(systemName: "chevron.right").font(.system(size: 17, weight: .semibold)).frame(width: 36, height: 36).background(Color.adaptive(0x747480, 0x767680, 0.08, 0.18), in: Circle())
                        .accessible { $0.element = .combineChildren; $0.label = "Next Page"; $0.role = "button" }.padding(.leading, -2)
                }
            }
            .padding(.horizontal, 4)
            .glassEffect(.bar)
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
                        .contentShape(Rectangle()).interactive { $0.isInEditMenu = true; $0.onTap = { editing.perform(command) } }
                        .accessible { $0.element = .combineChildren; $0.role = "button" }
                }
                if isPaged {
                    // iOS has more here, such as looking the word up.
                    Color.adaptive(0xB6B6B6, 0x545454).frame(width: 1 / 3, height: 40)
                    Image(systemName: "chevron.forward").font(.system(size: 15, weight: .semibold)).frame(width: 33.33, height: 40).accessible { $0.label = "Forward"; $0.role = "button" }
                }
            }
            .environment(\.dynamicTypeSize, .large)
            .modifyItems { EditMenuItem($0, id: $1, env: $2, editing: editing) }
        }
    }
}
/// The menu grows out of the tip of its arrow and goes back into it. Closing is as recorded on iOS 18.0.
private final class EditMenuMotion: UnaryItem {
    let editing: TextEditing
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, editing: TextEditing) { self.editing = editing; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        node.children = super.render(in: node.bounds, p, context.moved(by: rect.origin))
        var parts = [TransitionPart.opacity]
        if let text = editing.selectionFrame, rect.width > 0, rect.height > 0 {
            let y = editing.menuIsBelow ? text.maxY + 7 : text.minY - 7
            parts.append(.scale(x: 0.2, y: 0.2, anchor: UnitPoint(x: (text.midX - context.origin.x - rect.minX) / rect.width, y: (y - context.origin.y - rect.minY) / rect.height)))
        }
        node.transition = NodeTransition(insertion: parts, removal: parts, animation: .menuOpen, removalAnimation: .menuClose)
        return [node]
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
        editing.menuIsBelow = isBelow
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
