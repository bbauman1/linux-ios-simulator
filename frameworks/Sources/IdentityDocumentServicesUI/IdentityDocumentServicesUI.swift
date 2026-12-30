// The names of Apple's IdentityDocumentServicesUI, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("IdentityDocumentServicesUI: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol IdentityDocumentProvider {
  associatedtype Body
  var body: Self.Body { get }
  func performRegistrationUpdates() async
}
extension IdentityDocumentProvider {
  public func performRegistrationUpdates() async {  }
}
public protocol IdentityDocumentRequestScene {
}
public struct ISO18013MobileDocumentRequestScene: @unchecked Sendable {
  init() {}
}
public struct ISO18013MobileDocumentRequestContext: @unchecked Sendable {
  public var requestingWebsiteOrigin: URL? = nil
  init() {}
  public func cancel() {  }
}
public struct IdentityDocumentRequestSceneBuilder: @unchecked Sendable {
  init() {}
}
public struct ISO18013MobileDocumentRawRequestScene: @unchecked Sendable {
  init() {}
}
public struct ISO18013MobileDocumentRawRequestContext: @unchecked Sendable {
  public var requestData: Data = Data()
  public var requestingWebsiteOrigin: URL? = nil
  init() {}
  public func cancel() {  }
}
public struct OpenID4VPRawRequestScene: @unchecked Sendable {
  init() {}
}
public struct OpenID4VPRawRequestContext: @unchecked Sendable {
  public var requestData: Data = Data()
  public var requestingWebsiteOrigin: URL? = nil
  init() {}
  public func sendResponse(_ a: OpenID4VPRawRequestContext.Response) {  }
  public func cancel() {  }
}
extension OpenID4VPRawRequestContext { public struct Response: @unchecked Sendable {
  public var responseData: Data = Data()
  public init(responseData: Data) { self.responseData = responseData }
  init() {}
} }
open class IdentityDocumentWebPresentmentController: NSObject, @unchecked Sendable {
  open weak var delegate: (any IdentityDocumentWebPresentmentControllerDelegate)? = nil
  open var presentationContextProvider: (any IdentityDocumentPresentmentControllerPresentationContextProviding)? = nil
}
public protocol IdentityDocumentWebPresentmentControllerDelegate: NSObjectProtocol {
}
extension IdentityDocumentWebPresentmentControllerDelegate {
}
public protocol IdentityDocumentPresentmentControllerPresentationContextProviding {
  func presentationAnchorForPresentmentController(_ a: any IdentityDocumentPresentmentControlling) -> IdentityDocumentPresentationAnchor?
}
extension IdentityDocumentPresentmentControllerPresentationContextProviding {
  public func presentationAnchorForPresentmentController(_ a: any IdentityDocumentPresentmentControlling) -> IdentityDocumentPresentationAnchor? { nil }
}
public typealias IdentityDocumentPresentationAnchor = UIWindow
public protocol IdentityDocumentPresentmentControlling {
}
