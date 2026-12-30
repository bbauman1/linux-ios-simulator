// Names of Network that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("Network: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("Network: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension NWEndpoint.Port {
}
extension IPAddress {
  public var rawValue: Data { Data() }
  public var interface: NWInterface? { nil }
  public var isLinkLocal: Bool { false }
  public var isLoopback: Bool { false }
  public var isMulticast: Bool { false }
}
extension IPv4Address {
}
extension IPv6Address {
}
extension IPv6Address { public enum Scope: Sendable {
  case nodeLocal
  case linkLocal
  case siteLocal
  case organizationLocal
  case global
} }
extension NWParameters {
  public convenience init(quic: NWProtocolQUIC.Options) { self.init() }
  public convenience init(customIPProtocolNumber: UInt8) { self.init() }
  public static func quic(alpn: [String]) -> NWParameters { _idle(); return NWParameters() }
  public static func quicDatagram(alpn: [String]) -> NWParameters { _idle(); return NWParameters() }
  public func setPrivacyContext(_ a: NWParameters.PrivacyContext) { _idle() }
}
extension NWParameters { open class PrivacyContext: NSObject, @unchecked Sendable {
  public static let `default`: NWParameters.PrivacyContext = PrivacyContext()
  open var proxyConfigurations: [ProxyConfiguration] = []
  public convenience init(description: String) { self.init() }
  open func disableLogging() { _idle() }
  open func flushCache() { _idle() }
  open func requireEncryptedNameResolution(_ a: Bool, fallbackResolver: NWParameters.PrivacyContext.ResolverConfiguration? = nil) { _idle() }
} }
extension NWParameters.PrivacyContext { public enum ResolverConfiguration: Sendable {
  case https(URL, serverAddresses: [NWEndpoint])
  case tls(NWEndpoint, serverAddresses: [NWEndpoint])
} }
extension ProxyConfiguration {
}
extension ProxyConfiguration.RelayHop {
}
extension NWParameters { public enum Attribution: Sendable {
  case developer
  case user
} }
extension NWConnection {
  public func send<Content>(content: Content? = nil, contentContext: NWConnection.ContentContext, isComplete: Bool, completion: NWConnection.SendCompletion) { _idle() }
  public func receiveMessage(completion: @escaping (Data?, NWConnection.ContentContext?, Bool, NWError?) -> Void) { _idle(); return completion(nil, nil, false, nil) }
  public func requestEstablishmentReport(queue: DispatchQueue, completion: @escaping (NWConnection.EstablishmentReport?) -> Void) { _idle(); return completion(nil) }
  public func startDataTransferReport() -> NWConnection.PendingDataTransferReport { _idle(); return NWConnection.PendingDataTransferReport() }
  public func receiveDiscontiguous(minimumIncompleteLength: Int, maximumLength: Int, completion: @escaping (DispatchData?, NWConnection.ContentContext?, Bool, NWError?) -> Void) { _idle(); return completion(nil, nil, false, nil) }
  public func receiveMessageDiscontiguous(completion: @escaping (DispatchData?, NWConnection.ContentContext?, Bool, NWError?) -> Void) { _idle(); return completion(nil, nil, false, nil) }
}
extension NWConnection.ContentContext {
  public func protocolMetadata(definition: NWProtocolDefinition) -> NWProtocolMetadata? { _idle(); return nil }
}
extension NWConnection { public struct EstablishmentReport: @unchecked Sendable {
  public var duration: TimeInterval = 0
  public var previousAttemptCount: Int = 0
  public var attemptStartedAfterInterval: TimeInterval = 0
  public var resolutions: [NWConnection.EstablishmentReport.Resolution] = []
  public var handshakes: [NWConnection.EstablishmentReport.Handshake] = []
  public var proxyConfigured: Bool = false
  public var usedProxy: Bool = false
  public var proxyEndpoint: NWEndpoint? = nil
  init() {}
} }
extension NWConnection.EstablishmentReport { public struct Resolution: @unchecked Sendable {
  public var duration: TimeInterval = 0
  public var source: NWConnection.EstablishmentReport.Resolution.Source = .query
  public var dnsProtocol: NWConnection.EstablishmentReport.Resolution.DNSProtocol = .unknown
  private var _successfulEndpoint: NWEndpoint?; public var successfulEndpoint: NWEndpoint { get { _successfulEndpoint ?? _missing() } set { _successfulEndpoint = newValue } }
  private var _preferredEndpoint: NWEndpoint?; public var preferredEndpoint: NWEndpoint { get { _preferredEndpoint ?? _missing() } set { _preferredEndpoint = newValue } }
  public var endpointCount: Int = 0
  init() {}
} }
extension NWConnection.EstablishmentReport.Resolution { public enum Source: Sendable {
  case query
  case cache
  case expiredCache
} }
extension NWConnection.EstablishmentReport.Resolution { public enum DNSProtocol: Sendable {
  case unknown
  case udp
  case tcp
  case tls
  case https
} }
extension NWConnection.EstablishmentReport { public struct Handshake: @unchecked Sendable {
  public var handshakeDuration: TimeInterval = 0
  public var handshakeRTT: TimeInterval = 0
  init() {}
} }
extension NWConnection { open class PendingDataTransferReport: NSObject, @unchecked Sendable {
  open func collect(queue: DispatchQueue, completion: @escaping (NWConnection.DataTransferReport) -> Void) { _idle() }
} }
extension NWConnection { public struct DataTransferReport: @unchecked Sendable {
  private var _aggregatePathReport: NWConnection.DataTransferReport.PathReport?; public var aggregatePathReport: NWConnection.DataTransferReport.PathReport { get { _aggregatePathReport ?? NWConnection.DataTransferReport.PathReport() } set { _aggregatePathReport = newValue } }
  public var pathReports: [NWConnection.DataTransferReport.PathReport] = []
  public var duration: TimeInterval = 0
  init() {}
} }
extension NWConnection.DataTransferReport { public struct PathReport: @unchecked Sendable {
  public var receivedApplicationByteCount: UInt64 = 0
  public var sentApplicationByteCount: UInt64 = 0
  public var receivedTransportByteCount: UInt64 = 0
  public var receivedTransportDuplicateByteCount: UInt64 = 0
  public var receivedTransportOutOfOrderByteCount: UInt64 = 0
  public var sentTransportByteCount: UInt64 = 0
  public var retransmittedTransportByteCount: UInt64 = 0
  public var transportSmoothedRTT: TimeInterval = 0
  public var transportMinimumRTT: TimeInterval = 0
  public var transportRTTVariance: TimeInterval = 0
  public var receivedIPPacketCount: UInt64 = 0
  public var sentIPPacketCount: UInt64 = 0
  public var radioType: NWInterface.RadioType? = nil
  init() {}
} }
extension NWListener {
}
extension NWListener.Service {
  public init(name: String? = nil, type: String, domain: String? = nil, txtRecord: NWTXTRecord) { self.name = name; self.type = type; self.domain = domain }
}
extension NWListener { public enum ServiceRegistrationChange: Sendable {
  case add(NWEndpoint)
  case remove(NWEndpoint)
} }
open class NWBrowser: NSObject, @unchecked Sendable {
  open var browseResults: Set<NWBrowser.Result> = []
  open var stateUpdateHandler: ((NWBrowser.State) -> Void)? = nil
  open var state: NWBrowser.State = .setup
  private var _descriptor: NWBrowser.Descriptor?; open var descriptor: NWBrowser.Descriptor { get { _descriptor ?? _missing() } set { _descriptor = newValue } }
  private var _parameters: NWParameters?; open var parameters: NWParameters { get { if let it = _parameters { return it }; let it: NWParameters = NWParameters(); _parameters = it; return it } set { _parameters = newValue } }
  open var queue: DispatchQueue? = nil
  public convenience init(for a: NWBrowser.Descriptor, using: NWParameters) { self.init() }
  open func start(queue: DispatchQueue) { _idle() }
  open func cancel() { _idle() }
}
extension NWBrowser { public enum Descriptor: Sendable {
  case bonjour(type: String, domain: String?)
  case bonjourWithTXTRecord(type: String, domain: String?)
  case applicationService(name: String)
} }
extension NWBrowser { public struct Result: Hashable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { _idle(); return h.combine(String(describing: self)) }
  private var _endpoint: NWEndpoint?; public var endpoint: NWEndpoint { get { _endpoint ?? _missing() } set { _endpoint = newValue } }
  public var interfaces: [NWInterface] = []
  public var metadata: NWBrowser.Result.Metadata = .none
  init() {}
} }
extension NWBrowser.Result { public enum Metadata: Sendable {
  case bonjour(NWTXTRecord)
  case none
} }
public struct NWTXTRecord: @unchecked Sendable {
  public var dictionary: [String : String] = [:]
  public var data: Data = Data()
  public var dataDictionary: [String : Data] = [:]
  public var entries: [String : NWTXTRecord.Entry] = [:]
  public init(_ a: [String : String]) {  }
  public init(_ a: Data) {  }
  public init(_ a: [String : Data]) {  }
  public init(_ a: [String : NWTXTRecord.Entry]) {  }
  init() {}
  public func removeEntry(key: String) -> Bool { _idle(); return false }
  public func setEntry(_ a: NWTXTRecord.Entry, for b: String) -> Bool { _idle(); return false }
  public func getEntry(for a: String) -> NWTXTRecord.Entry? { _idle(); return nil }
}
extension NWTXTRecord { public enum Entry: Sendable {
  case none
  case empty
  case string(String)
  case data(Data)
  public var data: Data? { nil }
} }
extension NWBrowser.Result { public enum Change: Sendable {
  case identical
  case added(NWBrowser.Result)
  case removed(NWBrowser.Result)
  case changed(old: NWBrowser.Result, new: NWBrowser.Result, flags: NWBrowser.Result.Change.Flags)
} }
extension NWBrowser.Result.Change { public struct Flags: @unchecked Sendable {
  private var _which = ""
  public static var identical: NWBrowser.Result.Change.Flags { var it = Flags(); it._which = "identical"; return it }
  public static var interfaceAdded: NWBrowser.Result.Change.Flags { var it = Flags(); it._which = "interfaceAdded"; return it }
  public static var interfaceRemoved: NWBrowser.Result.Change.Flags { var it = Flags(); it._which = "interfaceRemoved"; return it }
  public static var metadataChanged: NWBrowser.Result.Change.Flags { var it = Flags(); it._which = "metadataChanged"; return it }
  init() {}
} }
extension NWBrowser { public enum State: Sendable {
  case setup
  case ready
  case failed(NWError)
  case cancelled
  case waiting(NWError)
} }
open class NWConnectionGroup: NSObject, @unchecked Sendable {
  open var stateUpdateHandler: ((NWConnectionGroup.State) -> Void)? = nil
  open var state: NWConnectionGroup.State = .setup
  private var _descriptor: (any NWGroupDescriptor)?; open var descriptor: any NWGroupDescriptor { get { _descriptor ?? _missing() } set { _descriptor = newValue } }
  private var _parameters: NWParameters?; open var parameters: NWParameters { get { if let it = _parameters { return it }; let it: NWParameters = NWParameters(); _parameters = it; return it } set { _parameters = newValue } }
  open var queue: DispatchQueue? = nil
  open var newConnectionHandler: ((NWConnection) -> Void)? = nil
  public convenience init(with: any NWGroupDescriptor, using: NWParameters) { self.init() }
  open func start(queue: DispatchQueue) { _idle() }
  open func setReceiveHandler(maximumMessageSize: Int, rejectOversizedMessages: Bool, handler: ((NWConnectionGroup.Message, Data?, Bool) -> Void)? = nil) { _idle() }
  open func send(content: Data? = nil, to: NWEndpoint? = nil, message: NWConnectionGroup.Message, completion: @escaping (NWError?) -> Void) { _idle(); return completion(nil) }
  open func cancel() { _idle() }
  open func extract(connectionTo: NWEndpoint? = nil, using: NWProtocolOptions? = nil) -> NWConnection? { _idle(); return nil }
  open func metadata(definition: NWProtocolDefinition) -> NWProtocolMetadata? { _idle(); return nil }
  open func reinsert(connection: NWConnection) -> Bool { _idle(); return false }
}
open class NWMulticastGroup: NSObject, @unchecked Sendable {
  open var members: [NWEndpoint] = []
  open var sourceFilter: NWEndpoint? = nil
  open var isUnicastDisabled: Bool = false
  public convenience init(for a: [NWEndpoint], from: NWEndpoint? = nil, disableUnicast: Bool) throws { self.init() }
}
public protocol NWGroupDescriptor {
  var members: [NWEndpoint] { get }
}
extension NWGroupDescriptor {
  public var members: [NWEndpoint] { [] }
}
extension NWConnectionGroup { open class Message: NSObject, @unchecked Sendable {
  open var remoteEndpoint: NWEndpoint? = nil
  open var localEndpoint: NWEndpoint? = nil
  open var path: NWPath? = nil
  public static let `default`: NWConnectionGroup.Message = Message()
  public convenience init(identifier: String, expiration: UInt64, priority: Double, isFinal: Bool, antecedent: NWConnection.ContentContext? = nil, metadata: [NWProtocolMetadata]? = nil) { self.init() }
  open func reply(content: Data? = nil, message: NWConnectionGroup.Message) { _idle() }
  open func extractConnection() -> NWConnection? { _idle(); return nil }
  open func metadata(definition: NWProtocolDefinition) -> NWProtocolMetadata? { _idle(); return nil }
} }
extension NWConnectionGroup { public enum State: Sendable {
  case setup
  case waiting(NWError)
  case ready
  case failed(NWError)
  case cancelled
} }
open class NWEthernetChannel: NSObject, @unchecked Sendable {
  open var state: NWEthernetChannel.State = .setup
  open var stateUpdateHandler: ((NWEthernetChannel.State) -> Void)? = nil
  open var receiveHandler: ((Data, UInt16, NWEthernetChannel.EthernetAddress, NWEthernetChannel.EthernetAddress) -> Void)? = nil
  open var etherType: UInt16 = 0
  open var queue: DispatchQueue? = nil
  open var maximumPayloadSize: Int = 0
  public convenience init(on: NWInterface, etherType: UInt16) { self.init(); self.etherType = etherType }
  public convenience init(on: NWInterface, etherType: UInt16, parameters: NWParameters) { self.init(); self.etherType = etherType }
  open func start(queue: DispatchQueue) { _idle() }
  open func cancel() { _idle() }
  open func send(content: Data, to: NWEthernetChannel.EthernetAddress, vlanTag: UInt16, completion: @escaping (NWError?) -> Void) { _idle(); return completion(nil) }
}
extension NWEthernetChannel { public enum State: Sendable {
  case setup
  case waiting(NWError)
  case preparing
  case ready
  case failed(NWError)
  case cancelled
} }
extension NWEthernetChannel { public struct EthernetAddress: @unchecked Sendable {
  public var rawValue: Data = Data()
  public init?(_ a: Data) {  }
  public init?(_ a: String) {  }
  init() {}
} }
extension NWProtocolTCP {
}
extension NWProtocolTCP { open class Metadata: NSObject, @unchecked Sendable {
  open var availableSendBuffer: UInt32 = 0
  open var availableReceiveBuffer: UInt32 = 0
  open func setMaximumPacingRateBytesPerSecond(_ a: UInt64?) { _idle() }
} }
extension NWProtocolTLS {
}
open class NWProtocolQUIC: NSObject, @unchecked Sendable {
}
extension NWProtocolQUIC { open class Options: NSObject, @unchecked Sendable {
  open var alpn: [String] = []
  open var idleTimeout: Int = 0
  open var initialMaxData: Int = 0
  open var initialMaxStreamDataBidirectionalLocal: Int = 0
  open var initialMaxStreamDataBidirectionalRemote: Int = 0
  open var initialMaxStreamDataUnidirectional: Int = 0
  open var initialMaxStreamsBidirectional: Int = 0
  open var initialMaxStreamsUnidirectional: Int = 0
  open var maxDatagramFrameSize: Int = 0
  open var maxUDPPayloadSize: Int = 0
  open var direction: NWProtocolQUIC.Options.Direction = .bidirectional
  open var isDatagram: Bool = false
  public convenience init(alpn: [String]) { self.init(); self.alpn = alpn }
} }
extension NWProtocolQUIC.Options { public enum Direction: Sendable {
  case bidirectional
  case unidirectional
} }
extension NWProtocolQUIC { open class Metadata: NSObject, @unchecked Sendable {
  open var negotiatedALPN: String? = nil
  open var localMaxStreamsBidirectional: Int = 0
  open var localMaxStreamsUnidirectional: Int = 0
  open var remoteMaxStreamsBidirectional: Int = 0
  open var remoteMaxStreamsUnidirectional: Int = 0
  open var remoteIdleTimeout: Int = 0
  open var streamIdentifier: UInt64 = 0
  open var usableDatagramFrameSize: Int = 0
  private var _applicationError: NWProtocolQUIC.ApplicationError?; open var applicationError: NWProtocolQUIC.ApplicationError { get { _applicationError ?? _missing() } set { _applicationError = newValue } }
  open var streamApplicationErrorCode: UInt64 = 0
  open var keepAlive: NWProtocolQUIC.Metadata.KeepAliveBehavior = .on
} }
extension NWProtocolQUIC { public struct ApplicationError: Swift.Error, @unchecked Sendable {
  public var code: UInt64 = 0
  public var reason: String? = nil
  public init(code: UInt64, reason: String? = nil) { self.code = code; self.reason = reason }
  init() {}
} }
extension NWProtocolQUIC.Metadata { public enum KeepAliveBehavior: Sendable {
  case on
  case off
  case seconds(Int)
} }
extension NWProtocolUDP {
}
extension NWProtocolUDP { open class Metadata: NSObject, @unchecked Sendable {
} }
extension NWProtocolIP {
}
extension NWProtocolIP { open class Metadata: NSObject, @unchecked Sendable {
  open var ecn: NWProtocolIP.ECN = .nonECT
  open var serviceClass: NWParameters.ServiceClass = .bestEffort
  open var receiveTime: UInt64 = 0
  open func ecn(_ a: NWProtocolIP.ECN) -> Self { _missing("ecn") }
  open func serviceClass(_ a: NWParameters.ServiceClass) -> Self { _missing("serviceClass") }
} }
extension NWProtocolIP { public enum ECN: Sendable {
  case nonECT
  case ect0
  case ect1
  case ce
} }
extension NWProtocolIP.Options { public enum AddressPreference: Sendable {
  case `default`
  case stable
  case temporary
} }
open class NWProtocolWebSocket: NSObject, @unchecked Sendable {
}
extension NWProtocolWebSocket { open class Options: NSObject, @unchecked Sendable {
  open var autoReplyPing: Bool = false
  open var maximumMessageSize: Int = 0
  open var skipHandshake: Bool = false
  public convenience init(_ a: NWProtocolWebSocket.Version) { self.init() }
  open func setAdditionalHeaders(_ a: [(name: String, value: String)]) { _idle() }
  open func setSubprotocols(_ a: [String]) { _idle() }
  open func setClientRequestHandler(_ a: DispatchQueue, handler: @escaping ([String], [(name: String, value: String)]) -> NWProtocolWebSocket.Response) { _idle() }
} }
extension NWProtocolWebSocket { public enum Version: Sendable {
  case version13
} }
extension NWProtocolWebSocket { public struct Response: @unchecked Sendable {
  public var status: NWProtocolWebSocket.Response.Status = .accept
  public var subprotocol: String? = nil
  public var additionalHeaders: [(name: String, value: String)]? = nil
  public init(status: NWProtocolWebSocket.Response.Status, subprotocol: String? = nil, additionalHeaders: [(name: String, value: String)]? = nil) { self.status = status; self.subprotocol = subprotocol; self.additionalHeaders = additionalHeaders }
  init() {}
} }
extension NWProtocolWebSocket.Response { public enum Status: Sendable {
  case accept
  case reject
} }
extension NWProtocolWebSocket { open class Metadata: NSObject, @unchecked Sendable {
  private var _closeCode: NWProtocolWebSocket.CloseCode?; open var closeCode: NWProtocolWebSocket.CloseCode { get { _closeCode ?? _missing() } set { _closeCode = newValue } }
  open var opcode: NWProtocolWebSocket.Opcode = .binary
  open var selectedSubprotocol: String? = nil
  open var additionalServerHeaders: [(String, String)]? = nil
  public convenience init(opcode: NWProtocolWebSocket.Opcode) { self.init(); self.opcode = opcode }
  open func setPongHandler(_ a: DispatchQueue, handler: @escaping (NWError?) -> Void) { _idle(); return handler(nil) }
} }
extension NWProtocolWebSocket { public enum Opcode: Sendable {
  case binary
  case text
  case cont
  case ping
  case pong
  case close
} }
extension NWProtocolWebSocket { public enum CloseCode: Sendable {
  case protocolCode(NWProtocolWebSocket.CloseCode.Defined)
  case applicationCode(UInt16)
  case privateCode(UInt16)
} }
extension NWProtocolWebSocket.CloseCode { public enum Defined: Sendable {
  case normalClosure
  case goingAway
  case protocolError
  case unsupportedData
  case noStatusReceived
  case abnormalClosure
  case invalidFramePayloadData
  case policyViolation
  case messageTooBig
  case mandatoryExtension
  case internalServerError
  case tlsHandshake
} }
open class NWProtocolFramer: NSObject, @unchecked Sendable {
}
public protocol NWProtocolFramerImplementation {
  func start(framer: NWProtocolFramer.Instance) -> NWProtocolFramer.StartResult
  func wakeup(framer: NWProtocolFramer.Instance)
  func stop(framer: NWProtocolFramer.Instance) -> Bool
  func cleanup(framer: NWProtocolFramer.Instance)
  static var label: String { get }
  func handleOutput(framer: NWProtocolFramer.Instance, message: NWProtocolFramer.Message, messageLength: Int, isComplete: Bool)
  func handleInput(framer: NWProtocolFramer.Instance) -> Int
}
extension NWProtocolFramerImplementation {
  public func start(framer: NWProtocolFramer.Instance) -> NWProtocolFramer.StartResult { .ready }
  public func wakeup(framer: NWProtocolFramer.Instance) {  }
  public func stop(framer: NWProtocolFramer.Instance) -> Bool { false }
  public func cleanup(framer: NWProtocolFramer.Instance) {  }
  public static var label: String { "" }
  public func handleOutput(framer: NWProtocolFramer.Instance, message: NWProtocolFramer.Message, messageLength: Int, isComplete: Bool) {  }
  public func handleInput(framer: NWProtocolFramer.Instance) -> Int { 0 }
}
extension NWProtocolFramer { public enum StartResult: Sendable {
  case ready
  case willMarkReady
} }
extension NWProtocolFramer { open class Instance: NSObject, @unchecked Sendable {
  open var remote: NWEndpoint? = nil
  open var local: NWEndpoint? = nil
  open var parameters: NWParameters? = nil
  private var _options: NWProtocolFramer.Options?; open var options: NWProtocolFramer.Options { get { if let it = _options { return it }; let it: NWProtocolFramer.Options = NWProtocolFramer.Options(); _options = it; return it } set { _options = newValue } }
  @discardableResult open func parseOutput(minimumIncompleteLength: Int, maximumLength: Int, parse: @escaping (UnsafeMutableRawBufferPointer?, Bool) -> Int) -> Bool { _idle(); return false }
  open func writeOutput(data: Data) { _idle() }
  open func writeOutputNoCopy(length: Int) throws { throw _unavailable() }
  open func passThroughOutput() { _idle() }
  @discardableResult open func parseInput(minimumIncompleteLength: Int, maximumLength: Int, parse: @escaping (UnsafeMutableRawBufferPointer?, Bool) -> Int) -> Bool { _idle(); return false }
  open func deliverInput(data: Data, message: NWProtocolFramer.Message, isComplete: Bool) { _idle() }
  open func deliverInputNoCopy(length: Int, message: NWProtocolFramer.Message, isComplete: Bool) -> Bool { _idle(); return false }
  open func passThroughInput() { _idle() }
  open func markReady() { _idle() }
  open func markFailed(error: NWError? = nil) { _idle() }
  open func prependApplicationProtocol(options: NWProtocolOptions) throws { throw _unavailable() }
  open func async(execute: @escaping () -> Void) { _idle() }
  open func scheduleWakeup(wakeupTime: NWProtocolFramer.Instance.WakeupTime) { _idle() }
  open func prependApplicationProtocolIgnoringReady(options: NWProtocolOptions) throws { throw _unavailable() }
  open func writeOutput<Output>(data: Output) { _idle() }
} }
extension NWProtocolFramer.Instance { public enum WakeupTime: Sendable {
  case milliseconds(UInt64)
  case forever
} }
extension NWProtocolFramer { open class Definition: NSObject, @unchecked Sendable {
  public convenience init(implementation: any NWProtocolFramerImplementation.Type) { self.init() }
} }
extension NWProtocolFramer { open class Options: NSObject, @unchecked Sendable {
  public convenience init(definition: NWProtocolFramer.Definition) { self.init() }
} }
extension NWProtocolFramer { open class Message: NSObject, @unchecked Sendable {
  public convenience init(definition: NWProtocolFramer.Definition) { self.init() }
  public convenience init(instance: NWProtocolFramer.Instance) { self.init() }
} }
public enum nw_parameters_attribution_t: UInt8, Sendable {
  case developer
  case user
}
extension NWPath {
}
extension NWPath { public enum LinkQuality: Sendable {
  case good
  case minimal
  case moderate
  case unknown
} }
extension NWPathMonitor {
}
extension NWPathMonitor { public struct Iterator: @unchecked Sendable {
  init() {}
} }
extension NWInterface { public enum RadioType: Sendable {
  case cell(NWInterface.RadioType.Cellular)
  case wifi(NWInterface.RadioType.WiFi)
} }
extension NWInterface.RadioType { public enum Cellular: Sendable {
  case cdma
  case dualConnectivity5G(NWInterface.RadioType.Cellular.NewRadio5GVariant)
  case evdo
  case gsm
  case lte
  case standalone5G(NWInterface.RadioType.Cellular.NewRadio5GVariant)
  case wcdma
} }
extension NWInterface.RadioType.Cellular { public enum NewRadio5GVariant: Sendable {
  case mmWave
  case sub6GHz
} }
extension NWInterface.RadioType { public enum WiFi: Sendable {
  case a
  case ac
  case ax
  case b
  case g
  case n
} }
public struct nw_connection_group_state_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_browser_state_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_connection_state_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_data_transfer_report_state_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_endpoint_type_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_error_domain_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_ethernet_channel_state_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_framer_start_result_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_interface_type_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_ip_ecn_flag_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_ip_local_address_preference_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_ip_version_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_listener_state_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_multipath_service_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_parameters_expired_dns_behavior_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_path_status_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_report_resolution_protocol_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_report_resolution_source_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_service_class_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_txt_record_find_key_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_ws_close_code_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_ws_opcode_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: Int32
  public init(rawValue: Int32) { self.rawValue = rawValue }
  public init(_ rawValue: Int32) { self.rawValue = rawValue }
}
public struct nw_ws_response_status_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_ws_version_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public protocol OS_nw_advertise_descriptor {
}
public protocol OS_nw_browse_descriptor {
}
public protocol OS_nw_browse_result {
}
public protocol OS_nw_browser {
}
public protocol OS_nw_connection {
}
public protocol OS_nw_connection_group {
}
public protocol OS_nw_content_context {
}
public protocol OS_nw_data_transfer_report {
}
public protocol OS_nw_endpoint {
}
public protocol OS_nw_error {
}
public protocol OS_nw_establishment_report {
}
public protocol OS_nw_ethernet_channel {
}
public protocol OS_nw_framer {
}
public protocol OS_nw_group_descriptor {
}
public protocol OS_nw_interface {
}
public protocol OS_nw_listener {
}
public protocol OS_nw_object {
}
public protocol OS_nw_parameters {
}
public protocol OS_nw_path {
}
public protocol OS_nw_path_monitor {
}
public protocol OS_nw_privacy_context {
}
public protocol OS_nw_protocol_definition {
}
public protocol OS_nw_protocol_metadata {
}
public protocol OS_nw_protocol_options {
}
public protocol OS_nw_protocol_stack {
}
public protocol OS_nw_proxy_config {
}
public protocol OS_nw_relay_hop {
}
public protocol OS_nw_resolution_report {
}
public protocol OS_nw_resolver_config {
}
public protocol OS_nw_txt_record {
}
public protocol OS_nw_ws_request {
}
public protocol OS_nw_ws_response {
}
public struct nw_interface_radio_type_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_multipath_version_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: Int32
  public init(rawValue: Int32) { self.rawValue = rawValue }
  public init(_ rawValue: Int32) { self.rawValue = rawValue }
}
public struct nw_path_unsatisfied_reason_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct nw_quic_stream_type_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct Bonjour: @unchecked Sendable {
  init() {}
}
extension Bonjour { public struct Endpoint: Equatable, Identifiable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { _idle(); return String(describing: a) == String(describing: b) }
  public var domain: String = ""
  public var id: String = ""
  public var name: String = ""
  private var _nwEndpoint: NWEndpoint?; public var nwEndpoint: NWEndpoint { get { _nwEndpoint ?? _missing() } set { _nwEndpoint = newValue } }
  private var _result: NWBrowser.Result?; public var result: NWBrowser.Result { get { _result ?? NWBrowser.Result() } set { _result = newValue } }
  private var _txtRecord: NWTXTRecord?; public var txtRecord: NWTXTRecord { get { _txtRecord ?? NWTXTRecord() } set { _txtRecord = newValue } }
  public var type: String = ""
  init() {}
} }
public struct BonjourListenerProvider: @unchecked Sendable {
  public init(name: String? = nil, type: String, domain: String? = nil, txtRecord: NWTXTRecord? = nil) {  }
  init() {}
}
public struct Coder: @unchecked Sendable {
  init() {}
}
public struct DTLS: @unchecked Sendable {
  public init() {  }
  public init(_ a: @escaping () -> UDP) {  }
  public func applicationProtocols(_ a: [String]) -> DTLS { _idle(); return DTLS() }
  public func earlyDataEnabled(_ a: Bool) -> DTLS { _idle(); return DTLS() }
  public func peerAuthentication(_ a: DTLS.PeerAuthentication) -> DTLS { _idle(); return DTLS() }
  public func ticketsEnabled(_ a: Bool) -> DTLS { _idle(); return DTLS() }
}
extension DTLS { public enum PeerAuthentication: Sendable {
  case none
  case optional
  case required
} }
public struct DefaultProtocolStorage: @unchecked Sendable {
  init() {}
}
public struct Framer: @unchecked Sendable {
  private var _options: NWProtocolFramer.Options?; public var options: NWProtocolFramer.Options { get { _options ?? NWProtocolFramer.Options() } set { _options = newValue } }
  public init<BelowProtocol>(_ a: @escaping () -> BelowProtocol) {  }
  init() {}
}
public struct IP: @unchecked Sendable {
  public init() {  }
  public func fragmentationDisabled(_ a: Bool) -> IP { _idle(); return IP() }
  public func hopLimit(_ a: UInt8) -> IP { _idle(); return IP() }
  public func localAddressPreference(_ a: NWProtocolIP.Options.AddressPreference) -> IP { _idle(); return IP() }
  public func minimumMTU(_ a: Bool) -> IP { _idle(); return IP() }
  public func multicastLoopbackDisabled(_ a: Bool) -> IP { _idle(); return IP() }
  public func receiveTimeCalculated(_ a: Bool) -> IP { _idle(); return IP() }
  public func version(_ a: NWProtocolIP.Options.Version) -> IP { _idle(); return IP() }
}
public struct NWParametersBuilder: @unchecked Sendable {
  init() {}
}
public struct NetworkJSONCoder: @unchecked Sendable {
  init() {}
  public func makeDecoder() -> JSONDecoder { _missing("makeDecoder") }
  public func makeEncoder() -> JSONEncoder { _missing("makeEncoder") }
}
public struct NetworkPropertyListCoder: @unchecked Sendable {
  init() {}
  public func makeDecoder() -> PropertyListDecoder { _missing("makeDecoder") }
  public func makeEncoder() -> PropertyListEncoder { _missing("makeEncoder") }
}
public struct ProtocolMetadataBuilder: @unchecked Sendable {
  init() {}
  public static func buildBlock(_ a: NWProtocolMetadata...) -> [NWProtocolMetadata] { _idle(); return [] }
}
public struct ProtocolStackBuilder: @unchecked Sendable {
  init() {}
}
public struct QUIC: @unchecked Sendable {
  private var _tls: QUIC.TLS?; public var tls: QUIC.TLS { get { _tls ?? QUIC.TLS() } set { _tls = newValue } }
  public init(alpn: [String]) {  }
  public init(alpn: [String], _ b: @escaping () -> UDP) {  }
  init() {}
  public func idleTimeout(_ a: Int) -> QUIC { _idle(); return QUIC() }
  public func initialMaxBidirectionalStreams(_ a: Int) -> QUIC { _idle(); return QUIC() }
  public func initialMaxData(_ a: Int) -> QUIC { _idle(); return QUIC() }
  public func initialMaxStreamDataBidirectionalLocal(_ a: Int) -> QUIC { _idle(); return QUIC() }
  public func initialMaxStreamDataBidirectionalRemote(_ a: Int) -> QUIC { _idle(); return QUIC() }
  public func initialMaxStreamDataUnidirectional(_ a: Int) -> QUIC { _idle(); return QUIC() }
  public func initialMaxUnidirectionalStreams(_ a: Int) -> QUIC { _idle(); return QUIC() }
  public func maxDatagramFrameSize(_ a: Int) -> QUIC { _idle(); return QUIC() }
  public func maxUDPPayloadSize(_ a: Int) -> QUIC { _idle(); return QUIC() }
}
extension QUIC { open class Datagrams: NSObject, @unchecked Sendable {
} }
extension QUIC { open class Stream: NSObject, @unchecked Sendable {
  open var directionality: QUICStream.Directionality = .bidirectional
  open var initiator: QUICStream.Initiator = .client
  open var streamApplicationErrorCode: UInt64 = 0
  open var streamID: UInt64 = 0
} }
extension QUIC { public struct TLS: @unchecked Sendable {
  init() {}
} }
public struct QUICDatagram: @unchecked Sendable {
  init() {}
}
public struct QUICStream: @unchecked Sendable {
  init() {}
}
extension QUICStream { public enum Directionality: Sendable {
  case bidirectional
  case unidirectional
} }
extension QUICStream { public enum Initiator: Sendable {
  case client
  case server
} }
public struct TCP: @unchecked Sendable {
  public init() {  }
  public init(_ a: @escaping () -> IP) {  }
  public func ackStretchingDisabled(_ a: Bool) -> TCP { _idle(); return TCP() }
  public func connectionTimeout(_ a: UInt32) -> TCP { _idle(); return TCP() }
  public func ecnDisabled(_ a: Bool) -> TCP { _idle(); return TCP() }
  public func fastOpenAllowed(_ a: Bool) -> TCP { _idle(); return TCP() }
  public func keepalive(idleTimeInSeconds: UInt32, count: UInt32, intervalInSeconds: UInt32) -> TCP { _idle(); return TCP() }
  public func maximumSegmentSize(_ a: UInt32) -> TCP { _idle(); return TCP() }
  public func noDelay(_ a: Bool) -> TCP { _idle(); return TCP() }
  public func noOptions(_ a: Bool) -> TCP { _idle(); return TCP() }
  public func noPush(_ a: Bool) -> TCP { _idle(); return TCP() }
  public func persistTimeout(_ a: UInt32) -> TCP { _idle(); return TCP() }
  public func retransmitConnectionDropTime(_ a: UInt32) -> TCP { _idle(); return TCP() }
  public func retransmitFinDrop(_ a: Bool) -> TCP { _idle(); return TCP() }
}
public struct TLS: @unchecked Sendable {
  public init() {  }
  public init(_ a: @escaping () -> TCP) {  }
  public func applicationProtocols(_ a: [String]) -> TLS { _idle(); return TLS() }
  public func earlyDataEnabled(_ a: Bool) -> TLS { _idle(); return TLS() }
  public func peerAuthentication(_ a: TLS.PeerAuthentication) -> TLS { _idle(); return TLS() }
  public func ticketsEnabled(_ a: Bool) -> TLS { _idle(); return TLS() }
}
extension TLS { public enum PeerAuthentication: Sendable {
  case none
  case optional
  case required
} }
public struct TLV: @unchecked Sendable {
  public init<BelowProtocol>(_ a: @escaping () -> BelowProtocol) {  }
  public init<T, L, BelowProtocol>(type: T.Type, length: L.Type, _ c: @escaping () -> BelowProtocol) {  }
  init() {}
}
public struct TXTRecordDecoder: @unchecked Sendable {
  public init() {  }
  public func decode<T>(_ a: T.Type, from: NWTXTRecord) throws -> T { throw _unavailable() }
}
public struct UDP: @unchecked Sendable {
  public init() {  }
  public init(_ a: @escaping () -> IP) {  }
  public func noChecksumPreferred(_ a: Bool) -> UDP { _idle(); return UDP() }
}
public struct UnexpectedEndpointType: @unchecked Sendable {
  private var _endpoint: NWEndpoint?; public var endpoint: NWEndpoint { get { _endpoint ?? _missing() } set { _endpoint = newValue } }
  public init(endpoint: NWEndpoint) { self.endpoint = endpoint }
  init() {}
}
public struct WebSocket: @unchecked Sendable {
  public init<BelowProtocol>(_ a: @escaping () -> BelowProtocol) {  }
  init() {}
  public func additionalHeaders(_ a: [(name: String, value: String)]) -> WebSocket { _idle(); return WebSocket() }
  public func autoReplyPing(_ a: Bool) -> WebSocket { _idle(); return WebSocket() }
  public func maximumMessageSize(_ a: Int) -> WebSocket { _idle(); return WebSocket() }
  public func skipHandshake(_ a: Bool) -> WebSocket { _idle(); return WebSocket() }
  public func subprotocols(_ a: [String]) -> WebSocket { _idle(); return WebSocket() }
}
public struct nw_link_quality_t: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt8
  public init(rawValue: UInt8) { self.rawValue = rawValue }
  public init(_ rawValue: UInt8) { self.rawValue = rawValue }
}
open class NWMultiplexGroup: NSObject, @unchecked Sendable {
  open var members: [NWEndpoint] = []
  public convenience init(to: NWEndpoint) { self.init() }
}
open class NetworkBrowser: NSObject, @unchecked Sendable {
}
extension NetworkBrowser { public enum RunResult: Sendable {
  case `continue`
} }
extension NetworkBrowser { public enum State: Sendable {
  case cancelled
  case failed(NWError)
  case ready
  case setup
  case waiting(NWError)
} }
open class NetworkChannel: NSObject, @unchecked Sendable {
  open var id: String = ""
  open var maximumDatagramSize: Int = 0
  private var _parameters: NWParameters?; open var parameters: NWParameters { get { if let it = _parameters { return it }; let it: NWParameters = NWParameters(); _parameters = it; return it } set { _parameters = newValue } }
  open func close(code: NWProtocolWebSocket.CloseCode, reason: String? = nil, metadata: @escaping () -> [NWProtocolMetadata]) async throws { throw _unavailable() }
  open func dataTransferReport() async throws -> NWConnection.DataTransferReport { throw _unavailable() }
  open func establishmentReport() async throws -> NWConnection.EstablishmentReport { throw _unavailable() }
  open func metadata(definition: NWProtocolDefinition) -> NWProtocolMetadata? { _idle(); return nil }
  @discardableResult open func onBetterPathUpdate(_ a: @escaping (Self, Bool) -> Void) -> Self { _missing("onBetterPathUpdate") }
  @discardableResult open func onPathUpdate(_ a: @escaping (Self, NWPath) -> Void) -> Self { _missing("onPathUpdate") }
  @discardableResult open func onViabilityUpdate(_ a: @escaping (Self, Bool) -> Void) -> Self { _missing("onViabilityUpdate") }
  open func ping<Content>(_ a: Content?, metadata: @escaping () -> [NWProtocolMetadata]) async throws { throw _unavailable() }
  open func pong<Content>(_ a: Content?, metadata: @escaping () -> [NWProtocolMetadata]) async throws { throw _unavailable() }
  open func send<Value>(_ a: Value, endOfStream: Bool, metadata: @escaping () -> [NWProtocolMetadata]) async throws { throw _unavailable() }
  open func send<Content>(_ a: Content, metadata: @escaping () -> [NWProtocolMetadata]) async throws { throw _unavailable() }
  open func send(_ a: String, metadata: @escaping () -> [NWProtocolMetadata]) async throws { throw _unavailable() }
  open func send<Content>(_ a: Content, type: Int, lastMessage: Bool, metadata: @escaping () -> [NWProtocolMetadata]) async throws { throw _unavailable() }
  open func sendIdempotent<Content>(_ a: Content, endOfStream: Bool, metadata: @escaping () -> [NWProtocolMetadata]) { _idle() }
  open func sendIdempotent(_ a: String, metadata: @escaping () -> [NWProtocolMetadata]) { _idle() }
  open func sendIdempotent<Content>(_ a: Content, metadata: @escaping () -> [NWProtocolMetadata]) { _idle() }
  open func sendIdempotent<Content>(_ a: Content, type: Int, lastMessage: Bool, metadata: @escaping () -> [NWProtocolMetadata]) { _idle() }
  open func startSend(_ a: String, metadata: @escaping () -> [NWProtocolMetadata], handler: @escaping ((String, Bool) async throws -> Void) async throws -> Void) async throws { throw _unavailable() }
  open func startSend<Content>(_ a: Content, metadata: @escaping () -> [NWProtocolMetadata], handler: @escaping ((Content, Bool) async throws -> Void) async throws -> Void) async throws { throw _unavailable() }
}
extension NetworkChannel { public enum State: Sendable {
  case cancelled
  case failed(NWError)
  case preparing
  case ready
  case setup
  case waiting(NWError)
} }
open class NetworkConnection: NSObject, @unchecked Sendable {
  private var _applicationError: NWProtocolQUIC.ApplicationError?; open var applicationError: NWProtocolQUIC.ApplicationError { get { _applicationError ?? _missing() } set { _applicationError = newValue } }
  open var currentPath: NWPath? = nil
  open var keepalive: NWProtocolQUIC.Metadata.KeepAliveBehavior = .on
  open var localEndpoint: NWEndpoint? = nil
  open var negotiatedALPN: String? = nil
  open var remoteEndpoint: NWEndpoint? = nil
  open var remoteIdleTimeout: Int = 0
  open var remoteMaxStreamsBidirectional: Int = 0
  open var remoteMaxStreamsUnidirectional: Int = 0
  open var usableDatagramFrameSize: Int = 0
  open func start() -> Self { _missing("start") }
  open func tryNextEndpoint() { _idle() }
}
open class NetworkListener: NSObject, @unchecked Sendable {
  open var newConnectionLimit: Int = 0
  open var port: NWEndpoint.Port? = nil
  open var service: NWListener.Service? = nil
  open func newConnectionLimit(_ a: Int) -> Self { _missing("newConnectionLimit") }
}
extension NetworkListener { public enum ServiceRegistrationChange: Sendable {
  case add(NWEndpoint)
  case remove(NWEndpoint)
} }
extension NetworkListener { public enum State: Sendable {
  case cancelled
  case failed(NWError)
  case ready
  case setup
  case waiting(NWError)
} }
public protocol BrowserProvider {
  associatedtype Endpoint
  static func bonjour(_ a: String, domain: String?, includeTxtRecord: Bool) -> Bonjour
}
extension BrowserProvider {
  public static func bonjour(_ a: String, domain: String?, includeTxtRecord: Bool) -> Bonjour { Bonjour() }
}
public protocol Connectable {
}
public protocol ConnectionStorage {
}
public protocol DatagramProtocol {
}
public protocol FramerProtocol {
  static var definition: NWProtocolFramer.Definition { get }
}
public protocol ListenerProvider {
  var service: NWListener.Service { get }
  static func bonjour(name: String?, type: String, domain: String?, txtRecord: NWTXTRecord?) -> BonjourListenerProvider
}
extension ListenerProvider {
  public static func bonjour(name: String?, type: String, domain: String?, txtRecord: NWTXTRecord?) -> BonjourListenerProvider { BonjourListenerProvider() }
}
public protocol MessageProtocol {
  associatedtype ContentType
  associatedtype LegacyMessage
}
public protocol MultiplexProtocol {
}
public protocol NWParametersProvider {
  var parameters: NWParameters { get }
  func constrainedPathsProhibited(_ a: Bool) -> Self
  func dnssecValidationRequired(_ a: Bool) -> Self
  func expensivePathsProhibited(_ a: Bool) -> Self
  func expiredDNSBehavior(_ a: NWParameters.ExpiredDNSBehavior) -> Self
  func fastOpenAllowed(_ a: Bool) -> Self
  func localEndpoint(_ a: NWEndpoint?) -> Self
  func localEndpointReuseAllowed(_ a: Bool) -> Self
  func localOnly(_ a: Bool) -> Self
  func localPort(_ a: NWEndpoint.Port) -> Self
  func multipathServiceType(_ a: NWParameters.MultipathServiceType) -> Self
  func noProxiesPreferred(_ a: Bool) -> Self
  func peerToPeerIncluded(_ a: Bool) -> Self
  func prohibitedInterfaceTypes(_ a: [NWInterface.InterfaceType]) -> Self
  func prohibitedInterfaces(_ a: [NWInterface]) -> Self
  func requiredInterface(_ a: NWInterface) -> Self
  func requiredInterfaceType(_ a: NWInterface.InterfaceType) -> Self
  func serviceClass(_ a: NWParameters.ServiceClass) -> Self
  func ultraConstrainedPathsAllowed(_ a: Bool) -> Self
}
public protocol NetworkCoder {
  associatedtype Decoder
  associatedtype Encoder
  func makeDecoder() -> Self.Decoder
  func makeEncoder() -> Self.Encoder
  static var json: NetworkJSONCoder { get }
  static var propertyList: NetworkPropertyListCoder { get }
}
public protocol NetworkDecoder {
  func decode<T>(_ a: T.Type, from: Data) throws -> T
}
extension NetworkDecoder {
  public func decode<T>(_ a: T.Type, from: Data) throws -> T { throw _unavailable() }
}
public protocol NetworkEncoder {
  func encode<T>(_ a: T) throws -> Data
}
extension NetworkEncoder {
  public func encode<T>(_ a: T) throws -> Data { throw _unavailable() }
}
public protocol NetworkFixedWidthInteger {
  var bigEndian: Self { get }
}
public protocol NetworkMetadataProtocol {
}
public protocol NetworkProtocolOptions {
  associatedtype BelowProtocol
  associatedtype Metadata
  associatedtype ProtocolStorage
}
public protocol OneToOneProtocol {
}
public protocol StreamProtocol {
}
// let nw_connection_group_state_invalid: nw_connection_group_state_t
// let nw_connection_group_state_waiting: nw_connection_group_state_t
// let nw_connection_group_state_ready: nw_connection_group_state_t
// let nw_connection_group_state_failed: nw_connection_group_state_t
// let nw_connection_group_state_cancelled: nw_connection_group_state_t
// let nw_browser_state_invalid: nw_browser_state_t
// let nw_browser_state_ready: nw_browser_state_t
// let nw_browser_state_failed: nw_browser_state_t
// let nw_browser_state_cancelled: nw_browser_state_t
// let nw_connection_state_invalid: nw_connection_state_t
// let nw_connection_state_waiting: nw_connection_state_t
// let nw_connection_state_preparing: nw_connection_state_t
// let nw_connection_state_ready: nw_connection_state_t
// let nw_connection_state_failed: nw_connection_state_t
// let nw_connection_state_cancelled: nw_connection_state_t
// let nw_data_transfer_report_state_collecting: nw_data_transfer_report_state_t
// let nw_data_transfer_report_state_collected: nw_data_transfer_report_state_t
// let nw_endpoint_type_invalid: nw_endpoint_type_t
// let nw_endpoint_type_address: nw_endpoint_type_t
// let nw_endpoint_type_host: nw_endpoint_type_t
// let nw_endpoint_type_bonjour_service: nw_endpoint_type_t
// let nw_endpoint_type_url: nw_endpoint_type_t
// let nw_error_domain_invalid: nw_error_domain_t
// let nw_error_domain_posix: nw_error_domain_t
// let nw_error_domain_dns: nw_error_domain_t
// let nw_error_domain_tls: nw_error_domain_t
nonisolated(unsafe) public let kNWErrorDomainPOSIX: CFString = "kNWErrorDomainPOSIX"
nonisolated(unsafe) public let kNWErrorDomainDNS: CFString = "kNWErrorDomainDNS"
nonisolated(unsafe) public let kNWErrorDomainTLS: CFString = "kNWErrorDomainTLS"
// let nw_ethernet_channel_state_invalid: nw_ethernet_channel_state_t
// let nw_ethernet_channel_state_waiting: nw_ethernet_channel_state_t
// let nw_ethernet_channel_state_preparing: nw_ethernet_channel_state_t
// let nw_ethernet_channel_state_ready: nw_ethernet_channel_state_t
// let nw_ethernet_channel_state_failed: nw_ethernet_channel_state_t
// let nw_ethernet_channel_state_cancelled: nw_ethernet_channel_state_t
// let nw_framer_start_result_ready: nw_framer_start_result_t
// let nw_framer_start_result_will_mark_ready: nw_framer_start_result_t
// let nw_interface_type_wifi: nw_interface_type_t
// let nw_interface_type_cellular: nw_interface_type_t
// let nw_interface_type_wired: nw_interface_type_t
// let nw_interface_type_loopback: nw_interface_type_t
// let nw_interface_type_other: nw_interface_type_t
// let nw_ip_ecn_flag_non_ect: nw_ip_ecn_flag_t
// let nw_ip_ecn_flag_ect_0: nw_ip_ecn_flag_t
// let nw_ip_ecn_flag_ect_1: nw_ip_ecn_flag_t
// let nw_ip_ecn_flag_ce: nw_ip_ecn_flag_t
// let nw_ip_local_address_preference_default: nw_ip_local_address_preference_t
// let nw_ip_local_address_preference_temporary: nw_ip_local_address_preference_t
// let nw_ip_local_address_preference_stable: nw_ip_local_address_preference_t
// let nw_ip_version_any: nw_ip_version_t
// let nw_ip_version_4: nw_ip_version_t
// let nw_ip_version_6: nw_ip_version_t
// let nw_listener_state_invalid: nw_listener_state_t
// let nw_listener_state_waiting: nw_listener_state_t
// let nw_listener_state_ready: nw_listener_state_t
// let nw_listener_state_failed: nw_listener_state_t
// let nw_listener_state_cancelled: nw_listener_state_t
// let nw_multipath_service_disabled: nw_multipath_service_t
// let nw_multipath_service_handover: nw_multipath_service_t
// let nw_multipath_service_interactive: nw_multipath_service_t
// let nw_multipath_service_aggregate: nw_multipath_service_t
// let nw_parameters_expired_dns_behavior_default: nw_parameters_expired_dns_behavior_t
// let nw_parameters_expired_dns_behavior_allow: nw_parameters_expired_dns_behavior_t
// let nw_parameters_expired_dns_behavior_prohibit: nw_parameters_expired_dns_behavior_t
// let nw_path_status_invalid: nw_path_status_t
// let nw_path_status_unsatisfied: nw_path_status_t
// let nw_path_status_satisfied: nw_path_status_t
// let nw_path_status_satisfiable: nw_path_status_t
// let nw_report_resolution_protocol_unknown: nw_report_resolution_protocol_t
// let nw_report_resolution_protocol_udp: nw_report_resolution_protocol_t
// let nw_report_resolution_protocol_tcp: nw_report_resolution_protocol_t
// let nw_report_resolution_protocol_tls: nw_report_resolution_protocol_t
// let nw_report_resolution_protocol_https: nw_report_resolution_protocol_t
// let nw_report_resolution_source_query: nw_report_resolution_source_t
// let nw_report_resolution_source_cache: nw_report_resolution_source_t
// let nw_report_resolution_source_expired_cache: nw_report_resolution_source_t
// let nw_service_class_best_effort: nw_service_class_t
// let nw_service_class_background: nw_service_class_t
// let nw_service_class_interactive_video: nw_service_class_t
// let nw_service_class_interactive_voice: nw_service_class_t
// let nw_service_class_responsive_data: nw_service_class_t
// let nw_service_class_signaling: nw_service_class_t
// let nw_txt_record_find_key_invalid: nw_txt_record_find_key_t
// let nw_txt_record_find_key_not_present: nw_txt_record_find_key_t
// let nw_txt_record_find_key_no_value: nw_txt_record_find_key_t
// let nw_txt_record_find_key_empty_value: nw_txt_record_find_key_t
// let nw_txt_record_find_key_non_empty_value: nw_txt_record_find_key_t
// let nw_ws_close_code_normal_closure: nw_ws_close_code_t
// let nw_ws_close_code_going_away: nw_ws_close_code_t
// let nw_ws_close_code_protocol_error: nw_ws_close_code_t
// let nw_ws_close_code_unsupported_data: nw_ws_close_code_t
// let nw_ws_close_code_no_status_received: nw_ws_close_code_t
// let nw_ws_close_code_abnormal_closure: nw_ws_close_code_t
// let nw_ws_close_code_invalid_frame_payload_data: nw_ws_close_code_t
// let nw_ws_close_code_policy_violation: nw_ws_close_code_t
// let nw_ws_close_code_message_too_big: nw_ws_close_code_t
// let nw_ws_close_code_mandatory_extension: nw_ws_close_code_t
// let nw_ws_close_code_internal_server_error: nw_ws_close_code_t
// let nw_ws_close_code_tls_handshake: nw_ws_close_code_t
// let nw_ws_opcode_binary: nw_ws_opcode_t
// let nw_ws_opcode_text: nw_ws_opcode_t
// let nw_ws_opcode_cont: nw_ws_opcode_t
// let nw_ws_opcode_ping: nw_ws_opcode_t
// let nw_ws_opcode_pong: nw_ws_opcode_t
// let nw_ws_opcode_close: nw_ws_opcode_t
// let nw_ws_opcode_invalid: nw_ws_opcode_t
// let nw_ws_response_status_invalid: nw_ws_response_status_t
// let nw_ws_response_status_accept: nw_ws_response_status_t
// let nw_ws_response_status_reject: nw_ws_response_status_t
// let nw_ws_version_invalid: nw_ws_version_t
// let nw_ws_version_13: nw_ws_version_t
public let NW_FRAMER_CREATE_FLAGS_DEFAULT: Int32 = 0
public let NW_FRAMER_WAKEUP_TIME_FOREVER: UInt64 = 0
public let NW_LISTENER_INFINITE_CONNECTION_LIMIT: UInt32 = 0
public let NW_QUIC_CONNECTION_DEFAULT_KEEPALIVE: Int32 = 0
// let nw_browser_state_waiting: nw_browser_state_t
// let nw_interface_radio_type_cell_cdma: nw_interface_radio_type_t
// let nw_interface_radio_type_cell_endc_mmw: nw_interface_radio_type_t
// let nw_interface_radio_type_cell_endc_sub6: nw_interface_radio_type_t
// let nw_interface_radio_type_cell_evdo: nw_interface_radio_type_t
// let nw_interface_radio_type_cell_gsm: nw_interface_radio_type_t
// let nw_interface_radio_type_cell_lte: nw_interface_radio_type_t
// let nw_interface_radio_type_cell_nr_sa_mmw: nw_interface_radio_type_t
// let nw_interface_radio_type_cell_nr_sa_sub6: nw_interface_radio_type_t
// let nw_interface_radio_type_cell_wcdma: nw_interface_radio_type_t
// let nw_interface_radio_type_unknown: nw_interface_radio_type_t
// let nw_interface_radio_type_wifi_a: nw_interface_radio_type_t
// let nw_interface_radio_type_wifi_ac: nw_interface_radio_type_t
// let nw_interface_radio_type_wifi_ax: nw_interface_radio_type_t
// let nw_interface_radio_type_wifi_b: nw_interface_radio_type_t
// let nw_interface_radio_type_wifi_g: nw_interface_radio_type_t
// let nw_interface_radio_type_wifi_n: nw_interface_radio_type_t
// let nw_multipath_version_0: nw_multipath_version_t
// let nw_multipath_version_1: nw_multipath_version_t
// let nw_multipath_version_unspecified: nw_multipath_version_t
// let nw_parameters_expired_dns_behavior_persistent: nw_parameters_expired_dns_behavior_t
// let nw_path_unsatisfied_reason_cellular_denied: nw_path_unsatisfied_reason_t
// let nw_path_unsatisfied_reason_local_network_denied: nw_path_unsatisfied_reason_t
// let nw_path_unsatisfied_reason_not_available: nw_path_unsatisfied_reason_t
// let nw_path_unsatisfied_reason_vpn_inactive: nw_path_unsatisfied_reason_t
// let nw_path_unsatisfied_reason_wifi_denied: nw_path_unsatisfied_reason_t
// let nw_quic_stream_type_bidirectional: nw_quic_stream_type_t
// let nw_quic_stream_type_datagram: nw_quic_stream_type_t
// let nw_quic_stream_type_unidirectional: nw_quic_stream_type_t
// let nw_quic_stream_type_unknown: nw_quic_stream_type_t
public let nw_browse_result_change_invalid: Int = 0
public let nw_browse_result_change_identical: Int = 0
public let nw_browse_result_change_result_added: Int = 0
public let nw_browse_result_change_result_removed: Int = 0
public let nw_browse_result_change_txt_record_changed: Int = 0
public let nw_browse_result_change_interface_added: Int = 0
public let nw_browse_result_change_interface_removed: Int = 0
nonisolated(unsafe) public let kNWErrorDomainWiFiAware: CFString = "kNWErrorDomainWiFiAware"
// let nw_error_domain_wifi_aware: nw_error_domain_t
// let nw_link_quality_good: nw_link_quality_t
// let nw_link_quality_minimal: nw_link_quality_t
// let nw_link_quality_moderate: nw_link_quality_t
// let nw_link_quality_unknown: nw_link_quality_t
