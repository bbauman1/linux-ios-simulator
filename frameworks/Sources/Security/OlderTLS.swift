import Foundation
import FoundationNetworking

#if SIM_OBJC_RUNTIME // FoundationAdditions has them for stock Swift
// The older names of a session's TLS versions, which use the type of the Security framework. They are the same settings as the newer ones.
extension URLSessionConfiguration {
  public var tlsMinimumSupportedProtocol: SSLProtocol { get { SSLProtocol(_version("_tlsMinimum", .TLSv12)) } set { _set(newValue._version, "_tlsMinimum") } }
  public var tlsMaximumSupportedProtocol: SSLProtocol { get { SSLProtocol(_version("_tlsMaximum", .TLSv13)) } set { _set(newValue._version, "_tlsMaximum") } }
  // As in FoundationAdditions, which keeps them in the proxy dictionary
  private func _version(_ key: String, _ usual: tls_protocol_version_t) -> tls_protocol_version_t { (connectionProxyDictionary?[key] as? UInt16).flatMap(tls_protocol_version_t.init) ?? usual }
  private func _set(_ version: tls_protocol_version_t, _ key: String) { connectionProxyDictionary = (connectionProxyDictionary ?? [:]).merging([key: version.rawValue]) { $1 } }
}

extension SSLProtocol {
  init(_ version: tls_protocol_version_t) { self = switch version { case .TLSv10: .tlsProtocol1; case .TLSv11: .tlsProtocol11; case .TLSv12: .tlsProtocol12; case .DTLSv10: .dtlsProtocol1; case .DTLSv12: .dtlsProtocol12; default: .tlsProtocol13 } }
  var _version: tls_protocol_version_t { switch self { case .tlsProtocol1, .tlsProtocol1Only: .TLSv10; case .tlsProtocol11: .TLSv11; case .tlsProtocol13, .tlsProtocolMaxSupported: .TLSv13; case .dtlsProtocol1: .DTLSv10; case .dtlsProtocol12: .DTLSv12; default: .TLSv12 } }
}
#endif
