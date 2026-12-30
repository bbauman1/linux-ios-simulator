// The names of Apple's AVRouting, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import AVFoundation
import UniformTypeIdentifiers

func _missing<T>(_ what: String = #function) -> T { fatalError("AVRouting: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class AVCustomRoutingController: NSObject, @unchecked Sendable {
  open var authorizedRoutes: [AVCustomDeviceRoute] = []
  public static var authorizedRoutesDidChange: NSNotification.Name { Notification.Name("authorizedRoutesDidChange") }
  open var knownRouteIPs: [AVCustomRoutingPartialIP] = []
  open weak var delegate: (any AVCustomRoutingControllerDelegate)? = nil
  open var customActionItems: [AVCustomRoutingActionItem] = []
  open func invalidateAuthorization(for a: AVCustomDeviceRoute) {  }
  open func isRouteActive(_ a: AVCustomDeviceRoute) -> Bool { false }
  open func setActive(_ a: Bool, for b: AVCustomDeviceRoute) {  }
}
open class AVCustomRoutingPartialIP: NSObject, @unchecked Sendable {
  open var address: Data = Data()
  open var mask: Data = Data()
  public convenience init(address: Data, mask: Data) { self.init(); self.address = address; self.mask = mask }
}
public protocol AVCustomRoutingControllerDelegate: NSObjectProtocol {
  func customRoutingController(_ a: AVCustomRoutingController, handle: AVCustomRoutingEvent, completionHandler: @escaping (Bool) -> Void)
  func customRoutingController(_ a: AVCustomRoutingController, eventDidTimeOut: AVCustomRoutingEvent)
  func customRoutingController(_ a: AVCustomRoutingController, didSelect: AVCustomRoutingActionItem)
}
extension AVCustomRoutingControllerDelegate {
  public func customRoutingController(_ a: AVCustomRoutingController, handle: AVCustomRoutingEvent, completionHandler: @escaping (Bool) -> Void) { completionHandler(false) }
  public func customRoutingController(_ a: AVCustomRoutingController, eventDidTimeOut: AVCustomRoutingEvent) {  }
  public func customRoutingController(_ a: AVCustomRoutingController, didSelect: AVCustomRoutingActionItem) {  }
}
open class AVCustomRoutingEvent: NSObject, @unchecked Sendable {
  private var _route: AVCustomDeviceRoute?; open var route: AVCustomDeviceRoute { get { if let it = _route { return it }; let it: AVCustomDeviceRoute = AVCustomDeviceRoute(); _route = it; return it } set { _route = newValue } }
  open var reason: AVCustomRoutingEventReason = .activate
}
open class AVCustomDeviceRoute: NSObject, @unchecked Sendable {
  open var bluetoothIdentifier: UUID? = nil
}
public enum AVCustomRoutingEventReason: Int, Sendable {
  case activate
  case deactivate
  case reactivate
}
open class AVCustomRoutingActionItem: NSObject, @unchecked Sendable {
  private var _type: UTType?; open var type: UTType { get { if let it = _type { return it }; let it: UTType = .data; _type = it; return it } set { _type = newValue } }
  open var overrideTitle: String? = nil
}
open class AVRoutingPlaybackArbiter: NSObject, @unchecked Sendable {
  open var preferredParticipantForExternalPlayback: (any AVRoutingPlaybackParticipant)? = nil
  open var preferredParticipantForNonMixableAudioRoutes: (any AVRoutingPlaybackParticipant)? = nil
  private static let _shared = AVRoutingPlaybackArbiter()
  public static func shared() -> AVRoutingPlaybackArbiter { _shared }
}
public protocol AVRoutingPlaybackParticipant {
}
