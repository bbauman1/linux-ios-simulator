import Dispatch
@_exported import Foundation

/*@objc*/ public enum LAPolicy: Int, Sendable { case deviceOwnerAuthenticationWithBiometrics = 1, deviceOwnerAuthentication = 2, deviceOwnerAuthenticationWithCompanion = 3, deviceOwnerAuthenticationWithBiometricsOrCompanion = 4
  public static let deviceOwnerAuthenticationWithWatch = Self.deviceOwnerAuthenticationWithCompanion, deviceOwnerAuthenticationWithBiometricsOrWatch = Self.deviceOwnerAuthenticationWithBiometricsOrCompanion }
/*@objc*/ public enum LABiometryType: Int, Sendable { case none, touchID, faceID, opticID
  public static let LABiometryNone = Self.none }
public let LAErrorDomain = "com.apple.LocalAuthentication"
public struct LAError: CustomNSError, Error, Sendable {
  public enum Code: Int, Sendable { case authenticationFailed = -1, userCancel = -2, userFallback = -3, systemCancel = -4, passcodeNotSet = -5, biometryNotAvailable = -6, biometryNotEnrolled = -7, biometryLockout = -8, appCancel = -9, invalidContext = -10, notInteractive = -1004, companionNotAvailable = -11
    // The names from before Face ID
    public static let touchIDNotAvailable = Self.biometryNotAvailable, touchIDNotEnrolled = Self.biometryNotEnrolled, touchIDLockout = Self.biometryLockout
  }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { LAErrorDomain }
  public var errorCode: Int { code.rawValue }
  public var errorUserInfo: [String: Any] { [NSLocalizedDescriptionKey: "\(code)"] }
  public static let authenticationFailed = Code.authenticationFailed, userCancel = Code.userCancel, userFallback = Code.userFallback, systemCancel = Code.systemCancel, passcodeNotSet = Code.passcodeNotSet
  public static let biometryNotAvailable = Code.biometryNotAvailable, biometryNotEnrolled = Code.biometryNotEnrolled, biometryLockout = Code.biometryLockout, appCancel = Code.appCancel, invalidContext = Code.invalidContext, companionNotAvailable = Code.companionNotAvailable
}

/// Answers at once, without a prompt. `SIM_BIOMETRY` is the hardware: `face` (the default), `touch`, `none` or `unenrolled`.
/// `SIM_AUTHENTICATION` is the answer: `succeed` (the default), `fail`, `cancel` or `fallback`.
/*@objc(LAContext)*/ open class LAContext: NSObject, @unchecked Sendable {
  /*@objc*/ open var localizedReason = ""
  /*@objc*/ open var localizedFallbackTitle: String?
  /*@objc*/ open var localizedCancelTitle: String?
  /*@objc*/ open var interactionNotAllowed = false
  /*@objc*/ open var touchIDAuthenticationAllowableReuseDuration: TimeInterval = 0
  private let lock = NSLock(); private var valid = true
  private func setting(_ name: String) -> String? { ProcessInfo.processInfo.environment[name] }

  /*@objc*/ open var biometryType: LABiometryType { switch setting("SIM_BIOMETRY") { case "touch": .touchID; case "none": .none; default: .faceID } }
  /*@objc*/ open var evaluatedPolicyDomainState: Data? { biometryType == .none ? nil : Data("simulator".utf8) }
  private func problem(_ policy: LAPolicy) -> LAError? {
    if !lock.withLock({ valid }) { return LAError(.invalidContext) }
    if policy == .deviceOwnerAuthenticationWithCompanion { return LAError(.companionNotAvailable) }
    guard policy != .deviceOwnerAuthentication else { return nil }
    return switch setting("SIM_BIOMETRY") { case "none": LAError(.biometryNotAvailable); case "unenrolled": LAError(.biometryNotEnrolled); default: nil }
  }
  open func canEvaluatePolicy(_ policy: LAPolicy, error: UnsafeMutablePointer<NSError?>?) -> Bool {
    let problem = problem(policy)
    if let problem { error?.pointee = problem as NSError }
    return problem == nil
  }
  /*@objc(evaluatePolicy:localizedReason:reply:)*/ @preconcurrency open func evaluatePolicy(_ policy: LAPolicy, localizedReason: String, reply: @escaping @Sendable (Bool, (any Error)?) -> Void) {
    precondition(!localizedReason.isEmpty, "a reason is required")
    var error = problem(policy)
    if error == nil { error = switch setting("SIM_AUTHENTICATION") { case "fail": LAError(.authenticationFailed); case "cancel": LAError(.userCancel); case "fallback": LAError(.userFallback); default: nil } }
    if error == nil, interactionNotAllowed { error = LAError(.notInteractive) }
    DispatchQueue.global().async { [error] in reply(error == nil, error) }
  }
  @discardableResult
  open func evaluatePolicy(_ policy: LAPolicy, localizedReason: String) async throws -> Bool {
    try await withCheckedThrowingContinuation { continuation in evaluatePolicy(policy, localizedReason: localizedReason) { if let error = $1 { continuation.resume(throwing: error) } else { continuation.resume(returning: $0) } } }
  }
  /*@objc*/ open func invalidate() { lock.withLock { valid = false } }
}
public func ~= (code: LAError.Code, error: any Error) -> Bool { (error as? LAError)?.code == code }
