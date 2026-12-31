import Foundation

public struct NSValueTransformerName: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
  public static let negateBooleanTransformerName = Self("NSNegateBoolean"), isNilTransformerName = Self("NSIsNil"), isNotNilTransformerName = Self("NSIsNotNil")
  public static let unarchiveFromDataTransformerName = Self("NSUnarchiveFromData"), keyedUnarchiveFromDataTransformerName = Self("NSKeyedUnarchiveFromData"), secureUnarchiveFromDataTransformerName = Self("NSSecureUnarchiveFromData")
}
/// An initializer of a class can only hand out a new object, one of a protocol can hand out an old one.
public protocol _RegisteredTransformer {}
extension _RegisteredTransformer {
  public init?(forName name: NSValueTransformerName) { guard let found = ValueTransformer.find(name) as? Self else { return nil }; self = found }
}
open class ValueTransformer: NSObject, _RegisteredTransformer {
  public override init() { super.init() }
  nonisolated(unsafe) private static var known: [NSValueTransformerName: ValueTransformer] = [
    .negateBooleanTransformerName: Simple { !(($0 as? NSNumber)?.boolValue ?? false) }, .isNilTransformerName: Simple { $0 == nil }, .isNotNilTransformerName: Simple { $0 != nil },
    .unarchiveFromDataTransformerName: NSSecureUnarchiveFromDataTransformer(), .keyedUnarchiveFromDataTransformerName: NSSecureUnarchiveFromDataTransformer(), .secureUnarchiveFromDataTransformerName: NSSecureUnarchiveFromDataTransformer(),
  ]
  private static let lock = NSLock()
  fileprivate static func find(_ name: NSValueTransformerName) -> ValueTransformer? { lock.withLock { known[name] } }
  open class func setValueTransformer(_ transformer: ValueTransformer?, forName name: NSValueTransformerName) { lock.withLock { known[name] = transformer } }
  open class func valueTransformerNames() -> [NSValueTransformerName] { lock.withLock { Array(known.keys) } }
  open class func transformedValueClass() -> AnyClass { NSObject.self }
  open class func allowsReverseTransformation() -> Bool { false }
  open func transformedValue(_ value: Any?) -> Any? { value }
  open func reverseTransformedValue(_ value: Any?) -> Any? { transformedValue(value) }
}
private final class Simple: ValueTransformer { let work: (Any?) -> Bool; init(_ work: @escaping (Any?) -> Bool) { self.work = work; super.init() }; override func transformedValue(_ value: Any?) -> Any? { NSNumber(value: work(value)) } }
/*@objc(NSSecureUnarchiveFromDataTransformer)*/ open class NSSecureUnarchiveFromDataTransformer: ValueTransformer {
  /*@objc(allowedTopLevelClasses)*/ open class var allowedTopLevelClasses: [AnyClass] { [NSArray.self, NSDictionary.self, NSSet.self, NSString.self, NSNumber.self, NSDate.self, NSData.self, NSURL.self, NSUUID.self, NSNull.self] }
  open override class func allowsReverseTransformation() -> Bool { true }
  open override func transformedValue(_ value: Any?) -> Any? { (value as? Data).flatMap { try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData($0) } }
  open override func reverseTransformedValue(_ value: Any?) -> Any? { value.flatMap { try? NSKeyedArchiver.archivedData(withRootObject: $0, requiringSecureCoding: false) } }
}
