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
  func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer { self.mapView?(mapView, rendererFor: overlay) ?? MKOverlayRenderer(overlay: overlay) }
  func mapView(_ mapView: MKMapView, didAdd views: [MKAnnotationView]) { self.mapView?(mapView, didAdd: views) }
  func mapView(_ mapView: MKMapView, didAdd renderers: [MKOverlayRenderer]) { self.mapView?(mapView, didAdd: renderers) }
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
