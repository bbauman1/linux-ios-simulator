import Foundation
import Security

// Rights: something an app allows only after the person has shown who they are. A right that the store keeps has a key
// pair and can hold a secret. They are in the app's keychain here, and the key is an ordinary P-256 key.

/// What a person has to show. `SIM_BIOMETRY` and `SIM_AUTHENTICATION` answer, as for LAContext.
open class LAAuthenticationRequirement: NSObject, @unchecked Sendable {
  let policy: LAPolicy
  init(_ policy: LAPolicy) { self.policy = policy }
  public static let `default` = LAAuthenticationRequirement(.deviceOwnerAuthentication)
  public static let biometry = LAAuthenticationRequirement(.deviceOwnerAuthenticationWithBiometrics)
  public static let biometryCurrentSet = LAAuthenticationRequirement(.deviceOwnerAuthenticationWithBiometrics)
  open class func biometry(fallback: LABiometryFallbackRequirement) -> LAAuthenticationRequirement { LAAuthenticationRequirement(.deviceOwnerAuthentication) }
}
open class LABiometryFallbackRequirement: NSObject, @unchecked Sendable {
  public static let `default` = LABiometryFallbackRequirement()
  public static let devicePasscode = LABiometryFallbackRequirement()
}

open class LARight: NSObject, @unchecked Sendable {
  private let lock = NSLock()
  private var now = State.unknown, context: LAContext?
  let requirement: LAAuthenticationRequirement
  open var tag = 0
  /// Key-value observing tells an app about changes of it.
  open private(set) var state: State {
    get { lock.withLock { now } }
    set { willChangeValue(for: \.state); lock.withLock { now = newValue }; didChangeValue(for: \.state) }
  }
  public override init() { requirement = .default; super.init() }
  public init(requirement: LAAuthenticationRequirement) { self.requirement = requirement; super.init() }

  @preconcurrency open func authorize(localizedReason: String, completion handler: @escaping @Sendable ((any Error)?) -> Void) {
    let asked = LAContext()
    lock.withLock { context = asked }
    state = .authorizing
    asked.evaluatePolicy(requirement.policy, localizedReason: localizedReason) { ok, error in
      self.state = ok ? .authorized : .notAuthorized
      handler(ok ? nil : error ?? LAError(.authenticationFailed))
    }
  }
  open func authorize(localizedReason: String) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in authorize(localizedReason: localizedReason) { done.resume(with: $0.map { .failure($0) } ?? .success(())) } }
  }
  @preconcurrency open func checkCanAuthorize(completion handler: @escaping @Sendable ((any Error)?) -> Void) {
    var problem: NSError?
    let can = LAContext().canEvaluatePolicy(requirement.policy, error: &problem)
    DispatchQueue.global().async { [problem] in handler(can ? nil : problem.map { $0 as any Error } ?? LAError(.authenticationFailed)) }
  }
  open func checkCanAuthorize() async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in checkCanAuthorize { done.resume(with: $0.map { .failure($0) } ?? .success(())) } }
  }
  @preconcurrency open func deauthorize(completion handler: @escaping @Sendable () -> Void) {
    lock.withLock { context }?.invalidate()
    state = .notAuthorized
    DispatchQueue.global().async { handler() }
  }
  open func deauthorize() async { await withCheckedContinuation { done in deauthorize { done.resume() } } }
}

/// A right that the store keeps. Its key and its secret can be used while the person has authorized it.
open class LAPersistedRight: LARight, @unchecked Sendable {
  public let key: LAPrivateKey, secret: LASecret
  init(_ requirement: LAAuthenticationRequirement, key: SecKey, secret: Data?) {
    self.key = LAPrivateKey(key); self.secret = LASecret(secret)
    super.init(requirement: requirement)
    self.key.right = self; self.secret.right = self
  }
}

private func later<T: Sendable>(_ right: LARight?, _ handler: @escaping @Sendable (T?, (any Error)?) -> Void, _ work: @escaping @Sendable () throws -> T) {
  DispatchQueue.global().async {
    guard right?.state == .authorized else { return handler(nil, LAError(.notInteractive)) }
    do { handler(try work(), nil) } catch { handler(nil, error) }
  }
}
private func wait<T: Sendable>(_ ask: (@escaping @Sendable (T?, (any Error)?) -> Void) -> Void) async throws -> T {
  try await withCheckedThrowingContinuation { (done: CheckedContinuation<T, any Error>) in ask { if let it = $0 { done.resume(returning: it) } else { done.resume(throwing: $1 ?? LAError(.authenticationFailed)) } } }
}
private func got(_ data: CFData?, _ error: Unmanaged<CFError>?) throws -> Data {
  if let data { return data as NSData as Data }
  throw (error?.takeRetainedValue()).map { $0 as any Error } ?? LAError(.authenticationFailed)
}

open class LASecret: NSObject, @unchecked Sendable {
  private let data: Data?
  weak var right: LARight?
  init(_ data: Data?) { self.data = data }
  @preconcurrency open func loadData(completion handler: @escaping @Sendable (Data?, (any Error)?) -> Void) {
    let data = data
    later(right, handler) { guard let data else { throw LAError(.invalidContext) }; return data }
  }
  open func loadData() async throws -> Data { try await wait { loadData(completion: $0) } }
}

/// The public half needs nobody's permission.
open class LAPublicKey: NSObject, @unchecked Sendable {
  let key: SecKey
  init(_ key: SecKey) { self.key = key }
  @preconcurrency open func exportBytes(completion handler: @escaping @Sendable (Data?, (any Error)?) -> Void) {
    DispatchQueue.global().async { [self] in
      var problem: Unmanaged<CFError>?
      do { handler(try got(SecKeyCopyExternalRepresentation(key, &problem), problem), nil) } catch { handler(nil, error) }
    }
  }
  open func exportBytes() async throws -> Data { try await wait { exportBytes(completion: $0) } }
  open func canEncrypt(using algorithm: SecKeyAlgorithm) -> Bool { SecKeyIsAlgorithmSupported(key, .encrypt, algorithm) }
  open func canVerify(using algorithm: SecKeyAlgorithm) -> Bool { SecKeyIsAlgorithmSupported(key, .verify, algorithm) }
  @preconcurrency open func encrypt(_ data: Data, algorithm: SecKeyAlgorithm, completion handler: @escaping @Sendable (Data?, (any Error)?) -> Void) {
    DispatchQueue.global().async { [self] in
      var problem: Unmanaged<CFError>?
      do { handler(try got(SecKeyCreateEncryptedData(key, algorithm, data as NSData, &problem), problem), nil) } catch { handler(nil, error) }
    }
  }
  open func encrypt(_ data: Data, algorithm: SecKeyAlgorithm) async throws -> Data { try await wait { encrypt(data, algorithm: algorithm, completion: $0) } }
  @preconcurrency open func verify(_ signedData: Data, signature: Data, algorithm: SecKeyAlgorithm, completion handler: @escaping @Sendable ((any Error)?) -> Void) {
    DispatchQueue.global().async { [self] in
      var problem: Unmanaged<CFError>?
      let ok = SecKeyVerifySignature(key, algorithm, signedData as NSData, signature as NSData, &problem)
      handler(ok ? nil : problem.map { $0.takeRetainedValue() as any Error } ?? LAError(.authenticationFailed))
    }
  }
  open func verify(_ signedData: Data, signature: Data, algorithm: SecKeyAlgorithm) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in verify(signedData, signature: signature, algorithm: algorithm) { done.resume(with: $0.map { .failure($0) } ?? .success(())) } }
  }
}

open class LAPrivateKey: NSObject, @unchecked Sendable {
  let key: SecKey
  weak var right: LARight?
  public let publicKey: LAPublicKey
  init(_ key: SecKey) { self.key = key; publicKey = LAPublicKey(SecKeyCopyPublicKey(key)!) }
  open func canSign(using algorithm: SecKeyAlgorithm) -> Bool { SecKeyIsAlgorithmSupported(key, .sign, algorithm) }
  open func canDecrypt(using algorithm: SecKeyAlgorithm) -> Bool { SecKeyIsAlgorithmSupported(key, .decrypt, algorithm) }
  open func canExchangeKeys(using algorithm: SecKeyAlgorithm) -> Bool { SecKeyIsAlgorithmSupported(key, .keyExchange, algorithm) }
  @preconcurrency open func sign(_ data: Data, algorithm: SecKeyAlgorithm, completion handler: @escaping @Sendable (Data?, (any Error)?) -> Void) {
    later(right, handler) { [self] in var problem: Unmanaged<CFError>?; return try got(SecKeyCreateSignature(key, algorithm, data as NSData, &problem), problem) }
  }
  open func sign(_ data: Data, algorithm: SecKeyAlgorithm) async throws -> Data { try await wait { sign(data, algorithm: algorithm, completion: $0) } }
  @preconcurrency open func decrypt(_ data: Data, algorithm: SecKeyAlgorithm, completion handler: @escaping @Sendable (Data?, (any Error)?) -> Void) {
    later(right, handler) { [self] in var problem: Unmanaged<CFError>?; return try got(SecKeyCreateDecryptedData(key, algorithm, data as NSData, &problem), problem) }
  }
  open func decrypt(_ data: Data, algorithm: SecKeyAlgorithm) async throws -> Data { try await wait { decrypt(data, algorithm: algorithm, completion: $0) } }
  @preconcurrency open func exchangeKeys(publicKey: Data, algorithm: SecKeyAlgorithm, parameters: [AnyHashable: Any], completion handler: @escaping @Sendable (Data?, (any Error)?) -> Void) {
    nonisolated(unsafe) let parameters = NSDictionary(dictionary: parameters)
    later(right, handler) { [self] in
      var problem: Unmanaged<CFError>?
      let kind: [String: Any] = [kSecAttrKeyType as NSString as String: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeyClass as NSString as String: kSecAttrKeyClassPublic]
      guard let other = SecKeyCreateWithData(publicKey as NSData, kind as NSDictionary, &problem) else { return try got(nil, problem) }
      return try got(SecKeyCopyKeyExchangeResult(key, algorithm, other, parameters, &problem), problem)
    }
  }
  open func exchangeKeys(publicKey: Data, algorithm: SecKeyAlgorithm, parameters: [AnyHashable: Any]) async throws -> Data {
    try await wait { exchangeKeys(publicKey: publicKey, algorithm: algorithm, parameters: parameters, completion: $0) }
  }
}

/// Keeps rights in the app's keychain, each under its identifier.
open class LARightStore: NSObject, @unchecked Sendable {
  public static let shared = LARightStore()
  private struct Kept: Codable { var policy: Int, key: Data, secret: Data? }
  private let service = "com.apple.LocalAuthentication.rights"
  private var keyKind: NSDictionary { [kSecAttrKeyType as NSString as String: kSecAttrKeyTypeECSECPrimeRandom, kSecAttrKeyClass as NSString as String: kSecAttrKeyClassPrivate, kSecAttrKeySizeInBits as NSString as String: 256] as [String: Any] as NSDictionary }
  private func query(_ identifier: String?) -> [String: Any] {
    var q: [String: Any] = [kSecClass as NSString as String: kSecClassGenericPassword, kSecAttrService as NSString as String: service]
    if let identifier { q[kSecAttrAccount as NSString as String] = identifier }
    return q
  }
  private func run<T: Sendable>(_ handler: @escaping @Sendable (T?, (any Error)?) -> Void, _ work: @escaping @Sendable () throws -> T) {
    DispatchQueue.global().async { do { handler(try work(), nil) } catch { handler(nil, error) } }
  }
  private func check(_ status: OSStatus) throws { if status != errSecSuccess { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) } }
  private func make(_ kept: Kept) throws -> LAPersistedRight {
    var problem: Unmanaged<CFError>?
    guard let key = SecKeyCreateWithData(kept.key as NSData, keyKind, &problem) else { _ = try got(nil, problem); throw LAError(.invalidContext) }
    return LAPersistedRight(LAAuthenticationRequirement(LAPolicy(rawValue: kept.policy) ?? .deviceOwnerAuthentication), key: key, secret: kept.secret)
  }
  private func read(_ identifier: String) throws -> LAPersistedRight {
    var found: CFTypeRef?, q = query(identifier)
    q[kSecReturnData as NSString as String] = true
    try check(SecItemCopyMatching(q as NSDictionary, &found))
    guard let data = (found as? NSData) as Data? ?? found as? Data else { throw LAError(.invalidContext) }
    return try make(JSONDecoder().decode(Kept.self, from: data))
  }
  private func save(_ right: LARight, _ identifier: String, _ secret: Data?) throws -> LAPersistedRight {
    var problem: Unmanaged<CFError>?
    guard let key = SecKeyCreateRandomKey(keyKind, &problem) else { _ = try got(nil, problem); throw LAError(.invalidContext) }
    let kept = Kept(policy: right.requirement.policy.rawValue, key: try got(SecKeyCopyExternalRepresentation(key, &problem), problem), secret: secret)
    SecItemDelete(query(identifier) as NSDictionary)
    var q = query(identifier); q[kSecValueData as NSString as String] = try JSONEncoder().encode(kept)
    try check(SecItemAdd(q as NSDictionary, nil))
    return try make(kept)
  }
  private func remove(_ identifier: String?) throws { let s = SecItemDelete(query(identifier) as NSDictionary); if identifier != nil || s != errSecItemNotFound { try check(s) } }

  @preconcurrency open func right(forIdentifier identifier: String, completion handler: @escaping @Sendable (LAPersistedRight?, (any Error)?) -> Void) { run(handler) { try self.read(identifier) } }
  @preconcurrency open func saveRight(_ right: LARight, identifier: String, completion handler: @escaping @Sendable (LAPersistedRight?, (any Error)?) -> Void) { run(handler) { try self.save(right, identifier, nil) } }
  @preconcurrency open func saveRight(_ right: LARight, identifier: String, secret: Data, completion handler: @escaping @Sendable (LAPersistedRight?, (any Error)?) -> Void) { run(handler) { try self.save(right, identifier, secret) } }
  @preconcurrency open func removeRight(forIdentifier identifier: String, completion handler: @escaping @Sendable ((any Error)?) -> Void) { run({ (_: Bool?, e) in handler(e) }) { try self.remove(identifier); return true } }
  @preconcurrency open func removeAllRights(completion handler: @escaping @Sendable ((any Error)?) -> Void) { run({ (_: Bool?, e) in handler(e) }) { try self.remove(nil); return true } }
  /// Looks for the right's key, because a right doesn't know its identifier.
  @preconcurrency open func removeRight(_ right: LAPersistedRight, completion handler: @escaping @Sendable ((any Error)?) -> Void) {
    run({ (_: Bool?, e) in handler(e) }) { [self] in
      var found: CFTypeRef?, q = query(nil)
      q[kSecReturnAttributes as NSString as String] = true; q[kSecMatchLimit as NSString as String] = kSecMatchLimitAll
      try check(SecItemCopyMatching(q as NSDictionary, &found))
      var problem: Unmanaged<CFError>?
      let mine = SecKeyCopyExternalRepresentation(right.key.key, &problem).map { $0 as NSData as Data }
      for item in (found as? [[String: Any]]) ?? [] {
        guard let name = item[kSecAttrAccount as NSString as String] as? String, let other = try? read(name) else { continue }
        if SecKeyCopyExternalRepresentation(other.key.key, &problem).map({ $0 as NSData as Data }) == mine { try remove(name); return true }
      }
      throw NSError(domain: NSOSStatusErrorDomain, code: Int(errSecItemNotFound))
    }
  }
  open func right(forIdentifier identifier: String) async throws -> LAPersistedRight { try await wait { right(forIdentifier: identifier, completion: $0) } }
  open func saveRight(_ right: LARight, identifier: String) async throws -> LAPersistedRight { try await wait { saveRight(right, identifier: identifier, completion: $0) } }
  open func saveRight(_ right: LARight, identifier: String, secret: Data) async throws -> LAPersistedRight { try await wait { saveRight(right, identifier: identifier, secret: secret, completion: $0) } }
  open func removeRight(_ right: LAPersistedRight) async throws { let _: Bool = try await wait { done in removeRight(right) { done($0 == nil ? true : nil, $0) } } }
  open func removeRight(forIdentifier identifier: String) async throws { let _: Bool = try await wait { done in removeRight(forIdentifier: identifier) { done($0 == nil ? true : nil, $0) } } }
  open func removeAllRights() async throws { let _: Bool = try await wait { done in removeAllRights { done($0 == nil ? true : nil, $0) } } }
}
