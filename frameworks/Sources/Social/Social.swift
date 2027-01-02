// The names of Apple's Social, as its public documentation lists them. Compose.swift holds what works.
// The accounts of social networks left iOS long ago, there as here: no service is ever available.
@_exported import Foundation
import FoundationNetworking
@_exported import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("Social: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class SLComposeSheetConfigurationItem: NSObject, @unchecked Sendable {
  var changed: (@MainActor () -> Void)?
  private func tell() { if let changed { MainActor.assumeIsolated { changed() } } }
  open var title: String! { didSet { tell() } }
  open var value: String! { didSet { tell() } }
  open var valuePending = false { didSet { tell() } }
  open var tapHandler: SLComposeSheetConfigurationItemTapHandler!
}
public typealias SLComposeSheetConfigurationItemTapHandler = () -> Void
@preconcurrency @MainActor open class SLComposeViewController: UIViewController, @unchecked Sendable {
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
