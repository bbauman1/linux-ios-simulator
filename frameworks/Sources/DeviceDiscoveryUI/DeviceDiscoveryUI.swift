// The names of Apple's DeviceDiscoveryUI, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
import Network

func _missing<T>(_ what: String = #function) -> T { fatalError("DeviceDiscoveryUI: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct DevicePairingView: @unchecked Sendable {
  init() {}
}
@preconcurrency @MainActor open class DDDevicePairingViewController: UIViewController {
}
public struct DDDevicePairingAccess: @unchecked Sendable {
  private var _which = ""
  public static var `default`: DDDevicePairingAccess { var it = DDDevicePairingAccess(); it._which = "default"; return it }
  public static var permanent: DDDevicePairingAccess { var it = DDDevicePairingAccess(); it._which = "permanent"; return it }
  init() {}
}
public struct DevicePicker: @unchecked Sendable {
  init() {}
}
@preconcurrency @MainActor open class DDDevicePickerViewController: UIViewController {
  private var _endpoint: NWEndpoint?; open var endpoint: NWEndpoint { get { _endpoint ?? _missing() } set { _endpoint = newValue } }
}
public struct DevicePickerSupportedAction: @unchecked Sendable {
  init() {}
}
