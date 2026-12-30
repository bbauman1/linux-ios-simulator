#if !SIM_OBJC_RUNTIME
import Foundation

// Objective-C's exceptions. Swift can't catch one, on Apple's systems either, so raising one ends the app and says why.
public struct NSExceptionName: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
  public static let genericException = Self("NSGenericException"), rangeException = Self("NSRangeException"), invalidArgumentException = Self("NSInvalidArgumentException")
  public static let internalInconsistencyException = Self("NSInternalInconsistencyException"), mallocException = Self("NSMallocException")
  public static let objectInaccessibleException = Self("NSObjectInaccessibleException"), objectNotAvailableException = Self("NSObjectNotAvailableException")
  public static let destinationInvalidException = Self("NSDestinationInvalidException"), portTimeoutException = Self("NSPortTimeoutException")
  public static let decimalNumberExactnessException = Self("NSDecimalNumberExactnessException"), decimalNumberDivideByZeroException = Self("NSDecimalNumberDivideByZeroException")
}
open class NSException: NSObject, @unchecked Sendable {
  public let name: NSExceptionName, reason: String?, userInfo: [AnyHashable: Any]?
  public private(set) var callStackSymbols: [String] = [], callStackReturnAddresses: [NSNumber] = []
  public init(name: NSExceptionName, reason: String?, userInfo: [AnyHashable: Any]? = nil) { self.name = name; self.reason = reason; self.userInfo = userInfo }
  open override var description: String { reason ?? name.rawValue }
  open func raise() {
    callStackSymbols = Thread.callStackSymbols; callStackReturnAddresses = Thread.callStackReturnAddresses
    handler.withLock { $0 }?(self)
    fatalError("Terminating app due to uncaught exception '\(name.rawValue)', reason: '\(reason ?? "")'")
  }
  open class func raise(_ name: NSExceptionName, format: String, arguments: CVaListPointer) {
    NSException(name: name, reason: NSString(format: format, arguments: arguments) as String).raise()
  }
}
extension NSLocking { fileprivate func holding<T>(_ body: () -> T) -> T { lock(); defer { unlock() }; return body() } }
private final class Handler: @unchecked Sendable {
  private let lock = NSLock()
  private var value: (@Sendable (NSException) -> Void)?
  func withLock<T>(_ body: (inout (@Sendable (NSException) -> Void)?) -> T) -> T { lock.holding { body(&value) } }
}
private let handler = Handler()
public func NSGetUncaughtExceptionHandler() -> (@Sendable (NSException) -> Void)? { handler.withLock { $0 } }
/// Crash reporters set one. It runs for exceptions that Swift code raises, not for UIKit's own.
public func NSSetUncaughtExceptionHandler(_ new: (@Sendable (NSException) -> Void)?) { handler.withLock { $0 = new } }
#endif
