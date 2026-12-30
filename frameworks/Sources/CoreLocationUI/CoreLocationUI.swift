// The names of Apple's CoreLocationUI, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics
import CoreLocation

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreLocationUI: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct LocationButton: @unchecked Sendable {
  public init(_ a: LocationButton.Title?, action: @escaping () -> Void) {  }
  init() {}
}
extension LocationButton { public struct Title: @unchecked Sendable {
  private var _which = ""
  public static var currentLocation: LocationButton.Title { var it = Title(); it._which = "currentLocation"; return it }
  public static var sendCurrentLocation: LocationButton.Title { var it = Title(); it._which = "sendCurrentLocation"; return it }
  public static var sendMyCurrentLocation: LocationButton.Title { var it = Title(); it._which = "sendMyCurrentLocation"; return it }
  public static var shareCurrentLocation: LocationButton.Title { var it = Title(); it._which = "shareCurrentLocation"; return it }
  public static var shareMyCurrentLocation: LocationButton.Title { var it = Title(); it._which = "shareMyCurrentLocation"; return it }
  init() {}
} }
open class CLLocationButton: UIView {
  open var icon: CLLocationButtonIcon = .none
  open var label: CLLocationButtonLabel = .none
  open var cornerRadius: CGFloat = 0
  open var fontSize: CGFloat = 0
}
public enum CLLocationButtonIcon: Int, Sendable {
  case none
  case arrowFilled
  case arrowOutline
}
public enum CLLocationButtonLabel: Int, Sendable {
  case none
  case currentLocation
  case sendCurrentLocation
  case sendMyCurrentLocation
  case shareCurrentLocation
  case shareMyCurrentLocation
}
