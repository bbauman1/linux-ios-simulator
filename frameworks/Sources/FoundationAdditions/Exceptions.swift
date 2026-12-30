#if !SIM_OBJC_RUNTIME
import Foundation

/// Swift can't catch one, on Apple's systems neither: raising ends the app and says why.
open class NSException: NSObject, @unchecked Sendable {
  public let name: NSExceptionName, reason: String?, userInfo: [AnyHashable: Any]?
  public private(set) var callStackReturnAddresses: [NSNumber] = [], callStackSymbols: [String] = []
  public init(name: NSExceptionName, reason: String?, userInfo: [AnyHashable: Any]? = nil) { self.name = name; self.reason = reason; self.userInfo = userInfo }
  open func raise() {
    callStackReturnAddresses = Thread.callStackReturnAddresses; callStackSymbols = Thread.callStackSymbols
    _handler.withLock { $0 }?(self)
    fatalError("*** Terminating app due to uncaught exception '\(name.rawValue)', reason: '\(reason ?? "")'")
  }
  open class func raise(_ name: NSExceptionName, format: String, arguments: CVaListPointer) { NSException(name: name, reason: NSString(format: format, arguments: arguments) as String).raise() }
  open override var description: String { reason ?? name.rawValue }
}
private final class Handler: @unchecked Sendable { let lock = NSLock(); var body: ((NSException) -> Void)?; func withLock<T>(_ f: (inout ((NSException) -> Void)?) -> T) -> T { lock.withLock { f(&body) } } }
private let _handler = Handler()
public func NSSetUncaughtExceptionHandler(_ handler: ((NSException) -> Void)?) { _handler.withLock { $0 = handler } }
public func NSGetUncaughtExceptionHandler() -> ((NSException) -> Void)? { _handler.withLock { $0 } }
#endif
