// What Objective-C code reads of Sign in with Apple, where Swift has structures and names of its own.
import UIKit

extension ASAuthorizationOpenIDRequest {
  @objc(requestedScopes) public var _requestedScopes: [String]? { get { requestedScopes?.map(\.rawValue) } set { requestedScopes = newValue?.map { .init(rawValue: $0) } } }
  @objc(requestedOperation) public var _requestedOperation: String { get { requestedOperation.rawValue } set { requestedOperation = .init(rawValue: newValue) } }
  @objc(state) public var _state: String? { get { state } set { state = newValue } }
  @objc(nonce) public var _nonce: String? { get { nonce } set { nonce = newValue } }
}
extension ASAuthorizationAppleIDCredential {
  @objc(user) public var _user: String { user }
  @objc(state) public var _state: String? { state }
  @objc(authorizedScopes) public var _authorizedScopes: [String] { authorizedScopes.map(\.rawValue) }
  @objc(authorizationCode) public var _authorizationCode: Data? { authorizationCode }
  @objc(identityToken) public var _identityToken: Data? { identityToken }
  @objc(email) public var _email: String? { email }
  @objc(fullName) public var _fullName: NSPersonNameComponents? { fullName.map { $0 as NSPersonNameComponents } }
  @objc(realUserStatus) public var _realUserStatus: Int { realUserStatus.rawValue }
}
extension ASAuthorizationAppleIDProvider {
  @objc(getCredentialStateForUserID:completion:) public func _state(_ user: String, completion: @escaping @Sendable (Int, (any Error)?) -> Void) { getCredentialState(forUserID: user) { completion($0.rawValue, $1) } }
}
