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
    // Far outside of the tiles of a region the built-in map shows through, but not in a gap between them.
    func ground(_ x: Int) -> Set<TileID> { let maps = Maps(setting: "file://\(folder.path)/one/{z}/{x}/{y}.pbf", folder: nil), side = 1 / Double(1 << 14), a = SIMD2(Double(x) + 0.1, 7.1) * side, b = SIMD2(Double(x) + 1.9, 7.9) * side; var answer = maps.tiles(from: a, to: b, zoom: 14.2); for _ in 0..<200 where !answer.isComplete { Thread.sleep(forTimeInterval: 0.02); answer = maps.tiles(from: a, to: b, zoom: 14.2) }; return answer.ground }
    same(ground(500).count, 0, "outside of the region"); same(ground(5).count, 2, "a gap: \(ground(5))")

    same(Category.search("coffee"), ["Cafe"], "what people type"); same(Category.search("Gas station"), ["GasStation"], "two words"); same(Category.search("Elm"), nil, "a name")

    // Pictures from above, from a server that knows some of level 3 and counts
    let server = try PictureServer(["/a/3/1/2": "near", "/a/2/3/3": "far", "/b/0/0/0": "all", "/a/3/6/0": "<html>"])
    func pictures(_ setting: String) -> Imagery { Imagery(setting: setting, maps: "none", folder: folder, tell: {}) }
    func wait(_ ask: () -> Imagery.Answer) -> String {
      for _ in 0..<250 {
        Thread.sleep(forTimeInterval: 0.02)
        switch ask() {
        case .ready(let id, let data, isLast: true): return "\(id.z)/\(id.x)/\(id.y) \(String(decoding: data, as: UTF8.self))"
        case .nothing: return "nothing"
        default: continue
        }
      }
      return "never"
    }
    let first = "http://127.0.0.1:\(server.port)/a/{z}/{x}/{y}", second = "http://127.0.0.1:\(server.port)/b/{z}/{x}/{y}", both = pictures("\(first) | Company A; \(second) | B")
    same(wait { both.picture(.init(z: 3, x: 1, y: 2)) }, "3/1/2 near", "a picture"); same(both.credit(.init(z: 3, x: 1, y: 2)), "Company A", "who made it")
    same(wait { both.picture(.init(z: 3, x: 7, y: 7)) }, "2/3/3 far", "a larger square where there is no closer one"); same(wait { both.picture(.init(z: 3, x: 5, y: 1)) }, "0/0/0 all", "the next server"); same(both.credit(.init(z: 0, x: 0, y: 0)), "B", "who made that")
    same(wait { both.ground(.init(z: 3, x: 1, y: 2)) }, "0/0/0 all", "what lies below"); let alone = pictures(first); same(wait { alone.picture(.init(z: 3, x: 6, y: 0)) }, "nothing", "a page is no picture")
    let count = server.count; same(wait { both.picture(.init(z: 3, x: 1, y: 2)) }, "3/1/2 near", "again"); let next = pictures("\(first) | Company A; \(second) | B")
    same(wait { next.picture(.init(z: 3, x: 1, y: 2)) }, "3/1/2 near", "kept"); same(wait { next.picture(.init(z: 3, x: 7, y: 7)) }, "2/3/3 far", "also what isn't there"); same(server.count, count, "no server is asked twice")
    check(server.requests.allSatisfy { $0.contains("User-Agent: map-client/1.0\r\n") }, "a generic name")
    check(Imagery(setting: "", maps: "", folder: nil, tell: {}).isOn, "on by itself"); check(!Imagery(setting: "none", maps: "", folder: nil, tell: {}).isOn, "off")
    check(!Imagery(setting: "", maps: "none", folder: nil, tell: {}).isOn && !Imagery(setting: "", maps: "https://example.com/{z}/{x}/{y}", folder: nil, tell: {}).isOn, "no other servers next to one's own")
    func american(_ latitude: Double, _ longitude: Double, _ z: Int = 12) -> Bool { let p = World.place(latitude: latitude, longitude: longitude) * Double(1 << z); return Imagery.isAmerican(TileID(z: z, x: Int(p.x), y: Int(p.y))) }
    check(american(37.79, -122.41) && american(21.3, -157.86) && american(61.2, -149.9) && american(18.4, -66.1) && american(25.77, -80.19), "the United States"); check(!american(46.8, -71.9) && !american(25.67, -100.3) && !american(48.86, 2.35) && !american(19.43, -99.13) && !american(-33.86, 151.21), "and not")
    finish("MapDataTests")
  }
}

/// Answers each request with a text for its path, or with 404.
final class PictureServer: @unchecked Sendable {
  let port: UInt16
  private let lock = NSLock()
  private var heard: [String] = []
  var requests: [String] { lock.withLock { heard } }
  var count: Int { requests.count }
  init(_ files: [String: String]) throws {
    let listener = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0)
    var address = sockaddr_in(), size = socklen_t(MemoryLayout<sockaddr_in>.size)
    address.sin_family = sa_family_t(AF_INET); address.sin_addr.s_addr = inet_addr("127.0.0.1")
    withUnsafeMutablePointer(to: &address) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { _ = bind(listener, $0, size); _ = listen(listener, 50); _ = getsockname(listener, $0, &size) } }
    port = UInt16(bigEndian: address.sin_port)
    Thread.detachNewThread { [self] in
      while true {
        let connection = accept(listener, nil, nil); guard connection >= 0 else { return }
        var text = "", bytes = [UInt8](repeating: 0, count: 4096)
        while !text.contains("\r\n\r\n") { let n = read(connection, &bytes, bytes.count); guard n > 0 else { break }; text += String(decoding: bytes[..<n], as: UTF8.self) }
        lock.withLock { heard.append(text) }
        let parts = text.split(separator: " "), file = parts.count > 1 ? files[String(parts[1])] : nil
        let answer = Array("HTTP/1.1 \(file == nil ? "404 Not Found" : "200 OK")\r\nContent-Length: \((file ?? "").utf8.count)\r\nConnection: close\r\n\r\n\(file ?? "")".utf8)
        _ = write(connection, answer, answer.count); close(connection)
      }
    }
  }
}
