// Errors: `throws` on the Swift side, NSError on the Objective-C side.
import ObjectiveC

/// Errors that say something about themselves in user-facing words.
public protocol LocalizedError: Error {
  var errorDescription: String? { get }
  var failureReason: String? { get }
  var recoverySuggestion: String? { get }
  var helpAnchor: String? { get }
}
extension LocalizedError {
  public var errorDescription: String? { nil }
  public var failureReason: String? { nil }
  public var recoverySuggestion: String? { nil }
  public var helpAnchor: String? { nil }
}
/// Errors that choose their own domain, code and userInfo.
public protocol CustomNSError: Error {
  static var errorDomain: String { get }
  var errorCode: Int { get }
  var errorUserInfo: [String: Any] { get }
}
extension CustomNSError {
  public static var errorDomain: String { String(reflecting: self) }
  public var errorCode: Int { _getDefaultErrorCode(self) }
  public var errorUserInfo: [String: Any] { [:] }
  public var _domain: String { Self.errorDomain }
  public var _code: Int { errorCode }
}

extension Error {
  public var localizedDescription: String { (self as NSError).localizedDescription }
}

extension NSError: @retroactive @unchecked Sendable {}
extension NSError: @retroactive Error {
  public var _domain: String { domain }
  public var _code: Int { Int(code) }
  public var _userInfo: AnyObject? { userInfo as NSDictionary }
  public func _getEmbeddedNSError() -> AnyObject? { self }
}

/// Thrown when an Objective-C method reports failure without giving an error.
private enum MissingError: Error { case noErrorGiven }

// The compiler calls these two around imported throwing methods.
public func _convertNSErrorToError(_ error: NSError?) -> Error { error ?? MissingError.noErrorGiven }
public func _convertErrorToNSError(_ error: Error) -> NSError {
  unsafeDowncast(_bridgeErrorToNSError(error), to: NSError.self)
}

// The runtime looks this up by name to fill in an NSError made from a Swift error.
public func _getErrorDefaultUserInfo<T: Error>(_ error: T) -> AnyObject? {
  var info = (error as? any CustomNSError)?.errorUserInfo ?? [:]
  if let e = error as? any LocalizedError {
    info[NSLocalizedDescriptionKey] = info[NSLocalizedDescriptionKey] ?? e.errorDescription
    info[NSLocalizedFailureReasonErrorKey] = info[NSLocalizedFailureReasonErrorKey] ?? e.failureReason
    info[NSLocalizedRecoverySuggestionErrorKey] = info[NSLocalizedRecoverySuggestionErrorKey] ?? e.recoverySuggestion
  }
  return info as NSDictionary
}
