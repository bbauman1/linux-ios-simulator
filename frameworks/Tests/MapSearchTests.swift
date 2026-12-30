import Foundation
import _MapData

/// A small town at the edge of Berlin, in the tiles of OpenMapTiles. Its streets are 1/8 of a tile apart, and its tiles meet in the middle of town.
struct Town {
  static let z = 14, x = 8802, y = 5373
  let folder = FileManager.default.temporaryDirectory.appendingPathComponent("tapsim-town-\(getpid())")
  init() throws {
    for dx in 0..<2 {
      var tile = Vector(), roads: [(Vector.Shape, [String: Any])] = [], names = roads
      func road(_ points: [(Int, Int)], _ name: String, _ words: [String: Any] = ["class": "minor"]) { roads.append((.line(points), words)); if !name.isEmpty { names.append((.line(points), ["class": words["class"]!, "name": name])) } }
      // From one tile into the next, a little over the border
      road(dx == 0 ? [(512, 1024), (2048, 1024), (4096, 1024), (4160, 1024)] : [(-64, 1024), (0, 1024), (1024, 1024), (2048, 1024)], "Lindenstraße")
      road(dx == 0 ? [(512, 1024), (512, 3072), (4160, 3072)] : [(-64, 3072), (2048, 3072), (2048, 1024)], "Ring", ["class": "motorway"])
      if dx == 0 {
        road([(2048, 1024), (2048, 2048), (2048, 3000)], "Schulweg"); road([(2048, 2048), (3000, 2048)], "Kurze Gasse", ["class": "minor", "oneway": 1])
        // No road leads to this one.
        road([(3500, 1500), (3600, 1500)], "Insel")
        tile.layer("poi", [(.point(2100, 1100), ["class": "cafe", "name": "Café Anna", "rank": 1]), (.point(3000, 2100), ["class": "cafe", "name": "Kaffee Otto", "rank": 9]), (.point(2100, 1900), ["class": "library", "name": "Bücherei"])])
        tile.layer("housenumber", [(.point(2060, 1500), ["housenumber": "7"]), (.point(1000, 1035), ["housenumber": "7"]), (.point(2060, 1600), ["housenumber": "9"])])
      }
      tile.layer("transportation", roads); tile.layer("transportation_name", names)
      let place = folder.appendingPathComponent("14/\(Self.x + dx)"); try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true); try tile.data.write(to: place.appendingPathComponent("\(Self.y).pbf"))
    }
  }
  static func at(_ px: Double, _ py: Double) -> SIMD2<Double> { SIMD2(Double(x) + px / 4096, Double(y) + py / 4096) / Double(1 << z) }
}

@main struct MapSearchTests {
  static func main() throws {
    let town = try Town(); defer { try? FileManager.default.removeItem(at: town.folder) }
    setenv("SIM_MAPS", "file://\(town.folder.path)/{z}/{x}/{y}.pbf", 1)
    func find(_ text: String, limit: Int = 25, _ change: (inout Places.Question) -> Void = { _ in }) throws -> [Place] {
      var q = Places.Question(); q.text = text; q.limit = limit; q.center = Town.at(2048, 1024); q.radius = 1e-4; change(&q); return try Places.search(q)
    }
    // Places
    same(try find("coffee").map(\.name), ["Café Anna", "Kaffee Otto"], "a kind, the nearest first"); same(try find("Cafe An").map(\.name), ["Café Anna"], "a name without its accent")
    same(try find("coffee").first?.city, "Berlin", "the city around it"); same(try find("coffee").first?.countryName, "Germany", "the country")
    same(try find("") { $0.categories = ["Library"] }.map(\.name), ["Bücherei"], "all of a kind"); same(try find("coffee") { $0.excluded = ["Cafe"] }.count, 0, "a filter"); same(try find("xyzzy").count, 0, "nothing")
    // Addresses
    let seven = try find("Schulweg 7").first; same(seven?.name, "Schulweg 7", "a number beside its street"); check(World.distance(seven?.at ?? .zero, Town.at(2060, 1500)) < 2, "where it is"); same(seven?.number, "7", "the number")
    same(try find("7 Lindenstrasse, Berlin").first?.name, "Lindenstraße 7", "the other street, written otherwise"); same(try find("Schulweg").first?.street, "Schulweg", "a street alone")
    // Cities
    same(try find("Portland, OR").map { "\($0.name) \($0.region) \($0.country)" }, ["Portland OR US"], "a city with its state"); same(try find("Paris").first?.country, "FR", "the largest of the name"); same(try ["Paris", "Sydney", "Rome", "Leeds"].map { try find($0).first?.region }, ["Île-de-France", "New South Wales", "Lazio", "England"], "their regions"); same(try find("München").first?.region, "Bavaria", "a name in its own language")
    // Famous places, from anywhere
    same(try find("eiffel tower").first.map { "\($0.name), \($0.city), \($0.country), \($0.category)" }, "Eiffel Tower, Paris, FR, Landmark", "far away"); same(try find("Louvre, Paris").first?.name, "Louvre Museum", "another name, and its city"); same(try find("Louvre, Berlin").count, 0, "not in that city")
    same(try find("SFO").first?.name, "San Francisco International Airport", "the code of an airport"); same(try find("Mont-Saint-Michel").first?.country, "FR", "off the coast"); same(try find("Uluru").first?.city, "", "far from any city")
    same(try find("British Museum").map(\.name), ["British Museum"], "one museum, not all"); same(try find("Paris").first?.category, "", "a large city comes first"); same(try find("Eiffel Tower") { $0.excluded = ["Landmark"] }.count, 0, "a filter for them")
    // While typing
    let typed = try Places.suggestions({ var q = Places.Question(); q.text = "caf"; q.center = Town.at(2048, 1024); q.radius = 1e-4; return q }(), wantsQueries: true); check(typed.contains { $0.title == "Café Anna" }, "typed \(typed.map(\.title))")
    let half = try Places.suggestions({ var q = Places.Question(); q.text = "eiff"; return q }(), wantsQueries: true); same(half.first.map { "\($0.title), \($0.subtitle)" }, "Eiffel Tower, Paris, Île-de-France", "half a name")
    let only = try Places.suggestions({ var q = Places.Question(); q.text = "eiff"; q.wantsAddresses = false; return q }(), wantsQueries: false); same(only.first?.title, "Eiffel Tower", "half a name, without addresses")
    // What is here
    func here(_ x: Double, _ y: Double) throws -> Place? { let c = World.coordinate(Town.at(x, y)); return try Places.at(c.latitude, c.longitude) }
    same(try here(2055, 1505)?.name, "Schulweg 7", "a house"); same(try here(1500, 1030)?.name, "Lindenstraße", "a street"); same(try here(1500, 1030)?.city, "Berlin", "its city"); same(try Places.at(0, -150)?.ocean, "North Pacific Ocean", "a sea")
    // Ways
    let tile = World.meters(at: Town.at(0, 0)) / Double(1 << Town.z)
    func way(_ a: (Double, Double), _ b: (Double, Double), _ by: Travel = .driving, avoidsHighways: Bool = false) throws -> Route { try Routes.find(from: Town.at(a.0, a.1), to: Town.at(b.0, b.1), by: by, avoidsHighways: avoidsHighways)[0] }
    let over = try way((3000, 1024), (6096 - 1000, 1024), .walking); check(abs(over.distance - tile * 2096 / 4096) < 3, "over the border of two tiles: \(over.distance)"); same(over.name, "Lindenstraße", "its name"); same(over.steps.map(\.instructions), ["Proceed to Lindenstraße", "Arrive at the destination"], "its steps")
    let turn = try way((1000, 1024), (2048, 1800), .walking); same(turn.steps.map(\.instructions), ["Proceed to Lindenstraße", "Turn right onto Schulweg", "Arrive at the destination"], "a turn"); check(abs(turn.steps.map(\.distance).reduce(0, +) - turn.distance) < 0.1, "the steps add up")
    check(turn.time > turn.distance / 1.5, "a walk takes its time"); same(try way((600, 1024), (6000, 1030)).name, "Ring", "faster by motorway"); same(try way((600, 1024), (6000, 1030), avoidsHighways: true).name, "Lindenstraße", "without it"); same(try way((600, 1024), (6000, 1030), .walking).name, "Lindenstraße", "not on foot")
    let there = try way((2048, 1900), (2900, 2048)).distance; check(there < tile * 0.3, "along a one-way street: \(there)")
    do { let back = try way((2900, 2048), (2048, 1900)); check(back.steps.count <= 2 || back.distance > there * 1.5 || !back.points.contains { abs($0.x - Town.at(2500, 0).x) < 1e-9 }, "not against it") } catch MapFailure.notFound { check(true, "no way back") }
    do { _ = try Routes.find(from: Town.at(2048, 1024), to: World.place(latitude: 21.3, longitude: -157.8), by: .driving); check(false, "over the ocean") } catch MapFailure.notFound {}
    // Answers of a test
    let file = town.folder.appendingPathComponent("answers.json"); setenv("SIM_MAP_ANSWERS", file.path, 1)
    try Data(#"{"search": {"Tea": [{"name": "Tea House", "latitude": 1, "longitude": 2, "street": "5 Main St", "city": "Springfield", "region": "IL", "country": "US", "category": "Cafe"}], "*": []}, "reverse": [{"street": "1 Home Rd", "latitude": 10, "longitude": 20}], "routes": [{"to": [1, 2], "name": "Main St", "distance": 1200, "time": 300, "points": [[0, 0], [1, 2]], "steps": [{"instructions": "Turn left", "distance": 1200}]}]}"#.utf8).write(to: file)
    same(try find("tea").first.map { "\($0.name), \($0.address), \($0.city)" }, "Tea House, 5 Main St, Springfield", "a given place"); same(try find("coffee").count, 0, "nothing else"); same(try Places.at(10, 20.0001)?.name, "1 Home Rd", "a given address"); same(try here(2055, 1505)?.name, "Schulweg 7", "others as before")
    let given = try Routes.find(from: .zero, to: World.place(latitude: 1, longitude: 2), by: .driving)[0]; same("\(given.name) \(given.distance) \(given.time) \(given.steps[0].instructions) \(given.points.count)", "Main St 1200.0 300.0 Turn left 2", "a given route")
    try Data(#"{"error": true}"#.utf8).write(to: file); do { _ = try find("tea"); check(false, "an error") } catch MapFailure.offline {}; unsetenv("SIM_MAP_ANSWERS")
    // A server of one's own
    let feature = #"{"features": [{"geometry": {"coordinates": [13.4, 52.5]}, "properties": {"name": "Alex", "osm_value": "cafe", "osm_key": "amenity", "street": "Platz", "housenumber": "3", "city": "Berlin", "countrycode": "de"}}]}"#
    let server = town.folder.appendingPathComponent("server"); try FileManager.default.createDirectory(at: server, withIntermediateDirectories: true); try Data(feature.utf8).write(to: server.appendingPathComponent("api")); try Data(feature.utf8).write(to: server.appendingPathComponent("reverse"))
    setenv("SIM_MAP_SEARCH", "file://\(server.path)", 1); same(try find("Alex").first.map { "\($0.name) \($0.category) \($0.address) \($0.country)" }, "Alex Cafe Platz 3 DE", "Photon's answer"); same(try Places.at(52.5, 13.4)?.street, "Platz", "and in reverse"); unsetenv("SIM_MAP_SEARCH")
    // Cut off
    setenv("SIM_NETWORK", "none", 1); do { _ = try find("coffee"); check(false, "no network") } catch MapFailure.offline {}; do { _ = try way((1000, 1024), (2048, 1800)); check(false, "no network") } catch MapFailure.offline {}
    finish("Map search")
  }
}
