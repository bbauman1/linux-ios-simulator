// The names of Apple's AccessoryTransportExtension, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("AccessoryTransportExtension: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol AccessoryTransportAppExtension {
  func accept(sessionRequest: AccessoryTransportSession.Request) -> AccessoryTransportSession.Request.Decision
}
extension AccessoryTransportAppExtension {
  public func accept(sessionRequest: AccessoryTransportSession.Request) -> AccessoryTransportSession.Request.Decision { AccessoryTransportSession.Request.Decision() }
}
extension AccessoryTransportSession.Request { public struct Decision: @unchecked Sendable {
  init() {}
} }
extension AccessoryTransportSession { public protocol EventHandler {
  func dataEventHandler(event: AccessoryTransportSession.DataEvent)
  func messageReceived(_ a: TransportMessage, completion: @escaping (AccessoryMessage.Result) -> Void)
  func invalidationHandler(error: AccessoryTransportSession.Error?)
  func sessionInvalidated(error: AccessoryTransportSession.Error?)
} }
extension AccessoryTransportSession.EventHandler {
  public func dataEventHandler(event: AccessoryTransportSession.DataEvent) {  }
  public func messageReceived(_ a: TransportMessage, completion: @escaping (AccessoryMessage.Result) -> Void) { completion(.success) }
  public func invalidationHandler(error: AccessoryTransportSession.Error?) {  }
  public func sessionInvalidated(error: AccessoryTransportSession.Error?) {  }
}
extension AccessoryTransportSession { public enum DataEvent: Sendable {
} }
open class AccessoryTransportSession: NSObject, @unchecked Sendable {
  open var transport: AccessoryTransport? = nil
  open var transportStateRestoreIdentifier: String? = nil
  open var pushToken: Data? = nil
  open func cancel(error: AccessoryTransportSession.Error? = nil) {  }
  open func sendMessageToDataProvider(_ a: TransportMessage) throws(AccessoryTransportSession.Error) {  }
}
extension AccessoryTransportSession { open class Request: NSObject, @unchecked Sendable {
  private var _session: AccessoryTransportSession?; open var session: AccessoryTransportSession { get { if let it = _session { return it }; let it: AccessoryTransportSession = AccessoryTransportSession(); _session = it; return it } set { _session = newValue } }
  @discardableResult open func accept<Handler>(_ a: @escaping () -> Handler) -> AccessoryTransportSession.Request.Decision { AccessoryTransportSession.Request.Decision() }
  open func reject(error: AccessoryTransportSession.Error? = nil) -> AccessoryTransportSession.Request.Decision { AccessoryTransportSession.Request.Decision() }
} }
extension AccessoryTransportSession { public enum Error: Swift.Error, Sendable {
  case invalidated
  case unsupported
  case unavailable
  case unknown
} }
public protocol AccessoryTransportExtensionConfiguration {
}
public protocol AccessoryDataProvider {
}
public protocol AccessoryDataProviderConfiguration {
}
public protocol AccessoryTransportSecurity {
  func accept(sessionRequest: AccessorySecuritySession.Request) -> AccessorySecuritySession.Request.Decision
}
extension AccessoryTransportSecurity {
  public func accept(sessionRequest: AccessorySecuritySession.Request) -> AccessorySecuritySession.Request.Decision { AccessorySecuritySession.Request.Decision() }
}
public protocol AccessoryTransportSecurityConfiguration {
}
public struct AccessoryMessage: @unchecked Sendable {
  public var payloads: [AccessoryMessage.Payload] = []
  public init(_ a: @escaping () -> AccessoryMessage) {  }
  init() {}
}
extension AccessoryMessage { public struct Builder: @unchecked Sendable {
  init() {}
  public static func buildBlock(_ a: AccessoryMessage...) -> AccessoryMessage { AccessoryMessage() }
  public static func buildEither(first: AccessoryMessage) -> AccessoryMessage { AccessoryMessage() }
  public static func buildEither(second: AccessoryMessage) -> AccessoryMessage { AccessoryMessage() }
  public static func buildExpression(_ a: AccessoryMessage.Payload) -> AccessoryMessage { AccessoryMessage() }
  public static func buildOptional(_ a: AccessoryMessage?) -> AccessoryMessage { AccessoryMessage() }
} }
extension AccessoryMessage { public struct Payload: @unchecked Sendable {
  public var data: Data = Data()
  public var transport: AccessoryTransport = .bluetooth
  public init(transport: AccessoryTransport, data: Data) { self.transport = transport; self.data = data }
  init() {}
} }
extension AccessoryMessage { public enum Error: Swift.Error, Sendable {
  case transportFailed
  case transportUnavailable
} }
extension AccessoryMessage { public enum Result: Sendable {
  case success
  case failure(AccessoryMessage.Error)
} }
open class AccessorySecuritySession: NSObject, @unchecked Sendable {
  open func sendSecurityMessage(_ a: SecurityMessage) throws(AccessorySecuritySession.Error) {  }
  open func cancel(error: AccessorySecuritySession.Error? = nil) {  }
}
extension AccessorySecuritySession { open class Request: NSObject, @unchecked Sendable {
  private var _session: AccessorySecuritySession?; open var session: AccessorySecuritySession { get { if let it = _session { return it }; let it: AccessorySecuritySession = AccessorySecuritySession(); _session = it; return it } set { _session = newValue } }
  @discardableResult open func accept<Handler>(_ a: @escaping () -> Handler) -> AccessorySecuritySession.Request.Decision { AccessorySecuritySession.Request.Decision() }
  open func reject(error: AccessorySecuritySession.Error? = nil) -> AccessorySecuritySession.Request.Decision { AccessorySecuritySession.Request.Decision() }
} }
extension AccessorySecuritySession.Request { public struct Decision: @unchecked Sendable {
  init() {}
} }
extension AccessorySecuritySession { public protocol EventHandler {
  func messageReceived(_ a: SecurityMessage, completion: @escaping (AccessoryMessage.Result) -> Void)
  func sessionInvalidated(error: AccessorySecuritySession.Error?)
} }
extension AccessorySecuritySession.EventHandler {
  public func messageReceived(_ a: SecurityMessage, completion: @escaping (AccessoryMessage.Result) -> Void) { completion(.success) }
  public func sessionInvalidated(error: AccessorySecuritySession.Error?) {  }
}
extension AccessorySecuritySession { public enum Error: Swift.Error, Sendable {
  case invalidated
  case unknown
  case unsupported
} }
public struct TransportMessage: @unchecked Sendable {
  public var data: Data = Data()
  public var sessionID: UUID = UUID()
  public init(sessionID: UUID, data: Data) { self.sessionID = sessionID; self.data = data }
  init() {}
}
public struct SecurityMessage: @unchecked Sendable {
  public var key: Data = Data()
  public var keyType: SecurityMessage.KeyType = .encapsulatedKey
  public var cipherSuite: SecurityMessage.CipherSuite = .p256
  public var version: SecurityMessage.CipherSuite.Version = .version1
  public var supportedTransports: [AccessoryTransport] = []
  public var identifier: String? = nil
  public init(keyType: SecurityMessage.KeyType, cipherSuite: SecurityMessage.CipherSuite, version: SecurityMessage.CipherSuite.Version, key: Data, supportedTransports: [AccessoryTransport], identifier: String? = nil) { self.keyType = keyType; self.cipherSuite = cipherSuite; self.version = version; self.key = key; self.supportedTransports = supportedTransports; self.identifier = identifier }
  init() {}
}
extension SecurityMessage { public enum KeyType: String, Sendable {
  case encapsulatedKey
  case publicKey
} }
extension SecurityMessage { public enum CipherSuite: Sendable {
  case p256
  case xWing
} }
extension SecurityMessage.CipherSuite { public enum Version: Sendable {
  case version1
} }
public enum AccessoryTransport: Sendable {
  case bluetooth
  case internet
  case localNetwork
}
public protocol AccessoryFeature {
  static var featureID: String { get }
}
extension AccessoryFeature {
  public static var featureID: String { "" }
}
public protocol AccessoryFeatureSession {
  var sessionID: UUID { get }
  func send(message: AccessoryMessage) async throws
}
extension AccessoryFeatureSession {
  public var sessionID: UUID { UUID() }
  public func send(message: AccessoryMessage) async throws { throw _unavailable() }
}
public protocol AccessoryFeatureSessionHandler {
  func sessionStarted(_ a: Self.Session)
  func sessionInvalidated(error: (any Error)?)
  func dataReceived(_ a: Data) async throws
  associatedtype Session
}
extension AccessoryFeatureSessionHandler {
  public func sessionStarted(_ a: Self.Session) {  }
  public func sessionInvalidated(error: (any Error)?) {  }
  public func dataReceived(_ a: Data) async throws { throw _unavailable() }
}
public protocol AccessoryFeatureRuntimeSession {
  func activate() async throws
  func invalidate()
  func send(data: Data) async throws
}
extension AccessoryFeatureRuntimeSession {
  public func activate() async throws { throw _unavailable() }
  public func invalidate() {  }
  public func send(data: Data) async throws { throw _unavailable() }
}
public protocol AccessoryFeatureRuntimeSessionHandler {
  func sessionStarted(_ a: Self.Session)
  func sessionInvalidated(error: (any Error)?)
  func dataReceived(_ a: Data) async throws
  associatedtype Session
}
extension AccessoryFeatureRuntimeSessionHandler {
  public func sessionStarted(_ a: Self.Session) {  }
  public func sessionInvalidated(error: (any Error)?) {  }
  public func dataReceived(_ a: Data) async throws { throw _unavailable() }
}
public enum AccessoryFeatureAuthorizationStatus: Sendable {
  case unknown
  case unauthorized
  case authorized
}
public struct AccessoryWorker: @unchecked Sendable {
  init() {}
}
extension AccessoryWorker { open class Session: NSObject, @unchecked Sendable {
  open func send(data: Data) async throws { throw _unavailable() }
  open func send(message: AccessoryMessage) async throws { throw _unavailable() }
} }
extension AccessoryWorker { open class FeatureSession: NSObject, @unchecked Sendable {
} }
public struct AccessoryGPUWorker: @unchecked Sendable {
  init() {}
}
extension AccessoryGPUWorker { open class Session: NSObject, @unchecked Sendable {
  open func send(data: Data) async throws { throw _unavailable() }
  open func send(message: AccessoryMessage) async throws { throw _unavailable() }
} }
extension AccessoryGPUWorker { open class FeatureSession: NSObject, @unchecked Sendable {
} }
