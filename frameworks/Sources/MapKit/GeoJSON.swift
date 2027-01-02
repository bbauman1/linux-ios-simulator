import CoreLocation
import Foundation

/// What MKGeoJSONDecoder finds: features, and shapes outside of features.
public protocol MKGeoJSONObject: NSObjectProtocol {}
extension MKShape: MKGeoJSONObject {}
/*@objc(MKGeoJSONFeature)*/ /*@objcMembers*/ public final class MKGeoJSONFeature: NSObject, MKGeoJSONObject, @unchecked Sendable {
  public let identifier: String?, properties: Data?, geometry: [any MKShape & MKGeoJSONObject]
  init(identifier: String?, properties: Data?, geometry: [any MKShape & MKGeoJSONObject]) { self.identifier = identifier; self.properties = properties; self.geometry = geometry }
}
/// Several points as one shape.
/*@objc(MKMultiPointShape)*/ /*@objcMembers*/ open class MKMultiPointShape: MKMultiPoint, MKAnnotation, @unchecked Sendable {}

/*@objc(MKGeoJSONDecoder)*/ /*@objcMembers*/ public final class MKGeoJSONDecoder: NSObject {
  public override init() {}
  public func decode(_ data: Data) throws -> [any MKGeoJSONObject] {
    guard let object = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) else { throw MKError(.decodingFailed) }
    if let list = object as? [Any] { return try list.flatMap(self.object) }
    return try self.object(object)
  }
  private func object(_ value: Any) throws -> [any MKGeoJSONObject] {
    guard let json = value as? [String: Any], let type = json["type"] as? String else { throw MKError(.decodingFailed) }
    switch type {
    case "FeatureCollection": return try (json["features"] as? [Any] ?? []).flatMap(object)
    case "Feature":
      let properties = json["properties"].flatMap { $0 is NSNull ? nil : try? JSONSerialization.data(withJSONObject: $0) }
      let identifier = json["id"].flatMap { $0 is NSNull ? nil : "\($0)" }
      let geometry = json["geometry"].flatMap { $0 is NSNull ? nil : $0 }
      return [MKGeoJSONFeature(identifier: identifier, properties: properties, geometry: try geometry.map(shapes) ?? [])]
    default: return try shapes(json)
    }
  }
  private func shapes(_ value: Any) throws -> [MKShape] {
    guard let json = value as? [String: Any], let type = json["type"] as? String else { throw MKError(.decodingFailed) }
    if type == "GeometryCollection" { return try (json["geometries"] as? [Any] ?? []).flatMap(shapes) }
    guard let c = json["coordinates"] else { throw MKError(.decodingFailed) }
    switch type {
    case "Point": return [MKPointAnnotation(coordinate: try place(c))]
    case "MultiPoint": return [MKMultiPointShape(coordinates: try line(c))]
    case "LineString": return [MKPolyline(coordinates: try line(c))]
    case "MultiLineString": return [MKMultiPolyline(try list(c).map { MKPolyline(coordinates: try line($0)) })]
    case "Polygon": return [try polygon(c)]
    case "MultiPolygon": return [MKMultiPolygon(try list(c).map(polygon))]
    default: throw MKError(.decodingFailed)
    }
  }
  private func list(_ value: Any) throws -> [Any] { guard let list = value as? [Any] else { throw MKError(.decodingFailed) }; return list }
  private func place(_ value: Any) throws -> CLLocationCoordinate2D {
    let numbers = try list(value).compactMap { ($0 as? NSNumber)?.doubleValue }
    guard numbers.count >= 2 else { throw MKError(.decodingFailed) }
    return .init(latitude: numbers[1], longitude: numbers[0])
  }
  private func line(_ value: Any) throws -> [CLLocationCoordinate2D] { try list(value).map(place) }
  private func polygon(_ value: Any) throws -> MKPolygon {
    let rings = try list(value).map(line)
    guard let outside = rings.first else { throw MKError(.decodingFailed) }
    return MKPolygon(coordinates: outside, interiorPolygons: rings.count > 1 ? rings.dropFirst().map { MKPolygon(coordinates: $0) } : nil)
  }
}
