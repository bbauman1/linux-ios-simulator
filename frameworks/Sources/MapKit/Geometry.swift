@_exported import CoreLocation
import CoreGraphics
@_exported import Foundation

/// The earth is a little flat (WGS 84), so a degree or a map point is a different way to the north than to the east.
enum Earth {
  static let radius = 6_378_137.0, flatness = 0.00669437999014
  private static func bend(_ latitude: Double) -> Double { let s = sin(latitude * .pi / 180); return 1 - flatness * s * s }
  /// Of the circle of latitude.
  static func acrossRadius(_ latitude: Double) -> Double { radius / bend(latitude).squareRoot() * cos(latitude * .pi / 180) }
  /// Of the bend from north to south.
  static func alongRadius(_ latitude: Double) -> Double { radius * (1 - flatness) / pow(bend(latitude), 1.5) }
  /// Meters for a map point from north to south, by which cameras measure how far away they are.
  static func metersAlong(_ latitude: Double) -> Double { 2 * .pi * alongRadius(latitude) * cos(latitude * .pi / 180) / MKMapSize.world.width }
}

// Places on a map. Map points are the Mercator projection that Apple documents: the world is 2^28 points wide.

// Methods for Objective-C can only have structures that are C's, so there compiler/overlay/objc/MapKit.h declares the five below.
#if !SIM_OBJC_RUNTIME
public struct MKCoordinateSpan: Sendable {
  public var latitudeDelta: CLLocationDegrees, longitudeDelta: CLLocationDegrees
  public init() { latitudeDelta = 0; longitudeDelta = 0 }
  public init(latitudeDelta: CLLocationDegrees, longitudeDelta: CLLocationDegrees) { self.latitudeDelta = latitudeDelta; self.longitudeDelta = longitudeDelta }
}
public struct MKCoordinateRegion: Sendable {
  public var center: CLLocationCoordinate2D, span: MKCoordinateSpan
  public init() { center = .init(); span = .init() }
  public init(center: CLLocationCoordinate2D, span: MKCoordinateSpan) { self.center = center; self.span = span }
}
public struct MKMapPoint: Sendable {
  public var x: Double, y: Double
  public init() { x = 0; y = 0 }
  public init(x: Double, y: Double) { self.x = x; self.y = y }
}
public struct MKMapSize: Sendable {
  public var width: Double, height: Double
  public init() { width = 0; height = 0 }
  public init(width: Double, height: Double) { self.width = width; self.height = height }
}
public struct MKMapRect: Sendable {
  public var origin: MKMapPoint, size: MKMapSize
  public init() { origin = .init(); size = .init() }
  public init(origin: MKMapPoint, size: MKMapSize) { self.origin = origin; self.size = size }
}
#endif
public func MKCoordinateSpanMake(_ latitudeDelta: CLLocationDegrees, _ longitudeDelta: CLLocationDegrees) -> MKCoordinateSpan { .init(latitudeDelta: latitudeDelta, longitudeDelta: longitudeDelta) }

extension MKCoordinateRegion {
  public init(center: CLLocationCoordinate2D, latitudinalMeters: CLLocationDistance, longitudinalMeters: CLLocationDistance) {
    let turn = 180 / Double.pi
    self.init(center: center, span: .init(latitudeDelta: latitudinalMeters / Earth.alongRadius(center.latitude) * turn,
                                          longitudeDelta: longitudinalMeters / max(Earth.acrossRadius(center.latitude), 60_000) * turn))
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

extension MKMapPoint: Hashable {
  public static func == (a: MKMapPoint, b: MKMapPoint) -> Bool { a.x == b.x && a.y == b.y }
  public func hash(into hasher: inout Hasher) { hasher.combine(x); hasher.combine(y) }
  public init(_ coordinate: CLLocationCoordinate2D) {
    let size = MKMapSize.world.width, s = sin(min(max(coordinate.latitude, -85.05112878), 85.05112878) * .pi / 180)
    self.init(x: (coordinate.longitude + 180) / 360 * size, y: (0.5 - log((1 + s) / (1 - s)) / (4 * .pi)) * size)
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
public func MKMetersPerMapPointAtLatitude(_ latitude: CLLocationDegrees) -> CLLocationDistance { 2 * .pi * Earth.acrossRadius(latitude) / MKMapSize.world.width }
public func MKMapPointsPerMeterAtLatitude(_ latitude: CLLocationDegrees) -> Double { 1 / MKMetersPerMapPointAtLatitude(latitude) }

extension MKMapSize: Hashable {
  public static func == (a: MKMapSize, b: MKMapSize) -> Bool { a.width == b.width && a.height == b.height }
  public func hash(into hasher: inout Hasher) { hasher.combine(width); hasher.combine(height) }
  public static let world = MKMapSize(width: 268_435_456, height: 268_435_456)
}

extension MKMapRect: Hashable {
  public static func == (a: MKMapRect, b: MKMapRect) -> Bool { a.origin == b.origin && a.size == b.size }
  public func hash(into hasher: inout Hasher) { hasher.combine(origin); hasher.combine(size) }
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
  /// Whether it reaches over the edge of the world, where the other side begins.
  public var spans180thMeridian: Bool { !isNull && (minX < 0 || maxX > MKMapSize.world.width) }
  /// What reaches over the edge, moved to the other side of the world.
  public var remainder: MKMapRect {
    let world = MKMapSize.world.width
    if isNull { return .null }
    if minX < 0 { return .init(x: minX + world, y: minY, width: min(maxX, 0) - minX, height: height) }
    if maxX > world { let x = max(minX, world); return .init(x: x - world, y: minY, width: maxX - x, height: height) }
    return .null
  }
  public func divided(atDistance distance: Double, from edge: CGRectEdge) -> (slice: MKMapRect, remainder: MKMapRect) {
    let x = min(max(distance, 0), width), y = min(max(distance, 0), height)
    let left = MKMapRect(x: minX, y: minY, width: edge == .maxXEdge ? width - x : x, height: height), right = MKMapRect(x: left.maxX, y: minY, width: width - left.width, height: height)
    let top = MKMapRect(x: minX, y: minY, width: width, height: edge == .maxYEdge ? height - y : y), bottom = MKMapRect(x: minX, y: top.maxY, width: width, height: height - top.height)
    switch edge {
    case .minXEdge: return (left, right)
    case .maxXEdge: return (right, left)
    case .minYEdge: return (top, bottom)
    case .maxYEdge: return (bottom, top)
    }
  }

  /// Around these places, with some room, and never closer than a few streets.
  @_spi(SwiftUI) public static func around(_ places: [CLLocationCoordinate2D], room share: Double = 0.25) -> MKMapRect {
    let points = places.map(MKMapPoint.init)
    guard let first = points.first else { return .null }
    let rect = points.reduce(MKMapRect(origin: first, size: .init())) { $0.union(.init(origin: $1, size: .init())) }
    let extent = max(rect.width, rect.height), least = (places.count > 1 ? 600 : 2000) * MKMapPointsPerMeterAtLatitude(first.coordinate.latitude)
    let room = max(extent * share, (least - extent) / 2)
    return rect.insetBy(dx: -room, dy: -room)
  }
}

// The older functions for the same
public func MKMapPointMake(_ x: Double, _ y: Double) -> MKMapPoint { .init(x: x, y: y) }
public func MKMapSizeMake(_ width: Double, _ height: Double) -> MKMapSize { .init(width: width, height: height) }
public func MKMapRectMake(_ x: Double, _ y: Double, _ width: Double, _ height: Double) -> MKMapRect { .init(x: x, y: y, width: width, height: height) }
public func MKMapPointEqualToPoint(_ a: MKMapPoint, _ b: MKMapPoint) -> Bool { a == b }
public func MKMapSizeEqualToSize(_ a: MKMapSize, _ b: MKMapSize) -> Bool { a == b }
public func MKMapRectEqualToRect(_ a: MKMapRect, _ b: MKMapRect) -> Bool { a == b }
public func MKMapRectIsNull(_ r: MKMapRect) -> Bool { r.isNull }
public func MKMapRectIsEmpty(_ r: MKMapRect) -> Bool { r.isEmpty }
public func MKMapRectGetMinX(_ r: MKMapRect) -> Double { r.minX }
public func MKMapRectGetMidX(_ r: MKMapRect) -> Double { r.midX }
public func MKMapRectGetMaxX(_ r: MKMapRect) -> Double { r.maxX }
public func MKMapRectGetMinY(_ r: MKMapRect) -> Double { r.minY }
public func MKMapRectGetMidY(_ r: MKMapRect) -> Double { r.midY }
public func MKMapRectGetMaxY(_ r: MKMapRect) -> Double { r.maxY }
public func MKMapRectGetWidth(_ r: MKMapRect) -> Double { r.width }
public func MKMapRectGetHeight(_ r: MKMapRect) -> Double { r.height }
public func MKMapRectUnion(_ a: MKMapRect, _ b: MKMapRect) -> MKMapRect { a.union(b) }
public func MKMapRectIntersection(_ a: MKMapRect, _ b: MKMapRect) -> MKMapRect { a.intersection(b) }
public func MKMapRectInset(_ r: MKMapRect, _ dx: Double, _ dy: Double) -> MKMapRect { r.insetBy(dx: dx, dy: dy) }
public func MKMapRectOffset(_ r: MKMapRect, _ dx: Double, _ dy: Double) -> MKMapRect { r.offsetBy(dx: dx, dy: dy) }
public func MKMapRectContainsPoint(_ r: MKMapRect, _ point: MKMapPoint) -> Bool { r.contains(point) }
public func MKMapRectContainsRect(_ a: MKMapRect, _ b: MKMapRect) -> Bool { a.contains(b) }
public func MKMapRectIntersectsRect(_ a: MKMapRect, _ b: MKMapRect) -> Bool { a.intersects(b) }
public func MKMapRectSpans180thMeridian(_ r: MKMapRect) -> Bool { r.spans180thMeridian }
public func MKMapRectRemainder(_ r: MKMapRect) -> MKMapRect { r.remainder }

/// How a part of the world fills a view: what is in the middle, how large it is, and how the map is turned and tilted.
@_spi(SwiftUI) public struct Projection: Hashable, Sendable {
  public var size: CGSize, center: MKMapPoint
  /// Map points for each point, in the middle.
  public var scale: Double
  /// The direction that is up, in degrees, and how far the map leans back.
  public private(set) var heading: Double, pitch: Double
  /// How far the eye is from the middle, in points.
  public var eye: Double
  private var turn = SIMD2(1.0, 0.0), lean = SIMD2(1.0, 0.0)  // cosine and sine
  /// The distance of a camera, for a height of 1. Apple's camera sees 30 degrees from top to bottom.
  public static let distance = 0.5 / tan(.pi / 12)
  /// The map goes no smaller than a world that just fits between the camera and the ground, but always fills the view from side to side.
  static func most(_ size: CGSize) -> Double { MKMapSize.world.width / max(size.height * distance, size.width, 1) }

  /// Shows all of `wanted`, in the middle.
  public init(_ wanted: MKMapRect, in size: CGSize, heading: Double = 0, pitch: Double = 0) {
    var scale = 1.0
    if size.width > 0, size.height > 0, !wanted.isNull {
      scale = max(max(wanted.width, 1) / size.width, max(wanted.height, 1) / size.height)
      scale = min(scale, Self.most(size))
    }
    self.init(center: wanted.isNull ? MKMapPoint(x: MKMapSize.world.width / 2, y: MKMapSize.world.height / 2) : .init(x: wanted.midX, y: wanted.midY), scale: scale, size: size, heading: heading, pitch: pitch)
  }
  public init(center: MKMapPoint, scale: Double, size: CGSize, heading: Double = 0, pitch: Double = 0) {
    self.center = center; self.size = size; self.scale = min(max(scale, 0.05), 4_000_000)
    self.heading = heading; self.pitch = pitch; eye = size.height * Self.distance
    set(heading: heading, pitch: pitch)
  }
  /// Seen from a camera, `meters` away.
  public init(lookingAt place: CLLocationCoordinate2D, from meters: Double, in size: CGSize, heading: Double = 0, pitch: Double = 0) {
    self.init(center: .init(place), scale: meters / Self.distance / max(size.height, 1) / Earth.metersAlong(min(max(place.latitude, -85), 85)), size: size, heading: heading, pitch: pitch)
  }
  public mutating func set(heading: Double, pitch: Double) {
    self.heading = heading - (heading / 360).rounded(.down) * 360; self.pitch = min(max(pitch, 0), 70)
    turn = SIMD2(cos(self.heading * .pi / 180), sin(self.heading * .pi / 180)); lean = SIMD2(cos(self.pitch * .pi / 180), sin(self.pitch * .pi / 180))
    if self.heading == 0 { turn = SIMD2(1, 0) }
  }
  public var meters: Double { scale * size.height * Self.distance * Earth.metersAlong(center.coordinate.latitude) }
  /// As the levels of map servers count, whose world at level 0 is 512 points wide.
  public var zoom: Double { log2(MKMapSize.world.width / scale / 512) }
  /// What shows, around the middle of the view.
  public var region: MKCoordinateRegion { var region = MKCoordinateRegion(bounds); region.center = center.coordinate; return region }
  /// What shows when the map isn't turned.
  public var rect: MKMapRect { .init(x: center.x - size.width * scale / 2, y: center.y - size.height * scale / 2, width: size.width * scale, height: size.height * scale) }
  /// The box around what shows.
  public var bounds: MKMapRect {
    if heading == 0, pitch == 0 { return rect }
    return [CGPoint.zero, CGPoint(x: size.width, y: 0), CGPoint(x: 0, y: size.height), CGPoint(x: size.width, y: size.height)].map(mapPoint).reduce(MKMapRect.null) { $0.union(.init(origin: $1, size: .init())) }
  }

  public func point(_ coordinate: CLLocationCoordinate2D) -> CGPoint {
    // The copy of the place that is nearest, where the world begins again
    var p = MKMapPoint(coordinate)
    let world = MKMapSize.world.width
    if p.x - center.x > world / 2 { p.x -= world } else if p.x - center.x < -world / 2 { p.x += world }
    return point(p)
  }
  public func point(_ p: MKMapPoint) -> CGPoint { onScreen(flat(p)) }
  /// Points from the middle, before the map leans back.
  public func flat(_ p: MKMapPoint) -> SIMD2<Double> {
    let dx = (p.x - center.x) / scale, dy = (p.y - center.y) / scale
    return SIMD2(dx * turn.x + dy * turn.y, dy * turn.x - dx * turn.y)
  }
  public func onScreen(_ p: SIMD2<Double>) -> CGPoint {
    if pitch == 0 { return CGPoint(x: size.width / 2 + p.x, y: size.height / 2 + p.y) }
    let near = eye / max(eye - p.y * lean.y, eye * 0.05)
    return CGPoint(x: size.width / 2 + p.x * near, y: size.height / 2 + p.y * lean.x * near)
  }
  /// The same, for something above the ground. Heights are in points.
  func onScreen(_ p: SIMD2<Double>, height: Double) -> CGPoint {
    let near = eye / max(eye - p.y * lean.y - height * lean.x, eye * 0.05)
    return CGPoint(x: size.width / 2 + p.x * near, y: size.height / 2 + (p.y * lean.x - height * lean.y) * near)
  }
  /// How much larger things look at a point than in the middle.
  func magnification(_ p: SIMD2<Double>) -> Double { pitch == 0 ? 1 : eye / max(eye - p.y * lean.y, eye * 0.05) }
  /// Everything below this, in flat points, is too close to the eye or behind it.
  var nearest: Double { pitch == 0 ? .infinity : eye * 0.6 }
  public func mapPoint(_ p: CGPoint) -> MKMapPoint {
    var x = p.x - size.width / 2, y = p.y - size.height / 2
    if pitch != 0 { y = y * eye / max(eye * lean.x + y * lean.y, eye * 0.1); x *= (eye - y * lean.y) / eye }
    return .init(x: center.x + (x * turn.x - y * turn.y) * scale, y: center.y + (x * turn.y + y * turn.x) * scale)
  }
  public func coordinate(_ p: CGPoint) -> CLLocationCoordinate2D {
    var place = mapPoint(p).coordinate
    if place.longitude > 180 { place.longitude -= 360 } else if place.longitude < -180 { place.longitude += 360 }
    return place
  }

  /// The rectangle around a region whose middle is the region's own. North of it, the same degrees take up more of the map than south of it.
  public static func rect(around region: MKCoordinateRegion) -> MKMapRect {
    let rect = region.mapRect, y = MKMapPoint(region.center).y, half = max(y - rect.minY, rect.maxY - y)
    return .init(x: rect.minX, y: y - half, width: rect.width, height: 2 * half)
  }
  /// Shows all of a rectangle in the part of the view that is left free at the edges.
  public static func fitting(_ rect: MKMapRect, in size: CGSize, top: Double, left: Double, bottom: Double, right: Double) -> Projection {
    var new = Projection(rect, in: CGSize(width: max(1, size.width - left - right), height: max(1, size.height - top - bottom)))
    new = Projection(center: new.center, scale: new.scale, size: size)
    return new.inside(top: top, left: left, bottom: bottom, right: right)
  }
  /// What was in the middle goes to the middle of the part that is left free.
  public func inside(top: Double, left: Double, bottom: Double, right: Double) -> Projection {
    top == bottom && left == right ? self : holding(center, at: CGPoint(x: (size.width + left - right) / 2, y: (size.height + top - bottom) / 2))
  }
  /// Moved, so that what was at one point is at another.
  public func dragged(from a: CGPoint, to b: CGPoint) -> Projection { holding(mapPoint(a), at: b) }
  public func holding(_ place: MKMapPoint, at p: CGPoint) -> Projection {
    var new = self
    let there = mapPoint(p)
    new.center.x += place.x - there.x
    new.center.y = min(max(new.center.y + place.y - there.y, 0), MKMapSize.world.height)
    // The world goes around.
    if new.center.x < 0 { new.center.x += MKMapSize.world.width } else if new.center.x > MKMapSize.world.width { new.center.x -= MKMapSize.world.width }
    return new
  }
  /// Larger by a factor, and turned, around a point of the view.
  public func zoomed(by factor: Double, turnedBy degrees: Double = 0, at p: CGPoint) -> Projection {
    let fixed = mapPoint(p)
    var new = self
    new.scale = min(max(scale / factor, 0.15), Self.most(size))
    if degrees != 0 { new.set(heading: heading + degrees, pitch: pitch) }
    return new.holding(fixed, at: p)
  }
  /// What a picture that was made for another projection has to go through to fit this one. Exact when neither leans back.
  /// A picture that is only moved goes to whole pixels: it stays sharp, and copying it takes half the time.
  public func transform(from old: Projection, pixels: CGFloat = 0) -> CGAffineTransform {
    let c = point(old.center), k = old.scale / scale
    if pixels > 0, abs(k - 1) < 1e-6, old.heading == heading, pitch == 0, old.pitch == 0 {
      return CGAffineTransform(translationX: ((c.x - size.width / 2) * pixels).rounded() / pixels, y: ((c.y - size.height / 2) * pixels).rounded() / pixels)
    }
    // Around the middle of the view
    return CGAffineTransform(translationX: c.x - size.width / 2, y: c.y - size.height / 2).rotated(by: (old.heading - heading) * .pi / 180).scaledBy(x: k, y: k)
  }

  /// Where nothing is known in detail, the map shows lines of latitude and longitude, at a round distance.
  public func grid() -> (vertical: [CGFloat], horizontal: [CGFloat]) {
    guard size.width > 0, size.height > 0, scale.isFinite, heading == 0, pitch == 0 else { return ([], []) }
    let across = rect.width / MKMapSize.world.width * 360
    let step = [30, 10, 5, 2, 1].first { across / $0 >= 4 } ?? pow(10, (log10(across / 4)).rounded(.down))
    let west = MKMapPoint(x: rect.minX, y: rect.midY).coordinate.longitude, north = mapPoint(.zero).coordinate.latitude
    let south = mapPoint(.init(x: 0, y: size.height)).coordinate.latitude
    let columns = stride(from: (west / step).rounded(.up), through: ((west + across) / step).rounded(.down), by: 1).prefix(200)
    let rows = stride(from: (south / step).rounded(.up), through: (north / step).rounded(.down), by: 1).prefix(200)
    return (columns.map { point(MKMapPoint(.init(latitude: 0, longitude: $0 * step))).x }, rows.map { point(MKMapPoint(.init(latitude: $0 * step, longitude: 0))).y })
  }
}
