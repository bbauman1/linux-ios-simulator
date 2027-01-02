// The names of Apple's ExtensionFoundation, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("ExtensionFoundation: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol AppExtension {
  var configuration: Self.Configuration { get }
  associatedtype Configuration
  static func main() throws
  var extensionPoint: AppExtensionPoint { get }
}
extension AppExtension {
  public static func main() throws { throw _unavailable() }
}
public protocol AppExtensionConfiguration {
}
public struct ConnectionHandler: @unchecked Sendable {
  init() {}
}
public struct AppExtensionProcess: @unchecked Sendable {
  public init(configuration: AppExtensionProcess.Configuration) throws {  }
  init() {}
  public func invalidate() {  }
}
extension AppExtensionProcess { public struct Configuration: @unchecked Sendable {
  private var _onInterruption: (() -> Void)?; public var onInterruption: () -> Void { get { _onInterruption ?? _missing() } set { _onInterruption = newValue } }
  private var _appExtensionIdentity: AppExtensionIdentity?; public var appExtensionIdentity: AppExtensionIdentity { get { _appExtensionIdentity ?? AppExtensionIdentity() } set { _appExtensionIdentity = newValue } }
  public init(appExtensionIdentity: AppExtensionIdentity, onInterruption: @escaping () -> Void) { self.appExtensionIdentity = appExtensionIdentity; self.onInterruption = onInterruption }
  init() {}
} }
public struct AppExtensionIdentity: Hashable, @unchecked Sendable {
  public var bundleIdentifier: String = ""
  public var extensionPointIdentifier: String = ""
  public var localizedName: String = ""
  public static var availabilityUpdates: AsyncStream<AppExtensionIdentity.Availability> { _missing() }
  init() {}
  public static func matching(appExtensionPointIDs: String...) throws -> AppExtensionIdentity.Identities { throw _unavailable() }
}
extension AppExtensionIdentity { public struct Availability: @unchecked Sendable {
  public var totalCount: Int = 0
  public var disabledCount: Int = 0
  public var enabledCount: Int = 0
  public var unapprovedCount: Int = 0
  public init() {  }
} }
extension AppExtensionIdentity { public struct Identities: AsyncSequence, @unchecked Sendable {
  public typealias Element = [AppExtensionIdentity]
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> [AppExtensionIdentity]? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
public struct AppExtensionPoint: @unchecked Sendable {
  public init(identifier: StaticString) throws {  }
  init() {}
}
extension AppExtensionPoint { @resultBuilder public struct Definition: @unchecked Sendable {
  init() {}
  public static func buildBlock<each T>(_ a: AppExtensionPoint.Name, _ b: repeat each T) -> AppExtensionPoint { AppExtensionPoint() }
} }
extension AppExtensionPoint { public struct Name: @unchecked Sendable {
  public init(_ a: StaticString) {  }
  init() {}
} }
extension AppExtensionPoint { public struct UserInterface: @unchecked Sendable {
  public var value: Bool = false
  public init(_ a: Bool) {  }
  init() {}
} }
extension AppExtensionPoint { public struct EnhancedSecurity: @unchecked Sendable {
  public init(_ a: Bool) {  }
  init() {}
} }
extension AppExtensionPoint { public struct Scope: @unchecked Sendable {
  public init(restriction: AppExtensionPoint.Scope.Restriction) {  }
  init() {}
} }
extension AppExtensionPoint.Scope { public enum Restriction: Sendable {
  case none
  case application
} }
extension AppExtensionPoint { public protocol Attribute {
} }
extension AppExtensionPoint { @resultBuilder public struct Bind: @unchecked Sendable {
  init() {}
  public static func buildBlock(_ a: AppExtensionPoint.Identifier) -> AppExtensionPoint { AppExtensionPoint() }
  public static func buildBlock(_ a: AppExtensionPoint.Identifier, _ b: AppExtensionPoint.Capabilities) -> AppExtensionPoint { AppExtensionPoint() }
} }
extension AppExtensionPoint { public struct Identifier: @unchecked Sendable {
  public init(_ a: StaticString) {  }
  public init(host: StaticString, name: StaticString) {  }
  init() {}
} }
extension AppExtensionPoint { open class Monitor: NSObject, @unchecked Sendable {
  open var identities: [AppExtensionIdentity] = []
  private var _state: AppExtensionPoint.Monitor.State?; open var state: AppExtensionPoint.Monitor.State { get { if let it = _state { return it }; let it: AppExtensionPoint.Monitor.State = AppExtensionPoint.Monitor.State(); _state = it; return it } set { _state = newValue } }
  public convenience init(appExtensionPoint: AppExtensionPoint) async throws { self.init() }
  open func addAppExtensionPoint(_ a: AppExtensionPoint) async throws { throw _unavailable() }
  open func removeAppExtensionPoint(_ a: AppExtensionPoint) async throws { throw _unavailable() }
} }
extension AppExtensionPoint.Monitor { public struct State: @unchecked Sendable {
  public var identities: [AppExtensionIdentity] = []
  public var disabledCount: Int = 0
  public var unapprovedCount: Int = 0
  init() {}
} }
extension AppExtensionPoint { public enum Error: Swift.Error, Sendable {
  case hostMustBeApplicationOrAppExtension
  case hostMustDefineAppExtensionPoint(String)
  case hostMustHaveBundleIdentifier
  case invalidAppExtensionPoint
  case unspecifiedAppExtensionPointName
} }
extension AppExtensionPoint { public protocol Capability {
} }
extension AppExtensionPoint { public struct Capabilities: @unchecked Sendable {
  public init(_ a: @escaping () -> AppExtensionPoint.Capabilities) {  }
  init() {}
} }
extension AppExtensionPoint.Capabilities { @resultBuilder public struct Builder: @unchecked Sendable {
  init() {}
  public static func buildBlock<each T>(_ a: repeat each T) -> AppExtensionPoint.Capabilities { AppExtensionPoint.Capabilities() }
  public static func buildLimitedAvailability(_ a: AppExtensionPoint.Capabilities) -> AppExtensionPoint.Capabilities { AppExtensionPoint.Capabilities() }
} }
public protocol ExtensionPointDefining {
}
