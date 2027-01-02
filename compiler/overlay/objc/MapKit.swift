// What MapKit declares for Objective-C: protocols with optional members. frameworks/Sources/MapKit has the ones for stock Swift, where such members have defaults.
import CoreLocation
import UIKit

@objc public protocol MKAnnotation: NSObjectProtocol {
  var coordinate: CLLocationCoordinate2D { get }
  @objc optional var title: String? { get }
  @objc optional var subtitle: String? { get }
}
extension MKAnnotation {
  var heading: String? { title ?? nil }
  var details: String? { subtitle ?? nil }
}
@objc public protocol MKOverlay: MKAnnotation {
  var boundingMapRect: MKMapRect { get }
  @objc(intersectsMapRect:) optional func intersects(_ mapRect: MKMapRect) -> Bool
  @objc optional func canReplaceMapContent() -> Bool
}
extension MKOverlay { var hidesMap: Bool { canReplaceMapContent?() ?? false } }

@objc public protocol MKLocalSearchCompleterDelegate: NSObjectProtocol {
  @objc optional func completerDidUpdateResults(_ completer: MKLocalSearchCompleter)
  @objc optional func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error)
}
extension MKLocalSearchCompleterDelegate {
  func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) { completerDidUpdateResults?(completer) }
  func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error) { self.completer?(completer, didFailWithError: error) }
}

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
