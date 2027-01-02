import CoreLocation
import MapKit
@_spi(Host) import SwiftUI
import _MapKit_SwiftUI
import UIKit

struct NoText: TextEngine { func measure(_ text: ResolvedText, in proposal: ProposedViewSize) -> TextMetrics { TextMetrics(size: CGSize(width: CGFloat(min(text.string.count * 7, 200)), height: 16), firstBaseline: 12, lastBaseline: 12) } }
@MainActor func soon(_ what: String, line: Int = #line, _ test: () -> Bool) {
  let end = Date().addingTimeInterval(8)
  while Date() < end { if test() { return check(true, what) }; RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
  check(false, what, line: line)
}
@MainActor final class Keeper: NSObject, @preconcurrency MKMapViewDelegate, @preconcurrency MKMapItemDetailViewControllerDelegate {
  var accessory: MKSelectionAccessory?, finished = 0
  func mapView(_ mapView: MKMapView, selectionAccessoryFor annotation: any MKAnnotation) -> MKSelectionAccessory? { accessory }
  func mapItemDetailViewControllerDidFinish(_ detailViewController: MKMapItemDetailViewController) { finished += 1 }
}
@MainActor func labels(_ view: UIView) -> [String] { view.isHidden ? [] : ((view as? UILabel)?.text.map { [$0] } ?? []) + view.subviews.flatMap(labels) }
@MainActor func texts(_ host: ViewHost) -> [String] { func all(_ e: AccessibilityElement) -> [String] { [e.label].compactMap { $0 } + e.children.flatMap(all) }; return host.accessibilityElements().flatMap(all) }

@main struct MapCardTests {
  @MainActor static func main() async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("close-\(getpid())"); defer { try? FileManager.default.removeItem(at: folder) }
    setenv("SIM_MAPS", "file://\(folder.path)/{z}/{x}/{y}.pbf", 1)
    let answers = FileManager.default.temporaryDirectory.appendingPathComponent("cards-\(getpid()).json"); defer { try? FileManager.default.removeItem(at: answers) }
    try Data(#"{"search": {"*": [{"name": "Tea House", "latitude": 40, "longitude": -90, "street": "5 Main St", "city": "Springfield", "region": "IL", "country": "US", "category": "FoodMarket", "phone": "+1 555 0100", "url": "https://www.example.com/tea"}]}}"#.utf8).write(to: answers)
    setenv("SIM_MAP_ANSWERS", answers.path, 1)
    let item = try await MKLocalSearch(request: .init(naturalLanguageQuery: "tea")).start().mapItems[0]
    // The page
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852)), root = UIViewController(), keeper = Keeper(); window.rootViewController = root; window.makeKeyAndVisible()
    let page = MKMapItemDetailViewController(mapItem: nil, displaysMap: true); page.delegate = keeper; page.view.frame = window.bounds; page.view.layoutIfNeeded()
    check(!labels(page.view).contains("Tea House"), "it waits for a place"); page.mapItem = item; page.view.layoutIfNeeded()
    let shown = labels(page.view); for text in ["Tea House", "Food Market · Springfield", "+1 555 0100", "example.com"] { check(shown.contains(text), "\(text) in \(shown)") }
    check(shown.contains { $0.contains("5 Main St") }, "an address")
    root.present(page, animated: false); soon("it is up") { root.presentedViewController === page }; root.dismiss(animated: false); soon("the delegate hears that it is gone") { keeper.finished == 1 }
    // On a map
    let map = MKMapView(frame: window.bounds); map.delegate = keeper; root.view.addSubview(map); map.setRegion(.init(center: .init(latitude: 40, longitude: -90), latitudinalMeters: 1000, longitudinalMeters: 1000), animated: false)
    let pin = MKMapItemAnnotation(mapItem: item)!; map.addAnnotation(pin); map.layoutIfNeeded(); same(pin.title, "Tea House", "its name")
    keeper.accessory = .mapItemDetail(.callout(.compact)); map.selectAnnotation(pin, animated: false); check(labels(map).contains("Food Market · Springfield"), "a small bubble"); check(!labels(map).contains("Phone"), "without details"); map.deselectAnnotation(pin, animated: false); check(!labels(map).contains("Food Market · Springfield"), "gone")
    keeper.accessory = .mapItemDetail(.callout(.full)); map.selectAnnotation(pin, animated: false); check(labels(map).contains("Phone"), "a large one"); map.deselectAnnotation(pin, animated: false)
    UIView.setAnimationsEnabled(false)  // nothing draws here, so they would never end
    keeper.accessory = .mapItemDetail(.sheet(presentedFrom: root)); map.selectAnnotation(pin, animated: false); soon("a sheet") { root.presentedViewController is MKMapItemDetailViewController }
    root.dismiss(animated: false); soon("nothing is selected after it") { map.selectedAnnotations.isEmpty }
    let second = MKMapItemAnnotation(mapItem: item)!; map.addAnnotation(second); map.selectAnnotation(pin, animated: false); let first = root.presentedViewController; check(first is MKMapItemDetailViewController, "again")
    map.selectAnnotation(second, animated: false); soon("the other one's sheet") { root.presentedViewController is MKMapItemDetailViewController && root.presentedViewController !== first }; check(map.selectedAnnotations.first === second, "which is selected")
    map.deselectAnnotation(second, animated: false); soon("no sheet without a selection") { root.presentedViewController == nil }; map.removeAnnotation(second)
    check(MKMapItemAnnotation(mapItem: MKMapItem(placemark: MKPlacemark(coordinate: kCLLocationCoordinate2DInvalid))) == nil, "an item that is nowhere")
    // SwiftUI
    func host(_ view: some View) -> ViewHost { let h = ViewHost(size: CGSize(width: 393, height: 852), textEngine: NoText(), rootView: view); _ = h.render(); return h }
    let region = MapCameraPosition.region(.init(center: .init(latitude: 40, longitude: -90), latitudinalMeters: 1000, longitudinalMeters: 1000))
    for (style, isThere) in [(MapItemDetailSelectionAccessoryStyle?.some(.callout(.full)), true), (.sheet, true), (nil, false)] {
      let h = host(Map(initialPosition: region, selection: .constant(1 as Int?)) { Marker(item: item).tag(1).mapItemDetailSelectionAccessory(style) })
      soon("SwiftUI's card: \(texts(h))") { h.advance(to: Date().timeIntervalSinceReferenceDate); _ = h.render(); return texts(h).contains("Phone") == isThere }
    }
    // ForEach's ids are tags where they have the type of the selection
    let each = ForEach([item], id: \.self) { Marker(item: $0).mapItemDetailSelectionAccessory(.callout(.full)) }
    let byItem = host(Map(initialPosition: region, selection: .constant(item as MKMapItem?)) { each })
    soon("chosen by its id: \(texts(byItem))") { byItem.advance(to: Date().timeIntervalSinceReferenceDate); _ = byItem.render(); return texts(byItem).contains("Phone") }
    let byEither = host(Map(initialPosition: region, selection: .constant(MapSelection(item) as MapSelection<MKMapItem>?)) { each })
    soon("also in a MapSelection: \(texts(byEither))") { byEither.advance(to: Date().timeIntervalSinceReferenceDate); _ = byEither.render(); return texts(byEither).contains("Phone") }
    let alone = host(Text("Hi").mapItemDetailSheet(item: .constant(item), displaysMap: false)); soon("a sheet by itself: \(texts(alone))") { _ = alone.render(); return texts(alone).contains("example.com") }
    // Controls
    let controls = host(Map(initialPosition: region).mapControls { MapCompass(); Button("Recenter") {}; MapScaleView().mapControlVisibility(.visible); MapPitchToggle() })
    soon("the scale: \(texts(controls))") { controls.advance(to: Date().timeIntervalSinceReferenceDate); _ = controls.render(); return texts(controls).contains("Scale") }
    func place(_ name: String) -> CGRect? { func all(_ e: AccessibilityElement) -> [AccessibilityElement] { [e] + e.children.flatMap(all) }; return controls.accessibilityElements().flatMap(all).first { $0.label == name }.map { CGRect(x: $0.frame[0], y: $0.frame[1], width: $0.frame[2], height: $0.frame[3]) } }
    same(texts(controls).filter { $0 == "Recenter" }.count, 1, "an app's own control shows once"); check((place("Scale")?.midX ?? 999) < 196 && (place("Recenter")?.midX ?? 0) > 196, "the scale is on the other side: \(place("Scale") as Any), \(place("Recenter") as Any)")
    for _ in 0..<50 { controls.advance(to: Date().timeIntervalSinceReferenceDate); _ = controls.render(); RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }  // the map's picture comes
    same(controls.unsettledUpdates, 0, "it comes to rest")
    check(abs((place("3D")?.minY ?? 0) - (place("Recenter")?.maxY ?? 0)) < 30, "no gap: \(place("3D") as Any)")
    // Two fingers
    var camera: MapCamera?
    func fingers(_ steps: [(Double, Double, CGSize)], modes: MapInteractionModes = .all) -> MapCamera? {
      camera = nil
      let h = host(Map(initialPosition: region, interactionModes: modes).onMapCameraChange(frequency: .continuous) { camera = $0.camera })
      h.pinchBegan(at: CGPoint(x: 196, y: 426), time: 1)
      for (i, s) in steps.enumerated() { h.pinchChanged(scale: s.0, rotation: .degrees(s.1), moved: s.2, time: 1.1 + Double(i) / 10); _ = h.render() }
      h.pinchEnded(time: 2.5); _ = h.render(); RunLoop.main.run(until: Date().addingTimeInterval(0.05)); return camera
    }
    let up = [(1.0, 3.0, CGSize(width: 0, height: -5)), (1.0, 0.0, CGSize(width: 0, height: -40)), (1.02, 0.0, CGSize(width: 2, height: -100))]
    let tilted = fingers(up); check(abs((tilted?.pitch ?? 0) - 35) < 0.5, "both fingers up tilt it: \(tilted as Any)"); same(tilted.map { remainder($0.heading, 360) }, 0, "and don't turn it")
    check(abs(fingers(up, modes: [.pan, .zoom])?.pitch ?? 0) < 0.01, "unless the app forbids it")
    let turned = fingers([(1.1, 15, .zero), (1.5, 40, CGSize(width: 0, height: -40))]); same(turned?.pitch, 0, "turning doesn't tilt"); check(abs(abs(remainder(turned?.heading ?? 0, 360)) - 40) < 0.5, "it turns: \(turned as Any)")
    // Very close up: a road that passes far from here doesn't show, and one that is here does
    func field(_ n: UInt8, _ bytes: [UInt8]) -> [UInt8] { [n << 3 | 2] + (bytes.count > 127 ? [UInt8(bytes.count & 127) | 128, UInt8(bytes.count >> 7)] : [UInt8(bytes.count)]) + bytes }
    func number(_ n: Int) -> [UInt8] { var n = UInt64(bitPattern: Int64(n << 1 ^ n >> 63)), bytes: [UInt8] = []; while n > 127 { bytes.append(UInt8(n & 127) | 128); n >>= 7 }; return bytes + [UInt8(n)] }
    var seed = 7, corners: [SIMD2<Int>] = []  // a road that goes all over the tile
    for _ in 0..<26 { func next() -> Int { seed = (seed * 1_103_515_245 + 12345) & 0x7fff_ffff; return (seed >> 8) % 4096 }; corners.append(SIMD2(next(), next())) }
    var line: [UInt8] = [9] + number(corners[0].x) + number(corners[0].y) + [202, 1]
    for (p, q) in zip(corners, corners.dropFirst()) { line += number(q.x - p.x) + number(q.y - p.y) }
    let layer = field(1, Array("transportation".utf8)) + field(2, field(2, [0, 0]) + [24, 2] + field(4, line)) + field(3, Array("class".utf8)) + field(4, field(1, Array("motorway".utf8))) + [40, 128, 32, 120, 2]
    try FileManager.default.createDirectory(at: folder.appendingPathComponent("14/8192"), withIntermediateDirectories: true); try Data(field(3, layer)).write(to: folder.appendingPathComponent("14/8192/8191.pbf"))
    let side = MKMapSize.world.width / 16384, corner = MKMapPoint(x: MKMapSize.world.width / 2, y: MKMapSize.world.height / 2 - side)
    var wrong = 0, seen = 0
    for (x, y) in [(0.5, 0.5), (0.3, 0.6), (0.7, 0.4), (0.4, 0.3), (0.6, 0.7)] {
      let o = MKMapSnapshotter.Options(), wide = side / 18; o.size = CGSize(width: 300, height: 300); o.scale = 3; o.mapRect = MKMapRect(x: corner.x + side * x - wide / 2, y: corner.y + side * y - wide / 2, width: wide, height: wide)
      let image = try await MKMapSnapshotter(options: o).start().image.cgImage!, bytes = image.dataProvider!.data! as Data
      for v in stride(from: 5, to: 900, by: 30) { for u in stride(from: 5, to: 900, by: 30) {
        let at = v * image.bytesPerRow + u * 4, p = SIMD2(x + (Double(u) / 900 - 0.5) / 18, y + (Double(v) / 900 - 0.5) / 18) * 4096
        var far = Double.infinity  // from the road, in points
        for (a, b) in zip(corners, corners.dropFirst()) {
          let a = SIMD2<Double>(a), d = SIMD2<Double>(b) - a, t = min(max(((p - a) * d).sum() / (d * d).sum(), 0), 1), e = p - a - d * t
          far = min(far, (e * e).sum().squareRoot() * 5400 / 4096)
        }
        let yellow = Int(bytes[at + 2]) - Int(bytes[at]) > 60  // blue comes first
        if yellow { seen += 1 }; if yellow ? far > 40 : far < 1 { wrong += 1 }
      } }
    }
    check(seen > 50, "the road shows: \(seen)"); same(wrong, 0, "and only where it is")
    finish("Map cards")
  }
}
