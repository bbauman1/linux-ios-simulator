import Foundation
import Glibc

// Swift's Foundation for Linux can't turn one kind of attributed string into the other. Fonts and colors are UIKit's, so UIKit converts
// the attributes where an app has it. Without UIKit only links stay.
private typealias Convert = @convention(c) (UnsafeRawPointer, UnsafeMutableRawPointer) -> Void
private func uikit(_ name: String) -> Convert? { dlsym(nil, name).map { unsafeBitCast($0, to: Convert.self) } }
private let toObjC = uikit("tapsim_attributes_to_objc"), fromObjC = uikit("tapsim_attributes_from_objc")
private let link = NSAttributedString.Key(rawValue: "NSLink")

private func objcAttributes(_ container: AttributeContainer) -> [NSAttributedString.Key: Any] {
  var result: [NSAttributedString.Key: Any] = [:]
  guard let toObjC else {
    result[link] = container[AttributeScopes.FoundationAttributes.LinkAttribute.self]
    return result
  }
  withUnsafePointer(to: container) { toObjC($0, &result) }
  return result
}
private func container(_ attributes: [NSAttributedString.Key: Any]) -> AttributeContainer {
  var result = AttributeContainer()
  guard let fromObjC else {
    result[AttributeScopes.FoundationAttributes.LinkAttribute.self] = attributes[link] as? URL
    return result
  }
  withUnsafePointer(to: attributes) { fromObjC($0, &result) }
  return result
}
extension NSAttributedString {
  public convenience init(_ text: AttributedString) {
    let all = NSMutableAttributedString(string: "")
    for run in text.runs { all.append(NSAttributedString(string: String(text[run.range].characters), attributes: objcAttributes(run.attributes))) }
    self.init(attributedString: all)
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
// With the attributes of one scope, such as \.uiKit, or an app's own, whose attributes have their own names and values.
// UIKit's and Foundation's always stay too.
@_silgen_name("swift_reflectionMirror_recursiveCount") private func fieldCount(_ type: Any.Type) -> Int
@_silgen_name("swift_reflectionMirror_recursiveChildMetadata")
private func fieldType(_ type: Any.Type, index: Int, fieldMetadata: UnsafeMutableRawPointer) -> Any.Type
private enum OwnKeys {
  private static let lock = NSLock()
  nonisolated(unsafe) private static var known = [ObjectIdentifier: [any AttributedStringKey.Type]]()
  /// A scope is a structure with a field for each of its attributes, and for the scopes in it.
  static func of(_ scope: any AttributeScope.Type) -> [any AttributedStringKey.Type] {
    lock.lock(); defer { lock.unlock() }
    return find(scope)
  }
  private static func find(_ scope: any AttributeScope.Type) -> [any AttributedStringKey.Type] {
    if let keys = known[ObjectIdentifier(scope)] { return keys }
    var keys = [any AttributedStringKey.Type]()
    for i in 0..<fieldCount(scope) {
      let about = UnsafeMutableRawPointer.allocate(byteCount: 64, alignment: 16); defer { about.deallocate() }
      about.initializeMemory(as: UInt8.self, repeating: 0, count: 64)
      let type = fieldType(scope, index: i, fieldMetadata: about)
      if let key = type as? any AttributedStringKey.Type { keys.append(key) }
      else if let inner = type as? any AttributeScope.Type { keys += find(inner) }
    }
    known[ObjectIdentifier(scope)] = keys
    return keys
  }
}
private func add<K: AttributedStringKey>(_ key: K.Type, of attributes: [NSAttributedString.Key: Any], to container: inout AttributeContainer) {
  if container[key] == nil, let value = attributes[.init(rawValue: K.name)] as? K.Value { container[key] = value }
}
private func add<K: AttributedStringKey>(_ key: K.Type, of container: AttributeContainer, to attributes: inout [NSAttributedString.Key: Any]) {
  let name = NSAttributedString.Key(rawValue: K.name)
  if attributes[name] == nil, let value = container[key] { attributes[name] = value }
}
private func container(_ attributes: [NSAttributedString.Key: Any], _ scope: any AttributeScope.Type) -> AttributeContainer {
  var result = container(attributes)
  for key in OwnKeys.of(scope) { add(key, of: attributes, to: &result) }
  return result
}
private func objcAttributes(_ container: AttributeContainer, _ scope: any AttributeScope.Type) -> [NSAttributedString.Key: Any] {
  var result = objcAttributes(container)
  for key in OwnKeys.of(scope) { add(key, of: container, to: &result) }
  return result
}
extension AttributeContainer {
  public init<S: AttributeScope>(_ attributes: [NSAttributedString.Key: Any], including scope: KeyPath<AttributeScopes, S.Type>) throws { self = container(attributes, S.self) }
  public init<S: AttributeScope>(_ attributes: [NSAttributedString.Key: Any], including scope: S.Type) throws { self = container(attributes, scope) }
}
extension Dictionary where Key == NSAttributedString.Key, Value == Any {
  public init(_ container: AttributeContainer) { self = objcAttributes(container) }
  public init<S: AttributeScope>(_ container: AttributeContainer, including scope: KeyPath<AttributeScopes, S.Type>) throws { self = objcAttributes(container, S.self) }
  public init<S: AttributeScope>(_ container: AttributeContainer, including scope: S.Type) throws { self = objcAttributes(container, scope) }
}
extension AttributedString {
  public init<S: AttributeScope>(_ text: NSAttributedString, including scope: KeyPath<AttributeScopes, S.Type>) throws { try self.init(text, including: S.self) }
  public init<S: AttributeScope>(_ text: NSAttributedString, including scope: S.Type) throws {
    self.init()
    text.enumerateAttributes(in: NSRange(location: 0, length: text.length)) { attributes, range, _ in
      append(AttributedString((text.string as NSString).substring(with: range), attributes: container(attributes, scope)))
    }
  }
}
extension NSAttributedString {
  public convenience init<S: AttributeScope>(_ text: AttributedString, including scope: KeyPath<AttributeScopes, S.Type>) throws { try self.init(text, including: S.self) }
  public convenience init<S: AttributeScope>(_ text: AttributedString, including scope: S.Type) throws {
    let all = NSMutableAttributedString(string: "")
    for run in text.runs { all.append(NSAttributedString(string: String(text[run.range].characters), attributes: objcAttributes(run.attributes, scope))) }
    self.init(attributedString: all)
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
