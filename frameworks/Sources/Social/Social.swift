// The names of Apple's Social, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import FoundationNetworking
@_exported import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("Social: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class SLComposeServiceViewController: UIViewController {
  open var contentText: String! = nil
  open var placeholder: String! = nil
  open var textView: UITextView! = nil
  open var charactersRemaining: NSNumber! = nil
  open var autoCompletionViewController: UIViewController! = nil
  open func configurationItems() -> [Any]! { nil }
  open func reloadConfigurationItems() {  }
  open func pushConfigurationViewController(_ a: UIViewController!) {  }
  open func popConfigurationViewController() {  }
  open func presentationAnimationDidFinish() {  }
  open func didSelectCancel() {  }
  open func didSelectPost() {  }
  open func cancel() {  }
  open func isContentValid() -> Bool { false }
  open func validateContent() {  }
  open func loadPreviewView() -> UIView! { nil }
}
open class SLComposeSheetConfigurationItem: NSObject, @unchecked Sendable {
  open var tapHandler: SLComposeSheetConfigurationItemTapHandler! = nil
  open var title: String! = nil
  open var value: String! = nil
  open var valuePending: Bool = false
}
public typealias SLComposeSheetConfigurationItemTapHandler = () -> Void
open class SLComposeViewController: UIViewController {
  open var serviceType: String! = nil
  open var completionHandler: SLComposeViewControllerCompletionHandler! = nil
  public convenience init!(forServiceType: String!) { self.init() }
  public static func isAvailable(forServiceType: String!) -> Bool { false }
  open func setInitialText(_ a: String!) -> Bool { false }
  open func add(_ a: UIImage!) -> Bool { false }
  open func add(_ a: URL!) -> Bool { false }
  open func removeAllImages() -> Bool { false }
  open func removeAllURLs() -> Bool { false }
}
public typealias SLComposeViewControllerCompletionHandler = (SLComposeViewControllerResult) -> Void
public enum SLComposeViewControllerResult: Int, Sendable {
  case cancelled
  case done
}
open class SLRequest: NSObject, @unchecked Sendable {
  open var requestMethod: SLRequestMethod = .GET
  open var url: URL! = nil
  open var parameters: [AnyHashable : Any]! = nil
  public convenience init!(forServiceType: String!, requestMethod: SLRequestMethod, url: URL!, parameters: [AnyHashable : Any]!) { self.init(); self.requestMethod = requestMethod; self.url = url; self.parameters = parameters }
  public convenience init!(forServiceType: String!, requestMethod: SLRequestMethod, URL: URL!, parameters: [AnyHashable : Any]!) { self.init(); self.requestMethod = requestMethod; self.parameters = parameters }
  open func perform(handler: SLRequestHandler!) {  }
  open func preparedURLRequest() -> URLRequest! { nil }
  open func addMultipartData(_ a: Data!, withName: String!, type: String!, filename: String!) {  }
  open func addMultipartData(_ a: Data!, withName: String!, type: String!) {  }
}
public typealias SLRequestHandler = (Data?, HTTPURLResponse?, (any Error)?) -> Void
public enum SLRequestMethod: Int, Sendable {
  case GET
  case POST
  case DELETE
  case PUT
}
public let SLServiceTypeFacebook: String = "com.apple.social.facebook"
public let SLServiceTypeTwitter: String = "com.apple.social.twitter"
public let SLServiceTypeSinaWeibo: String = "com.apple.social.sinaweibo"
public let SLServiceTypeLinkedIn: String = "com.apple.social.linkedin"
public let SLServiceTypeTencentWeibo: String = "com.apple.social.tencentweibo"
