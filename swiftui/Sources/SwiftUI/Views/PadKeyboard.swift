import Foundation

/// The keyboard of an 11-inch iPad. Which keys there are, and where, is from memory of iOS. So are the sizes, until they are measured.
struct PadKeyboard {
    static let barHeight: CGFloat = 55, below: CGFloat = 20
    static func rowHeight(_ width: CGFloat) -> CGFloat { width > 1000 ? 87.75 : 65.5 }
    static func keysHeight(_ width: CGFloat) -> CGFloat { 4 * rowHeight(width) + below }

    let traits: KeyboardTraits, page: Int, isCapital: Bool, isLocked: Bool, canSubmit: Bool, width: CGFloat
    /// Eleven keys fit next to each other.
    private var unit: CGFloat { (width - 2 * edge) / 11 }
    private var edge: CGFloat { 4 }
    private var gap: CGFloat { width > 1000 ? 14 : 11 }

    /// `x` and `span` count keys.
    private func key(_ label: String, _ action: KeyboardKey.Action, row: Int, x: CGFloat, span: CGFloat = 1) -> KeyboardKey {
        let high = Self.rowHeight(width), cell = CGRect(x: edge + x * unit, y: CGFloat(row) * high, width: span * unit, height: high)
        var new = KeyboardKey(label: label, action: action, cell: cell, face: cell.insetBy(dx: gap / 2, dy: gap / 2))
        (new.isOnPad, new.fontSize) = (true, width > 1000 ? 26 : 23)
        return new
    }
    /// Keys that write something. `hints` has what a key writes on another page, above its letter.
    private func letters(_ keys: String, hints: String = "", row: Int, x: CGFloat) -> [KeyboardKey] {
        zip(keys, Array(hints).map(String.init) + Array(repeating: "", count: keys.count)).enumerated().map { index, pair in
            let string = String(pair.0)
            var new = key(string, .insert(string), row: row, x: x + CGFloat(index))
            (new.text, new.hint) = (string, pair.1)
            return new
        }
    }
    private func special(_ label: String, _ action: KeyboardKey.Action, text: String = "", symbol: String? = nil, corner: Int, row: Int, x: CGFloat, span: CGFloat = 1) -> KeyboardKey {
        var new = key(label, action, row: row, x: x, span: span)
        (new.look, new.text, new.symbol, new.corner, new.fontSize) = (.dark, text, symbol, corner, width > 1000 ? 19 : 17)
        return new
    }
    var keys: [KeyboardKey] {
        let title = traits.returnKey.title
        var result = [KeyboardKey](), delete = special("delete", .delete, symbol: "delete.left", corner: 1, row: 0, x: 10)
        delete.identifier = "delete"
        var submit = special(title, .submit, text: title, corner: 1, row: 1, x: 9.5, span: 1.5)
        submit.look = !canSubmit ? .off : [.done, .go, .send, .join, .route, .search].contains(traits.returnKey) ? .accent : .dark
        if page == 0 {
            let cased = { (keys: String) in isCapital ? keys.uppercased() : keys }
            result = letters(cased("qwertyuiop"), hints: "1234567890", row: 0, x: 0) + [delete] + letters(cased("asdfghjkl"), hints: "@#$&*()'\"", row: 1, x: 0.5) + [submit]
            for x in [0, 10] as [CGFloat] {
                var shift = special("shift", .shift, symbol: isLocked ? "capslock.fill" : isCapital ? "shift.fill" : "shift", corner: x == 0 ? -1 : 1, row: 2, x: x)
                if isCapital { shift.look = .light }
                if x == 0 { shift.identifier = "shift" }
                result.append(shift)
            }
            result += letters(cased("zxcvbnm") + (isCapital ? "!?" : ",."), hints: "%-+=/;:" + (isCapital ? ",." : "!?"), row: 2, x: 1)
        } else {
            let rows = page == 1 ? ("1234567890", "@#$&*()'\"", "%-+=/;:,.") : ("1234567890", "€£¥_^[]{}", "§|~…\\<>!?")
            result = letters(rows.0, row: 0, x: 0) + [delete] + letters(rows.1, row: 1, x: 0.5) + [submit] + letters(rows.2, row: 2, x: 1)
            for x in [0, 10] as [CGFloat] { result.append(special(page == 1 ? "symbols" : "numbers", .page(3 - page), text: page == 1 ? "#+=" : "123", corner: x == 0 ? -1 : 1, row: 2, x: x)) }
        }
        // An email address and a link have two more keys beside the space key, and need no dictation.
        let extra = page != 0 ? "" : traits.kind == .email ? "@." : traits.kind == .url ? "/." : "", end = 8.5 - CGFloat(extra.count)
        let change = page == 0 ? ".?123" : "ABC", to = page == 0 ? 1 : 0
        var more = special(page == 0 ? "numbers" : "letters", .page(to), text: change, corner: -1, row: 3, x: 0)
        more.identifier = "more"
        result.append(more)
        var start: CGFloat = 1
        if !traits.isSecure { result.append(special("Emoji", .none, symbol: "face.smiling", corner: -1, row: 3, x: start)); start += 1 }
        if !traits.isSecure, traits.kind == .text { var mic = special("Dictate", .none, symbol: "mic", corner: -1, row: 3, x: start); mic.identifier = "dictation"; result.append(mic); start += 1 }
        result.append(key("space", .insert(" "), row: 3, x: start, span: end - start))
        result += letters(extra, row: 3, x: end)
        result.append(special(page == 0 ? "numbers" : "letters", .page(to), text: change, corner: 1, row: 3, x: 8.5, span: 1.5))
        result.append(special("Hide keyboard", .hide, symbol: "keyboard.chevron.compact.down", corner: 1, row: 3, x: 10))
        return result
    }
}
struct PadKeyFace: View {
    let key: KeyboardKey, fill: Color, ink: Color, usesGlass: Bool
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: usesGlass ? 10 : 6)
        ZStack {
            if !usesGlass { shape.fill(Color.adaptive(0x888A8D, 0x1A1A1A)).offset(y: 1) }
            shape.fill(fill)
            if key.hint.isEmpty {
                content.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: key.corner == 0 ? .center : key.corner < 0 ? .bottomLeading : .bottomTrailing)
                    .padding(EdgeInsets(top: 0, leading: key.corner == 0 ? 0 : 10, bottom: key.corner == 0 ? 0 : 7, trailing: key.corner == 0 ? 0 : 10))
            } else {
                VStack(spacing: 0) { Text(verbatim: key.hint).font(.system(size: key.fontSize * 0.68)).foregroundStyle(Color.adaptive(0x8A8D92, 0xA0A0A5)); content }
            }
        }
        .foregroundStyle(ink)
    }
    @ViewBuilder private var content: some View {
        if let symbol = key.symbol { Image(systemName: symbol).font(.system(size: key.fontSize + 2)) } else { Text(verbatim: key.text).font(.system(size: key.fontSize)).lineLimit(1).fixedSize() }
    }
}
/// Above the keys: undo, redo and paste, and in the middle what the word could be.
struct PadBar: View {
    let editing: TextEditing, traits: KeyboardTraits
    var body: some View {
        ZStack {
            HStack(spacing: 26) {
                // The app's own undo is not known here.
                Image(systemName: "arrow.uturn.backward").foregroundStyle(Color.tertiary).accessibilityLabel("Undo")
                Image(systemName: "arrow.uturn.forward").foregroundStyle(Color.tertiary).accessibilityLabel("Redo")
                Button { editing.perform(.paste) } label: { Image(systemName: "doc.on.clipboard").accessibilityLabel("Paste") }.buttonStyle(.plain)
                Spacer()
            }
            .font(.system(size: 19)).padding(.leading, 20)
            Suggestions(editing: editing, offersPasswords: traits.isSecure || traits.kind == .email, usesGlass: traits.usesGlass).frame(width: 0.45 * (traits.padWidth ?? 0))
        }
    }
}
/// What an iPad shows while someone types on a keyboard of their own. Measured on iOS 18.0.
struct TypingBar: View {
    let editing: TextEditing, traits: KeyboardTraits
    var body: some View {
        HStack(spacing: 0) {
            // Its menu would show the keyboard, which is the simulator's choice here.
            Image(systemName: "keyboard").frame(width: 60.5).accessible { $0.element = .combineChildren; $0.role = "button"; $0.label = "Keyboard"; $0.identifier = "Keyboard" }
            Suggestions(editing: editing, offersPasswords: traits.isSecure || traits.kind == .email, usesGlass: true).offset(y: -3.33).frame(width: 375, height: 42.5)
                .background(Color.adaptive(0xE4E4E6, 0x3A3A3C), in: RoundedRectangle(cornerRadius: 10))
            Image(systemName: "mic").frame(width: 60.5).accessible { $0.element = .combineChildren; $0.role = "button"; $0.label = "Dictation"; $0.identifier = "assistantDictation" }
        }
        .font(.system(size: 20)).frame(height: 49.5)
        .background { RoundedRectangle(cornerRadius: 11).fill(Color.adaptive(0xF5F5F7, 0x2C2C2E)).shadow(color: .black.opacity(0.15), radius: 12, y: 2) }
        .contentShape(Rectangle()).interactive { $0.onTap = {} }
    }
}
