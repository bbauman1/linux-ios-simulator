// CFNetwork's functions about proxies, which `import Foundation` brings on Apple's systems.
import CoreFoundation

/// The proxy that the environment names, as Apple's function gives the one in Settings.
public func CFNetworkCopySystemProxySettings() -> Unmanaged<CFDictionary>? {
  let environment = ProcessInfo.processInfo.environment, settings = NSMutableDictionary()
  for (key, prefix) in [("http_proxy", "HTTP"), ("https_proxy", "HTTPS")] {
    guard let text = environment[key] ?? environment[key.uppercased()], let url = URL(string: text), let host = url.host else { continue }
    settings[prefix + "Enable"] = 1; settings[prefix + "Proxy"] = host; settings[prefix + "Port"] = url.port ?? 80
  }
  return .passRetained(settings as CFDictionary)
}
/// What to try for an address, in this order: the proxy of the settings if there is one, else a direct connection.
public func CFNetworkCopyProxiesForURL(_ url: CFURL, _ proxySettings: CFDictionary) -> Unmanaged<CFArray> {
  let settings = proxySettings as NSDictionary, secure = ["https", "wss"].contains(((url as URL).scheme ?? "").lowercased()), prefix = secure ? "HTTPS" : "HTTP"
  let one = NSMutableDictionary()
  if (settings[prefix + "Enable"] as? Int ?? 0) != 0, let host = settings[prefix + "Proxy"] as? String {
    one[kCFProxyTypeKey as String] = (secure ? kCFProxyTypeHTTPS : kCFProxyTypeHTTP) as String
    one[kCFProxyHostNameKey as String] = host
    one[kCFProxyPortNumberKey as String] = settings[prefix + "Port"] as? Int ?? 80
  } else {
    one[kCFProxyTypeKey as String] = kCFProxyTypeNone as String
  }
  return .passRetained(NSArray(object: one) as CFArray)
}
public let kCFProxyTypeKey: CFString = "kCFProxyTypeKey", kCFProxyHostNameKey: CFString = "kCFProxyHostNameKey", kCFProxyPortNumberKey: CFString = "kCFProxyPortNumberKey"
public let kCFProxyUsernameKey: CFString = "kCFProxyUsernameKey", kCFProxyPasswordKey: CFString = "kCFProxyPasswordKey"
public let kCFProxyAutoConfigurationURLKey: CFString = "kCFProxyAutoConfigurationURLKey", kCFProxyAutoConfigurationJavaScriptKey: CFString = "kCFProxyAutoConfigurationJavaScriptKey"
public let kCFProxyTypeNone: CFString = "kCFProxyTypeNone", kCFProxyTypeHTTP: CFString = "kCFProxyTypeHTTP", kCFProxyTypeHTTPS: CFString = "kCFProxyTypeHTTPS"
public let kCFProxyTypeSOCKS: CFString = "kCFProxyTypeSOCKS", kCFProxyTypeFTP: CFString = "kCFProxyTypeFTP"
public let kCFProxyTypeAutoConfigurationURL: CFString = "kCFProxyTypeAutoConfigurationURL", kCFProxyTypeAutoConfigurationJavaScript: CFString = "kCFProxyTypeAutoConfigurationJavaScript"
