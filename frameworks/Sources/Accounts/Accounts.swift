@_exported import Foundation

public let ACErrorDomain = "com.apple.accounts"
public let ACAccountTypeIdentifierTwitter = "com.apple.twitter", ACAccountTypeIdentifierFacebook = "com.apple.facebook"
open class ACAccountType: NSObject {
  public let identifier: String!
  open var accountTypeDescription: String! { identifier }
  open var accessGranted: Bool { false }
  init(_ identifier: String) { self.identifier = identifier }
}
open class ACAccount: NSObject {
  open var accountType: ACAccountType!, accountDescription: String!, username: String!, identifier: NSString? = UUID().uuidString as NSString
  public init!(accountType type: ACAccountType!) { accountType = type }
}
open class ACAccountCredential: NSObject {
  open var oauthToken: String!, expirationDate: Date?
  public init!(oAuthToken token: String!, tokenSecret secret: String!) { oauthToken = token }
  public init!(oAuth2Token token: String!, refreshToken: String!, expiryDate: Date!) { oauthToken = token; expirationDate = expiryDate }
}
/// Since iOS 11 the system keeps no social accounts, so there are none.
open class ACAccountStore: NSObject {
  open var accounts: NSArray! { [] }
  open func accountType(withAccountTypeIdentifier identifier: String!) -> ACAccountType! { ACAccountType(identifier) }
  open func accounts(with type: ACAccountType!) -> [Any]! { [] }
  open func account(withIdentifier identifier: String!) -> ACAccount! { nil }
  @preconcurrency open func removeAccount(_ account: ACAccount!, withCompletionHandler completionHandler: (@Sendable (Bool, (any Error)?) -> Void)!) {
    DispatchQueue.global().async { completionHandler?(false, NSError(domain: ACErrorDomain, code: 6)) }
  }
  @preconcurrency open func requestAccessToAccounts(with type: ACAccountType!, options: [AnyHashable: Any]! = nil, completion: (@Sendable (Bool, (any Error)?) -> Void)!) {
    DispatchQueue.global().async { completion(false, NSError(domain: ACErrorDomain, code: 6)) }
  }
}
