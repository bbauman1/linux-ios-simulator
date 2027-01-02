// The names of Apple's ContactProvider, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import Contacts

func _missing<T>(_ what: String = #function) -> T { fatalError("ContactProvider: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol ContactProviderExtension {
  func configure(for a: any ContactProviderDomain)
  func invalidate() async throws
}
extension ContactProviderExtension {
  public func configure(for a: any ContactProviderDomain) {  }
  public func invalidate() async throws { throw _unavailable() }
}
open class ContactProviderManager: NSObject, @unchecked Sendable {
  private var _domain: (any ContactProviderDomain)?; open var domain: any ContactProviderDomain { get { _domain ?? _missing() } set { _domain = newValue } }
  open var isEnabled: Bool = false
  public convenience init(domainIdentifier: String) throws { self.init() }
  open func signalEnumerator(for a: ContactItem.Identifier) async throws { throw _unavailable() }
  open func invalidate() async throws { throw _unavailable() }
  open func enable() async throws { throw _unavailable() }
  open func reset() async throws { throw _unavailable() }
  open func disable() async throws { throw _unavailable() }
}
public protocol ContactProviderDomain {
  var displayName: String { get }
  var identifier: String { get }
  var userInfo: [String : Any] { get }
}
extension ContactProviderDomain {
  public var displayName: String { "" }
  public var identifier: String { "" }
  public var userInfo: [String : Any] { [:] }
}
public struct DefaultContactProviderDomain: @unchecked Sendable {
  public var displayName: String = ""
  public static var identifier: String { "" }
  public init() {  }
}
public enum ContactItem: Sendable {
  case contact(CNMutableContact, ContactItem.Identifier)
}
extension ContactItem { public struct Identifier: @unchecked Sendable {
  private var _which = ""
  public var value: String = ""
  public static var rootContainer: ContactItem.Identifier { var it = Identifier(); it._which = "rootContainer"; return it }
  public init(_ a: String) {  }
  init() {}
} }
public protocol ContactItemEnumerating {
  func enumerator(for a: ContactItem.Identifier) -> any ContactItemEnumerator
}
public protocol ContactItemEnumerator {
  func enumerateContent(in a: ContactItemPage, for b: any ContactItemContentObserver) async
  func enumerateChanges(startingAt: ContactItemSyncAnchor, for b: any ContactItemChangeObserver) async
  func invalidate() async
}
extension ContactItemEnumerator {
  public func enumerateContent(in a: ContactItemPage, for b: any ContactItemContentObserver) async {  }
  public func enumerateChanges(startingAt: ContactItemSyncAnchor, for b: any ContactItemChangeObserver) async {  }
  public func invalidate() async {  }
}
public struct ContactItemPage: @unchecked Sendable, Codable {
  private var _which = ""
  public var generationMarker: Data = Data()
  public var offset: Int = 0
  public static var initialPage: ContactItemPage { var it = ContactItemPage(); it._which = "initialPage"; return it }
  public init(generationMarker: Data, offset: Int) { self.generationMarker = generationMarker; self.offset = offset }
  init() {}
}
public protocol ContactItemContentObserver {
  func didEnumerate(_ a: [ContactItem])
  func didFinishEnumeratingContent(upTo: Data)
  func didFinishEnumeratingPage(upTo: ContactItemPage)
  func didFinishEnumeratingContentWithError(_ a: any Error)
  var suggestedPageSize: Int { get }
}
extension ContactItemContentObserver {
  public func didEnumerate(_ a: [ContactItem]) {  }
  public func didFinishEnumeratingContent(upTo: Data) {  }
  public func didFinishEnumeratingPage(upTo: ContactItemPage) {  }
  public func didFinishEnumeratingContentWithError(_ a: any Error) {  }
  public var suggestedPageSize: Int { 0 }
}
public struct ContactItemSyncAnchor: @unchecked Sendable, Codable {
  public var generationMarker: Data = Data()
  public var offset: Int = 0
  public init(generationMarker: Data, offset: Int) { self.generationMarker = generationMarker; self.offset = offset }
  init() {}
}
public protocol ContactItemChangeObserver {
  func didUpdate(_ a: [ContactItem])
  func didDelete(_ a: [ContactItem.Identifier])
  func didFinishEnumeratingChanges(upTo: ContactItemSyncAnchor, moreComing: Bool)
  func didFinishEnumeratingChangesWithError(_ a: any Error)
  var suggestedBatchSize: Int { get }
}
extension ContactItemChangeObserver {
  public func didUpdate(_ a: [ContactItem]) {  }
  public func didDelete(_ a: [ContactItem.Identifier]) {  }
  public func didFinishEnumeratingChanges(upTo: ContactItemSyncAnchor, moreComing: Bool) {  }
  public func didFinishEnumeratingChangesWithError(_ a: any Error) {  }
  public var suggestedBatchSize: Int { 0 }
}
public enum ContactProviderError: Swift.Error, Sendable, LocalizedError {
  case featureNotAvailable
  case deniedByUser
  case extensionNotFound
  case itemsLimitReached
  case cannotEnumerate
  case enumerationTimeout
  case pageExpired
  case changeAnchorExpired
  case extensionInvalidated
  case extensionInvalidateTimeout
  case domainNotRegistered
}
