// Classes of this framework whose objects can be saved and copied (FoundationAdditions/Kept.swift does it).
import Foundation
import FoundationAdditions

#if !SIM_OBJC_RUNTIME
extension NEAppRule: _SimArchived, _SimCopied {}
extension NEDNSSettings: _SimArchived, _SimCopied {}
extension NEEvaluateConnectionRule: _SimArchived, _SimCopied {}
extension NEFilterFlow: _SimArchived, _SimCopied {}
extension NEFilterProviderConfiguration: _SimArchived, _SimCopied {}
extension NEFilterReport: _SimArchived, _SimCopied {}
extension NEFilterVerdict: _SimArchived, _SimCopied {}
extension NEFlowMetaData: _SimArchived, _SimCopied {}
extension NEHotspotConfiguration: _SimArchived, _SimCopied {}
extension NEHotspotEAPSettings: _SimArchived, _SimCopied {}
extension NEHotspotHS20Settings: _SimArchived, _SimCopied {}
extension NEIPv4Route: _SimArchived, _SimCopied {}
extension NEIPv4Settings: _SimArchived, _SimCopied {}
extension NEIPv6Route: _SimArchived, _SimCopied {}
extension NEIPv6Settings: _SimArchived, _SimCopied {}
extension NEOnDemandRule: _SimArchived, _SimCopied {}
extension NEPacket: _SimArchived, _SimCopied {}
extension NEPrivateLTENetwork: _SimArchived, _SimCopied {}
extension NEProxyServer: _SimArchived, _SimCopied {}
extension NEProxySettings: _SimArchived, _SimCopied {}
extension NERelay: _SimArchived, _SimCopied {}
extension NETunnelNetworkSettings: _SimArchived, _SimCopied {}
extension NEVPNIKEv2PPKConfiguration: _SimCopied {}
extension NEVPNIKEv2SecurityAssociationParameters: _SimArchived, _SimCopied {}
extension NEVPNProtocol: _SimArchived, _SimCopied {}
extension NWEndpoint: _SimArchived, _SimCopied {}
#endif
