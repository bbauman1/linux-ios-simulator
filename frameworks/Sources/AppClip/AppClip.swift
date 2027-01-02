// The names of Apple's AppClip, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import CoreLocation

func _missing<T>(_ what: String = #function) -> T { fatalError("AppClip: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class APActivationPayload: NSObject, @unchecked Sendable {
  open var url: URL? = nil
  open func confirmAcquired(in a: CLRegion, completionHandler: @escaping (Bool, (any Error)?) -> Void) { completionHandler(false, _unavailable()) }
  @discardableResult open func confirmAcquired(in a: CLRegion) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in confirmAcquired(in: a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
}
public struct APActivationPayloadError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "APActivationPayloadErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var doesNotMatch: APActivationPayloadError.Code { .doesNotMatch }
  public static var disallowed: APActivationPayloadError.Code { .disallowed }
}
extension APActivationPayloadError { public enum Code: Int, Sendable {
  /// `catch APActivationPayloadError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? APActivationPayloadError)?.code == code }
  case doesNotMatch
  case disallowed
} }
public let APActivationPayloadErrorDomain: String = "APActivationPayloadErrorDomain"
