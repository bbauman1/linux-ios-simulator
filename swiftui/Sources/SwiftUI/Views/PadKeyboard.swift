import Foundation

/// The keyboard of an iPad, measured on an 11-inch one with iOS 18.0.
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
        /// The lowest row of other kinds: where the two signs and the last key begin for email and Twitter, and all keys for links.
        let email: [CGFloat], twitter: [CGFloat], url: [CGFloat]
        var hasIcons = false
    }
    static func look(_ width: CGFloat, usesGlass: Bool = false) -> Look { width > 1040 ? (usesGlass ? glassSideways : sideways) : usesGlass ? glassUpright : upright }
    private static let upright = Look(width: 834, height: 285, edges: [
        [5, 74.5, 142.5, 211.5, 279, 348, 416, 485, 553, 621.5, 689.5, 758.5, 829], [5, 102, 170, 238, 305.5, 373.5, 441.5, 509.5, 577.5, 645, 713, 829],
        [5, 127.5, 194.5, 261.5, 328, 395, 462, 529, 596, 663, 729.5, 829], [5, 74.5, 144, 213.5, 621, 725, 829]],
        tops: [7, 73, 137, 201], heights: [62, 60, 60, 60], gap: 5, below: 4, letter: 22, hint: 14, name: 15, mark: 20, letterLine: 47, hintLine: 20, markLines: (25.5, 44), inset: 7, foot: 8.5, iconFoot: 5, side: 185, email: [586, 655.5, 725], twitter: [586, 655.5, 725], url: [5, 110, 214.5, 284.5, 354.5, 424.5, 494, 601, 724.5, 829])
    private static let sideways = Look(width: 1210, height: 373, edges: [
        [7, 125.5, 221.5, 317.5, 413, 509, 605, 701, 797, 892.5, 988.5, 1084.5, 1203], [7, 159, 255, 351, 447, 542.5, 638.5, 734.5, 830.5, 926.5, 1022, 1203],
        [7, 202.5, 299, 394, 490.5, 586, 682.5, 778, 874, 969.5, 1065, 1203], [7, 105, 202.5, 300.5, 932, 1067.5, 1203]],
        tops: [10, 96, 182, 268], heights: [79, 79, 79, 79], gap: 7, below: 3.5, letter: 27, hint: 18, name: 19, mark: 29, letterLine: 59.5, hintLine: 25, markLines: (35.5, 57), inset: 10, foot: 13.5, iconFoot: 9.5, side: 222, email: [872, 969.5, 1067.5], twitter: [872, 969.5, 1067.5], url: [7, 159, 311, 413, 513.5, 615.5, 717.5, 869, 1051, 1203])
    /// The same on iOS 27.2, where the special keys have icons.
    private static let glassUpright = Look(width: 834, height: 285, edges: [
        [4, 86.5, 152.5, 219, 285, 351, 417, 483, 549, 615, 681.5, 747.5, 830],
        [4, 106.5, 172.5, 238.5, 304.5, 370.5, 437, 503, 569, 635, 701, 830],
        [4, 136, 202, 268.5, 334.5, 400.5, 466.5, 532.5, 598.5, 665, 731, 830],
        [4, 73.5, 143.5, 213, 632, 731, 830]],
        tops: [7, 71.5, 136, 201], heights: [64.5, 64.5, 64.5, 64.5], gap: 5, below: 8, letter: 22, hint: 14, name: 15, mark: 20, letterLine: 47, hintLine: 20, markLines: (25.5, 44), inset: 7, foot: 8.5, iconFoot: 5, side: 185, email: [586, 656, 725.5], twitter: [593, 663, 732.5], url: [4, 108.5, 213, 291.5, 370.5, 449, 527.5, 632, 731, 830], hasIcons: true)
    private static let glassSideways = Look(width: 1210, height: 373, edges: [
        [8, 127.5, 223, 318.5, 414, 509.5, 605, 700.5, 796, 891.5, 987, 1082.5, 1202],
        [8, 156, 251.5, 347, 442.5, 538, 633.5, 729, 824.5, 920, 1015.5, 1202],
        [8, 199, 294.5, 390, 485.5, 581, 676.5, 772, 867.5, 963, 1058.5, 1202],
        [8, 103.5, 199, 295, 930.5, 1066, 1202]],
        tops: [10, 96, 181.5, 267.5], heights: [86, 85.5, 86, 85.5], gap: 7, below: 11, letter: 27, hint: 18, name: 19, mark: 29, letterLine: 59.5, hintLine: 25, markLines: (35.5, 57), inset: 10, foot: 13.5, iconFoot: 9.5, side: 222, email: [867.5, 963, 1058.5], twitter: [867.5, 963, 1058.5], url: [8, 151.5, 295, 418, 541, 664, 787, 930.5, 1066, 1202], hasIcons: true)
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
        let isLetters = page == 0, kind = traits.kind, icons = look.hasIcons, returnKey = kind == .web && traits.returnKey == .return ? SubmitLabel.go : traits.returnKey, title = returnKey.title
        var delete = special("delete", .delete, text: "delete", symbol: icons ? "delete.left" : nil, row: 0, at: 11), submit = special(title, .submit, text: title, symbol: icons ? returnKey.symbol : nil, row: 1, at: 10)
        delete.identifier = "delete"
        submit.identifier = title.capitalized
        submit.look = !canSubmit ? .off : [.done, .go, .send, .join, .route, .search].contains(returnKey) ? .accent : .dark
        var result = [special("Tab", .tab, text: "tab", symbol: icons ? "arrow.right.to.line" : nil, row: 0, at: 0), delete, submit]
        // The last two keys of the third row, with two signs of the same size.
        let pair = zip(letters(",.", row: 2, from: 8), ["!,", "?."]).map { key, both in var key = key; key.text = both; key.hasTwoSigns = true; return key }
        if isLetters {
            var lock = special("Caps Lock", .lock, text: "caps lock", symbol: icons ? (isLocked ? "capslock.fill" : "capslock") : nil, row: 1, at: 0)
            lock.identifier = "caps-lock"
            if isLocked { lock.look = .light }
            result.append(lock)
            let cased = { (keys: String) in isCapital ? keys.uppercased() : keys }, isOn = isCapital && !isLocked
            for index in [0, 10] {
                var shift = special("shift", .shift, text: "shift", symbol: icons ? (isOn ? "shift.fill" : "shift") : nil, row: 2, at: index)
                if isOn { shift.look = .light }
                if (index == 0) == icons { shift.identifier = "shift" }
                result.append(shift)
            }
            result += letters(cased("qwertyuiop"), hints: "1234567890", row: 0) + letters(cased("asdfghjkl"), hints: "@#$&*()'\"", row: 1) + letters(cased("zxcvbnm"), hints: "%-+=/;:", row: 2)
            switch kind {
            case .email: result += letters("@.", hints: ",?", row: 2, from: 8)
            case .url: result += letters(",.", hints: "!?", row: 2, from: 8)
            default: result += isShifted && !isLocked ? letters("!?", row: 2, from: 8) : pair
            }
        } else {
            let isNumbers = page == 1
            // The app's own undo is not known here.
            var undo = special(isNumbers ? "Undo" : "Redo", .none, text: isNumbers ? "undo" : "redo", symbol: icons ? (isNumbers ? "arrow.uturn.backward" : "arrow.uturn.forward") : nil, row: 1, at: 0)
            undo.isFaint = true
            result.append(undo)
            result += letters("1234567890", row: 0)
            if isNumbers { result += letters("@#$&*()'\"", hints: "€£¥_^[]{}", row: 1) + letters("%-+=/;:", hints: "§|~…\\<>", row: 2) + pair } else { result += letters("€£¥_^[]{}", row: 1) + letters("§|~…\\<>!?", row: 2) }
            for index in [0, 10] { result.append(special(isNumbers ? "symbols" : "numbers", .page(3 - page), text: isNumbers ? "#+=" : "123", row: 2, at: index)) }
        }
        return result + lowest
    }
    /// The lowest row. Which keys it has depends on what the text is for.
    private var lowest: [KeyboardKey] {
        let isLetters = page == 0, kind = traits.kind, icons = look.hasIcons, edges = look.edges[3], end = edges[6]
        var result: [KeyboardKey] = [], x = edges[0]
        func add(_ label: String, _ action: KeyboardKey.Action, text: String = "", symbol: String? = nil, to: CGFloat, corner: Int = 0, identifier: String? = nil) {
            var new = key(label, action, row: 3, x, to)
            (new.text, new.symbol, new.corner, new.identifier) = (text, symbol, corner, identifier)
            if corner != 0 { (new.look, new.fontSize) = (.dark, look.name) }
            result.append(new)
            x = to
        }
        func smile(_ to: CGFloat) { add("Emoji", .none, symbol: "face.smiling", to: to, corner: -1) }
        func more(_ to: CGFloat, _ corner: Int) { add(isLetters ? "numbers" : "letters", .page(isLetters ? 1 : 0), text: isLetters ? ".?123" : "ABC", to: to, corner: corner, identifier: "more") }
        func mic(_ to: CGFloat, _ corner: Int = -1) { add("Dictate", .none, symbol: "mic", to: to, corner: corner, identifier: "dictation") }
        func space(_ to: CGFloat) { add("space", .insert(" "), to: to) }
        func sign(_ text: String, _ to: CGFloat) { add(text, .insert(text), text: text, to: to) }
        func hide() { add("Hide keyboard", .hide, symbol: "keyboard.chevron.compact.down", to: end, corner: 1) }
        if kind == .url, isLetters, !traits.isSecure {
            smile(look.url[1]); more(look.url[2], -1)
            for (index, text) in [":", "/", "_", "-", ".com"].enumerated() { sign(text, look.url[3 + index]) }
            more(look.url[8], 1); hide()
            return result
        }
        if traits.isSecure || traits.isNumeric { more(edges[2], -1) } else if kind == .punctuation { more(edges[1], -1); mic(edges[icons ? 3 : 2]) } else {
            smile(edges[1]); more(edges[2], -1)
            if kind != .url, kind != .email || icons { mic(edges[3], kind == .email && !isLetters ? 1 : -1) }
        }
        if kind == .email || kind == .twitter, !traits.isSecure {
            if isLetters {
                let at = kind == .email ? look.email : look.twitter
                space(at[0]); sign(kind == .email ? "_" : "@", at[1]); sign(kind == .email ? "-" : "#", at[2])
            } else { space(edges[5]) }
        } else { space(edges[4]); more(edges[5], 1) }
        hide()
        return result
    }
}
struct PadKeyFace: View {
    let key: KeyboardKey, look: PadKeyboard.Look, fill: Color, ink: Color, usesGlass: Bool
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: usesGlass ? 10 : 6), large = look.letter * scale(isSmall: false), small = look.letter * scale(isSmall: true)
        ZStack {
            if !usesGlass { shape.fill(Color.adaptive(0x87898E, 0x1A1A1A)).offset(y: 1) }
            shape.fill(fill)
        }
        .overlay(alignment: .top) {
            if key.corner != 0 { EmptyView() } else if key.hasTwoSigns {
                line(String(key.text.prefix(1)), look.mark, at: look.markLines.0); line(String(key.text.suffix(1)), look.mark, at: look.markLines.1)
            } else if key.hint.isEmpty { line(key.text, large, at: key.face.height / 2 + large * 0.35) } else {
                line(key.hint, look.hint, at: look.hintLine).foregroundStyle(Color.adaptive(0xBFBFBF, 0xA0A0A5)); line(key.text, small, at: look.letterLine - (usesGlass ? 0.5 : look.width > 1040 ? 0 : 1.5))
            }
        }
        .overlay(alignment: key.corner < 0 ? .bottomLeading : .bottomTrailing) {
            if key.corner != 0 {
                if let symbol = key.symbol { Image(systemName: symbol).font(.system(size: 22)).padding(EdgeInsets(top: 0, leading: look.inset, bottom: look.iconFoot, trailing: look.inset)) } else {
                    Text(verbatim: key.text).font(.system(size: key.fontSize)).lineLimit(1).fixedSize().alignmentGuide(.bottom) { [look] in $0[.firstTextBaseline] + look.foot }.padding(.horizontal, look.inset)
                }
            }
        }
        .foregroundStyle(ink.opacity(key.isFaint ? (usesGlass ? 0.12 : 0.32) : 1))
    }
    /// How large Apple draws what a key writes, against a capital of iOS 18.0. `isSmall`: with another sign above it.
    private func scale(isSmall: Bool) -> CGFloat {
        guard key.text.count == 1, let first = key.text.unicodeScalars.first else { return 0.85 }  // .com
        switch first {
        case "a"..."z": return usesGlass ? 1 : 1.13
        case "A"..."Z": return usesGlass ? 0.96 : 1.02
        case "0"..."9": return usesGlass ? 0.98 : 1.09
        default: return !isSmall ? 1.09 : usesGlass ? 0.92 : 0.88
        }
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
            if traits.isSecure || !traits.isNumeric { Suggestions(editing: editing, offersPasswords: traits.isSecure, usesGlass: traits.usesGlass, lineHeight: 34.5).offset(y: traits.usesGlass ? 0 : -3).frame(width: traits.padWidth.map { $0 - 2 * PadKeyboard.look($0).side }) }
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
            Suggestions(editing: editing, offersPasswords: traits.isSecure, usesGlass: true).offset(y: -3.33).frame(width: 375, height: 42.5)
                .background(Color.adaptive(0xE4E4E6, 0x3A3A3C), in: RoundedRectangle(cornerRadius: 10))
            Image(systemName: "mic").frame(width: 60.5).accessible { $0.element = .combineChildren; $0.role = "button"; $0.label = "Dictation"; $0.identifier = "assistantDictation" }
        }
        .font(.system(size: 20)).frame(height: 49.5)
        .background { RoundedRectangle(cornerRadius: 11).fill(Color.adaptive(0xF5F5F7, 0x2C2C2E)).shadow(color: .black.opacity(0.15), radius: 12, y: 2) }
        .contentShape(Rectangle()).interactive { $0.onTap = {} }
    }
}
