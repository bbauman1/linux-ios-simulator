@_implementationOnly import CMapData
import Foundation

// What is built in: a map of the whole world for small scales, from Natural Earth, and the cities of GeoNames.

public struct City: Sendable {
  public var name: String, otherName: String, countryCode: String, region: String, shortRegion: String
  public var latitude: Double, longitude: Double, population: Int, timeZone: String, rank: UInt8, capital: String
  public var place: SIMD2<Double> { World.place(latitude: latitude, longitude: longitude) }
}

public enum World {
  /// Mercator, as map points, but with a world that is 1 wide.
  public static func place(latitude: Double, longitude: Double) -> SIMD2<Double> {
    let s = sin(min(max(latitude, -85.05112878), 85.05112878) * .pi / 180)
    return SIMD2((longitude + 180) / 360, 0.5 - log((1 + s) / (1 - s)) / (4 * .pi))
  }
  public static func coordinate(_ p: SIMD2<Double>) -> (latitude: Double, longitude: Double) { (atan(sinh(.pi * (1 - 2 * p.y))) * 180 / .pi, p.x * 360 - 180) }
  /// In meters, on a ball.
  public static func distance(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double {
    let a = coordinate(a), b = coordinate(b), r = Double.pi / 180
    let h = pow(sin((b.latitude - a.latitude) * r / 2), 2) + cos(a.latitude * r) * cos(b.latitude * r) * pow(sin((b.longitude - a.longitude) * r / 2), 2)
    return 2 * 6_371_008.8 * asin(min(1, h.squareRoot()))
  }
  /// The size of the world, 1, in meters at some height of the map.
  public static func meters(at p: SIMD2<Double>) -> Double { 40_075_016.68 * cos(coordinate(p).latitude * .pi / 180) }

  /// The built-in tiles are of these two levels. Every other level shows a part of them.
  static let coarse = 2, fine = 5
  public static func level(for zoom: Int) -> Int { zoom < 5 ? coarse : fine }

  private static func bytes(_ start: UnsafePointer<UInt8>, _ end: UnsafePointer<UInt8>) -> UnsafeRawBufferPointer { .init(start: start, count: end - start) }
  private static var world: UnsafeRawBufferPointer { bytes(world_start(), world_end()) }
  private static func number<T: FixedWidthInteger>(_ at: Int, _: T.Type) -> Int { Int(T(littleEndian: world.loadUnaligned(fromByteOffset: at, as: T.self))) }
  private static let index: [TileID: Range<Int>] = {
    var index: [TileID: Range<Int>] = [:]
    for i in 0..<number(4, UInt32.self) {
      let at = 8 + 14 * i, offset = number(at + 6, UInt32.self)
      index[.init(z: number(at, UInt8.self), x: number(at + 2, UInt16.self), y: number(at + 4, UInt16.self))] = offset..<offset + number(at + 10, UInt32.self)
    }
    return index
  }()
  /// Nil where there is only sea.
  static func tile(_ id: TileID) -> Tile? {
    guard let range = index[id] else { return nil }
    return try? Tile(id: id, compressed: UnsafeRawBufferPointer(rebasing: world[range]))
  }

  // MARK: Countries and cities

  private static let text: [Substring] = {
    let raw = (try? inflated(bytes(places_start(), places_end()))) ?? []
    return String(decoding: raw, as: UTF8.self).split(separator: "\n", omittingEmptySubsequences: false)
  }()
  public static let countries: [String: String] = .init(uniqueKeysWithValues: text[1].split(separator: "\t").compactMap { pair in
    pair.firstIndex(of: "=").map { (String(pair[..<$0]), String(pair[pair.index(after: $0)...])) }
  })
  /// The largest first.
  public static let cities: [City] = {
    let zones = text[0].split(separator: "\t").map(String.init)
    return text.dropFirst(2).compactMap { line in
      let f = line.split(separator: "\t", omittingEmptySubsequences: false)
      guard f.count == 11, let latitude = Double(f[5]), let longitude = Double(f[6]), let zone = Int(f[8]) else { return nil }
      return City(name: String(f[0]), otherName: String(f[1]), countryCode: String(f[2]), region: String(f[3]), shortRegion: String(f[4]), latitude: latitude, longitude: longitude,
                  population: Int(f[7]) ?? 0, timeZone: zones[zone], rank: UInt8(f[9]) ?? 10, capital: String(f[10]))
    }
  }()
  /// Famous places and airports, with their names and where they roughly are.
  static let landmarks: [(names: [String], category: String, latitude: Double, longitude: Double)] = text.dropFirst(2).compactMap { line in
    let f = line.split(separator: "\t", omittingEmptySubsequences: false)
    guard f.count == 5, let latitude = Double(f[3]), let longitude = Double(f[4]) else { return nil }
    return ([String(f[0])] + f[1].split(separator: ";").map(String.init), String(f[2]), latitude, longitude)
  }
  /// By tile of level 5.
  private static let grid: [TileID: [Int]] = Dictionary(grouping: cities.indices) { TileID(z: fine, at: cities[$0].place) }
  static func cities(in id: TileID) -> [City] { grid[id]?.map { cities[$0] } ?? [] }

  private static let shapes = tile(.init(z: 0, x: 0, y: 0))?.features ?? []
  public static func country(at p: SIMD2<Double>) -> String? {
    shapes.first { feature in
      var inside = false
      for ring in feature.parts {
        var a = ring.last!
        for b in ring {
          if (Double(a.y) > p.y) != (Double(b.y) > p.y), p.x < Double(b.x - a.x) * (p.y - Double(a.y)) / Double(b.y - a.y) + Double(a.x) { inside.toggle() }
          a = b
        }
      }
      return inside
    }?.name
  }
  /// The nearest city, but large ones reach further than small ones.
  public static func city(near p: SIMD2<Double>, country: String?) -> City? {
    let center = TileID(z: fine, at: p)
    var best: (City, Double)?
    for dx in -1...1 {
      for dy in -1...1 {
        for i in grid[.init(z: fine, x: center.x + dx, y: center.y + dy)] ?? [] where country == nil || cities[i].countryCode == country {
          let d = distance(cities[i].place, p) / pow(Double(max(cities[i].population, 1000)), 0.5)
          if d < best?.1 ?? .infinity { best = (cities[i], d) }
        }
      }
    }
    return best?.0
  }
  /// Whether a place counts as being in or near a city.
  static func reaches(_ city: City, _ p: SIMD2<Double>) -> Bool { distance(city.place, p) < 30_000 + 20 * Double(max(city.population, 0)).squareRoot() }
  /// The country of an island or a coast that the map of the world is too rough for.
  static func countryOfCoast(at p: SIMD2<Double>) -> String? {
    let center = TileID(z: fine, at: p)
    var best: (code: String, away: Double) = ("", 60_000)
    for dx in -1...1 {
      for dy in -1...1 {
        for i in grid[.init(z: fine, x: center.x + dx, y: center.y + dy)] ?? [] {
          let away = distance(cities[i].place, p)
          if away < best.away { best = (cities[i].countryCode, away) }
        }
      }
    }
    return best.code.isEmpty ? nil : best.code
  }
}
