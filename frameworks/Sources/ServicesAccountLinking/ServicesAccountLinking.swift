// The names of Apple's ServicesAccountLinking, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("ServicesAccountLinking: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct ResellerAccount: @unchecked Sendable {
  public init() {  }
  public static func registerToken(_ a: String) async throws { throw _unavailable() }
  public static func registerIdentifier(_ a: String) async throws { throw _unavailable() }
}
public struct RegistrationError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "SALRegistrationErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var failed: RegistrationError.Code { .failed }
  public static var notEligible: RegistrationError.Code { .notEligible }
  public static var rateLimited: RegistrationError.Code { .rateLimited }
}
extension RegistrationError { public enum Code: Int, Sendable {
  /// `catch RegistrationError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? RegistrationError)?.code == code }
  case failed
  case notEligible
  case rateLimited
} }
public let RegistrationErrorDomain: String = "SALRegistrationErrorDomain"
public let RegistrationErrorRetryAfterKey: String = "retryAfter"
