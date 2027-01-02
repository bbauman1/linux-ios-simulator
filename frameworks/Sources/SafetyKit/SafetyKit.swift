// The names of Apple's SafetyKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import CoreLocation

func _missing<T>(_ what: String = #function) -> T { fatalError("SafetyKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class SACrashDetectionManager: NSObject, @unchecked Sendable {
  public static var isAvailable: Bool { false }
  open var authorizationStatus: SAAuthorizationStatus = .notDetermined
  open weak var delegate: (any SACrashDetectionDelegate)? = nil
  open func requestAuthorization(completionHandler: @escaping (SAAuthorizationStatus, (any Error)?) -> Void) { completionHandler(.notDetermined, _unavailable()) }
  open func requestAuthorization() async throws -> SAAuthorizationStatus { try await withCheckedThrowingContinuation { (done: CheckedContinuation<SAAuthorizationStatus, any Error>) in requestAuthorization(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
}
public enum SAAuthorizationStatus: Int, Sendable {
  case authorized = 2
  case denied = 1
  case notDetermined = 0
}
open class SACrashDetectionEvent: NSObject, @unchecked Sendable {
  open var date: Date = Date(timeIntervalSince1970: 0)
  open var location: CLLocation? = nil
  open var response: SACrashDetectionEvent.Response = .attempted
}
extension SACrashDetectionEvent { public enum Response: Int, Sendable {
  case attempted
  case disabled
} }
public protocol SACrashDetectionDelegate: NSObjectProtocol {
  func crashDetectionManager(_ a: SACrashDetectionManager, didDetect: SACrashDetectionEvent)
}
extension SACrashDetectionDelegate {
  public func crashDetectionManager(_ a: SACrashDetectionManager, didDetect: SACrashDetectionEvent) {  }
}
open class SAEmergencyResponseManager: NSObject, @unchecked Sendable {
  open weak var delegate: (any SAEmergencyResponseDelegate)? = nil
  open func dialVoiceCall(toPhoneNumber: String, completionHandler: @escaping (Bool, (any Error)?) -> Void) { completionHandler(false, _unavailable()) }
  @discardableResult open func dialVoiceCall(toPhoneNumber: String) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in dialVoiceCall(toPhoneNumber: toPhoneNumber, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
}
extension SAEmergencyResponseManager { public enum VoiceCallStatus: Int, Sendable {
  case active
  case dialing
  case disconnected
  case failed
} }
public protocol SAEmergencyResponseDelegate: NSObjectProtocol {
  func emergencyResponseManager(_ a: SAEmergencyResponseManager, didUpdateVoiceCallStatus: SAEmergencyResponseManager.VoiceCallStatus)
}
extension SAEmergencyResponseDelegate {
  public func emergencyResponseManager(_ a: SAEmergencyResponseManager, didUpdateVoiceCallStatus: SAEmergencyResponseManager.VoiceCallStatus) {  }
}
extension SAError { public enum Code: Int, Sendable {
  /// `catch SAError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? SAError)?.code == code }
  case invalidArgument
  case notAllowed
  case notAuthorized
  case operationFailed
} }
public struct SAError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "SAErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var invalidArgument: SAError.Code { .invalidArgument }
  public static var notAllowed: SAError.Code { .notAllowed }
  public static var notAuthorized: SAError.Code { .notAuthorized }
  public static var operationFailed: SAError.Code { .operationFailed }
}
public let SAErrorDomain: String = "SAErrorDomain"
