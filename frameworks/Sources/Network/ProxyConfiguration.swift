import Foundation
import FoundationNetworking

/// How to reach servers through a proxy. Kept and given back; connections don't use it yet.
public struct ProxyConfiguration: Sendable, CustomDebugStringConvertible {
  public struct RelayHop: Sendable {
    let http3: NWEndpoint?, http2: NWEndpoint?, extra: [String: String]
    public init(http3RelayEndpoint: NWEndpoint, http2RelayEndpoint: NWEndpoint? = nil, tlsOptions: NWProtocolTLS.Options? = nil, additionalHTTPHeaderFields: [String: String] = [:]) { http3 = http3RelayEndpoint; http2 = http2RelayEndpoint; extra = additionalHTTPHeaderFields }
    public init(http2RelayEndpoint: NWEndpoint, tlsOptions: NWProtocolTLS.Options? = nil, additionalHTTPHeaderFields: [String: String] = [:]) { http3 = nil; http2 = http2RelayEndpoint; extra = additionalHTTPHeaderFields }
  }
  private enum Kind: Sendable { case relays([RelayHop]), oblivious(RelayHop, String, Data), connect(NWEndpoint), socks(NWEndpoint) }
  private let kind: Kind
  public var allowFailover = false, excludedDomains: [String] = [], matchDomains: [String] = []
  private var user: (name: String, password: String)?
  public init(relayHops: [RelayHop]) { kind = .relays(relayHops) }
  public init(obliviousHTTPRelay: RelayHop, relayResourcePath: String, gatewayKeyConfig: Data, matchDomains: [String] = []) { kind = .oblivious(obliviousHTTPRelay, relayResourcePath, gatewayKeyConfig); self.matchDomains = matchDomains }
  public init(httpCONNECTProxy: NWEndpoint, tlsOptions: NWProtocolTLS.Options? = nil) { kind = .connect(httpCONNECTProxy) }
  public init(socksv5Proxy: NWEndpoint) { kind = .socks(socksv5Proxy) }
  public mutating func applyCredential(username: String, password: String) { user = (username, password) }
  public var debugDescription: String {
    switch kind { case .relays(let hops): "\(hops.count) relays"; case .oblivious: "oblivious HTTP"; case .connect(let to): "HTTP CONNECT \(to)"; case .socks(let to): "SOCKS \(to)" }
  }
}
extension URLSessionConfiguration {
  /// Lives in the proxy dictionary, which is copied together with the configuration.
  public var proxyConfigurations: [ProxyConfiguration] {
    get { connectionProxyDictionary?["_proxyConfigurations"] as? [ProxyConfiguration] ?? [] }
    set { var all = connectionProxyDictionary ?? [:]; all["_proxyConfigurations"] = newValue.isEmpty ? nil : newValue; connectionProxyDictionary = all.isEmpty ? nil : all }
  }
}
