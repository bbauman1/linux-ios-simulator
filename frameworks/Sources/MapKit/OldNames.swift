// The names that MapKit had for Swift until 4.2. Projects that still build as Swift 4 write these.
import CoreLocation

extension MKMapView {
  @available(swift, obsoleted: 4.2, renamed: "addOverlay(_:)") /*@nonobjc*/ public func add(_ overlay: any MKOverlay) { addOverlay(overlay) }
  @available(swift, obsoleted: 4.2, renamed: "addOverlay(_:level:)") /*@nonobjc*/ public func add(_ overlay: any MKOverlay, level: MKOverlayLevel) { addOverlay(overlay, level: level) }
  @available(swift, obsoleted: 4.2, renamed: "removeOverlay(_:)") /*@nonobjc*/ public func remove(_ overlay: any MKOverlay) { removeOverlay(overlay) }
  @available(swift, obsoleted: 4.2, renamed: "insertOverlay(_:at:)") /*@nonobjc*/ public func insert(_ overlay: any MKOverlay, at index: Int) { insertOverlay(overlay, at: index) }
  @available(swift, obsoleted: 4.2, renamed: "insertOverlay(_:at:level:)") /*@nonobjc*/ public func insert(_ overlay: any MKOverlay, at index: Int, level: MKOverlayLevel) { insertOverlay(overlay, at: index, level: level) }
  @available(swift, obsoleted: 4.2, renamed: "insertOverlay(_:above:)") /*@nonobjc*/ public func insert(_ overlay: any MKOverlay, above sibling: any MKOverlay) { insertOverlay(overlay, above: sibling) }
  @available(swift, obsoleted: 4.2, renamed: "insertOverlay(_:below:)") /*@nonobjc*/ public func insert(_ overlay: any MKOverlay, below sibling: any MKOverlay) { insertOverlay(overlay, below: sibling) }
}

@available(swift, obsoleted: 4.2, renamed: "MKLocalSearch.Request") public typealias MKLocalSearchRequest = MKLocalSearch.Request
@available(swift, obsoleted: 4.2, renamed: "MKLocalSearch.Response") public typealias MKLocalSearchResponse = MKLocalSearch.Response
@available(swift, obsoleted: 4.2, renamed: "MKDirections.Request") public typealias MKDirectionsRequest = MKDirections.Request
@available(swift, obsoleted: 4.2, renamed: "MKDirections.Response") public typealias MKDirectionsResponse = MKDirections.Response
@available(swift, obsoleted: 4.2, renamed: "MKDirections.ETAResponse") public typealias MKETAResponse = MKDirections.ETAResponse
@available(swift, obsoleted: 4.2, renamed: "MKRoute.Step") public typealias MKRouteStep = MKRoute.Step
@available(swift, obsoleted: 4.2, renamed: "MKMapSnapshotter.Options") public typealias MKMapSnapshotOptions = MKMapSnapshotter.Options
@available(swift, obsoleted: 4.2, renamed: "MKMapSnapshotter.Snapshot") public typealias MKMapSnapshot = MKMapSnapshotter.Snapshot
@available(swift, obsoleted: 4.2, renamed: "MKAnnotationView.DragState") public typealias MKAnnotationViewDragState = MKAnnotationView.DragState
@available(swift, obsoleted: 4.2, renamed: "MKAnnotationView.CollisionMode") public typealias MKAnnotationViewCollisionMode = MKAnnotationView.CollisionMode
@available(swift, obsoleted: 4.2, renamed: "MKDistanceFormatter.Units") public typealias MKDistanceFormatterUnits = MKDistanceFormatter.Units
@available(swift, obsoleted: 4.2, renamed: "MKDistanceFormatter.DistanceUnitStyle") public typealias MKDistanceFormatterUnitStyle = MKDistanceFormatter.DistanceUnitStyle

@available(swift, obsoleted: 4.2, renamed: "MKMapSize.world") public var MKMapSizeWorld: MKMapSize { .world }
@available(swift, obsoleted: 4.2, renamed: "MKMapRect.world") public var MKMapRectWorld: MKMapRect { .world }
@available(swift, obsoleted: 4.2, renamed: "MKMapRect.null") public var MKMapRectNull: MKMapRect { .null }
@available(swift, obsoleted: 4.2, message: "Use MKMapPoint.coordinate") public func MKCoordinateForMapPoint(_ point: MKMapPoint) -> CLLocationCoordinate2D { point.coordinate }
@available(swift, obsoleted: 4.2, message: "Use MKMapPoint.distance(to:)") public func MKMetersBetweenMapPoints(_ a: MKMapPoint, _ b: MKMapPoint) -> CLLocationDistance { a.distance(to: b) }
