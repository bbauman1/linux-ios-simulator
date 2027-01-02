import Foundation
import Glibc

// Swift's Foundation for Linux can't turn one kind of attributed string into the other. Fonts and colors are UIKit's, so UIKit converts
// the attributes where an app has it. Without UIKit only links stay.
private typealias Convert = @convention(c) (UnsafeRawPointer, UnsafeMutableRawPointer) -> Void
private func uikit(_ name: String) -> Convert? { dlsym(nil, name).map { unsafeBitCast($0, to: Convert.self) } }
private let toObjC = uikit("tapsim_attributes_to_objc"), fromObjC = uikit("tapsim_attributes_from_objc")
private let link = NSAttributedString.Key(rawValue: "NSLink"), image = NSAttributedString.Key(rawValue: "NSImageURL")

private func objcAttributes(_ container: AttributeContainer) -> [NSAttributedString.Key: Any] {
  var result: [NSAttributedString.Key: Any] = [:]
  guard let toObjC else {
    result[link] = container[AttributeScopes.FoundationAttributes.LinkAttribute.self]
    addIntents(container, to: &result)
    return result
  }
  withUnsafePointer(to: container) { toObjC($0, &result) }
  addIntents(container, to: &result)
  return result
}
/// What Markdown text is made of. The block's kind stays the Swift value, where Apple has an NSPresentationIntent.
private func addIntents(_ container: AttributeContainer, to result: inout [NSAttributedString.Key: Any]) {
  if let intent = container[AttributeScopes.FoundationAttributes.PresentationIntentAttribute.self] { result[.presentationIntentAttributeName] = intent }
  if let intent = container[AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.self] { result[.inlinePresentationIntent] = NSNumber(value: intent.rawValue) }
  if let url = container[AttributeScopes.FoundationAttributes.ImageURLAttribute.self] { result[image] = url }
}
private func readIntents(_ attributes: [NSAttributedString.Key: Any], into result: inout AttributeContainer) {
  if let intent = attributes[.presentationIntentAttributeName] as? PresentationIntent { result[AttributeScopes.FoundationAttributes.PresentationIntentAttribute.self] = intent }
  if let intent = attributes[.inlinePresentationIntent] {
    let value = intent as? InlinePresentationIntent ?? (intent as? NSNumber).map { InlinePresentationIntent(rawValue: $0.uintValue) }
    result[AttributeScopes.FoundationAttributes.InlinePresentationIntentAttribute.self] = value
  }
  if let url = attributes[image] as? URL { result[AttributeScopes.FoundationAttributes.ImageURLAttribute.self] = url }
}
private func container(_ attributes: [NSAttributedString.Key: Any]) -> AttributeContainer {
  var result = AttributeContainer()
  guard let fromObjC else {
    result[AttributeScopes.FoundationAttributes.LinkAttribute.self] = attributes[link] as? URL
    readIntents(attributes, into: &result)
    return result
  }
  withUnsafePointer(to: attributes) { fromObjC($0, &result) }
  readIntents(attributes, into: &result)
  return result
}
extension NSAttributedString {
  public convenience init(_ text: AttributedString) {
    let all = NSMutableAttributedString(string: "")
    for run in text.runs { all.append(NSAttributedString(string: String(text[run.range].characters), attributes: objcAttributes(run.attributes))) }
    self.init(attributedString: all)
  }
  public convenience init(markdown: String, options: AttributedString.MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
    self.init(try AttributedString(markdown: markdown, options: options, baseURL: baseURL))
  }
  public convenience init(markdown: Data, options: AttributedString.MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
    self.init(try AttributedString(markdown: markdown, options: options, baseURL: baseURL))
  }
}
extension AttributedString {
  public init(_ text: NSAttributedString) {
    self.init()
    text.enumerateAttributes(in: NSRange(location: 0, length: text.length)) { attributes, range, _ in
      append(AttributedString((text.string as NSString).substring(with: range), attributes: container(attributes)))
    }
  }
}
// With the attributes of one scope, such as \.uiKit. The others stay too, since the scopes' keys can't be listed here.
extension AttributedString {
  public init<S: AttributeScope>(_ text: NSAttributedString, including scope: KeyPath<AttributeScopes, S.Type>) throws { self.init(text) }
  public init<S: AttributeScope>(_ text: NSAttributedString, including scope: S.Type) throws { self.init(text) }
}
extension NSAttributedString {
  public convenience init<S: AttributeScope>(_ text: AttributedString, including scope: KeyPath<AttributeScopes, S.Type>) throws { self.init(text) }
  public convenience init<S: AttributeScope>(_ text: AttributedString, including scope: S.Type) throws { self.init(text) }
}
extension NSAttributedString {
  public convenience init(markdown: String, options: AttributedString.MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
    self.init(try AttributedString(markdown: markdown, options: options, baseURL: baseURL))
  }
  public convenience init(markdown: Data, options: AttributedString.MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
    self.init(try AttributedString(markdown: markdown, options: options, baseURL: baseURL))
  }
  public convenience init(contentsOf url: URL, options: AttributedString.MarkdownParsingOptions = .init(), baseURL: URL? = nil) throws {
    try self.init(markdown: Data(contentsOf: url), options: options, baseURL: baseURL)
  }
}

// `NSAttributedString()`, which Swift's Foundation for Linux lacks. It can't be added as a plain init().
extension NSAttributedString { public convenience init(_empty: Void = ()) { self.init(string: "") } }
extension NSMutableAttributedString { public convenience init(_emptyMutable: Void = ()) { self.init(string: "") } }
#if !SIM_OBJC_RUNTIME  // compiler/overlay/Foundation/Strings.swift has it.
extension NSString {
  /// Numbers in the text look as they do where the person lives.
  public class func localizedStringWithFormat(_ format: NSString, _ arguments: any CVarArg...) -> NSString {
    NSString(string: String(format: format as String, locale: .current, arguments: arguments))
  }
}
#endif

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
