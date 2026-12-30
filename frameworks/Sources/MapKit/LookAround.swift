import CoreLocation
import Foundation

public final class MKLookAroundScene: NSObject, @unchecked Sendable { override init() {} }
/// There are no street pictures, so there is never a scene.
public final class MKLookAroundSceneRequest: NSObject, @unchecked Sendable {
  public let coordinate: CLLocationCoordinate2D?
  public init(coordinate: CLLocationCoordinate2D) { self.coordinate = coordinate }
  public init(mapItem: MKMapItem) { coordinate = mapItem.placemark.coordinate }
  public var scene: MKLookAroundScene? { get async throws { nil } }
  public func cancel() {}
}

open class MKDistanceFormatter: Formatter, @unchecked Sendable {
  public enum Units: UInt, Sendable { case `default`, metric, imperial, imperialWithYards }
  public enum DistanceUnitStyle: UInt, Sendable { case `default`, abbreviated, full }
  open var units = Units.default, unitStyle = DistanceUnitStyle.default, locale: Locale! = .current
  open func string(fromDistance distance: CLLocationDistance) -> String {
    let metric = units == .metric || (units == .default && locale.measurementSystem == .metric), full = unitStyle == .full
    func text(_ value: Double, _ short: String, _ long: String) -> String {
      let number = value.formatted(.number.precision(.fractionLength(0...(value < 10 ? 1 : 0))).locale(locale))
      return number + " " + (full ? long + (number == "1" ? "" : "s") : short)
    }
    if metric { return distance < 1000 ? text((distance / 10).rounded() * 10, "m", "meter") : text(distance / 1000, "km", "kilometer") }
    let feet = distance * 3.28084
    if feet >= 528 { return text(distance / 1609.344, "mi", "mile") }
    let round = (feet / 50).rounded() * 50
    return "\(Int(round)) " + (full ? "feet" : "ft")
  }
  open override func string(for object: Any?) -> String? { (object as? Double).map(string(fromDistance:)) }
}
public enum MKLookAroundBadgePosition: Int, Sendable { case topLeading, topTrailing, bottomTrailing }
