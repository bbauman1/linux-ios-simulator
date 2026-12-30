// The names of Apple's XPC, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("XPC: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class XPCListener: NSObject, @unchecked Sendable {
  private var _endpoint: XPCEndpoint?; open var endpoint: XPCEndpoint { get { if let it = _endpoint { return it }; let it: XPCEndpoint = XPCEndpoint(); _endpoint = it; return it } set { _endpoint = newValue } }
  public convenience init(service: String, targetQueue: DispatchQueue? = nil, options: XPCListener.InitializationOptions, incomingSessionHandler: @escaping (XPCListener.IncomingSessionRequest) -> XPCListener.IncomingSessionRequest.Decision) throws { self.init() }
  public convenience init(service: String, targetQueue: DispatchQueue? = nil, options: XPCListener.InitializationOptions, requirement: XPCPeerRequirement, incomingSessionHandler: @escaping (XPCListener.IncomingSessionRequest) -> XPCListener.IncomingSessionRequest.Decision) throws { self.init() }
  public convenience init(targetQueue: DispatchQueue? = nil, options: XPCListener.InitializationOptions, incomingSessionHandler: @escaping (XPCListener.IncomingSessionRequest) -> XPCListener.IncomingSessionRequest.Decision) { self.init() }
  open func activate() throws { throw _unavailable() }
  open func cancel() {  }
}
extension XPCListener { public struct InitializationOptions: @unchecked Sendable {
  private var _which = ""
  public static var inactive: XPCListener.InitializationOptions { var it = InitializationOptions(); it._which = "inactive"; return it }
  public static var none: XPCListener.InitializationOptions { var it = InitializationOptions(); it._which = "none"; return it }
  init() {}
} }
extension XPCListener { open class IncomingSessionRequest: NSObject, @unchecked Sendable {
  @discardableResult open func accept<Handler>(_ a: @escaping (XPCSession) -> Handler) -> XPCListener.IncomingSessionRequest.Decision { XPCListener.IncomingSessionRequest.Decision() }
  @discardableResult open func accept<Message>(incomingMessageHandler: @escaping (Message) -> (any Encodable)?, cancellationHandler: ((XPCRichError) -> Void)? = nil) -> XPCListener.IncomingSessionRequest.Decision { XPCListener.IncomingSessionRequest.Decision() }
  @discardableResult open func accept(incomingMessageHandler: @escaping (XPCReceivedMessage) -> (any Encodable)?, cancellationHandler: ((XPCRichError) -> Void)? = nil) -> XPCListener.IncomingSessionRequest.Decision { XPCListener.IncomingSessionRequest.Decision() }
  @discardableResult open func accept(incomingMessageHandler: @escaping (XPCDictionary) -> XPCDictionary?, cancellationHandler: ((XPCRichError) -> Void)? = nil) -> XPCListener.IncomingSessionRequest.Decision { XPCListener.IncomingSessionRequest.Decision() }
  @discardableResult open func accept<Message>(incomingMessageHandler: @escaping (Message) -> (any Encodable)?, cancellationHandler: ((XPCRichError) -> Void)? = nil) -> (XPCListener.IncomingSessionRequest.Decision, XPCSession) { _missing("accept") }
  @discardableResult open func accept(incomingMessageHandler: @escaping (XPCReceivedMessage) -> (any Encodable)?, cancellationHandler: ((XPCRichError) -> Void)? = nil) -> (XPCListener.IncomingSessionRequest.Decision, XPCSession) { _missing("accept") }
  @discardableResult open func accept(incomingMessageHandler: @escaping (XPCDictionary) -> XPCDictionary?, cancellationHandler: ((XPCRichError) -> Void)? = nil) -> (XPCListener.IncomingSessionRequest.Decision, XPCSession) { _missing("accept") }
  open func reject(reason: String) -> XPCListener.IncomingSessionRequest.Decision { XPCListener.IncomingSessionRequest.Decision() }
} }
extension XPCListener.IncomingSessionRequest { public struct Decision: @unchecked Sendable {
  init() {}
} }
public protocol XPCPeerHandler {
  func handleIncomingRequest(_ a: Self.Input) -> Self.Output?
  associatedtype Input
  associatedtype Output
  func handleCancellation(error: XPCRichError)
}
extension XPCPeerHandler {
  public func handleIncomingRequest(_ a: Self.Input) -> Self.Output? { nil }
  public func handleCancellation(error: XPCRichError) {  }
}
open class XPCSession: NSObject, @unchecked Sendable {
  public convenience init<Message>(xpcService: String, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, incomingMessageHandler: ((Message) -> (any Encodable)?)? = nil, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init(xpcService: String, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, incomingMessageHandler: ((XPCReceivedMessage) -> (any Encodable)?)? = nil, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init(xpcService: String, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, incomingMessageHandler: ((XPCDictionary) -> XPCDictionary?)? = nil, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init(xpcService: String, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init<Message>(machService: String, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, incomingMessageHandler: ((Message) -> (any Encodable)?)? = nil, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init(machService: String, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, incomingMessageHandler: ((XPCReceivedMessage) -> (any Encodable)?)? = nil, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init(machService: String, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, incomingMessageHandler: ((XPCDictionary) -> XPCDictionary?)? = nil, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init(machService: String, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init(endpoint: XPCEndpoint, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init(endpoint: XPCEndpoint, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, incomingMessageHandler: ((XPCDictionary) -> XPCDictionary?)? = nil, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init(endpoint: XPCEndpoint, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, incomingMessageHandler: ((XPCReceivedMessage) -> (any Encodable)?)? = nil, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init<Message>(endpoint: XPCEndpoint, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, incomingMessageHandler: ((Message) -> (any Encodable)?)? = nil, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init(machService: String, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, requirement: XPCPeerRequirement, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init(machService: String, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, requirement: XPCPeerRequirement, incomingMessageHandler: ((XPCDictionary) -> XPCDictionary?)? = nil, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init<Message>(machService: String, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, requirement: XPCPeerRequirement, incomingMessageHandler: ((Message) -> (any Encodable)?)? = nil, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init(machService: String, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, requirement: XPCPeerRequirement, incomingMessageHandler: ((XPCReceivedMessage) -> (any Encodable)?)? = nil, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init(xpcService: String, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, requirement: XPCPeerRequirement, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init(xpcService: String, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, requirement: XPCPeerRequirement, incomingMessageHandler: ((XPCDictionary) -> XPCDictionary?)? = nil, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init(xpcService: String, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, requirement: XPCPeerRequirement, incomingMessageHandler: ((XPCReceivedMessage) -> (any Encodable)?)? = nil, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  public convenience init<Message>(xpcService: String, targetQueue: DispatchQueue? = nil, options: XPCSession.InitializationOptions, requirement: XPCPeerRequirement, incomingMessageHandler: ((Message) -> (any Encodable)?)? = nil, cancellationHandler: ((XPCRichError) -> Void)? = nil) throws { self.init() }
  open func setTargetQueue(_ a: DispatchQueue) {  }
  open func activate() throws { throw _unavailable() }
  open func setIncomingMessageHandler<Message>(_ a: @escaping (Message) -> (any Encodable)?) {  }
  open func setIncomingMessageHandler(_ a: @escaping (XPCReceivedMessage) -> (any Encodable)?) {  }
  open func setIncomingMessageHandler(_ a: @escaping (XPCDictionary) -> XPCDictionary?) {  }
  open func cancel(reason: String) {  }
  open func setCancellationHandler(_ a: @escaping (XPCRichError) -> Void) {  }
  open func send<Message>(_ a: Message) throws { throw _unavailable() }
  open func send<Message>(_ a: Message, replyHandler: @escaping (Result<XPCReceivedMessage, XPCRichError>) -> Void) throws { throw _unavailable() }
  open func send<Message, Reply>(_ a: Message, replyHandler: @escaping (Result<Reply, any Error>) -> Void) throws { throw _unavailable() }
  open func send(message: XPCDictionary) throws { throw _unavailable() }
  open func send(message: XPCDictionary, replyHandler: @escaping (Result<XPCDictionary, XPCRichError>) -> Void) {  }
  open func sendSync<Message>(_ a: Message) throws -> XPCReceivedMessage { throw _unavailable() }
  open func sendSync<Message, Reply>(_ a: Message) throws -> Reply { throw _unavailable() }
  open func sendSync(message: XPCDictionary) throws -> XPCDictionary { throw _unavailable() }
  open func setPeerRequirement(_ a: XPCPeerRequirement) {  }
}
extension XPCSession { public struct InitializationOptions: @unchecked Sendable {
  private var _which = ""
  public static var inactive: XPCSession.InitializationOptions { var it = InitializationOptions(); it._which = "inactive"; return it }
  public static var privileged: XPCSession.InitializationOptions { var it = InitializationOptions(); it._which = "privileged"; return it }
  public static var none: XPCSession.InitializationOptions { var it = InitializationOptions(); it._which = "none"; return it }
  init() {}
} }
public struct XPCReceivedMessage: @unchecked Sendable {
  public var isSync: Bool = false
  public var expectsReply: Bool = false
  init() {}
  public func decode<T>(as a: T.Type) throws -> T { throw _unavailable() }
  public func reply<Message>(_ a: Message) {  }
  @discardableResult public func handoffReply(to: DispatchQueue, _ b: @escaping () -> Void) -> (any Encodable)? { b(); return nil }
  public func senderSatisfies(_ a: XPCPeerRequirement) -> Bool { false }
}
// typealias xpc_listener_t
// typealias xpc_listener_incoming_session_handler_t
// typealias xpc_session_t
public struct xpc_session_create_flags_t: @unchecked Sendable {
  init() {}
}
// typealias xpc_session_incoming_message_handler_t
// typealias xpc_session_cancel_handler_t
// typealias xpc_rich_error_t
// typealias xpc_session_reply_handler_t
// typealias xpc_activity_t
// typealias xpc_activity_handler_t
// typealias xpc_activity_state_t
// typealias xpc_object_t
// typealias xpc_type_t
public protocol OS_xpc_object {
}
open class OS_xpc_listener: NSObject, @unchecked Sendable {
}
public struct XPCArray: @unchecked Sendable {
  public var isEmpty: Bool = false
  public var count: Int = 0
  public init() {  }
  public func copy(into: XPCArray) {  }
}
// typealias xpc_array_applier_t
public struct XPCDictionary: @unchecked Sendable {
  public var isEmpty: Bool = false
  public var count: Int = 0
  public var keys: [String] = []
  public init() {  }
  public init(dictionaryLiteral: (String, XPCLiteralValue)...) {  }
  public func copy(into: XPCDictionary) {  }
  public func reply(_ a: XPCDictionary) {  }
}
// typealias xpc_dictionary_applier_t
public struct XPCRichError: Swift.Error, @unchecked Sendable {
  public var canRetry: Bool = false
  init() {}
}
// typealias xpc_connection_t
// typealias xpc_handler_t
// typealias xpc_connection_handler_t
// typealias xpc_finalizer_t
// typealias xpc_endpoint_t
open class OS_xpc_session: NSObject, @unchecked Sendable {
}
public struct XPCEndpoint: @unchecked Sendable {
  init() {}
}
public struct XPCLiteralValue: @unchecked Sendable {
  public init<T>(_ a: T) {  }
  public init(_ a: String) {  }
  public init(_ a: Bool) {  }
  public init(_ a: XPCDictionary) {  }
  init() {}
}
public struct XPCPeerRequirement: @unchecked Sendable {
  public init(lightweightCodeRequirements: XPCDictionary) {  }
  init() {}
  public static func entitlement(_ a: String, matches: String) -> XPCPeerRequirement { XPCPeerRequirement() }
  public static func entitlement(_ a: String, matches: Int) -> XPCPeerRequirement { XPCPeerRequirement() }
  public static func entitlement(_ a: String, matches: Bool) -> XPCPeerRequirement { XPCPeerRequirement() }
  public static func hasEntitlement(_ a: String) -> XPCPeerRequirement { XPCPeerRequirement() }
  public static func isFromSameTeam(andMatchesSigningIdentifier: String? = nil) -> XPCPeerRequirement { XPCPeerRequirement() }
  public static func isPlatformCode(andMatchesSigningIdentifier: String? = nil) -> XPCPeerRequirement { XPCPeerRequirement() }
}
// typealias xpc_peer_requirement_t
public let XPC_ACTIVITY_STATE_CHECK_IN: Int = 0
public let XPC_ACTIVITY_STATE_CONTINUE: Int = 4
public let XPC_ACTIVITY_STATE_DEFER: Int = 3
public let XPC_ACTIVITY_STATE_DONE: Int = 5
public let XPC_ACTIVITY_STATE_RUN: Int = 2
public let XPC_ACTIVITY_STATE_WAIT: Int = 1
// let XPC_ACTIVITY_REPEATING: UnsafePointer<CChar>
// let XPC_ACTIVITY_DELAY: UnsafePointer<CChar>
// let XPC_ACTIVITY_GRACE_PERIOD: UnsafePointer<CChar>
// let XPC_ACTIVITY_INTERVAL: UnsafePointer<CChar>
public let XPC_ACTIVITY_INTERVAL_1_MIN: Int64 = 0
public let XPC_ACTIVITY_INTERVAL_5_MIN: Int64 = 0
public let XPC_ACTIVITY_INTERVAL_15_MIN: Int64 = 0
public let XPC_ACTIVITY_INTERVAL_30_MIN: Int64 = 0
public let XPC_ACTIVITY_INTERVAL_1_HOUR: Int64 = 0
public let XPC_ACTIVITY_INTERVAL_4_HOURS: Int64 = 0
public let XPC_ACTIVITY_INTERVAL_8_HOURS: Int64 = 0
public let XPC_ACTIVITY_INTERVAL_1_DAY: Int64 = 0
public let XPC_ACTIVITY_INTERVAL_7_DAYS: Int64 = 0
// let XPC_ACTIVITY_PRIORITY: UnsafePointer<CChar>
// let XPC_ACTIVITY_PRIORITY_MAINTENANCE: UnsafePointer<CChar>
// let XPC_ACTIVITY_PRIORITY_UTILITY: UnsafePointer<CChar>
// let XPC_ACTIVITY_ALLOW_BATTERY: UnsafePointer<CChar>
// let XPC_ACTIVITY_REQUIRE_SCREEN_SLEEP: UnsafePointer<CChar>
// let XPC_ACTIVITY_PREVENT_DEVICE_SLEEP: UnsafePointer<CChar>
// let XPC_ACTIVITY_REQUIRE_BATTERY_LEVEL: UnsafePointer<CChar>
// let XPC_ACTIVITY_REQUIRE_HDD_SPINNING: UnsafePointer<CChar>
// let XPC_EVENT_KEY_NAME: UnsafePointer<CChar>
// let XPC_ARRAY_APPEND: size_t
// let XPC_ERROR_KEY_DESCRIPTION: UnsafePointer<CChar>
public let XPC_API_VERSION: Int32 = 20200610
public let IPHONE_SIMULATOR_HOST_MIN_VERSION_REQUIRED: Int32 = 999999
public let XPC_CONNECTION_MACH_SERVICE_LISTENER: Int32 = 1
public let XPC_CONNECTION_MACH_SERVICE_PRIVILEGED: Int32 = 2
