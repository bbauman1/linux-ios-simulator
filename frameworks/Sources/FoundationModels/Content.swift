@_exported import Foundation

/// What a type can turn into, so that a model can read it
public protocol ConvertibleToGeneratedContent: InstructionsRepresentable, PromptRepresentable { var generatedContent: GeneratedContent { get } }
extension ConvertibleToGeneratedContent {
  public var promptRepresentation: Prompt { return Prompt(text: generatedContent.plain) }
  public var instructionsRepresentation: Instructions { return Instructions(text: generatedContent.plain) }
}
public protocol ConvertibleFromGeneratedContent: SendableMetatype { init(_ content: GeneratedContent) throws }

/// What a model can write
public protocol Generable: ConvertibleFromGeneratedContent, ConvertibleToGeneratedContent {
  associatedtype PartiallyGenerated: ConvertibleFromGeneratedContent = Self
  static var generationSchema: GenerationSchema { get }
  func asPartiallyGenerated() -> PartiallyGenerated
}
extension Generable {
  public func asPartiallyGenerated() -> PartiallyGenerated {
    if let same = self as? PartiallyGenerated { return same }
    do { return try PartiallyGenerated(generatedContent) } catch { fatalError("\(Self.self) can't be read as \(PartiallyGenerated.self): \(error)") }
  }
}

/// A value in the shape of JSON. Its properties keep their order.
public struct GeneratedContent: Generable, Equatable, CustomDebugStringConvertible, Sendable {
  public enum Kind: Equatable, Sendable { case null, bool(Bool), number(Double), string(String), array([GeneratedContent]), structure(properties: [String: GeneratedContent], orderedKeys: [String])
    /// The order of keys doesn't matter here, because encoders and decoders lose it.
    public static func == (a: Self, b: Self) -> Bool {
      switch (a, b) { case (.null, .null): true; case (.bool(let a), .bool(let b)): a == b; case (.number(let a), .number(let b)): a == b; case (.string(let a), .string(let b)): a == b; case (.array(let a), .array(let b)): a == b; case (.structure(let a, _), .structure(let b, _)): a == b; default: false }
    }
  }
  public struct ParsingError: LocalizedError, CustomDebugStringConvertible, Sendable {
    public var rawContent: String, underlyingError: (any Swift.Error)?, debugDescription: String
    public init(rawContent: String, underlyingError: (any Swift.Error)? = nil, debugDescription: String) { self.rawContent = rawContent; self.underlyingError = underlyingError; self.debugDescription = debugDescription }
    public var errorDescription: String? { debugDescription }
  }
  public private(set) var kind: Kind
  public var id: GenerationID?
  /// False while a model is still writing it, or for JSON that ends too early
  public private(set) var isComplete = true
  init(_ kind: Kind, id: GenerationID? = nil, isComplete: Bool) { self.kind = kind; self.id = id; self.isComplete = isComplete }

  public static var generationSchema: GenerationSchema { GenerationSchema(name: "GeneratedContent", .any) }
  public var generatedContent: GeneratedContent { self }
  public init(_ content: GeneratedContent) throws { self = content }
  public init(_ value: some ConvertibleToGeneratedContent) { self = value.generatedContent }
  public init(_ value: some ConvertibleToGeneratedContent, id: GenerationID) { self = value.generatedContent; self.id = id }
  public init(kind: Kind, id: GenerationID? = nil) { self.kind = kind; self.id = id }
  public init<S: Sequence>(elements: S, id: GenerationID? = nil) where S.Element == any ConvertibleToGeneratedContent { self.init(kind: .array(elements.map { $0.generatedContent }), id: id) }
  public init(properties: KeyValuePairs<String, any ConvertibleToGeneratedContent>, id: GenerationID? = nil) {
    var all: [String: GeneratedContent] = [:], order: [String] = []; for (key, value) in properties { precondition(all.updateValue(value.generatedContent, forKey: key) == nil, "There are two values for \(key)"); order.append(key) }
    self.init(kind: .structure(properties: all, orderedKeys: order), id: id)
  }
  public init<S: Sequence>(properties: S, id: GenerationID? = nil, uniquingKeysWith combine: (GeneratedContent, GeneratedContent) throws -> some ConvertibleToGeneratedContent) rethrows where S.Element == (String, any ConvertibleToGeneratedContent) {
    var all: [String: GeneratedContent] = [:], order: [String] = []
    for (key, value) in properties { if let old = all[key] { all[key] = try combine(old, value.generatedContent).generatedContent } else { all[key] = value.generatedContent; order.append(key) } }
    self.init(kind: .structure(properties: all, orderedKeys: order), id: id)
  }
  /// The text may end anywhere: what is there so far is read.
  public init(json: String) throws { var reader = Reader(json); self = try reader.all() }

  public func value<Value: ConvertibleFromGeneratedContent>(_ type: Value.Type = Value.self) throws -> Value { try Value(self) }
  /// A property that is missing reads as nil if it can be, and throws otherwise.
  public func value<Value: ConvertibleFromGeneratedContent>(_ type: Value.Type = Value.self, forProperty property: String) throws -> Value {
    guard case .structure(let all, _) = kind else { throw wrong("a structure") }
    if let one = all[property] { return try Value(one) }
    if type is any Missable.Type { return try Value(GeneratedContent(kind: .null)) }
    throw LanguageModelSession.GenerationError.decodingFailure(.init(debugDescription: "There is no property called \(property)"))
  }
  func wrong(_ wanted: String) -> LanguageModelSession.GenerationError { .decodingFailure(.init(debugDescription: "The content isn't \(wanted): \(jsonString.prefix(200))")) }

  public var jsonString: String { var out = ""; write(&out); return out }
  public var debugDescription: String { jsonString }
  /// Text without its quotes, and everything else as JSON
  var plain: String { if case .string(let text) = kind { text } else { jsonString } }
  private func write(_ out: inout String) {
    switch kind {
    case .null: out += "null"
    case .bool(let v): out += v ? "true" : "false"
    case .number(let v): out += v.isFinite ? (v == v.rounded() && abs(v) < 1e15 ? String(Int(v)) : String(v)) : "null"
    case .string(let v): Self.quote(v, &out)
    case .array(let all): out += "["; for (i, one) in all.enumerated() { if i > 0 { out += ", " }; one.write(&out) }; out += "]"
    case .structure(let all, let order): out += "{"; for (i, key) in order.enumerated() { if i > 0 { out += ", " }; Self.quote(key, &out); out += ": "; all[key]?.write(&out) ?? (out += "null") }; out += "}"
    }
  }
  private static func quote(_ text: String, _ out: inout String) {
    out += "\""
    for c in text.unicodeScalars { switch c { case "\"": out += "\\\""; case "\\": out += "\\\\"; case "\n": out += "\\n"; case "\r": out += "\\r"; case "\t": out += "\\t"; case _ where c.value < 32: out += String(format: "\\u%04x", c.value); default: out.unicodeScalars.append(c) } }
    out += "\""
  }
  /// Gives every structure the identifier that its place had before, so that lists on screen keep their rows while a model writes.
  func identified(_ ids: inout [String: GenerationID], at path: String = "") -> GeneratedContent {
    var out = self
    switch kind {
    case .array(let all): out.kind = .array(all.enumerated().map { $0.element.identified(&ids, at: "\(path)/\($0.offset)") })
    case .structure(let all, let order): out.kind = .structure(properties: Dictionary(uniqueKeysWithValues: all.map { ($0.key, $0.value.identified(&ids, at: "\(path)/\($0.key)")) }), orderedKeys: order)
    default: return self
    }
    if out.id == nil { out.id = ids[path] ?? { let new = GenerationID(); ids[path] = new; return new }() }; return out
  }
  public static func == (a: Self, b: Self) -> Bool { a.kind == b.kind }

  /// Reads JSON that may stop anywhere.
  private struct Reader {
    let source: String, s: [UInt8]; var i = 0
    init(_ text: String) { source = text; s = Array(text.utf8) }
    mutating func space() { while i < s.count, s[i] == 32 || s[i] == 10 || s[i] == 13 || s[i] == 9 { i += 1 } }
    func fail(_ what: String) -> ParsingError { ParsingError(rawContent: source, debugDescription: "This isn't JSON: \(what) at \(i)") }
    mutating func all() throws -> GeneratedContent {
      space(); if i == s.count { throw fail("nothing") }
      guard let one = try value() else { throw fail("half a word") }; space(); if i < s.count { throw fail("more text") }; return one
    }
    /// Nothing for a word or number that the text ends in, inside of something
    mutating func value(inside: Bool = false) throws -> GeneratedContent? {
      space(); guard i < s.count else { return nil }
      switch s[i] {
      case UInt8(ascii: "{"):
        i += 1; var all: [String: GeneratedContent] = [:], order: [String] = []
        func done(_ complete: Bool) -> GeneratedContent { .init(.structure(properties: all, orderedKeys: order), isComplete: complete) }
        while true {
          space(); guard i < s.count else { return done(false) }
          if s[i] == UInt8(ascii: "}") { i += 1; return done(true) }
          if !order.isEmpty { guard s[i] == UInt8(ascii: ",") else { throw fail("no comma") }; i += 1; space(); guard i < s.count else { return done(false) } }
          guard s[i] == UInt8(ascii: "\"") else { throw fail("no name") }; let (key, whole) = try text(); space(); guard whole, i < s.count else { return done(false) }
          guard s[i] == UInt8(ascii: ":") else { throw fail("no colon") }; i += 1; guard let one = try value(inside: true) else { return done(false) }
          if all.updateValue(one, forKey: key) == nil { order.append(key) }; if !one.isComplete { return done(false) }
        }
      case UInt8(ascii: "["):
        i += 1; var all: [GeneratedContent] = []
        while true {
          space(); guard i < s.count else { return .init(.array(all), isComplete: false) }
          if s[i] == UInt8(ascii: "]") { i += 1; return .init(.array(all), isComplete: true) }
          if !all.isEmpty { guard s[i] == UInt8(ascii: ",") else { throw fail("no comma") }; i += 1 }
          guard let one = try value(inside: true) else { return .init(.array(all), isComplete: false) }; all.append(one); if !one.isComplete { return .init(.array(all), isComplete: false) }
        }
      case UInt8(ascii: "\""): let (v, whole) = try text(); return .init(.string(v), isComplete: whole)
      default:
        let start = i; while i < s.count, !(s[i] == 44 || s[i] == 125 || s[i] == 93 || s[i] <= 32) { i += 1 }; let word = String(decoding: s[start..<i], as: UTF8.self), last = i == s.count
        for (name, kind) in [("true", Kind.bool(true)), ("false", .bool(false)), ("null", .null)] { if word == name { return .init(kind, isComplete: true) }; if last, name.hasPrefix(word) { return nil } }
        if last, inside { if word.allSatisfy({ "+-.eE0123456789".contains($0) }) { return nil } }
        guard word.first.map({ $0 == "-" || $0.isASCII && $0.isNumber }) == true, let number = Double(word), number.isFinite else { i = start; throw fail(word) }; return .init(.number(number), isComplete: true)
      }
    }
    mutating func text() throws -> (String, Bool) {
      i += 1; var out: [UInt8] = []
      while i < s.count {
        let c = s[i]; if c == UInt8(ascii: "\"") { i += 1; return (String(decoding: out, as: UTF8.self), true) }
        guard c == UInt8(ascii: "\\") else { out.append(c); i += 1; continue }
        guard i + 1 < s.count else { break }
        switch s[i + 1] {
        case UInt8(ascii: "n"): out.append(10); case UInt8(ascii: "t"): out.append(9); case UInt8(ascii: "r"): out.append(13); case UInt8(ascii: "b"): out.append(8); case UInt8(ascii: "f"): out.append(12)
        case UInt8(ascii: "u"):
          func unit(_ at: Int) -> UInt32? { at + 4 <= s.count ? UInt32(String(decoding: s[at..<at + 4], as: UTF8.self), radix: 16) : nil }
          guard i + 6 <= s.count else { i = s.count; return (Self.clean(out), false) }; guard var code = unit(i + 2) else { throw fail("a wrong character") }
          if (0xD800..<0xDC00).contains(code) { guard i + 12 <= s.count else { i = s.count; return (Self.clean(out), false) }; if s[i + 6] == 92, let low = unit(i + 8), (0xDC00..<0xE000).contains(low) { code = 0x10000 + (code - 0xD800) << 10 + (low - 0xDC00); i += 6 } }
          out += Array(String(UnicodeScalar(code) ?? "\u{FFFD}").utf8); i += 4
        case let other: out.append(other)
        }
        i += 2
      }
      i = s.count; return (Self.clean(out), false)
    }
    /// Without the first bytes of a character that isn't there yet
    static func clean(_ bytes: [UInt8]) -> String { var b = bytes[...]; for _ in 0..<3 { if let text = String(validatingUTF8: b.map { CChar(bitPattern: $0) } + [0]) { return text }; b = b.dropLast() }; return String(decoding: bytes, as: UTF8.self) }
  }
}

/// Stays the same while one answer is written
public struct GenerationID: Hashable, Sendable { private let id = UUID(); public init() {} }

protocol Missable {}
extension Optional: Missable {}
extension Optional: PromptRepresentable, InstructionsRepresentable, ConvertibleToGeneratedContent where Wrapped: ConvertibleToGeneratedContent { public var generatedContent: GeneratedContent { self?.generatedContent ?? GeneratedContent(kind: .null) } }
extension Optional: ConvertibleFromGeneratedContent where Wrapped: ConvertibleFromGeneratedContent { public init(_ content: GeneratedContent) throws { if case .null = content.kind { self = nil } else { self = try Wrapped(content) } } }
extension Optional: Generable where Wrapped: Generable { public typealias PartiallyGenerated = Wrapped.PartiallyGenerated?; public static var generationSchema: GenerationSchema { Wrapped.generationSchema } }
extension String: Generable {
  public static var generationSchema: GenerationSchema { GenerationSchema(name: "String", .value("string", [])) }
  public var generatedContent: GeneratedContent { GeneratedContent(kind: .string(self)) }
  public init(_ content: GeneratedContent) throws { guard case .string(let v) = content.kind else { throw content.wrong("a text") }; self = v }
}
extension Bool: Generable {
  public static var generationSchema: GenerationSchema { GenerationSchema(name: "Bool", .value("boolean", [])) }
  public var generatedContent: GeneratedContent { GeneratedContent(kind: .bool(self)) }
  public init(_ content: GeneratedContent) throws { guard case .bool(let v) = content.kind else { throw content.wrong("true or false") }; self = v }
}
extension Int: Generable {
  public static var generationSchema: GenerationSchema { GenerationSchema(name: "Int", .value("integer", [])) }
  public var generatedContent: GeneratedContent { GeneratedContent(kind: .number(Double(self))) }
  public init(_ content: GeneratedContent) throws { guard case .number(let v) = content.kind, let whole = Int(exactly: v) else { throw content.wrong("a whole number") }; self = whole }
}
extension Double: Generable {
  public static var generationSchema: GenerationSchema { GenerationSchema(name: "Double", .value("number", [])) }
  public var generatedContent: GeneratedContent { GeneratedContent(kind: .number(self)) }
  public init(_ content: GeneratedContent) throws { guard case .number(let v) = content.kind else { throw content.wrong("a number") }; self = v }
}
extension Float: Generable {
  public static var generationSchema: GenerationSchema { GenerationSchema(name: "Float", .value("number", [])) }
  public var generatedContent: GeneratedContent { GeneratedContent(kind: .number(Double(self))) }
  public init(_ content: GeneratedContent) throws { guard case .number(let v) = content.kind else { throw content.wrong("a number") }; self = Float(v) }
}
extension Decimal: Generable {
  public static var generationSchema: GenerationSchema { GenerationSchema(name: "Decimal", .value("number", [])) }
  public var generatedContent: GeneratedContent { GeneratedContent(kind: .number(NSDecimalNumber(decimal: self).doubleValue)) }
  public init(_ content: GeneratedContent) throws { guard case .number(let v) = content.kind, let whole = Decimal(string: "\(v)", locale: Locale(identifier: "en_US_POSIX")) else { throw content.wrong("a number") }; self = whole }
}
extension Array: PromptRepresentable where Element: PromptRepresentable { public var promptRepresentation: Prompt { return Prompt(joining: map(\.promptRepresentation)) } }
extension Array: InstructionsRepresentable where Element: InstructionsRepresentable { public var instructionsRepresentation: Instructions { return Instructions(joining: map(\.instructionsRepresentation)) } }
extension Array: ConvertibleToGeneratedContent where Element: ConvertibleToGeneratedContent { public var generatedContent: GeneratedContent { GeneratedContent(kind: .array(map(\.generatedContent))) } }
extension Array: ConvertibleFromGeneratedContent where Element: ConvertibleFromGeneratedContent { public init(_ content: GeneratedContent) throws { guard case .array(let all) = content.kind else { throw content.wrong("a list") }; self = try all.map { try Element($0) } } }
extension Array: Generable where Element: Generable { public typealias PartiallyGenerated = [Element.PartiallyGenerated]; public static var generationSchema: GenerationSchema { GenerationSchema(name: "Array<\(Element.self)>", .list(.type { Element.generationSchema }, [])) } }
extension Never: Generable {
  public static var generationSchema: GenerationSchema { GenerationSchema(name: "Never", .null) }
  public var generatedContent: GeneratedContent { switch self {} }
  public init(_ content: GeneratedContent) throws { throw content.wrong("anything") }
}

@attached(extension, conformances: Generable, names: named(init(_:)), named(generatedContent)) @attached(member, names: named(PartiallyGenerated), named(generationSchema)) public macro Generable(description: String? = nil) = #externalMacro(module: "FoundationModelsMacros", type: "GenerableMacro")
@attached(extension, conformances: Generable, names: named(init(_:)), named(generatedContent)) @attached(member, names: named(PartiallyGenerated), named(generationSchema)) public macro Generable(description: String? = nil, representNilExplicitlyInGeneratedContent: Bool) = #externalMacro(module: "FoundationModelsMacros", type: "GenerableMacro")
@attached(extension, conformances: Generable, names: named(init(_:)), named(generatedContent)) @attached(member, names: named(PartiallyGenerated), named(generationSchema)) public macro Generable(name: String, description: String? = nil, representNilExplicitlyInGeneratedContent: Bool = false) = #externalMacro(module: "FoundationModelsMacros", type: "GenerableMacro")
@attached(peer) public macro Guide(description: String) = #externalMacro(module: "FoundationModelsMacros", type: "GuideMacro")
@attached(peer) public macro Guide<T: Generable>(description: String? = nil, _ guides: GenerationGuide<T>...) = #externalMacro(module: "FoundationModelsMacros", type: "GuideMacro")
@attached(peer) public macro Guide<Output>(description: String? = nil, _ guides: Regex<Output>) = #externalMacro(module: "FoundationModelsMacros", type: "GuideMacro")
@attached(peer) public macro Guide(key: String, description: String? = nil) = #externalMacro(module: "FoundationModelsMacros", type: "GuideMacro")
@attached(peer) public macro Guide<T: Generable>(key: String, description: String? = nil, _ guides: GenerationGuide<T>...) = #externalMacro(module: "FoundationModelsMacros", type: "GuideMacro")
@attached(peer) public macro Guide<Output>(key: String, description: String? = nil, _ guides: Regex<Output>) = #externalMacro(module: "FoundationModelsMacros", type: "GuideMacro")

/// A limit on what the model writes. It goes into the schema.
public struct GenerationGuide<Value>: Sendable { let limits: [Limit]; init(_ limits: Limit...) { self.limits = limits } }
indirect enum Limit: Sendable { case words([String]), pattern(String), least(Double), most(Double), count(least: Int?, most: Int?), element([Limit]) }
extension GenerationGuide where Value == String {
  public static func constant(_ value: String) -> Self { Self(.words([value])) }
  public static func anyOf(_ values: [String]) -> Self { Self(.words(values)) }
  /// Patterns made with a regular expression's text go into the schema. Others can't be read back, and set no limit.
  public static func pattern<Output>(_ regex: Regex<Output>) -> Self { "\(regex)".isEmpty ? Self() : literal(regex).map { Self(.pattern($0)) } ?? Self() }
}
private func literal<Output>(_ regex: Regex<Output>) -> String? { regex._literalPattern }
extension GenerationGuide where Value: Numeric & Comparable {
  private static func number(_ v: Value) -> Double { Double("\(v)") ?? 0 }
  public static func minimum(_ value: Value) -> Self { Self(.least(number(value))) }
  public static func maximum(_ value: Value) -> Self { Self(.most(number(value))) }
  public static func range(_ range: ClosedRange<Value>) -> Self { Self(.least(number(range.lowerBound)), .most(number(range.upperBound))) }
}
/// For `@Guide`, which doesn't say what the array holds.
extension GenerationGuide where Value == [Never] {
  public static func minimumCount(_ count: Int) -> Self { Self(.count(least: count, most: nil)) }
  public static func maximumCount(_ count: Int) -> Self { Self(.count(least: nil, most: count)) }
  public static func count(_ count: Int) -> Self { Self(.count(least: count, most: count)) }
  public static func count(_ range: ClosedRange<Int>) -> Self { Self(.count(least: range.lowerBound, most: range.upperBound)) }
}
extension GenerationGuide {
  public static func minimumCount<Element>(_ count: Int) -> Self where Value == [Element] { Self(.count(least: count, most: nil)) }
  public static func maximumCount<Element>(_ count: Int) -> Self where Value == [Element] { Self(.count(least: nil, most: count)) }
  public static func count<Element>(_ count: Int) -> Self where Value == [Element] { Self(.count(least: count, most: count)) }
  public static func count<Element>(_ range: ClosedRange<Int>) -> Self where Value == [Element] { Self(.count(least: range.lowerBound, most: range.upperBound)) }
  public static func element<Element>(_ guide: GenerationGuide<Element>) -> Self where Value == [Element] { Self(.element(guide.limits)) }
}
