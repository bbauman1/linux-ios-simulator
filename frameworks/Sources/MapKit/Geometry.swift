@_exported import CoreLocation
import CoreGraphics
@_exported import Foundation

// Places on a map. Map points are the Mercator projection that Apple documents: the world is 2^28 points wide.

public struct MKCoordinateSpan: Sendable {
  public var latitudeDelta: CLLocationDegrees, longitudeDelta: CLLocationDegrees
  public init() { latitudeDelta = 0; longitudeDelta = 0 }
  public init(latitudeDelta: CLLocationDegrees, longitudeDelta: CLLocationDegrees) { self.latitudeDelta = latitudeDelta; self.longitudeDelta = longitudeDelta }
}
public func MKCoordinateSpanMake(_ latitudeDelta: CLLocationDegrees, _ longitudeDelta: CLLocationDegrees) -> MKCoordinateSpan { .init(latitudeDelta: latitudeDelta, longitudeDelta: longitudeDelta) }

public struct MKCoordinateRegion: Sendable {
  public var center: CLLocationCoordinate2D, span: MKCoordinateSpan
  public init() { center = .init(); span = .init() }
  public init(center: CLLocationCoordinate2D, span: MKCoordinateSpan) { self.center = center; self.span = span }
  public init(center: CLLocationCoordinate2D, latitudinalMeters: CLLocationDistance, longitudinalMeters: CLLocationDistance) {
    let degree = 111_194.9266  // meters
    self.init(center: center, span: .init(latitudeDelta: latitudinalMeters / degree,
                                          longitudeDelta: longitudinalMeters / (degree * max(0.01, cos(center.latitude * .pi / 180)))))
  }
  public init(_ rect: MKMapRect) {
    let top = MKMapPoint(x: rect.minX, y: rect.minY).coordinate, bottom = MKMapPoint(x: rect.maxX, y: rect.maxY).coordinate
    self.init(center: MKMapPoint(x: rect.midX, y: rect.midY).coordinate,
              span: .init(latitudeDelta: top.latitude - bottom.latitude, longitudeDelta: rect.width / MKMapSize.world.width * 360))
  }
  @_spi(SwiftUI) public var mapRect: MKMapRect {
    let half = span.latitudeDelta / 2
    let top = MKMapPoint(.init(latitude: center.latitude + half, longitude: center.longitude)).y
    let bottom = MKMapPoint(.init(latitude: center.latitude - half, longitude: center.longitude)).y
    let width = span.longitudeDelta / 360 * MKMapSize.world.width
    return MKMapRect(x: MKMapPoint(center).x - width / 2, y: top, width: width, height: bottom - top)
  }
}
public func MKCoordinateRegionMake(_ center: CLLocationCoordinate2D, _ span: MKCoordinateSpan) -> MKCoordinateRegion { .init(center: center, span: span) }
public func MKCoordinateRegionMakeWithDistance(_ center: CLLocationCoordinate2D, _ latitudinal: CLLocationDistance, _ longitudinal: CLLocationDistance) -> MKCoordinateRegion {
  .init(center: center, latitudinalMeters: latitudinal, longitudinalMeters: longitudinal)
}
public func MKCoordinateRegionForMapRect(_ rect: MKMapRect) -> MKCoordinateRegion { .init(rect) }

public struct MKMapPoint: Hashable, Sendable {
  public var x: Double, y: Double
  public init() { x = 0; y = 0 }
  public init(x: Double, y: Double) { self.x = x; self.y = y }
  public init(_ coordinate: CLLocationCoordinate2D) {
    let size = MKMapSize.world.width, s = sin(min(max(coordinate.latitude, -85.05112878), 85.05112878) * .pi / 180)
    x = (coordinate.longitude + 180) / 360 * size
    y = (0.5 - log((1 + s) / (1 - s)) / (4 * .pi)) * size
  }
  public var coordinate: CLLocationCoordinate2D {
    let size = MKMapSize.world.width
    return .init(latitude: atan(sinh(.pi * (1 - 2 * y / size))) * 180 / .pi, longitude: x / size * 360 - 180)
  }
  public func distance(to point: MKMapPoint) -> CLLocationDistance {
    let a = coordinate, b = point.coordinate
    return CLLocation(latitude: a.latitude, longitude: a.longitude).distance(from: CLLocation(latitude: b.latitude, longitude: b.longitude))
  }
}
public func MKMapPointForCoordinate(_ coordinate: CLLocationCoordinate2D) -> MKMapPoint { .init(coordinate) }
public func MKMetersPerMapPointAtLatitude(_ latitude: CLLocationDegrees) -> CLLocationDistance { 40_075_016.68 * cos(latitude * .pi / 180) / MKMapSize.world.width }
public func MKMapPointsPerMeterAtLatitude(_ latitude: CLLocationDegrees) -> Double { 1 / MKMetersPerMapPointAtLatitude(latitude) }

public struct MKMapSize: Hashable, Sendable {
  public var width: Double, height: Double
  public init() { width = 0; height = 0 }
  public init(width: Double, height: Double) { self.width = width; self.height = height }
  public static let world = MKMapSize(width: 268_435_456, height: 268_435_456)
}

public struct MKMapRect: Hashable, Sendable {
  public var origin: MKMapPoint, size: MKMapSize
  public init() { origin = .init(); size = .init() }
  public init(origin: MKMapPoint, size: MKMapSize) { self.origin = origin; self.size = size }
  public init(x: Double, y: Double, width: Double, height: Double) { self.init(origin: .init(x: x, y: y), size: .init(width: width, height: height)) }
  public static let world = MKMapRect(origin: .init(), size: .world)
  public static let null = MKMapRect(x: .infinity, y: .infinity, width: 0, height: 0)
  public var minX: Double { origin.x }
  public var minY: Double { origin.y }
  public var midX: Double { origin.x + size.width / 2 }
  public var midY: Double { origin.y + size.height / 2 }
  public var maxX: Double { origin.x + size.width }
  public var maxY: Double { origin.y + size.height }
  public var width: Double { size.width }
  public var height: Double { size.height }
  public var isNull: Bool { origin.x == .infinity }
  public var isEmpty: Bool { isNull || width <= 0 || height <= 0 }
  public func union(_ other: MKMapRect) -> MKMapRect {
    if isNull { return other }
    if other.isNull { return self }
    let x = min(minX, other.minX), y = min(minY, other.minY)
    return .init(x: x, y: y, width: max(maxX, other.maxX) - x, height: max(maxY, other.maxY) - y)
  }
  public func intersection(_ other: MKMapRect) -> MKMapRect {
    let x = max(minX, other.minX), y = max(minY, other.minY), right = min(maxX, other.maxX), bottom = min(maxY, other.maxY)
    return isNull || other.isNull || right < x || bottom < y ? .null : .init(x: x, y: y, width: right - x, height: bottom - y)
  }
  public func intersects(_ other: MKMapRect) -> Bool { !intersection(other).isEmpty }
  public func insetBy(dx: Double, dy: Double) -> MKMapRect { .init(x: minX + dx, y: minY + dy, width: width - 2 * dx, height: height - 2 * dy) }
  public func offsetBy(dx: Double, dy: Double) -> MKMapRect { .init(x: minX + dx, y: minY + dy, width: width, height: height) }
  public func contains(_ point: MKMapPoint) -> Bool { point.x >= minX && point.x < maxX && point.y >= minY && point.y < maxY }
  public func contains(_ rect: MKMapRect) -> Bool { !rect.isNull && union(rect) == self }

  /// Around these places, with some room, and never closer than a few streets.
  @_spi(SwiftUI) public static func around(_ places: [CLLocationCoordinate2D]) -> MKMapRect {
    let points = places.map(MKMapPoint.init)
    guard let first = points.first else { return .null }
    let rect = points.reduce(MKMapRect(origin: first, size: .init())) { $0.union(.init(origin: $1, size: .init())) }
    let room = max(max(rect.width, rect.height) * 0.25, 1000 * MKMapPointsPerMeterAtLatitude(first.coordinate.latitude))
    return rect.insetBy(dx: -room, dy: -room)
  }
}

/// How a part of the world fills a view.
@_spi(SwiftUI) public struct Projection {
  public var rect: MKMapRect  // what is visible
  public var size: CGSize

  /// Shows all of `wanted`, in the middle.
  public init(_ wanted: MKMapRect, in size: CGSize) {
    self.size = size
    guard size.width > 0, size.height > 0, !wanted.isNull else { rect = wanted; return }
    var scale = max(max(wanted.width, 1) / size.width, max(wanted.height, 1) / size.height)  // map points for each point
    scale = min(scale, MKMapSize.world.width / max(size.width, size.height) * 1.5)
    rect = .init(x: wanted.midX - size.width * scale / 2, y: wanted.midY - size.height * scale / 2, width: size.width * scale, height: size.height * scale)
  }
  public var scale: Double { rect.width / max(size.width, 1) }
  public func point(_ coordinate: CLLocationCoordinate2D) -> CGPoint { point(MKMapPoint(coordinate)) }
  public func point(_ p: MKMapPoint) -> CGPoint { .init(x: (p.x - rect.minX) / scale, y: (p.y - rect.minY) / scale) }
  public func coordinate(_ p: CGPoint) -> CLLocationCoordinate2D { MKMapPoint(x: rect.minX + p.x * scale, y: rect.minY + p.y * scale).coordinate }
  public func moved(by offset: CGSize) -> MKMapRect { rect.offsetBy(dx: -offset.width * scale, dy: -offset.height * scale) }
  public func zoomed(by factor: Double, at p: CGPoint) -> MKMapRect {
    let fixed = MKMapPoint(x: rect.minX + p.x * scale, y: rect.minY + p.y * scale)
    return .init(x: fixed.x - (fixed.x - rect.minX) / factor, y: fixed.y - (fixed.y - rect.minY) / factor, width: rect.width / factor, height: rect.height / factor)
  }

  /// There are no map pictures, so the map shows lines of latitude and longitude, at a round distance.
  public func grid() -> (vertical: [CGFloat], horizontal: [CGFloat]) {
    guard size.width > 0, size.height > 0, rect.width > 0, rect.width.isFinite else { return ([], []) }
    let across = rect.width / MKMapSize.world.width * 360
    let step = [30, 10, 5, 2, 1].first { across / $0 >= 4 } ?? pow(10, (log10(across / 4)).rounded(.down))
    let west = MKMapPoint(x: rect.minX, y: rect.midY).coordinate.longitude, north = coordinate(.zero).latitude
    let south = coordinate(.init(x: 0, y: size.height)).latitude
    let columns = stride(from: (west / step).rounded(.up), through: ((west + across) / step).rounded(.down), by: 1).prefix(200)
    let rows = stride(from: (south / step).rounded(.up), through: (north / step).rounded(.down), by: 1).prefix(200)
    return (columns.map { point(.init(latitude: 0, longitude: $0 * step)).x }, rows.map { point(.init(latitude: $0 * step, longitude: 0)).y })
  }
}
