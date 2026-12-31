// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import dnssd
import Security
import Glibc
import FoundationNetworking
import Dispatch
import Foundation
import CoreFoundation
import FoundationAdditions

extension NWEndpoint {
  public var txtRecord: NWTXTRecord? { nil }
}
extension IPv4Address {
}
extension IPv6Address {
  public var multicastScope: IPv6Address.Scope? { nil }
  public var is6to4: Bool { false }
  public var isIPv4Compatabile: Bool { false }
}
extension NWParameters {
  public var requiresDNSSECValidation: Bool { get { _simKept(self, "requiresDNSSECValidation") ?? false } set { _simKeep(self, "requiresDNSSECValidation", newValue) } }
  public var allowUltraConstrainedPaths: Bool { get { _simKept(self, "allowUltraConstrainedPaths") ?? false } set { _simKeep(self, "allowUltraConstrainedPaths", newValue) } }
  public var attribution: NWParameters.Attribution { get { _simKept(self, "attribution") ?? .developer } set { _simKeep(self, "attribution", newValue) } }
  public static let applicationService: NWParameters = NWParameters()
}
extension NWConnection.DataTransferReport.PathReport {
  public var interface: NWInterface { _missing() }
}
extension NWListener {
  public var newConnectionGroupHandler: ((NWConnectionGroup) -> Void)? { get { _simKept(self, "newConnectionGroupHandler") ?? nil } set { _simKeep(self, "newConnectionGroupHandler", newValue) } }
}
extension NWEthernetChannel {
  public var interface: NWInterface { get { _simKept(self, "interface") ?? _missing() } set { _simKeep(self, "interface", newValue) } }
}
extension NWProtocolQUIC {
}
extension NWProtocolIP.Options {
  public var shouldCalculateReceiveTime: Bool { get { _simKept(self, "shouldCalculateReceiveTime") ?? false } set { _simKeep(self, "shouldCalculateReceiveTime", newValue) } }
  public var useMinimumMTU: Bool { get { _simKept(self, "useMinimumMTU") ?? false } set { _simKeep(self, "useMinimumMTU", newValue) } }
  public var disableFragmentation: Bool { get { _simKept(self, "disableFragmentation") ?? false } set { _simKeep(self, "disableFragmentation", newValue) } }
  public var disableMulticastLoopback: Bool { get { _simKept(self, "disableMulticastLoopback") ?? false } set { _simKeep(self, "disableMulticastLoopback", newValue) } }
  public var localAddressPreference: NWProtocolIP.Options.AddressPreference { get { _simKept(self, "localAddressPreference") ?? .`default` } set { _simKeep(self, "localAddressPreference", newValue) } }
}
extension NWPath {
  public var linkQuality: NWPath.LinkQuality { .unknown }
}
extension NWPathMonitor {
  public static let ethernetChannel: NWPathMonitor = NWPathMonitor()
}
extension BonjourListenerProvider {
  public var service: NWListener.Service { _missing() }
}
