import Foundation

// Newer ways to save and read objects, which Linux Foundation lacks. Reading asks for the classes that may come, as on Apple's systems.
#if !SIM_OBJC_RUNTIME

/// Foundation turns some of what it reads into Swift's own values, while the caller asked for a class.
private func fitted<T>(_ value: Any, _ kind: T.Type) -> T? { value as? T ?? (value as AnyObject) as? T }
private func array<T>(_ value: Any?, _ kind: T.Type) -> [T]? {
  guard let all = value as? [Any] else { return nil }
  let made = all.compactMap { fitted($0, kind) }; return made.count == all.count ? made : nil
}
private func dictionary<K: Hashable, V>(_ value: Any?, _ key: K.Type, _ kind: V.Type) -> [K: V]? {
  guard let all = value as? [AnyHashable: Any] else { return nil }
  var made: [K: V] = [:]
  for (k, v) in all { guard let k = fitted(k.base, key), let v = fitted(v, kind) else { return nil }; made[k] = v }
  return made
}

extension NSKeyedArchiver {
  /// Saves a Codable value as a property list of its own.
  public func encodeEncodable<T: Encodable>(_ value: T, forKey key: String) throws {
    let writer = PropertyListEncoder(); writer.outputFormat = .binary
    encode(try writer.encode([value]) as NSData, forKey: key)
  }
}
extension NSKeyedUnarchiver {
  public func decodeTopLevelDecodable<T: Decodable>(_ type: T.Type, forKey key: String) throws -> T? {
    guard containsValue(forKey: key), let data = decodeObject(of: NSData.self, forKey: key) else { return nil }
    return try PropertyListDecoder().decode([T].self, from: data as Data).first
  }
  /// A value that can't be read counts as an error of the whole archive.
  public func decodeDecodable<T: Decodable>(_ type: T.Type, forKey key: String) -> T? {
    do { return try decodeTopLevelDecodable(type, forKey: key) } catch { failWithError(error); return nil }
  }
  public static func unarchivedArrayOfObjects<T: NSObject & NSCoding>(ofClass kind: T.Type, from data: Data) throws -> [T]? { array(try unarchivedObject(ofClasses: [NSArray.self, kind], from: data), kind) }
  public static func unarchivedArrayOfObjects(ofClasses classes: [AnyClass], from data: Data) throws -> [Any]? { try unarchivedObject(ofClasses: [NSArray.self] + classes, from: data) as? [Any] }
  public static func unarchivedDictionary<K: NSObject & NSCopying & NSCoding, V: NSObject & NSCoding>(ofKeyClass key: K.Type, objectClass kind: V.Type, from data: Data) throws -> [K: V]? {
    dictionary(try unarchivedObject(ofClasses: [NSDictionary.self, key, kind], from: data), key, kind)
  }
  public static func unarchivedDictionary(keysOfClasses keys: [AnyClass], objectsOfClasses objects: [AnyClass], from data: Data) throws -> [AnyHashable: Any]? {
    try unarchivedObject(ofClasses: [NSDictionary.self] + keys + objects, from: data) as? [AnyHashable: Any]
  }
}
extension NSCoder {
  public func decodeArrayOfObjects<T: NSObject & NSSecureCoding>(ofClass kind: T.Type, forKey key: String) -> [T]? { containsValue(forKey: key) ? array(decodeObject(of: [NSArray.self, kind], forKey: key), kind) : nil }
  public func decodeArrayOfObjects(ofClasses classes: [AnyClass], forKey key: String) -> [Any]? { containsValue(forKey: key) ? decodeObject(of: [NSArray.self] + classes, forKey: key) as? [Any] : nil }
  public func decodeDictionary<K: NSObject & NSCopying & NSSecureCoding, V: NSObject & NSSecureCoding>(withKeyClass keyKind: K.Type, objectClass kind: V.Type, forKey key: String) -> [K: V]? {
    containsValue(forKey: key) ? dictionary(decodeObject(of: [NSDictionary.self, keyKind, kind], forKey: key), keyKind, kind) : nil
  }
  public func decodeDictionary(withKeysOfClasses keys: [AnyClass], objectsOfClasses objects: [AnyClass], forKey key: String) -> [AnyHashable: Any]? {
    containsValue(forKey: key) ? decodeObject(of: [NSDictionary.self] + keys + objects, forKey: key) as? [AnyHashable: Any] : nil
  }
  /// Foundation has these too, but says that they don't exist on Linux.
  public func decodeTopLevelObject<T: NSObject & NSCoding>(of kind: T.Type, forKey key: String) throws -> T? { let value = decodeObject(of: kind, forKey: key); if let error { throw error }; return value }
  public func decodeTopLevelObject(of classes: [AnyClass], forKey key: String) throws -> Any? { let value = decodeObject(of: classes, forKey: key); if let error { throw error }; return value }
  public func decodeCGPoint(forKey key: String) -> CGPoint { decodePoint(forKey: key) }
  public func decodeCGSize(forKey key: String) -> CGSize { decodeSize(forKey: key) }
  public func decodeCGRect(forKey key: String) -> CGRect { decodeRect(forKey: key) }
}

#endif
extension NSLocale {
  public var regionCode: String? { object(forKey: .countryCode) as? String }
  /// The language with its script, if the locale names one: zh-Hant for zh-Hant_HK
  public var languageIdentifier: String { [object(forKey: .languageCode), object(forKey: .scriptCode)].compactMap { $0 as? String }.filter { !$0.isEmpty }.joined(separator: "-") }
  public func localizedString(forLocaleIdentifier identifier: String) -> String { (self as Locale).localizedString(forIdentifier: identifier) ?? identifier }
  public func localizedString(forLanguageCode code: String) -> String? { (self as Locale).localizedString(forLanguageCode: code) }
  public func localizedString(forCountryCode code: String) -> String? { (self as Locale).localizedString(forRegionCode: code) }
  public func localizedString(forScriptCode code: String) -> String? { (self as Locale).localizedString(forScriptCode: code) }
  public func localizedString(forVariantCode code: String) -> String? { (self as Locale).localizedString(forVariantCode: code) }
  public func localizedString(forCurrencyCode code: String) -> String? { (self as Locale).localizedString(forCurrencyCode: code) }
  public func localizedString(forCollationIdentifier identifier: String) -> String? { (self as Locale).localizedString(forCollationIdentifier: identifier) }
  public func localizedString(forCollatorIdentifier identifier: String) -> String? { (self as Locale).localizedString(forCollatorIdentifier: identifier) }
}
/// Says why the network can't be used, in an error's userInfo.
public let NSURLErrorNetworkUnavailableReasonKey = "NSURLErrorNetworkUnavailableReasonKey"
