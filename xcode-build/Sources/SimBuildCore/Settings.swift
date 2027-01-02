import Foundation

/// The build being configured. Conditional settings such as
/// `FOO[sdk=iphonesimulator*][arch=x86_64]` are matched against this.
public struct SettingsContext: Sendable {
    public var sdk: String
    public var arch: String
    public var configuration: String
    public var variant: String

    public init(sdk: String = "iphonesimulator", arch: String = hostArchitecture,
                configuration: String = "Debug", variant: String = "normal") {
        self.sdk = sdk
        self.arch = arch
        self.configuration = configuration
        self.variant = variant
    }

    func matches(_ conditions: [SettingCondition]) -> Bool {
        conditions.allSatisfy { condition in
            let value: String
            switch condition.parameter {
            case "sdk": value = sdk
            case "arch": value = arch
            case "config": value = configuration
            case "variant": value = variant
            default: return false
            }
            return glob(condition.pattern, matches: value)
        }
    }
}

public let hostArchitecture: String = {
    #if arch(arm64)
    return "arm64"
    #else
    return "x86_64"
    #endif
}()

public struct SettingCondition: Equatable, Sendable {
    public var parameter: String
    public var pattern: String
}

public struct SettingAssignment: Equatable, Sendable {
    public var name: String
    public var conditions: [SettingCondition]
    public var value: String

    public init(name: String, conditions: [SettingCondition] = [], value: String) {
        self.name = name
        self.conditions = conditions
        self.value = value
    }

    /// Splits `NAME[sdk=x*][arch=y]` (or `NAME[sdk=x*,arch=y]`) into its name and conditions.
    public init(key: String, value: String) {
        guard let bracket = key.firstIndex(of: "[") else {
            self.init(name: key.trimmed, value: value)
            return
        }
        let conditions = key[bracket...]
            .split(whereSeparator: { $0 == "[" || $0 == "]" || $0 == "," })
            .compactMap { (part: Substring) -> SettingCondition? in
                guard let equals = part.firstIndex(of: "=") else { return nil }
                return SettingCondition(parameter: String(part[..<equals]).trimmed,
                                        pattern: String(part[part.index(after: equals)...]).trimmed)
            }
        self.init(name: String(key[..<bracket]).trimmed, conditions: conditions, value: value)
    }
}

/// One layer of settings. Later assignments win, as in Xcode.
public struct SettingsTable: Sendable {
    public var assignments: [SettingAssignment]

    public init(_ assignments: [SettingAssignment] = []) { self.assignments = assignments }

    /// Plain values, with keys that may carry conditions. Unconditional keys are applied first so
    /// that a conditional value in the same dictionary wins.
    public init(_ dictionary: [String: String]) {
        assignments = dictionary.keys.sorted().map { (key: String) -> SettingAssignment in
            SettingAssignment(key: key, value: dictionary[key] ?? "")
        }
    }
}

/// Resolves settings through a stack of layers, lowest precedence first.
public final class SettingsScope {
    public let context: SettingsContext
    /// Matching values for each name, lowest precedence first.
    private var chains: [String: [String]] = [:]
    /// Settings that hold one path or word even when it has spaces in it.
    private var scalars: Set<String>
    private var cache: [String: String] = [:]

    public init(context: SettingsContext, layers: [SettingsTable], scalars: Set<String> = []) {
        self.context = context
        self.scalars = scalars
        for layer in layers {
            for assignment in layer.assignments where context.matches(assignment.conditions) {
                chains[assignment.name, default: []].append(assignment.value)
            }
        }
    }

    public var names: [String] { chains.keys.sorted() }

    /// Adds a value above everything else.
    public func set(_ name: String, _ value: String, scalar: Bool = false) {
        chains[name, default: []].append(value)
        if scalar { scalars.insert(name) }
        cache.removeAll()
    }

    public func isDefined(_ name: String) -> Bool { chains[name] != nil }

    public func string(_ name: String) -> String {
        if let cached = cache[name] { return cached }
        guard let chain = chains[name] else { return "" }
        let value = evaluate(name, chain: chain, level: chain.count - 1, depth: 0)
        cache[name] = value
        return value
    }

    public func bool(_ name: String, default defaultValue: Bool = false) -> Bool {
        let value = string(name)
        return value.isEmpty ? defaultValue : ["YES", "TRUE", "1"].contains(value.uppercased())
    }

    public func list(_ name: String) -> [String] {
        guard let chain = chains[name] else { return [] }
        return evaluateList(name, chain: chain, level: chain.count - 1, depth: 0)
    }

    /// Expands setting references inside arbitrary text, such as a path in a project file.
    public func expand(_ text: String) -> String {
        expand(text, current: nil, depth: 0)
    }

    // MARK: Evaluation

    private struct Current {
        var name: String
        var chain: [String]
        var level: Int
    }

    private static let maximumDepth = 64

    private func evaluate(_ name: String, chain: [String], level: Int, depth: Int) -> String {
        guard level >= 0, depth < Self.maximumDepth else { return "" }
        return expand(chain[level], current: Current(name: name, chain: chain, level: level), depth: depth + 1)
    }

    private func evaluateList(_ name: String, chain: [String], level: Int, depth: Int) -> [String] {
        guard level >= 0, depth < Self.maximumDepth else { return [] }
        let current = Current(name: name, chain: chain, level: level)
        return splitWords(chain[level]).flatMap { word -> [String] in
            // A word that is only a reference to another list contributes all of that list's items.
            if let body = wholeReference(word) {
                let reference = expand(body, current: current, depth: depth + 1)
                if reference.contains(":") {
                    return splitWords(self.reference(reference, current: current, depth: depth))
                }
                if reference == "inherited" || reference == name {
                    return evaluateList(name, chain: chain, level: level - 1, depth: depth + 1)
                }
                if scalars.contains(reference) {
                    let value = string(reference)
                    return value.isEmpty ? [] : [value]
                }
                guard let other = chains[reference] else { return [] }
                return evaluateList(reference, chain: other, level: other.count - 1, depth: depth + 1)
            }
            let value = expand(word, current: current, depth: depth + 1)
            return value.isEmpty ? [] : [value]
        }
    }

    /// `X` for `$(X)` or `${X}` when that is the entire word.
    private func wholeReference(_ word: String) -> String? {
        guard let first = word.first, first == "$", word.count > 3 else { return nil }
        let characters = Array(word)
        let open = characters[1]
        guard open == "(" || open == "{" else { return nil }
        let close: Character = open == "(" ? ")" : "}"
        var nesting = 0
        for index in 1..<characters.count {
            if characters[index] == open { nesting += 1 }
            if characters[index] == close { nesting -= 1 }
            if nesting == 0 { return index == characters.count - 1 ? String(characters[2..<index]) : nil }
        }
        return nil
    }

    private func expand(_ text: String, current: Current?, depth: Int) -> String {
        guard text.contains("$"), depth < Self.maximumDepth else { return text }
        let characters = Array(text)
        var result = ""
        var index = 0
        while index < characters.count {
            let character = characters[index]
            guard character == "$", index + 1 < characters.count else {
                result.append(character)
                index += 1
                continue
            }
            let next = characters[index + 1]
            if next == "(" || next == "{" {
                let close: Character = next == "(" ? ")" : "}"
                var nesting = 0
                var end = index + 1
                while end < characters.count {
                    if characters[end] == next { nesting += 1 }
                    if characters[end] == close { nesting -= 1; if nesting == 0 { break } }
                    end += 1
                }
                guard end < characters.count else {
                    result.append(contentsOf: String(characters[index...]))
                    return result
                }
                let body = expand(String(characters[(index + 2)..<end]), current: current, depth: depth + 1)
                result += reference(body, current: current, depth: depth)
                index = end + 1
            } else if next.isLetter || next == "_" {
                var end = index + 1
                while end < characters.count, characters[end].isLetter || characters[end].isNumber || characters[end] == "_" { end += 1 }
                result += reference(String(characters[(index + 1)..<end]), current: current, depth: depth)
                index = end
            } else if next == "$" {
                result.append("$")
                index += 2
            } else {
                result.append(character)
                index += 1
            }
        }
        return result
    }

    private func reference(_ body: String, current: Current?, depth: Int) -> String {
        var name = body
        var operators: [String] = []
        if let colon = body.firstIndex(of: ":") {
            name = String(body[..<colon])
            let tail = String(body[body.index(after: colon)...])
            // `default=` takes the rest of the text, which can hold a colon itself.
            if let range = tail.range(of: "default=") {
                operators = tail[..<range.lowerBound].split(separator: ":").map(String.init)
                operators.append(String(tail[range.lowerBound...]))
            } else {
                operators = tail.split(separator: ":").map(String.init)
            }
        }
        var value: String
        if let current, name == "inherited" || name == current.name {
            value = evaluate(current.name, chain: current.chain, level: current.level - 1, depth: depth + 1)
        } else if let chain = chains[name] {
            value = evaluate(name, chain: chain, level: chain.count - 1, depth: depth + 1)
        } else {
            value = ""
        }
        for op in operators { value = apply(op, to: value) }
        return value
    }

    private func apply(_ op: String, to value: String) -> String {
        let path = value as NSString
        switch op {
        case "lower": return value.lowercased()
        case "upper": return value.uppercased()
        case "rfc1034identifier": return rfc1034Identifier(value)
        case "c99extidentifier", "identifier": return c99Identifier(value)
        case "quote": return shellQuote(value)
        case "dir": return path.deletingLastPathComponent.isEmpty ? "./" : path.deletingLastPathComponent + "/"
        case "file": return path.lastPathComponent
        case "base": return (path.lastPathComponent as NSString).deletingPathExtension
        case "suffix": return path.pathExtension.isEmpty ? "" : "." + path.pathExtension
        case "standardizepath": return standardize(value)
        case "not": return ["YES", "TRUE", "1"].contains(value.uppercased()) ? "NO" : "YES"
        default:
            if op.hasPrefix("default=") { return value.isEmpty ? String(op.dropFirst("default=".count)) : value }
            if op.hasPrefix("dir=") { return (String(op.dropFirst(4)) as NSString).appendingPathComponent(path.lastPathComponent) }
            if op.hasPrefix("suffix=") { return path.deletingPathExtension + String(op.dropFirst(7)) }
            if op.hasPrefix("base=") {
                let name = String(op.dropFirst(5)) + (path.pathExtension.isEmpty ? "" : "." + path.pathExtension)
                return (path.deletingLastPathComponent as NSString).appendingPathComponent(name)
            }
            return value
        }
    }
}

// MARK: - Text helpers

func glob(_ pattern: String, matches value: String) -> Bool {
    let p = Array(pattern), v = Array(value)
    var pi = 0, vi = 0, star = -1, mark = 0
    while vi < v.count {
        if pi < p.count, p[pi] == "?" || (p[pi] == v[vi] && p[pi] != "*") { pi += 1; vi += 1 }
        else if pi < p.count, p[pi] == "*" { star = pi; mark = vi; pi += 1 }
        else if star >= 0 { pi = star + 1; mark += 1; vi = mark }
        else { return false }
    }
    while pi < p.count, p[pi] == "*" { pi += 1 }
    return pi == p.count
}

/// Splits like a shell: whitespace separates words, quotes and backslashes group them. Spaces
/// inside `$(...)` do not split.
public func splitWords(_ text: String) -> [String] {
    // Most lists are plain words, and looking at every character of them as Unicode is slow.
    if text.utf8.allSatisfy({ $0 < 0x80 && $0 != UInt8(ascii: "\\") && $0 != UInt8(ascii: "\"") && $0 != UInt8(ascii: "'") && $0 != UInt8(ascii: "$") }) {
        return text.utf8.split { $0 == 0x20 || (0x09...0x0D).contains($0) }.map { String(Substring($0)) }
    }
    var words: [String] = []
    var word = ""
    var inWord = false
    var quote: Character?
    var nesting = 0
    var previous: Character = " "
    var iterator = text.makeIterator()
    while let character = iterator.next() {
        defer { previous = character }
        if let open = quote {
            if character == open { quote = nil }
            else if character == "\\", open == "\"" {
                if let escaped = iterator.next() { word.append(escaped) }
            } else { word.append(character) }
            continue
        }
        if character == "\\" {
            if let escaped = iterator.next() { word.append(escaped); inWord = true }
        } else if nesting == 0, character == "\"" || character == "'" {
            quote = character
            inWord = true
        } else if character.isWhitespace, nesting == 0 {
            if inWord { words.append(word); word = ""; inWord = false }
        } else {
            if (character == "(" || character == "{"), previous == "$" || nesting > 0 { nesting += 1 }
            if (character == ")" || character == "}"), nesting > 0 { nesting -= 1 }
            word.append(character)
            inWord = true
        }
    }
    if inWord { words.append(word) }
    return words
}

/// Joins the items of a project file's array value so that `splitWords` gives them back.
func joinWords(_ words: [String]) -> String {
    words.map { word in
        if word.contains("\"") || word.contains("'") || word.contains("\\") { return word }
        guard word.contains(where: \.isWhitespace) else { return word }
        return "\"\(word)\""
    }.joined(separator: " ")
}

public func shellQuote(_ text: String) -> String {
    func isSafe(_ byte: UInt8) -> Bool {
        switch byte {
        case UInt8(ascii: "a")...UInt8(ascii: "z"), UInt8(ascii: "A")...UInt8(ascii: "Z"), UInt8(ascii: "0")...UInt8(ascii: "9"),
             UInt8(ascii: "_"), UInt8(ascii: "-"), UInt8(ascii: "."), UInt8(ascii: "/"), UInt8(ascii: "="), UInt8(ascii: ":"),
             UInt8(ascii: ","), UInt8(ascii: "+"), UInt8(ascii: "@"), UInt8(ascii: "%"): true
        default: false
        }
    }
    if !text.isEmpty, text.utf8.allSatisfy(isSafe) { return text }
    return "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'"
}

func c99Identifier(_ text: String) -> String {
    var result = String(text.map { ($0.isLetter || $0.isNumber || $0 == "_") ? $0 : "_" })
    if let first = result.first, first.isNumber { result = "_" + result.dropFirst() }
    return result
}

func rfc1034Identifier(_ text: String) -> String {
    String(text.map { ($0.isASCII && ($0.isLetter || $0.isNumber)) || $0 == "." || $0 == "-" ? $0 : "-" })
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var lastPathComponent: String { (self as NSString).lastPathComponent }
    var deletingLastPathComponent: String { (self as NSString).deletingLastPathComponent }
    var pathExtension: String { (self as NSString).pathExtension.lowercased() }
    var deletingPathExtension: String { (self as NSString).deletingPathExtension }
    func appending(path: String) -> String {
        if path.isEmpty || path == "." { return self }
        return hasSuffix("/") ? self + path : self + "/" + path
    }
}

/// Removes `.`, `..` and doubled slashes without touching the disk.
public func standardize(_ path: String) -> String {
    let absolute = path.hasPrefix("/")
    var parts: [Substring] = []
    for part in path.split(separator: "/") where part != "." {
        if part == "..", let last = parts.last, last != ".." { parts.removeLast() }
        else if part == "..", absolute { continue }
        else { parts.append(part) }
    }
    let joined = parts.joined(separator: "/")
    return absolute ? "/" + joined : (joined.isEmpty ? "." : joined)
}

func absolute(_ path: String, relativeTo base: String) -> String {
    standardize(path.hasPrefix("/") ? path : base.appending(path: path))
}
