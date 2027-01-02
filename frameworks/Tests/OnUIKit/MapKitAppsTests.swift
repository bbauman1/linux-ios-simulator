import CoreLocation
@_spi(Host) import SwiftUI
import _MapKit_SwiftUI
import _SwiftUI_UIKit
import MapKit
import UIKit

// How apps use MapKit: views of their own, delegates that pass calls on, and pictures from any thread. None of this may need words that Apple's MapKit doesn't.
@MainActor func soon(_ what: String, seconds: Double = 8, line: Int = #line, _ test: () -> Bool) {
  let end = Date().addingTimeInterval(seconds)
  while Date() < end { if test() { return check(true, what) }; RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
  check(false, what, line: line)
}
class PriceView: MKAnnotationView {
  let label = UILabel()
  override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
    super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
    frame = CGRect(x: 0, y: 0, width: 60, height: 24); addSubview(label)
  }
  required init?(coder aDecoder: NSCoder) { fatalError() }
}
class StyledView: PriceView {  // without the usual initializer
  let style: Int
  init(annotation: MKAnnotation?, reuseIdentifier: String?, style: Int) { self.style = style; super.init(annotation: annotation, reuseIdentifier: reuseIdentifier) }
  required init?(coder aDecoder: NSCoder) { fatalError() }
}
final class BalloonView: MKMarkerAnnotationView {
  override init(annotation: MKAnnotation?, reuseIdentifier: String?) { super.init(annotation: annotation, reuseIdentifier: reuseIdentifier); glyphText = "B" }
  required init?(coder aDecoder: NSCoder) { fatalError() }
}
class Stop: MKPointAnnotation {
  var line = ""
  public convenience init(coordinate: CLLocationCoordinate2D) { self.init(); self.coordinate = coordinate; line = "M" }
}
extension Array where Element: MKAnnotation {
  func subtracted(_ other: [Element]) -> [Element] { filter { item in !other.contains { $0.isEqual(item) } } }
}
extension MKMapView {
  func fresh<T: MKAnnotationView>(_ type: T.Type) -> T { type.init(annotation: nil, reuseIdentifier: "fresh") }
}
/// Hears what a map says, and passes it on to another delegate.
final class Relay: NSObject, MKMapViewDelegate {
  weak var next: MKMapViewDelegate?
  var told: [String] = []
  func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? { next?.mapView?(mapView, viewFor: annotation) ?? mapView.dequeueReusableAnnotationView(withIdentifier: "balloon") }
  func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer { next?.mapView?(mapView, rendererFor: overlay) ?? MKOverlayRenderer() }
  func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) { told.append("select"); next?.mapView?(mapView, didSelect: view) }
  func mapViewWillStartLocatingUser(_ mapView: MKMapView) { told.append("start") }
  func mapViewDidStopLocatingUser(_ mapView: MKMapView) { told.append("stop") }
}
final class Silent: NSObject, MKMapViewDelegate {}
final class Prices: NSObject, MKMapViewDelegate {
  var chosen = 0
  func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? { mapView.dequeueReusableAnnotationView(withIdentifier: "price", for: annotation) }
  func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) { chosen += 1 }
}
/// Not on the main actor, as most code before Swift 6.
func picture(_ done: @escaping (UIImage?) -> Void) {
  let options = MKMapSnapshotter.Options(); options.region = MKCoordinateRegion(center: .init(latitude: 42, longitude: 12.5), latitudinalMeters: 500_000, longitudinalMeters: 500_000); options.size = CGSize(width: 80, height: 60)
  MKMapSnapshotter(options: options).start { snapshot, _ in done(snapshot?.image) }
}

@main struct Tests {
 @MainActor static func main() {
  setenv("SIM_MAPS", "none", 1)
  let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 400)), map = MKMapView(frame: window.bounds); window.addSubview(map); window.makeKeyAndVisible()
  map.register(PriceView.self, forAnnotationViewWithReuseIdentifier: "price"); map.register(BalloonView.self, forAnnotationViewWithReuseIdentifier: "balloon")
  let relay = Relay(), prices = Prices(), silent = Silent(); map.delegate = relay; relay.next = prices
  map.region = MKCoordinateRegion(center: .init(latitude: 42, longitude: 12.5), latitudinalMeters: 500_000, longitudinalMeters: 500_000)
  let stop = Stop(coordinate: .init(latitude: 42, longitude: 12.5)); same(stop.line, "M", "a convenience initializer of the app")
  map.addAnnotation(stop); map.layoutIfNeeded()
  check(type(of: map.view(for: stop) ?? UIView()) == PriceView.self, "a view of a registered class"); check((map.view(for: stop) as? PriceView)?.label.superview != nil, "made by its own initializer")
  map.selectAnnotation(stop, animated: false); same(prices.chosen, 1, "passed on"); same(relay.told, ["select"], "heard")
  relay.next = silent; let other = MKPointAnnotation(); other.coordinate = .init(latitude: 41, longitude: 12); map.addAnnotation(other); map.layoutIfNeeded()
  same((map.view(for: other) as? BalloonView)?.glyphText, "B", "a delegate without the method gives way")
  same(StyledView(annotation: stop, reuseIdentifier: nil, style: 3).style, 3, "an initializer of its own")
  MKMarkerAnnotationView.appearance().markerTintColor = .purple; defer { MKMarkerAnnotationView.appearance().markerTintColor = nil }
  let plain = MKMapView(frame: map.frame), own = MKPointAnnotation(coordinate: stop.coordinate); plain.region = map.region; plain.addAnnotation(own); plain.layoutIfNeeded()
  same((plain.view(for: own) as? MKMarkerAnnotationView)?.markerTintColor, .purple, "a marker takes the app's appearance")
  let fresh = map.fresh(PriceView.self); check(fresh.label.superview === fresh && fresh.reuseIdentifier == "fresh", "made from a class that was handed over")
  let all: [MKAnnotation] = [stop, other]; same(all.subtracted([stop]).count, 1, "any annotations"); same([stop].subtracted([stop]).count, 0, "one kind of them")
  let shape: MKOverlay = MKCircle(center: .init(), radius: 5); check(shape.isKind(of: MKCircle.self) && !shape.isKind(of: MKPolygon.self), "kinds")

  var image: UIImage?; picture { image = $0 }; soon("a picture") { image != nil }; image = nil
  DispatchQueue.global().async { picture { image = $0 } }; soon("a picture from another thread") { image != nil }; same(image?.size, CGSize(width: 80, height: 60), "its size")

  setenv("SIM_LOCATION", "41.9,12.5", 1); relay.told = []; map.showsUserLocation = true; map.showsUserLocation = false; same(relay.told, ["start", "stop"], "locating")

  let world = MKMapSize.world.width, over = MKMapRect(x: world - 100, y: 0, width: 300, height: 10)
  check(over.spans180thMeridian && !MKMapRect.world.spans180thMeridian, "over the edge"); same(over.remainder, MKMapRect(x: 0, y: 0, width: 200, height: 10), "what is on the other side")
  same(MKMapRect(x: -50, y: 0, width: 80, height: 10).remainder, MKMapRect(x: world - 50, y: 0, width: 50, height: 10), "to the west"); check(MKMapRect(x: 5, y: 5, width: 1, height: 1).remainder.isNull, "nothing")
  let halves = MKMapRect(x: 0, y: 0, width: 10, height: 4).divided(atDistance: 3, from: .maxXEdge); same(halves.slice, MKMapRect(x: 7, y: 0, width: 3, height: 4), "a slice"); same(halves.remainder, MKMapRect(x: 0, y: 0, width: 7, height: 4), "the rest")

  check(MKTileOverlay().urlTemplate == nil, "tiles without an address")
  check(map.subviews.contains { $0.isKind(of: NSClassFromString("MKCompassView")!) }, "the compass, by its name")

  // SwiftUI
  struct Wrapped: MapAnnotationProtocol { let _annotationData: _MapAnnotationData; init(_ one: some MapAnnotationProtocol) { _annotationData = one._annotationData } }
  _ = Wrapped(MapPin(coordinate: .init()))
  struct Page: View {
    @State var feature: MapFeature?
    var body: some View {
      Map(initialPosition: .automatic, selection: $feature)
        .mapFeatureSelectionContent { feature in Marker(feature.title ?? "", coordinate: feature.coordinate).tint(feature.backgroundColor ?? .red) }
        .lookAroundViewer(isPresented: .constant(false), initialScene: nil)
    }
  }
  struct Me: View { let seen: (CLLocation?) -> Void; var body: some View { Map { UserAnnotation(anchor: .center) { me in let _ = seen(me.location); Circle().frame(width: 10, height: 10) } } } }
  setenv("SIM_LOCATION", "41.9,12.5", 1); let manager = CLLocationManager(); manager.requestWhenInUseAuthorization()
  var me: CLLocation?; let host = UIHostingController(rootView: Me { me = $0 }); window.rootViewController = host; host.view.layoutIfNeeded(); soon("the device's place") { host.view.setNeedsLayout(); window.layoutIfNeeded(); return me != nil }; check(abs((me?.coordinate.latitude ?? 0) - 41.9) < 1e-6, "where it is")
  let page = UIHostingController(rootView: Page()); window.rootViewController = page; page.view.layoutIfNeeded(); check(page.view.bounds.width == 300, "a page")
  // Packages write a shape that may fail to be made with `try?`.
  struct Cell: MapContent {
    let corners: () throws -> [CLLocationCoordinate2D]
    var body: some MapContent { try? MapPolygon(coordinates: corners()) }
  }
  check(Cell { [.init(latitude: 1, longitude: 1), .init(latitude: 1, longitude: 2), .init(latitude: 2, longitude: 1)] }._marks.count == 1, "a shape that was made")
  check(Cell { throw CancellationError() }._marks.isEmpty, "a shape that wasn't")
  finish("MapKitAppsTests")
 }
}
