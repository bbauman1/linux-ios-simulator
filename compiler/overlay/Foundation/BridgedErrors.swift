// Error enums of Objective-C headers (NS_ERROR_ENUM). The compiler makes a struct for each, such as `SDWebImageError`, that holds
// an NSError and says that it conforms to _BridgedStoredNSError. It finds these protocols by name.

public protocol _BridgedStoredNSError: _ObjectiveCBridgeableError, CustomNSError, Hashable {
  associatedtype Code: _ErrorCodeProtocol, RawRepresentable where Code.RawValue: FixedWidthInteger
  var _nsError: NSError { get }
  init(_nsError error: NSError)
}
/// The enum with the codes
public protocol _ErrorCodeProtocol: Equatable { associatedtype _ErrorType: _BridgedStoredNSError where _ErrorType.Code == Self }

extension _BridgedStoredNSError {
  public init?(_bridgedNSError error: __shared NSError) {
    guard error.domain == Self.errorDomain else { return nil }
    self.init(_nsError: error)
  }
  public init(_ code: Code, userInfo: [String: Any] = [:]) {
    self.init(_nsError: NSError(domain: Self.errorDomain, code: numericCast(code.rawValue), userInfo: userInfo))
  }
  /// A C enum takes every number, also those that have no name.
  public var code: Code { Code(rawValue: numericCast(_nsError.code))! }
  public var errorCode: Int { Int(_nsError.code) }
  public var userInfo: [String: Any] { errorUserInfo }
  public var errorUserInfo: [String: Any] { _nsError.userInfo as? [String: Any] ?? [:] }
  public var localizedDescription: String { _nsError.localizedDescription }
  /// `error as NSError` gives the one inside.
  public func _getEmbeddedNSError() -> AnyObject? { _nsError }
  public static func == (a: Self, b: Self) -> Bool { a._nsError.isEqual(b._nsError) }
  public func hash(into hasher: inout Hasher) { hasher.combine(_nsError.code) }
}
extension _ErrorCodeProtocol {
  /// `catch SDWebImageError.cancelled`
  public static func ~= (code: Self, error: any Error) -> Bool { (error as? _ErrorType)?.code == code }
}
