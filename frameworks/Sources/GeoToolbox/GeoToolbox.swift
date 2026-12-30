// A place described in ways that any map service understands: an address, a coordinate, a name, the ids of services.
import CoreLocation
@_exported import Foundation
import MapKit

public struct PlaceDescriptor: Hashable, Codable, CustomStringConvertible, @unchecked Sendable {
  public enum PlaceRepresentation: Hashable, Codable, @unchecked Sendable {
    case address(String), coordinate(CLLocationCoordinate2D), deviceLocation(CLLocation)
    private var parts: (String?, [Double]) {
      switch self {
      case .address(let text): (text, [])
      case .coordinate(let at): (nil, [at.latitude, at.longitude])
      case .deviceLocation(let at): (nil, [at.coordinate.latitude, at.coordinate.longitude, at.altitude, at.horizontalAccuracy, at.verticalAccuracy, at.timestamp.timeIntervalSinceReferenceDate])
      }
    }
    public static func == (a: Self, b: Self) -> Bool { a.parts == b.parts }
    public func hash(into hasher: inout Hasher) { hasher.combine(parts.0); hasher.combine(parts.1) }
    private enum Key: CodingKey { case address, numbers }
    public func encode(to encoder: any Encoder) throws { var all = encoder.container(keyedBy: Key.self); try all.encodeIfPresent(parts.0, forKey: .address); try all.encode(parts.1, forKey: .numbers) }
    public init(from decoder: any Decoder) throws {
      let all = try decoder.container(keyedBy: Key.self), n = try all.decode([Double].self, forKey: .numbers)
      if let text = try all.decodeIfPresent(String.self, forKey: .address) { self = .address(text); return }
      guard n.count >= 2 else { throw DecodingError.dataCorruptedError(forKey: .numbers, in: all, debugDescription: "No place") }
      let at = CLLocationCoordinate2D(latitude: n[0], longitude: n[1])
      self = n.count < 6 ? .coordinate(at) : .deviceLocation(CLLocation(coordinate: at, altitude: n[2], horizontalAccuracy: n[3], verticalAccuracy: n[4], timestamp: Date(timeIntervalSinceReferenceDate: n[5])))
    }
  }
  public enum SupportingPlaceRepresentation: Hashable, Codable, Sendable {
    /// Ids by the bundle identifier of their service, such as "com.apple.MapKit".
    case serviceIdentifiers([String: String])
  }

  public let commonName: String?, representations: [PlaceRepresentation], supportingRepresentations: [SupportingPlaceRepresentation]
  public init(representations: [PlaceRepresentation], commonName: String? = nil, supportingRepresentations: [SupportingPlaceRepresentation] = []) {
    self.representations = representations; self.commonName = commonName; self.supportingRepresentations = supportingRepresentations
  }
  public init?(item: MKMapItem) {
    let at = item.placemark.coordinate, text = item.placemark.title.flatMap { $0.isEmpty ? nil : $0 }
    guard CLLocationCoordinate2DIsValid(at) || text != nil else { return nil }
    self.init(representations: (CLLocationCoordinate2DIsValid(at) ? [.coordinate(at)] : []) + (text.map { [.address($0)] } ?? []), commonName: item.name,
              supportingRepresentations: item.identifier.map { [.serviceIdentifiers(["com.apple.MapKit": $0.rawValue])] } ?? [])
  }
  public var address: String? { representations.lazy.compactMap { if case .address(let text) = $0 { text } else { nil } }.first }
  public var coordinate: CLLocationCoordinate2D? { representations.lazy.compactMap { switch $0 { case .coordinate(let at): at; case .deviceLocation(let at): at.coordinate; default: nil } }.first }
  public func serviceIdentifier(for service: String) -> String? { supportingRepresentations.lazy.compactMap { if case .serviceIdentifiers(let all) = $0 { all[service] } else { nil } }.first }
  public var description: String { [commonName, address, coordinate.map { "\($0.latitude), \($0.longitude)" }].compactMap { $0 }.joined(separator: ", ") }
}
