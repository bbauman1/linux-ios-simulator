import Foundation

public struct InlinePresentationIntent: OptionSet, Hashable, Codable, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let emphasized = Self(rawValue: 1), stronglyEmphasized = Self(rawValue: 2), code = Self(rawValue: 4), strikethrough = Self(rawValue: 32)
  public static let softBreak = Self(rawValue: 64), lineBreak = Self(rawValue: 128), inlineHTML = Self(rawValue: 256), blockHTML = Self(rawValue: 512)
}

extension AttributeScopes.FoundationAttributes {
  public enum InlinePresentationIntentAttribute: CodableAttributedStringKey {
    public typealias Value = InlinePresentationIntent
    public static let name = "NSInlinePresentationIntent"
  }
}
extension AttributeScopes {
  /// The part of Apple's Foundation attributes that Linux Foundation leaves out.
  public struct FoundationAdditionsAttributes: AttributeScope {
    public let inlinePresentationIntent: FoundationAttributes.InlinePresentationIntentAttribute
  }
}
extension AttributeDynamicLookup {
  public subscript<T: AttributedStringKey>(dynamicMember keyPath: KeyPath<AttributeScopes.FoundationAdditionsAttributes, T>) -> T { self[T.self] }
}

extension AttributedString {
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
  /// Emphasis, code, links and strikethrough. Of blocks, only paragraphs are told apart: headings and lists lose their marks but get no attributes.
  public init(markdown: String, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
    switch options.interpretedSyntax {
    case .inlineOnlyPreservingWhitespace: self = InlineMarkdown.parse(markdown, keepsWhitespace: true, baseURL)
    case .inlineOnly: self = InlineMarkdown.parse(markdown, keepsWhitespace: false, baseURL)
    case .full:
      self.init()
      for block in InlineMarkdown.blocks(markdown) { append(InlineMarkdown.parse(block, keepsWhitespace: false, baseURL)) }
    }
  }
  public init(markdown: Data, options: MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
    try self.init(markdown: String(decoding: markdown, as: UTF8.self), options: options, baseURL: baseURL)
  }
}

/// The inline half of CommonMark, plus ~~strikethrough~~.
enum InlineMarkdown {
  private struct Style { var intent: InlinePresentationIntent = [], link: URL? }
  private final class Node {
    var text: String, style: Style
    /// For a run of * or _ or ~ that may open or close emphasis.
    var marker: Character?, opens = false, closes = false
    init(_ text: String, _ intent: InlinePresentationIntent = []) { self.text = text; style = Style(intent: intent) }
  }

  static func blocks(_ text: String) -> [String] {
    var result: [String] = [], paragraph: [String] = []
    func close() { if !paragraph.isEmpty { result.append(paragraph.joined(separator: "\n")); paragraph = [] } }
    for line in text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n") {
      let trimmed = line.drop { $0 == " " }
      if trimmed.isEmpty { close(); continue }
      if let heading = trimmed.firstMatch(of: /^#{1,6}(?: +(.*?))?(?: +#+)? *$/) { close(); if let text = heading.1 { result.append(String(text)) }; continue }
      if let item = trimmed.firstMatch(of: /^(?:[-*+]|\d{1,9}[.)]) +(.*)$/) { close(); paragraph = [String(item.1)]; continue }
      if let quote = trimmed.firstMatch(of: /^> ?(.*)$/) { paragraph.append(String(quote.1)); continue }
      paragraph.append(String(trimmed))
    }
    close()
    return result
  }

  static func parse(_ text: String, keepsWhitespace: Bool, _ base: URL? = nil) -> AttributedString {
    let nodes = nodes(Array(text), keepsWhitespace, base)
    var result = AttributedString()
    for node in nodes where !node.text.isEmpty {
      var piece = AttributedString(node.text)
      if !node.style.intent.isEmpty { piece[AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.self] = node.style.intent }
      if let link = node.style.link { piece[AttributeScopes.FoundationAttributes.LinkAttribute.self] = link }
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
