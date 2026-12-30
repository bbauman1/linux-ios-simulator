import CryptoKit
import Foundation

// Passkeys. With SIM_PASSKEYS=1 the simulator has a password manager that says yes to everything: it makes real keys, keeps them in the
// app's Library folder and signs with them, so an app's own server or test server can check what it gets. Without the setting every
// request ends as if the person had closed the sheet, which is what a simulator without an account does.

// MARK: What requests and answers have in common
public protocol ASPublicKeyCredential: ASAuthorizationCredential { var rawClientDataJSON: Data { get }; var credentialID: Data { get } }
public protocol ASAuthorizationPublicKeyCredentialRegistration: ASPublicKeyCredential { var rawAttestationObject: Data? { get } }
public protocol ASAuthorizationPublicKeyCredentialAssertion: ASPublicKeyCredential { var rawAuthenticatorData: Data! { get }; var userID: Data! { get }; var signature: Data! { get } }
public protocol ASAuthorizationPublicKeyCredentialDescriptor: AnyObject { var credentialID: Data { get set } }
public protocol ASAuthorizationPublicKeyCredentialRegistrationRequest: AnyObject {
  var relyingPartyIdentifier: String { get }; var userID: Data { get set }; var name: String { get set }; var displayName: String? { get set }; var challenge: Data { get set }
  var userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference { get set }; var attestationPreference: ASAuthorizationPublicKeyCredentialAttestationKind { get set }
}
public protocol ASAuthorizationPublicKeyCredentialAssertionRequest: AnyObject {
  var challenge: Data { get set }; var relyingPartyIdentifier: String { get set }; var userVerificationPreference: ASAuthorizationPublicKeyCredentialUserVerificationPreference { get set }
}
public enum ASAuthorizationPublicKeyCredentialAttachment: Int, Sendable { case platform, crossPlatform }

// MARK: Extra data that keys can give or keep
/// Two secrets that only this passkey can make from two salts, for apps that encrypt with them.
public struct ASAuthorizationPublicKeyCredentialPRFAssertionInput: Sendable {
  public struct InputValues: Sendable, Hashable { public var saltInput1: Data, saltInput2: Data?; public init(saltInput1: Data, saltInput2: Data? = nil) { self.saltInput1 = saltInput1; self.saltInput2 = saltInput2 }
    public static func saltInput1(_ saltInput1: Data, saltInput2: Data? = nil) -> Self { Self(saltInput1: saltInput1, saltInput2: saltInput2) } }
  public let inputValues: InputValues?, perCredentialInputValues: [Data: InputValues]?
  public static func inputValues(_ values: InputValues, perCredentialInputValues: [Data: InputValues]? = nil) -> Self { Self(inputValues: values, perCredentialInputValues: perCredentialInputValues) }
  public static func perCredentialInputValues(_ values: [Data: InputValues]) -> Self { Self(inputValues: nil, perCredentialInputValues: values) }
}
public struct ASAuthorizationPublicKeyCredentialPRFRegistrationInput: Sendable {
  public typealias InputValues = ASAuthorizationPublicKeyCredentialPRFAssertionInput.InputValues
  public let shouldCheckForSupport: Bool, inputValues: InputValues?
  public static var checkForSupport: Self { Self(shouldCheckForSupport: true, inputValues: nil) }
  public static func inputValues(_ values: InputValues) -> Self { Self(shouldCheckForSupport: false, inputValues: values) }
}
public struct ASAuthorizationPublicKeyCredentialPRFAssertionOutput: Sendable { public let first: SymmetricKey, second: SymmetricKey?; public init(first: SymmetricKey, second: SymmetricKey? = nil) { self.first = first; self.second = second } }
public struct ASAuthorizationPublicKeyCredentialPRFRegistrationOutput: Sendable {
  public let isSupported: Bool, first: SymmetricKey?, second: SymmetricKey?
  public static var supported: Self { Self(isSupported: true, first: nil, second: nil) }
  public static var unsupported: Self { Self(isSupported: false, first: nil, second: nil) }
  public init(first: SymmetricKey, second: SymmetricKey? = nil) { self.init(isSupported: true, first: first, second: second) }
  init(isSupported: Bool, first: SymmetricKey?, second: SymmetricKey?) { self.isSupported = isSupported; self.first = first; self.second = second }
}
/// Data that a passkey keeps for its server.
public struct ASAuthorizationPublicKeyCredentialLargeBlobRegistrationInput: Sendable { public enum SupportRequirement: Sendable { case preferred, required }; public let supportRequirement: SupportRequirement; public static let supportPreferred = Self(supportRequirement: .preferred), supportRequired = Self(supportRequirement: .required) }
public struct ASAuthorizationPublicKeyCredentialLargeBlobRegistrationOutput: Sendable { public let isSupported: Bool; public static let supported = Self(isSupported: true), unsupported = Self(isSupported: false) }
public struct ASAuthorizationPublicKeyCredentialLargeBlobAssertionInput: Sendable { public enum Operation: Sendable { case read, write(Data) }; public let operation: Operation; public static var read: Self { Self(operation: .read) }; public static func write(_ data: Data) -> Self { Self(operation: .write(data)) } }
public struct ASAuthorizationPublicKeyCredentialLargeBlobAssertionOutput: Sendable { public enum OperationResult: Sendable { case read(data: Data?), write(success: Bool) }; public let result: OperationResult; public static func read(data: Data?) -> Self { Self(result: .read(data: data)) }; public static func write(success: Bool) -> Self { Self(result: .write(success: success)) } }

// MARK: This device's passkeys
open class ASAuthorizationPlatformPublicKeyCredentialDescriptor: NSObject, ASAuthorizationPublicKeyCredentialDescriptor, @unchecked Sendable { open var credentialID: Data; public init(credentialID: Data) { self.credentialID = credentialID } }
open class ASAuthorizationPlatformPublicKeyCredentialRegistration: NSObject, ASAuthorizationPublicKeyCredentialRegistration, @unchecked Sendable {
  public let rawAttestationObject: Data?, rawClientDataJSON: Data, credentialID: Data, attachment = ASAuthorizationPublicKeyCredentialAttachment.platform
  public let largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobRegistrationOutput?, prf: ASAuthorizationPublicKeyCredentialPRFRegistrationOutput?
  init(_ attestation: Data, _ clientData: Data, _ id: Data, blob: ASAuthorizationPublicKeyCredentialLargeBlobRegistrationOutput?, prf: ASAuthorizationPublicKeyCredentialPRFRegistrationOutput?) { rawAttestationObject = attestation; rawClientDataJSON = clientData; credentialID = id; largeBlob = blob; self.prf = prf }
}
open class ASAuthorizationPlatformPublicKeyCredentialAssertion: NSObject, ASAuthorizationPublicKeyCredentialAssertion, @unchecked Sendable {
  public let rawAuthenticatorData: Data!, userID: Data!, signature: Data!, rawClientDataJSON: Data, credentialID: Data, attachment = ASAuthorizationPublicKeyCredentialAttachment.platform
  public let largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobAssertionOutput?, prf: ASAuthorizationPublicKeyCredentialPRFAssertionOutput?
  init(_ data: Data, _ user: Data, _ signature: Data, _ clientData: Data, _ id: Data, blob: ASAuthorizationPublicKeyCredentialLargeBlobAssertionOutput?, prf: ASAuthorizationPublicKeyCredentialPRFAssertionOutput?) { rawAuthenticatorData = data; userID = user; self.signature = signature; rawClientDataJSON = clientData; credentialID = id; largeBlob = blob; self.prf = prf }
}
open class ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest: ASAuthorizationRequest, ASAuthorizationPublicKeyCredentialRegistrationRequest, @unchecked Sendable {
  public enum RequestStyle: Int, Sendable { case standard, conditional }
  open var challenge: Data, name: String, userID: Data, displayName: String?, userVerificationPreference = ASAuthorizationPublicKeyCredentialUserVerificationPreference.preferred, attestationPreference = ASAuthorizationPublicKeyCredentialAttestationKind.none
  public let relyingPartyIdentifier: String
  open var excludedCredentials: [ASAuthorizationPlatformPublicKeyCredentialDescriptor]? = [], requestStyle = RequestStyle.standard, shouldShowHybridTransport = true
  open var largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobRegistrationInput?, prf: ASAuthorizationPublicKeyCredentialPRFRegistrationInput?
  var origin: String?
  init(_ provider: any ASAuthorizationProvider, _ relyingParty: String, _ challenge: Data, _ name: String, _ userID: Data) { self.challenge = challenge; self.name = name; self.userID = userID; relyingPartyIdentifier = relyingParty; super.init(provider: provider) }
}
open class ASAuthorizationPlatformPublicKeyCredentialAssertionRequest: ASAuthorizationRequest, ASAuthorizationPublicKeyCredentialAssertionRequest, @unchecked Sendable {
  open var challenge: Data, relyingPartyIdentifier: String, allowedCredentials: [ASAuthorizationPlatformPublicKeyCredentialDescriptor] = [], userVerificationPreference = ASAuthorizationPublicKeyCredentialUserVerificationPreference.preferred, shouldShowHybridTransport = true
  open var largeBlob: ASAuthorizationPublicKeyCredentialLargeBlobAssertionInput?, prf: ASAuthorizationPublicKeyCredentialPRFAssertionInput?
  var origin: String?
  init(_ provider: ASAuthorizationPlatformPublicKeyCredentialProvider, _ challenge: Data) { self.challenge = challenge; relyingPartyIdentifier = provider.relyingPartyIdentifier; super.init(provider: provider) }
}
open class ASAuthorizationPlatformPublicKeyCredentialProvider: NSObject, ASAuthorizationProvider, @unchecked Sendable {
  public let relyingPartyIdentifier: String
  public init(relyingPartyIdentifier: String) { self.relyingPartyIdentifier = relyingPartyIdentifier }
  open func createCredentialRegistrationRequest(challenge: Data, name: String, userID: Data) -> ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest { .init(self, relyingPartyIdentifier, challenge, name, userID) }
  open func createCredentialRegistrationRequest(challenge: Data, name: String, userID: Data, requestStyle: ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest.RequestStyle) -> ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest { let request = createCredentialRegistrationRequest(challenge: challenge, name: name, userID: userID); request.requestStyle = requestStyle; return request }
  open func createCredentialAssertionRequest(challenge: Data) -> ASAuthorizationPlatformPublicKeyCredentialAssertionRequest { .init(self, challenge) }
}

// MARK: Security keys, of which there is never one plugged in
open class ASAuthorizationSecurityKeyPublicKeyCredentialDescriptor: NSObject, ASAuthorizationPublicKeyCredentialDescriptor, @unchecked Sendable {
  public struct Transport: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let usb = Self("usb"), nfc = Self("nfc"), bluetooth = Self("ble"), allSupported: [Self] = [usb, nfc, bluetooth] }
  open var credentialID: Data, transports: [Transport]; public init(credentialID: Data, transports: [Transport]) { self.credentialID = credentialID; self.transports = transports }
}
open class ASAuthorizationSecurityKeyPublicKeyCredentialRegistrationRequest: ASAuthorizationRequest, ASAuthorizationPublicKeyCredentialRegistrationRequest, @unchecked Sendable {
  open var challenge: Data, name: String, userID: Data, displayName: String?, userVerificationPreference = ASAuthorizationPublicKeyCredentialUserVerificationPreference.preferred, attestationPreference = ASAuthorizationPublicKeyCredentialAttestationKind.none
  public let relyingPartyIdentifier: String
  open var credentialParameters: [ASAuthorizationPublicKeyCredentialParameters] = [], excludedCredentials: [ASAuthorizationSecurityKeyPublicKeyCredentialDescriptor] = [], residentKeyPreference = ASAuthorizationPublicKeyCredentialResidentKeyPreference.discouraged, prf: ASAuthorizationPublicKeyCredentialPRFRegistrationInput?
  init(_ provider: ASAuthorizationSecurityKeyPublicKeyCredentialProvider, _ challenge: Data, _ displayName: String, _ name: String, _ userID: Data) { self.challenge = challenge; self.name = name; self.displayName = displayName; self.userID = userID; relyingPartyIdentifier = provider.relyingPartyIdentifier; super.init(provider: provider) }
}
open class ASAuthorizationSecurityKeyPublicKeyCredentialAssertionRequest: ASAuthorizationRequest, ASAuthorizationPublicKeyCredentialAssertionRequest, @unchecked Sendable {
  open var challenge: Data, relyingPartyIdentifier: String, allowedCredentials: [ASAuthorizationSecurityKeyPublicKeyCredentialDescriptor] = [], userVerificationPreference = ASAuthorizationPublicKeyCredentialUserVerificationPreference.preferred, appID: String?, prf: ASAuthorizationPublicKeyCredentialPRFAssertionInput?
  init(_ provider: ASAuthorizationSecurityKeyPublicKeyCredentialProvider, _ challenge: Data) { self.challenge = challenge; relyingPartyIdentifier = provider.relyingPartyIdentifier; super.init(provider: provider) }
}
open class ASAuthorizationSecurityKeyPublicKeyCredentialProvider: NSObject, ASAuthorizationProvider, @unchecked Sendable {
  public let relyingPartyIdentifier: String
  public init(relyingPartyIdentifier: String) { self.relyingPartyIdentifier = relyingPartyIdentifier }
  open func createCredentialRegistrationRequest(challenge: Data, displayName: String, name: String, userID: Data) -> ASAuthorizationSecurityKeyPublicKeyCredentialRegistrationRequest { .init(self, challenge, displayName, name, userID) }
  open func createCredentialAssertionRequest(challenge: Data) -> ASAuthorizationSecurityKeyPublicKeyCredentialAssertionRequest { .init(self, challenge) }
}

// MARK: For browsers, which say for which page they ask
extension ASAuthorizationPlatformPublicKeyCredentialProvider: ASAuthorizationWebBrowserPlatformPublicKeyCredentialProvider {
  public func createCredentialAssertionRequest(clientData: ASPublicKeyCredentialClientData) -> ASAuthorizationPlatformPublicKeyCredentialAssertionRequest { let request = createCredentialAssertionRequest(challenge: clientData.challenge); request.origin = clientData.origin; return request }
  public func createCredentialRegistrationRequest(clientData: ASPublicKeyCredentialClientData, name: String, userID: Data) -> ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest { createCredentialRegistrationRequest(clientData: clientData, name: name, userID: userID, requestStyle: .standard) }
  public func createCredentialRegistrationRequest(clientData: ASPublicKeyCredentialClientData, name: String, userID: Data, requestStyle: ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest.RequestStyle) -> ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest { let request = createCredentialRegistrationRequest(challenge: clientData.challenge, name: name, userID: userID, requestStyle: requestStyle); request.origin = clientData.origin; return request }
}
extension ASAuthorizationSecurityKeyPublicKeyCredentialProvider: ASAuthorizationWebBrowserSecurityKeyPublicKeyCredentialProvider {
  public func createCredentialAssertionRequest(clientData: ASPublicKeyCredentialClientData) -> ASAuthorizationSecurityKeyPublicKeyCredentialAssertionRequest { createCredentialAssertionRequest(challenge: clientData.challenge) }
  public func createCredentialRegistrationRequest(clientData: ASPublicKeyCredentialClientData, displayName: String, name: String, userID: Data) -> ASAuthorizationSecurityKeyPublicKeyCredentialRegistrationRequest { createCredentialRegistrationRequest(challenge: clientData.challenge, displayName: displayName, name: name, userID: userID) }
}

// MARK: A new account in one step: a name, a way to reach the person, and a passkey
open class ASAuthorizationAccountCreationPlatformPublicKeyCredentialRequest: ASAuthorizationRequest, @unchecked Sendable {
  open var acceptedContactIdentifiers: [ASContactIdentifierRequest], shouldRequestName: Bool, challenge: Data, userID: Data
  public let relyingPartyIdentifier: String
  init(_ provider: ASAuthorizationAccountCreationProvider, _ contacts: [ASContactIdentifierRequest], _ name: Bool, _ site: String, _ challenge: Data, _ user: Data) { acceptedContactIdentifiers = contacts; shouldRequestName = name; relyingPartyIdentifier = site; self.challenge = challenge; userID = user; super.init(provider: provider) }
}
open class ASAuthorizationAccountCreationPlatformPublicKeyCredential: NSObject, ASAuthorizationCredential, @unchecked Sendable {
  public let contactIdentifier: ASContactIdentifier, name: PersonNameComponents?, credentialRegistration: ASAuthorizationPlatformPublicKeyCredentialRegistration
  init(_ contact: ASContactIdentifier, _ name: PersonNameComponents?, _ registration: ASAuthorizationPlatformPublicKeyCredentialRegistration) { contactIdentifier = contact; self.name = name; credentialRegistration = registration }
}
open class ASAuthorizationAccountCreationProvider: NSObject, ASAuthorizationProvider, @unchecked Sendable {
  open func createPlatformPublicKeyCredentialRegistrationRequest(acceptedContactIdentifiers: [ASContactIdentifierRequest], shouldRequestName: Bool, relyingPartyIdentifier: String, challenge: Data, userID: Data) -> ASAuthorizationAccountCreationPlatformPublicKeyCredentialRequest { .init(self, acceptedContactIdentifiers, shouldRequestName, relyingPartyIdentifier, challenge, userID) }
}

// MARK: The password manager
struct Passkey: Codable { var id: Data, site: String, user: Data, name: String, key: Data, secret: Data, blob: Data? }
final class PasskeyStore: @unchecked Sendable {
  static let shared = PasskeyStore(), isOn = ProcessInfo.processInfo.environment["SIM_PASSKEYS"].map { !["", "0"].contains($0) } ?? false
  private let lock = NSLock(), file = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Passkeys.json")
  private func change<T>(_ body: (inout [Passkey]) throws -> T) rethrows -> T {
    try lock.withLock {
      var all = (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode([Passkey].self, from: $0) } ?? []
      let result = try body(&all)
      try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true); try? JSONEncoder().encode(all).write(to: file, options: .atomic)
      return result
    }
  }
  /// The client data that iOS writes: what is asked, the challenge, and the site as an address.
  private func clientData(_ type: String, _ challenge: Data, _ origin: String) -> Data {
    let text = challenge.base64EncodedString().replacing("+", with: "-").replacing("/", with: "_").replacing("=", with: "")
    return Data(#"{"type":"webauthn.\#(type)","challenge":"\#(text)","origin":"\#(origin)"}"#.utf8)
  }
  private func random(_ count: Int) -> Data { SymmetricKey(size: .init(bitCount: count * 8)).withUnsafeBytes { Data($0) } }
  /// A site's hash, what was checked (a person, their face, a key that is backed up) and how often the key signed, which is always 0 for a synced one.
  private func authenticatorData(_ site: String, key: Data = Data()) -> Data {
    var data = Data(SHA256.hash(data: Data(site.utf8))); data.append(contentsOf: [key.isEmpty ? 0x1D : 0x5D, 0, 0, 0, 0]); data.append(key); return data
  }
  private func prf(_ secret: Data, _ values: ASAuthorizationPublicKeyCredentialPRFAssertionInput.InputValues) -> (SymmetricKey, SymmetricKey?) {
    func one(_ salt: Data) -> SymmetricKey { SymmetricKey(data: Data(HMAC<SHA256>.authenticationCode(for: Data(SHA256.hash(data: Data("WebAuthn PRF".utf8) + [0] + salt)), using: SymmetricKey(data: secret)))) }
    return (one(values.saltInput1), values.saltInput2.map(one))
  }

  func register(_ request: ASAuthorizationPlatformPublicKeyCredentialRegistrationRequest) throws -> ASAuthorizationPlatformPublicKeyCredentialRegistration {
    let site = request.relyingPartyIdentifier, key = P256.Signing.PrivateKey(), new = Passkey(id: random(20), site: site, user: request.userID, name: request.name, key: key.rawRepresentation, secret: random(32), blob: nil)
    try change { all in
      if all.contains(where: { old in old.site == site && request.excludedCredentials?.contains { $0.credentialID == old.id } == true }) { throw ASAuthorizationError(.matchedExcludedCredential) }
      // A new passkey for the same person takes the old one's place.
      all.removeAll { $0.site == site && $0.user == request.userID }; all.append(new)
    }
    let point = key.publicKey.rawRepresentation
    // The public key as COSE writes it: kind 2, algorithm -7, curve 1, x and y.
    var cose = Data([0xA5, 0x01, 0x02, 0x03, 0x26, 0x20, 0x01, 0x21, 0x58, 0x20]); cose.append(point.prefix(32)); cose.append(contentsOf: [0x22, 0x58, 0x20]); cose.append(point.suffix(32))
    var credential = Data(count: 16); credential.append(contentsOf: [0, UInt8(new.id.count)]); credential.append(new.id); credential.append(cose)
    let data = authenticatorData(site, key: credential)
    // {"fmt": "none", "attStmt": {}, "authData": data}
    let length: [UInt8] = data.count < 256 ? [0x58, UInt8(data.count)] : [0x59, UInt8(data.count >> 8), UInt8(data.count & 255)]
    var attestation = Data([0xA3]); func text(_ word: String) { attestation.append(0x60 | UInt8(word.utf8.count)); attestation.append(contentsOf: word.utf8) }
    text("fmt"); text("none"); text("attStmt"); attestation.append(0xA0); text("authData"); attestation.append(contentsOf: length); attestation.append(data)
    let values = request.prf?.inputValues.map { prf(new.secret, $0) }
    return .init(attestation, clientData("create", request.challenge, request.origin ?? "https://" + site), new.id, blob: request.largeBlob.map { _ in .supported }, prf: request.prf.map { _ in .init(isSupported: true, first: values?.0, second: values?.1) })
  }
  func createAccount(_ request: ASAuthorizationAccountCreationPlatformPublicKeyCredentialRequest) throws -> ASAuthorizationAccountCreationPlatformPublicKeyCredential {
    guard let wanted = request.acceptedContactIdentifiers.first else { throw ASAuthorizationError(.failed) }
    var name: PersonNameComponents?; if request.shouldRequestName { name = PersonNameComponents(); name!.givenName = "Alex"; name!.familyName = "Example" }
    var mail = ASEmailIdentifier(), phone = ASPhoneNumberIdentifier(); mail.value = "person@example.com"; phone.value = "+15555550100"
    let isMail = switch wanted { case .email: true; case .phoneNumber: false }
    return .init(isMail ? .email(mail) : .phoneNumber(phone), name, try register(.init(request.provider, request.relyingPartyIdentifier, request.challenge, isMail ? mail.value : phone.value, request.userID)))
  }
  func sign(_ request: ASAuthorizationPlatformPublicKeyCredentialAssertionRequest) throws -> ASAuthorizationPlatformPublicKeyCredentialAssertion {
    let site = request.relyingPartyIdentifier, allowed = request.allowedCredentials.map(\.credentialID)
    let (passkey, blob) = try change { all -> (Passkey, ASAuthorizationPublicKeyCredentialLargeBlobAssertionOutput?) in
      guard let index = all.lastIndex(where: { $0.site == site && (allowed.isEmpty || allowed.contains($0.id)) }) else { throw ASAuthorizationError(.canceled) }
      switch request.largeBlob?.operation { case .read: return (all[index], .read(data: all[index].blob)); case .write(let data): all[index].blob = data; return (all[index], .write(success: true)); case nil: return (all[index], nil) }
    }
    let data = authenticatorData(site), client = clientData("get", request.challenge, request.origin ?? "https://" + site)
    let signature = try P256.Signing.PrivateKey(rawRepresentation: passkey.key).signature(for: data + Data(SHA256.hash(data: client))).derRepresentation
    let values = (request.prf?.perCredentialInputValues?[passkey.id] ?? request.prf?.inputValues).map { prf(passkey.secret, $0) }
    return .init(data, passkey.user, signature, client, passkey.id, blob: blob, prf: values.map { .init(first: $0.0, second: $0.1) })
  }
}
