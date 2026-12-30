// The names of Apple's AudioAccessoryKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import AudioToolbox

func _missing<T>(_ what: String = #function) -> T { fatalError("AudioAccessoryKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class AccessoryControlDevice: NSObject, @unchecked Sendable {
  private var _configuration: AccessoryControlDevice.Configuration?; open var configuration: AccessoryControlDevice.Configuration { get { if let it = _configuration { return it }; let it: AccessoryControlDevice.Configuration = AccessoryControlDevice.Configuration(); _configuration = it; return it } set { _configuration = newValue } }
  open func update(_ a: AccessoryControlDevice.Configuration) async throws { throw _unavailable() }
}
extension AccessoryControlDevice { public enum Placement: Sendable {
  case inEar
  case offHead
  case onHead
  case overTheEar
} }
extension AccessoryControlDevice { public struct Capabilities: @unchecked Sendable {
  private var _which = ""
  public static var audioSwitching: AccessoryControlDevice.Capabilities { var it = Capabilities(); it._which = "audioSwitching"; return it }
  public static var placement: AccessoryControlDevice.Capabilities { var it = Capabilities(); it._which = "placement"; return it }
  public static var audioSpatialization: AccessoryControlDevice.Capabilities { var it = Capabilities(); it._which = "audioSpatialization"; return it }
  public static var headTracking: AccessoryControlDevice.Capabilities { var it = Capabilities(); it._which = "headTracking"; return it }
  init() {}
} }
extension AccessoryControlDevice { public struct Configuration: @unchecked Sendable {
  private var _deviceCapabilities: AccessoryControlDevice.Capabilities?; public var deviceCapabilities: AccessoryControlDevice.Capabilities { get { _deviceCapabilities ?? AccessoryControlDevice.Capabilities() } set { _deviceCapabilities = newValue } }
  public var devicePlacement: AccessoryControlDevice.Placement? = nil
  public var primaryAudioSourceDeviceIdentifier: Data? = nil
  public var secondaryAudioSourceDeviceIdentifier: Data? = nil
  public var spatialExtensionDescription: AudioComponentDescription? = nil
  public init(devicePlacement: AccessoryControlDevice.Placement? = nil, deviceCapabilities: AccessoryControlDevice.Capabilities, primaryAudioSourceDeviceIdentifier: Data? = nil, secondaryAudioSourceDeviceIdentifier: Data? = nil) { self.devicePlacement = devicePlacement; self.deviceCapabilities = deviceCapabilities; self.primaryAudioSourceDeviceIdentifier = primaryAudioSourceDeviceIdentifier; self.secondaryAudioSourceDeviceIdentifier = secondaryAudioSourceDeviceIdentifier }
  public init(devicePlacement: AccessoryControlDevice.Placement? = nil, deviceCapabilities: AccessoryControlDevice.Capabilities, primaryAudioSourceDeviceIdentifier: Data? = nil, secondaryAudioSourceDeviceIdentifier: Data? = nil, spatialExtensionDescription: AudioComponentDescription? = nil) { self.devicePlacement = devicePlacement; self.deviceCapabilities = deviceCapabilities; self.primaryAudioSourceDeviceIdentifier = primaryAudioSourceDeviceIdentifier; self.secondaryAudioSourceDeviceIdentifier = secondaryAudioSourceDeviceIdentifier; self.spatialExtensionDescription = spatialExtensionDescription }
  init() {}
} }
extension AccessoryControlDevice { public enum Error: Swift.Error, Sendable {
  case accessoryNotCapable
  case invalidRequest
  case invalidated
  case unknown
} }
open class AudioAccessoryHeadTracking: NSObject, @unchecked Sendable {
  public convenience init(_ a: @escaping () -> any AudioAccessoryHeadTracking.Handler) { self.init() }
}
extension AudioAccessoryHeadTracking { public protocol Handler {
  func activate(for a: AudioAccessoryHeadTracking.Session)
  func invalidate()
  func headTrackingStateDidChange(isActive: Bool)
} }
extension AudioAccessoryHeadTracking.Handler {
  public func activate(for a: AudioAccessoryHeadTracking.Session) {  }
  public func invalidate() {  }
  public func headTrackingStateDidChange(isActive: Bool) {  }
}
extension AudioAccessoryHeadTracking { open class Session: NSObject, @unchecked Sendable {
  open var restorationID: String? = nil
  open var isHeadTrackingActive: Bool = false
  open func sendDataToAudioExtension(_ a: Data) throws { throw _unavailable() }
} }
public struct AccessorySensorUpdates: @unchecked Sendable {
  public static var isSupported: Bool { false }
  public init(for a: String) {  }
  init() {}
}
extension AccessorySensorUpdates { public enum StreamError: Swift.Error, Sendable {
  case connectionLost
} }
public enum AudioAccessoryError: Swift.Error, Sendable {
  case invalidDataSize
  case notActivated
}
