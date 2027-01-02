// Rights that need Face ID: authorizing them, and the keys and secrets that the store keeps.
import Foundation
import LocalAuthentication
import Security

@main enum RightsTests {
  static func main() async throws {
    let plain = LARight(); same(plain.state, .unknown, "not asked yet")
    try await plain.checkCanAuthorize(); try await plain.authorize(localizedReason: "test"); same(plain.state, .authorized, "authorized")
    await plain.deauthorize(); same(plain.state, .notAuthorized, "given back")
    setenv("SIM_AUTHENTICATION", "cancel", 1)
    do { try await plain.authorize(localizedReason: "test"); check(false, "cancelled") } catch { same((error as? LAError)?.code, .userCancel, "cancelled") }
    same(plain.state, .notAuthorized, "not authorized after cancelling"); unsetenv("SIM_AUTHENTICATION")
    setenv("SIM_BIOMETRY", "none", 1)
    do { try await LARight(requirement: .biometry).checkCanAuthorize(); check(false, "no Face ID") } catch { same((error as? LAError)?.code ?? LAError.Code(rawValue: (error as NSError).code), .biometryNotAvailable, "no Face ID") }
    try await LARight(requirement: .biometry(fallback: .devicePasscode)).checkCanAuthorize(); unsetenv("SIM_BIOMETRY")

    let store = LARightStore.shared; try? await store.removeAllRights()
    do { _ = try await store.right(forIdentifier: "a"); check(false, "nothing kept yet") } catch { same((error as NSError).code, Int(errSecItemNotFound), "nothing kept yet") }
    let kept = try await store.saveRight(LARight(requirement: .biometry), identifier: "a", secret: Data("secret".utf8))
    do { _ = try await kept.secret.loadData(); check(false, "the secret needs Face ID") } catch { check(error is LAError, "the secret needs Face ID") }
    try await kept.authorize(localizedReason: "test"); same(try await kept.secret.loadData(), Data("secret".utf8), "the secret")
    let again = try await store.right(forIdentifier: "a"), text = Data("hello".utf8), way = SecKeyAlgorithm.ecdsaSignatureMessageX962SHA256
    let mine = try await kept.key.publicKey.exportBytes(), theirs = try await again.key.publicKey.exportBytes()
    same(mine, theirs, "the same key"); same(mine.count, 65, "a P-256 point")
    do { _ = try await again.key.sign(text, algorithm: way); check(false, "signing needs Face ID") } catch { check(error is LAError, "signing needs Face ID") }
    try await again.authorize(localizedReason: "test")
    check(again.key.canSign(using: way) && again.key.publicKey.canVerify(using: way), "can sign")
    let signature = try await again.key.sign(text, algorithm: way)
    try await kept.key.publicKey.verify(text, signature: signature, algorithm: way)
    do { try await kept.key.publicKey.verify(Data("other".utf8), signature: signature, algorithm: way); check(false, "another text") } catch { check(true, "") }
    let closed = SecKeyAlgorithm.eciesEncryptionCofactorX963SHA256AESGCM
    if again.key.canDecrypt(using: closed) { let box = try await again.key.publicKey.encrypt(text, algorithm: closed); same(try await again.key.decrypt(box, algorithm: closed), text, "decrypted") }
    let other = try await store.saveRight(LARight(), identifier: "b"); try await other.authorize(localizedReason: "test")
    let one = try await other.key.exchangeKeys(publicKey: mine, algorithm: .ecdhKeyExchangeStandard, parameters: [:]), two = try await again.key.exchangeKeys(publicKey: try await other.key.publicKey.exportBytes(), algorithm: .ecdhKeyExchangeStandard, parameters: [:])
    same(one, two, "both reach the same key")
    try await store.removeRight(again)
    do { _ = try await store.right(forIdentifier: "a"); check(false, "removed") } catch { check(true, "") }
    _ = try await store.right(forIdentifier: "b"); try await store.removeRight(forIdentifier: "b"); try await store.removeAllRights()
    finish("rights of LocalAuthentication")
  }
}
