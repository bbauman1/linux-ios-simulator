import CoreGraphics
import CoreLocation
import UIKit

// What goes on a map: annotations, shapes, and the views and renderers that draw them.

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
}

open class MKShape: NSObject, @unchecked Sendable {
  open var title: String?, subtitle: String?
  public override init() {}
}
open class MKPointAnnotation: MKShape, MKAnnotation, @unchecked Sendable {
  open var coordinate: CLLocationCoordinate2D
  public override init() { coordinate = .init() }
  public init(coordinate: CLLocationCoordinate2D) { self.coordinate = coordinate }
  public init(coordinate: CLLocationCoordinate2D, title: String?, subtitle: String?) {
    self.coordinate = coordinate
    super.init()
    self.title = title; self.subtitle = subtitle
  }
}
open class MKUserLocation: NSObject, MKAnnotation, @unchecked Sendable {
  open internal(set) var location: CLLocation?
  open var coordinate: CLLocationCoordinate2D { location?.coordinate ?? kCLLocationCoordinate2DInvalid }
  open var isUpdating: Bool { false }
  open var heading: CLHeading? { nil }
  open var title: String? = "My Location", subtitle: String?
  override init() {}
}

open class MKMultiPoint: MKShape, @unchecked Sendable {
  let places: [CLLocationCoordinate2D]
  public init(coordinates: [CLLocationCoordinate2D] = []) { places = coordinates }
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
  open var coordinate: CLLocationCoordinate2D { MKMapPoint(x: boundingMapRect.midX, y: boundingMapRect.midY).coordinate }
  open var boundingMapRect: MKMapRect {
    places.map(MKMapPoint.init).reduce(.null) { $0.union(MKMapRect(origin: $1, size: .init())) }
  }
}
open class MKPolyline: MKMultiPoint, MKOverlay, @unchecked Sendable {}
open class MKGeodesicPolyline: MKPolyline, @unchecked Sendable {}
open class MKPolygon: MKMultiPoint, MKOverlay, @unchecked Sendable {
  open private(set) var interiorPolygons: [MKPolygon]?
  public convenience init(coordinates: [CLLocationCoordinate2D], interiorPolygons: [MKPolygon]?) {
    self.init(coordinates: coordinates)
    self.interiorPolygons = interiorPolygons
  }
  public convenience init(coordinates: UnsafePointer<CLLocationCoordinate2D>, count: Int, interiorPolygons: [MKPolygon]?) {
    self.init(coordinates: Array(UnsafeBufferPointer(start: coordinates, count: count)), interiorPolygons: interiorPolygons)
  }
}
open class MKCircle: MKShape, MKOverlay, @unchecked Sendable {
  public let coordinate: CLLocationCoordinate2D, radius: CLLocationDistance
  public init(center: CLLocationCoordinate2D, radius: CLLocationDistance) { coordinate = center; self.radius = radius }
  open var boundingMapRect: MKMapRect {
    let r = radius * MKMapPointsPerMeterAtLatitude(coordinate.latitude), p = MKMapPoint(coordinate)
    return MKMapRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)
  }
}
/// Its pictures come from a server of the app's choice. They are not loaded.
open class MKTileOverlay: NSObject, MKOverlay, @unchecked Sendable {
  public let urlTemplate: String?
  open var tileSize = CGSize(width: 256, height: 256), isGeometryFlipped = false, minimumZ = 0, maximumZ = 21, canReplaceMapContent = false
  public init(urlTemplate: String?) { self.urlTemplate = urlTemplate }
  open var coordinate: CLLocationCoordinate2D { .init() }
  open var boundingMapRect: MKMapRect { .world }
}

// MARK: Renderers

@MainActor open class MKOverlayRenderer: NSObject {
  public nonisolated let overlay: any MKOverlay
  open var alpha: CGFloat = 1
  public nonisolated init(overlay: any MKOverlay) { self.overlay = overlay }
  open func setNeedsDisplay() {}
  /// The shape on the view, in points.
  func path(_ projection: Projection) -> CGPath? { nil }
  func paint(_ context: CGContext, _ projection: Projection) {}
}
@MainActor open class MKOverlayPathRenderer: MKOverlayRenderer {
  open var fillColor: UIColor?, strokeColor: UIColor?, lineWidth: CGFloat = 0, lineJoin = CGLineJoin.round, lineCap = CGLineCap.round
  open var miterLimit: CGFloat = 10, lineDashPhase: CGFloat = 0, lineDashPattern: [NSNumber]?
  override func paint(_ context: CGContext, _ projection: Projection) {
    guard let path = path(projection) else { return }
    context.saveGState()
    context.setAlpha(alpha)
    if let fillColor {
      context.addPath(path); context.setFillColor(fillColor.cgColor); context.fillPath(using: .evenOdd)
    }
    if let strokeColor {
      context.addPath(path); context.setStrokeColor(strokeColor.cgColor)
      context.setLineWidth(lineWidth > 0 ? lineWidth : 2); context.setLineJoin(lineJoin); context.setLineCap(lineCap)
      if let lineDashPattern { context.setLineDash(phase: lineDashPhase, lengths: lineDashPattern.map { CGFloat($0.doubleValue) }) }
      context.strokePath()
    }
    context.restoreGState()
  }
}
func outline(_ places: [CLLocationCoordinate2D], closed: Bool, _ projection: Projection) -> CGPath {
  let path = CGMutablePath()
  path.addLines(between: places.map(projection.point))
  if closed, !places.isEmpty { path.closeSubpath() }
  return path
}
func circle(_ center: CLLocationCoordinate2D, _ radius: CLLocationDistance, _ projection: Projection) -> CGPath {
  let p = projection.point(center), r = radius * MKMapPointsPerMeterAtLatitude(center.latitude) / projection.scale
  return CGPath(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r), transform: nil)
}
@MainActor open class MKPolylineRenderer: MKOverlayPathRenderer {
  open var strokeStart: CGFloat = 0, strokeEnd: CGFloat = 1
  open var polyline: MKPolyline { overlay as! MKPolyline }
  public nonisolated init(polyline: MKPolyline) { super.init(overlay: polyline) }
  public nonisolated override init(overlay: any MKOverlay) { super.init(overlay: overlay) }
  override func path(_ projection: Projection) -> CGPath? { (overlay as? MKMultiPoint).map { outline($0.places, closed: false, projection) } }
}
@MainActor open class MKGradientPolylineRenderer: MKPolylineRenderer {
  open func setColors(_ colors: [UIColor], locations: [CGFloat]) { strokeColor = colors.first }
}
@MainActor open class MKPolygonRenderer: MKOverlayPathRenderer {
  open var polygon: MKPolygon { overlay as! MKPolygon }
  public nonisolated init(polygon: MKPolygon) { super.init(overlay: polygon) }
  public nonisolated override init(overlay: any MKOverlay) { super.init(overlay: overlay) }
  override func path(_ projection: Projection) -> CGPath? {
    guard let polygon = overlay as? MKPolygon else { return nil }
    let path = CGMutablePath()
    path.addPath(outline(polygon.places, closed: true, projection))
    for hole in polygon.interiorPolygons ?? [] { path.addPath(outline(hole.places, closed: true, projection)) }
    return path
  }
}
@MainActor open class MKCircleRenderer: MKOverlayPathRenderer {
  open var circle: MKCircle { overlay as! MKCircle }
  public nonisolated init(circle: MKCircle) { super.init(overlay: circle) }
  public nonisolated override init(overlay: any MKOverlay) { super.init(overlay: overlay) }
  override func path(_ projection: Projection) -> CGPath? { (overlay as? MKCircle).map { MapKit.circle($0.coordinate, $0.radius, projection) } }
}
@MainActor open class MKTileOverlayRenderer: MKOverlayRenderer {
  public nonisolated init(tileOverlay: MKTileOverlay) { super.init(overlay: tileOverlay) }
  open func reloadData() {}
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
public enum MKFeatureVisibility: Int, Sendable { case adaptive, hidden, visible }
public final class MKClusterAnnotation: NSObject, MKAnnotation, @unchecked Sendable {
  public let memberAnnotations: [any MKAnnotation]
  public var title: String?, subtitle: String?
  public init(memberAnnotations: [any MKAnnotation]) { self.memberAnnotations = memberAnnotations; title = memberAnnotations.first?.heading }
  public var coordinate: CLLocationCoordinate2D { memberAnnotations.first?.coordinate ?? .init() }
}

@MainActor open class MKAnnotationView: UIView {
  public enum DragState: UInt, Sendable { case none, starting, dragging, canceling, ending }
  public enum CollisionMode: Int, Sendable { case rectangle, circle, none }
  open var annotation: (any MKAnnotation)?
  open private(set) var reuseIdentifier: String?
  open var image: UIImage? { didSet { picture.image = image; fit() } }
  open var centerOffset = CGPoint.zero, calloutOffset = CGPoint.zero, isEnabled = true, isHighlighted = false, canShowCallout = false, isDraggable = false
  open var isSelected = false
  open var leftCalloutAccessoryView: UIView?, rightCalloutAccessoryView: UIView?, detailCalloutAccessoryView: UIView?
  open var clusteringIdentifier: String?, displayPriority = MKFeatureDisplayPriority.required, collisionMode = CollisionMode.rectangle, dragState = DragState.none
  private let picture = UIImageView()
  public required init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
    self.annotation = annotation; self.reuseIdentifier = reuseIdentifier
    super.init(frame: .zero)
    addSubview(picture)
  }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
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
@MainActor open class MKMarkerAnnotationView: MKAnnotationView {
  open var markerTintColor: UIColor? { didSet { setNeedsDisplay() } }
  open var glyphTintColor: UIColor? { didSet { setNeedsDisplay() } }
  open var glyphText: String? { didSet { setNeedsDisplay() } }
  open var glyphImage: UIImage? { didSet { setNeedsDisplay() } }
  open var selectedGlyphImage: UIImage?, animatesWhenAdded = false
  open var titleVisibility = MKFeatureVisibility.adaptive, subtitleVisibility = MKFeatureVisibility.adaptive
  public required init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
    super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
    bounds = CGRect(x: 0, y: 0, width: 32, height: 36)
    centerOffset = CGPoint(x: 0, y: -18)
    backgroundColor = .clear; isOpaque = false; clipsToBounds = false
  }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  open override func draw(_ rect: CGRect) {
    let balloon = UIBezierPath(ovalIn: CGRect(x: 2, y: 0, width: 28, height: 28))
    balloon.move(to: CGPoint(x: 21, y: 25)); balloon.addLine(to: CGPoint(x: 16, y: 35)); balloon.addLine(to: CGPoint(x: 11, y: 25)); balloon.close()
    (markerTintColor ?? .systemRed).setFill()
    balloon.fill()
    let tint = glyphTintColor ?? .white
    if let glyphText {
      let text = NSAttributedString(string: glyphText, attributes: [.font: UIFont.systemFont(ofSize: 14, weight: .semibold), .foregroundColor: tint]), size = text.size()
      text.draw(at: CGPoint(x: 16 - size.width / 2, y: 14 - size.height / 2))
    } else if let image = glyphImage ?? UIImage(systemName: "mappin") {
      let scale = min(16 / max(image.size.width, 1), 16 / max(image.size.height, 1)), size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
      image.withTintColor(tint, renderingMode: .alwaysOriginal).draw(in: CGRect(x: 16 - size.width / 2, y: 14 - size.height / 2, width: size.width, height: size.height))
    }
  }
}
@MainActor open class MKPinAnnotationView: MKAnnotationView {
  open var pinTintColor: UIColor? { didSet { setNeedsDisplay() } }
  open var animatesDrop = false
  public static func redPinColor() -> UIColor { .systemRed }
  public static func greenPinColor() -> UIColor { .systemGreen }
  public static func purplePinColor() -> UIColor { .systemPurple }
  public required init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) {
    super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
    bounds = CGRect(x: 0, y: 0, width: 16, height: 34)
    centerOffset = CGPoint(x: 0, y: -17)
    backgroundColor = .clear; isOpaque = false
  }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  open override func draw(_ rect: CGRect) {
    UIColor.systemGray.setFill(); UIBezierPath(rect: CGRect(x: 7, y: 14, width: 2, height: 20)).fill()
    (pinTintColor ?? .systemRed).setFill(); UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: 16, height: 16)).fill()
  }
}
@MainActor open class MKUserLocationView: MKAnnotationView {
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
