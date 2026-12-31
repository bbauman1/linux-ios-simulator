import Foundation

// The names under which the notifications had their place in NSNotification.Name.
extension NSNotification.Name {
  public static let NEDNSProxyConfigurationDidChange = Self("com.apple.networkextension.dns-proxy-configuration-changed")
  public static let NEDNSSettingsConfigurationDidChange = Self("com.apple.networkextension.dns-settings-configuration-changed")
  public static let NEFilterConfigurationDidChange = Self("com.apple.networkextension.filter-configuration-changed")
  public static let NERelayConfigurationDidChange = Self("com.apple.networkextension.relay-configuration-changed")
  public static let NEURLFilterConfigurationDidChange = Self("NEURLFilterConfigurationDidChange")
  public static let NEURLFilterStatusDidChange = Self("NEURLFilterStatusDidChange")
}
