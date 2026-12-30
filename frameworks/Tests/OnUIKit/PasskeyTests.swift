import AuthenticationServices
import CryptoKit
import UIKit

@MainActor final class Answer: NSObject, ASAuthorizationControllerDelegate {
  var result: Result<ASAuthorization, any Error>?
  func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) { result = .success(authorization) }
  func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error) { result = .failure(error) }
  static func to(_ requests: ASAuthorizationRequest...) -> Result<ASAuthorization, any Error> {
    let answer = Answer(), controller = ASAuthorizationController(authorizationRequests: requests); controller.delegate = answer; controller.performRequests()
    let end = Date() + 5; while answer.result == nil, Date() < end { RunLoop.main.run(until: Date() + 0.01) }
    return answer.result ?? .failure(CocoaError(.userCancelled))
  }
}
/// What a server does: reads the public key from the attestation and checks signatures with it.
struct Server {
  let id: Data, key: P256.Signing.PublicKey, site: Data
  init?(_ new: ASAuthorizationPlatformPublicKeyCredentialRegistration, site: String) {
    guard let all = new.rawAttestationObject, let mark = all.range(of: Data("authData".utf8)) else { return nil }
    let data = all[(mark.upperBound + 2)...]; self.site = Data(SHA256.hash(data: Data(site.utf8)))
    guard all[mark.upperBound] == 0x58, Int(all[mark.upperBound + 1]) == data.count, data.prefix(32) == self.site, data[data.startIndex + 32] == 0x5D else { return nil }
    let rest = data.dropFirst(32 + 5 + 16), count = Int(rest[rest.startIndex + 1]); id = Data(rest.dropFirst(2).prefix(count))
    let cose = Data(rest.dropFirst(2 + count)); guard let key = try? P256.Signing.PublicKey(rawRepresentation: cose[10..<42] + cose[45..<77]) else { return nil }
    self.key = key
  }
  func accepts(_ answer: ASAuthorizationPlatformPublicKeyCredentialAssertion, _ challenge: Data) -> Bool {
    guard let client = try? JSONSerialization.jsonObject(with: answer.rawClientDataJSON) as? [String: Any], client["type"] as? String == "webauthn.get" else { return false }
    let text = challenge.base64EncodedString().replacing("+", with: "-").replacing("/", with: "_").replacing("=", with: "")
    guard client["challenge"] as? String == text, answer.credentialID == id, answer.rawAuthenticatorData.prefix(32) == site, let signature = try? P256.Signing.ECDSASignature(derRepresentation: answer.signature) else { return false }
    return key.isValidSignature(signature, for: answer.rawAuthenticatorData + Data(SHA256.hash(data: answer.rawClientDataJSON)))
  }
}

@main struct Tests {
  @MainActor static func main() {
    setenv("SIM_PASSKEYS", "1", 1)
    let provider = ASAuthorizationPlatformPublicKeyCredentialProvider(relyingPartyIdentifier: "example.com"), challenge = Data((0..<32).map { UInt8($0 * 7) }), user = Data("ada".utf8)
    func error(_ result: Result<ASAuthorization, any Error>) -> ASAuthorizationError.Code? { if case .failure(let error) = result { return (error as? ASAuthorizationError)?.code }; return nil }
    same(error(Answer.to(provider.createCredentialAssertionRequest(challenge: challenge))), .canceled, "no passkey yet")
    let request = provider.createCredentialRegistrationRequest(challenge: challenge, name: "Ada", userID: user); request.prf = .checkForSupport; request.largeBlob = .supportPreferred
    guard case .success(let made) = Answer.to(request), let new = made.credential as? ASAuthorizationPlatformPublicKeyCredentialRegistration, let server = Server(new, site: "example.com") else { check(false, "made"); finish("Passkeys") }
    same(server.id, new.credentialID, "the identifier"); check(new.prf?.isSupported == true && new.largeBlob?.isSupported == true, "what it can do"); check(made.provider === provider, "its provider")

    func sign(_ change: (ASAuthorizationPlatformPublicKeyCredentialAssertionRequest) -> Void = { _ in }) -> ASAuthorizationPlatformPublicKeyCredentialAssertion? {
      let request = provider.createCredentialAssertionRequest(challenge: challenge); change(request)
      return (try? Answer.to(ASAuthorizationPasswordProvider().createRequest(), request).get())?.credential as? ASAuthorizationPlatformPublicKeyCredentialAssertion
    }
    let signed = sign(); check(signed.map { server.accepts($0, challenge) } == true, "the server accepts it"); check(signed.map { server.accepts($0, user) } == false, "but not for another challenge"); same(signed?.userID, user, "the user")
    let salt = ASAuthorizationPublicKeyCredentialPRFAssertionInput.InputValues.saltInput1(Data("a".utf8), saltInput2: Data("b".utf8))
    let one = sign { $0.prf = .inputValues(salt) }?.prf, two = sign { $0.prf = .inputValues(salt) }?.prf
    check(one != nil && one?.first == two?.first && one?.first != one?.second, "the same secrets each time")
    _ = sign { $0.largeBlob = .write(Data("kept".utf8)) }
    if case .read(let data)? = sign({ $0.largeBlob = .read })?.largeBlob?.result { same(data, Data("kept".utf8), "data it keeps") } else { check(false, "data it keeps") }
    check(sign { $0.allowedCredentials = [.init(credentialID: user)] } == nil, "not one of the allowed"); check(sign { $0.relyingPartyIdentifier = "example.org" } == nil, "another site")
    let again = provider.createCredentialRegistrationRequest(challenge: challenge, name: "Bo", userID: Data("bo".utf8)); again.excludedCredentials = [.init(credentialID: new.credentialID)]
    same(error(Answer.to(again)), .matchedExcludedCredential, "has one already")
    same(error(Answer.to(ASAuthorizationSecurityKeyPublicKeyCredentialProvider(relyingPartyIdentifier: "example.com").createCredentialAssertionRequest(challenge: challenge))), .canceled, "no security key")
    let page = provider.createCredentialAssertionRequest(clientData: ASPublicKeyCredentialClientData(challenge: challenge, origin: "https://login.example.com"))
    let paged = (try? Answer.to(page).get())?.credential as? ASAuthorizationPlatformPublicKeyCredentialAssertion; check(paged.map { String(decoding: $0.rawClientDataJSON, as: UTF8.self).contains("https://login.example.com") } == true, "a browser's page")
    let account = (try? Answer.to(ASAuthorizationAccountCreationProvider().createPlatformPublicKeyCredentialRegistrationRequest(acceptedContactIdentifiers: [.email], shouldRequestName: true, relyingPartyIdentifier: "new.example.com", challenge: challenge, userID: user)).get())?.credential as? ASAuthorizationAccountCreationPlatformPublicKeyCredential
    same(account?.name?.givenName, "Alex", "a new account's name"); check(account.map { Server($0.credentialRegistration, site: "new.example.com") != nil } == true, "and its passkey")
    if case .email(let mail)? = account?.contactIdentifier { same(mail.value, "person@example.com", "and its address") } else { check(false, "and its address") }
    finish("Passkeys")
  }
}
