import Foundation

// Written as open source Foundation does it: a text alone, or each run's text and then its attributes by name. Long texts come with a
// table of attributes and only their numbers beside the runs. Foundation's own attributes are kept, as on iOS, others are left out.
extension AttributedString: @retroactive Codable {
  private typealias Own = AttributeScopes.FoundationAttributes
  private struct Name: CodingKey {
    let stringValue: String
    var intValue: Int? { nil }
    init(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { nil }
  }
  private enum Parts: String, CodingKey { case runs, attributeTable }
  private struct Attributes: Codable {
    var all: AttributeContainer
    init(_ all: AttributeContainer) { self.all = all }
    init(from decoder: any Decoder) throws {
      all = AttributeContainer()
      let values = try decoder.container(keyedBy: Name.self)
      func read<K: AttributedStringKey>(_ key: K.Type) throws where K.Value: Decodable { all[key] = try values.decodeIfPresent(K.Value.self, forKey: Name(stringValue: K.name)) }
      try read(Own.LinkAttribute.self); try read(Own.ImageURLAttribute.self); try read(Own.InlinePresentationIntentAttribute.self)
      try read(Own.PresentationIntentAttribute.self); try read(Own.LanguageIdentifierAttribute.self)
    }
    func encode(to encoder: any Encoder) throws {
      var values = encoder.container(keyedBy: Name.self)
      func write<K: AttributedStringKey>(_ key: K.Type) throws where K.Value: Encodable { try values.encodeIfPresent(all[key], forKey: Name(stringValue: K.name)) }
      try write(Own.LinkAttribute.self); try write(Own.ImageURLAttribute.self); try write(Own.InlinePresentationIntentAttribute.self)
      try write(Own.PresentationIntentAttribute.self); try write(Own.LanguageIdentifierAttribute.self)
    }
  }
  public init(from decoder: any Decoder) throws {
    if let text = try? decoder.singleValueContainer().decode(String.self) { self.init(text); return }
    self.init()
    var table: [Attributes]?, runs: any UnkeyedDecodingContainer
    if let parts = try? decoder.container(keyedBy: Parts.self) {
      table = try parts.decode([Attributes].self, forKey: .attributeTable); runs = try parts.nestedUnkeyedContainer(forKey: .runs)
    } else { runs = try decoder.unkeyedContainer() }
    while !runs.isAtEnd {
      let text = try runs.decode(String.self)
      guard let table else { append(AttributedString(text, attributes: try runs.decode(Attributes.self).all)); continue }
      let index = try runs.decode(Int.self)
      guard table.indices.contains(index) else { throw DecodingError.dataCorruptedError(in: runs, debugDescription: "No attributes with the number \(index)") }
      append(AttributedString(text, attributes: table[index].all))
    }
  }
  public func encode(to encoder: any Encoder) throws {
    if runs.allSatisfy({ $0.attributes == AttributeContainer() }) {
      var text = encoder.singleValueContainer()
      return try text.encode(String(characters))
    }
    var all = encoder.unkeyedContainer()
    for run in runs { try all.encode(String(self[run.range].characters)); try all.encode(Attributes(run.attributes)) }
  }
}
