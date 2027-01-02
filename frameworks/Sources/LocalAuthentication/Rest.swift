// Names of LocalAuthentication that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("LocalAuthentication: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("LocalAuthentication: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension LARight { public enum State: Int, Sendable {
  case authorizing = 1
  case authorized = 2
  case notAuthorized = 3
  case unknown = 0
} }
extension LAContext {
  public func setCredential(_ a: Data?, type: LACredentialType) -> Bool { _idle(); return false }
  public func isCredentialSet(_ a: LACredentialType) -> Bool { _idle(); return false }
}
public enum LAAccessControlOperation: Int, Sendable {
  case createItem = 0
  case useItem = 1
  case createKey = 2
  case useKeySign = 3
  case useKeyDecrypt = 4
  case useKeyKeyExchange = 5
}
public enum LACredentialType: Int, Sendable {
  case applicationPassword = 0
  case smartCardPIN = -3
}
public struct LocalAuthenticationView: @unchecked Sendable {
  public init<S>(_ a: S, context: LAContext) {  }
  init() {}
}
extension LAError {
  public static var notInteractive: LAError.Code { .notInteractive }
}
open class LADomainState: NSObject, @unchecked Sendable {
  private var _biometry: LADomainStateBiometry?; open var biometry: LADomainStateBiometry { get { if let it = _biometry { return it }; let it: LADomainStateBiometry = LADomainStateBiometry(); _biometry = it; return it } set { _biometry = newValue } }
  private var _companion: LADomainStateCompanion?; open var companion: LADomainStateCompanion { get { if let it = _companion { return it }; let it: LADomainStateCompanion = LADomainStateCompanion(); _companion = it; return it } set { _companion = newValue } }
  open var stateHash: Data? = nil
}
open class LADomainStateBiometry: NSObject, @unchecked Sendable {
  open var biometryType: LABiometryType = .none
  open var stateHash: Data? = nil
}
open class LADomainStateCompanion: NSObject, @unchecked Sendable {
  open var availableCompanionTypes: Set<LACompanionType> = []
  open var stateHash: Data? = nil
  open func stateHash(for a: LACompanionType) -> Data? { _idle(); return nil }
}
open class LAEnvironment: NSObject, @unchecked Sendable {
  private var _state: LAEnvironment.State?; open var state: LAEnvironment.State { get { if let it = _state { return it }; let it: LAEnvironment.State = LAEnvironment.State(); _state = it; return it } set { _state = newValue } }
  public static let currentUser: LAEnvironment = LAEnvironment()
  open func addObserver(_ a: any LAEnvironment.Observer) { _idle() }
  open func removeObserver(_ a: any LAEnvironment.Observer) { _idle() }
}
extension LAEnvironment { open class Mechanism: NSObject, @unchecked Sendable {
  open var iconSystemName: String = ""
  open var isUsable: Bool = false
  open var localizedName: String = ""
} }
extension LAEnvironment { open class MechanismBiometry: LAEnvironment.Mechanism, @unchecked Sendable {
  open var biometryType: LABiometryType = .none
  open var builtInSensorInaccessible: Bool = false
  open var isEnrolled: Bool = false
  open var isLockedOut: Bool = false
  open var stateHash: Data = Data()
} }
extension LAEnvironment { open class MechanismCompanion: LAEnvironment.Mechanism, @unchecked Sendable {
  open var stateHash: Data? = nil
  open var type: LACompanionType = .mac
} }
extension LAEnvironment { open class MechanismUserPassword: LAEnvironment.Mechanism, @unchecked Sendable {
  open var isSet: Bool = false
} }
extension LAEnvironment { open class State: NSObject, @unchecked Sendable {
  open var allMechanisms: [LAEnvironment.Mechanism] = []
  open var biometry: LAEnvironment.MechanismBiometry? = nil
  open var companions: [LAEnvironment.MechanismCompanion] = []
  open var userPassword: LAEnvironment.MechanismUserPassword? = nil
} }
extension LAEnvironment { public protocol Observer {
  func environment(_ a: LAEnvironment, stateDidChangeFromOldState: LAEnvironment.State)
} }
extension LAEnvironment.Observer {
  public func environment(_ a: LAEnvironment, stateDidChangeFromOldState: LAEnvironment.State) {  }
}
public enum LACompanionType: Int, Sendable {
  case mac = 2
  case vision = 4
  case watch
}
public let kLAPolicyDeviceOwnerAuthenticationWithBiometrics: Int32 = 1
public let kLAPolicyDeviceOwnerAuthenticationWithWatch: Int32 = 3
public let kLAPolicyDeviceOwnerAuthenticationWithBiometricsOrWatch: Int32 = 4
public let kLAPolicyDeviceOwnerAuthentication: Int32 = 2
public let kLAPolicyDeviceOwnerAuthenticationWithWristDetection: Int32 = 5
public let LATouchIDAuthenticationMaximumAllowableReuseDuration: TimeInterval = 300
public let kLACredentialTypeApplicationPassword: Int32 = 0
public let kLACredentialSmartCardPIN: Int32 = -3
public let kLAErrorDomain: String = "com.apple.LocalAuthentication"
public let kLAErrorAppCancel: Int32 = -9
public let kLAErrorSystemCancel: Int32 = -4
public let kLAErrorUserCancel: Int32 = -2
public let kLAErrorBiometryDisconnected: Int32 = -13
public let kLAErrorBiometryLockout: Int32 = -8
public let kLAErrorBiometryNotAvailable: Int32 = -6
public let kLAErrorBiometryNotEnrolled: Int32 = -7
public let kLAErrorBiometryNotPaired: Int32 = -12
public let kLAErrorTouchIDLockout: Int32 = -8
public let kLAErrorTouchIDNotAvailable: Int32 = -6
public let kLAErrorTouchIDNotEnrolled: Int32 = -7
public let kLAErrorAuthenticationFailed: Int32 = -1
public let kLAErrorInvalidContext: Int32 = -10
public let kLAErrorInvalidDimensions: Int32 = -14
public let kLAErrorNotInteractive: Int32 = -1004
public let kLAErrorPasscodeNotSet: Int32 = -5
public let kLAErrorUserFallback: Int32 = -3
public let kLAErrorWatchNotAvailable: Int32 = -11
public let kLABiometryTypeFaceID: Int32 = 2
public let kLABiometryTypeNone: Int32 = 0
public let kLABiometryTypeOpticID: Int32 = 4
public let kLABiometryTypeTouchID: Int32 = 1
public let kLAAccessControlOperationCreateItem: Int32 = 0
public let kLAAccessControlOperationCreateKey: Int32 = 2
public let kLAAccessControlOperationUseItem: Int32 = 1
public let kLAAccessControlOperationUseKeyDecrypt: Int32 = 4
public let kLAAccessControlOperationUseKeyKeyExchange: Int32 = 5
public let kLAAccessControlOperationUseKeySign: Int32 = 3
public let kLACompanionTypeMac: Int32 = 2
public let kLACompanionTypeNone: Int32 = 0
public let kLACompanionTypeVision: Int32 = 4
public let kLACompanionTypeWatch: Int32 = 1
public let kLAErrorCompanionNotAvailable: Int32 = -11
public let kLAPolicyDeviceOwnerAuthenticationWithBiometricsOrCompanion: Int32 = 4
public let kLAPolicyDeviceOwnerAuthenticationWithCompanion: Int32 = 3
