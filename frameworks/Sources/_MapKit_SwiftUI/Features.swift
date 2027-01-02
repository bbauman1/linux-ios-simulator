import CoreLocation
@_spi(SwiftUI) import MapKit
import SwiftUI

// The map's own places: a café, a city, a lake.

public struct MapFeature: Hashable, Sendable {
  public enum FeatureKind: Hashable, Sendable { case pointOfInterest, territory, physicalFeature }
  let spot: Spot
  init(_ spot: Spot) { self.spot = spot }
  public var kind: FeatureKind? { spot.kind == .pointOfInterest ? .pointOfInterest : spot.kind == .territory ? .territory : .physicalFeature }
  public var title: String? { spot.name }
  public var coordinate: CLLocationCoordinate2D { spot.coordinate }
  public var pointOfInterestCategory: MKPointOfInterestCategory? { spot.pointOfInterestCategory }
  public var image: Image? { spot.kind == .pointOfInterest ? Image(systemName: spot.symbol) : nil }
  public var backgroundColor: Color? {
    guard spot.kind == .pointOfInterest else { return nil }
    return Color(red: Double(spot.color >> 16 & 255) / 255, green: Double(spot.color >> 8 & 255) / 255, blue: Double(spot.color & 255) / 255)
  }
  /// The picture may be drawn again, with the name elsewhere. The place stays the same.
  public static func == (a: Self, b: Self) -> Bool { a.spot.name == b.spot.name && a.spot.latitude == b.spot.latitude && a.spot.longitude == b.spot.longitude }
  public func hash(into hasher: inout Hasher) { hasher.combine(spot.name); hasher.combine(spot.latitude) }
}
extension MKMapItemRequest { public convenience init(feature: MapFeature) { self.init(spot: feature.spot) } }

/// Either a tag of the app or a place of the map.
public struct MapSelection<SelectionValue: Hashable>: Hashable {
  public let value: SelectionValue?, feature: MapFeature?
  public init(_ value: SelectionValue) { self.value = value; feature = nil }
  public init(_ feature: MapFeature) { value = nil; self.feature = feature }
}
extension MapSelection: Sendable where SelectionValue: Sendable {}
protocol _FeatureSelecting { init?(key: AnyHashable); var key: AnyHashable { get } }
extension MapSelection: _FeatureSelecting {
  init?(key: AnyHashable) { if let feature = key.base as? MapFeature { self.init(feature) } else if let value = key.base as? SelectionValue { self.init(value) } else if let same = key.base as? Self { self = same } else { return nil } }
  var key: AnyHashable { feature.map { AnyHashable($0) } ?? AnyHashable(value!) }
}
/// Tags are compared as they are, whatever wraps them in the app's selection.
func _key<V: Hashable>(_ value: V) -> AnyHashable { (value as? any _FeatureSelecting)?.key ?? AnyHashable(value) }
func _value<V: Hashable>(_ key: AnyHashable) -> V? { key.base as? V ?? (V.self as? any _FeatureSelecting.Type)?.init(key: key) as? V }
func _tagged<V: Hashable>(_ marks: [_MapMark], for type: V.Type) -> [_MapMark] {
  marks.map { var mark = $0; if mark.tag == nil { mark.tag = mark.ids.first { (_value($0) as V?) != nil } }; return mark }
}

private struct DisabledKey: EnvironmentKey { static var defaultValue: (MapFeature) -> Bool { { _ in false } } }
extension EnvironmentValues { var mapFeatureIsDisabled: (MapFeature) -> Bool { get { self[DisabledKey.self] } set { self[DisabledKey.self] = newValue } } }
extension View {
  public func mapFeatureSelectionDisabled(_ disabled: @escaping (MapFeature) -> Bool = { _ in true }) -> some View { environment(\.mapFeatureIsDisabled, disabled) }
}
