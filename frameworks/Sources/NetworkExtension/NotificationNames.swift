import Foundation

// The names under which the notifications had their place in NSNotification.Name.
extension NSNotification.Name {
  public static let NEDNSProxyConfigurationDidChange = Self("NEDNSProxyConfigurationDidChangeNotification")
  public static let NEDNSSettingsConfigurationDidChange = Self("NEDNSSettingsConfigurationDidChangeNotification")
  public static let NEFilterConfigurationDidChange = Self("NEFilterConfigurationDidChangeNotification")
  public static let NERelayConfigurationDidChange = Self("NERelayConfigurationDidChangeNotification")
  public static let NEURLFilterConfigurationDidChange = Self("NEURLFilterConfigurationDidChangeNotification")
  public static let NEURLFilterStatusDidChange = Self("NEURLFilterStatusDidChangeNotification")
}
