// What MapKit declares for Objective-C: protocols with optional members. frameworks/Sources/MapKit has the ones for stock Swift, where such members have defaults.
import CoreLocation
import UIKit

@objc(MKAnnotation) public protocol MKAnnotation: NSObjectProtocol {
  var coordinate: CLLocationCoordinate2D { get }
  @objc optional var title: String? { get }
  @objc optional var subtitle: String? { get }
}
extension MKAnnotation {
  var heading: String? { title ?? nil }
  var details: String? { subtitle ?? nil }
}
@objc(MKOverlay) public protocol MKOverlay: MKAnnotation {
  var boundingMapRect: MKMapRect { get }
  @objc(intersectsMapRect:) optional func intersects(_ mapRect: MKMapRect) -> Bool
  @objc optional func canReplaceMapContent() -> Bool
}
extension MKOverlay { var hidesMap: Bool { (self as? MKTileOverlay).map { isObjectiveC(type(of: $0)) ? $0.replaces : $0.canReplaceMapContent } ?? canReplaceMapContent?() ?? false } }

@objc(MKLocalSearchCompleterDelegate) public protocol MKLocalSearchCompleterDelegate: NSObjectProtocol {
  @objc optional func completerDidUpdateResults(_ completer: MKLocalSearchCompleter)
  @objc optional func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error)
}
extension MKLocalSearchCompleterDelegate {
  func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) { completerDidUpdateResults?(completer) }
  func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error) { self.completer?(completer, didFailWithError: error) }
}

@objc(MKMapViewDelegate) @preconcurrency @MainActor public protocol MKMapViewDelegate: NSObjectProtocol {
  @objc(mapView:viewForAnnotation:) optional func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView?
  @objc(mapView:rendererForOverlay:) optional func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer
  @objc(mapView:viewForOverlay:) optional func _mapView(_ mapView: MKMapView, viewForOverlay overlay: any MKOverlay) -> MKOverlayView?
  @objc(mapView:didAddOverlayViews:) optional func _mapView(_ mapView: MKMapView, didAddOverlayViews views: [MKOverlayView])
  @objc(mapView:didAddAnnotationViews:) optional func mapView(_ mapView: MKMapView, didAdd views: [MKAnnotationView])
  @objc(mapView:didAddOverlayRenderers:) optional func mapView(_ mapView: MKMapView, didAdd renderers: [MKOverlayRenderer])
  @objc optional func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool)
  @objc optional func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool)
  @objc optional func mapViewDidChangeVisibleRegion(_ mapView: MKMapView)
  @objc optional func mapViewWillStartLoadingMap(_ mapView: MKMapView)
  @objc optional func mapViewWillStartRenderingMap(_ mapView: MKMapView)
  @objc optional func mapViewWillStartLocatingUser(_ mapView: MKMapView)
  @objc optional func mapViewDidStopLocatingUser(_ mapView: MKMapView)
  @objc optional func mapViewDidFinishLoadingMap(_ mapView: MKMapView)
  @objc optional func mapViewDidFailLoadingMap(_ mapView: MKMapView, withError error: any Error)
  @objc optional func mapViewDidFinishRenderingMap(_ mapView: MKMapView, fullyRendered: Bool)
  @objc(mapView:didSelectAnnotationView:) optional func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView)
  @objc(mapView:didDeselectAnnotationView:) optional func mapView(_ mapView: MKMapView, didDeselect view: MKAnnotationView)
  @objc(mapView:didSelectAnnotation:) optional func mapView(_ mapView: MKMapView, didSelect annotation: any MKAnnotation)
  @objc(mapView:didDeselectAnnotation:) optional func mapView(_ mapView: MKMapView, didDeselect annotation: any MKAnnotation)
  @objc optional func mapView(_ mapView: MKMapView, annotationView view: MKAnnotationView, calloutAccessoryControlTapped control: UIControl)
  @objc(mapView:annotationView:didChangeDragState:fromOldState:) optional func mapView(_ mapView: MKMapView, annotationView view: MKAnnotationView, didChange newState: MKAnnotationView.DragState, fromOldState oldState: MKAnnotationView.DragState)
  @objc(mapView:didUpdateUserLocation:) optional func mapView(_ mapView: MKMapView, didUpdate userLocation: MKUserLocation)
  @objc optional func mapView(_ mapView: MKMapView, didFailToLocateUserWithError error: any Error)
  @objc(mapView:didChangeUserTrackingMode:animated:) optional func mapView(_ mapView: MKMapView, didChange mode: MKUserTrackingMode, animated: Bool)
  @objc optional func mapView(_ mapView: MKMapView, clusterAnnotationForMemberAnnotations memberAnnotations: [any MKAnnotation]) -> MKClusterAnnotation
  @objc(mapView:selectionAccessoryForAnnotation:) optional func mapView(_ mapView: MKMapView, selectionAccessoryFor annotation: any MKAnnotation) -> MKSelectionAccessory?
}
// What the map does where its delegate has no method.
extension MKMapViewDelegate {
  func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView? { self.mapView?(mapView, viewFor: annotation) ?? nil }
  func mapView(_ mapView: MKMapView, selectionAccessoryFor annotation: any MKAnnotation) -> MKSelectionAccessory? { self.mapView?(mapView, selectionAccessoryFor: annotation) ?? nil }
  func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer {
    self.mapView?(mapView, rendererFor: overlay) ?? _mapView?(mapView, viewForOverlay: overlay).flatMap { $0 }.map(ViewRenderer.init) ?? MKOverlayRenderer(overlay: overlay)
  }
  func mapView(_ mapView: MKMapView, didAdd views: [MKAnnotationView]) { self.mapView?(mapView, didAdd: views) }
  func mapView(_ mapView: MKMapView, didAdd renderers: [MKOverlayRenderer]) {
    self.mapView?(mapView, didAdd: renderers)
    let views = renderers.compactMap { ($0 as? ViewRenderer)?.view }
    if !views.isEmpty { _mapView?(mapView, didAddOverlayViews: views) }
  }
  func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool) { self.mapView?(mapView, regionWillChangeAnimated: animated) }
  func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) { self.mapView?(mapView, regionDidChangeAnimated: animated) }
  func mapViewDidChangeVisibleRegion(_ mapView: MKMapView) { mapViewDidChangeVisibleRegion?(mapView) }
  func mapViewWillStartLoadingMap(_ mapView: MKMapView) { mapViewWillStartLoadingMap?(mapView) }
  func mapViewWillStartRenderingMap(_ mapView: MKMapView) { mapViewWillStartRenderingMap?(mapView) }
  func mapViewWillStartLocatingUser(_ mapView: MKMapView) { mapViewWillStartLocatingUser?(mapView) }
  func mapViewDidStopLocatingUser(_ mapView: MKMapView) { mapViewDidStopLocatingUser?(mapView) }
  func mapViewDidFinishLoadingMap(_ mapView: MKMapView) { mapViewDidFinishLoadingMap?(mapView) }
  func mapViewDidFailLoadingMap(_ mapView: MKMapView, withError error: any Error) { mapViewDidFailLoadingMap?(mapView, withError: error) }
  func mapViewDidFinishRenderingMap(_ mapView: MKMapView, fullyRendered: Bool) { mapViewDidFinishRenderingMap?(mapView, fullyRendered: fullyRendered) }
  func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) { self.mapView?(mapView, didSelect: view) }
  func mapView(_ mapView: MKMapView, didDeselect view: MKAnnotationView) { self.mapView?(mapView, didDeselect: view) }
  func mapView(_ mapView: MKMapView, didSelect annotation: any MKAnnotation) { self.mapView?(mapView, didSelect: annotation) }
  func mapView(_ mapView: MKMapView, didDeselect annotation: any MKAnnotation) { self.mapView?(mapView, didDeselect: annotation) }
  func mapView(_ mapView: MKMapView, annotationView view: MKAnnotationView, calloutAccessoryControlTapped control: UIControl) { self.mapView?(mapView, annotationView: view, calloutAccessoryControlTapped: control) }
  func mapView(_ mapView: MKMapView, annotationView view: MKAnnotationView, didChange newState: MKAnnotationView.DragState, fromOldState oldState: MKAnnotationView.DragState) { self.mapView?(mapView, annotationView: view, didChange: newState, fromOldState: oldState) }
  func mapView(_ mapView: MKMapView, didUpdate userLocation: MKUserLocation) { self.mapView?(mapView, didUpdate: userLocation) }
  func mapView(_ mapView: MKMapView, didFailToLocateUserWithError error: any Error) { self.mapView?(mapView, didFailToLocateUserWithError: error) }
  func mapView(_ mapView: MKMapView, didChange mode: MKUserTrackingMode, animated: Bool) { self.mapView?(mapView, didChange: mode, animated: animated) }
  func mapView(_ mapView: MKMapView, clusterAnnotationForMemberAnnotations memberAnnotations: [any MKAnnotation]) -> MKClusterAnnotation { self.mapView?(mapView, clusterAnnotationForMemberAnnotations: memberAnnotations) ?? MKClusterAnnotation(memberAnnotations: memberAnnotations) }
}

// MARK: - Names for Objective-C. What Swift and Objective-C call alike, the classes' @objcMembers gives.

public extension MKMapView {
  @objc(setZoomEnabled:) func _setZoomEnabled(_ on: Bool) { isZoomEnabled = on }
  @objc(setScrollEnabled:) func _setScrollEnabled(_ on: Bool) { isScrollEnabled = on }
  @objc(setPitchEnabled:) func _setPitchEnabled(_ on: Bool) { isPitchEnabled = on }
  @objc(setRotateEnabled:) func _setRotateEnabled(_ on: Bool) { isRotateEnabled = on }
}
public extension MKAnnotationView {
  @objc(setEnabled:) func _setEnabled(_ on: Bool) { isEnabled = on }
  @objc(setHighlighted:) func _setHighlighted(_ on: Bool) { isHighlighted = on }
  @objc(setSelected:) func _setSelected(_ on: Bool) { isSelected = on }
  @objc(setDraggable:) func _setDraggable(_ on: Bool) { isDraggable = on }
}
public extension MKTileOverlay {
  // The protocol has a method of this name, which in Swift can't also be a property's.
  @objc(_canReplaceMapContent) var _canReplaceMapContent: Bool { get { replaces } @objc(setCanReplaceMapContent:) set { replaces = newValue } }
  @objc(setGeometryFlipped:) func _setGeometryFlipped(_ on: Bool) { isGeometryFlipped = on }
}
public extension MKLookAroundViewController {
  @objc(setNavigationEnabled:) func _setNavigationEnabled(_ on: Bool) { isNavigationEnabled = on }
}

// Numbers and words that Swift wraps in a type
public extension MKAnnotationView {
  @objc(displayPriority) var _displayPriority: Float { get { kept.display } set { kept.display = newValue } }
  @objc(zPriority) var _zPriority: Float { get { kept.z } set { kept.z = newValue } }
  @objc(selectedZPriority) var _selectedZPriority: Float { get { kept.selectedZ } set { kept.selectedZ = newValue } }
}
public extension MKMapView {
  @objc(selectableMapFeatures) var _selectableMapFeatures: Int { get { selectableMapFeatures.rawValue } set { selectableMapFeatures = .init(rawValue: newValue) } }
}
public extension MKDirections.Request {
  @objc(transportType) var _transportType: UInt { get { transportType.rawValue } set { transportType = .init(rawValue: newValue) } }
}
public extension MKDirections.ETAResponse {
  @objc(transportType) var _transportType: UInt { get { transportType.rawValue } }
}
public extension MKRoute {
  @objc(transportType) var _transportType: UInt { get { transportType.rawValue } }
}
public extension MKRoute.Step {
  @objc(transportType) var _transportType: UInt { get { transportType.rawValue } }
}
public extension MKLocalSearch.Request {
  @objc(resultTypes) var _resultTypes: UInt { get { resultTypes.rawValue } set { resultTypes = .init(rawValue: newValue) } }
}
public extension MKLocalSearchCompleter {
  @objc(resultTypes) var _resultTypes: UInt { get { resultTypes.rawValue } set { resultTypes = .init(rawValue: newValue) } }
}
public extension MKMapItem {
  @objc(pointOfInterestCategory) var _pointOfInterestCategory: String? { get { pointOfInterestCategory?.rawValue } set { pointOfInterestCategory = newValue.map(MKPointOfInterestCategory.init(rawValue:)) } }
  @objc(mapItemForCurrentLocation) class func _current() -> MKMapItem { forCurrentLocation() }
  @objc(openMapsWithItems:launchOptions:) class func _open(_ items: [MKMapItem], _ options: [String: Any]?) -> Bool { openMaps(with: items, launchOptions: options) }
}
public extension MKPointOfInterestFilter {
  @objc(initIncludingCategories:) convenience init(_including categories: [String]) { self.init(including: categories.map(MKPointOfInterestCategory.init(rawValue:))) }
  @objc(initExcludingCategories:) convenience init(_excluding categories: [String]) { self.init(excluding: categories.map(MKPointOfInterestCategory.init(rawValue:))) }
  @objc(includesCategory:) func _includes(_ category: String) -> Bool { includes(.init(rawValue: category)) }
  @objc(excludesCategory:) func _excludes(_ category: String) -> Bool { excludes(.init(rawValue: category)) }
  @objc(filterIncludingAllCategories) class var _all: MKPointOfInterestFilter { includingAll }
  @objc(filterExcludingAllCategories) class var _none: MKPointOfInterestFilter { excludingAll }
}
public extension MKAddressFilter {
  @objc(initIncludingOptions:) convenience init(_including options: UInt) { self.init(including: Options(rawValue: options)) }
  @objc(initExcludingOptions:) convenience init(_excluding options: UInt) { self.init(excluding: Options(rawValue: options)) }
  @objc(includesOptions:) func _includes(_ options: UInt) -> Bool { includes(Options(rawValue: options)) }
  @objc(excludesOptions:) func _excludes(_ options: UInt) -> Bool { excludes(Options(rawValue: options)) }
  @objc(filterIncludingAll) class var _all: MKAddressFilter { includingAll }
  @objc(filterExcludingAll) class var _none: MKAddressFilter { excludingAll }
}

// What Swift has as initializers, and Objective-C as methods of the class
public extension MKMapCamera {
  @objc(camera) class func _make() -> MKMapCamera { MKMapCamera() }
  @objc(cameraLookingAtCenterCoordinate:fromDistance:pitch:heading:) class func _make(_ center: CLLocationCoordinate2D, _ distance: Double, _ pitch: CGFloat, _ heading: Double) -> MKMapCamera {
    MKMapCamera(lookingAtCenter: center, fromDistance: distance, pitch: pitch, heading: heading)
  }
  @objc(cameraLookingAtCenterCoordinate:fromEyeCoordinate:eyeAltitude:) class func _make(_ center: CLLocationCoordinate2D, _ eye: CLLocationCoordinate2D, _ altitude: Double) -> MKMapCamera {
    MKMapCamera(lookingAtCenter: center, fromEyeCoordinate: eye, eyeAltitude: altitude)
  }
}
public extension MKPolyline {
  @objc(polylineWithCoordinates:count:) class func _make(_ places: UnsafePointer<CLLocationCoordinate2D>, _ count: Int) -> MKPolyline { self is MKGeodesicPolyline.Type ? MKGeodesicPolyline(coordinates: places, count: count) : MKPolyline(coordinates: places, count: count) }
  @objc(polylineWithPoints:count:) class func _make(_ points: UnsafePointer<MKMapPoint>, _ count: Int) -> MKPolyline { self is MKGeodesicPolyline.Type ? MKGeodesicPolyline(points: points, count: count) : MKPolyline(points: points, count: count) }
}
public extension MKPolygon {
  @objc(polygonWithCoordinates:count:) class func _make(_ places: UnsafePointer<CLLocationCoordinate2D>, _ count: Int) -> MKPolygon { MKPolygon(coordinates: places, count: count) }
  @objc(polygonWithPoints:count:) class func _make(_ points: UnsafePointer<MKMapPoint>, _ count: Int) -> MKPolygon { MKPolygon(points: points, count: count) }
  @objc(polygonWithCoordinates:count:interiorPolygons:) class func _make(_ places: UnsafePointer<CLLocationCoordinate2D>, _ count: Int, _ holes: [MKPolygon]?) -> MKPolygon {
    MKPolygon(coordinates: places, count: count, interiorPolygons: holes)
  }
  @objc(polygonWithPoints:count:interiorPolygons:) class func _make(_ points: UnsafePointer<MKMapPoint>, _ count: Int, _ holes: [MKPolygon]?) -> MKPolygon { MKPolygon(points: points, count: count, interiorPolygons: holes) }
}
public extension MKCircle {
  @objc(circleWithCenterCoordinate:radius:) class func _make(_ center: CLLocationCoordinate2D, _ radius: Double) -> MKCircle { .init(center: center, radius: radius) }
  @objc(circleWithMapRect:) class func _make(_ rect: MKMapRect) -> MKCircle { .init(mapRect: rect) }
}
public extension MKUserTrackingButton { @objc(userTrackingButtonWithMapView:) class func _make(_ map: MKMapView?) -> MKUserTrackingButton { .init(mapView: map) } }
public extension MKCompassButton { @objc(compassButtonWithMapView:) class func _make(_ map: MKMapView?) -> MKCompassButton { .init(mapView: map) } }
public extension MKScaleView { @objc(scaleViewWithMapView:) class func _make(_ map: MKMapView?) -> MKScaleView { .init(mapView: map) } }
// From before iOS 9
public extension MKPinAnnotationView {
  @objc(pinColor) var _pinColor: UInt {
    get { pinTintColor == .systemGreen ? 1 : pinTintColor == .systemPurple ? 2 : 0 }
    set { pinTintColor = newValue == 1 ? .systemGreen : newValue == 2 ? .systemPurple : .systemRed }
  }
}

// From before iOS 7, when each overlay had a view. The view lies on no screen: it has a renderer, which draws for it.
@objc(MKOverlayView) @objcMembers open class MKOverlayView: UIView {
  @nonobjc final let drawer: MKOverlayRenderer
  public var overlay: any MKOverlay { drawer.overlay }
  @objc(initWithOverlay:) public init(overlay: any MKOverlay) { drawer = MKOverlayRenderer(overlay: overlay); super.init(frame: .zero) }
  @nonobjc init(drawer: MKOverlayRenderer) { self.drawer = drawer; super.init(frame: .zero) }
  public required init?(coder: NSCoder) { drawer = MKOverlayRenderer(); super.init(coder: coder) }
  open override var alpha: CGFloat { didSet { drawer.alpha = alpha } }
  open override func setNeedsDisplay() { drawer.setNeedsDisplay() }
  @objc(pointForMapPoint:) open dynamic func _point(_ p: MKMapPoint) -> CGPoint { drawer.point(for: p) }
  @objc(mapPointForPoint:) open dynamic func _mapPoint(_ p: CGPoint) -> MKMapPoint { drawer.mapPoint(for: p) }
  @objc(rectForMapRect:) open dynamic func _rect(_ r: MKMapRect) -> CGRect { drawer.rect(for: r) }
  @objc(mapRectForRect:) open dynamic func _mapRect(_ r: CGRect) -> MKMapRect { drawer.mapRect(for: r) }
  @objc(canDrawMapRect:zoomScale:) open dynamic func _canDraw(_ r: MKMapRect, _ zoomScale: CGFloat) -> Bool { true }
  @objc(drawMapRect:zoomScale:inContext:) open dynamic func _draw(_ r: MKMapRect, _ zoomScale: CGFloat, _ context: CGContext) { drawer.draw(r, zoomScale: zoomScale, in: context) }
  @objc(setNeedsDisplayInMapRect:) open dynamic func _setNeedsDisplay(_ r: MKMapRect) { drawer.setNeedsDisplay() }
  @objc(setNeedsDisplayInMapRect:zoomScale:) open dynamic func _setNeedsDisplay(_ r: MKMapRect, _ zoomScale: CGFloat) { drawer.setNeedsDisplay() }
}
@objc(MKOverlayPathView) @objcMembers open class MKOverlayPathView: MKOverlayView {
  @nonobjc final var pen: MKOverlayPathRenderer { drawer as! MKOverlayPathRenderer }
  @objc(initWithOverlay:) public override init(overlay: any MKOverlay) { super.init(drawer: MKOverlayPathRenderer(overlay: overlay)) }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  @nonobjc override init(drawer: MKOverlayRenderer) { super.init(drawer: drawer) }
  public var fillColor: UIColor? { get { pen.fillColor } set { pen.fillColor = newValue } }
  public var strokeColor: UIColor? { get { pen.strokeColor } set { pen.strokeColor = newValue } }
  public var lineWidth: CGFloat { get { pen.lineWidth } set { pen.lineWidth = newValue } }
  public var lineJoin: CGLineJoin { get { pen.lineJoin } set { pen.lineJoin = newValue } }
  public var lineCap: CGLineCap { get { pen.lineCap } set { pen.lineCap = newValue } }
  public var miterLimit: CGFloat { get { pen.miterLimit } set { pen.miterLimit = newValue } }
  public var lineDashPhase: CGFloat { get { pen.lineDashPhase } set { pen.lineDashPhase = newValue } }
  public var lineDashPattern: [NSNumber]? { get { pen.lineDashPattern } set { pen.lineDashPattern = newValue } }
  public var path: CGPath? { get { pen.path } set { pen.path = newValue } }
  @objc(createPath) open dynamic func createPath() { pen.createPath() }
  @objc(invalidatePath) open dynamic func invalidatePath() { pen.invalidatePath() }
  @objc(applyStrokePropertiesToContext:atZoomScale:) open dynamic func _stroke(_ context: CGContext, _ zoomScale: CGFloat) { pen.applyStrokeProperties(to: context, atZoomScale: zoomScale) }
  @objc(applyFillPropertiesToContext:atZoomScale:) open dynamic func _fill(_ context: CGContext, _ zoomScale: CGFloat) { pen.applyFillProperties(to: context, atZoomScale: zoomScale) }
  @objc(strokePath:inContext:) open dynamic func _stroke(_ path: CGPath, in context: CGContext) { pen.strokePath(path, in: context) }
  @objc(fillPath:inContext:) open dynamic func _fill(_ path: CGPath, in context: CGContext) { pen.fillPath(path, in: context) }
}
@objc(MKPolygonView) @objcMembers open class MKPolygonView: MKOverlayPathView {
  public var polygon: MKPolygon { overlay as! MKPolygon }
  @objc(initWithPolygon:) public init(polygon: MKPolygon) { super.init(drawer: MKPolygonRenderer(polygon: polygon)) }
  @objc(initWithOverlay:) public override init(overlay: any MKOverlay) { super.init(drawer: MKPolygonRenderer(overlay: overlay)) }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
}
@objc(MKPolylineView) @objcMembers open class MKPolylineView: MKOverlayPathView {
  public var polyline: MKPolyline { overlay as! MKPolyline }
  @objc(initWithPolyline:) public init(polyline: MKPolyline) { super.init(drawer: MKPolylineRenderer(polyline: polyline)) }
  @objc(initWithOverlay:) public override init(overlay: any MKOverlay) { super.init(drawer: MKPolylineRenderer(overlay: overlay)) }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
}
@objc(MKCircleView) @objcMembers open class MKCircleView: MKOverlayPathView {
  public var circle: MKCircle { overlay as! MKCircle }
  @objc(initWithCircle:) public init(circle: MKCircle) { super.init(drawer: MKCircleRenderer(circle: circle)) }
  @objc(initWithOverlay:) public override init(overlay: any MKOverlay) { super.init(drawer: MKCircleRenderer(overlay: overlay)) }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
}
/// Lets the view draw if the app wrote its class, and else the renderer itself, which draws sharper.
final class ViewRenderer: MKOverlayRenderer {
  let view: MKOverlayView
  init(_ view: MKOverlayView) {
    self.view = view
    super.init(overlay: view.overlay)
    (standIn, standInDraws) = (view.drawer, String(reflecting: type(of: view)).hasPrefix("MapKit."))
    (alpha, view.drawer.alpha) = (view.alpha, view.alpha)
  }
  override func canDraw(_ mapRect: MKMapRect, zoomScale: MKZoomScale) -> Bool { MainActor.assumeIsolated { view._canDraw(mapRect, zoomScale) } }
  override func draw(_ mapRect: MKMapRect, zoomScale: MKZoomScale, in context: CGContext) { nonisolated(unsafe) let context = context; MainActor.assumeIsolated { view._draw(mapRect, zoomScale, context) } }
}
public extension MKMapView {
  @objc(viewForOverlay:) func _view(forOverlay overlay: any MKOverlay) -> MKOverlayView? { (renderer(for: overlay) as? ViewRenderer)?.view }
}
public extension NSValue {
  @objc(valueWithMKCoordinate:) class func _make(_ place: CLLocationCoordinate2D) -> NSValue { .init(mkCoordinate: place) }
  @objc(valueWithMKCoordinateSpan:) class func _make(_ span: MKCoordinateSpan) -> NSValue { .init(mkCoordinateSpan: span) }
  @objc(MKCoordinateValue) var _place: CLLocationCoordinate2D { mkCoordinateValue }
  @objc(MKCoordinateSpanValue) var _span: MKCoordinateSpan { mkCoordinateSpanValue }
}

// Functions. The short ones are in MapKit.h.
@_cdecl("MKCoordinateRegionMakeWithDistance") public func _c(_ center: CLLocationCoordinate2D, _ latitudinal: Double, _ longitudinal: Double) -> MKCoordinateRegion { .init(center: center, latitudinalMeters: latitudinal, longitudinalMeters: longitudinal) }
@_cdecl("MKCoordinateRegionForMapRect") public func _cRegion(_ rect: MKMapRect) -> MKCoordinateRegion { .init(rect) }
@_cdecl("MKMapPointForCoordinate") public func _cPoint(_ coordinate: CLLocationCoordinate2D) -> MKMapPoint { .init(coordinate) }
@_cdecl("MKCoordinateForMapPoint") public func _cPlace(_ point: MKMapPoint) -> CLLocationCoordinate2D { point.coordinate }
@_cdecl("MKMetersBetweenMapPoints") public func _cMeters(_ a: MKMapPoint, _ b: MKMapPoint) -> Double { a.distance(to: b) }
@_cdecl("MKMetersPerMapPointAtLatitude") public func _cMeters(_ latitude: Double) -> Double { MKMetersPerMapPointAtLatitude(latitude) }
@_cdecl("MKMapPointsPerMeterAtLatitude") public func _cPoints(_ latitude: Double) -> Double { MKMapPointsPerMeterAtLatitude(latitude) }
@_cdecl("MKRoadWidthAtZoomScale") public func _cRoad(_ scale: CGFloat) -> CGFloat { MKRoadWidthAtZoomScale(scale) }
@_cdecl("MKMapPointEqualToPoint") public func _cEqual(_ a: MKMapPoint, _ b: MKMapPoint) -> Bool { a == b }
@_cdecl("MKMapSizeEqualToSize") public func _cEqual(_ a: MKMapSize, _ b: MKMapSize) -> Bool { a == b }
@_cdecl("MKMapRectEqualToRect") public func _cEqual(_ a: MKMapRect, _ b: MKMapRect) -> Bool { a == b }
@_cdecl("MKMapRectUnion") public func _cUnion(_ a: MKMapRect, _ b: MKMapRect) -> MKMapRect { a.union(b) }
@_cdecl("MKMapRectIntersection") public func _cIntersection(_ a: MKMapRect, _ b: MKMapRect) -> MKMapRect { a.intersection(b) }
@_cdecl("MKMapRectInset") public func _cInset(_ r: MKMapRect, _ dx: Double, _ dy: Double) -> MKMapRect { r.insetBy(dx: dx, dy: dy) }
@_cdecl("MKMapRectOffset") public func _cOffset(_ r: MKMapRect, _ dx: Double, _ dy: Double) -> MKMapRect { r.offsetBy(dx: dx, dy: dy) }
@_cdecl("MKMapRectContainsPoint") public func _cContains(_ r: MKMapRect, _ p: MKMapPoint) -> Bool { r.contains(p) }
@_cdecl("MKMapRectContainsRect") public func _cContains(_ a: MKMapRect, _ b: MKMapRect) -> Bool { a.contains(b) }
@_cdecl("MKMapRectIntersectsRect") public func _cIntersects(_ a: MKMapRect, _ b: MKMapRect) -> Bool { a.intersects(b) }
@_cdecl("MKMapRectSpans180thMeridian") public func _cSpans(_ r: MKMapRect) -> Bool { r.spans180thMeridian }
@_cdecl("MKMapRectRemainder") public func _cRemainder(_ r: MKMapRect) -> MKMapRect { r.remainder }

/// [[type alloc] initWithAnnotation:reuseIdentifier:], in allocate.c
@_silgen_name("SIMMakeAnnotationView") func SIMMakeAnnotationView(_ type: AnyClass, _ annotation: (any MKAnnotation)?, _ identifier: NSString?) -> Unmanaged<AnyObject>
