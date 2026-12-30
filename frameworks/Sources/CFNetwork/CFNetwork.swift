@_exported import Foundation
@_exported import FoundationNetworking

/// The proxy that the environment names, as Apple's function gives the one in Settings.
public func CFNetworkCopySystemProxySettings() -> Unmanaged<NSDictionary>? {
  let environment = ProcessInfo.processInfo.environment
  var settings: [String: Any] = [:]
  for (key, prefix) in [("http_proxy", "HTTP"), ("https_proxy", "HTTPS")] {
    guard let text = environment[key] ?? environment[key.uppercased()], let url = URL(string: text), let host = url.host else { continue }
    settings[prefix + "Enable"] = 1; settings[prefix + "Proxy"] = host; settings[prefix + "Port"] = url.port ?? 80
  }
  return .passRetained(settings._bridgeToObjectiveC())
}
public let kCFNetworkProxiesHTTPEnable = "HTTPEnable" as NSString, kCFNetworkProxiesHTTPProxy = "HTTPProxy" as NSString, kCFNetworkProxiesHTTPPort = "HTTPPort" as NSString
