import Foundation

// Attributed strings in files, as Apple writes them: a plain string without attributes, else the pieces, each followed by its attributes.
// Only Foundation's own attributes are written. Colors and fonts are left out.
extension AttributedString: @retroactive Codable {
  private struct Name: CodingKey {
    var stringValue: String
    var intValue: Int? { nil }
    init(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { nil }
  }
  private typealias Scope = AttributeScopes.FoundationAttributes
  private static func each(_ work: (any Piece.Type) throws -> Void) rethrows {
    try work(One<Scope.LinkAttribute>.self); try work(One<Scope.LanguageIdentifierAttribute>.self)
    try work(One<Scope.InlinePresentationIntentAttribute>.self); try work(One<Scope.PresentationIntentAttribute>.self)
  }
  private protocol Piece {
    static func isSet(_ all: AttributeContainer) -> Bool
    static func write(_ from: AttributeContainer, _ to: inout KeyedEncodingContainer<Name>) throws
    static func read(_ from: KeyedDecodingContainer<Name>, _ to: inout AttributeContainer) throws
  }
  private enum One<K: CodableAttributedStringKey>: Piece where K.Value: Sendable {
    static func isSet(_ all: AttributeContainer) -> Bool { all[K.self] != nil }
    static func write(_ from: AttributeContainer, _ to: inout KeyedEncodingContainer<Name>) throws {
      if let value = from[K.self] { try K.encode(value, to: to.superEncoder(forKey: Name(stringValue: K.name))) }
    }
    static func read(_ from: KeyedDecodingContainer<Name>, _ to: inout AttributeContainer) throws {
      let key = Name(stringValue: K.name)
      if from.contains(key) { to[K.self] = try K.decode(from: from.superDecoder(forKey: key)) }
    }
  }

  public func encode(to encoder: any Encoder) throws {
    if !runs.contains(where: { run in var found = false; Self.each { kind in found = found || kind.isSet(run.attributes) }; return found }) {
      var all = encoder.singleValueContainer(); try all.encode(String(characters)); return
    }
    var list = encoder.unkeyedContainer()
    for run in runs {
      try list.encode(String(characters[run.range]))
      var names = list.nestedContainer(keyedBy: Name.self)
      try Self.each { try $0.write(run.attributes, &names) }
    }
  }
  public init(from decoder: any Decoder) throws {
    self.init()
    if let text = try? decoder.singleValueContainer().decode(String.self) { self.append(AttributedString(text)); return }
    // Long texts keep the attributes in a table of their own, and the pieces name its rows.
    var table: UnkeyedDecodingContainer?, list: UnkeyedDecodingContainer
    if let parts = try? decoder.container(keyedBy: Name.self) {
      list = try parts.nestedUnkeyedContainer(forKey: Name(stringValue: "runs")); table = try parts.nestedUnkeyedContainer(forKey: Name(stringValue: "attributeTable"))
    } else { list = try decoder.unkeyedContainer() }
    func attributes(_ names: KeyedDecodingContainer<Name>) throws -> AttributeContainer {
      var result = AttributeContainer(); try Self.each { try $0.read(names, &result) }; return result
    }
    var rows: [AttributeContainer] = []
    while table?.isAtEnd == false { rows.append(try attributes(table!.nestedContainer(keyedBy: Name.self))) }
    while !list.isAtEnd {
      let text = try list.decode(String.self)
      if table != nil {
        let row = try list.decode(Int.self)
        guard rows.indices.contains(row) else { throw DecodingError.dataCorruptedError(in: list, debugDescription: "No attributes with the number \(row)") }
        append(AttributedString(text, attributes: rows[row]))
      } else { append(AttributedString(text, attributes: try attributes(list.nestedContainer(keyedBy: Name.self)))) }
    }
  }
}
