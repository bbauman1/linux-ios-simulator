import _MapData
import CoreGraphics
import CoreLocation
import UIKit

// What goes on a map: annotations, shapes, and the views and renderers that draw them.

#if !SIM_OBJC_RUNTIME
/// In Apple's Objective-C protocol the titles are optional members, so reading one through `any MKAnnotation` gives `String??`,
/// while a class of the app declares a plain `String?`. Two protocols give both.
public protocol _MKTitled {
  var title: String? { get }
  var subtitle: String? { get }
}
extension _MKTitled {
  public var title: String? { nil }
  public var subtitle: String? { nil }
}
public protocol MKAnnotation: NSObjectProtocol, _MKTitled {
  var coordinate: CLLocationCoordinate2D { get }
}
extension MKAnnotation {
  /// Every object has this at Apple. On Linux only NSObject does, not its protocol.
  public func isKind(of type: AnyClass) -> Bool { (self as? NSObject)?.isKind(of: type) ?? false }
  public func isMember(of type: AnyClass) -> Bool { (self as? NSObject)?.isMember(of: type) ?? false }
}
extension MKAnnotation {
  public var title: String?? { .some((self as any _MKTitled).title) }
  public var subtitle: String?? { .some((self as any _MKTitled).subtitle) }
  var heading: String? { (self as any _MKTitled).title }
  var details: String? { (self as any _MKTitled).subtitle }
}
public protocol MKOverlay: MKAnnotation {
  var boundingMapRect: MKMapRect { get }
  func intersects(_ mapRect: MKMapRect) -> Bool
  func canReplaceMapContent() -> Bool
}
extension MKOverlay {
  public func intersects(_ mapRect: MKMapRect) -> Bool { boundingMapRect.intersects(mapRect) }
  public func canReplaceMapContent() -> Bool { false }
  var hidesMap: Bool { (self as? MKTileOverlay)?.canReplaceMapContent ?? canReplaceMapContent() }
}
#endif

/*@objc(MKShape)*/ /*@objcMembers*/ open class MKShape: NSObject, MKAnnotation, @unchecked Sendable {
  /*@objc*/ open var title: String?, subtitle: String?
  /// The shapes below and apps' own say where they are.
  /*@objc*/ open var coordinate: CLLocationCoordinate2D { .init() }
  public override init() {}
}
/*@objc(MKPointAnnotation)*/ /*@objcMembers*/ open class MKPointAnnotation: MKShape, @unchecked Sendable {
  private var place = CLLocationCoordinate2D()
  open override var coordinate: CLLocationCoordinate2D {
    get { place }
    set { place = newValue; for tell in listeners.values { tell() } }
  }
  /// The maps that it is on, which move its view along.
  var listeners: [ObjectIdentifier: () -> Void] = [:]
  public override init() {}
  public convenience init(coordinate: CLLocationCoordinate2D) { self.init(); self.coordinate = coordinate }
  public convenience init(coordinate: CLLocationCoordinate2D, title: String?, subtitle: String?) {
    self.init(coordinate: coordinate)
    self.title = title; self.subtitle = subtitle
  }
}
/*@objc(MKUserLocation)*/ /*@objcMembers*/ open class MKUserLocation: NSObject, MKAnnotation, @unchecked Sendable {
  open internal(set) var location: CLLocation?
  open var coordinate: CLLocationCoordinate2D { location?.coordinate ?? kCLLocationCoordinate2DInvalid }
  open var isUpdating: Bool { false }
  /// Only while the map turns with the device.
  open internal(set) var heading: CLHeading?
  open var title: String? = "My Location", subtitle: String?
  override init() {}
}

/*@objc(MKMultiPoint)*/ /*@objcMembers*/ open class MKMultiPoint: MKShape, @unchecked Sendable {
  final var places: [CLLocationCoordinate2D] = []
  /// Apps' own polylines override this one and are made with the ones below, as Apple's factory methods do it.
  /*dynamic*/ public override init() { super.init() }
  public convenience init(coordinates: [CLLocationCoordinate2D]) { self.init(); take(coordinates) }
  // A class that an app writes in Objective-C has no table of Swift's methods. So what differs between the classes here, and isn't Objective-C's too, asks
  // for the class instead of being overridden.
  private func take(_ coordinates: [CLLocationCoordinate2D]) {
    places = self is MKGeodesicPolyline && !coordinates.isEmpty ? zip(coordinates, coordinates.dropFirst()).flatMap(MKGeodesicPolyline.curve) + [coordinates.last!] : coordinates
  }
  public convenience init(coordinates: UnsafePointer<CLLocationCoordinate2D>, count: Int) { self.init(coordinates: Array(UnsafeBufferPointer(start: coordinates, count: count))) }
  public convenience init(points: [MKMapPoint]) { self.init(coordinates: points.map(\.coordinate)) }
  public convenience init(points: UnsafePointer<MKMapPoint>, count: Int) { self.init(points: Array(UnsafeBufferPointer(start: points, count: count))) }
  open var pointCount: Int { places.count }
  open func points() -> UnsafeMutablePointer<MKMapPoint> { lasting.baseAddress! }
  private lazy var lasting: UnsafeMutableBufferPointer<MKMapPoint> = {
    let memory = UnsafeMutableBufferPointer<MKMapPoint>.allocate(capacity: max(1, places.count))
    _ = memory.initialize(from: places.map(MKMapPoint.init))
    return memory
  }()
  open func getCoordinates(_ target: UnsafeMutablePointer<CLLocationCoordinate2D>, range: NSRange) {
    for i in 0..<range.length { target[i] = places[range.location + i] }
  }
  /*@objc*/ open override var coordinate: CLLocationCoordinate2D { MKMapPoint(x: boundingMapRect.midX, y: boundingMapRect.midY).coordinate }
  /*@objc*/ open var boundingMapRect: MKMapRect {
    places.map(MKMapPoint.init).reduce(.null) { $0.union(MKMapRect(origin: $1, size: .init())) }
  }
}
/*@objc(MKPolyline)*/ /*@objcMembers*/ open class MKPolyline: MKMultiPoint, MKOverlay, @unchecked Sendable {}
/// Follows the shortest way around the Earth.
/*@objc(MKGeodesicPolyline)*/ /*@objcMembers*/ open class MKGeodesicPolyline: MKPolyline, @unchecked Sendable {
  /// From one place towards the next, without the end.
  static func curve(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D) -> [CLLocationCoordinate2D] {
    func vector(_ c: CLLocationCoordinate2D) -> SIMD3<Double> {
      let latitude = c.latitude * .pi / 180, longitude = c.longitude * .pi / 180
      return SIMD3(cos(latitude) * cos(longitude), cos(latitude) * sin(longitude), sin(latitude))
    }
    let u = vector(a), v = vector(b), angle = acos(min(max((u * v).sum(), -1), 1)), steps = max(1, Int(angle * 180 / .pi))
    guard steps > 1, sin(angle) > 1e-9 else { return [a] }
    var last = a.longitude
    return (0..<steps).map { i in
      let t = Double(i) / Double(steps), p = (u * sin((1 - t) * angle) + v * sin(t * angle)) / sin(angle)
      var longitude = atan2(p.y, p.x) * 180 / .pi
      longitude += ((last - longitude) / 360).rounded() * 360  // no jump at the date line
      last = longitude
      return i == 0 ? a : .init(latitude: asin(min(max(p.z, -1), 1)) * 180 / .pi, longitude: longitude)
    }
  }
}
/*@objc(MKMultiPolyline)*/ /*@objcMembers*/ open class MKMultiPolyline: MKShape, MKOverlay, @unchecked Sendable {
  public let polylines: [MKPolyline]
  public init(_ polylines: [MKPolyline]) { self.polylines = polylines }
  open var boundingMapRect: MKMapRect { polylines.reduce(.null) { $0.union($1.boundingMapRect) } }
  open override var coordinate: CLLocationCoordinate2D { MKMapPoint(x: boundingMapRect.midX, y: boundingMapRect.midY).coordinate }
}
/*@objc(MKMultiPolygon)*/ /*@objcMembers*/ open class MKMultiPolygon: MKShape, MKOverlay, @unchecked Sendable {
  public let polygons: [MKPolygon]
  public init(_ polygons: [MKPolygon]) { self.polygons = polygons }
  open var boundingMapRect: MKMapRect { polygons.reduce(.null) { $0.union($1.boundingMapRect) } }
  open override var coordinate: CLLocationCoordinate2D { MKMapPoint(x: boundingMapRect.midX, y: boundingMapRect.midY).coordinate }
}
/*@objc(MKPolygon)*/ /*@objcMembers*/ open class MKPolygon: MKMultiPoint, MKOverlay, @unchecked Sendable {
  open private(set) var interiorPolygons: [MKPolygon]?
  public convenience init(coordinates: [CLLocationCoordinate2D], interiorPolygons: [MKPolygon]?) {
    self.init(coordinates: coordinates)
    self.interiorPolygons = interiorPolygons
  }
  public convenience init(coordinates: UnsafePointer<CLLocationCoordinate2D>, count: Int, interiorPolygons: [MKPolygon]?) {
    self.init(coordinates: Array(UnsafeBufferPointer(start: coordinates, count: count)), interiorPolygons: interiorPolygons)
  }
  public convenience init(points: [MKMapPoint], interiorPolygons: [MKPolygon]?) { self.init(coordinates: points.map(\.coordinate), interiorPolygons: interiorPolygons) }
  public convenience init(points: UnsafePointer<MKMapPoint>, count: Int, interiorPolygons: [MKPolygon]?) { self.init(points: Array(UnsafeBufferPointer(start: points, count: count)), interiorPolygons: interiorPolygons) }
}
/*@objc(MKCircle)*/ /*@objcMembers*/ open class MKCircle: MKShape, MKOverlay, @unchecked Sendable {
  public let radius: CLLocationDistance
  private let center: CLLocationCoordinate2D
  open override var coordinate: CLLocationCoordinate2D { center }
  public init(center: CLLocationCoordinate2D, radius: CLLocationDistance) { self.center = center; self.radius = radius }
  /// The circle around the rectangle's middle that reaches as far as its longer side.
  public convenience init(mapRect: MKMapRect) {
    let middle = MKMapPoint(x: mapRect.midX, y: mapRect.midY).coordinate
    self.init(center: middle, radius: max(mapRect.width, mapRect.height) / 2 * MKMetersPerMapPointAtLatitude(middle.latitude))
  }
  open var boundingMapRect: MKMapRect {
    let r = radius * MKMapPointsPerMeterAtLatitude(coordinate.latitude), p = MKMapPoint(coordinate)
    return MKMapRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)
  }
}
#if !SIM_OBJC_RUNTIME   // a structure of C there, like those in Geometry.swift
public struct MKTileOverlayPath: Sendable {
  public var x: Int, y: Int, z: Int, contentScaleFactor: CGFloat
  public init() { self.init(x: 0, y: 0, z: 0, contentScaleFactor: 1) }
  public init(x: Int, y: Int, z: Int, contentScaleFactor: CGFloat) { self.x = x; self.y = y; self.z = z; self.contentScaleFactor = contentScaleFactor }
}
#endif
extension MKTileOverlayPath: Hashable {
  public static func == (a: Self, b: Self) -> Bool { a.x == b.x && a.y == b.y && a.z == b.z && a.contentScaleFactor == b.contentScaleFactor }
  public func hash(into hasher: inout Hasher) { hasher.combine(x); hasher.combine(y); hasher.combine(z); hasher.combine(contentScaleFactor) }
}
/// Pictures from a server or a file of the app's choice.
/*@objc(MKTileOverlay)*/ /*@objcMembers*/ open class MKTileOverlay: NSObject, MKOverlay, @unchecked Sendable {
  /*@objc(URLTemplate)*/ public let urlTemplate: String?
  open var tileSize = CGSize(width: 256, height: 256), isGeometryFlipped = false, minimumZ = 0, maximumZ = 21
  /*@nonobjc*/ open var canReplaceMapContent: Bool { get { replaces } set { replaces = newValue } }
  final var replaces = false
  /*@objc(initWithURLTemplate:)*/ public init(urlTemplate: String? = nil) { self.urlTemplate = urlTemplate }
#if SIM_OBJC_RUNTIME
  public override init() { urlTemplate = nil }   // for [super init] in a subclass
#endif
  open var coordinate: CLLocationCoordinate2D { .init() }
  open var boundingMapRect: MKMapRect { .world }
  /*@objc(URLForTilePath:)*/ open func url(forTilePath path: MKTileOverlayPath) -> URL {
    let y = isGeometryFlipped ? (1 << path.z) - 1 - path.y : path.y
    let text = (urlTemplate ?? "").replacingOccurrences(of: "{scale}", with: "\(Int(path.contentScaleFactor))")
    return Maps.address(text, .init(z: path.z, x: path.x, y: y)) ?? URL(fileURLWithPath: "/")
  }
  /*@objc(loadTileAtPath:result:)*/ open func loadTile(at path: MKTileOverlayPath, result: @escaping (Data?, (any Error)?) -> Void) {
    let url = url(forTilePath: path)
    nonisolated(unsafe) let result = result
    Self.workers.addOperation { do { result(try Maps.download(url), nil) } catch { result(nil, error) } }
  }
  /*@nonobjc*/ open func loadTile(at path: MKTileOverlayPath) async throws -> Data {
    try await withCheckedThrowingContinuation { next in loadTile(at: path) { data, error in if let data { next.resume(returning: data) } else { next.resume(throwing: error ?? MKError(.serverFailure)) } } }
  }
  private static let workers: OperationQueue = { let queue = OperationQueue(); queue.maxConcurrentOperationCount = 6; return queue }()
}

// MARK: Renderers

/// Apple's renderers draw in a space of their own, whose unit is a map point. A subclass of the app does that here too.
/// The shapes below are drawn directly on the view instead, which also works on a map that leans back.
/*@objc(MKOverlayRenderer)*/ /*@objcMembers*/ open class MKOverlayRenderer: NSObject {
  public let overlay: any MKOverlay
  open var alpha: CGFloat = 1 { didSet { setNeedsDisplay() } }
  open var blendMode = CGBlendMode.normal
  /// Measured on iOS 18.0 and 27.2: the screen's scale once the renderer is on a map, and 1 before.
  open private(set) var contentScaleFactor: CGFloat = 1
  weak var map: MKMapView?
  /// What draws in this one's place: the renderer of a view from before iOS 7, in MapKitForObjC.swift.
  @nonobjc final var standIn: MKOverlayRenderer?, standInDraws = false
  @MainActor func attach(to map: MKMapView) { self.map = map; standIn?.attach(to: map); let scale = map.traitCollection.displayScale; contentScaleFactor = scale > 0 ? scale : 3 }
  /*dynamic*/ public init(overlay: any MKOverlay) { self.overlay = overlay }
  /// Draws nothing. Apps return it where they have no other answer.
  public convenience override init() { self.init(overlay: MKPolyline(coordinates: [], count: 0)) }
  /// Apps draw and change their own renderers on any thread, as this class is on none.
  open func setNeedsDisplay() {
    guard map != nil else { return }
    if Thread.isMainThread { MainActor.assumeIsolated { map?.redrawShapes() } } else { nonisolated(unsafe) let me = self; DispatchQueue.main.async { me.setNeedsDisplay() } }
  }
  /*@objc(setNeedsDisplayInMapRect:)*/ open func setNeedsDisplay(_ mapRect: MKMapRect) { setNeedsDisplay() }
  /*@objc(setNeedsDisplayInMapRect:zoomScale:)*/ open func setNeedsDisplay(_ mapRect: MKMapRect, zoomScale: MKZoomScale) { setNeedsDisplay() }

  private var origin: MKMapPoint { overlay.boundingMapRect.isNull ? .init() : overlay.boundingMapRect.origin }
  /*@objc(pointForMapPoint:)*/ open func point(for mapPoint: MKMapPoint) -> CGPoint { CGPoint(x: mapPoint.x - origin.x, y: mapPoint.y - origin.y) }
  /*@objc(mapPointForPoint:)*/ open func mapPoint(for point: CGPoint) -> MKMapPoint { .init(x: point.x + origin.x, y: point.y + origin.y) }
  /*@objc(rectForMapRect:)*/ open func rect(for mapRect: MKMapRect) -> CGRect { CGRect(origin: point(for: mapRect.origin), size: CGSize(width: mapRect.width, height: mapRect.height)) }
  /*@objc(mapRectForRect:)*/ open func mapRect(for rect: CGRect) -> MKMapRect { .init(origin: mapPoint(for: rect.origin), size: .init(width: rect.width, height: rect.height)) }
  /*@objc(canDrawMapRect:zoomScale:)*/ open func canDraw(_ mapRect: MKMapRect, zoomScale: MKZoomScale) -> Bool { true }
  /*@objc(drawMapRect:zoomScale:inContext:)*/ open func draw(_ mapRect: MKMapRect, zoomScale: MKZoomScale, in context: CGContext) {}

  /// The shape on the view, in points.
  final func path(_ projection: Projection) -> CGPath? {
    switch self {
    case let me as MKPolylineRenderer: me.linePath(projection)
    case let me as MKPolygonRenderer: me.polygonPath(projection)
    case is MKCircleRenderer: (overlay as? MKCircle).map { circle($0.coordinate, $0.radius, projection) }
    default: nil
    }
  }
  /// Whether the app may have changed how this draws.
  final var isOwn: Bool { String(reflecting: type(of: self)).hasPrefix("MapKit.") }
  final func paint(_ context: CGContext, _ projection: Projection) {
    if standInDraws, let standIn { return standIn.paint(context, projection) }
    if isOwn, let me = self as? MKOverlayPathRenderer { return me.paintPath(context, projection) }
    if isOwn, let me = self as? MKTileOverlayRenderer { return me.paintTiles(context, projection) }
    // Apps hear the next power of two, as measured. Apple draws tiles of that scale and then fits them to the map, so widths come out a little off.
    let zoom = 1 / projection.scale, told = exp2((log2(zoom) - 1e-9).rounded(.up)), shown = projection.bounds
    guard canDraw(shown, zoomScale: told) else { return }
    let zero = projection.point(origin)
    context.saveGState()
    context.setAlpha(alpha); context.setBlendMode(blendMode)
    context.translateBy(x: zero.x, y: zero.y); context.rotate(by: -projection.heading * .pi / 180); context.scaleBy(x: zoom, y: zoom)
    UIGraphicsPushContext(context)
    draw(shown, zoomScale: told, in: context)
    UIGraphicsPopContext()
    context.restoreGState()
  }
}
public typealias MKZoomScale = CGFloat
// Linux Foundation's NSValue holds only a few types. Two numbers fit into its rectangle.
extension NSValue {
  public convenience init(mkCoordinate c: CLLocationCoordinate2D) { self.init(rect: CGRect(x: c.latitude, y: c.longitude, width: 0, height: 0)) }
  public convenience init(mkCoordinateSpan s: MKCoordinateSpan) { self.init(rect: CGRect(x: s.latitudeDelta, y: s.longitudeDelta, width: 0, height: 0)) }
  public var mkCoordinateValue: CLLocationCoordinate2D { let r = rectValue; return .init(latitude: r.origin.x, longitude: r.origin.y) }
  public var mkCoordinateSpanValue: MKCoordinateSpan { let r = rectValue; return .init(latitudeDelta: r.origin.x, longitudeDelta: r.origin.y) }
}
public func MKRoadWidthAtZoomScale(_ zoomScale: MKZoomScale) -> CGFloat { 9 / max(zoomScale, 1e-9) }

/*@objc(MKOverlayPathRenderer)*/ /*@objcMembers*/ open class MKOverlayPathRenderer: MKOverlayRenderer {
  open var fillColor: UIColor? { didSet { setNeedsDisplay() } }
  open var strokeColor: UIColor? { didSet { setNeedsDisplay() } }
  open var lineWidth: CGFloat = 0 { didSet { setNeedsDisplay() } }
  open var lineJoin = CGLineJoin.round, lineCap = CGLineCap.round, miterLimit: CGFloat = 10, lineDashPhase: CGFloat = 0, lineDashPattern: [NSNumber]?, shouldRasterize = false
  private var made: CGPath?
  /// In the renderer's own space.
  open var path: CGPath! { get { if made == nil { createPath() }; return made } set { made = newValue; setNeedsDisplay() } }
  open func createPath() {
    let bounds = overlay.boundingMapRect
    guard !bounds.isNull else { return }
    made = path(Projection(center: .init(x: bounds.minX, y: bounds.minY), scale: 1, size: .zero))
  }
  open func invalidatePath() { made = nil; setNeedsDisplay() }
  /// With the screen's scale, as measured: a subclass that calls super.draw gets lines three times as thick as a plain renderer's on a 3x screen.
  /*@objc(applyStrokePropertiesToContext:atZoomScale:)*/ open func applyStrokeProperties(to context: CGContext, atZoomScale zoomScale: MKZoomScale) { stroke(context, contentScaleFactor / zoomScale) }
  /*@objc(applyFillPropertiesToContext:atZoomScale:)*/ open func applyFillProperties(to context: CGContext, atZoomScale zoomScale: MKZoomScale) { if let fillColor { context.setFillColor(fillColor.cgColor) } }
  /*@objc(strokePath:inContext:)*/ open func strokePath(_ path: CGPath, in context: CGContext) { context.addPath(path); context.strokePath() }
  /*@objc(fillPath:inContext:)*/ open func fillPath(_ path: CGPath, in context: CGContext) { context.addPath(path); context.fillPath(using: .evenOdd) }
  private func stroke(_ context: CGContext, _ unit: CGFloat) {
    if let strokeColor { context.setStrokeColor(strokeColor.cgColor) }
    context.setLineWidth((lineWidth > 0 ? lineWidth : 2) * unit); context.setLineJoin(lineJoin); context.setLineCap(lineCap); context.setMiterLimit(miterLimit)
    context.setLineDash(phase: lineDashPhase * unit, lengths: lineDashPattern?.map { CGFloat($0.doubleValue) * unit } ?? [])
  }
  open override func draw(_ mapRect: MKMapRect, zoomScale: MKZoomScale, in context: CGContext) {
    guard let path = path as CGPath? else { return }
    if fillColor != nil { applyFillProperties(to: context, atZoomScale: zoomScale); fillPath(path, in: context) }
    if strokeColor != nil { applyStrokeProperties(to: context, atZoomScale: zoomScale); strokePath(path, in: context) }
  }
  fileprivate final func paintPath(_ context: CGContext, _ projection: Projection) {
    guard let path = path(projection) else { return }
    context.saveGState()
    context.setAlpha(alpha); context.setBlendMode(blendMode)
    if let fillColor { context.setFillColor(fillColor.cgColor); fillPath(path, in: context) }
    if strokeColor != nil { stroke(context, 1); if (self as? MKGradientPolylineRenderer)?.gradient(context, projection) != true { strokePath(path, in: context) } }
    context.restoreGState()
  }
}
/// The parts of a line that lie in front of the eye.
func add(_ places: [MKMapPoint], closed: Bool, to path: CGMutablePath, _ projection: Projection) {
  guard projection.pitch > 0 else {
    path.addLines(between: places.map(projection.point))
    if closed, !places.isEmpty { path.closeSubpath() }
    return
  }
  let limit = projection.nearest
  var points: [CGPoint] = [], before = closed ? places.last.map(projection.flat) : nil
  func finish() { if points.count > 1 { path.addLines(between: points); if closed { path.closeSubpath() } }; points = [] }
  for place in places {
    let q = projection.flat(place)
    if let a = before, (a.y > limit) != (q.y > limit) { points.append(projection.onScreen(a + (q - a) * ((limit - a.y) / (q.y - a.y)))); if !closed, q.y > limit { finish() } }
    if q.y <= limit { points.append(projection.onScreen(q)) }
    before = q
  }
  finish()
}
/// The outline of a circle, which looks like an ellipse from the side.
@_spi(SwiftUI) public func circle(_ center: CLLocationCoordinate2D, _ radius: CLLocationDistance, _ projection: Projection) -> CGPath {
  let r = radius * MKMapPointsPerMeterAtLatitude(center.latitude)
  if projection.pitch == 0 { let p = projection.point(center), s = r / projection.scale; return CGPath(ellipseIn: CGRect(x: p.x - s, y: p.y - s, width: 2 * s, height: 2 * s), transform: nil) }
  let c = MKMapPoint(center), path = CGMutablePath()
  add((0..<72).map { i in let a = Double(i) * .pi / 36; return MKMapPoint(x: c.x + cos(a) * r, y: c.y + sin(a) * r) }, closed: true, to: path, projection)
  return path
}
@_spi(SwiftUI) public func outline(_ places: [CLLocationCoordinate2D], closed: Bool, _ projection: Projection) -> CGPath {
  let path = CGMutablePath()
  add(places.map(MKMapPoint.init), closed: closed, to: path, projection)
  return path
}
/*@objc(MKPolylineRenderer)*/ /*@objcMembers*/ open class MKPolylineRenderer: MKOverlayPathRenderer {
  open var strokeStart: CGFloat = 0 { didSet { setNeedsDisplay() } }
  open var strokeEnd: CGFloat = 1 { didSet { setNeedsDisplay() } }
  open var polyline: MKPolyline { overlay as! MKPolyline }
  public init(polyline: MKPolyline) { super.init(overlay: polyline) }
  public override init(overlay: any MKOverlay) { super.init(overlay: overlay) }
  final var lines: [[CLLocationCoordinate2D]] { (overlay as? MKMultiPoint).map { [$0.places] } ?? (overlay as? MKMultiPolyline)?.polylines.map(\.places) ?? [] }
  fileprivate final func linePath(_ projection: Projection) -> CGPath? {
    let path = CGMutablePath()
    for line in lines { add(part(line.map(MKMapPoint.init), strokeStart, strokeEnd), closed: false, to: path, projection) }
    return path
  }
  /// The part between two shares of the length.
  final func part(_ points: [MKMapPoint], _ from: CGFloat, _ to: CGFloat) -> [MKMapPoint] {
    guard from > 0 || to < 1, points.count > 1 else { return points }
    let total = zip(points, points.dropFirst()).reduce(0) { $0 + hypot($1.1.x - $1.0.x, $1.1.y - $1.0.y) }, a = Double(from) * total, b = Double(to) * total
    var result: [MKMapPoint] = [], at = 0.0
    for (p, q) in zip(points, points.dropFirst()) {
      let length = hypot(q.x - p.x, q.y - p.y), low = max(a, at), high = min(b, at + length)
      if length > 0, low < high {
        func point(_ d: Double) -> MKMapPoint { let t = (d - at) / length; return .init(x: p.x + (q.x - p.x) * t, y: p.y + (q.y - p.y) * t) }
        if result.isEmpty { result.append(point(low)) }
        result.append(point(high))
      }
      at += length
    }
    return result
  }
}
/*@objc(MKMultiPolylineRenderer)*/ /*@objcMembers*/ open class MKMultiPolylineRenderer: MKPolylineRenderer {
  open var multiPolyline: MKMultiPolyline { overlay as! MKMultiPolyline }
  public init(multiPolyline: MKMultiPolyline) { super.init(overlay: multiPolyline) }
}
/*@objc(MKGradientPolylineRenderer)*/ /*@objcMembers*/ open class MKGradientPolylineRenderer: MKPolylineRenderer {
  open private(set) var locations: [CGFloat] = [], colors: [UIColor] = []
  open func setColors(_ colors: [UIColor], locations: [CGFloat]) { self.colors = colors; self.locations = locations; strokeColor = colors.first }
  /// In short pieces, each with the color of its place. False when there are no colors.
  fileprivate final func gradient(_ context: CGContext, _ projection: Projection) -> Bool {
    guard colors.count > 1, colors.count == locations.count, let line = lines.first else { return false }
    let stops = colors.map(\.cgColor._simComponents), points = line.map(MKMapPoint.init), count = 64
    for i in 0..<count {
      let from = CGFloat(i) / CGFloat(count), to = CGFloat(i + 1) / CGFloat(count), t = (from + to) / 2, piece = CGMutablePath()
      let next = locations.firstIndex { $0 >= t } ?? locations.count - 1, last = max(next - 1, 0), span = locations[next] - locations[last], share = span > 0 ? Double((t - locations[last]) / span) : 0
      let c = zip(stops[last], stops[next]).map { $0 + ($1 - $0) * min(max(share, 0), 1) }
      add(part(points, max(from, strokeStart), min(to + 0.001, strokeEnd)), closed: false, to: piece, projection)
      context.setStrokeColor(CGColor(srgbRed: c[0], green: c[1], blue: c[2], alpha: c[3])); context.addPath(piece); context.strokePath()
    }
    return true
  }
}
/*@objc(MKPolygonRenderer)*/ /*@objcMembers*/ open class MKPolygonRenderer: MKOverlayPathRenderer {
  open var polygon: MKPolygon { overlay as! MKPolygon }
  open var strokeStart: CGFloat = 0, strokeEnd: CGFloat = 1
  public init(polygon: MKPolygon) { super.init(overlay: polygon) }
  public override init(overlay: any MKOverlay) { super.init(overlay: overlay) }
  final var polygons: [MKPolygon] { (overlay as? MKPolygon).map { [$0] } ?? (overlay as? MKMultiPolygon)?.polygons ?? [] }
  fileprivate final func polygonPath(_ projection: Projection) -> CGPath? {
    let path = CGMutablePath()
    for polygon in polygons {
      path.addPath(outline(polygon.places, closed: true, projection))
      for hole in polygon.interiorPolygons ?? [] { path.addPath(outline(hole.places, closed: true, projection)) }
    }
    return path
  }
}
/*@objc(MKMultiPolygonRenderer)*/ /*@objcMembers*/ open class MKMultiPolygonRenderer: MKPolygonRenderer {
  open var multiPolygon: MKMultiPolygon { overlay as! MKMultiPolygon }
  public init(multiPolygon: MKMultiPolygon) { super.init(overlay: multiPolygon) }
}
/*@objc(MKCircleRenderer)*/ /*@objcMembers*/ open class MKCircleRenderer: MKOverlayPathRenderer {
  open var circle: MKCircle { overlay as! MKCircle }
  open var strokeStart: CGFloat = 0, strokeEnd: CGFloat = 1
  public init(circle: MKCircle) { super.init(overlay: circle) }
  public override init(overlay: any MKOverlay) { super.init(overlay: overlay) }
}
/*@objc(MKTileOverlayRenderer)*/ /*@objcMembers*/ open class MKTileOverlayRenderer: MKOverlayRenderer {
  private enum Slot { case loading, ready(CGImage), failed }
  private var tiles: [MKTileOverlayPath: Slot] = [:]
  public init(tileOverlay: MKTileOverlay) { super.init(overlay: tileOverlay) }
  public override init(overlay: any MKOverlay) { super.init(overlay: overlay) }
  open func reloadData() { tiles = [:]; setNeedsDisplay() }
  fileprivate final func paintTiles(_ context: CGContext, _ projection: Projection) {
    guard let source = overlay as? MKTileOverlay, let shown = Optional(projection.bounds.intersection(source.boundingMapRect)), !shown.isNull else { return }
    let whole = MKMapSize.world.width, exact = log2(whole / projection.scale / max(Double(source.tileSize.width), 1))
    let z = min(max(Int(exact.rounded()), source.minimumZ, 0), source.maximumZ, 22), side = whole / Double(1 << z), last = (1 << z) - 1
    guard exact > Double(source.minimumZ) - 1 else { return }
    func index(_ v: Double) -> Int { min(max(Int((v / side).rounded(.down)), 0), last) }
    let columns = index(shown.minX)...index(shown.maxX), rows = index(shown.minY)...index(shown.maxY)
    guard columns.count * rows.count <= 200 else { return }
    if tiles.count > 400 { tiles = [:] }
    for x in columns {
      for y in rows {
        let path = MKTileOverlayPath(x: x, y: y, z: z, contentScaleFactor: 2)
        // Until it is there, a part of a larger one that is
        for up in 0...min(z, 4) {
          guard case .ready(let image)? = tiles[.init(x: x >> up, y: y >> up, z: z - up, contentScaleFactor: 2)] else { continue }
          let n = 1 << up, w = CGFloat(image.width) / CGFloat(n), h = CGFloat(image.height) / CGFloat(n)
          let part = up == 0 ? image : image.cropping(to: CGRect(x: CGFloat(x & (n - 1)) * w, y: CGFloat(y & (n - 1)) * h, width: w, height: h))
          if let part { draw(part, in: MKMapRect(x: Double(x) * side, y: Double(y) * side, width: side, height: side), context, projection) }
          break
        }
        guard tiles[path] == nil else { continue }
        tiles[path] = .loading
        source.loadTile(at: path) { [weak self] data, _ in
          let image = data.flatMap { UIImage(data: $0)?.cgImage }
          DispatchQueue.main.async { MainActor.assumeIsolated { self?.tiles[path] = image.map { .ready($0) } ?? .failed; self?.setNeedsDisplay() } }
        }
      }
    }
  }
  private func draw(_ image: CGImage, in rect: MKMapRect, _ context: CGContext, _ projection: Projection) {
    let a = projection.point(rect.origin), b = projection.point(MKMapPoint(x: rect.maxX, y: rect.minY)), c = projection.point(MKMapPoint(x: rect.minX, y: rect.maxY))
    context.saveGState()
    context.setAlpha(alpha); context.setBlendMode(blendMode)
    // Slightly larger, so that no lines show between tiles. On a map that leans back, the corners fit only roughly.
    context.concatenate(CGAffineTransform(a: b.x - a.x, b: b.y - a.y, c: c.x - a.x, d: c.y - a.y, tx: a.x, ty: a.y))
    context.translateBy(x: 0, y: 1); context.scaleBy(x: 1, y: -1)
    let more = 0.3 / max(hypot(b.x - a.x, b.y - a.y), 1)
    context.draw(image, in: CGRect(x: -more, y: -more, width: 1 + 2 * more, height: 1 + 2 * more))
    context.restoreGState()
  }
}

// MARK: Annotation views

public let MKMapViewDefaultAnnotationViewReuseIdentifier = "MKMapViewDefaultAnnotationViewReuseIdentifier"
public let MKMapViewDefaultClusterAnnotationViewReuseIdentifier = "MKMapViewDefaultClusterAnnotationViewReuseIdentifier"
public struct MKFeatureDisplayPriority: RawRepresentable, Hashable, Sendable {
  public var rawValue: Float
  public init(rawValue: Float) { self.rawValue = rawValue }
  public init(_ rawValue: Float) { self.rawValue = rawValue }
  public static let required = Self(1000), defaultHigh = Self(750), defaultLow = Self(250)
}
/*@objc*/ public enum MKFeatureVisibility: Int, Sendable { case adaptive, hidden, visible }
/*@objc(MKClusterAnnotation)*/ /*@objcMembers*/ public final class MKClusterAnnotation: NSObject, MKAnnotation, @unchecked Sendable {
  public let memberAnnotations: [any MKAnnotation]
  public var title: String?, subtitle: String?
  public init(memberAnnotations: [any MKAnnotation]) {
    self.memberAnnotations = memberAnnotations; title = memberAnnotations.first?.heading
    subtitle = memberAnnotations.count > 1 ? "+\(memberAnnotations.count - 1) more" : nil
    let points = memberAnnotations.map { MKMapPoint($0.coordinate) }, n = Double(max(points.count, 1))
    coordinate = points.isEmpty ? .init() : MKMapPoint(x: points.reduce(0) { $0 + $1.x } / n, y: points.reduce(0) { $0 + $1.y } / n).coordinate
  }
  /// In the middle of its members.
  public let coordinate: CLLocationCoordinate2D
}

public struct MKAnnotationViewZPriority: RawRepresentable, Hashable, Sendable {
  public var rawValue: Float
  public init(rawValue: Float) { self.rawValue = rawValue }
  public static let max = Self(rawValue: 1000), defaultSelected = Self(rawValue: 1000), defaultUnselected = Self(rawValue: 500), min = Self(rawValue: 0)
}

/// `type.init(annotation:reuseIdentifier:)` in an app. simrewrite puts this there.
@MainActor public func _simMake<T: MKAnnotationView>(_ type: T.Type, annotation: (any MKAnnotation)?, reuseIdentifier: String?) -> T { made(type, annotation, reuseIdentifier) }
@MainActor private func made<T: MKAnnotationView>(_ type: T.Type, _ annotation: (any MKAnnotation)?, _ reuseIdentifier: String?) -> T {
#if SIM_OBJC_RUNTIME
  if isObjectiveC(type) { return SIMMakeAnnotationView(type, annotation, reuseIdentifier as NSString?).takeRetainedValue() as! T }
#endif
  return type.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
}
/// Whether an app wrote the class in Objective-C. Swift has a stand-in of this kind for those.
func isObjectiveC(_ type: AnyClass) -> Bool {
#if SIM_OBJC_RUNTIME
  return unsafeBitCast(type as Any.Type, to: UnsafePointer<UInt>.self).pointee == 0x305
#else
  return false
#endif
}
/*@objc(MKAnnotationView)*/ /*@objcMembers*/ @preconcurrency @MainActor open class MKAnnotationView: UIView {
  /*@objc(MKAnnotationViewDragState)*/ public enum DragState: UInt, Sendable { case none, starting, dragging, canceling, ending }
  /*@objc(MKAnnotationViewCollisionMode)*/ public enum CollisionMode: Int, Sendable { case rectangle, circle, none }
  open var annotation: (any MKAnnotation)?
  /// The view of the cluster that this one is hidden in.
  open internal(set) weak var cluster: MKAnnotationView?
  /*@nonobjc*/ open var zPriority: MKAnnotationViewZPriority { get { .init(rawValue: kept.z) } set { kept.z = newValue.rawValue } }
  /*@nonobjc*/ open var selectedZPriority: MKAnnotationViewZPriority { get { .init(rawValue: kept.selectedZ) } set { kept.selectedZ = newValue.rawValue } }
  /*@nonobjc*/ open var displayPriority: MKFeatureDisplayPriority { get { .init(rawValue: kept.display) } set { kept.display = newValue.rawValue } }
  typealias Priorities = (z: Float, selectedZ: Float, display: Float)
  final var kept: Priorities = (500, 1000, 1000)
  /// As a Swift class of the app's may have them.
  final var priorities: Priorities { isObjectiveC(type(of: self)) ? kept : (zPriority.rawValue, selectedZPriority.rawValue, displayPriority.rawValue) }
  open private(set) var reuseIdentifier: String?
  open var image: UIImage? { didSet { picture.image = image; fit() } }
  open var centerOffset = CGPoint.zero, calloutOffset = CGPoint.zero, isEnabled = true, isHighlighted = false, canShowCallout = false, isDraggable = false
  open var isSelected = false
  open var leftCalloutAccessoryView: UIView?, rightCalloutAccessoryView: UIView?, detailCalloutAccessoryView: UIView?
  open var clusteringIdentifier: String?, collisionMode = CollisionMode.rectangle, dragState = DragState.none
  private let picture = UIImageView()
  /// In UIKit any class can make its objects, in Swift only `required` allows it. Apps must not be asked for that word, so what they see of this module leaves it out: scripts/mapkit-interface.sh.
  /*dynamic*/ public required init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
    self.annotation = annotation; self.reuseIdentifier = reuseIdentifier
    super.init(frame: .zero)
    addSubview(picture)
  }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  public override convenience init(frame: CGRect) { self.init(annotation: nil, reuseIdentifier: nil); self.frame = frame }
  private func fit() {
    let size = image?.size ?? .zero
    bounds = CGRect(origin: .zero, size: size); picture.frame = bounds
  }
  open func prepareForReuse() { isSelected = false }
  open func prepareForDisplay() {}
  open func setSelected(_ selected: Bool, animated: Bool) { isSelected = selected }
  open func setDragState(_ state: DragState, animated: Bool) { dragState = state }
}
/// Apple's balloon: a coloured circle with a point below, and the title under it.
/// The light edge that keeps a title readable on any map.
private final class Halo: UIView {
  var words: NSAttributedString? { didSet { setNeedsDisplay() } }
  override init(frame: CGRect) { super.init(frame: frame); backgroundColor = .clear; isOpaque = false; contentMode = .redraw; isUserInteractionEnabled = false }
  required init?(coder: NSCoder) { nil }
  override func draw(_ rect: CGRect) {
    let box = bounds.insetBy(dx: 2, dy: 2)
    for i in 0..<8 { let a = Double(i) * .pi / 4; words?.draw(with: box.offsetBy(dx: 1.4 * cos(a), dy: 1.4 * sin(a)), options: [.usesLineFragmentOrigin], context: nil) }
  }
}
/// Markers since iOS 26: a disc in a rim with a small point, larger than the balloon and with a soft shadow. The place is at the point.
@_spi(SwiftUI) public enum RoundMarker {
  @MainActor public static let isUsed = (Int(UIDevice.current.systemVersion.prefix { $0 != "." }) ?? 0) >= 26
  /// Above the place: the rim is 31 wide, the disc 26.7.
  public static let middle = -19.0, rim = 15.5, disc = 13.35, titleGap = 5.0
  /// The rim and its point, with the place at `tip`.
  public static func outline(tip: CGPoint) -> CGPath {
    let path = CGMutablePath()
    func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: tip.x + x, y: tip.y + y) }
    path.addEllipse(in: CGRect(x: tip.x - rim, y: tip.y + middle - rim, width: 2 * rim, height: 2 * rim))
    path.move(to: at(9.2, -6.5)); path.addQuadCurve(to: tip, control: at(2, -4.2)); path.addQuadCurve(to: at(-9.2, -6.5), control: at(-2, -4.2)); path.closeSubpath()
    return path
  }
  /// The colors of the disc from top to bottom: lighter and darker than the tint. Without a tint it is a red that leans to pink.
  @MainActor public static func colors(_ tint: UIColor?, dark: Bool) -> [UIColor] {
    guard let tint else { return dark ? [UIColor(red: 0.96, green: 0.57, blue: 0.59, alpha: 1), UIColor(red: 0.7, green: 0.25, blue: 0.32, alpha: 1)] : [UIColor(red: 0.98, green: 0.41, blue: 0.63, alpha: 1), UIColor(red: 0.84, green: 0.07, blue: 0.19, alpha: 1)] }
    var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
    tint.resolvedColor(with: UITraitCollection(userInterfaceStyle: dark ? .dark : .light)).getRed(&r, green: &g, blue: &b, alpha: &a)
    return [UIColor(red: r * 0.72 + 0.28, green: g * 0.72 + 0.28, blue: b * 0.72 + 0.28, alpha: a), UIColor(red: r * 0.83, green: g * 0.83, blue: b * 0.83, alpha: a)]
  }
  @MainActor public static func shadowColor(dark: Bool) -> UIColor { dark ? UIColor(white: 0, alpha: 0.35) : UIColor(red: 0.3, green: 0.1, blue: 0.1, alpha: 0.4) }
  /// The sign, unless the app chooses a color. Only markers without a tint have a dark one in dark mode.
  @MainActor public static func signColor(_ tint: UIColor?, dark: Bool) -> UIColor { dark && tint == nil ? UIColor(red: 0.24, green: 0.11, blue: 0.12, alpha: 1) : .white }
  @MainActor public static func rimColor(dark: Bool) -> UIColor { dark ? UIColor(red: 0.15, green: 0.18, blue: 0.23, alpha: 1) : .white }
}
/*@objc(MKMarkerAnnotationView)*/ /*@objcMembers*/ @preconcurrency @MainActor open class MKMarkerAnnotationView: MKAnnotationView {
  open var markerTintColor: UIColor? { didSet { setNeedsDisplay() } }
  open var glyphTintColor: UIColor? { didSet { setNeedsDisplay() } }
  open var glyphText: String? { didSet { setNeedsDisplay() } }
  open var glyphImage: UIImage? { didSet { setNeedsDisplay() } }
  open var selectedGlyphImage: UIImage?, animatesWhenAdded = false
  /// What an app set on `appearance()` of a class. Markers on a map take it where they have no value of their own.
  private static var samples: [ObjectIdentifier: MKMarkerAnnotationView] = [:]
  private static func sample() -> MKMarkerAnnotationView {
    if let known = samples[ObjectIdentifier(self)] { return known }
    let new = _simMake(self, annotation: nil, reuseIdentifier: nil); samples[ObjectIdentifier(self)] = new; return new
  }
#if SIM_OBJC_RUNTIME
  public override class func appearance() -> Self { sample() as! Self }
#else
  public static func appearance() -> Self { sample() as! Self }
#endif
  final func takeAppearance() {
    // The app's own classes first, then the ones they come from.
    let known = Self.samples.values.filter { $0 !== self && isKind(of: type(of: $0)) }.sorted { $0 !== $1 && $0.isKind(of: type(of: $1)) }
    for s in known {
      if markerTintColor == nil { markerTintColor = s.markerTintColor }
      if glyphTintColor == nil { glyphTintColor = s.glyphTintColor }
      if glyphText == nil, glyphImage == nil { glyphText = s.glyphText; glyphImage = s.glyphImage }
    }
  }
  open var titleVisibility = MKFeatureVisibility.adaptive, subtitleVisibility = MKFeatureVisibility.adaptive
  public required init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
    super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
    let height = RoundMarker.isUsed ? 35.0 : 33
    bounds = CGRect(x: 0, y: 0, width: 32, height: height)
    centerOffset = CGPoint(x: 0, y: -height / 2)
    backgroundColor = .clear; isOpaque = false; clipsToBounds = false
  }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  open override var annotation: (any MKAnnotation)? { didSet { setNeedsLayout(); if annotation is MKClusterAnnotation { setNeedsDisplay() } } }
  private let title = UILabel(), halo = Halo()
  private var written: (text: String, size: CGSize)?
  /// Measures and writes the title once: a label that gets a new text asks for a new layout.
  private func write(_ text: String) -> CGSize {
    if let written, written.text == text { return written.size }
    let words = Self.words(text, halo: false), size = UILabel.size(of: words)
    written = (text, size); halo.words = Self.words(text, halo: true); title.attributedText = words
    return size
  }
  /// Below its bubble, a balloon is only a dot.
  var isDot = false { didSet { if isDot != oldValue { transform = .identity; setNeedsDisplay(); setNeedsLayout() } } }
  /// The map hides the title when there is no room.
  var titleHasRoom = true { didSet { if titleHasRoom != oldValue { setNeedsLayout() } } }
  /// Below the balloon, in the view's own space, or nil without a title.
  var titleFrame: CGRect? {
    guard titleVisibility != .hidden, !isDot, let text = annotation?.heading, !text.isEmpty else { return nil }
    // Groups say how many more there are, and the others show their second line when they are selected.
    let more = subtitleVisibility != .hidden && (subtitleVisibility == .visible || isSelected || annotation is MKClusterAnnotation) ? annotation?.details ?? "" : ""
    let size = write(more.isEmpty ? text : text + "\n" + more)
    return CGRect(x: bounds.midX - size.width / 2, y: bounds.maxY + (RoundMarker.isUsed ? RoundMarker.titleGap : -1), width: size.width, height: size.height)
  }
  private static func words(_ text: String, halo: Bool) -> NSAttributedString {
    let paragraph = NSMutableParagraphStyle(); paragraph.alignment = .center
    var attributes: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 11, weight: .semibold), .foregroundColor: UIColor.label, .paragraphStyle: paragraph]
    if halo { attributes[.foregroundColor] = UIColor.systemBackground }
    return NSAttributedString(string: text, attributes: attributes)
  }
  /// The round marker's shadow and the dot below a bubble reach over the edges, so they have a view of their own.
  private lazy var face = Face(self)
  open override func setNeedsDisplay() { super.setNeedsDisplay(); if RoundMarker.isUsed { face.setNeedsDisplay() } }
  private final class Face: UIView {
    private weak var marker: MKMarkerAnnotationView?
    static let edge = 10.0
    init(_ marker: MKMarkerAnnotationView) {
      self.marker = marker; super.init(frame: .zero)
      backgroundColor = .clear; isOpaque = false; contentMode = .redraw; isUserInteractionEnabled = false; isAccessibilityElement = false
    }
    required init?(coder: NSCoder) { nil }
    override func draw(_ rect: CGRect) { marker?.drawRound(tip: CGPoint(x: bounds.midX, y: bounds.maxY - Self.edge)) }
  }
  private func drawRound(tip: CGPoint) {
    guard let context = UIGraphicsGetCurrentContext() else { return }
    let dark = traitCollection.userInterfaceStyle == .dark, colors = RoundMarker.colors(markerTintColor, dark: dark), rim = RoundMarker.rimColor(dark: dark)
    func disc(_ radius: Double, _ y: Double) -> CGRect { CGRect(x: tip.x - radius, y: tip.y + y - radius, width: 2 * radius, height: 2 * radius) }
    if isDot { rim.setFill(); UIBezierPath(ovalIn: disc(5, 0)).fill(); colors[1].setFill(); UIBezierPath(ovalIn: disc(3, 0)).fill(); return }
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: 5), blur: 9, color: RoundMarker.shadowColor(dark: dark).cgColor)
    context.setFillColor(rim.cgColor); context.addPath(RoundMarker.outline(tip: tip)); context.fillPath()
    context.restoreGState()
    let box = disc(RoundMarker.disc, RoundMarker.middle)
    context.saveGState(); context.addEllipse(in: box); context.clip()
    if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors.map(\.cgColor) as CFArray, locations: [0, 1]) {
      context.drawLinearGradient(gradient, start: CGPoint(x: tip.x, y: box.minY), end: CGPoint(x: tip.x, y: box.maxY), options: [])
    }
    context.restoreGState()
    drawGlyph(middle: CGPoint(x: tip.x, y: box.midY), pin: CGRect(x: tip.x - 4.5, y: tip.y - 27, width: 9, height: 18))
  }
  open override func layoutSubviews() {
    super.layoutSubviews()
    if RoundMarker.isUsed {
      if face.superview == nil { insertSubview(face, at: 0) }
      let frame = bounds.insetBy(dx: -Face.edge, dy: -Face.edge); if face.frame != frame { face.frame = frame }
    }
    if title.superview == nil { title.numberOfLines = 2; title.isAccessibilityElement = false; addSubview(halo); addSubview(title) }
    let frame = titleFrame
    for label in [halo, title] as [UIView] { label.isHidden = frame == nil || !(titleHasRoom || titleVisibility == .visible || isSelected) }
    if let frame, title.frame != frame { halo.frame = frame.insetBy(dx: -2, dy: -2); title.frame = frame }
  }
  /// The balloon grows from its tip.
  open override func setSelected(_ selected: Bool, animated: Bool) {
    super.setSelected(selected, animated: animated)
    if !selected { isDot = false }
    let change = { self.transform = selected && !self.isDot ? CGAffineTransform(translationX: 0, y: -self.bounds.height * 0.25).scaledBy(x: 1.5, y: 1.5) : .identity }
    if animated { UIView.animate(withDuration: 0.2, animations: change) } else { change() }
    setNeedsLayout()
  }
  open override func prepareForReuse() { super.prepareForReuse(); transform = .identity }
  open override func traitCollectionDidChange(_ previous: UITraitCollection?) { super.traitCollectionDidChange(previous); setNeedsDisplay() }
  open override func draw(_ rect: CGRect) {
    guard !RoundMarker.isUsed else { return }
    (markerTintColor ?? .systemRed).setFill()
    if isDot { return UIBezierPath(ovalIn: CGRect(x: 12.5, y: 25.5, width: 7, height: 7)).fill() }
    let balloon = UIBezierPath(ovalIn: CGRect(x: 2, y: 0, width: 28, height: 28))
    balloon.move(to: CGPoint(x: 23, y: 24)); balloon.addLine(to: CGPoint(x: 16, y: 33)); balloon.addLine(to: CGPoint(x: 9, y: 24)); balloon.close()
    balloon.fill()
    drawGlyph(middle: CGPoint(x: 16, y: 14), pin: CGRect(x: 11, y: 4, width: 10, height: 20))
  }
  private func drawGlyph(middle: CGPoint, pin: CGRect) {
    let tint = glyphTintColor ?? (RoundMarker.isUsed ? RoundMarker.signColor(markerTintColor, dark: traitCollection.userInterfaceStyle == .dark) : .white)
    let glyphText = glyphText ?? (glyphImage == nil ? (annotation as? MKClusterAnnotation).map { "\($0.memberAnnotations.count)" } : nil)
    if let glyphText {
      let text = NSAttributedString(string: glyphText, attributes: [.font: UIFont.systemFont(ofSize: 14, weight: .semibold), .foregroundColor: tint]), size = text.size()
      text.draw(at: CGPoint(x: middle.x - size.width / 2, y: middle.y - size.height / 2))
    } else if glyphImage == nil {
      tint.setFill()
      drawPin(in: pin)
    } else if let image = glyphImage {
      let scale = min(16 / max(image.size.width, 1), 16 / max(image.size.height, 1)), size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
      image.withTintColor(tint, renderingMode: .alwaysOriginal).draw(in: CGRect(x: middle.x - size.width / 2, y: middle.y - size.height / 2, width: size.width, height: size.height))
    }
  }
}
extension UILabel {
  /// On up to two lines, as below a balloon.
  static func size(of text: NSAttributedString) -> CGSize {
    let size = text.boundingRect(with: CGSize(width: 110, height: 30), options: [.usesLineFragmentOrigin], context: nil).size
    return CGSize(width: size.width.rounded(.up) + 1, height: min(size.height.rounded(.up), 30))
  }
}
/// The sign on balloons without one of their own: a round head on a stick that gets thinner.
@MainActor private func drawPin(in box: CGRect) {
  let head = box.width * 0.8, stick = UIBezierPath()
  UIBezierPath(ovalIn: CGRect(x: box.midX - head / 2, y: box.minY, width: head, height: head)).fill()
  stick.move(to: CGPoint(x: box.midX - 1.3, y: box.minY + head - 0.5)); stick.addLine(to: CGPoint(x: box.midX + 1.3, y: box.minY + head - 0.5))
  stick.addLine(to: CGPoint(x: box.midX + 0.7, y: box.maxY - 2)); stick.addLine(to: CGPoint(x: box.midX - 0.7, y: box.maxY - 2)); stick.close(); stick.fill()
}
/*@objc(MKPinAnnotationView)*/ /*@objcMembers*/ @preconcurrency @MainActor open class MKPinAnnotationView: MKAnnotationView {
  open var pinTintColor: UIColor? { didSet { setNeedsDisplay() } }
  open var animatesDrop = false
  /// A pin always has a picture. Apps draw it on snapshots of maps.
  open override var image: UIImage? {
    get { super.image ?? UIGraphicsImageRenderer(size: CGSize(width: 16, height: 35)).image { _ in paint() } }
    set { super.image = newValue }
  }
  nonisolated public static func redPinColor() -> UIColor { .systemRed }
  nonisolated public static func greenPinColor() -> UIColor { .systemGreen }
  nonisolated public static func purplePinColor() -> UIColor { .systemPurple }
  public required init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
    super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
    bounds = CGRect(x: 0, y: 0, width: 16, height: 35)
    centerOffset = CGPoint(x: 0, y: -17.5)
    backgroundColor = .clear; isOpaque = false
  }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  open override func draw(_ rect: CGRect) { paint() }
  private func paint() {
    UIColor.systemGray.setFill(); UIBezierPath(rect: CGRect(x: 7.25, y: 12, width: 1.5, height: 23)).fill()
    (pinTintColor ?? .systemRed).setFill(); UIBezierPath(ovalIn: CGRect(x: 1, y: 0, width: 14, height: 14)).fill()
  }
}
/*@objc(MKUserLocationView)*/ /*@objcMembers*/ @preconcurrency @MainActor open class MKUserLocationView: MKAnnotationView {
  public required init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
    super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
    bounds = CGRect(x: 0, y: 0, width: 22, height: 22)
    backgroundColor = .clear; isOpaque = false
  }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  open override func draw(_ rect: CGRect) {
    UIColor.white.setFill(); UIBezierPath(ovalIn: bounds).fill()
    UIColor.systemBlue.setFill(); UIBezierPath(ovalIn: bounds.insetBy(dx: 3, dy: 3)).fill()
  }
}
