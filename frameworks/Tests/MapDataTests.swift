import Foundation
import _MapData

@main struct MapDataTests {
  static func main() throws {
    // The built-in world
    func country(_ latitude: Double, _ longitude: Double) -> String? { World.country(at: World.place(latitude: latitude, longitude: longitude)) }
    same(country(48.86, 2.35), "FR", "Paris"); same(country(-25, 134), "AU", "Australia"); same(country(0, -30), nil, "the Atlantic")
    let tokyo = World.city(near: World.place(latitude: 35.68, longitude: 139.69), country: "JP"); same(tokyo?.name, "Tokyo", "Tokyo"); same(tokyo?.timeZone, "Asia/Tokyo", "its time")
    check(World.cities.count > 30_000, "cities"); check(abs(World.distance(World.place(latitude: 0, longitude: 0), World.place(latitude: 0, longitude: 1)) - 111_319) < 300, "one degree")
    let there = World.coordinate(World.place(latitude: -33.86, longitude: 151.21)); check(abs(there.latitude + 33.86) < 1e-9 && abs(there.longitude - 151.21) < 1e-9, "there and back")
    for zoom in [0.0, 3, 6, 12] {
      let p = World.place(latitude: 47, longitude: 8), d = SIMD2(repeating: 0.4 / pow(2, zoom)), tiles = Maps.builtIn(from: pointwiseMax(p - d, .zero), to: pointwiseMin(p + d, SIMD2(1, 1)), zoom: zoom)
      check(tiles.contains { !$0[.land].isEmpty }, "land at \(zoom)")
    }

    // No network
    let none = Maps(setting: "none", folder: nil), low = World.place(latitude: 40.8, longitude: -74), high = World.place(latitude: 40.7, longitude: -73.9)
    var answer = none.tiles(from: low, to: high, zoom: 14)
    for _ in 0..<100 where !answer.isComplete { Thread.sleep(forTimeInterval: 0.02); answer = none.tiles(from: low, to: high, zoom: 14) }
    check(answer.isComplete && !answer.failed && answer.tiles.isEmpty, "nothing comes, and that is no error"); check((try? none.tile(.all, .init(z: 14, x: 1, y: 1))) == nil, "a search fails")

    // The two common kinds of map servers, as folders
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("tapsim-maps-\(getpid())"); defer { try? FileManager.default.removeItem(at: folder) }
    let square = [(0, 0), (2048, 0), (2048, 2048), (0, 2048)]
    var one = Vector()
    one.layer("water", [(.area(square), ["class": "lake"])])
    one.layer("transportation", [(.line([(0, 100), (4096, 100)]), ["class": "motorway", "oneway": 1]), (.line([(0, 0), (9, 9)]), ["class": "primary", "brunnel": "bridge", "ramp": 1]), (.line([(0, 0), (9, 9)]), ["class": "rail"])])
    one.layer("transportation_name", [(.line([(0, 100), (4096, 100)]), ["class": "motorway", "name": "Ringweg", "ref": "A10"])])
    one.layer("poi", [(.point(1024, 3072), ["class": "cafe", "name": "Kaffee", "name:en": "Coffee", "rank": 3]), (.point(9, 9), ["class": "art_gallery", "subclass": "artwork", "name": "Statue"]), (.point(9, 9), ["class": "bus", "subclass": "bus_stop", "name": "Elm Street", "rank": 1])])
    one.layer("park", ["national_park", "nature_reserve", "conservation", "historic", "protected_area", "marine"].map { (.area(square), ["class": $0]) })
    one.layer("place", [(.point(5, 5), ["class": "city", "name": "Amsterdam", "rank": 2, "capital": 2])])
    one.layer("building", [(.area(square), ["render_height": 45])])
    var two = Vector()
    two.layer("water", [(.area(square), ["kind": "lake"])])
    two.layer("roads", [(.line([(0, 0), (9, 9)]), ["kind": "minor_road", "kind_detail": "residential", "name": "Elm Street", "oneway": "yes"]), (.line([(0, 0), (9, 9)]), ["kind": "highway", "kind_detail": "motorway", "is_tunnel": true])])
    two.layer("pois", [(.point(1, 1), ["kind": "museum", "name": "Art"])])
    two.layer("places", [(.point(1, 1), ["kind": "locality", "kind_detail": "town", "name": "Spring"])])
    for (name, vector) in [("one", one), ("two", two)] {
      try FileManager.default.createDirectory(at: folder.appendingPathComponent("\(name)/14/5"), withIntermediateDirectories: true); try vector.data.write(to: folder.appendingPathComponent("\(name)/14/5/7.pbf"))
    }
    func tile(_ name: String) throws -> Tile { try Maps(setting: "file://\(folder.path)/\(name)/{z}/{x}/{y}.pbf", folder: nil).tile(.all, .init(z: 14, x: 5, y: 7))! }
    let a = try tile("one"), b = try tile("two")
    same(a[.water].first?.parts.first?.contains(SIMD2(0.5, 0.5)), true, "a lake's shape"); same(a[.building].first?.height, 45, "a height")
    let ring = a[.motorway]; same(ring.count, 2, "a road and its name"); same(ring.first { $0.rank != 255 }?.flags, .oneWay, "one way"); same(ring.first { $0.rank == 255 }.map { $0.name + $0.extra }, "RingwegA10", "names")
    same(a[.primary].first?.flags, [.bridge, .ramp], "a bridge"); same(a[.rail].count, 1, "rails"); same(a[.city].first?.extra, "c", "a capital")
    let cafe = a[.place].first; same(cafe?.name, "Coffee", "the English name"); same(cafe?.extra, "Cafe", "Apple's word"); same(cafe?.parts, [[SIMD2(0.25, 0.75)]], "where")
    same(a[.place].map(\.name), ["Coffee", "Elm Street"], "no statues"); same(a[.place].last?.rank, 240, "bus stops come last"); same(a[.park].count, 3, "parks, but not everything that is protected")
    same(b[.water].count, 1, "a lake"); same(b[.minor].first?.name, "Elm Street", "a street"); same(b[.minor].first?.flags, .oneWay, "one way"); same(b[.motorway].first?.flags, .tunnel, "a tunnel"); same(b[.place].first?.extra, "Museum", "a museum"); same(b[.town].first?.name, "Spring", "a town")
    check((try? Maps(setting: "file://\(folder.path)/one/{z}/{x}/{y}.pbf", folder: nil).tile(.all, .init(z: 14, x: 5, y: 8))) == nil, "a tile that isn't there")

    same(Category.search("coffee"), ["Cafe"], "what people type"); same(Category.search("Gas station"), ["GasStation"], "two words"); same(Category.search("Elm"), nil, "a name")
    finish("MapDataTests")
  }
}
