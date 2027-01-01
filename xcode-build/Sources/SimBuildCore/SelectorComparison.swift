import Foundation

/// Makes `action == @selector(copy:)` in Objective-C sources compare names, as it does on Apple's systems.
///
/// There every selector exists once, so comparing addresses is enough. libobjc2 keeps one record for each name and list of
/// argument types, and the same name from UIKit and from the app can be two of them. `sel_isEqual` compares the names.
/// Comparisons of two variables stay as they are, since a look at the text doesn't tell that they hold selectors.
public enum SelectorComparison {
    /// The changed text, with every line where it was, or nil when there is nothing to change.
    public static func rewrite(_ text: String) -> String? {
        guard text.contains("@selector") else { return nil }
        let bytes = Array(text.utf8)
        let code = codeOnly(bytes)
        var result: [UInt8] = [], copied = 0, index = 0
        while index + 1 < code.count {
            defer { index += 1 }
            guard code[index + 1] == ascii("="), code[index] == ascii("=") || code[index] == ascii("!"),
                  index + 2 >= code.count || code[index + 2] != ascii("="), index == 0 || !"=!<>".utf8.contains(code[index - 1]),
                  let left = operand(before: index, in: code), left.lowerBound >= copied,
                  let right = operand(after: index + 2, in: code),
                  isSelector(code[left]) || isSelector(code[right]) else { continue }
            result += bytes[copied..<left.lowerBound]
            result += Array((code[index] == ascii("!") ? "!" : "") .utf8) + Array("sel_isEqual(".utf8) + bytes[left]
            // What stands around the operator may hold comments and line ends.
            result += bytes[left.upperBound..<index] + [ascii(",")] + bytes[(index + 2)..<right.upperBound] + [ascii(")")]
            copied = right.upperBound
            index = right.upperBound - 1
        }
        guard copied > 0 else { return nil }
        return String(decoding: result + bytes[copied...], as: UTF8.self)
    }

    private static func ascii(_ character: Unicode.Scalar) -> UInt8 { UInt8(ascii: character) }

    private static func isSelector(_ code: ArraySlice<UInt8>) -> Bool { code.starts(with: "@selector".utf8) }

    private static func isWord(_ byte: UInt8) -> Bool {
        (48...57).contains(byte) || (65...90).contains(byte) || (97...122).contains(byte) || byte == ascii("_") || byte == ascii("$") || byte >= 128
    }

    private static func isSpace(_ byte: UInt8) -> Bool { byte == 32 || (9...13).contains(byte) }

    /// The same length, with spaces in place of comments and of what stands between quotes.
    private static func codeOnly(_ bytes: [UInt8]) -> [UInt8] {
        var code = bytes, index = 0
        func blank(_ range: Range<Int>) { for place in range where !isSpace(code[place]) { code[place] = 32 } }
        while index < bytes.count {
            let next = index + 1 < bytes.count ? bytes[index + 1] : 0
            let start = index
            if bytes[index] == ascii("/"), next == ascii("/") {
                while index < bytes.count, bytes[index] != 10 { index += 1 }
                blank(start..<index)
            } else if bytes[index] == ascii("/"), next == ascii("*") {
                index += 2
                while index < bytes.count, !(bytes[index] == ascii("/") && bytes[index - 1] == ascii("*") && index > start + 2) { index += 1 }
                index = min(index + 1, bytes.count)
                blank(start..<index)
            } else if bytes[index] == ascii("\"") || (bytes[index] == ascii("'") && (index == 0 || !isWord(bytes[index - 1]))) {
                index += 1
                // An apostrophe in the text of an #error has no partner on its line.
                while index < bytes.count, bytes[index] != bytes[start], bytes[index] != 10 { index += bytes[index] == ascii("\\") ? 2 : 1 }
                blank(min(start + 1, bytes.count)..<min(index, bytes.count))
                index = min(index + 1, bytes.count)
            } else {
                index += 1
            }
        }
        return code
    }

    /// A name, a call, a message in brackets or a chain of them such as `self.item.action`, which ends before `end`.
    private static func operand(before end: Int, in code: [UInt8]) -> Range<Int>? {
        var last = end
        while last > 0, isSpace(code[last - 1]) { last -= 1 }
        var start = last
        while start > 0 {
            let byte = code[start - 1]
            if byte == ascii(")") || byte == ascii("]") {
                guard let open = opening(of: start - 1, in: code) else { return nil }
                // `if (…) x == …`: brackets right before a name belong to it only as a cast.
                if start < last, isWord(code[start]) || code[start] == ascii("@") || code[start] == ascii("[") && byte == ascii(")") {
                    guard code[(open + 1)..<(start - 1)].filter({ !isSpace($0) }) == Array("SEL".utf8) else { break }
                    start = open
                    break
                }
                start = open
            } else if isWord(byte) {
                guard start == last || !isWord(code[start]) else { break }
                var word = start - 1
                while word > 0, isWord(code[word - 1]) { word -= 1 }
                let name = String(decoding: code[word..<start], as: UTF8.self)
                if ["return", "case", "else", "do"].contains(name) { break }
                start = word
                if start > 0, code[start - 1] == ascii("@") { start -= 1; break }
            } else if byte == ascii(".") {
                start -= 1
                continue
            } else if byte == ascii(">"), start > 1, code[start - 2] == ascii("-") {
                start -= 2
                continue
            } else {
                break
            }
            // Only a dot or an arrow continues past a space.
            var before = start
            while before > 0, isSpace(code[before - 1]) { before -= 1 }
            let joins = before > 0 && (code[before - 1] == ascii(".") || before > 1 && code[before - 1] == ascii(">") && code[before - 2] == ascii("-"))
            if before < start { if joins { start = before } else { break } }
        }
        // `*place == …` reads through a pointer, unless something is multiplied, which selectors aren't.
        if start < last, start > 0, code[start - 1] == ascii("*"), start == 1 || !isWord(code[start - 2]) { start -= 1 }
        return start < last ? start..<last : nil
    }

    private static func operand(after begin: Int, in code: [UInt8]) -> Range<Int>? {
        var index = begin
        while index < code.count, isSpace(code[index]) { index += 1 }
        let start = index
        if index < code.count, code[index] == ascii("*") || code[index] == ascii("@") { index += 1 }
        var isComplete = false
        while index < code.count {
            let byte = code[index]
            if byte == ascii("(") || byte == ascii("[") {
                guard let close = closing(of: index, in: code) else { return nil }
                let isCast = byte == ascii("(") && !isComplete && code[(index + 1)..<close].filter { !isSpace($0) } == Array("SEL".utf8)
                index = close + 1
                if isCast { while index < code.count, isSpace(code[index]) { index += 1 } } else { isComplete = true }
            } else if isWord(byte), !isComplete {
                while index < code.count, isWord(code[index]) { index += 1 }
                isComplete = true
            } else if byte == ascii("."), isComplete {
                index += 1; isComplete = false
            } else if byte == ascii("-"), isComplete, index + 1 < code.count, code[index + 1] == ascii(">") {
                index += 2; isComplete = false
            } else {
                break
            }
        }
        return isComplete ? start..<index : nil
    }

    private static func opening(of close: Int, in code: [UInt8]) -> Int? {
        var depth = 0, index = close
        while index >= 0 {
            if code[index] == ascii(")") || code[index] == ascii("]") { depth += 1 }
            if code[index] == ascii("(") || code[index] == ascii("[") { depth -= 1; if depth == 0 { return index } }
            index -= 1
        }
        return nil
    }

    private static func closing(of open: Int, in code: [UInt8]) -> Int? {
        var depth = 0
        for index in open..<code.count {
            if code[index] == ascii("(") || code[index] == ascii("[") { depth += 1 }
            if code[index] == ascii(")") || code[index] == ascii("]") { depth -= 1; if depth == 0 { return index } }
        }
        return nil
    }
}
