import Foundation

// QR codes as ISO/IEC 18004 describes them. The text goes in as bytes.

// For each level and version: check bytes in a block, and how many blocks
let qrCheckBytes: [[Int]] = [
  [7, 10, 15, 20, 26, 18, 20, 24, 30, 18, 20, 24, 26, 30, 22, 24, 28, 30, 28, 28, 28, 28, 30, 30, 26, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30],
  [10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24, 28, 28, 26, 26, 26, 26, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28],
  [13, 22, 18, 26, 18, 24, 18, 22, 20, 24, 28, 26, 24, 20, 30, 24, 28, 28, 26, 30, 28, 30, 30, 30, 30, 28, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30],
  [17, 28, 22, 16, 22, 28, 26, 26, 24, 28, 24, 28, 22, 24, 24, 30, 28, 28, 26, 28, 30, 24, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30, 30]]
let qrBlockCounts: [[Int]] = [
  [1, 1, 1, 1, 1, 2, 2, 2, 2, 4, 4, 4, 4, 4, 6, 6, 6, 6, 7, 8, 8, 9, 9, 10, 12, 12, 12, 13, 14, 15, 16, 17, 18, 19, 19, 20, 21, 22, 24, 25],
  [1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9, 9, 10, 10, 11, 13, 14, 16, 17, 17, 18, 20, 21, 23, 25, 26, 28, 29, 31, 33, 35, 37, 38, 40, 43, 45, 47, 49],
  [1, 1, 2, 2, 4, 4, 6, 6, 8, 8, 8, 10, 12, 16, 12, 17, 16, 18, 21, 20, 23, 23, 25, 27, 29, 34, 34, 35, 38, 40, 43, 45, 48, 51, 53, 56, 59, 62, 65, 68],
  [1, 1, 2, 4, 4, 4, 5, 6, 8, 8, 11, 11, 16, 16, 18, 16, 19, 21, 25, 25, 25, 34, 30, 32, 35, 37, 40, 42, 45, 48, 51, 54, 57, 60, 63, 66, 70, 74, 77, 81]]
func qrModules(_ version: Int) -> Int {
  var n = (16 * version + 128) * version + 64
  if version >= 2 { let k = version / 7 + 2; n -= (25 * k - 10) * k - 55; if version >= 7 { n -= 36 } }
  return n
}
func qrTimes(_ a: UInt8, _ b: UInt8) -> UInt8 { var z = 0; for i in (0..<8).reversed() { z = z << 1 ^ (z >> 7) * 0x11D; z ^= Int(b >> UInt8(i) & 1) * Int(a) }; return UInt8(z) }
nonisolated(unsafe) let qrMasks: [(Int, Int) -> Bool] = [{ ($0 + $1) % 2 == 0 }, { _, y in y % 2 == 0 }, { x, _ in x % 3 == 0 }, { ($0 + $1) % 3 == 0 }, { ($0 / 3 + $1 / 2) % 2 == 0 }, { $0 * $1 % 2 + $0 * $1 % 3 == 0 }, { ($0 * $1 % 2 + $0 * $1 % 3) % 2 == 0 }, { (($0 + $1) % 2 + $0 * $1 % 3) % 2 == 0 }]
/// The middles of the small squares, in both directions
func qrPlaces(_ version: Int) -> [Int] {
  guard version > 1 else { return [] }
  let count = version / 7 + 2, step = (version * 8 + count * 3 + 5) / (count * 4 - 4) * 2
  return [6] + (0..<(count - 1)).map { version * 4 + 10 - $0 * step }.reversed()
}

func qrCode(_ message: [UInt8], level: String) -> [[Bool]]? {
  let row = ["L": 0, "M": 1, "Q": 2, "H": 3][level] ?? 1
  func capacity(_ version: Int) -> Int { qrModules(version) / 8 - qrCheckBytes[row][version - 1] * qrBlockCounts[row][version - 1] }
  guard let version = (1...40).first(where: { 4 + ($0 < 10 ? 8 : 16) + 8 * message.count <= 8 * capacity($0) }) else { return nil }

  // The text, its end and what fills the rest
  var bits: [Bool] = []
  func put(_ value: Int, _ count: Int) { for i in (0..<count).reversed() { bits.append(value >> i & 1 == 1) } }
  put(4, 4); put(message.count, version < 10 ? 8 : 16); for byte in message { put(Int(byte), 8) }
  let room = 8 * capacity(version)
  put(0, min(4, room - bits.count)); put(0, (8 - bits.count % 8) % 8)
  var filler = 0xEC; while bits.count < room { put(filler, 8); filler ^= 0xEC ^ 0x11 }
  let data = stride(from: 0, to: bits.count, by: 8).map { start in (0..<8).reduce(UInt8(0)) { $0 << 1 | (bits[start + $1] ? 1 : 0) } }

  return qrSquare(data, row: row, version: version)
}
/// The square for data that already has its end and its filling
func qrSquare(_ data: [UInt8], row: Int, version: Int, mask: Int? = nil) -> [[Bool]] {
  // Check bytes after Reed and Solomon
  let degree = qrCheckBytes[row][version - 1], blocks = qrBlockCounts[row][version - 1], total = qrModules(version) / 8
  var divisor = [UInt8](repeating: 0, count: degree); divisor[degree - 1] = 1
  var root: UInt8 = 1
  for _ in 0..<degree { for j in 0..<degree { divisor[j] = qrTimes(divisor[j], root); if j + 1 < degree { divisor[j] ^= divisor[j + 1] } }; root = qrTimes(root, 2) }
  func check(_ block: ArraySlice<UInt8>) -> [UInt8] {
    var rest = [UInt8](repeating: 0, count: degree)
    for byte in block { let factor = byte ^ rest.removeFirst(); rest.append(0); for i in 0..<degree { rest[i] ^= qrTimes(divisor[i], factor) } }
    return rest
  }
  let short = blocks - total % blocks, length = total / blocks - degree
  var parts: [ArraySlice<UInt8>] = [], checks: [[UInt8]] = [], at = 0
  for i in 0..<blocks { let size = length + (i < short ? 0 : 1); parts.append(data[at..<(at + size)]); checks.append(check(data[at..<(at + size)])); at += size }
  var words: [UInt8] = []
  for i in 0...length { for part in parts where i < part.count { words.append(part[part.startIndex + i]) } }
  for i in 0..<degree { for one in checks { words.append(one[i]) } }

  // The square
  let size = version * 4 + 17
  var dark = [[Bool]](repeating: .init(repeating: false, count: size), count: size), fixed = dark
  func set(_ x: Int, _ y: Int, _ on: Bool) { guard x >= 0, y >= 0, x < size, y < size else { return }; dark[y][x] = on; fixed[y][x] = true }
  for i in 0..<size { set(6, i, i % 2 == 0); set(i, 6, i % 2 == 0) }
  for (cx, cy) in [(3, 3), (size - 4, 3), (3, size - 4)] { for dy in -4...4 { for dx in -4...4 { let far = max(abs(dx), abs(dy)); set(cx + dx, cy + dy, far != 2 && far != 4) } } }
  if version > 1 {
    let places = qrPlaces(version), count = places.count
    for (i, x) in places.enumerated() { for (j, y) in places.enumerated() where !(i == 0 && j == 0 || i == 0 && j == count - 1 || i == count - 1 && j == 0) {
      for dy in -2...2 { for dx in -2...2 { set(x + dx, y + dy, max(abs(dx), abs(dy)) != 1) } }
    } }
  }
  func format(_ mask: Int) {
    let value = [1, 0, 3, 2][row] << 3 | mask
    var rest = value; for _ in 0..<10 { rest = rest << 1 ^ (rest >> 9) * 0x537 }
    let all = (value << 10 | rest) ^ 0x5412
    func bit(_ i: Int) -> Bool { all >> i & 1 == 1 }
    for i in 0...5 { set(8, i, bit(i)) }
    set(8, 7, bit(6)); set(8, 8, bit(7)); set(7, 8, bit(8))
    for i in 9..<15 { set(14 - i, 8, bit(i)) }
    for i in 0..<8 { set(size - 1 - i, 8, bit(i)) }
    for i in 8..<15 { set(8, size - 15 + i, bit(i)) }
    set(8, size - 8, true)
  }
  format(0)
  if version >= 7 {
    var rest = version; for _ in 0..<12 { rest = rest << 1 ^ (rest >> 11) * 0x1F25 }
    let all = version << 12 | rest
    for i in 0..<18 { let on = all >> i & 1 == 1, a = size - 11 + i % 3, b = i / 3; set(a, b, on); set(b, a, on) }
  }
  var next = 0
  for step in stride(from: size - 1, to: 0, by: -2) {
    let right = step <= 6 ? step - 1 : step
    for vertical in 0..<size { for j in 0..<2 {
      let x = right - j, y = (right + 1) & 2 == 0 ? size - 1 - vertical : vertical
      if !fixed[y][x], next < words.count * 8 { dark[y][x] = words[next >> 3] >> UInt8(7 - next & 7) & 1 == 1; next += 1 }
    } }
  }
  func masked(_ mask: Int) { for y in 0..<size { for x in 0..<size where !fixed[y][x] && qrMasks[mask](x, y) { dark[y][x].toggle() } } }
  /// How hard it is to read: long runs, squares, things that look like corners, and much more of one color
  func penalty() -> Int {
    var sum = 0
    for turned in [false, true] { for i in 0..<size {
      let line = (0..<size).map { turned ? dark[$0][i] : dark[i][$0] }
      var run = 1
      for j in 1...size { if j < size, line[j] == line[j - 1] { run += 1 } else { if run >= 5 { sum += run - 2 }; run = 1 } }
      let corner = [true, false, true, true, true, false, true]
      for j in 0...(size - 7) where Array(line[j..<(j + 7)]) == corner {
        if (1...4).allSatisfy({ j - $0 < 0 || !line[j - $0] }) || (7...10).allSatisfy({ j + $0 >= size || !line[j + $0] }) { sum += 40 }
      }
    } }
    for y in 0..<(size - 1) { for x in 0..<(size - 1) where dark[y][x] == dark[y][x + 1] && dark[y][x] == dark[y + 1][x] && dark[y][x] == dark[y + 1][x + 1] { sum += 3 } }
    let share = dark.joined().count { $0 }
    return sum + abs(share * 20 - size * size * 10) / (size * size) * 10
  }
  let best = mask ?? (0..<8).min { a, b in func cost(_ m: Int) -> Int { masked(m); format(m); defer { masked(m) }; return penalty() }; return cost(a) < cost(b) }!
  masked(best); format(best)
  return dark
}
