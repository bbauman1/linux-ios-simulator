import CoreLocation
@_spi(SwiftUI) import MapKit
import UIKit

@MainActor func soon(_ what: String, seconds: Double = 8, line: Int = #line, _ test: () -> Bool) {
  let end = Date().addingTimeInterval(seconds)
  while Date() < end { if test() { return check(true, what) }; RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
  check(false, what, line: line)
}
@MainActor final class Watcher: NSObject, @preconcurrency MKMapViewDelegate {
  var heard: [String] = [], identifier: String?
  func mapView(_ mapView: MKMapView, viewFor annotation: any MKAnnotation) -> MKAnnotationView? {
    guard annotation is MKPointAnnotation else { return nil }
    let view = MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: "pin"); view.clusteringIdentifier = identifier; view.canShowCallout = true; return view
  }
  var own: MKOverlayRenderer?
  func mapView(_ mapView: MKMapView, rendererFor overlay: any MKOverlay) -> MKOverlayRenderer { if let own, own.overlay === overlay { return own }; heard.append("renderer"); let r = MKPolygonRenderer(overlay: overlay); r.fillColor = .red; return r }
  func mapView(_ mapView: MKMapView, didSelect annotation: any MKAnnotation) { heard.append("select \(annotation.title.flatMap { $0 } ?? "")") }
  func mapView(_ mapView: MKMapView, didDeselect annotation: any MKAnnotation) { heard.append("deselect") }
  func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) { heard.append("region") }
  func mapViewDidFinishLoadingMap(_ mapView: MKMapView) { heard.append("loaded") }
  func mapView(_ mapView: MKMapView, didChange mode: MKUserTrackingMode, animated: Bool) { heard.append("mode \(mode.rawValue)") }
}
@MainActor func pixel(_ image: UIImage?, _ x: Int, _ y: Int) -> [Int] {
  guard let cg = image?.cgImage else { return [] }
  var bytes = [UInt8](repeating: 0, count: 4)
  let c = CGContext(data: &bytes, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.draw(cg, in: CGRect(x: -x, y: y - cg.height + 1, width: cg.width, height: cg.height))
  return bytes.prefix(3).map(Int.init)
}
func bytes(_ image: CGImage) -> [UInt8] {
  var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
  let c = CGContext(data: &bytes, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
  return bytes
}
func near(_ a: CLLocationCoordinate2D, _ latitude: Double, _ longitude: Double, _ limit: Double = 1e-4) -> Bool { abs(a.latitude - latitude) < limit && abs(a.longitude - longitude) < limit }

nonisolated final class Hearing: MKPolylineRenderer {
  nonisolated(unsafe) var zoom: CGFloat?
  override func draw(_ mapRect: MKMapRect, zoomScale: MKZoomScale, in context: CGContext) { zoom = zoomScale; super.draw(mapRect, zoomScale: zoomScale, in: context) }
}
@main struct MapKitTests {
  @MainActor static func main() throws {
    setenv("SIM_MAPS", "none", 1)
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800)), map = MKMapView(frame: window.bounds), watcher = Watcher()
    map.delegate = watcher; window.addSubview(map)
    let rome = CLLocationCoordinate2D(latitude: 41.9, longitude: 12.5)
    map.setRegion(.init(center: rome, span: .init(latitudeDelta: 4, longitudeDelta: 4)), animated: false); map.layoutIfNeeded()
    check(near(map.centerCoordinate, 41.9, 12.5), "the center"); check(map.region.span.longitudeDelta >= 3.999 && map.region.span.latitudeDelta >= 3.999, "all of the region")
    let p = map.convert(rome, toPointTo: map); check(abs(p.x - 200) < 0.1 && abs(p.y - 400) < 0.1, "in the middle: \(p)")
    let there = map.convert(CGPoint(x: 50, y: 60), toCoordinateFrom: map), back = map.convert(there, toPointTo: map); check(abs(back.x - 50) < 1e-6 && abs(back.y - 60) < 1e-6, "there and back")
    soon("drawn without a network") { watcher.heard.contains("loaded") }

    // The camera
    map.camera = MKMapCamera(lookingAtCenter: rome, fromDistance: 5000, pitch: 45, heading: 90)
    check(abs(map.camera.centerCoordinateDistance - 5000) < 1 && map.camera.pitch == 45 && map.camera.heading == 90 && near(map.camera.centerCoordinate, 41.9, 12.5), "the camera")
    let east = map.convert(CLLocationCoordinate2D(latitude: 41.9, longitude: 12.505), toPointTo: map); check(abs(east.x - 200) < 1 && east.y < 400, "east is up: \(east)")
    let tilted = map.convert(CGPoint(x: 90, y: 250), toCoordinateFrom: map), again = map.convert(tilted, toPointTo: map); check(abs(again.x - 90) < 1e-6 && abs(again.y - 250) < 1e-6, "tilted, there and back")
    map.setCameraZoomRange(.init(minCenterCoordinateDistance: 2000, maxCenterCoordinateDistance: 9000), animated: false)
    map.camera = MKMapCamera(lookingAtCenter: rome, fromDistance: 100, pitch: 0, heading: 0); check(abs(map.camera.centerCoordinateDistance - 2000) < 1, "not too near"); map.cameraZoomRange = MKMapCameraZoomRange()
    map.cameraBoundary = .init(coordinateRegion: .init(center: rome, span: .init(latitudeDelta: 1, longitudeDelta: 1))); map.centerCoordinate = .init(latitude: 50, longitude: 12.5); check(near(map.centerCoordinate, 42.4, 12.5, 0.01), "inside the boundary"); map.cameraBoundary = nil
    watcher.heard = []; map.setCenter(.init(latitude: 41.95, longitude: 12.55), animated: true); soon("flown") { watcher.heard == ["region"] && near(map.centerCoordinate, 41.95, 12.55) }

    // Annotations
    func pin(_ title: String, _ a: Double, _ b: Double) -> MKPointAnnotation { MKPointAnnotation(coordinate: .init(latitude: a, longitude: b), title: title, subtitle: nil) }
    let pins = [pin("a", 41.9, 12.5), pin("b", 41.9001, 12.5001), pin("c", 42.2, 12.8)]; watcher.identifier = "pins"
    map.setRegion(.init(center: rome, span: .init(latitudeDelta: 1, longitudeDelta: 1)), animated: false); map.addAnnotations(pins); map.layoutIfNeeded()
    let cluster = map.annotations(in: .world).compactMap { $0 as? MKClusterAnnotation }.first
    same(cluster?.memberAnnotations.compactMap { $0.title.flatMap { $0 } }, ["a", "b"], "a cluster"); same(pins.map { map.view(for: $0)?.isHidden }, [true, true, false], "its members hide"); check(map.view(for: pins[0])?.cluster === cluster.flatMap { map.view(for: $0) }, "their view")
    map.setRegion(.init(center: rome, latitudinalMeters: 60, longitudinalMeters: 60), animated: false); map.layoutIfNeeded(); same(pins.map { map.view(for: $0)?.isHidden }, [false, false, false], "from near, no cluster")
    watcher.heard = []; map.selectAnnotation(pins[0], animated: false); map.selectAnnotation(pins[1], animated: false); same(watcher.heard, ["select a", "deselect", "select b"], "selection"); map.removeAnnotations(pins); same(map.annotations.count, 0, "none")
    map.showAnnotations([pins[0], pins[2]], animated: false); check(map.visibleMapRect.contains(MKMapPoint(pins[0].coordinate)) && map.visibleMapRect.contains(MKMapPoint(pins[2].coordinate)), "all shown")

    // Shapes
    let square = MKPolygon(coordinates: [.init(latitude: 41, longitude: 12), .init(latitude: 41, longitude: 13), .init(latitude: 42, longitude: 13), .init(latitude: 42, longitude: 12)])
    map.addOverlay(square, level: .aboveRoads); map.layoutIfNeeded(); check(map.renderer(for: square) is MKPolygonRenderer, "a renderer"); same(map.overlays(in: .aboveRoads).count, 1, "its level"); map.removeOverlay(square); same(map.overlays.count, 0, "removed")
    let line = MKGeodesicPolyline(coordinates: [.init(latitude: 40.6, longitude: -73.8), .init(latitude: 51.5, longitude: -0.5)], count: 2); check(MKMapPoint(x: line.boundingMapRect.midX, y: line.boundingMapRect.minY).coordinate.latitude > 52.5, "a flight goes north")
    // What a renderer of an app's own hears, as measured: the next power of two, and the screen's scale once it is on a map
    let hearing = Hearing(polyline: MKPolyline(coordinates: [.init(latitude: 41, longitude: 12), .init(latitude: 42, longitude: 13)], count: 2)); same(hearing.contentScaleFactor, 1, "not on a map yet"); watcher.own = hearing
    map.addOverlay(hearing.polyline); map.layoutIfNeeded(); _ = UIGraphicsImageRenderer(size: map.bounds.size).image { map.layer.render(in: $0.cgContext) }; let exact = log2(map.bounds.width / map.visibleMapRect.width)
    same(hearing.contentScaleFactor, map.traitCollection.displayScale, "on a map"); same(hearing.zoom.map { log2($0) }, exact.rounded(.up), "a power of two"); same(MKRoadWidthAtZoomScale(1.0 / 32), 288, "a road"); hearing.lineWidth = 10; hearing.strokeColor = .red
    let bits = CGContext(data: nil, width: 9, height: 9, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    hearing.applyStrokeProperties(to: bits, atZoomScale: 2); bits.move(to: CGPoint(x: 0, y: 4.5)); bits.addLine(to: CGPoint(x: 9, y: 4.5)); bits.replacePathWithStrokedPath(); same(bits.boundingBoxOfPath.height, 5 * hearing.contentScaleFactor, "three times as thick on a screen of 3x"); map.removeOverlay(hearing.polyline); watcher.own = nil
    // What Apple's simulator reports for a map of this size
    let plaza = CLLocationCoordinate2D(latitude: 37.788, longitude: -122.4075), sized = MKMapView(frame: CGRect(x: 0, y: 0, width: 393, height: 600)); window.addSubview(sized)
    func like(_ what: String, _ latitude: Double, _ longitude: Double, _ distance: Double, _ width: Double, _ height: Double, line: Int = #line) {
      let r = sized.region.span, rect = sized.visibleMapRect
      for (is_, apple) in [(r.latitudeDelta, latitude), (r.longitudeDelta, longitude), (sized.camera.centerCoordinateDistance, distance), (rect.width, width), (rect.height, height)] { check(abs(is_ / apple - 1) < 0.001, "\(what): \(is_), not \(apple)", line: line) }
    }
    sized.setRegion(.init(center: plaza, latitudinalMeters: 1000, longitudinalMeters: 1000), animated: false); like("a kilometer", 0.013697, 0.011353, 2836.9, 8465, 12924)
    sized.setCamera(.init(lookingAtCenter: plaza, fromDistance: 3000, pitch: 0, heading: 45), animated: false); like("turned", 0.016951, 0.021450, 3000, 15994, 15994)
    sized.setCamera(.init(lookingAtCenter: plaza, fromDistance: 1500, pitch: 60, heading: 0), animated: false); like("tilted", 0.018461, 0.011201, 1500, 8352, 17419)
    sized.setCamera(.init(lookingAtCenter: plaza, fromDistance: 100_000, pitch: 0, heading: 0), animated: false); like("far", 0.482837, 0.400184, 100_000, 298_399, 455_571)
    sized.setVisibleMapRect(.world, animated: false); like("the world", 137.918037, 126.364839, 39_806_232.9, 94_224_453, 143_854_127)
    sized.removeFromSuperview()
    let tiles = MKTileOverlay(urlTemplate: "https://example.com/{z}/{x}/{y}@{scale}x.png"); same(tiles.url(forTilePath: .init(x: 1, y: 2, z: 3, contentScaleFactor: 2)).absoluteString, "https://example.com/3/1/2@2x.png", "a tile's address")

    // GeoJSON
    let json = #"{"type":"FeatureCollection","features":[{"type":"Feature","id":7,"properties":{"name":"x"},"geometry":{"type":"Polygon","coordinates":[[[0,0],[4,0],[4,4],[0,0]],[[1,1],[2,1],[2,2],[1,1]]]}},{"type":"Feature","geometry":{"type":"Point","coordinates":[12.5,41.9]},"properties":null}]}"#
    let found = try MKGeoJSONDecoder().decode(Data(json.utf8)).compactMap { $0 as? MKGeoJSONFeature }
    same(found.first?.identifier, "7", "identifier"); same((found.first?.geometry.first as? MKPolygon)?.interiorPolygons?.count, 1, "a hole"); check(found.last.flatMap { $0.geometry.first as? MKPointAnnotation }.map { near($0.coordinate, 41.9, 12.5) } == true, "a point"); check(found.last?.properties == nil, "no properties")
    check((try? MKGeoJSONDecoder().decode(Data("{}".utf8))) == nil, "no GeoJSON")

    // Pictures
    let options = MKMapSnapshotter.Options(); options.region = .init(center: .init(latitude: 42.5, longitude: 12.5), span: .init(latitudeDelta: 6, longitudeDelta: 6)); options.size = CGSize(width: 200, height: 200); options.scale = 1; options.showsPointsOfInterest = false
    let snapshotter = MKMapSnapshotter(options: options); var snapshot: MKMapSnapshotter.Snapshot?; snapshotter.start { s, _ in snapshot = s }
    soon("a snapshot") { snapshot != nil }; same(snapshot?.image.size, CGSize(width: 200, height: 200), "its size")
    if let snapshot {
      func color(_ a: Double, _ b: Double) -> [Int] { let p = snapshot.point(for: .init(latitude: a, longitude: b)); return pixel(snapshot.image, Int(p.x), Int(p.y)) }
      let sea = color(41.2, 11.2), land = color(43.0, 12.2); check(sea.count == 3 && sea[2] > sea[0] + 40, "the sea is blue: \(sea)"); check(land.count == 3 && land.allSatisfy { $0 > 215 }, "land is light: \(land)")
    }

    // A cancelled snapshot lets go of what its answer holds, also when the next begins at once
    final class Held {}
    weak var held: Held?
    do { let mine = Held(); held = mine; snapshotter.start { _, _ in _ = mine } }
    snapshotter.cancel(); var restarted = false; snapshotter.start { s, _ in restarted = s != nil }
    soon("a snapshot after a cancelled one") { restarted }; soon("the cancelled one is gone") { held == nil }

    // Pictures from above: a violet one for the whole world, and a picture of the south that is clear in its left half, with nothing closer
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("tapsim-imagery-\(getpid())"); defer { try? FileManager.default.removeItem(at: folder) }
    func put(_ path: String, _ color: UIColor, from x: CGFloat) {
      let format = UIGraphicsImageRendererFormat(); format.scale = 1; format.opaque = x == 0
      let data = UIGraphicsImageRenderer(size: CGSize(width: 256, height: 256), format: format).pngData { _ in color.setFill(); UIRectFill(CGRect(x: x, y: 0, width: 256 - x, height: 256)) }, file = folder.appendingPathComponent(path)
      try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true); try? data.write(to: file)
    }
    put("whole/0/0/0", UIColor(red: 0.6, green: 0, blue: 0.8, alpha: 1), from: 0); put("part/1/0/1", UIColor(red: 1, green: 0.6, blue: 0, alpha: 1), from: 128)
    setenv("SIM_MAP_IMAGERY", "file://\(folder.path)/part/{z}/{x}/{y} | Part Company; file://\(folder.path)/whole/{z}/{x}/{y} | Whole Company", 1)
    let above = MKMapSnapshotter.Options(); above.region = .init(center: .init(latitude: -30, longitude: -90), span: .init(latitudeDelta: 20, longitudeDelta: 20)); above.size = CGSize(width: 200, height: 200); above.scale = 1; above.preferredConfiguration = MKImageryMapConfiguration()
    var seen: MKMapSnapshotter.Snapshot?; MKMapSnapshotter(options: above).start { s, _ in seen = s }
    soon("a snapshot from above") { seen != nil }; let left = pixel(seen?.image, 50, 100), right = pixel(seen?.image, 150, 100)
    check(left.count == 3 && abs(left[0] - 153) < 4 && left[1] < 4 && abs(left[2] - 204) < 4, "what lies below shows where a picture is clear: \(left)"); check(right.count == 3 && right[0] > 250 && abs(right[1] - 153) < 4 && right[2] < 4, "a picture: \(right)")

    // A map that is dragged keeps the part of the picture that still shows.
    for heading in [0.0, 30] {
      let start = Projection(center: MKMapPoint(.init(latitude: 41.0, longitude: 12.5)), scale: MKMapSize.world.width / 360 * 6 / 200, size: CGSize(width: 200, height: 240), heading: heading, pitch: 0)
      var first = MapKit.Scene(projection: start, pixels: 2), next = first
      for (x, y) in [(31.3, -17.8), (-40, 22.2), (0, 12), (3.1, 0)] {
        first.projection.center = next.projection.center
        guard let old = Picture.draw(first) else { check(false, "a picture"); break }
        next.projection.center = start.mapPoint(CGPoint(x: 100 + x, y: 120 + y))
        guard let moved = Picture.draw(next, after: old), let whole = Picture.draw(moved.scene) else { check(false, "a moved picture"); break }
        check(old.isComplete, "the built-in map is whole")
        let shift = moved.scene.projection.point(next.projection.center); check(abs(shift.x - 100) < 0.26 && abs(shift.y - 120) < 0.26, "less than a pixel away: \(shift)")
        let a = bytes(moved.ground), b = bytes(whole.ground), wrong = zip(a, b).reduce(0) { $0 + (abs(Int($1.0) - Int($1.1)) > 3 ? 1 : 0) }
        check(a.count == b.count && wrong < a.count / 2000, "the same as if all of it was drawn, moved by \(x), \(y): \(wrong) of \(a.count)")
        check(zip(a, bytes(old.ground)).contains { abs(Int($0) - Int($1)) > 20 }, "it moved")
      }
    }

    let both = MapKit.Scene(projection: Projection(center: MKMapPoint(.init(latitude: 41.9, longitude: 12.5)), scale: MKMapSize.world.width / 360 * 6 / 200, size: CGSize(width: 200, height: 240)), pixels: 2)
    if let joined = Picture.draw(both, joined: true), let whole = joined.whole, let names = joined.names {
      let format = UIGraphicsImageRendererFormat(); format.scale = 1
      let wanted = UIGraphicsImageRenderer(size: CGSize(width: whole.width, height: whole.height), format: format).image { _ in for part in [joined.ground, names] { UIImage(cgImage: part).draw(at: .zero) } }
      let a = bytes(whole), b = bytes(wanted.cgImage!), ground = bytes(joined.ground)
      same(zip(a, b).filter { abs(Int($0) - Int($1)) > 3 }.count, 0, "the ground with its names"); check(zip(a, ground).contains { abs(Int($0) - Int($1)) > 60 }, "there are names")
    } else { check(false, "a joined picture") }

    // Street pictures
    var asked = false; let around = MKLookAroundSceneRequest(coordinate: .init(latitude: 41.9, longitude: 12.5))
    around.getSceneWithCompletionHandler { scene, error in asked = scene == nil && error == nil }; check(around.isLoading, "asks"); soon("a place without street pictures is no error") { asked }; check(!around.isLoading && !around.isCancelled, "done")
    let street = MKLookAroundViewController(nibName: nil, bundle: nil); street.view.layoutIfNeeded(); check(street.scene == nil && street.view.subviews.first is UILabel, "says that there is nothing")

    // The device
    setenv("SIM_LOCATION", "41.9,12.5", 1); watcher.heard = []
    let manager = CLLocationManager(); manager.requestWhenInUseAuthorization(); map.setUserTrackingMode(.follow, animated: false)
    soon("follows the device") { map.userLocation.location != nil && near(map.centerCoordinate, 41.9, 12.5) }; check(watcher.heard.contains("mode 1"), "tracking"); check(map.view(for: map.userLocation) != nil, "the blue dot")
    typealias Turn = @convention(c) (Double) -> Void; typealias Loading = @convention(c) () -> UnsafePointer<CChar>?
    let turn = unsafeBitCast(dlsym(nil, "tapsim_set_heading")!, to: Turn.self), loading = unsafeBitCast(dlsym(nil, "tapsim_is_loading")!, to: Loading.self)
    map.setUserTrackingMode(.followWithHeading, animated: false); turn(90); soon("turns with the compass") { abs(map.camera.heading - 90) < 1 && map.userLocation.heading?.trueHeading == 90 }
    map.userTrackingMode = .none; turn(180); RunLoop.main.run(until: Date().addingTimeInterval(0.3)); check(abs(map.camera.heading - 90) < 1, "and no longer when told not to")
    map.camera.heading = 0; soon("nothing left to load") { loading() == nil }
    // Places of the map itself
    let own = MKMapView(frame: window.bounds), ear = Watcher(); own.delegate = ear; own.setRegion(.init(center: .init(latitude: 41.9, longitude: 12.5), span: .init(latitudeDelta: 4, longitudeDelta: 4)), animated: false); window.addSubview(own); own.layoutIfNeeded()
    soon("drawn") { ear.heard.contains("loaded") }
    let name = own.convert(CLLocationCoordinate2D(latitude: 41.8919, longitude: 12.5113), toPointTo: own); own.tapped(at: CGPoint(x: name.x + 12, y: name.y)); same(own.selectedAnnotations.count, 0, "not asked for")
    own.selectableMapFeatures = [.territories]; own.tapped(at: CGPoint(x: name.x + 12, y: name.y)); let rome2 = own.selectedAnnotations.first as? MKMapFeatureAnnotation; same(rome2?.title, "Rome", "a city"); same(rome2?.featureType, .territory, "its type"); check(ear.heard.contains("select Rome"), "told")
    check(own.annotations.isEmpty && rome2.flatMap { own.view(for: $0) }?.superview === own, "a view, but no annotation"); own.layoutIfNeeded(); own.selectableMapFeatures = []; own.tapped(at: CGPoint(x: 3, y: 3)); same(own.selectedAnnotations.count, 0, "let go"); check(rome2.flatMap { own.view(for: $0) } == nil, "and its view is gone")
    // An app that sets the region whenever it hears of one gets an end.
    final class Echo: NSObject, MKMapViewDelegate { var count = 0; func mapView(_ map: MKMapView, regionDidChangeAnimated animated: Bool) { count += 1; if count < 50 { map.setRegion(map.region, animated: true) } } }
    let echo = Echo(), loose = MKMapView(frame: CGRect(x: 0, y: 0, width: 300, height: 500)); loose.delegate = echo; loose.setRegion(.init(center: .init(latitude: 41.9, longitude: 12.5), span: .init(latitudeDelta: 4, longitudeDelta: 4)), animated: true)
    same(echo.count, 1, "told once about a region that stays")
    // Names of the map leave room for an app's markers.
    own.selectableMapFeatures = [.territories]; let spot = CGPoint(x: name.x + 12, y: name.y), pin = MKPointAnnotation(); pin.coordinate = .init(latitude: 41.8919, longitude: 12.5113); pin.title = "Office"
    func hasRome() -> Bool { own.tapped(at: spot); defer { own.tapped(at: CGPoint(x: 3, y: 3)) }; return own.selectedAnnotations.first is MKMapFeatureAnnotation }
    own.isUserInteractionEnabled = false; check(hasRome(), "there before"); own.addAnnotation(pin)
    own.delegate = nil; soon("room for the marker") { own.layoutIfNeeded(); own.view(for: pin)?.isHidden = true; return !hasRome() }
    let before = own.view(for: pin)!.center.x; pin.coordinate.longitude += 0.05; check(own.view(for: pin)!.center.x > before + 3, "the marker moves along"); pin.coordinate.longitude -= 0.0499
    soon("not for one that travels") { own.layoutIfNeeded(); own.view(for: pin)?.isHidden = true; return hasRome() }
    if let marker = own.view(for: pin) as? MKMarkerAnnotationView {
      check(RoundMarker.isUsed == (UIDevice.current.systemVersion.hasPrefix("2")), "round since iOS 26"); same(marker.bounds.height, RoundMarker.isUsed ? 35 : 33, "its height"); same(marker.centerOffset.y, -marker.bounds.height / 2, "the place is at its point")
      let colors = RoundMarker.colors(.init(red: 0.5, green: 0.5, blue: 0.5, alpha: 1), dark: false); check(pixel(UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).image { _ in colors[0].setFill(); UIRectFill(CGRect(x: 0, y: 0, width: 40, height: 40)) }, 5, 5)[0] > 140, "lighter at the top")
    }
    own.removeAnnotation(pin); soon("and back again") { own.layoutIfNeeded(); return hasRome() }
    // UIKit makes any view with a frame alone
    final class Dot: MKAnnotationView { override init(annotation: (any MKAnnotation)?, reuseIdentifier: String?) { super.init(annotation: annotation, reuseIdentifier: reuseIdentifier); canShowCallout = true }; required init?(coder: NSCoder) { nil } }
    let bare = MKAnnotationView(frame: CGRect(x: 1, y: 2, width: 30, height: 40)); same(bare.frame, CGRect(x: 1, y: 2, width: 30, height: 40), "a frame alone"); check(bare.annotation == nil, "no place"); check(Dot(frame: .zero).canShowCallout, "through its own initializer")
    let packed = NSValue(mkCoordinate: .init(latitude: 1.5, longitude: -2.25)).mkCoordinateValue; check(packed.latitude == 1.5 && packed.longitude == -2.25 && NSValue(mkCoordinateSpan: .init(latitudeDelta: 3, longitudeDelta: 4)).mkCoordinateSpanValue.longitudeDelta == 4, "places in values")
    finish("MapKitTests")
  }
}
