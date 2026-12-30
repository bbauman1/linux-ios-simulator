import Foundation

/// The keyboard of an iPad, measured on an 11-inch one with iOS 18.0. The pages of numbers and symbols are from memory of iOS.
struct PadKeyboard {
    /// What depends on how the iPad is held.
    struct Look {
        let width: CGFloat, height: CGFloat
        /// Where the keys of each row begin, and where the last one ends.
        let edges: [[CGFloat]], tops: [CGFloat], heights: [CGFloat], gap: CGFloat, below: CGFloat
        /// Text sizes, and how far below the top of a key its text stands.
        let letter: CGFloat, hint: CGFloat, name: CGFloat, mark: CGFloat, letterLine: CGFloat, hintLine: CGFloat, markLines: (CGFloat, CGFloat)
        /// From the corner of a key to its name and to its icon.
        let inset: CGFloat, foot: CGFloat, iconFoot: CGFloat
        /// Room at both sides of the suggestions.
        let side: CGFloat
        var hasIcons = false
    }
    static func look(_ width: CGFloat, usesGlass: Bool = false) -> Look { width > 1040 ? (usesGlass ? glassSideways : sideways) : usesGlass ? glassUpright : upright }
    private static let upright = Look(width: 834, height: 285, edges: [
        [5, 74.5, 142.5, 211.5, 279, 348, 416, 485, 553, 621.5, 689.5, 758.5, 829], [5, 102, 170, 238, 305.5, 373.5, 441.5, 509.5, 577.5, 645, 713, 829],
        [5, 127.5, 194.5, 261.5, 328, 395, 462, 529, 596, 663, 729.5, 829], [5, 74.5, 144, 213.5, 621, 725, 829]],
        tops: [7, 73, 137, 201], heights: [62, 60, 60, 60], gap: 5, below: 4, letter: 22, hint: 14, name: 15, mark: 20, letterLine: 47, hintLine: 20, markLines: (25.5, 44), inset: 7, foot: 8.5, iconFoot: 5, side: 185)
    private static let sideways = Look(width: 1210, height: 373, edges: [
        [7, 125.5, 221.5, 317.5, 413, 509, 605, 701, 797, 892.5, 988.5, 1084.5, 1203], [7, 159, 255, 351, 447, 542.5, 638.5, 734.5, 830.5, 926.5, 1022, 1203],
        [7, 202.5, 299, 394, 490.5, 586, 682.5, 778, 874, 969.5, 1065, 1203], [7, 105, 202.5, 300.5, 932, 1067.5, 1203]],
        tops: [10, 96, 182, 268], heights: [79, 79, 79, 79], gap: 7, below: 3.5, letter: 27, hint: 18, name: 19, mark: 29, letterLine: 59.5, hintLine: 25, markLines: (35.5, 57), inset: 10, foot: 13.5, iconFoot: 9.5, side: 222)
    /// The same on iOS 27.2, where the special keys have icons.
    private static let glassUpright = Look(width: 834, height: 285, edges: [
        [4, 86.5, 152.5, 219, 285, 351, 417, 483, 549, 615, 681.5, 747.5, 830],
        [4, 106.5, 172.5, 238.5, 304.5, 370.5, 437, 503, 569, 635, 701, 830],
        [4, 136, 202, 268.5, 334.5, 400.5, 466.5, 532.5, 598.5, 665, 731, 830],
        [4, 73.5, 143.5, 213, 632, 731, 830]],
        tops: [7, 71.5, 136, 201], heights: [64.5, 64.5, 64.5, 64.5], gap: 5, below: 8, letter: 22, hint: 14, name: 15, mark: 20, letterLine: 47, hintLine: 20, markLines: (25.5, 44), inset: 7, foot: 8.5, iconFoot: 5, side: 185, hasIcons: true)
    private static let glassSideways = Look(width: 1210, height: 373, edges: [
        [8, 127.5, 223, 318.5, 414, 509.5, 605, 700.5, 796, 891.5, 987, 1082.5, 1202],
        [8, 156, 251.5, 347, 442.5, 538, 633.5, 729, 824.5, 920, 1015.5, 1202],
        [8, 199, 294.5, 390, 485.5, 581, 676.5, 772, 867.5, 963, 1058.5, 1202],
        [8, 103.5, 199, 295, 930.5, 1066, 1202]],
        tops: [10, 96, 181.5, 267.5], heights: [86, 85.5, 86, 85.5], gap: 7, below: 11, letter: 27, hint: 18, name: 19, mark: 29, letterLine: 59.5, hintLine: 25, markLines: (35.5, 57), inset: 10, foot: 13.5, iconFoot: 9.5, side: 222, hasIcons: true)
    static let barHeight: CGFloat = 55
    static func keysHeight(_ width: CGFloat) -> CGFloat { look(width).height }

    /// `isShifted` is for keys with two signs, which a capital at the start of a sentence doesn't change.
    let traits: KeyboardTraits, page: Int, isCapital: Bool, isLocked: Bool, isShifted: Bool, canSubmit: Bool, width: CGFloat
    private var look: Look { Self.look(width, usesGlass: traits.usesGlass) }

    /// From one edge of the row to another.
    private func key(_ label: String, _ action: KeyboardKey.Action, row: Int, _ from: CGFloat, _ to: CGFloat) -> KeyboardKey {
        let scale = width / look.width, cell = CGRect(x: from * scale, y: look.tops[row], width: (to - from) * scale, height: look.heights[row])
        var new = KeyboardKey(label: label, action: action, cell: cell, face: CGRect(x: cell.minX + look.gap, y: cell.minY + 1, width: cell.width - 2 * look.gap, height: cell.height - 1 - look.below))
        (new.pad, new.fontSize) = (look, look.letter)
        return new
    }
    /// Keys that write something. `hints` has what a key writes on another page, above its letter.
    private func letters(_ keys: String, hints: String = "", row: Int, from first: Int = 1) -> [KeyboardKey] {
        zip(keys, Array(hints).map(String.init) + Array(repeating: "", count: keys.count)).enumerated().map { index, pair in
            let string = String(pair.0), edges = look.edges[row]
            var new = key(string, .insert(string), row: row, edges[first + index], edges[first + index + 1])
            (new.text, new.hint) = (string, pair.1)
            return new
        }
    }
    private func special(_ label: String, _ action: KeyboardKey.Action, text: String = "", symbol: String? = nil, row: Int, at index: Int) -> KeyboardKey {
        let edges = look.edges[row]
        var new = key(label, action, row: row, edges[index], edges[index + 1])
        (new.look, new.text, new.symbol, new.corner, new.fontSize) = (.dark, text, symbol, index < 3 ? -1 : 1, look.name)
        return new
    }
    var keys: [KeyboardKey] {
        let title = traits.returnKey.title
        var delete = special("delete", .delete, text: "delete", symbol: look.hasIcons ? "delete.left" : nil, row: 0, at: 11), lock = special("Caps Lock", .lock, text: "caps lock", symbol: look.hasIcons ? "capslock" : nil, row: 1, at: 0), submit = special(title, .submit, text: title, symbol: look.hasIcons ? traits.returnKey.symbol : nil, row: 1, at: 10)
        delete.identifier = "delete"
        if isLocked { lock.look = .light }
        submit.look = !canSubmit ? .off : [.done, .go, .send, .join, .route, .search].contains(traits.returnKey) ? .accent : .dark
        var result = [special("Tab", .tab, text: "tab", symbol: look.hasIcons ? "arrow.right.to.line" : nil, row: 0, at: 0), delete, lock, submit]
        if page == 0 {
            let cased = { (keys: String) in isCapital ? keys.uppercased() : keys }
            for index in [0, 10] {
                var shift = special("shift", .shift, text: "shift", symbol: look.hasIcons ? (isCapital ? "shift.fill" : "shift") : nil, row: 2, at: index)
                if isCapital { shift.look = .light }
                if index == 0 { shift.identifier = "shift" }
                result.append(shift)
            }
            result += letters(cased("qwertyuiop"), hints: "1234567890", row: 0) + letters(cased("asdfghjkl"), hints: "@#$&*()'\"", row: 1) + letters(cased("zxcvbnm"), hints: "%-+=/;:", row: 2)
            result += zip(letters(isShifted ? "!?" : ",.", row: 2, from: 8), ["!,", "?."]).map { key, both in var key = key; key.text = both; key.hasTwoSigns = true; return key }
        } else {
            let rows = page == 1 ? ("1234567890", "@#$&*()'\"", "%-+=/;:,.") : ("1234567890", "€£¥_^[]{}", "§|~…\\<>!?")
            result += letters(rows.0, row: 0) + letters(rows.1, row: 1) + letters(rows.2, row: 2)
            for index in [0, 10] { result.append(special(page == 1 ? "symbols" : "numbers", .page(3 - page), text: page == 1 ? "#+=" : "123", row: 2, at: index)) }
        }
        // An email address and a link have two more keys beside the space key, and need no dictation. These are guesses.
        let edges = look.edges[3], extra = page != 0 ? "" : traits.kind == .email ? "@." : traits.kind == .url ? "/." : "", unit = edges[1] - edges[0], end = edges[4] - unit * CGFloat(extra.count)
        let change = page == 0 ? ".?123" : "ABC", to = page == 0 ? 1 : 0
        var more = special(page == 0 ? "numbers" : "letters", .page(to), text: change, row: 3, at: traits.isSecure ? 0 : 1), start = 1
        more.identifier = "more"
        result.append(more)
        if !traits.isSecure { result.append(special("Emoji", .none, symbol: "face.smiling", row: 3, at: 0)); start = 2 }
        if !traits.isSecure, traits.kind == .text { var mic = special("Dictate", .none, symbol: "mic", row: 3, at: 2); mic.identifier = "dictation"; result.append(mic); start = 3 }
        result.append(key("space", .insert(" "), row: 3, edges[start], end))
        for (index, sign) in extra.enumerated() {
            var new = key(String(sign), .insert(String(sign)), row: 3, end + unit * CGFloat(index), end + unit * CGFloat(index + 1))
            new.text = String(sign)
            result.append(new)
        }
        result.append(special(page == 0 ? "numbers" : "letters", .page(to), text: change, row: 3, at: 4))
        result.append(special("Hide keyboard", .hide, symbol: "keyboard.chevron.compact.down", row: 3, at: 5))
        return result
    }
}
struct PadKeyFace: View {
    let key: KeyboardKey, look: PadKeyboard.Look, fill: Color, ink: Color, usesGlass: Bool
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: usesGlass ? 10 : 6)
        ZStack {
            if !usesGlass { shape.fill(Color.adaptive(0x87898E, 0x1A1A1A)).offset(y: 1) }
            shape.fill(fill)
        }
        .overlay(alignment: .top) {
            if key.corner != 0 { EmptyView() } else if key.hasTwoSigns {
                line(String(key.text.prefix(1)), look.mark, at: look.markLines.0); line(String(key.text.suffix(1)), look.mark, at: look.markLines.1)
            } else if key.hint.isEmpty { line(key.text, look.letter, at: key.face.height / 2 + look.letter * 0.35) } else {
                line(key.hint, look.hint, at: look.hintLine).foregroundStyle(Color.adaptive(0xBFBFBF, 0xA0A0A5)); line(key.text, look.letter, at: look.letterLine)
            }
        }
        .overlay(alignment: key.corner < 0 ? .bottomLeading : .bottomTrailing) {
            if key.corner != 0 {
                if let symbol = key.symbol { Image(systemName: symbol).font(.system(size: 22)).padding(EdgeInsets(top: 0, leading: look.inset, bottom: look.iconFoot, trailing: look.inset)) } else {
                    Text(verbatim: key.text).font(.system(size: key.fontSize)).lineLimit(1).fixedSize().alignmentGuide(.bottom) { [look] in $0[.firstTextBaseline] + look.foot }.padding(.horizontal, look.inset)
                }
            }
        }
        .foregroundStyle(ink)
    }
    private func line(_ text: String, _ size: CGFloat, at line: CGFloat) -> some View { Text(verbatim: text).font(.system(size: size)).fixedSize().alignmentGuide(.top) { $0[.firstTextBaseline] - line }.frame(height: key.face.height, alignment: .top) }
}
/// Above the keys: undo, redo and paste, and in the middle what the word could be.
struct PadBar: View {
    let editing: TextEditing, traits: KeyboardTraits
    var body: some View {
        ZStack {
            if !traits.usesGlass {
                HStack(spacing: 0) {
                    // The app's own undo is not known here.
                    Image(systemName: "arrow.uturn.backward").foregroundStyle(Color.primary.opacity(0.44)).accessibilityLabel("Undo").frame(width: 45)
                    Image(systemName: "arrow.uturn.forward").foregroundStyle(Color.primary.opacity(0.44)).accessibilityLabel("Redo").frame(width: 45)
                    Button { editing.perform(.paste) } label: { Image(systemName: "doc.on.clipboard").accessibilityLabel("Paste").frame(width: 45, height: PadKeyboard.barHeight).contentShape(Rectangle()) }.buttonStyle(.plain)
                    Spacer()
                }
                .font(.system(size: 20)).padding(.leading, 12.5)
            }
            Suggestions(editing: editing, offersPasswords: traits.isSecure || traits.kind == .email, usesGlass: traits.usesGlass, lineHeight: 34.5).offset(y: traits.usesGlass ? 0 : -3).frame(width: traits.padWidth.map { $0 - 2 * PadKeyboard.look($0).side })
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
