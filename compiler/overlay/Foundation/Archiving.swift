// The typed forms of NSKeyedUnarchiver.
extension NSKeyedUnarchiver {
  public convenience init(forReadingFrom data: Data) throws {
    guard data.starts(with: Array("bplist".utf8)) || data.starts(with: Array("<?xml".utf8)) else { throw CocoaError(.fileReadCorruptFile) }
    self.init(forReadingWith: data); requiresSecureCoding = true
  }
  /// GNUstep's own versions of these ignore the classes and give no errors.
  public class func unarchivedObject<T: NSObject & NSCoding>(ofClass type: T.Type, from data: Data) throws -> T? { try unarchivedObject(ofClasses: [type], from: data) as? T }
  public class func unarchivedArrayOfObjects<T: NSObject & NSCoding>(ofClass type: T.Type, from data: Data) throws -> [T]? { try unarchivedArrayOfObjects(ofClasses: [type], from: data) as? [T] }
  /// Throws if one of the objects has another class.
  public class func unarchivedArrayOfObjects(ofClasses classes: [AnyClass], from data: Data) throws -> [Any]? {
    let list = try unarchivedObject(ofClasses: [NSArray.self] + classes, from: data)
    guard let list = list as? [Any], list.allSatisfy({ object in classes.contains { (object as AnyObject).isKind(of: $0) } }) else { throw CocoaError(.coderReadCorrupt) }
    return list
  }
  public class func unarchivedDictionary<K: NSObject & NSCopying & NSCoding, V: NSObject & NSCoding>(ofKeyClass keys: K.Type, objectClass values: V.Type, from data: Data) throws -> [K: V]? {
    try unarchivedObject(ofClasses: [NSDictionary.self, keys, values], from: data) as? [K: V]
  }
  public class func unarchivedObject(ofClasses classes: [AnyClass], from data: Data) throws -> Any? {
    let reader = try NSKeyedUnarchiver(forReadingFrom: data); defer { reader.finishDecoding() }
    guard let object = reader.decodeObject(forKey: NSKeyedArchiveRootObjectKey) else { return nil }
    // Whoever asks for a list names the classes of what is in it too. Only the outermost object is checked here.
    guard classes.contains(where: { (object as AnyObject).isKind(of: $0) }) else {
      throw CocoaError(.coderReadCorrupt, userInfo: [NSDebugDescriptionErrorKey: "value for key '\(NSKeyedArchiveRootObjectKey)' was of unexpected class '\(type(of: object))'"])
    }
    return object
  }
  public class func unarchiveTopLevelObjectWithData(_ data: Data) throws -> Any? {
    let reader = try NSKeyedUnarchiver(forReadingFrom: data); reader.requiresSecureCoding = false
    defer { reader.finishDecoding() }
    return reader.decodeObject(forKey: "root")
  }
}

extension NSCoder {
  public func decodeObject<T: NSObject & NSCoding>(of type: T.Type, forKey key: String) -> T? { (decodeObject(of: type as AnyClass, forKey: key) as AnyObject?) as? T }
  public func decodeObject(of types: [AnyClass]?, forKey key: String) -> Any? { decodeObject(forKey: key).flatMap { object in types?.contains { (object as AnyObject).isKind(of: $0) } ?? true ? object : nil } }
  public func decodeArrayOfObjects<T: NSObject & NSCoding>(ofClass type: T.Type, forKey key: String) -> [T]? { decodeArrayOfObjects(ofClasses: [type], forKey: key) as? [T] }
  /// nil if one of the objects has another class
  public func decodeArrayOfObjects(ofClasses types: [AnyClass], forKey key: String) -> [Any]? {
    guard let list = decodeObject(forKey: key) as? [Any], list.allSatisfy({ object in types.contains { (object as AnyObject).isKind(of: $0) } }) else { return nil }
    return list
  }
  public func decodeDictionary<K: NSObject & NSCopying & NSCoding, V: NSObject & NSCoding>(withKeyClass keys: K.Type, objectClass values: V.Type, forKey key: String) -> [K: V]? {
    guard let found = decodeObject(forKey: key) as? NSDictionary else { return nil }
    var result: [K: V] = [:]
    for (k, v) in found { guard let k = k as? K, let v = v as? V else { return nil }; result[k] = v }
    return result
  }
}

/// The name under which the outermost object is stored
public let NSKeyedArchiveRootObjectKey = "root"

extension NSKeyedArchiver {
  private static let store = AssociatedKey()
  public convenience init(requiringSecureCoding: Bool) {
    let data = NSMutableData()
    self.init(forWritingWith: data); requiresSecureCoding = requiringSecureCoding
    objc_setAssociatedObject(self, Self.store.address, data, .OBJC_ASSOCIATION_RETAIN)
  }
  /// What was archived. Asking for it ends the archive.
  public var encodedData: Data {
    guard let data = objc_getAssociatedObject(self, Self.store.address) as? NSMutableData else { return Data() }
    if data.length == 0 { finishEncoding() }
    return data as Data
  }
  public class func archivedData(withRootObject object: Any, requiringSecureCoding: Bool) throws -> Data {
    if requiringSecureCoding, let kind = type(of: object as AnyObject) as? any NSCoding.Type, (kind as? any NSSecureCoding.Type)?.supportsSecureCoding == false {
      throw CocoaError(.coderInvalidValue, userInfo: [NSDebugDescriptionErrorKey: "This decoder will only decode classes that adopt NSSecureCoding. Class '\(kind)' does not adopt it."])
    }
    let writer = NSKeyedArchiver(requiringSecureCoding: requiringSecureCoding)
    writer.encode(object, forKey: NSKeyedArchiveRootObjectKey); writer.finishEncoding()
    return writer.encodedData
  }
}
private struct AssociatedKey: @unchecked Sendable { let address = UnsafeRawPointer(UnsafeMutablePointer<UInt8>.allocate(capacity: 1)) }
public let NSDebugDescriptionErrorKey = "NSDebugDescription"
extension CocoaError.Code {
  public static let coderReadCorrupt = Self(rawValue: 4864), coderValueNotFound = Self(rawValue: 4865), coderInvalidValue = Self(rawValue: 4866)
}
extension CocoaError {
  public static var coderReadCorrupt: Code { .coderReadCorrupt }
  public static var coderValueNotFound: Code { .coderValueNotFound }
  public static var coderInvalidValue: Code { .coderInvalidValue }
}

// Codable values inside archives. In an array, because a property list can't be a single string or number.
extension NSKeyedArchiver {
  public func encodeEncodable<T: Encodable>(_ value: T, forKey key: String) throws {
    let encoder = PropertyListEncoder(); encoder.outputFormat = .binary
    encode(try encoder.encode([value]) as NSData, forKey: key)
  }
}
extension NSKeyedUnarchiver {
  public func decodeTopLevelObject<T: NSObject & NSCoding>(of type: T.Type, forKey key: String) throws -> T? { try decodeTopLevelObject(of: [type], forKey: key) as? T }
  public func decodeTopLevelObject(of types: [AnyClass]?, forKey key: String) throws -> Any? {
    guard containsValue(forKey: key) else { return nil }
    let object = try decodeTopLevelObject(forKey: key)
    guard types?.contains(where: { (object as AnyObject).isKind(of: $0) }) ?? true else { throw CocoaError(.coderReadCorrupt) }
    return object
  }
  public func decodeTopLevelDecodable<T: Decodable>(_ type: T.Type, forKey key: String) throws -> T? {
    guard let data = decodeObject(of: NSData.self, forKey: key) else { return nil }
    return try PropertyListDecoder().decode([T].self, from: data as Data).first
  }
  /// A value that can't be read counts as an error of the whole archive.
  public func decodeDecodable<T: Decodable>(_ type: T.Type, forKey key: String) -> T? {
    do { return try decodeTopLevelDecodable(type, forKey: key) } catch { failWithError(error); return nil }
  }
  public static func unarchivedArrayOfObjects<T: NSObject & NSCoding>(ofClass kind: T.Type, from data: Data) throws -> [T]? { try unarchivedObject(ofClasses: [NSArray.self, kind], from: data) as? [T] }
  public static func unarchivedArrayOfObjects(ofClasses classes: [AnyClass], from data: Data) throws -> [Any]? { try unarchivedObject(ofClasses: [NSArray.self] + classes, from: data) as? [Any] }
  public static func unarchivedDictionary<K: NSObject & NSCopying & NSCoding, V: NSObject & NSCoding>(ofKeyClass key: K.Type, objectClass kind: V.Type, from data: Data) throws -> [K: V]? {
    try unarchivedObject(ofClasses: [NSDictionary.self, key, kind], from: data) as? [K: V]
  }
  public static func unarchivedDictionary(keysOfClasses keys: [AnyClass], objectsOfClasses objects: [AnyClass], from data: Data) throws -> [AnyHashable: Any]? {
    try unarchivedObject(ofClasses: [NSDictionary.self] + keys + objects, from: data) as? [AnyHashable: Any]
  }
}
private let policyKey = AssociatedKey(), errorKey = AssociatedKey()
extension NSCoder {
  public enum DecodingFailurePolicy: Int, Sendable { case raiseException, setErrorAndReturn }
  public var decodingFailurePolicy: DecodingFailurePolicy {
    get { (objc_getAssociatedObject(self, policyKey.address) as? Int).flatMap(DecodingFailurePolicy.init) ?? .raiseException }
    set { objc_setAssociatedObject(self, policyKey.address, newValue.rawValue, .OBJC_ASSOCIATION_RETAIN) }
  }
  /// The first error, after which nothing more is read.
  public var error: (any Error)? { objc_getAssociatedObject(self, errorKey.address) as? any Error }
  public func failWithError(_ error: any Error) {
    guard decodingFailurePolicy == .setErrorAndReturn else { NSException(name: .invalidUnarchiveOperationException, reason: "\(error)", userInfo: nil).raise(); return }
    if self.error == nil { objc_setAssociatedObject(self, errorKey.address, error as NSError, .OBJC_ASSOCIATION_RETAIN) }
  }
  public func decodeArrayOfObjects<T: NSObject & NSSecureCoding>(ofClass kind: T.Type, forKey key: String) -> [T]? { decodeObject(of: [NSArray.self, kind], forKey: key) as? [T] }
  public func decodeArrayOfObjects(ofClasses classes: [AnyClass], forKey key: String) -> [Any]? { decodeObject(of: [NSArray.self] + classes, forKey: key) as? [Any] }
  public func decodeDictionary<K: NSObject & NSCopying & NSSecureCoding, V: NSObject & NSSecureCoding>(withKeyClass keyKind: K.Type, objectClass kind: V.Type, forKey key: String) -> [K: V]? {
    decodeObject(of: [NSDictionary.self, keyKind, kind], forKey: key) as? [K: V]
  }
  public func decodeDictionary(withKeysOfClasses keys: [AnyClass], objectsOfClasses objects: [AnyClass], forKey key: String) -> [AnyHashable: Any]? {
    decodeObject(of: [NSDictionary.self] + keys + objects, forKey: key) as? [AnyHashable: Any]
  }
  /// UIKit has these for Objective-C too.
  @_disfavoredOverload public func decodeCGPoint(forKey key: String) -> CGPoint { (self as? NSKeyedUnarchiver)?.decodePoint(forKey: key) ?? .zero }
  @_disfavoredOverload public func decodeCGSize(forKey key: String) -> CGSize { (self as? NSKeyedUnarchiver)?.decodeSize(forKey: key) ?? .zero }
  @_disfavoredOverload public func decodeCGRect(forKey key: String) -> CGRect { (self as? NSKeyedUnarchiver)?.decodeRect(forKey: key) ?? .zero }
  public func decodeTopLevelObject<T: NSObject & NSCoding>(of kind: T.Type, forKey key: String) throws -> T? { let value = decodeObject(of: kind, forKey: key); if let error { throw error }; return value }
  public func decodeTopLevelObject(of classes: [AnyClass], forKey key: String) throws -> Any? { let value = decodeObject(of: classes, forKey: key); if let error { throw error }; return value }
}
extension NSExceptionName {
  public static let invalidArchiveOperationException = Self(rawValue: "NSInvalidArchiveOperationException"), invalidUnarchiveOperationException = Self(rawValue: "NSInvalidUnarchiveOperationException")
  public static let decimalNumberExactnessException = Self(rawValue: "NSDecimalNumberExactnessException"), decimalNumberOverflowException = Self(rawValue: "NSDecimalNumberOverflowException")
  public static let decimalNumberUnderflowException = Self(rawValue: "NSDecimalNumberUnderflowException"), decimalNumberDivideByZeroException = Self(rawValue: "NSDecimalNumberDivideByZeroException")
}
