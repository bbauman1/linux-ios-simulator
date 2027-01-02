import Foundation

public struct InlinePresentationIntent: OptionSet, Hashable, Codable, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let emphasized = Self(rawValue: 1), stronglyEmphasized = Self(rawValue: 2), code = Self(rawValue: 4), strikethrough = Self(rawValue: 32)
  public static let softBreak = Self(rawValue: 64), lineBreak = Self(rawValue: 128), inlineHTML = Self(rawValue: 256), blockHTML = Self(rawValue: 512)
}

/// The blocks that a piece of Markdown text is in, the innermost first.
public struct PresentationIntent: Hashable, Codable, Sendable, CustomDebugStringConvertible {
  public struct TableColumn: Hashable, Codable, Sendable { public enum Alignment: Int, Codable, Sendable { case left, center, right }; public var alignment: Alignment }
  public enum Kind: Hashable, Codable, Sendable, CustomDebugStringConvertible {
    case paragraph, header(level: Int), orderedList, unorderedList, listItem(ordinal: Int), codeBlock(languageHint: String?), blockQuote, thematicBreak
    case table(columns: [TableColumn]), tableHeaderRow, tableRow(rowIndex: Int), tableCell(columnIndex: Int)
    public var debugDescription: String {
      switch self {
      case .paragraph: "paragraph"; case .header(let level): "header \(level)"; case .orderedList: "orderedList"; case .unorderedList: "unorderedList"
      case .listItem(let ordinal): "listItem \(ordinal)"; case .codeBlock(let hint): "codeBlock '\(hint ?? "")'"; case .blockQuote: "blockQuote"; case .thematicBreak: "thematicBreak"
      case .table(let columns): "table \(columns.count)"; case .tableHeaderRow: "tableHeaderRow"; case .tableRow(let index): "tableRow \(index)"; case .tableCell(let index): "tableCell \(index)"
      }
    }
  }
  public struct IntentType: Hashable, Codable, Sendable, CustomDebugStringConvertible {
    public var kind: Kind, identity: Int
    public init(kind: Kind, identity: Int) { self.kind = kind; self.identity = identity }
    public var debugDescription: String { "\(kind.debugDescription) (id \(identity))" }
  }
  public var components: [IntentType]
  public init(types: [IntentType]) { components = types }
  public init(_ kind: Kind, identity: Int, parent: PresentationIntent? = nil) { components = [IntentType(kind: kind, identity: identity)] + (parent?.components ?? []) }
  public var indentationLevel: Int { components.count { switch $0.kind { case .orderedList, .unorderedList, .blockQuote: true; default: false } } }
  public var debugDescription: String { "[" + components.map(\.debugDescription).joined(separator: ", ") + "]" }
}

extension AttributeScopes.FoundationAttributes {
  public enum PresentationIntentAttribute: CodableAttributedStringKey {
    public typealias Value = PresentationIntent
    public static let name = "NSPresentationIntent"
  }
  public enum InlinePresentationIntentAttribute: CodableAttributedStringKey {
    public typealias Value = InlinePresentationIntent
    public static let name = "NSInlinePresentationIntent"
  }
  public enum MarkdownSourcePositionAttribute: CodableAttributedStringKey {
    public typealias Value = AttributedString.MarkdownSourcePosition
    public static let name = "NSMarkdownSourcePosition"
  }
}
extension AttributeScopes {
  /// The part of Apple's Foundation attributes that Linux Foundation leaves out.
  public struct FoundationAdditionsAttributes: AttributeScope {
    public let inlinePresentationIntent: FoundationAttributes.InlinePresentationIntentAttribute
    public let presentationIntent: FoundationAttributes.PresentationIntentAttribute
    public let markdownSourcePosition: FoundationAttributes.MarkdownSourcePositionAttribute
  }
}
extension AttributeDynamicLookup {
  public subscript<T: AttributedStringKey>(dynamicMember keyPath: KeyPath<AttributeScopes.FoundationAdditionsAttributes, T>) -> T { self[T.self] }
}

extension NSAttributedString.Key {
  public static let inlinePresentationIntent = NSAttributedString.Key("NSInlinePresentationIntent")
  public static let presentationIntentAttributeName = NSAttributedString.Key("NSPresentationIntent")
  public static let markdownSourcePosition = NSAttributedString.Key("NSMarkdownSourcePosition")
}

extension AttributedString {
  /// Where in Markdown a part of the text comes from. Lines and columns start at 1, a column counts UTF-8 bytes, and the last one belongs to the part.
  public struct MarkdownSourcePosition: Hashable, Codable, Sendable {
    public let startLine: Int, startColumn: Int, endLine: Int, endColumn: Int
    public init(startLine: Int, startColumn: Int, endLine: Int, endColumn: Int) { self.startLine = startLine; self.startColumn = startColumn; self.endLine = endLine; self.endColumn = endColumn }
  }
  public struct MarkdownParsingOptions: Sendable {
    public enum InterpretedSyntax: Sendable { case full, inlineOnly, inlineOnlyPreservingWhitespace }
    public enum FailurePolicy: Sendable { case throwError, returnPartiallyParsedIfPossible }
    public var allowsExtendedAttributes: Bool, interpretedSyntax: InterpretedSyntax, failurePolicy: FailurePolicy, languageCode: String?, appliesSourcePositionAttributes: Bool
    public init(allowsExtendedAttributes: Bool = false, interpretedSyntax: InterpretedSyntax = .full, failurePolicy: FailurePolicy = .throwError, languageCode: String? = nil,
                appliesSourcePositionAttributes: Bool = false) {
      self.allowsExtendedAttributes = allowsExtendedAttributes; self.interpretedSyntax = interpretedSyntax; self.failurePolicy = failurePolicy
      self.languageCode = languageCode; self.appliesSourcePositionAttributes = appliesSourcePositionAttributes
    }
  }
  /// Reads emphasis, code, links, pictures and strikethrough, and in full Markdown also paragraphs, headings, lists, quotes, tables and code blocks.
  public init(markdown: String, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
    guard case .full = options.interpretedSyntax else {
      self = InlineMarkdown.parse(markdown, keepsWhitespace: true, baseURL)
      if options.appliesSourcePositionAttributes { findSources(in: markdown) }
      return
    }
    self.init()
    defer { if options.appliesSourcePositionAttributes { findSources(in: markdown) } }
    for block in InlineMarkdown.blocks(markdown) {
      var text = block.isCode || block.isHTML ? AttributedString(block.text) : InlineMarkdown.parse(block.text, keepsWhitespace: false, baseURL)
      text[AttributeScopes.FoundationAttributes.PresentationIntentAttribute.self] = block.intent
      if block.isHTML { text[AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.self] = .blockHTML }
      append(text)
    }
  }
  /// `scope` names the app's own attributes, which text can set with `^[words](name: value)`. Those are left out here.
  public init<S: AttributeScope>(markdown: String, including scope: KeyPath<AttributeScopes, S.Type>, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
    try self.init(markdown: markdown, options: options, baseURL: baseURL)
  }
  public init<S: AttributeScope>(markdown: String, including scope: S.Type, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
    try self.init(markdown: markdown, options: options, baseURL: baseURL)
  }
  public init(markdown: Data, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
    try self.init(markdown: String(decoding: markdown, as: UTF8.self), options: options, baseURL: baseURL)
  }
  public init<S: AttributeScope>(markdown: Data, including scope: KeyPath<AttributeScopes, S.Type>, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
    try self.init(markdown: markdown, options: options, baseURL: baseURL)
  }
  public init<S: AttributeScope>(markdown: Data, including scope: S.Type, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
    try self.init(markdown: markdown, options: options, baseURL: baseURL)
  }
}

/// The inline half of CommonMark, plus ~~strikethrough~~.
enum InlineMarkdown {
  private struct Style { var intent: InlinePresentationIntent = [], link: URL?, image: URL? }
  private final class Node {
    var text: String, style: Style
    /// For a run of * or _ or ~ that may open or close emphasis.
    var marker: Character?, opens = false, closes = false
    init(_ text: String, _ intent: InlinePresentationIntent = []) { self.text = text; style = Style(intent: intent) }
  }

  struct Block { var text: String, intent: PresentationIntent?; var isCode = false, isHTML = false }
  static func blocks(_ text: String) -> [Block] {
    var reader = BlockReader()
    reader.read(text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n"), in: nil)
    return reader.result
  }

  /// Quotes and lists take their lines without what marks them, and read those again, so that blocks nest as in CommonMark.
  private struct BlockReader {
    var result: [Block] = [], id = 0

    private mutating func made(_ kind: PresentationIntent.Kind, _ parent: PresentationIntent?) -> PresentationIntent { id += 1; return PresentationIntent(kind, identity: id, parent: parent) }
    private static func indent(_ line: String) -> Int { line.prefix { $0 == " " }.count }
    private static func isEmpty(_ line: String) -> Bool { line.allSatisfy(\.isWhitespace) }
    private static func isRule(_ line: Substring) -> Bool { line.wholeMatch(of: /(?:\* *){3,}|(?:- *){3,}|(?:_ *){3,}/) != nil }
    /// A line that starts something else, so that it doesn't go on with the paragraph before it.
    private static func startsBlock(_ line: String) -> Bool {
      let line = line.drop { $0 == " " }
      return isRule(line) || line.hasPrefix(">") || line.firstMatch(of: /^(```|~~~|#{1,6}( |$)|[-*+] +\S|1[.)] +\S)/) != nil
    }
    /// The number of an entry, if it has one, the sign after it or the bullet, how far its text is from the margin, and its first line.
    private static func entry(_ line: String) -> (number: Int?, sign: Character, width: Int, text: String)? {
      guard indent(line) < 4, !isRule(line.drop { $0 == " " }), let match = line.firstMatch(of: /^( *)(?:([-*+])|(\d{1,9})([.)]))(?:( +)(.*)|$)/) else { return nil }
      let sign = match.2?.first ?? match.4!.first!, mark = match.1.count + (match.3?.count ?? 0) + 1, gap = match.5?.count ?? 1, text = String(match.6 ?? "")
      // More than four spaces belong to code inside the entry.
      let used = gap > 4 || text.isEmpty ? 1 : gap
      return (match.3.flatMap { Int($0) }, sign, mark + used, String(repeating: " ", count: gap - used) + text)
    }
    /// What ends the HTML that starts with `line`: a text in one of its lines, or "" for an empty line. nil when it starts none.
    private static func endOfHTML(_ line: Substring, afterText: Bool) -> String? {
      guard line.hasPrefix("<") else { return nil }
      let low = line.lowercased()
      if let tag = low.firstMatch(of: /^<(script|pre|style|textarea)(?:[\s>]|$)/) { return "</\(tag.1)>" }
      for (start, end) in [("<!--", "-->"), ("<?", "?>"), ("<![cdata[", "]]>")] where low.hasPrefix(start) { return end }
      if low.firstMatch(of: /^<![a-z]/) != nil { return ">" }
      if let tag = low.firstMatch(of: /^<\/?([a-z][a-z0-9]*)(?:\s|\/?>|$)/), htmlBlocks.contains(String(tag.1)) { return "" }
      // Any other tag has to stand alone in its line, and not go on with a paragraph.
      // One regex, not a builder: importing RegexBuilder here would change what every app that imports Foundation sees.
      let tag = /<[a-z][a-z0-9\-]*(?:\s+[a-z_:][\w.:\-]*(?:\s*=\s*(?:[^\s"'=<>`]+|'[^']*'|"[^"]*"))?)*\s*\/?>\s*/
      if !afterText, low.wholeMatch(of: tag) != nil || !afterText && low.wholeMatch(of: /<\/[a-z][a-z0-9\-]*\s*>\s*/) != nil { return "" }
      return nil
    }
    private static let htmlBlocks: Set<String> = Set("""
      address article aside base basefont blockquote body caption center col colgroup dd details dialog dir div dl dt fieldset figcaption figure footer form frame \
      frameset h1 h2 h3 h4 h5 h6 head header hr html iframe legend li link main menu menuitem nav noframes ol optgroup option p param search section summary table \
      tbody td tfoot th thead title tr track ul
      """.split(separator: " ").map(String.init))
    private static func cells(_ line: String) -> [String] {
      var cells = [""], isEscaped = false, isCode = false
      for c in line.trimmingCharacters(in: .whitespaces) {
        if c == "`", !isEscaped { isCode.toggle() }
        if c == "|", !isCode || isEscaped {
          if isEscaped { cells[cells.count - 1].removeLast(); cells[cells.count - 1].append("|") } else { cells.append("") }
        } else { cells[cells.count - 1].append(c) }
        isEscaped = c == "\\" && !isEscaped
      }
      if cells.first == "" { cells.removeFirst() }
      if cells.last == "" { cells.removeLast() }
      return cells.map { $0.trimmingCharacters(in: .whitespaces) }
    }
    /// The columns, when `line` is the row of dashes under a table's first row.
    private static func columns(_ line: String) -> [PresentationIntent.TableColumn]? {
      guard line.contains("-"), line.contains("|") || line.contains(":") else { return nil }
      var columns: [PresentationIntent.TableColumn] = []
      for cell in cells(line) {
        guard cell.wholeMatch(of: /:?-+:?/) != nil else { return nil }
        columns.append(.init(alignment: cell.hasSuffix(":") ? cell.hasPrefix(":") ? .center : .right : .left))
      }
      return columns.isEmpty ? nil : columns
    }

    mutating func read(_ lines: [String], in outer: PresentationIntent?) {
      var i = 0, paragraph: [String] = []
      func close(_ reader: inout Self) {
        if !paragraph.isEmpty { reader.result.append(Block(text: paragraph.joined(separator: "\n"), intent: reader.made(.paragraph, outer))); paragraph = [] }
      }
      while i < lines.count {
        let line = lines[i], trimmed = line.drop { $0 == " " }, indent = Self.indent(line)
        if Self.isEmpty(line) { close(&self); i += 1; continue }
        if indent >= 4, paragraph.isEmpty {
          var code: [String] = []
          while i < lines.count, Self.isEmpty(lines[i]) || Self.indent(lines[i]) >= 4 { code.append(String(lines[i].dropFirst(4))); i += 1 }
          while code.last.map(Self.isEmpty) == true { code.removeLast() }
          result.append(Block(text: code.map { $0 + "\n" }.joined(), intent: made(.codeBlock(languageHint: nil), outer), isCode: true)); continue
        }
        if indent < 4, let start = trimmed.firstMatch(of: /^(`{3,}|~{3,}) *([^\s`]*)[^`]*$/) {
          close(&self); i += 1
          var code: [String] = []
          while i < lines.count, lines[i].trimmingCharacters(in: .whitespaces).wholeMatch(of: /`{3,}|~{3,}/).map({ !$0.0.hasPrefix(start.1) }) ?? true {
            code.append(String(lines[i].dropFirst(min(indent, Self.indent(lines[i]))))); i += 1
          }
          i += 1
          result.append(Block(text: code.map { $0 + "\n" }.joined(), intent: made(.codeBlock(languageHint: start.2.isEmpty ? nil : String(start.2)), outer), isCode: true)); continue
        }
        // A row of signs under a paragraph makes that a heading.
        if indent < 4, !paragraph.isEmpty, trimmed.wholeMatch(of: /(?:=+|-+) */) != nil {
          result.append(Block(text: paragraph.joined(separator: "\n"), intent: made(.header(level: trimmed.hasPrefix("=") ? 1 : 2), outer))); paragraph = []; i += 1; continue
        }
        if indent < 4, Self.isRule(trimmed) { close(&self); result.append(Block(text: "\u{2E3B}", intent: made(.thematicBreak, outer), isCode: true)); i += 1; continue }
        if indent < 4, let heading = trimmed.firstMatch(of: /^(#{1,6})(?: +(.*?))?(?: +#+)? *$/) {
          close(&self); i += 1
          if let text = heading.2 { result.append(Block(text: String(text), intent: made(.header(level: heading.1.count), outer))) }
          continue
        }
        if indent < 4, let end = Self.endOfHTML(trimmed, afterText: !paragraph.isEmpty) {
          close(&self)
          var html: [String] = []
          while i < lines.count, !end.isEmpty || !Self.isEmpty(lines[i]) {
            html.append(lines[i]); i += 1
            if !end.isEmpty, html[html.count - 1].lowercased().contains(end) { break }
          }
          result.append(Block(text: html.map { $0 + "\n" }.joined(), intent: outer, isHTML: true)); continue
        }
        if indent < 4, trimmed.hasPrefix(">") {
          close(&self)
          var inner: [String] = []
          while i < lines.count {
            let rest = lines[i].drop { $0 == " " }
            if rest.hasPrefix(">") { let text = rest.dropFirst(); inner.append(String(text.hasPrefix(" ") ? text.dropFirst() : text)) }
            else if !Self.isEmpty(lines[i]), !Self.startsBlock(lines[i]), inner.last.map(Self.isEmpty) == false { inner.append(lines[i]) } else { break }
            i += 1
          }
          let quote = made(.blockQuote, outer)
          read(inner, in: quote); continue
        }
        if let first = Self.entry(line), paragraph.isEmpty || !first.text.isEmpty && (first.number ?? 1) == 1 {
          close(&self)
          let list = made(first.number == nil ? .unorderedList : .orderedList, outer)
          var number = first.number ?? 1
          while i < lines.count, let entry = Self.entry(lines[i]), entry.sign == first.sign, (entry.number == nil) == (first.number == nil) {
            var inner = [entry.text]
            i += 1
            while i < lines.count {
              if Self.isEmpty(lines[i]) { inner.append("") }
              else if Self.indent(lines[i]) >= entry.width { inner.append(String(lines[i].dropFirst(entry.width))) }
              else if let last = inner.last, !Self.isEmpty(last), Self.entry(lines[i]) == nil, !Self.startsBlock(lines[i]) { inner.append(String(lines[i].drop { $0 == " " })) } else { break }
              i += 1
            }
            let item = made(.listItem(ordinal: number), list)
            number += 1
            read(inner, in: item)
          }
          continue
        }
        if paragraph.isEmpty, line.contains("|"), i + 1 < lines.count, let columns = Self.columns(lines[i + 1]), Self.cells(line).count == columns.count {
          let table = made(.table(columns: columns), outer)
          func row(_ reader: inout Self, _ line: String, _ kind: PresentationIntent.Kind) {
            let row = reader.made(kind, table)
            for (index, cell) in Self.cells(line).prefix(columns.count).enumerated() { reader.result.append(Block(text: cell, intent: reader.made(.tableCell(columnIndex: index), row))) }
          }
          row(&self, line, .tableHeaderRow)
          i += 2
          var index = 1
          while i < lines.count, !Self.isEmpty(lines[i]), !Self.startsBlock(lines[i]) { row(&self, lines[i], .tableRow(rowIndex: index)); index += 1; i += 1 }
          continue
        }
        paragraph.append(String(trimmed)); i += 1
      }
      close(&self)
    }
  }

  static func parse(_ text: String, keepsWhitespace: Bool, _ base: URL? = nil) -> AttributedString {
    let nodes = nodes(Array(text), keepsWhitespace, base)
    var result = AttributedString()
    for node in nodes where !node.text.isEmpty {
      var piece = AttributedString(node.text)
      if !node.style.intent.isEmpty { piece[AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.self] = node.style.intent }
      if let link = node.style.link { piece[AttributeScopes.FoundationAttributes.LinkAttribute.self] = link }
      if let image = node.style.image { piece[AttributeScopes.FoundationAttributes.ImageURLAttribute.self] = image }
      result.append(piece)
    }
    return result
  }

  private static func nodes(_ text: [Character], _ keepsWhitespace: Bool, _ base: URL?) -> [Node] {
    var nodes: [Node] = [], plain = "", i = 0
    func flush() { if !plain.isEmpty { nodes.append(Node(plain)); plain = "" } }
    func isPunctuation(_ c: Character) -> Bool { c.isPunctuation || c.isSymbol }
    while i < text.count {
      let c = text[i]
      switch c {
      case "\\" where i + 1 < text.count && text[i + 1].isASCII && isPunctuation(text[i + 1]): plain.append(text[i + 1]); i += 2
      case "`":
        var length = 0; while i + length < text.count, text[i + length] == "`" { length += 1 }
        var j = i + length, close: Int?
        while j < text.count {
          var run = 0; while j + run < text.count, text[j + run] == "`" { run += 1 }
          if run == length { close = j; break }
          j += max(run, 1)
        }
        guard let close else { plain += String(repeating: "`", count: length); i += length; continue }
        var code = String(text[(i + length)..<close]).replacingOccurrences(of: "\n", with: " ")
        if code.count > 1, code.hasPrefix(" "), code.hasSuffix(" "), code.contains(where: { $0 != " " }) { code = String(code.dropFirst().dropLast()) }
        flush(); nodes.append(Node(code, .code)); i = close + length
      case "!" where i + 1 < text.count && text[i + 1] == "[":
        // A picture is the words that stand for it, with its address.
        guard let (inside, target, end) = link(text, i + 1), let url = URL(string: target, relativeTo: base) else { plain.append(c); i += 1; continue }
        flush()
        let words = Self.nodes(inside, keepsWhitespace, base).map(\.text).joined(), node = Node(words.isEmpty ? "\u{FFFC}" : words)
        node.style.image = url; nodes.append(node); i = end
      case "[":
        guard let (inside, target, end) = link(text, i) else { plain.append(c); i += 1; continue }
        flush()
        for node in Self.nodes(inside, keepsWhitespace, base) { if node.style.link == nil { node.style.link = URL(string: target, relativeTo: base) }; nodes.append(node) }
        i = end
      case "<":
        // <https://...> and <name@host>, or a tag, which stays as it is.
        guard let close = text[i...].firstIndex(of: ">"), !text[i..<close].contains(where: \.isWhitespace) || text[i + 1].isLetter || text[i + 1] == "/" else { plain.append(c); i += 1; continue }
        let inside = String(text[(i + 1)..<close])
        if inside.wholeMatch(of: /[A-Za-z][A-Za-z0-9+.-]{1,31}:\S*/) != nil || inside.wholeMatch(of: /[\w.+-]+@[\w-]+(\.[\w-]+)*/) != nil {
          flush()
          let node = Node(inside); node.style.link = URL(string: inside.contains(":") ? inside : "mailto:" + inside); nodes.append(node)
        } else if inside.wholeMatch(of: /\/?[A-Za-z][^<]*/) != nil { flush(); nodes.append(Node("<\(inside)>", .inlineHTML)) } else { plain += "<\(inside)>" }
        i = close + 1
      case "*", "_", "~":
        var length = 0; while i + length < text.count, text[i + length] == c { length += 1 }
        let before: Character = i > 0 ? text[i - 1] : " ", after: Character = i + length < text.count ? text[i + length] : " "
        let left = !after.isWhitespace && (!isPunctuation(after) || before.isWhitespace || isPunctuation(before))
        let right = !before.isWhitespace && (!isPunctuation(before) || after.isWhitespace || isPunctuation(after))
        flush()
        let node = Node(String(repeating: c, count: length)); node.marker = c == "~" && length != 2 ? nil : c
        node.opens = c == "_" ? left && (!right || isPunctuation(before)) : left
        node.closes = c == "_" ? right && (!left || isPunctuation(after)) : right
        nodes.append(node); i += length
      case "\n" where !keepsWhitespace:
        let hard = plain.hasSuffix("  ")
        while plain.last == " " { plain.removeLast() }
        flush(); nodes.append(hard ? Node("\n", .lineBreak) : Node(" ", .softBreak)); i += 1
        while i < text.count, text[i] == " " { i += 1 }
      case "h" where i == 0 || !(text[i - 1].isLetter || text[i - 1].isNumber):
        // A bare web address is a link too, without the punctuation at its end.
        let rest = String(text[i...])
        guard let match = rest.prefixMatch(of: /https?:\/\/[^\s<]+/) else { plain.append(c); i += 1; continue }
        var address = String(match.0)
        while let last = address.last, "?!.,:*_~'\"".contains(last) || (last == ")" && address.count(where: { $0 == ")" }) > address.count(where: { $0 == "(" })) { address.removeLast() }
        flush(); let node = Node(address); node.style.link = URL(string: address); nodes.append(node); i += address.count
      default: plain.append(c); i += 1
      }
    }
    flush()
    pair(&nodes)
    return nodes
  }

  /// `[text](target "title")` starting at `start`: the text, the target and where it ends.
  private static func link(_ text: [Character], _ start: Int) -> ([Character], String, Int)? {
    func close(_ from: Int, _ open: Character, _ shut: Character) -> Int? {
      var depth = 0, i = from
      while i < text.count {
        if text[i] == "\\" { i += 2; continue }
        if text[i] == open { depth += 1 } else if text[i] == shut { depth -= 1; if depth == 0 { return i } }
        i += 1
      }
      return nil
    }
    guard let end = close(start, "[", "]"), end + 1 < text.count, text[end + 1] == "(", let last = close(end + 1, "(", ")") else { return nil }
    let inside = String(text[(end + 2)..<last]).trimmingCharacters(in: .whitespacesAndNewlines)
    guard let match = inside.wholeMatch(of: /(?:<([^>]*)>|(\S*))(?:\s+(?:"[^"]*"|'[^']*'))?/) else { return nil }
    return (Array(text[(start + 1)..<end]), String(match.1 ?? match.2 ?? ""), last + 1)
  }

  /// Matches the runs of markers from the inside out, as CommonMark describes.
  private static func pair(_ nodes: inout [Node]) {
    var close = 0
    while close < nodes.count {
      let closer = nodes[close]
      guard let marker = closer.marker, closer.closes, !closer.text.isEmpty,
            let open = nodes[..<close].lastIndex(where: { node in
              guard node.marker == marker, node.opens, !node.text.isEmpty else { return false }
              // The rule of three: a run that can do both only pairs up if the lengths don't add up to a multiple of 3.
              return !((node.closes || closer.opens) && (node.text.count + closer.text.count) % 3 == 0 && !(node.text.count % 3 == 0 && closer.text.count % 3 == 0))
            }) else { close += 1; continue }
      let opener = nodes[open], strong = opener.text.count >= 2 && closer.text.count >= 2
      let intent: InlinePresentationIntent = marker == "~" ? .strikethrough : strong ? .stronglyEmphasized : .emphasized
      for node in nodes[(open + 1)..<close] { node.style.intent.formUnion(intent); node.marker = nil }
      opener.text.removeLast(strong ? 2 : 1); closer.text.removeLast(strong ? 2 : 1)
      if closer.text.isEmpty { close += 1 }
    }
  }
}

extension AttributedString {
  /// The parts come in the same order as in the source. One that looks different there, because of a line break or an escaped character, has no position.
  fileprivate mutating func findSources(in source: String) {
    var from = source.startIndex
    for (range, text) in runs.map({ ($0.range, String(characters[$0.range])) }) {
      guard !text.isEmpty, let found = source.range(of: text, range: from..<source.endIndex) else { continue }
      from = found.upperBound
      self[range][AttributeScopes.FoundationAttributes.MarkdownSourcePositionAttribute.self] = MarkdownSourcePosition(found, in: source)
    }
  }
}
extension AttributedString.MarkdownSourcePosition {
  fileprivate init(_ range: Range<String.Index>, in source: String) {
    func place(_ index: String.Index) -> (line: Int, column: Int) {
      let before = source.utf8[..<index], start = before.lastIndex(of: 10).map { before.index(after: $0) } ?? before.startIndex
      return (before.reduce(1) { $1 == 10 ? $0 + 1 : $0 }, before.distance(from: start, to: index) + 1)
    }
    let start = place(range.lowerBound), end = place(range.upperBound)
    self.init(startLine: start.line, startColumn: start.column, endLine: end.line, endColumn: end.column - 1)
  }
}
extension Range where Bound == String.Index {
  public init?(_ position: AttributedString.MarkdownSourcePosition, in source: String) {
    func index(_ line: Int, _ column: Int) -> String.Index? {
      var start = source.utf8.startIndex
      for _ in 1..<Swift.max(line, 1) { guard let end = source.utf8[start...].firstIndex(of: 10) else { return nil }; start = source.utf8.index(after: end) }
      return source.utf8.index(start, offsetBy: column, limitedBy: source.utf8.endIndex)
    }
    guard position.startLine > 0, position.startColumn > 0, let start = index(position.startLine, position.startColumn - 1), let end = index(position.endLine, position.endColumn), start <= end else { return nil }
    self = start..<end
  }
}
