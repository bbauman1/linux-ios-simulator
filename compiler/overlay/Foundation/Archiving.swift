// The typed forms of NSKeyedUnarchiver.
extension NSKeyedUnarchiver {
  public convenience init(forReadingFrom data: Data) throws {
    guard data.starts(with: Array("bplist".utf8)) || data.starts(with: Array("<?xml".utf8)) else { throw CocoaError(.fileReadCorruptFile) }
    self.init(forReadingWith: data); requiresSecureCoding = true
  }
  public class func unarchivedObject<T: NSObject & NSCoding>(ofClass type: T.Type, from data: Data) throws -> T? { try __unarchivedObject(of: type, from: data) as? T }
  public class func unarchivedObject(ofClasses classes: [AnyClass], from data: Data) throws -> Any? {
    let all = NSMutableSet(); for type in classes { all.add(type) }
    return try __unarchivedObject(ofClasses: all, from: data)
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
}
