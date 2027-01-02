// Errors: `throws` on the Swift side, NSError on the Objective-C side.
import FoundationEssentials
import ObjectiveC

/// Errors that know what to do about them, one way for each button of a message.
public protocol RecoverableError: Error {
  var recoveryOptions: [String] { get }
  func attemptRecovery(optionIndex recoveryOptionIndex: Int, resultHandler handler: @escaping (_ recovered: Bool) -> Void)
  func attemptRecovery(optionIndex recoveryOptionIndex: Int) -> Bool
}
extension RecoverableError {
  public func attemptRecovery(optionIndex recoveryOptionIndex: Int, resultHandler handler: @escaping (_ recovered: Bool) -> Void) { handler(attemptRecovery(optionIndex: recoveryOptionIndex)) }
}

/// Errors that choose their own domain, code and userInfo. (LocalizedError comes from FoundationEssentials.)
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
/// An error that is a list of numbers has them as its codes. An `@objc` one has to: it doesn't say which of its cases it is in any other way.
extension CustomNSError where Self: RawRepresentable, RawValue: SignedInteger { public var errorCode: Int { numericCast(rawValue) } }
extension CustomNSError where Self: RawRepresentable, RawValue: UnsignedInteger { public var errorCode: Int { numericCast(rawValue) } }

extension Error {
  public var localizedDescription: String { (self as NSError).localizedDescription }
}

public let NSMultipleUnderlyingErrorsKey = "NSMultipleUnderlyingErrorsKey"
extension NSError {
  /// The one error and the several ones that led to this one.
  public var underlyingErrors: [any Error] {
    ((userInfo[NSUnderlyingErrorKey] as? any Error).map { [$0] } ?? []) + (userInfo[NSMultipleUnderlyingErrorsKey] as? [any Error] ?? [])
  }
}
extension NSError: @retroactive @unchecked Sendable {}
extension NSRegularExpression: @retroactive @unchecked Sendable {}
extension DateFormatter: @retroactive @unchecked Sendable {}
extension NumberFormatter: @retroactive @unchecked Sendable {}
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
  var info = (error as? any CustomNSError)?.errorUserInfo ?? (error as? CocoaError)?.userInfo ?? [:]
  if let e = error as? any LocalizedError {
    info[NSLocalizedDescriptionKey] = info[NSLocalizedDescriptionKey] ?? e.errorDescription
    info[NSLocalizedFailureReasonErrorKey] = info[NSLocalizedFailureReasonErrorKey] ?? e.failureReason
    info[NSLocalizedRecoverySuggestionErrorKey] = info[NSLocalizedRecoverySuggestionErrorKey] ?? e.recoverySuggestion
  }
  if let e = error as? any RecoverableError { info[NSLocalizedRecoveryOptionsErrorKey] = info[NSLocalizedRecoveryOptionsErrorKey] ?? e.recoveryOptions }
  return info as NSDictionary
}

/// `catch CocoaError.fileNoSuchFile`
extension CocoaError.Code { public static func ~= (code: Self, error: any Error) -> Bool { (error as? CocoaError)?.code == code } }
/// AppleTexts.m asks this for NSData's reading from an address. Data reports Apple's errors.
@_cdecl("SIMReadData") public func _simReadData(_ url: NSURL, _ options: UInt, _ error: AutoreleasingUnsafeMutablePointer<NSError?>?) -> NSData? {
  do { return try Data(contentsOf: url as URL, options: Data.ReadingOptions(rawValue: numericCast(options))) as NSData } catch let e { error?.pointee = e as NSError; return nil }
}
