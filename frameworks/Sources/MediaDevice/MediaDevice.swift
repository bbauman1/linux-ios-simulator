// The names of Apple's MediaDevice, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import UniformTypeIdentifiers
import Network
import AppIntents

func _missing<T>(_ what: String = #function) -> T { fatalError("MediaDevice: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol MediaDeviceExtension {
  var protocolType: UTType { get }
  var supportsSimultaneousSessions: Bool { get }
  func activateDevice(_ a: MediaOutputDevice, session: MediaOutputSession, for c: MediaOutputDevice.Capabilities)
  func changeVolume(by: Int, for b: MediaOutputDevice)
  func connectUsingPairingCode(_ a: String?, to: MediaOutputDevice, session: MediaOutputSession)
  func deactivateDevice(_ a: MediaOutputDevice, session: MediaOutputSession)
  func isDeviceMuted(_ a: MediaOutputDevice) -> Bool
  func muteDevice(_ a: MediaOutputDevice)
  func sendData(_ a: Data, toApplication: String, session: MediaOutputSession)
  func setVolume(_ a: Float, for b: MediaOutputDevice)
  func startDeviceDiscovery()
  func startSession(_ a: MediaOutputSession, identifier: String?, url: URL)
  func stopDeviceDiscovery()
  func stopSession(_ a: MediaOutputSession)
  func volume(for a: MediaOutputDevice) -> Float
}
extension MediaDeviceExtension {
  public var supportsSimultaneousSessions: Bool { false }
  public func activateDevice(_ a: MediaOutputDevice, session: MediaOutputSession, for c: MediaOutputDevice.Capabilities) {  }
  public func changeVolume(by: Int, for b: MediaOutputDevice) {  }
  public func connectUsingPairingCode(_ a: String?, to: MediaOutputDevice, session: MediaOutputSession) {  }
  public func deactivateDevice(_ a: MediaOutputDevice, session: MediaOutputSession) {  }
  public func isDeviceMuted(_ a: MediaOutputDevice) -> Bool { false }
  public func muteDevice(_ a: MediaOutputDevice) {  }
  public func sendData(_ a: Data, toApplication: String, session: MediaOutputSession) {  }
  public func setVolume(_ a: Float, for b: MediaOutputDevice) {  }
  public func startDeviceDiscovery() {  }
  public func startSession(_ a: MediaOutputSession, identifier: String?, url: URL) {  }
  public func stopDeviceDiscovery() {  }
  public func stopSession(_ a: MediaOutputSession) {  }
  public func volume(for a: MediaOutputDevice) -> Float { 0 }
}
public protocol MediaDeviceExtensionConfiguration {
}
public struct MediaOutputDevice: Hashable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { String(describing: a) == String(describing: b) }; public func hash(into h: inout Hasher) { h.combine(String(describing: self)) }
  public var canGroupWithCurrentlyActivatedDevices: Bool = false
  public var canMute: Bool = false
  private var _capabilities: MediaOutputDevice.Capabilities?; public var capabilities: MediaOutputDevice.Capabilities { get { _capabilities ?? MediaOutputDevice.Capabilities() } set { _capabilities = newValue } }
  public var deviceType: MediaOutputDevice.DeviceType = .desktopComputer
  public var displayName: String = ""
  public var id: UUID = UUID()
  public var networkEndpoints: [NWEndpoint] = []
  public var supportsSimultaneousSessions: Bool = false
  public var volumeControl: MediaOutputDevice.VolumeControl = .none
  init() {}
}
extension MediaOutputDevice { public struct AuthorizationMethod: @unchecked Sendable {
  private var _which = ""
  public static var none: MediaOutputDevice.AuthorizationMethod { var it = AuthorizationMethod(); it._which = "none"; return it }
  public static var password: MediaOutputDevice.AuthorizationMethod { var it = AuthorizationMethod(); it._which = "password"; return it }
  init() {}
  public static func numericCode(length: MediaOutputDevice.AuthorizationMethod.CodeLength) -> MediaOutputDevice.AuthorizationMethod { MediaOutputDevice.AuthorizationMethod() }
} }
extension MediaOutputDevice.AuthorizationMethod { public struct CodeLength: @unchecked Sendable {
  private var _which = ""
  public static var fourCharacter: MediaOutputDevice.AuthorizationMethod.CodeLength { var it = CodeLength(); it._which = "fourCharacter"; return it }
  public static var sixCharacter: MediaOutputDevice.AuthorizationMethod.CodeLength { var it = CodeLength(); it._which = "sixCharacter"; return it }
  init() {}
} }
extension MediaOutputDevice { public struct Capabilities: @unchecked Sendable {
  private var _which = ""
  public static var appLaunch: MediaOutputDevice.Capabilities { var it = Capabilities(); it._which = "appLaunch"; return it }
  public static var realtimeAudioStreaming: MediaOutputDevice.Capabilities { var it = Capabilities(); it._which = "realtimeAudioStreaming"; return it }
  public static var realtimeVideoStreaming: MediaOutputDevice.Capabilities { var it = Capabilities(); it._which = "realtimeVideoStreaming"; return it }
  public static var urlPlayback: MediaOutputDevice.Capabilities { var it = Capabilities(); it._which = "urlPlayback"; return it }
  init() {}
} }
extension MediaOutputDevice { public enum DeviceType: Sendable {
  case desktopComputer
  case hifiSpeaker
  case hifiSpeakerTwo
  case laptopComputer
  case mediaStick
  case tv
  case tvAndHifiSpeaker
  case tvAndMediabox
} }
extension MediaOutputDevice { public enum VolumeControl: Sendable {
  case absolute
  case none
  case relative
} }
open class MediaOutputSession: NSObject, @unchecked Sendable {
  open var id: String = ""
}
open class MediaDeviceRoutingManager: NSObject, @unchecked Sendable {
  open func activatedDevice(_ a: MediaOutputDevice, session: MediaOutputSession) {  }
  open func discoveryFailed(_ a: MediaDeviceError) {  }
  open func failedToActivateDevice(_ a: MediaOutputDevice, session: MediaOutputSession, error: MediaDeviceError) {  }
  open func foundDevice(_ a: MediaOutputDevice) {  }
  open func lostDevice(_ a: MediaOutputDevice) {  }
  open func receiveData(_ a: Data, fromApplication: String, session: MediaOutputSession) {  }
  open func reportQualityMetricsPassed(_ a: Bool, forSession: MediaOutputSession) {  }
  open func requestPairingCode(for a: MediaOutputDevice, session: MediaOutputSession, reason: LocalizedStringResource, authorizationMethod: MediaOutputDevice.AuthorizationMethod) {  }
  open func sessionFailed(_ a: MediaOutputSession, error: MediaDeviceError) {  }
  open func started<T>(application: String? = nil, playbackControl: T, session: MediaOutputSession) {  }
  open func updateDevices(_ a: [MediaOutputDevice]) {  }
  open func volumeChanged(for a: MediaOutputDevice) {  }
  public static func routingManager(for a: any MediaDeviceExtension) -> MediaDeviceRoutingManager { MediaDeviceRoutingManager() }
}
public protocol RealtimeSampleHandling {
  func startRealtimeSampleDelivery(session: MediaOutputSession)
  func stopRealtimeSampleDelivery(session: MediaOutputSession)
}
extension RealtimeSampleHandling {
  public func startRealtimeSampleDelivery(session: MediaOutputSession) {  }
  public func stopRealtimeSampleDelivery(session: MediaOutputSession) {  }
}
public struct MediaDeviceError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "MediaDeviceErrorDomain" }
  public var errorUserInfo: [String: Any] { userInfo }
}
extension MediaDeviceError { public enum Code: Sendable {
  case authorizationFailed
  case connectionFailed
  case deviceInUse
  case discoveryFailed
  case sessionFailed
} }
