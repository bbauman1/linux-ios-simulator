import CoreGraphics
import CoreLocation
import UIKit

public enum MKMapType: UInt, Sendable { case standard, satellite, hybrid, satelliteFlyover, hybridFlyover, mutedStandard }
public enum MKUserTrackingMode: Int, Sendable { case none, follow, followWithHeading }
public enum MKOverlayLevel: Int, Sendable { case aboveRoads, aboveLabels }

open class MKMapConfiguration: NSObject, @unchecked Sendable {
  public enum ElevationStyle: Int, Sendable { case flat, realistic }
  open var elevationStyle = ElevationStyle.flat
}
open class MKStandardMapConfiguration: MKMapConfiguration, @unchecked Sendable {
  public enum EmphasisStyle: Int, Sendable { case `default`, muted }
  open var emphasisStyle = EmphasisStyle.default, pointOfInterestFilter: MKPointOfInterestFilter?, showsTraffic = false
  public override init() {}
  public init(elevationStyle: ElevationStyle, emphasisStyle: EmphasisStyle = .default) { super.init(); self.elevationStyle = elevationStyle; self.emphasisStyle = emphasisStyle }
}
open class MKImageryMapConfiguration: MKMapConfiguration, @unchecked Sendable { public override init() {} }
open class MKHybridMapConfiguration: MKMapConfiguration, @unchecked Sendable { open var pointOfInterestFilter: MKPointOfInterestFilter?, showsTraffic = false; public override init() {} }

open class MKMapCamera: NSObject, NSCopying, @unchecked Sendable {
  open var centerCoordinate = CLLocationCoordinate2D(), centerCoordinateDistance: CLLocationDistance = 0, pitch: CGFloat = 0, heading: CLLocationDirection = 0
  open var altitude: CLLocationDistance { get { centerCoordinateDistance } set { centerCoordinateDistance = newValue } }
  public override init() {}
  public convenience init(lookingAtCenter center: CLLocationCoordinate2D, fromDistance distance: CLLocationDistance, pitch: CGFloat, heading: CLLocationDirection) {
    self.init()
    centerCoordinate = center; centerCoordinateDistance = distance; self.pitch = pitch; self.heading = heading
  }
  open func copy(with zone: NSZone? = nil) -> Any { MKMapCamera(lookingAtCenter: centerCoordinate, fromDistance: centerCoordinateDistance, pitch: pitch, heading: heading) }
}

@MainActor public protocol MKMapViewDelegate: AnyObject {
  func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView?
  func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer
  func mapView(_ mapView: MKMapView, didAdd views: [MKAnnotationView])
  func mapView(_ mapView: MKMapView, didAdd renderers: [MKOverlayRenderer])
  func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool)
  func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool)
  func mapViewDidChangeVisibleRegion(_ mapView: MKMapView)
  func mapViewWillStartLoadingMap(_ mapView: MKMapView)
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
}
extension MKMapViewDelegate {
  public func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView? { nil }
  public func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer { MKOverlayRenderer(overlay: overlay) }
  public func mapView(_ mapView: MKMapView, didAdd views: [MKAnnotationView]) {}
  public func mapView(_ mapView: MKMapView, didAdd renderers: [MKOverlayRenderer]) {}
  public func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool) {}
  public func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {}
  public func mapViewDidChangeVisibleRegion(_ mapView: MKMapView) {}
  public func mapViewWillStartLoadingMap(_ mapView: MKMapView) {}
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
  public func mapView(_ mapView: MKMapView, clusterAnnotationForMemberAnnotations memberAnnotations: [any MKAnnotation]) -> MKClusterAnnotation { .init(memberAnnotations: memberAnnotations) }
}

/// The colours of the empty map.
@_spi(SwiftUI) public enum MapLook {
  public static func land(dark: Bool, _ type: MKMapType) -> (Double, Double, Double) {
    switch type {
    case .satellite, .hybrid, .satelliteFlyover, .hybridFlyover: (0.16, 0.21, 0.20)
    default: dark ? (0.15, 0.16, 0.18) : (0.96, 0.95, 0.92)
    }
  }
  public static func line(dark: Bool, _ type: MKMapType) -> (Double, Double, Double) {
    dark || [.satellite, .hybrid, .satelliteFlyover, .hybridFlyover].contains(type) ? (0.27, 0.29, 0.32) : (0.87, 0.86, 0.83)
  }
}

@MainActor open class MKMapView: UIView {
  open weak var delegate: (any MKMapViewDelegate)?
  open var mapType = MKMapType.standard { didSet { redraw() } }
  open var preferredConfiguration: MKMapConfiguration = MKStandardMapConfiguration()
  open var isZoomEnabled = true, isScrollEnabled = true, isPitchEnabled = true, isRotateEnabled = true
  open var showsCompass = true, showsScale = false, showsTraffic = false, showsBuildings = true, showsPointsOfInterest = true, showsUserTrackingButton = false
  open var pointOfInterestFilter: MKPointOfInterestFilter?, userTrackingMode = MKUserTrackingMode.none
  public let userLocation = MKUserLocation()
  open var isUserLocationVisible: Bool { userLocation.location.map { visibleMapRect.contains(MKMapPoint($0.coordinate)) } ?? false }
  open var showsUserLocation = false { didSet { locate() } }
  open private(set) var annotations: [any MKAnnotation] = [], overlays: [any MKOverlay] = []
  open private(set) var selectedAnnotations: [any MKAnnotation] = []

  private var wanted = MKMapRect.world.insetBy(dx: MKMapSize.world.width * 0.1, dy: MKMapSize.world.height * 0.1)
  private var views: [ObjectIdentifier: MKAnnotationView] = [:], renderers: [ObjectIdentifier: MKOverlayRenderer] = [:]
  private var classes: [String: MKAnnotationView.Type] = [:], spare: [String: [MKAnnotationView]] = [:]
  private let ground = Ground(), callout = UILabel()
  private var last = CGPoint.zero, moved = false, started = false
  private var projection: Projection { Projection(wanted, in: bounds.size) }

  /// Draws the lines and shapes, below the annotations.
  private final class Ground: UIView {
    weak var map: MKMapView?
    override func draw(_ rect: CGRect) { if let context = UIGraphicsGetCurrentContext() { map?.paint(context) } }
  }

  public override init(frame: CGRect) { super.init(frame: frame); setUp() }
  public required init?(coder: NSCoder) { super.init(coder: coder); setUp() }
  private func setUp() {
    clipsToBounds = true
    ground.map = self; ground.isUserInteractionEnabled = false; ground.contentMode = .redraw
    addSubview(ground)
    callout.font = .systemFont(ofSize: 15, weight: .medium); callout.textAlignment = .center; callout.numberOfLines = 2
    callout.backgroundColor = .systemBackground; callout.layer.cornerRadius = 10; callout.clipsToBounds = true; callout.isHidden = true
    addSubview(callout)
  }

  // MARK: What is visible

  open var visibleMapRect: MKMapRect { get { bounds.isEmpty ? wanted : projection.rect } set { setVisibleMapRect(newValue, animated: false) } }
  open var region: MKCoordinateRegion { get { .init(visibleMapRect) } set { setRegion(newValue, animated: false) } }
  open var centerCoordinate: CLLocationCoordinate2D { get { region.center } set { setCenter(newValue, animated: false) } }
  open var camera: MKMapCamera {
    get { .init(lookingAtCenter: centerCoordinate, fromDistance: visibleMapRect.height * MKMetersPerMapPointAtLatitude(centerCoordinate.latitude) * 1.86, pitch: 0, heading: 0) }
    set { setCamera(newValue, animated: false) }
  }
  open func setCamera(_ camera: MKMapCamera, animated: Bool) {
    let meters = camera.centerCoordinateDistance / 1.86
    setRegion(.init(center: camera.centerCoordinate, latitudinalMeters: meters, longitudinalMeters: meters), animated: animated)
  }
  open func setRegion(_ region: MKCoordinateRegion, animated: Bool) { setVisibleMapRect(region.mapRect, animated: animated) }
  open func setCenter(_ coordinate: CLLocationCoordinate2D, animated: Bool) {
    let rect = visibleMapRect, p = MKMapPoint(coordinate)
    setVisibleMapRect(.init(x: p.x - rect.width / 2, y: p.y - rect.height / 2, width: rect.width, height: rect.height), animated: animated)
  }
  open func setVisibleMapRect(_ rect: MKMapRect, animated: Bool) { setVisibleMapRect(rect, edgePadding: .zero, animated: animated) }
  open func setVisibleMapRect(_ rect: MKMapRect, edgePadding: UIEdgeInsets, animated: Bool) {
    guard !rect.isNull, rect.width.isFinite, rect.height.isFinite else { return }
    let inner = CGSize(width: max(1, bounds.width - edgePadding.left - edgePadding.right), height: max(1, bounds.height - edgePadding.top - edgePadding.bottom))
    let scale = max(rect.width / inner.width, rect.height / inner.height)
    delegate?.mapView(self, regionWillChangeAnimated: animated)
    wanted = bounds.isEmpty || edgePadding == .zero ? rect
      : .init(x: rect.minX - edgePadding.left * scale, y: rect.minY - edgePadding.top * scale,
              width: rect.width + (edgePadding.left + edgePadding.right) * scale, height: rect.height + (edgePadding.top + edgePadding.bottom) * scale)
    redraw()
    delegate?.mapViewDidChangeVisibleRegion(self)
    delegate?.mapView(self, regionDidChangeAnimated: animated)
  }
  open func regionThatFits(_ region: MKCoordinateRegion) -> MKCoordinateRegion { bounds.isEmpty ? region : .init(Projection(region.mapRect, in: bounds.size).rect) }
  open func mapRectThatFits(_ rect: MKMapRect) -> MKMapRect { bounds.isEmpty ? rect : Projection(rect, in: bounds.size).rect }
  open func mapRectThatFits(_ rect: MKMapRect, edgePadding: UIEdgeInsets) -> MKMapRect { mapRectThatFits(rect) }
  open func showAnnotations(_ annotations: [any MKAnnotation], animated: Bool) {
    addAnnotations(annotations.filter { new in !self.annotations.contains { $0 === new } })
    if !annotations.isEmpty { setVisibleMapRect(.around(annotations.map(\.coordinate)), animated: animated) }
  }
  open func setUserTrackingMode(_ mode: MKUserTrackingMode, animated: Bool) {
    userTrackingMode = mode
    if mode != .none { showsUserLocation = true; if let place = userLocation.location { setRegion(.init(center: place.coordinate, latitudinalMeters: 1000, longitudinalMeters: 1000), animated: animated) } }
    delegate?.mapView(self, didChange: mode, animated: animated)
  }

  open func convert(_ coordinate: CLLocationCoordinate2D, toPointTo view: UIView?) -> CGPoint { convert(projection.point(coordinate), to: view) }
  open func convert(_ point: CGPoint, toCoordinateFrom view: UIView?) -> CLLocationCoordinate2D { projection.coordinate(convert(point, from: view)) }
  open func convert(_ region: MKCoordinateRegion, toRectTo view: UIView?) -> CGRect {
    let rect = region.mapRect, a = projection.point(rect.origin), b = projection.point(MKMapPoint(x: rect.maxX, y: rect.maxY))
    return convert(CGRect(x: a.x, y: a.y, width: b.x - a.x, height: b.y - a.y), to: view)
  }
  open func convert(_ rect: CGRect, toRegionFrom view: UIView?) -> MKCoordinateRegion {
    let r = convert(rect, from: view), a = MKMapPoint(projection.coordinate(r.origin)), b = MKMapPoint(projection.coordinate(CGPoint(x: r.maxX, y: r.maxY)))
    return .init(MKMapRect(x: a.x, y: a.y, width: b.x - a.x, height: b.y - a.y))
  }

  // MARK: Annotations

  open func addAnnotation(_ annotation: any MKAnnotation) { addAnnotations([annotation]) }
  open func addAnnotations(_ new: [any MKAnnotation]) { annotations += new; if started { show(new) }; setNeedsLayout() }
  open func removeAnnotation(_ annotation: any MKAnnotation) {
    annotations.removeAll { $0 === annotation }
    selectedAnnotations.removeAll { $0 === annotation }
    if let view = views.removeValue(forKey: ObjectIdentifier(annotation)) {
      view.removeFromSuperview()
      if let id = view.reuseIdentifier { spare[id, default: []].append(view) }
    }
    if selectedAnnotations.isEmpty { callout.isHidden = true }
  }
  open func removeAnnotations(_ old: [any MKAnnotation]) { old.forEach(removeAnnotation) }
  open func annotations(in rect: MKMapRect) -> Set<AnyHashable> {
    Set(annotations.filter { rect.contains(MKMapPoint($0.coordinate)) }.compactMap { ($0 as? NSObject).map(AnyHashable.init) })
  }
  open func view(for annotation: any MKAnnotation) -> MKAnnotationView? { views[ObjectIdentifier(annotation)] }
  open func register(_ viewClass: AnyClass?, forAnnotationViewWithReuseIdentifier identifier: String) { classes[identifier] = viewClass as? MKAnnotationView.Type }
  open func dequeueReusableAnnotationView(withIdentifier identifier: String) -> MKAnnotationView? {
    guard let view = spare[identifier]?.popLast() else { return classes[identifier]?.init(annotation: nil, reuseIdentifier: identifier) }
    view.prepareForReuse()
    return view
  }
  open func dequeueReusableAnnotationView(withIdentifier identifier: String, for annotation: any MKAnnotation) -> MKAnnotationView {
    let view = dequeueReusableAnnotationView(withIdentifier: identifier) ?? MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: identifier)
    view.annotation = annotation
    return view
  }
  private func show(_ new: [any MKAnnotation]) {
    var added: [MKAnnotationView] = []
    for annotation in new where views[ObjectIdentifier(annotation)] == nil {
      let view = delegate?.mapView(self, viewFor: annotation)
        ?? (annotation is MKUserLocation ? MKUserLocationView(annotation: annotation, reuseIdentifier: nil)
            : dequeueReusableAnnotationView(withIdentifier: MKMapViewDefaultAnnotationViewReuseIdentifier, for: annotation))
      view.annotation = annotation
      view.isUserInteractionEnabled = false  // the map finds what was tapped
      view.accessibilityLabel = annotation.heading; view.isAccessibilityElement = annotation.heading != nil
      views[ObjectIdentifier(annotation)] = view
      insertSubview(view, belowSubview: callout)
      view.prepareForDisplay()
      added.append(view)
    }
    if !added.isEmpty { delegate?.mapView(self, didAdd: added) }
  }
  open func selectAnnotation(_ annotation: any MKAnnotation, animated: Bool) {
    guard !selectedAnnotations.contains(where: { $0 === annotation }) else { return }
    for old in selectedAnnotations { deselectAnnotation(old, animated: false) }
    selectedAnnotations = [annotation]
    if let view = view(for: annotation) {
      view.setSelected(true, animated: animated)
      if view.canShowCallout, let title = annotation.heading {
        callout.text = [title, annotation.details].compactMap { $0 }.joined(separator: "\n"); callout.isHidden = false
      }
      delegate?.mapView(self, didSelect: view)
    }
    delegate?.mapView(self, didSelect: annotation)
    setNeedsLayout()
  }
  open func deselectAnnotation(_ annotation: (any MKAnnotation)?, animated: Bool) {
    guard let annotation, let index = selectedAnnotations.firstIndex(where: { $0 === annotation }) else { return }
    selectedAnnotations.remove(at: index)
    callout.isHidden = true
    if let view = view(for: annotation) { view.setSelected(false, animated: animated); delegate?.mapView(self, didDeselect: view) }
    delegate?.mapView(self, didDeselect: annotation)
  }
  private func locate() {
    guard showsUserLocation else { return removeAnnotation(userLocation) }
    guard let place = CLLocationManager().location else { return }
    userLocation.location = place
    if !annotations.contains(where: { $0 === userLocation }) { addAnnotation(userLocation) }
    delegate?.mapView(self, didUpdate: userLocation)
  }

  // MARK: Shapes

  open func addOverlay(_ overlay: any MKOverlay) { overlays.append(overlay); redraw() }
  open func addOverlay(_ overlay: any MKOverlay, level: MKOverlayLevel) { addOverlay(overlay) }
  open func addOverlays(_ new: [any MKOverlay]) { new.forEach(addOverlay) }
  open func addOverlays(_ new: [any MKOverlay], level: MKOverlayLevel) { addOverlays(new) }
  open func insertOverlay(_ overlay: any MKOverlay, at index: Int) { overlays.insert(overlay, at: index); redraw() }
  open func removeOverlay(_ overlay: any MKOverlay) { overlays.removeAll { $0 === overlay }; renderers[ObjectIdentifier(overlay)] = nil; redraw() }
  open func removeOverlays(_ old: [any MKOverlay]) { old.forEach(removeOverlay) }
  open func overlays(in level: MKOverlayLevel) -> [any MKOverlay] { overlays }
  open func renderer(for overlay: any MKOverlay) -> MKOverlayRenderer? { renderers[ObjectIdentifier(overlay)] }

  // MARK: Drawing

  private func redraw() { ground.setNeedsDisplay(); setNeedsLayout() }
  open override func traitCollectionDidChange(_ previous: UITraitCollection?) { super.traitCollectionDidChange(previous); redraw() }
  private func paint(_ context: CGContext) {
    let dark = traitCollection.userInterfaceStyle == .dark, land = MapLook.land(dark: dark, mapType), line = MapLook.line(dark: dark, mapType)
    context.setFillColor(UIColor(red: land.0, green: land.1, blue: land.2, alpha: 1).cgColor); context.fill(bounds)
    let projection = projection, grid = projection.grid()
    context.setFillColor(UIColor(red: line.0, green: line.1, blue: line.2, alpha: 1).cgColor)
    for x in grid.vertical { context.fill(CGRect(x: x, y: 0, width: 1, height: bounds.height)) }
    for y in grid.horizontal { context.fill(CGRect(x: 0, y: y, width: bounds.width, height: 1)) }
    for overlay in overlays { renderers[ObjectIdentifier(overlay)]?.paint(context, projection) }
  }
  open override func layoutSubviews() {
    super.layoutSubviews()
    if ground.frame != bounds { ground.frame = bounds; ground.setNeedsDisplay() }
    guard !bounds.isEmpty else { return }
    if !started { started = true; delegate?.mapViewWillStartLoadingMap(self); DispatchQueue.main.async { [weak self] in guard let self else { return }; delegate?.mapViewDidFinishLoadingMap(self); delegate?.mapViewDidFinishRenderingMap(self, fullyRendered: true) } }
    show(annotations.filter { views[ObjectIdentifier($0)] == nil })
    let new = overlays.filter { renderers[ObjectIdentifier($0)] == nil }
    if !new.isEmpty, let delegate {
      let made = new.map { overlay in let r = delegate.mapView(self, rendererFor: overlay); renderers[ObjectIdentifier(overlay)] = r; return r }
      delegate.mapView(self, didAdd: made)
      ground.setNeedsDisplay()
    }
    let projection = projection
    for annotation in annotations {
      guard let view = views[ObjectIdentifier(annotation)] else { continue }
      let p = projection.point(annotation.coordinate)
      view.center = CGPoint(x: p.x + view.centerOffset.x, y: p.y + view.centerOffset.y)
    }
    if let selected = selectedAnnotations.first, let view = view(for: selected), !callout.isHidden {
      let size = callout.sizeThatFits(CGSize(width: 220, height: 80))
      callout.frame = CGRect(x: view.center.x - size.width / 2 - 12, y: view.frame.minY - size.height - 20, width: size.width + 24, height: size.height + 14)
    }
  }

  // MARK: Touches

  open override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { last = touches.first!.location(in: self); moved = false }
  open override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
    let p = touches.first!.location(in: self)
    guard isScrollEnabled, moved || hypot(p.x - last.x, p.y - last.y) > 8 else { return }
    if !moved { moved = true; userTrackingMode = .none; delegate?.mapView(self, regionWillChangeAnimated: false) }
    wanted = projection.moved(by: CGSize(width: p.x - last.x, height: p.y - last.y)); last = p
    redraw()
    delegate?.mapViewDidChangeVisibleRegion(self)
  }
  open override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
    guard let touch = touches.first else { return }
    let p = touch.location(in: self)
    if moved { delegate?.mapView(self, regionDidChangeAnimated: false); return }
    if touch.tapCount == 2, isZoomEnabled { return setVisibleMapRect(projection.zoomed(by: 2, at: p), animated: true) }
    if let hit = annotations.reversed().first(where: { view(for: $0).map { $0.isEnabled && $0.frame.insetBy(dx: -6, dy: -6).contains(p) } ?? false }) { return selectAnnotation(hit, animated: true) }
    for old in selectedAnnotations { deselectAnnotation(old, animated: true) }
  }
  open override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { moved = false }
}

@MainActor open class MKUserTrackingButton: UIButton { public convenience init(mapView: MKMapView?) { self.init(frame: .zero) } }
@MainActor open class MKCompassButton: UIView { open var compassVisibility = MKFeatureVisibility.adaptive; public convenience init(mapView: MKMapView?) { self.init(frame: .zero) } }
@MainActor open class MKScaleView: UIView { open var scaleVisibility = MKFeatureVisibility.adaptive; public convenience init(mapView: MKMapView?) { self.init(frame: .zero) } }
