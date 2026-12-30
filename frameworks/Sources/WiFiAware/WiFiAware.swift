// The names of Apple's WiFiAware, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import Network
import Network

func _missing<T>(_ what: String = #function) -> T { fatalError("WiFiAware: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct WACapabilities: @unchecked Sendable {
  public static var supportedFeatures: Set<WACapabilities.Feature> { [] }
  public static var maximumConnectableDevices: Int { 0 }
  public static var maximumPublishableServices: Int { 0 }
  public static var maximumSubscribableServices: Int { 0 }
  init() {}
}
extension WACapabilities { public enum Feature: Sendable {
  case wifiAware
} }
public protocol WAService {
  static var allServices: [String : Self] { get }
  var name: String { get }
}
extension WAService {
  public static var allServices: [String : Self] { [:] }
  public var name: String { "" }
}
public struct WASubscribableService: Identifiable, @unchecked Sendable {
  public static var allServices: [WASubscribableService.ID : WASubscribableService] { [:] }
  public var id: UUID = UUID()
  public var name: String = ""
  init() {}
}
public struct WAPublishableService: Identifiable, @unchecked Sendable {
  public static var allServices: [WAPublishableService.ID : WAPublishableService] { [:] }
  public var id: UUID = UUID()
  public var name: String = ""
  init() {}
}
public struct WAPairedDevice: @unchecked Sendable {
  public static var allDevices: WAPairedDevice.DevicesSequence { WAPairedDevice.DevicesSequence() }
  public var id: UUID = UUID()
  public var name: String? = nil
  public var pairingInfo: WAPairedDevice.PairingInfo? = nil
  init() {}
  public static func allDevices(matching: Predicate<WAPairedDevice>) -> WAPairedDevice.DevicesSequence { WAPairedDevice.DevicesSequence() }
}
extension WAPairedDevice { public struct DevicesSequence: @unchecked Sendable {
  init() {}
} }
extension WAPairedDevice { public struct PairingInfo: @unchecked Sendable {
  public var vendorName: String = ""
  public var modelName: String = ""
  public var pairingName: String = ""
  init() {}
} }
public struct WASubscriberBrowser: @unchecked Sendable {
  init() {}
  public func configureParameters(_ a: NWParameters?) -> NWParameters { _missing("configureParameters") }
}
extension WASubscriberBrowser { public struct Action: @unchecked Sendable {
  init() {}
  public static func connecting(to: WASubscriberBrowser.Devices, from: WASubscribableService) -> WASubscriberBrowser.Action { WASubscriberBrowser.Action() }
} }
extension WASubscriberBrowser { public struct Devices: @unchecked Sendable {
  private var _which = ""
  public static var userSpecifiedDevices: WASubscriberBrowser.Devices { var it = Devices(); it._which = "userSpecifiedDevices"; return it }
  public static var allPairedDevices: WASubscriberBrowser.Devices { var it = Devices(); it._which = "allPairedDevices"; return it }
  init() {}
  public static func selected(_ a: some Sequence<WAPairedDevice>) -> WASubscriberBrowser.Devices { WASubscriberBrowser.Devices() }
  public static func matching(_ a: Predicate<WAPairedDevice>) -> WASubscriberBrowser.Devices { WASubscriberBrowser.Devices() }
} }
public struct WAPublisherListener: @unchecked Sendable {
  private var _service: NWListener.Service?; public var service: NWListener.Service { get { _service ?? _missing() } set { _service = newValue } }
  public var isApplicationService: Bool = false
  init() {}
  public func configureParameters(_ a: NWParameters) {  }
}
extension WAPublisherListener { public struct Action: @unchecked Sendable {
  init() {}
  public static func connecting(to: WAPublishableService, from: WAPublisherListener.Devices, datapath: WAPublisherListener.DatapathParameters? = nil) -> WAPublisherListener.Action { WAPublisherListener.Action() }
  public static func addingConnections(from: WAPublisherListener.Devices) -> WAPublisherListener.Action { WAPublisherListener.Action() }
} }
extension WAPublisherListener { public struct Devices: @unchecked Sendable {
  private var _which = ""
  public static var userSpecifiedDevices: WAPublisherListener.Devices { var it = Devices(); it._which = "userSpecifiedDevices"; return it }
  public static var allPairedDevices: WAPublisherListener.Devices { var it = Devices(); it._which = "allPairedDevices"; return it }
  init() {}
  public static func selected(_ a: some Sequence<WAPairedDevice>) -> WAPublisherListener.Devices { WAPublisherListener.Devices() }
  public static func matching(_ a: Predicate<WAPairedDevice>) -> WAPublisherListener.Devices { WAPublisherListener.Devices() }
} }
extension WAPublisherListener { public struct DatapathParameters: @unchecked Sendable {
  private var _which = ""
  public static var defaults: WAPublisherListener.DatapathParameters { var it = DatapathParameters(); it._which = "defaults"; return it }
  public static var realtime: WAPublisherListener.DatapathParameters { var it = DatapathParameters(); it._which = "realtime"; return it }
  init() {}
} }
public struct WAParameters: @unchecked Sendable {
  private var _which = ""
  public static var defaults: WAParameters { var it = WAParameters(); it._which = "defaults"; return it }
  public static var realtime: WAParameters { var it = WAParameters(); it._which = "realtime"; return it }
  public var performanceMode: WAPerformanceMode = .bulk
  public init(performanceMode: WAPerformanceMode) { self.performanceMode = performanceMode }
  init() {}
}
public struct WAEndpoint: Hashable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { h.combine(String(describing: self)) }
  public var publishedService: WAPublishableService? = nil
  public var subscribedService: WASubscribableService? = nil
  private var _device: WAPairedDevice?; public var device: WAPairedDevice { get { _device ?? WAPairedDevice() } set { _device = newValue } }
  public var performanceForecast: [WAPerformanceMode : WAPerformanceForecast] = [:]
  init() {}
}
open class WAConnection: NSObject, @unchecked Sendable {
  open func deriveSharedSecret(for a: WASharedSecret.ProtocolName, method: WASharedSecret.DerivationMethod, context: WASharedSecret.Context) async -> WASharedSecret? { nil }
}
public struct WASharedSecret: @unchecked Sendable {
  public var data: Data = Data()
  private var _derivation: WASharedSecret.DerivationMethod?; public var derivation: WASharedSecret.DerivationMethod { get { _derivation ?? WASharedSecret.DerivationMethod() } set { _derivation = newValue } }
  init() {}
}
extension WASharedSecret { public struct Context: @unchecked Sendable {
  private var _which = ""
  public static var bundleID: WASharedSecret.Context { var it = Context(); it._which = "bundleID"; return it }
  public init?(_ a: Data) {  }
  public init?(_ a: String) {  }
  init() {}
} }
extension WASharedSecret { public struct DerivationMethod: @unchecked Sendable {
  private var _which = ""
  public static var kdfHash256: WASharedSecret.DerivationMethod { var it = DerivationMethod(); it._which = "kdfHash256"; return it }
  init() {}
} }
extension WASharedSecret { public struct ProtocolName: @unchecked Sendable {
  private var _which = ""
  public static var ipsecPSK: WASharedSecret.ProtocolName { var it = ProtocolName(); it._which = "ipsecPSK"; return it }
  public static var tlsPSK: WASharedSecret.ProtocolName { var it = ProtocolName(); it._which = "tlsPSK"; return it }
  public init?(_ a: Data) {  }
  public init?(_ a: String) {  }
  init() {}
} }
public struct WAPath: @unchecked Sendable {
  private var _endpoint: WAEndpoint?; public var endpoint: WAEndpoint { get { _endpoint ?? WAEndpoint() } set { _endpoint = newValue } }
  private var _performance: WAPerformanceReport?; public var performance: WAPerformanceReport { get { _performance ?? WAPerformanceReport() } set { _performance = newValue } }
  private var _durationActive: Duration?; public var durationActive: Duration { get { _durationActive ?? _missing() } set { _durationActive = newValue } }
  init() {}
}
public enum WAPerformanceMode: Sendable {
  case bulk
  case realtime
}
public enum WAAccessCategory: Sendable {
  case bestEffort
  case background
  case interactiveVideo
  case interactiveVoice
}
public struct WAPerformanceReport: @unchecked Sendable {
  public var timestamp: Date = Date(timeIntervalSince1970: 0)
  private var _localTimestamp: ContinuousClock.Instant?; public var localTimestamp: ContinuousClock.Instant { get { _localTimestamp ?? _missing() } set { _localTimestamp = newValue } }
  public var throughputCeiling: Double? = nil
  public var throughputCapacity: Double? = nil
  public var throughputCapacityRatio: Double? = nil
  public var transmitLatency: [WAAccessCategory : WAPerformanceReport.TransmitLatencyMetrics] = [:]
  public var signalStrength: Double? = nil
  init() {}
}
extension WAPerformanceReport { public struct TransmitLatencyMetrics: @unchecked Sendable {
  public var accessCategory: WAAccessCategory = .bestEffort
  public var average: Duration? = nil
  init() {}
} }
public enum WAError: Swift.Error, Sendable {
  case error(WAError.ErrorDetails)
  case entitlementMissing(WAError.EntitlementMissingDetails)
  case wifiAwareUnsupported(WAError.WiFiAwareUnsupportedDetails)
  case noRadioResources(WAError.NoRadioResourcesDetails)
  case serviceNotDeclared(WAError.ServiceNotDeclaredDetails)
  case serviceAlreadySubscribing(WAError.ServiceAlreadySubscribingDetails)
  case serviceAlreadyPublishing(WAError.ServiceAlreadyPublishingDetails)
  case noPairedDevices(WAError.NoPairedDevicesDetails)
  case deviceInvalid(WAError.DeviceInvalidDetails)
  case deviceNoLongerAvailable(WAError.DeviceNoLongerAvailableDetails)
  case connectionFailed(WAError.ConnectionFailedDetails)
  case connectionIdleTimeout(WAError.ConnectionIdleTimeoutDetails)
  case publisherTimeout(WAError.PublisherTimeoutDetails)
  case subscriberTimeout(WAError.SubscriberTimeoutDetails)
  case connectionTerminated(WAError.ConnectionTerminatedDetails)
}
extension WAError { public struct ErrorDetails: @unchecked Sendable {
  init() {}
} }
extension WAError { public struct EntitlementMissingDetails: @unchecked Sendable {
  init() {}
} }
extension WAError { public struct WiFiAwareUnsupportedDetails: @unchecked Sendable {
  init() {}
} }
extension WAError { public struct NoRadioResourcesDetails: @unchecked Sendable {
  init() {}
} }
extension WAError { public struct ServiceNotDeclaredDetails: @unchecked Sendable {
  init() {}
} }
extension WAError { public struct ServiceAlreadySubscribingDetails: @unchecked Sendable {
  init() {}
} }
extension WAError { public struct ServiceAlreadyPublishingDetails: @unchecked Sendable {
  init() {}
} }
extension WAError { public struct NoPairedDevicesDetails: @unchecked Sendable {
  init() {}
} }
extension WAError { public struct DeviceInvalidDetails: @unchecked Sendable {
  init() {}
} }
extension WAError { public struct DeviceNoLongerAvailableDetails: @unchecked Sendable {
  init() {}
} }
extension WAError { public struct ConnectionFailedDetails: @unchecked Sendable {
  init() {}
} }
extension WAError { public struct ConnectionIdleTimeoutDetails: @unchecked Sendable {
  init() {}
} }
extension WAError { public struct PublisherTimeoutDetails: @unchecked Sendable {
  init() {}
} }
extension WAError { public struct SubscriberTimeoutDetails: @unchecked Sendable {
  init() {}
} }
extension WAError { public struct ConnectionTerminatedDetails: @unchecked Sendable {
  init() {}
} }
public struct WAPerformanceForecast: @unchecked Sendable {
  public var localInfrastructureThroughputCapacityRatio: Double? = nil
  public var localThroughputCapacity: Double? = nil
  public var localThroughputCapacityRatio: Double? = nil
  public var localThroughputCeiling: Double? = nil
  private var _localTimestamp: ContinuousClock.Instant?; public var localTimestamp: ContinuousClock.Instant { get { _localTimestamp ?? _missing() } set { _localTimestamp = newValue } }
  public var signalStrength: Double? = nil
  public var timestamp: Date = Date(timeIntervalSince1970: 0)
  public var unavailabilityLatencyCeiling: Duration? = nil
  init() {}
}
