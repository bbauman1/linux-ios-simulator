// The names of Apple's DeviceDiscoveryUI, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
import Network
#if canImport(SwiftUI)
import SwiftUI
#endif

func _missing<T>(_ what: String = #function) -> T { fatalError("DeviceDiscoveryUI: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

@preconcurrency @MainActor open class DDDevicePairingViewController: UIViewController, @unchecked Sendable {
}
public struct DDDevicePairingAccess: @unchecked Sendable {
  private var _which = ""
  public static var `default`: DDDevicePairingAccess { var it = DDDevicePairingAccess(); it._which = "default"; return it }
  public static var permanent: DDDevicePairingAccess { var it = DDDevicePairingAccess(); it._which = "permanent"; return it }
  init() {}
}
@preconcurrency @MainActor open class DDDevicePickerViewController: UIViewController, @unchecked Sendable {
  private var _endpoint: NWEndpoint?; open var endpoint: NWEndpoint { get { _endpoint ?? _missing() } set { _endpoint = newValue } }
}
public struct DevicePickerSupportedAction: @unchecked Sendable {
  init() {}
}
#if canImport(SwiftUI)
/// Shows a button that opens the system's list of nearby devices. There is no radio to find any with, so the fallback shows, as on a device without one.
public struct DevicePicker<Label: View, Fallback: View>: View {
  private let fallback: Fallback
  public init<Provider: BrowserProvider>(_ provider: Provider, onSelect: @escaping (Provider.Endpoint) -> Void, @ViewBuilder label: () -> Label, @ViewBuilder fallback: () -> Fallback,
                                         parameters: (() -> NWParameters)? = nil) { self.fallback = fallback() }
  public var body: some View { fallback }
}
/// Shows a button that lets nearby devices find this one. The fallback shows here, see DevicePicker.
public struct DevicePairingView<Label: View, Fallback: View>: View {
  private let fallback: Fallback
  public init<Provider: ListenerProvider>(_ provider: Provider, @ViewBuilder label: () -> Label, @ViewBuilder fallback: () -> Fallback) { self.fallback = fallback() }
  public var body: some View { fallback }
}
#endif
