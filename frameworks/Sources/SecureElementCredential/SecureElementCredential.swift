// The names of Apple's SecureElementCredential, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("SecureElementCredential: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class CredentialSession: NSObject, @unchecked Sendable {
  public static var isEligible: Bool { false }
  private var _secureElementInfo: CredentialSession.SecureElementInfo?; open var secureElementInfo: CredentialSession.SecureElementInfo { get { if let it = _secureElementInfo { return it }; let it: CredentialSession.SecureElementInfo = CredentialSession.SecureElementInfo(); _secureElementInfo = it; return it } set { _secureElementInfo = newValue } }
  open var state: CredentialSession.State = .management
  private var _eventStream: AsyncStream<CredentialSession.Event>?; open var eventStream: AsyncStream<CredentialSession.Event> { get { _eventStream ?? _missing() } set { _eventStream = newValue } }
  public static func startSession() async throws -> CredentialSession { throw _unavailable() }
  open func invalidate() async throws { throw _unavailable() }
  open func listCredentials() async throws -> [CredentialSession.Credential] { throw _unavailable() }
  open func acquirePresentmentAssertion() async throws -> CredentialSession.PresentmentIntentAssertion { throw _unavailable() }
  open func provisionCredential(configurationUUID: UUID, name: String) async throws -> CredentialSession.Credential { throw _unavailable() }
  open func deleteCredential(_ a: CredentialSession.Credential) async throws { throw _unavailable() }
  open func performWiredTransaction(using: CredentialSession.Credential, over: UIScene, instanceAID: Data) async throws { throw _unavailable() }
  open func enterWiredMode(using: CredentialSession.Credential) async throws { throw _unavailable() }
  open func transceive(_ a: Data) async throws -> Data { throw _unavailable() }
  open func endWiredMode() async throws { throw _unavailable() }
  open func performCardEmulationTransactionWithCurrentCredential(over: UIScene, options: CredentialSession.CardEmulationOptions) async throws { throw _unavailable() }
  open func performTransaction(using: CredentialSession.Credential, over: UIScene, options: CredentialSession.CardEmulationOptions) async throws { throw _unavailable() }
  open func endCardEmulation() async throws { throw _unavailable() }
  open func configuration() async throws -> CredentialTransaction.Configuration { throw _unavailable() }
}
extension CredentialSession { public struct SecureElementInfo: @unchecked Sendable, Codable {
  public var hardwareReleaseVersionInfo: String = ""
  public var secureElementPlatformSigningCertificate: Data = Data()
  public var platformIdentifier: String = ""
  init() {}
} }
extension CredentialSession { public enum State: Sendable {
  case management
  case wired(credential: CredentialSession.Credential)
  case cardEmulation(credential: CredentialSession.Credential)
  case invalid
} }
extension CredentialSession { public struct Credential: Hashable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { a.identifier == b.identifier }
  public func hash(into hasher: inout Hasher) { hasher.combine(identifier) }
  public var identifier: UUID = UUID()
  public var name: String = ""
  public var state: CredentialSession.Credential.State = .installationPending
  init() {}
} }
extension CredentialSession.Credential { public enum State: Sendable {
  case installationPending
  case installed(instances: [CredentialSession.Credential.InstanceInfo])
  case installationFailed
} }
extension CredentialSession.Credential { public struct InstanceInfo: @unchecked Sendable {
  public var instanceAID: Data = Data()
  public var packageAID: Data = Data()
  public var moduleAID: Data = Data()
  public var instanceType: CredentialSession.Credential.InstanceInfo.InstanceType = .standalone
  public var securityDomainAID: Data = Data()
  public var securityDomainKeyInfo: Data = Data()
  public var lifeCycleState: Data = Data()
  public var securityDomainCounter: Int = 0
  init() {}
} }
extension CredentialSession.Credential.InstanceInfo { public enum InstanceType: Sendable {
  case standalone
  case headApplication
  case groupApplication
} }
extension CredentialSession { open class PresentmentIntentAssertion: NSObject, @unchecked Sendable {
  open var state: CredentialSession.PresentmentIntentAssertion.State = .active
  open func relinquish() async throws { throw _unavailable() }
} }
extension CredentialSession.PresentmentIntentAssertion { public enum State: Sendable {
  case active
  case invalid
} }
extension CredentialSession { public enum Event: Sendable {
  case credentialFinishedInstalling(credential: CredentialSession.Credential)
  case connectivityEvent(CredentialSession.ConnectivityEvent)
  case fieldStateChanged(info: CredentialSession.NFCFieldInformation)
  case sessionInvalidated(reason: CredentialSession.ErrorCode)
  case cardEmulationTimeout
  case presentmentIntentAssertionTimeout
} }
extension CredentialSession { public struct ConnectivityEvent: @unchecked Sendable {
  public var instanceApplicationIdentifier: Data = Data()
  public var data: Data = Data()
  init() {}
} }
extension CredentialSession { public enum NFCFieldInformation: Sendable {
  case fieldAbsent
  case fieldPresent
} }
extension CredentialSession { public enum ErrorCode: Sendable, LocalizedError {
  case userNotAuthorized
  case accessDenied
  case clientNotInForeground
  case userCanceledAuthorization
  case userAuthorizationTimedOut
  case featureUnavailable
  case ineligible
  case conditionsNotSatisfied
  case invalidCredentialState
  case credentialDoesNotExist
  case instanceDoesNotExist
  case invalidSessionState
  case sessionInvalidated
  case commandNotSupported
  case network
  case presentmentIntentAssertionTimeout
  case invalidView
  case insufficientSpace
  case resourceUnavailable
  case acquiredResourceRelinquished
  case invalidInput
  case internalError
  case invalidProductConfigID
  public var failureReason: String? { nil }
} }
extension CredentialSession { public struct CardEmulationOptions: @unchecked Sendable {
  public init() {  }
} }
extension CredentialTransaction { open class Configuration: NSObject, @unchecked Sendable {
  open func invalidate() async throws { throw _unavailable() }
} }
open class CredentialTransaction: NSObject, @unchecked Sendable {
  open func performTransaction(using: Credential, options: CardEmulationOptions) async throws { throw _unavailable() }
  open func performTransactionInWiredMode(using: Credential, instanceAID: Data) async throws { throw _unavailable() }
  open func performCardEmulationTransactionWithCurrentCredential(options: CardEmulationOptions) async throws { throw _unavailable() }
}
public typealias Credential = CredentialSession.Credential
public typealias CardEmulationOptions = CredentialSession.CardEmulationOptions
public protocol CredentialSessionWindowSceneDelegate: NSObjectProtocol {
  func windowScene(_ a: UIWindowScene, didReceiveCredentialSessionWindowSceneEvent: CredentialSessionWindowSceneEvent)
}
extension CredentialSessionWindowSceneDelegate {
  public func windowScene(_ a: UIWindowScene, didReceiveCredentialSessionWindowSceneEvent: CredentialSessionWindowSceneEvent) {  }
}
public enum CredentialSessionWindowSceneEvent: Sendable, Codable {
  case presentation
  case readerDetected
}
