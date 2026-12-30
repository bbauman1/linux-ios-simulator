import Foundation

/// Writes vector tiles, https://github.com/mapbox/vector-tile-spec, as a server would send them.
struct Vector {
  private(set) var data = Data()
  static func number(_ n: UInt64) -> Data { var n = n, d = Data(); while n > 127 { d.append(UInt8(n & 127 | 128)); n >>= 7 }; d.append(UInt8(n)); return d }
  static func field(_ id: UInt64, _ bytes: Data) -> Data { number(id << 3 | 2) + number(UInt64(bytes.count)) + bytes }
  static func field(_ id: UInt64, _ value: UInt64) -> Data { number(id << 3) + number(value) }
  enum Shape { case point(Int, Int), line([(Int, Int)]), area([(Int, Int)]) }
  mutating func layer(_ name: String, _ features: [(Shape, [String: Any])]) {
    var keys: [String] = [], values: [Data] = [], body = Data()
    for (shape, words) in features {
      var tags = Data()
      for (key, value) in words.sorted(by: { $0.key < $1.key }) {
        let bytes = (value as? String).map { Self.field(1, Data($0.utf8)) } ?? (value as? Bool).map { Self.field(7, $0 ? 1 : 0) } ?? Self.field(4, UInt64(value as! Int))
        if !keys.contains(key) { keys.append(key) }; values.append(bytes); tags += Self.number(UInt64(keys.firstIndex(of: key)!)) + Self.number(UInt64(values.count - 1))
      }
      var at = (0, 0), geometry = Data(), type: UInt64 = 1
      func go(_ p: (Int, Int)) { for d in [p.0 - at.0, p.1 - at.1] { geometry += Self.number(UInt64(bitPattern: Int64(d << 1 ^ d >> 63))) }; at = p }
      func lines(_ points: [(Int, Int)]) { geometry += Self.number(1 << 3 | 1); go(points[0]); geometry += Self.number(UInt64(points.count - 1) << 3 | 2); points.dropFirst().forEach(go) }
      switch shape {
      case .point(let x, let y): geometry += Self.number(1 << 3 | 1); go((x, y))
      case .line(let points): type = 2; lines(points)
      case .area(let points): type = 3; lines(points); geometry += Self.number(1 << 3 | 7)
      }
      body += Self.field(2, Self.field(2, tags) + Self.field(3, type) + Self.field(4, geometry))
    }
    body = Self.field(1, Data(name.utf8)) + body
    for key in keys { body += Self.field(3, Data(key.utf8)) }
    for value in values { body += Self.field(4, value) }
    data += Self.field(3, body + Self.field(5, 4096) + Self.field(15, 2))
  }
}
