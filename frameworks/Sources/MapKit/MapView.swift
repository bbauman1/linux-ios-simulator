import CoreGraphics
import CoreLocation
import FoundationAdditions
@_exported import UIKit

public enum MKMapType: UInt, Sendable { case standard, satellite, hybrid, satelliteFlyover, hybridFlyover, mutedStandard }
/*@objc*/ public enum MKUserTrackingMode: Int, Sendable { case none, follow, followWithHeading }
public enum MKOverlayLevel: Int, Sendable { case aboveRoads, aboveLabels }

/*@objc(MKMapConfiguration)*/ open class MKMapConfiguration: NSObject, @unchecked Sendable {
  override init() {}
  public enum ElevationStyle: Int, Sendable { case flat, realistic }
  open var elevationStyle = ElevationStyle.flat
}
/*@objc(MKStandardMapConfiguration)*/ open class MKStandardMapConfiguration: MKMapConfiguration, @unchecked Sendable {
  public enum EmphasisStyle: Int, Sendable { case `default`, muted }
  open var emphasisStyle = EmphasisStyle.default, pointOfInterestFilter: MKPointOfInterestFilter?, showsTraffic = false
  public override init() {}
  public init(elevationStyle: ElevationStyle, emphasisStyle: EmphasisStyle = .default) { super.init(); self.elevationStyle = elevationStyle; self.emphasisStyle = emphasisStyle }
  public convenience init(emphasisStyle: EmphasisStyle) { self.init(elevationStyle: .flat, emphasisStyle: emphasisStyle) }
}
/*@objc(MKImageryMapConfiguration)*/ open class MKImageryMapConfiguration: MKMapConfiguration, @unchecked Sendable {
  public override init() {}
  public init(elevationStyle: ElevationStyle) { super.init(); self.elevationStyle = elevationStyle }
}
/*@objc(MKHybridMapConfiguration)*/ open class MKHybridMapConfiguration: MKMapConfiguration, @unchecked Sendable { open var pointOfInterestFilter: MKPointOfInterestFilter?, showsTraffic = false
  public override init() {}
  public init(elevationStyle: ElevationStyle) { super.init(); self.elevationStyle = elevationStyle }
}

/*@objc(MKMapCamera)*/ open class MKMapCamera: NSObject, NSCopying, @unchecked Sendable {
  open var centerCoordinate = CLLocationCoordinate2D(), centerCoordinateDistance: CLLocationDistance = 0, pitch: CGFloat = 0, heading: CLLocationDirection = 0
  open var altitude: CLLocationDistance { get { centerCoordinateDistance } set { centerCoordinateDistance = newValue } }
  public override init() {}
  public convenience init(lookingAtCenter center: CLLocationCoordinate2D, fromDistance distance: CLLocationDistance, pitch: CGFloat, heading: CLLocationDirection) {
    self.init()
    centerCoordinate = center; centerCoordinateDistance = distance; self.pitch = pitch; self.heading = heading
  }
  public convenience init(lookingAtCenter center: CLLocationCoordinate2D, fromEyeCoordinate eye: CLLocationCoordinate2D, eyeAltitude: CLLocationDistance) {
    let a = CLLocation(latitude: center.latitude, longitude: center.longitude), b = CLLocation(latitude: eye.latitude, longitude: eye.longitude), away = a.distance(from: b)
    let p = MKMapPoint(center), q = MKMapPoint(eye)
    self.init(lookingAtCenter: center, fromDistance: hypot(away, eyeAltitude), pitch: atan2(away, eyeAltitude) * 180 / .pi, heading: away < 1 ? 0 : (atan2(p.x - q.x, q.y - p.y) * 180 / .pi + 360).truncatingRemainder(dividingBy: 360))
  }
  open func copy(with zone: NSZone? = nil) -> Any { MKMapCamera(lookingAtCenter: centerCoordinate, fromDistance: centerCoordinateDistance, pitch: pitch, heading: heading) }
}

/// How near and far the camera goes.
/*@objc(MKMapCameraZoomRange)*/ open class MKMapCameraZoomRange: NSObject, @unchecked Sendable {
  public let minCenterCoordinateDistance: CLLocationDistance, maxCenterCoordinateDistance: CLLocationDistance
  public init?(minCenterCoordinateDistance: CLLocationDistance = MKMapCameraZoomDefault, maxCenterCoordinateDistance: CLLocationDistance = MKMapCameraZoomDefault) {
    guard minCenterCoordinateDistance < 0 || maxCenterCoordinateDistance < 0 || minCenterCoordinateDistance <= maxCenterCoordinateDistance else { return nil }
    self.minCenterCoordinateDistance = minCenterCoordinateDistance; self.maxCenterCoordinateDistance = maxCenterCoordinateDistance
  }
}
public let MKMapCameraZoomDefault: CLLocationDistance = -1
/// Where the middle of the map may be.
/*@objc(MKMapCameraBoundary)*/ open class MKMapCameraBoundary: NSObject, @unchecked Sendable {
  public let mapRect: MKMapRect
  open var region: MKCoordinateRegion { .init(mapRect) }
  public init?(mapRect: MKMapRect) { guard !mapRect.isNull else { return nil }; self.mapRect = mapRect }
  public convenience init?(coordinateRegion region: MKCoordinateRegion) { self.init(mapRect: region.mapRect) }
}

#if SIM_OBJC_RUNTIME
@objc @preconcurrency @MainActor public protocol MKMapViewDelegate: NSObjectProtocol {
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
#else
@preconcurrency @MainActor public protocol MKMapViewDelegate: AnyObject {
  func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView?
  func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer
  func mapView(_ mapView: MKMapView, didAdd views: [MKAnnotationView])
  func mapView(_ mapView: MKMapView, didAdd renderers: [MKOverlayRenderer])
  func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool)
  func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool)
  func mapViewDidChangeVisibleRegion(_ mapView: MKMapView)
  func mapViewWillStartLoadingMap(_ mapView: MKMapView)
  func mapViewWillStartRenderingMap(_ mapView: MKMapView)
  func mapViewWillStartLocatingUser(_ mapView: MKMapView)
  func mapViewDidStopLocatingUser(_ mapView: MKMapView)
  func mapViewDidFinishLoadingMap(_ mapView: MKMapView)
  func mapViewDidFailLoadingMap(_ mapView: MKMapView, withError error: any Error)
  func mapViewDidFinishRenderingMap(_ mapView: MKMapView, fullyRendered: Bool)
  func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView)
  func mapView(_ mapView: MKMapView, didDeselect view: MKAnnotationView)
  func mapView(_ mapView: MKMapView, didSelect annotation: any MKAnnotation)
  func mapView(_ mapView: MKMapView, didDeselect annotation: any MKAnnotation)
  func mapView(_ mapView: MKMapView, annotationView view: MKAnnotationView, calloutAccessoryControlTapped control: UIControl)
  func mapView(_ mapView: MKMapView, annotationView view: MKAnnotationView, didChange newState: MKAnnotationView.DragState, fromOldState oldState: MKAnnotationView.DragState)
  func mapView(_ mapView: MKMapView, didUpdate userLocation: MKUserLocation)
  func mapView(_ mapView: MKMapView, didFailToLocateUserWithError error: any Error)
  func mapView(_ mapView: MKMapView, didChange mode: MKUserTrackingMode, animated: Bool)
  func mapView(_ mapView: MKMapView, clusterAnnotationForMemberAnnotations memberAnnotations: [any MKAnnotation]) -> MKClusterAnnotation
  func mapView(_ mapView: MKMapView, selectionAccessoryFor annotation: any MKAnnotation) -> MKSelectionAccessory?
}
extension MKMapViewDelegate {
  public func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView? { _simMissing(); return nil }
  public func mapView(_ mapView: MKMapView, selectionAccessoryFor annotation: any MKAnnotation) -> MKSelectionAccessory? { _simMissing(); return nil }
  public func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer { _simMissing(); return MKOverlayRenderer(overlay: overlay) }
  public func mapView(_ mapView: MKMapView, didAdd views: [MKAnnotationView]) {}
  public func mapView(_ mapView: MKMapView, didAdd renderers: [MKOverlayRenderer]) {}
  public func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool) {}
  public func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {}
  public func mapViewDidChangeVisibleRegion(_ mapView: MKMapView) {}
  public func mapViewWillStartLoadingMap(_ mapView: MKMapView) {}
  public func mapViewWillStartRenderingMap(_ mapView: MKMapView) {}
  public func mapViewWillStartLocatingUser(_ mapView: MKMapView) {}
  public func mapViewDidStopLocatingUser(_ mapView: MKMapView) {}
  public func mapViewDidFinishLoadingMap(_ mapView: MKMapView) {}
  public func mapViewDidFailLoadingMap(_ mapView: MKMapView, withError error: any Error) {}
  public func mapViewDidFinishRenderingMap(_ mapView: MKMapView, fullyRendered: Bool) {}
  public func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {}
  public func mapView(_ mapView: MKMapView, didDeselect view: MKAnnotationView) {}
  public func mapView(_ mapView: MKMapView, didSelect annotation: any MKAnnotation) {}
  public func mapView(_ mapView: MKMapView, didDeselect annotation: any MKAnnotation) {}
  public func mapView(_ mapView: MKMapView, annotationView view: MKAnnotationView, calloutAccessoryControlTapped control: UIControl) {}
  public func mapView(_ mapView: MKMapView, annotationView view: MKAnnotationView, didChange newState: MKAnnotationView.DragState, fromOldState oldState: MKAnnotationView.DragState) {}
  public func mapView(_ mapView: MKMapView, didUpdate userLocation: MKUserLocation) {}
  public func mapView(_ mapView: MKMapView, didFailToLocateUserWithError error: any Error) {}
  public func mapView(_ mapView: MKMapView, didChange mode: MKUserTrackingMode, animated: Bool) {}
  public func mapView(_ mapView: MKMapView, clusterAnnotationForMemberAnnotations memberAnnotations: [any MKAnnotation]) -> MKClusterAnnotation { _simMissing(); return .init(memberAnnotations: memberAnnotations) }
}
#endif

/*@objc(MKMapView)*/ @preconcurrency @MainActor open class MKMapView: UIView {
  /*@objc*/ @IBOutlet open weak var delegate: (any MKMapViewDelegate)?
  open var mapType = MKMapType.standard { didSet { refresh() } }
  open var preferredConfiguration: MKMapConfiguration = MKStandardMapConfiguration() {
    didSet {
      if let standard = preferredConfiguration as? MKStandardMapConfiguration { mapType = standard.emphasisStyle == .muted ? .mutedStandard : .standard; pointOfInterestFilter = standard.pointOfInterestFilter }
      else if let hybrid = preferredConfiguration as? MKHybridMapConfiguration { mapType = .hybrid; pointOfInterestFilter = hybrid.pointOfInterestFilter }
      else { mapType = .satellite }
    }
  }
  open var isZoomEnabled = true, isScrollEnabled = true, isPitchEnabled = true, isRotateEnabled = true
  open var showsCompass = true { didSet { setNeedsLayout() } }
  open var showsScale = false { didSet { setNeedsLayout() } }
  open var showsUserTrackingButton = false { didSet { setNeedsLayout() } }
  open var pitchButtonVisibility = MKFeatureVisibility.adaptive
  /// There is no traffic to show.
  open var showsTraffic = false
  open var showsBuildings = true { didSet { refresh() } }
  open var showsPointsOfInterest = true { didSet { refresh() } }
  open var pointOfInterestFilter: MKPointOfInterestFilter? { didSet { refresh() } }
  open private(set) var userTrackingMode = MKUserTrackingMode.none
  public let userLocation = MKUserLocation()
  open var isUserLocationVisible: Bool { userLocation.location.map { bounds.contains(projection.point($0.coordinate)) } ?? false }
  open var showsUserLocation = false { didSet { if showsUserLocation != oldValue { locate() } } }
  open private(set) var annotations: [any MKAnnotation] = [], selectedAnnotations: [any MKAnnotation] = []
  open var overlays: [any MKOverlay] { shapes.map(\.overlay) }
  open var annotationVisibleRect: CGRect { bounds }

  // What a storyboard sets, under the names that it uses
  @objc func setMapType(_ kind: Int) { mapType = MKMapType(rawValue: UInt(kind)) ?? .standard }
  @objc func setZoomEnabled(_ on: Bool) { isZoomEnabled = on }
  @objc func setScrollEnabled(_ on: Bool) { isScrollEnabled = on }
  @objc func setRotateEnabled(_ on: Bool) { isRotateEnabled = on }
  @objc func setPitchEnabled(_ on: Bool) { isPitchEnabled = on }
  @objc func setShowsUserLocation(_ on: Bool) { showsUserLocation = on }
  @objc func setShowsCompass(_ on: Bool) { showsCompass = on }
  @objc func setShowsScale(_ on: Bool) { showsScale = on }
  @objc func setShowsTraffic(_ on: Bool) { showsTraffic = on }
  @objc func setShowsBuildings(_ on: Bool) { showsBuildings = on }
  @objc func setShowsPointsOfInterest(_ on: Bool) { showsPointsOfInterest = on }

  /// What the app asked to see, until a finger moves the map. It is fitted again when the size changes.
  private enum Aim { case rect(MKMapRect, UIEdgeInsets), camera(MKMapCamera) }
  private var aim: Aim? = .rect(MKMapRect.world.insetBy(dx: MKMapSize.world.width * 0.1, dy: MKMapSize.world.height * 0.1), .zero)
  private(set) var projection = Projection(.world, in: .zero)
  private var shapes: [(overlay: any MKOverlay, level: MKOverlayLevel)] = [], renderers: [ObjectIdentifier: MKOverlayRenderer] = [:]
  private var views: [ObjectIdentifier: MKAnnotationView] = [:], classes: [String: MKAnnotationView.Type] = [:], spare: [String: [MKAnnotationView]] = [:]
  private var clusters: [MKClusterAnnotation] = [], clusterScale = (0.0, 0.0), clustersAreOld = true
  private let feed = PictureFeed(), ground = UIImageView(), names = UIImageView(), low = Shapes(), high = Shapes()
  private let callout = Callout(), credit = UILabel(), compass = MKCompassView(), ruler = MKScaleView(), tracker = MKUserTrackingButton(type: .system)
  private var fingers: Fingers!, flight: Flight?, started = false, told = false, locations: Locations?

  /// Draws shapes, below or above the names on the map.
  private final class Shapes: UIView {
    var paint: ((CGContext) -> Void)?
    override func draw(_ rect: CGRect) { if let context = UIGraphicsGetCurrentContext() { paint?(context) } }
  }

  public override init(frame: CGRect) { super.init(frame: frame); setUp() }
  public required init?(coder: NSCoder) { super.init(coder: coder); setUp() }
  private func setUp() {
    clipsToBounds = true; isMultipleTouchEnabled = true
    low.paint = { [weak self] in self?.paint($0, .aboveRoads) }; high.paint = { [weak self] in self?.paint($0, .aboveLabels) }
    for view in [ground, low, names, high] as [UIView] { view.isUserInteractionEnabled = false; view.accessibilityElementsHidden = true; view.backgroundColor = .clear; view.isOpaque = false; addSubview(view) }
    low.contentMode = .redraw; high.contentMode = .redraw
    credit.font = .systemFont(ofSize: 8.5); credit.accessibilityElementsHidden = true
    callout.isHidden = true; callout.tapped = { [weak self] control in
      guard let self, let selected = selectedAnnotations.first, let view = view(for: selected) else { return }
      delegate?.mapView(self, annotationView: view, calloutAccessoryControlTapped: control)
    }
    ruler.alpha = 0; compass.mapView = self; ruler.mapView = self; tracker.mapView = self
    for view in [credit, ruler, tracker, compass, callout] as [UIView] { addSubview(view) }
    feed.onChange = { [weak self] in self?.show() }
    fingers = Fingers(self)
  }

  // MARK: What is visible

  private func fitted(_ rect: MKMapRect, _ padding: UIEdgeInsets, _ size: CGSize) -> Projection {
    .fitting(rect, in: size, top: padding.top, left: padding.left, bottom: padding.bottom, right: padding.right)
  }
  private func seen(from camera: MKMapCamera, _ size: CGSize) -> Projection {
    Projection(lookingAt: camera.centerCoordinate, from: camera.centerCoordinateDistance, in: size, heading: camera.heading, pitch: camera.pitch)
  }
  /// What the view will show once it has a size.
  private var planned: Projection {
    let size = bounds.isEmpty ? CGSize(width: 1, height: 1) : bounds.size
    switch aim {
    case .rect(let rect, let padding)?: return bounds.isEmpty ? Projection(center: .init(x: rect.midX, y: rect.midY), scale: 1, size: CGSize(width: rect.width, height: rect.height)) : fitted(rect, padding, size)
    case .camera(let camera)?: return seen(from: camera, size)
    case nil: return projection
    }
  }
  private var now: Projection { projection.size == bounds.size && !bounds.isEmpty && flight == nil ? projection : flight?.end ?? planned }

  open var cameraZoomRange: MKMapCameraZoomRange! = MKMapCameraZoomRange() { didSet { move(to: now, animated: false) } }
  open func setCameraZoomRange(_ range: MKMapCameraZoomRange?, animated: Bool) { cameraZoomRange = range }
  open var cameraBoundary: MKMapCameraBoundary? { didSet { move(to: now, animated: false) } }
  open func setCameraBoundary(_ boundary: MKMapCameraBoundary?, animated: Bool) { cameraBoundary = boundary }
  /// Keeps the camera where the app allows it to be.
  func limited(_ p: Projection) -> Projection {
    var p = p
    if let range = cameraZoomRange, p.size.height > 0 {
      let meters = p.meters
      if range.minCenterCoordinateDistance > 0, meters < range.minCenterCoordinateDistance { p.scale *= range.minCenterCoordinateDistance / meters }
      if range.maxCenterCoordinateDistance > 0, meters > range.maxCenterCoordinateDistance { p.scale *= range.maxCenterCoordinateDistance / meters }
    }
    if let rect = cameraBoundary?.mapRect { p.center.x = min(max(p.center.x, rect.minX), rect.maxX); p.center.y = min(max(p.center.y, rect.minY), rect.maxY) }
    return p
  }

  open var visibleMapRect: MKMapRect { get { now.bounds } set { setVisibleMapRect(newValue, animated: false) } }
  open var region: MKCoordinateRegion {
    get {
      if bounds.isEmpty, case .rect(let rect, _)? = aim { return .init(rect) }
      return now.region
    }
    set { setRegion(newValue, animated: false) }
  }
  open var centerCoordinate: CLLocationCoordinate2D { get { now.center.coordinate } set { setCenter(newValue, animated: false) } }
  open var camera: MKMapCamera {
    get { let p = now; return .init(lookingAtCenter: p.center.coordinate, fromDistance: p.meters, pitch: p.pitch, heading: p.heading) }
    set { setCamera(newValue, animated: false) }
  }
  open func setCamera(_ camera: MKMapCamera, animated: Bool) {
    let camera = camera.copy() as! MKMapCamera
    go(.camera(camera), animated: animated)
  }
  open func setRegion(_ region: MKCoordinateRegion, animated: Bool) { setVisibleMapRect(Projection.rect(around: region), animated: animated) }
  open func setCenter(_ coordinate: CLLocationCoordinate2D, animated: Bool) {
    if bounds.isEmpty, case .rect(let rect, let padding)? = aim {
      let p = MKMapPoint(coordinate)
      return go(.rect(.init(x: p.x - rect.width / 2, y: p.y - rect.height / 2, width: rect.width, height: rect.height), padding), animated: false)
    }
    let camera = camera; camera.centerCoordinate = coordinate
    // The distance is in meters, which are longer on a map near the poles. The scale stays as it is.
    var new = now; new.center = .init(coordinate)
    camera.centerCoordinateDistance = new.meters
    go(.camera(camera), animated: animated)
  }
  open func setVisibleMapRect(_ rect: MKMapRect, animated: Bool) { setVisibleMapRect(rect, edgePadding: .zero, animated: animated) }
  open func setVisibleMapRect(_ rect: MKMapRect, edgePadding: UIEdgeInsets, animated: Bool) {
    guard !rect.isNull, rect.width.isFinite, rect.height.isFinite else { return }
    go(.rect(rect, edgePadding), animated: animated)
  }
  private func go(_ new: Aim, animated: Bool) {
    flight?.stop(); flight = nil
    aim = new
    delegate?.mapView(self, regionWillChangeAnimated: animated)
    guard animated, started, window != nil, !bounds.isEmpty, UIView.areAnimationsEnabled else {
      if !bounds.isEmpty { projection = limited(planned); refresh() }
      delegate?.mapViewDidChangeVisibleRegion(self)
      delegate?.mapView(self, regionDidChangeAnimated: animated)
      return
    }
    fly(to: limited(planned)) { [weak self] in guard let self else { return }; delegate?.mapView(self, regionDidChangeAnimated: true) }
  }
  private func fly(to end: Projection, coasting speed: Double? = nil, _ done: @escaping () -> Void) {
    flight = Flight(from: projection, to: end, coasting: speed) { [weak self] p, ended in
      guard let self else { return }
      projection = p; refresh()
      delegate?.mapViewDidChangeVisibleRegion(self)
      if ended { flight = nil; done() }
    }
  }
  private func move(to p: Projection, animated: Bool) { guard !bounds.isEmpty else { return }; projection = limited(p); refresh() }

  // From fingers

  func beginMoving() {
    flight?.stop(); flight = nil; aim = nil
    if userTrackingMode != .none { setUserTrackingMode(.none, animated: false) }
    isFollowing = true
    delegate?.mapView(self, regionWillChangeAnimated: false)
  }
  private var isFollowing = false
  func keepMoving(to p: Projection) { projection = limited(p); refresh(); delegate?.mapViewDidChangeVisibleRegion(self) }
  func endMoving(animated: Bool = false) { isFollowing = false; delegate?.mapView(self, regionDidChangeAnimated: animated) }
  /// After a finger lifted, or a tap on a control.
  func glide(to p: Projection, coasting speed: Double? = nil) {
    aim = nil
    fly(to: limited(p), coasting: speed) { [weak self] in self?.endMoving(animated: true) }
  }
  func turnNorth() { flight?.stop(); delegate?.mapView(self, regionWillChangeAnimated: true); var p = projection; p.set(heading: 0, pitch: p.pitch); glide(to: p) }

  open func regionThatFits(_ region: MKCoordinateRegion) -> MKCoordinateRegion { bounds.isEmpty ? region : Projection(Projection.rect(around: region), in: bounds.size).region }
  open func mapRectThatFits(_ rect: MKMapRect) -> MKMapRect { mapRectThatFits(rect, edgePadding: .zero) }
  open func mapRectThatFits(_ rect: MKMapRect, edgePadding: UIEdgeInsets) -> MKMapRect { bounds.isEmpty ? rect : fitted(rect, edgePadding, bounds.size).rect }
  open func showAnnotations(_ annotations: [any MKAnnotation], animated: Bool) {
    addAnnotations(annotations.filter { new in !self.annotations.contains { $0 === new } })
    let places = annotations.map(\.coordinate)
    if places.count == 1 { return setVisibleMapRect(.around(places), animated: animated) }
    // Balloons stand above their places, so there is more room at the top.
    if places.count > 1 { setVisibleMapRect(.around(places, room: 0), edgePadding: .init(top: 85, left: 40, bottom: 35, right: 40), animated: animated) }
  }

  open func convert(_ coordinate: CLLocationCoordinate2D, toPointTo view: UIView?) -> CGPoint { convert(now.point(coordinate), to: view) }
  open func convert(_ point: CGPoint, toCoordinateFrom view: UIView?) -> CLLocationCoordinate2D { now.coordinate(convert(point, from: view)) }
  open func convert(_ region: MKCoordinateRegion, toRectTo view: UIView?) -> CGRect {
    let rect = region.mapRect, now = now
    let corners = [(rect.minX, rect.minY), (rect.maxX, rect.minY), (rect.minX, rect.maxY), (rect.maxX, rect.maxY)].map { now.point(MKMapPoint(x: $0.0, y: $0.1)) }
    return convert(corners.reduce(CGRect.null) { $0.union(CGRect(origin: $1, size: .zero)) }, to: view)
  }
  open func convert(_ rect: CGRect, toRegionFrom view: UIView?) -> MKCoordinateRegion {
    let r = convert(rect, from: view), now = now
    let corners = [r.origin, CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.minX, y: r.maxY), CGPoint(x: r.maxX, y: r.maxY)].map(now.mapPoint)
    return .init(corners.reduce(MKMapRect.null) { $0.union(.init(origin: $1, size: .init())) })
  }

  // MARK: Annotations

  open func addAnnotation(_ annotation: any MKAnnotation) { addAnnotations([annotation]) }
  open func addAnnotations(_ new: [any MKAnnotation]) {
    for case let point as MKPointAnnotation in new {
      point.listeners[ObjectIdentifier(self)] = { [weak self, weak point] in
        if Thread.isMainThread { MainActor.assumeIsolated { if let point { self?.moved(point) } } } else { DispatchQueue.main.async { if let point { self?.moved(point) } } }
      }
    }
    annotations += new; clustersAreOld = true; if started { show(new) }; setNeedsLayout() }
  open func removeAnnotation(_ annotation: any MKAnnotation) {
    annotations.removeAll { $0 === annotation }
    clustersAreOld = true
    drop(annotation)
    setNeedsLayout()
  }
  /// The app gave it another place. Inside of an animation, its view travels there.
  private func moved(_ point: MKPointAnnotation) {
    guard let view = views[ObjectIdentifier(point)], projection.size == bounds.size else { return }
    let p = projection.point(point.coordinate)
    view.center = CGPoint(x: p.x + view.centerOffset.x, y: p.y + view.centerOffset.y)
    clustersAreOld = clustersAreOld || view.clusteringIdentifier != nil
    setNeedsLayout()
  }
  private func drop(_ annotation: any MKAnnotation) {
    (annotation as? MKPointAnnotation)?.listeners[ObjectIdentifier(self)] = nil
    if selectedAnnotations.contains(where: { $0 === annotation }) { selectedAnnotations.removeAll { $0 === annotation }; callout.isHidden = true }
    guard let view = views.removeValue(forKey: ObjectIdentifier(annotation)) else { return }
    view.removeFromSuperview(); view.cluster = nil; view.isHidden = false
    if let id = view.reuseIdentifier { spare[id, default: []].append(view) }
  }
  open func removeAnnotations(_ old: [any MKAnnotation]) { old.forEach(removeAnnotation) }
  open func annotations(in rect: MKMapRect) -> Set<AnyHashable> {
    Set((annotations + clusters).filter { rect.contains(MKMapPoint($0.coordinate)) }.compactMap { ($0 as? NSObject).map(AnyHashable.init) })
  }
  open func view(for annotation: any MKAnnotation) -> MKAnnotationView? { views[ObjectIdentifier(annotation)] }
  open func register(_ viewClass: AnyClass?, forAnnotationViewWithReuseIdentifier identifier: String) { classes[identifier] = viewClass as? MKAnnotationView.Type }
  open func dequeueReusableAnnotationView(withIdentifier identifier: String) -> MKAnnotationView? {
    guard let view = spare[identifier]?.popLast() else { return classes[identifier].map { _simMake($0, annotation: nil, reuseIdentifier: identifier) } }
    view.prepareForReuse()
    return view
  }
  open func dequeueReusableAnnotationView(withIdentifier identifier: String, for annotation: any MKAnnotation) -> MKAnnotationView {
    let view = dequeueReusableAnnotationView(withIdentifier: identifier) ?? MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: identifier)
    if let feature = annotation as? MKMapFeatureAnnotation, let marker = view as? MKMarkerAnnotationView { marker.markerTintColor = feature.iconStyle?.backgroundColor; marker.glyphImage = feature.iconStyle?.image }
    view.annotation = annotation
    return view
  }
  private func show(_ new: [any MKAnnotation]) {
    var added: [MKAnnotationView] = []
    for annotation in new where views[ObjectIdentifier(annotation)] == nil {
      let standard = annotation is MKClusterAnnotation ? MKMapViewDefaultClusterAnnotationViewReuseIdentifier : MKMapViewDefaultAnnotationViewReuseIdentifier
      let view = delegate?.mapView(self, viewFor: annotation)
        ?? (annotation is MKUserLocation ? MKUserLocationView(annotation: annotation, reuseIdentifier: nil) : dequeueReusableAnnotationView(withIdentifier: standard, for: annotation))
      view.annotation = annotation
      view.accessibilityLabel = annotation.heading; view.isAccessibilityElement = annotation.heading != nil
      views[ObjectIdentifier(annotation)] = view
      insertSubview(view, belowSubview: credit)
      view.prepareForDisplay()
      if view.isSelected { view.setSelected(false, animated: false) }
      added.append(view)
    }
    if !added.isEmpty { delegate?.mapView(self, didAdd: added) }
  }
  open func selectAnnotation(_ annotation: any MKAnnotation, animated: Bool) {
    guard !selectedAnnotations.contains(where: { $0 === annotation }) else { return }
    for old in selectedAnnotations { deselectAnnotation(old, animated: false) }
    selectedAnnotations = [annotation]
    if started { show([annotation].filter { new in annotations.contains { $0 === new } }) }
    if let view = view(for: annotation) {
      view.setSelected(true, animated: animated)
      if view.canShowCallout, annotation.heading != nil { (view as? MKMarkerAnnotationView)?.isDot = true; callout.fill(view, annotation); callout.isHidden = false }
      delegate?.mapView(self, didSelect: view)
    }
    delegate?.mapView(self, didSelect: annotation)
    if let accessory = delegate?.mapView(self, selectionAccessoryFor: annotation) { present(accessory, for: annotation) }
    setNeedsLayout()
  }
  func showCallout(_ title: String, _ subtitle: String, _ detail: UIView?) { callout.fill(title, subtitle, detail: detail); callout.isHidden = false; setNeedsLayout() }
  open func deselectAnnotation(_ annotation: (any MKAnnotation)?, animated: Bool) {
    guard let annotation, let index = selectedAnnotations.firstIndex(where: { $0 === annotation }) else { return }
    selectedAnnotations.remove(at: index)
    callout.isHidden = true
    if let card = shownCard { shownCard = nil; card.finished = nil; card.dismiss(animated: animated) }
    if let view = view(for: annotation) { view.setSelected(false, animated: animated); delegate?.mapView(self, didDeselect: view) }
    delegate?.mapView(self, didDeselect: annotation)
    if let old = chosen, old === annotation { chosen = nil; views.removeValue(forKey: ObjectIdentifier(old))?.removeFromSuperview() }
    setNeedsLayout()
  }
  /// The view under a finger, the uppermost first.
  func annotation(at p: CGPoint) -> MKAnnotationView? {
    subviews.reversed().lazy.compactMap { $0 as? MKAnnotationView }.first { !$0.isHidden && $0.isEnabled && $0.frame.insetBy(dx: -6, dy: -6).contains(p) }
  }
  /// The sheet of the selected annotation, which goes away with the selection.
  weak var shownCard: MKMapItemDetailViewController?
  /// The place of the map that is selected. It is an annotation only as long.
  private var chosen: MKMapFeatureAnnotation?
  open var selectableMapFeatures: MKMapFeatureOptions = []
  @_spi(SwiftUI) public func tapped(at p: CGPoint) {
    if let annotation = annotation(at: p)?.annotation { return selectAnnotation(annotation, animated: true) }
    let spot = feed.spot(at: p, in: projection).flatMap { selectableMapFeatures.contains(.init(rawValue: 1 << $0.kind.rawValue)) ? $0 : nil }
    for old in selectedAnnotations { deselectAnnotation(old, animated: true) }
    guard let spot else { return }
    let feature = MKMapFeatureAnnotation(spot)
    chosen = feature
    if started { show([feature]) }
    selectAnnotation(feature, animated: true)
  }
  func change(_ view: MKAnnotationView, to state: MKAnnotationView.DragState) {
    let old = view.dragState
    view.setDragState(state, animated: true)
    delegate?.mapView(self, annotationView: view, didChange: state, fromOldState: old)
  }

  /// Puts annotations of one kind that would cover each other into one. Only when the scale changed, so that clusters hold still while the map moves.
  private func cluster() {
    let key = (projection.scale, projection.heading + 1000 * projection.pitch)
    guard clustersAreOld || key != clusterScale else { return }
    let groups = Dictionary(grouping: annotations.compactMap { a in views[ObjectIdentifier(a)].map { (a, $0) } }.filter { pair in pair.1.clusteringIdentifier != nil && !selectedAnnotations.contains { $0 === pair.0 } }, by: { $0.1.clusteringIdentifier! })
    clustersAreOld = false; clusterScale = key
    guard !groups.isEmpty || !clusters.isEmpty else { return }
    var found: [[any MKAnnotation]] = []
    for (_, group) in groups.sorted(by: { $0.key < $1.key }) {
      var rest = group.map { (annotation: $0.0, view: $0.1, at: projection.point($0.0.coordinate)) }
      while !rest.isEmpty {
        let first = rest.removeFirst(), reach = max(first.view.bounds.width, first.view.bounds.height, 24) * 1.1
        let near = rest.filter { hypot($0.at.x - first.at.x, $0.at.y - first.at.y) < reach }
        if near.isEmpty { continue }
        rest.removeAll { hypot($0.at.x - first.at.x, $0.at.y - first.at.y) < reach }
        found.append([first.annotation] + near.map(\.annotation))
      }
    }
    var old = clusters
    clusters = found.map { members in
      let ids = Set(members.map { ObjectIdentifier($0) })
      if let i = old.firstIndex(where: { $0.memberAnnotations.count == ids.count && $0.memberAnnotations.allSatisfy { ids.contains(ObjectIdentifier($0)) } }) { return old.remove(at: i) }
      return delegate?.mapView(self, clusterAnnotationForMemberAnnotations: members) ?? MKClusterAnnotation(memberAnnotations: members)
    }
    old.forEach(drop)
    for annotation in annotations { views[ObjectIdentifier(annotation)].map { $0.cluster = nil; $0.isHidden = false } }
    show(clusters)
    for cluster in clusters {
      let view = view(for: cluster)
      for member in cluster.memberAnnotations { views[ObjectIdentifier(member)].map { $0.cluster = view; $0.isHidden = true } }
    }
  }

  // MARK: The device's place

  private final class Locations: NSObject, CLLocationManagerDelegate {
    let manager = CLLocationManager()
    weak var map: MKMapView?
    init(_ map: MKMapView) { self.map = map; super.init(); manager.delegate = self; manager.startUpdatingLocation() }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) { MainActor.assumeIsolated { map?.moved(to: manager.location) } }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) { MainActor.assumeIsolated { map?.moved(to: locations.last) } }
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) { MainActor.assumeIsolated { map?.turned(to: newHeading) } }
  }
  /// The top of the map is where the top of the device points.
  private func turned(to heading: CLHeading) {
    guard userTrackingMode == .followWithHeading else { return }
    userLocation.heading = heading
    delegate?.mapView(self, didUpdate: userLocation)
    let camera = camera; camera.heading = heading.magneticHeading
    if let place = userLocation.location { camera.centerCoordinate = place.coordinate }
    setCamera(camera, animated: false)
  }
  private func locate() {
    guard showsUserLocation else {
      if locations != nil { locations = nil; delegate?.mapViewDidStopLocatingUser(self) }
      return removeAnnotation(userLocation)
    }
    if locations == nil { locations = Locations(self); delegate?.mapViewWillStartLocatingUser(self) }
    moved(to: locations?.manager.location)
  }
  private func moved(to place: CLLocation?) {
    guard showsUserLocation, let place else { return }
    let isNew = userLocation.location == nil
    userLocation.location = place
    if !annotations.contains(where: { $0 === userLocation }) { addAnnotation(userLocation) }
    delegate?.mapView(self, didUpdate: userLocation)
    if userTrackingMode != .none { follow(animated: !isNew) }
    setNeedsLayout()
  }
  private func follow(animated: Bool) {
    guard let place = userLocation.location else { return }
    // From far away, the map also comes closer.
    if bounds.isEmpty || now.meters > 20_000 { setRegion(.init(center: place.coordinate, latitudinalMeters: 1000, longitudinalMeters: 1000), animated: animated) } else { setCenter(place.coordinate, animated: animated) }
  }
  open func setUserTrackingMode(_ mode: MKUserTrackingMode, animated: Bool) {
    guard mode != userTrackingMode else { return }
    let turned = userTrackingMode == .followWithHeading
    userTrackingMode = mode
    if mode != .none { showsUserLocation = true; follow(animated: animated) }
    if mode == .followWithHeading { locations?.manager.startUpdatingHeading() } else if turned {
      locations?.manager.stopUpdatingHeading(); userLocation.heading = nil
      if mode == .follow { let camera = camera; camera.heading = 0; setCamera(camera, animated: animated) }
    }
    tracker.update()
    delegate?.mapView(self, didChange: mode, animated: animated)
  }

  // MARK: Shapes

  open func addOverlay(_ overlay: any MKOverlay) { addOverlay(overlay, level: .aboveLabels) }
  open func addOverlay(_ overlay: any MKOverlay, level: MKOverlayLevel) { shapes.append((overlay, level)); changedShapes() }
  open func addOverlays(_ new: [any MKOverlay]) { new.forEach { addOverlay($0) } }
  open func addOverlays(_ new: [any MKOverlay], level: MKOverlayLevel) { new.forEach { addOverlay($0, level: level) } }
  open func insertOverlay(_ overlay: any MKOverlay, at index: Int) { shapes.insert((overlay, .aboveLabels), at: min(max(index, 0), shapes.count)); changedShapes() }
  open func insertOverlay(_ overlay: any MKOverlay, at index: Int, level: MKOverlayLevel) {
    let same = shapes.indices.filter { shapes[$0].level == level }
    shapes.insert((overlay, level), at: index < same.count ? same[max(index, 0)] : shapes.count); changedShapes()
  }
  open func insertOverlay(_ overlay: any MKOverlay, above sibling: any MKOverlay) { insert(overlay, beside: sibling, 1) }
  open func insertOverlay(_ overlay: any MKOverlay, below sibling: any MKOverlay) { insert(overlay, beside: sibling, 0) }
  private func insert(_ overlay: any MKOverlay, beside sibling: any MKOverlay, _ offset: Int) {
    guard let i = shapes.firstIndex(where: { $0.overlay === sibling }) else { return addOverlay(overlay) }
    shapes.insert((overlay, shapes[i].level), at: i + offset); changedShapes()
  }
  open func exchangeOverlay(_ a: any MKOverlay, with b: any MKOverlay) {
    guard let i = shapes.firstIndex(where: { $0.overlay === a }), let j = shapes.firstIndex(where: { $0.overlay === b }) else { return }
    let first = shapes[i].overlay; shapes[i].overlay = shapes[j].overlay; shapes[j].overlay = first; changedShapes()
  }
  open func removeOverlay(_ overlay: any MKOverlay) { shapes.removeAll { $0.overlay === overlay }; renderers[ObjectIdentifier(overlay)] = nil; changedShapes() }
  open func removeOverlays(_ old: [any MKOverlay]) { old.forEach(removeOverlay) }
  open func overlays(in level: MKOverlayLevel) -> [any MKOverlay] { shapes.filter { $0.level == level }.map(\.overlay) }
  open func renderer(for overlay: any MKOverlay) -> MKOverlayRenderer? { renderers[ObjectIdentifier(overlay)] }
  /// Empty layers cost time too.
  private func layOutShapes() {
    low.isHidden = !shapes.contains { $0.level == .aboveRoads }; high.isHidden = !shapes.contains { $0.level == .aboveLabels }
    let was = feed.isJoined; feed.isJoined = low.isHidden
    if was, !low.isHidden, feed.picture?.whole != nil { show() }  // the names go above the shapes
  }
  private func changedShapes() { layOutShapes(); redrawShapes(); setNeedsLayout(); if shapes.contains(where: { $0.overlay.hidesMap || ($0.overlay as? MKTileOverlay)?.canReplaceMapContent == true }) != isReplaced { refresh() } }
  private var isReplaced = false
  func redrawShapes() { low.setNeedsDisplay(); high.setNeedsDisplay() }
  private func paint(_ context: CGContext, _ level: MKOverlayLevel) {
    guard projection.size == bounds.size else { return }
    for shape in shapes where shape.level == level { renderers[ObjectIdentifier(shape.overlay)]?.paint(context, projection) }
  }

  // MARK: Drawing

  /// The scene on the view, for a picture.
  @_spi(SwiftUI) public static func scene(_ projection: Projection, pixels: CGFloat, dark: Bool, type: MKMapType, buildings: Bool, places: Bool, filter: MKPointOfInterestFilter?) -> Scene {
    var scene = Scene(projection: projection, pixels: pixels)
    scene.dark = dark; scene.muted = type == .mutedStandard; scene.showsBuildings = buildings; scene.showsPlaces = places
    scene.look = [.satellite, .satelliteFlyover].contains(type) ? .imagery : [.hybrid, .hybridFlyover].contains(type) ? .hybrid : .standard
    filter?.fill(&scene)
    return scene
  }
  private func refresh() {
    setNeedsLayout()
    if !shapes.isEmpty { redrawShapes() }
    guard started, projection.size == bounds.size else { return }
    var scene = Self.scene(projection, pixels: window?.screen.scale ?? UIScreen.main.scale, dark: traitCollection.userInterfaceStyle == .dark, type: mapType, buildings: showsBuildings, places: showsPointsOfInterest, filter: pointOfInterestFilter)
    isReplaced = shapes.contains { $0.overlay.hidesMap || ($0.overlay as? MKTileOverlay)?.canReplaceMapContent == true }
    scene.showsNames = !isReplaced; scene.markers = markers
    ground.isHidden = isReplaced; names.isHidden = isReplaced
    layOutShapes()
    feed.want(scene)
    place()
  }
  /// A new picture came.
  private func show() {
    guard let picture = feed.picture else { return }
    let pixels = picture.scene.pixels
    let whole = feed.isJoined ? picture.whole : nil
    ground.image = UIImage(cgImage: whole ?? picture.ground, scale: pixels, orientation: .up)
    names.image = whole != nil ? nil : picture.names.map { UIImage(cgImage: $0, scale: pixels, orientation: .up) }
    for view in [ground, names] { view.transform = .identity; view.bounds = CGRect(origin: .zero, size: picture.scene.projection.size) }
    credit.text = picture.credit
    credit.textColor = picture.scene.dark || picture.scene.look != .standard ? UIColor(white: 1, alpha: 0.6) : UIColor(white: 0, alpha: 0.45)
    place(); setNeedsLayout()
    if feed.isSettled, !told {
      told = true
      if picture.failed { delegate?.mapViewDidFailLoadingMap(self, withError: MKError(.serverFailure)) } else { delegate?.mapViewDidFinishLoadingMap(self) }
      delegate?.mapViewDidFinishRenderingMap(self, fullyRendered: true)
    }
  }
  private func place() {
    guard let picture = feed.picture, projection.size == bounds.size else { return }
    let transform = projection.transform(from: picture.scene.projection, pixels: picture.scene.pixels)
    for view in [ground, names] { view.center = CGPoint(x: bounds.midX, y: bounds.midY); view.transform = transform }
  }
  open override func traitCollectionDidChange(_ previous: UITraitCollection?) { super.traitCollectionDidChange(previous); refresh() }
  open override func didMoveToWindow() { super.didMoveToWindow(); if window != nil { refresh() } else { flight?.stop(); flight = nil } }
  open override func layoutSubviews() {
    super.layoutSubviews()
    guard !bounds.isEmpty else { return }
    let isFirst = !started
    if isFirst { started = true; delegate?.mapViewWillStartLoadingMap(self); delegate?.mapViewWillStartRenderingMap(self) }
    if isFirst || projection.size != bounds.size {
      flight?.stop(); flight = nil
      projection = limited(aim == nil ? Projection(center: projection.center, scale: projection.scale, size: bounds.size, heading: projection.heading, pitch: projection.pitch) : planned)
      backgroundColor = mapType == .standard || mapType == .mutedStandard ? UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.15, green: 0.16, blue: 0.18, alpha: 1) : UIColor(red: 0.97, green: 0.96, blue: 0.93, alpha: 1) } : UIColor(red: 0.29, green: 0.33, blue: 0.25, alpha: 1)
      low.frame = bounds; high.frame = bounds
      refresh()
    }
    show(annotations.filter { views[ObjectIdentifier($0)] == nil })
    let new = shapes.filter { renderers[ObjectIdentifier($0.overlay)] == nil }
    if !new.isEmpty, let delegate {
      let made = new.map { shape in let r = delegate.mapView(self, rendererFor: shape.overlay); r.attach(to: self); renderers[ObjectIdentifier(shape.overlay)] = r; return r }
      delegate.mapView(self, didAdd: made)
      redrawShapes()
    }
    cluster()
    layOutAnnotations()
    let old = markers; findMarkers(); if markers != old { refresh() }
    layOutControls()
  }
  private var markers: [Scene.Marker] = [], boxes: [ObjectIdentifier: Scene.Marker?] = [:]
  /// Where names of the map leave room. This only changes with the annotations, not while the map moves or while one of them is selected or dragged.
  /// Those that travel over the map get no room, because each step would draw the map again: they are nil in `boxes`.
  private func findMarkers() {
    let seen = (annotations + clusters).lazy.compactMap { [views] a in views[ObjectIdentifier(a)].map { (a, $0) } }.filter { a, view in !(a is MKUserLocation) && view.cluster == nil }
    var new: [ObjectIdentifier: Scene.Marker?] = [:], list: [Scene.Marker] = []
    for (annotation, view) in seen {
      let id = ObjectIdentifier(annotation), before = boxes[id], marker: Scene.Marker
      if case .some(.none) = before { new[id] = .some(nil); continue }
      if case .some(.some(let old)) = before, view.isSelected || view.dragState != .none { marker = old } else {
        let size = view.bounds.size, corner = CGPoint(x: view.centerOffset.x - size.width / 2, y: view.centerOffset.y - size.height / 2), whole = CGRect(origin: corner, size: size)
        marker = .init(annotation.coordinate, (view as? MKMarkerAnnotationView)?.titleFrame.map { whole.union($0.offsetBy(dx: corner.x, dy: corner.y)) } ?? whole)
      }
      if case .some(.some(let old)) = before, !(annotation is MKClusterAnnotation), old.at != marker.at { new[id] = .some(nil); continue }
      new[id] = marker; list.append(marker)
      if list.count > Scene.mostMarkers { list = []; break }
    }
    boxes = new; markers = list
  }
  private func layOutAnnotations() {
    var visible: [MKAnnotationView] = []
    for annotation in annotations + clusters + (chosen.map { [$0] } ?? []) {
      guard let view = views[ObjectIdentifier(annotation)] else { continue }
      if view.dragState == .dragging || view.dragState == .starting { continue }
      let p = projection.point(annotation.coordinate)
      view.center = CGPoint(x: p.x + view.centerOffset.x, y: p.y + view.centerOffset.y)
      if view.cluster == nil { visible.append(view) }
    }
    // Lower ones stand in front, and the selected one before all.
    let order = visible.sorted { a, b in
      let x = a.isSelected ? a.selectedZPriority.rawValue + 1 : a.zPriority.rawValue, y = b.isSelected ? b.selectedZPriority.rawValue + 1 : b.zPriority.rawValue
      return x != y ? x < y : a.center.y < b.center.y
    }
    let there = subviews.compactMap { $0 as? MKAnnotationView }.filter { $0.cluster == nil }
    if !zip(there, order).allSatisfy({ $0 === $1 }) || there.count != order.count { for view in order { insertSubview(view, belowSubview: credit) } }
    // Less important ones make room, and so do titles.
    var taken: [CGRect] = []
    for view in order.reversed().sorted(by: { $0.displayPriority.rawValue > $1.displayPriority.rawValue }) where view.collisionMode != .none {
      view.isHidden = view.displayPriority.rawValue < 1000 && !view.isSelected && taken.contains { $0.intersects(view.frame) }
      if !view.isHidden { taken.append(view.frame.insetBy(dx: 0, dy: view is MKMarkerAnnotationView ? 2 : 0)) }  // titles begin right at the tip
    }
    for case let view as MKMarkerAnnotationView in order.reversed() where !view.isHidden {
      guard let title = view.titleFrame else { continue }
      let frame = title.offsetBy(dx: view.center.x - view.bounds.width / 2, dy: view.center.y - view.bounds.height / 2)
      view.titleHasRoom = !taken.contains { $0.intersects(frame) }
      if view.titleHasRoom { taken.append(frame) }
    }
    if let selected = selectedAnnotations.first, let view = view(for: selected), !callout.isHidden { callout.point(at: CGPoint(x: view.center.x + view.calloutOffset.x, y: (view as? MKMarkerAnnotationView)?.isDot == true ? projection.point(selected.coordinate).y - 6 : view.frame.minY + view.calloutOffset.y - 2), in: bounds) }
  }
  private var measured = 0.0
  private func layOutControls() {
    let area = bounds.inset(by: safeAreaInsets).inset(by: UIEdgeInsets(top: max(8, layoutMargins.top - safeAreaInsets.top), left: 10, bottom: max(6, layoutMargins.bottom - safeAreaInsets.bottom), right: 10))
    let size = credit.sizeThatFits(CGSize(width: area.width, height: 12))
    credit.frame = CGRect(x: area.minX, y: area.maxY - size.height, width: min(size.width, area.width), height: size.height)
    var y = area.minY
    tracker.isHidden = !showsUserTrackingButton
    if showsUserTrackingButton { tracker.frame = CGRect(x: area.maxX - 44, y: y, width: 44, height: 44); y += 52 }
    compass.isHidden = !showsCompass || projection.heading == 0
    compass.frame = CGRect(x: area.maxX - 40, y: y, width: 40, height: 40)
    // The scale only shows while the map goes closer or further away.
    if measured != 0, abs(measured / projection.scale - 1) > 1e-6, isFollowing || flight != nil { ruler.show() }
    measured = projection.scale
    ruler.isHidden = !showsScale
    ruler.frame = CGRect(x: area.minX + 4, y: area.minY, width: 140, height: 20)
    compass.update(); ruler.update()
    NotificationCenter.default.post(name: .tapsimMapMoved, object: self)
  }
}
