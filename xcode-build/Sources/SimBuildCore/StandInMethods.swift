import Foundation

/// The methods of a finished library's Objective-C classes, read from its headers. Each answers with zero, NO or nil, which Swift takes for
/// something empty too: a text, a list or an object that does nothing. Without them, the first call would stop the app.
struct HeaderMethods {
    private struct Method { var head: String, selector: String, body: String }
    private var classes: [String: [Method]] = [:], categories: [(name: String, category: String, methods: [Method])] = []
    private var adopted: [String: [String]] = [:], protocols: [String: (methods: [Method], parents: [String])] = [:], parents: [String: String] = [:]

    /// Apple's classes do something in these that matters.
    private static let inherited: Set<String> = ["init", "initWithFrame:", "initWithCoder:", "initWithNibName:bundle:", "initWithStyle:reuseIdentifier:", "new", "alloc", "dealloc", "copy", "mutableCopy",
        "description", "debugDescription", "hash", "isEqual:", "encodeWithCoder:", "load", "initialize", "class", "superclass", "self", "layoutSubviews", "drawRect:", "sizeThatFits:", "intrinsicContentSize",
        "setFrame:", "hitTest:withEvent:", "pointInside:withEvent:", "didMoveToWindow", "didMoveToSuperview", "loadView", "viewDidLoad", "viewWillAppear:", "viewDidAppear:", "viewWillDisappear:",
        "viewDidDisappear:", "viewDidLayoutSubviews", "viewWillLayoutSubviews", "layerClass", "updateConstraints", "prepareForReuse", "traitCollectionDidChange:"]

    init() {}
    mutating func read(_ header: String) {
        let text = Self.plain(header), name = "[A-Za-z_]\\w*"
        // What may follow a class's name is its type parameters, a category or its superclass, and then protocols.
        for found in MetalNames.matches(text, "@interface\\s+(\(name))\\b\\s*(<[^<>]*>\\s*(?=:))?(\\([^)]*\\))?\\s*(?::\\s*(\(name))\\s*(?:<[^<>]*(?:<[^<>]*>[^<>]*)*>\\s*(?=<))?)?\\s*(<[^<>]*>)?(.*?)@end") {
            // The names of type parameters mean nothing outside of the header.
            if !found[2].isEmpty { continue }
            let methods = Self.methods(in: found[6]), list = Self.names(found[5])
            if found[3].isEmpty {
                classes[found[1], default: []] += methods; adopted[found[1], default: []] += list; parents[found[1]] = found[4]
            } else {
                let category = found[3].dropFirst().dropLast().trimmingCharacters(in: .whitespaces)
                if category.isEmpty { continue }
                categories.append((found[1], category, methods))
            }
        }
        for found in MetalNames.matches(text, "@protocol\\s+(\(name))\\b\\s*(<[^<>]*>)?(?!\\s*[;,])(.*?)@end") {
            protocols[found[1]] = (Self.methods(in: found[3]), Self.names(found[2]))
        }
    }

    /// Everything that stands between `@implementation` and `@end`
    func body(of name: String) -> String {
        var seen = Self.inherited.reduce(into: Set<String>()) { $0.insert("-" + $1); $0.insert("+" + $1) }, lines: [String] = []
        func add(_ methods: [Method]) { for m in methods where seen.insert(m.selector).inserted { lines.append("\(m.head) \(m.body)\n") } }
        add(classes[name] ?? [])
        // A method that a protocol asks for and that a superclass has stays there.
        var above = parents[name] ?? "", visited: Set<String> = [name]
        while let methods = classes[above], visited.insert(above).inserted { seen.formUnion(methods.map(\.selector)); above = parents[above] ?? "" }
        var left = adopted[name] ?? [], done: Set<String> = []
        while let next = left.popLast() {
            guard done.insert(next).inserted, let found = protocols[next] else { continue }
            add(found.methods); left += found.parents
        }
        return lines.joined()
    }
    /// The categories of the library's own classes. Those of Apple's classes could take the place of something that works.
    func categories(of own: Set<String>) -> String {
        var seen: Set<String> = []
        return categories.filter { own.contains($0.name) }.map { one in
            let known = Set((classes[one.name] ?? []).map(\.selector))
            let methods = one.methods.filter { !Self.inherited.contains(String($0.selector.dropFirst())) && !known.contains($0.selector) && seen.insert(one.name + $0.selector).inserted }
            return "@implementation \(one.name) (\(one.category))\n" + methods.map { "\($0.head) \($0.body)\n" }.joined() + "@end\n"
        }.joined()
    }

    // MARK: Reading

    /// Without comments, and without what only some systems have
    private static func plain(_ header: String) -> String {
        let text = header.replacingOccurrences(of: "(?s)/\\*.*?\\*/", with: " ", options: .regularExpression).replacingOccurrences(of: "//[^\n]*", with: "", options: .regularExpression)
        var lines: [Substring] = [], depth = 0, inside = 0, goesOn = false, inBlock = false
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let word = line.drop { $0 == " " || $0 == "\t" }
            if goesOn || word.first == "#" {
                if !goesOn {
                    let directive = word.dropFirst().drop { $0 == " " }
                    if directive.hasPrefix("if") { depth += 1; if inBlock { inside += 1 } }
                    else if directive.hasPrefix("endif") { depth -= 1; if inside > 0 { inside -= 1 } }
                }
                goesOn = word.last == "\\"; continue
            }
            if word.hasPrefix("@interface") || word.hasPrefix("@protocol") && !word.contains(";") { inBlock = true }
            if inside == 0 { lines.append(line) }
            if word.hasPrefix("@end"), inside == 0 { inBlock = false }
        }
        return lines.joined(separator: "\n")
    }
    private static func names(_ list: String) -> [String] { list.split { !$0.isLetter && !$0.isNumber && $0 != "_" }.map(String.init) }

    private static func methods(in body: String) -> [Method] {
        var pieces = [""], depth = 0
        for c in body {
            if c == "{" || c == "(" { depth += 1 } else if c == "}" || c == ")" { depth -= 1 }
            if c == "}", depth == 0 { pieces.append(""); continue } // the variables of a class
            if c == ";", depth == 0 { pieces.append("") } else { pieces[pieces.count - 1].append(c) }
        }
        return pieces.flatMap { piece -> [Method] in
            var text = piece.trimmingCharacters(in: .whitespacesAndNewlines)
            while let word = ["@optional", "@required"].first(where: text.hasPrefix) { text = text.dropFirst(word.count).trimmingCharacters(in: .whitespacesAndNewlines) }
            if text.contains("UNAVAILABLE") || text.contains("unavailable") { return [] }
            if text.hasPrefix("@property") { return property(text) }
            return method(text).map { [$0] } ?? []
        }
    }

    /// Takes what is in parentheses at the start.
    private static func parenthesized(_ text: inout Substring) -> String? {
        text = text.drop { $0.isWhitespace }
        guard text.first == "(" else { return nil }
        var depth = 0
        for i in text.indices {
            if text[i] == "(" { depth += 1 } else if text[i] == ")" { depth -= 1 }
            if depth == 0 { defer { text = text[text.index(after: i)...] }; return String(text[text.index(after: text.startIndex)..<i]) }
        }
        return nil
    }
    private static func word(_ text: inout Substring) -> String {
        text = text.drop { $0.isWhitespace }
        let found = text.prefix { $0.isLetter || $0.isNumber || $0 == "_" }
        text = text.dropFirst(found.count).drop { $0.isWhitespace }
        return String(found)
    }

    private static func method(_ text: String) -> Method? {
        guard let sign = text.first, sign == "-" || sign == "+" else { return nil }
        var rest = text.dropFirst()
        let type = parenthesized(&rest) ?? "id"
        var selector = word(&rest), head = "\(sign) (\(type))\(selector)"
        guard !selector.isEmpty else { return nil }
        if rest.first == ":" {
            var part = ""
            repeat {
                if !part.isEmpty { selector += part; head += " " + part }
                rest = rest.dropFirst(); selector += ":"
                let kind = parenthesized(&rest) ?? "id"
                while rest.hasPrefix("__") || rest.hasPrefix("NS_") { _ = word(&rest); _ = parenthesized(&rest) } // attributes of the parameter
                let parameter = word(&rest)
                if parameter.isEmpty { return nil }
                head += ":(\(kind))\(parameter)"
                let before = rest; part = word(&rest)
                if rest.first != ":" { rest = before; break }
            } while true
            if rest.first == "," { head += ", ..." }
        }
        return Method(head: head, selector: "\(sign)\(selector)", body: answer(type, selector, isClass: sign == "+"))
    }
    /// Properties of objects get storage from the compiler. Those of classes and of categories don't.
    private static func property(_ text: String) -> [Method] {
        var rest = text.dropFirst("@property".count)
        let attributes = Set((parenthesized(&rest) ?? "").split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) })
        guard attributes.contains("class"), let found = MetalNames.matches(String(rest), "^\\s*(.*?[\\s*>])(\\w+)\\s*(?:(?:NS_|API_|__|[A-Z_]+\\().*)?$").first else { return [] }
        let type = found[1].trimmingCharacters(in: .whitespacesAndNewlines), name = found[2]
        let getter = attributes.first { $0.hasPrefix("getter") }?.split(separator: "=").last.map { $0.trimmingCharacters(in: .whitespaces) } ?? name
        var both = [Method(head: "+ (\(type))\(getter)", selector: "+" + getter, body: answer(type, getter, isClass: true))]
        if !attributes.contains("readonly") { let setter = "set" + name.prefix(1).uppercased() + name.dropFirst(); both.append(Method(head: "+ (void)\(setter):(\(type))value", selector: "+\(setter):", body: "{}")) }
        return both
    }

    private static func answer(_ type: String, _ selector: String, isClass: Bool) -> String {
        let words = type.split { $0.isWhitespace }.map(String.init).filter { !["nullable", "nonnull", "null_unspecified", "null_resettable", "_Nullable", "_Nonnull", "__nullable", "__nonnull", "const", "oneway"].contains($0) }
        let bare = words.joined(separator: " ")
        if bare == "void" || bare == "IBAction" { return "{}" }
        if !isClass, selector.hasPrefix("init"), selector.dropFirst(4).first.map({ !$0.isLowercase }) ?? true { return "{ return [(id)self _standInInit]; }" }
        if isClass, bare == "instancetype" { return "{ return [[self alloc] _standInInit]; }" }
        if selector == "copyWithZone:" || selector == "mutableCopyWithZone:" { return "{ return self; }" }
        // Zero in braces is right for numbers, pointers and structures alike, as long as the type has one name.
        let isName = bare.allSatisfy { $0.isLetter || $0.isNumber || $0 == "_" }
        return isName && bare != "instancetype" || bare.hasPrefix("struct ") && !bare.contains("*") ? "{ return (\(bare)){0}; }" : "{ return 0; }"
    }
}
