// The names of Apple's MediaSetup, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("MediaSetup: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class MSSetupSession: NSObject, @unchecked Sendable {
  private var _account: MSServiceAccount?; open var account: MSServiceAccount { get { if let it = _account { return it }; let it: MSServiceAccount = MSServiceAccount(); _account = it; return it } set { _account = newValue } }
  open var presentationContext: (any MSAuthenticationPresentationContext)? = nil
  public convenience init(serviceAccount: MSServiceAccount) { self.init() }
  open func start() throws { throw _unavailable() }
}
public protocol MSAuthenticationPresentationContext {
  func presentationAnchor() -> MSPresentationAnchor?
}
extension MSAuthenticationPresentationContext {
  public func presentationAnchor() -> MSPresentationAnchor? { nil }
}
public typealias MSPresentationAnchor = UIWindow
open class MSServiceAccount: NSObject, @unchecked Sendable {
  open var serviceName: String = ""
  open var accountName: String = ""
  open var authorizationTokenURL: URL? = nil
  open var authorizationScope: String? = nil
  open var clientID: String? = nil
  open var clientSecret: String? = nil
  open var configurationURL: URL? = nil
  public convenience init(serviceName: String, accountName: String) { self.init(); self.serviceName = serviceName; self.accountName = accountName }
}
