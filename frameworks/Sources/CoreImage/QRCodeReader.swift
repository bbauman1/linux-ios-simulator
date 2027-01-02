import CoreGraphics
import Foundation

// Finds QR codes in a picture and reads them: whole codes, turned or flipped by any angle, seen from straight ahead or nearly so.

public struct _QRCode: Sendable {
  public let bytes: [UInt8], text: String
  /// In the picture's own points, y growing upwards, and as seen by someone who holds the code upright
  public let topLeft: CGPoint, topRight: CGPoint, bottomLeft: CGPoint, bottomRight: CGPoint
  /// What kind of code it is, as Vision names it. The reader of barcodes gives others than this.
  public var kind = "QR"
  /// A QR code as it is made: its size, mask and corrected bytes
  public var descriptor: CIQRCodeDescriptor?
  public init(bytes: [UInt8], text: String, topLeft: CGPoint, topRight: CGPoint, bottomLeft: CGPoint, bottomRight: CGPoint, kind: String = "QR") {
    self.bytes = bytes; self.text = text; self.topLeft = topLeft; self.topRight = topRight; self.bottomLeft = bottomLeft; self.bottomRight = bottomRight; self.kind = kind
  }
  public var bounds: CGRect {
    let xs = [topLeft.x, topRight.x, bottomLeft.x, bottomRight.x], ys = [topLeft.y, topRight.y, bottomLeft.y, bottomRight.y]
    return CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
  }
}

public func _qrCodes(in image: CIImage) -> [_QRCode] {
  let extent = image.extent
  guard !extent.isInfinite, !extent.isEmpty else { return [] }
  let longest = max(extent.width, extent.height), scale = longest > 1600 ? 1600 / longest : 1
  let small = scale < 1 ? image.transformed(by: .init(scaleX: scale, y: scale)) : image
  let area = Area(small.extent), pixels = small.render(area)
  guard area.width >= 21, area.height >= 21 else { return [] }
  // Upside down, so that y grows downwards as in the code's own description
  var light = LightMap(width: area.width, height: area.height) { x, y in
    let p = pixels.data[(area.height - 1 - y) * area.width + x]
    return encoded(max(0, 0.2126 * p.x + 0.7152 * p.y + 0.0722 * p.z + (1 - p.w)))  // see-through counts as white
  }
  func out(_ p: SIMD2<Double>) -> CGPoint { CGPoint(x: (Double(area.x) + p.x) / Double(scale), y: (Double(area.y + area.height) - p.y) / Double(scale)) }
  // Edges are in the middle of dark and light, but which middle depends on whether the picture was scaled in linear light
  var found: [Found] = []
  for part: Float in [0.5, 0.73, 0.62] where found.isEmpty { light.split(part); found = light.codes() }
  return found.map { code in
    var made = _QRCode(bytes: code.bytes, text: code.text, topLeft: out(code.corners[0]), topRight: out(code.corners[1]), bottomLeft: out(code.corners[2]), bottomRight: out(code.corners[3]))
    made.descriptor = code.descriptor
    return made
  }
}

private struct Found { var descriptor: CIQRCodeDescriptor?, bytes: [UInt8], text: String, corners: [SIMD2<Double>] }
private struct Mark { var at: SIMD2<Double>, module: Double, seen = 1 }

private struct LightMap {
  let width: Int, height: Int
  private var values: [Float], dark: [Bool] = []

  init(width: Int, height: Int, _ value: (Int, Int) -> Float) {
    self.width = width; self.height = height
    values = [Float](repeating: 0, count: width * height)
    for y in 0..<height { for x in 0..<width { values[y * width + x] = value(x, y) } }
  }
  /// Dark compared with what is around it, because light is rarely even
  mutating func split(_ part: Float) {
    let tile = 32, across = (width + tile - 1) / tile, down = (height + tile - 1) / tile
    var low = [Float](repeating: 1, count: across * down), high = [Float](repeating: 0, count: across * down)
    for y in 0..<height { for x in 0..<width { let t = y / tile * across + x / tile, v = values[y * width + x]; low[t] = min(low[t], v); high[t] = max(high[t], v) } }
    var limit = [Float](repeating: 0, count: across * down)
    let allLow = low.min() ?? 0, allHigh = high.max() ?? 1
    for j in 0..<down { for i in 0..<across {
      var a: Float = 1, b: Float = 0
      for v in max(0, j - 2)...min(down - 1, j + 2) { for u in max(0, i - 2)...min(across - 1, i + 2) { a = min(a, low[v * across + u]); b = max(b, high[v * across + u]) } }
      if b - a <= 0.2 { a = allLow; b = allHigh }
      limit[j * across + i] = a + (b - a) * part
    } }
    dark = .init(repeating: false, count: width * height)
    for y in 0..<height { for x in 0..<width { dark[y * width + x] = values[y * width + x] < limit[y / tile * across + x / tile] } }
  }
  func isDark(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < width && y < height && dark[y * width + x] }
  func isDark(_ p: SIMD2<Double>) -> Bool { isDark(Int(p.x.rounded(.down)), Int(p.y.rounded(.down))) }

  // MARK: Finding the three big squares

  /// Dark, light, dark, light, dark in the proportions 1 1 3 1 1
  private func looksRight(_ runs: [Double]) -> Double? {
    let module = runs.reduce(0, +) / 7
    guard module >= 0.9 else { return nil }
    let slack = max(0.6 * module, 0.9)
    for (i, run) in runs.enumerated() where abs(run - (i == 2 ? 3 : 1) * module) > (i == 2 ? 2 : 1) * slack { return nil }
    return module
  }
  /// From the middle of a square outwards both ways: where its middle really is along this line, and the size of a module
  private func across(_ point: SIMD2<Double>, _ step: SIMD2<Double>, limit: Double, loose: Bool = false) -> (middle: Double, module: Double)? {
    let from = SIMD2(point.x.rounded(.down) + 0.5, point.y.rounded(.down) + 0.5)
    guard isDark(from) else { return nil }
    var ends: [[Double]] = []
    for sign in [-1.0, 1.0] {
      var edges: [Double] = [], color = true, t = 0.0
      while edges.count < 3 {
        t += 1
        guard t < limit else { return nil }
        let p = from + step * (t * sign)
        guard p.x > -2, p.y > -2, p.x < Double(width) + 2, p.y < Double(height) + 2 else { return nil }
        if isDark(p) != color { edges.append(t - 0.5); color.toggle() }
      }
      ends.append(edges)
    }
    let (a, b) = (ends[0], ends[1])
    if loose { return (0, 0) }
    guard let module = looksRight([a[2] - a[1], a[1] - a[0], a[0] + b[0], b[1] - b[0], b[2] - b[1]]) else { return nil }
    return ((b[0] - a[0]) / 2 + ((from - point) * step).sum(), module)
  }
  private func marks() -> [Mark] {
    var found: [Mark] = []
    for y in 0..<height {
      var runs: [Double] = [], start = 0
      for x in 1...width where x == width || isDark(x, y) != isDark(x - 1, y) {
        runs.append(Double(x - start)); start = x
        guard isDark(x - 1, y), runs.count >= 5, let module = looksRight(Array(runs.suffix(5))) else { continue }
        var at = SIMD2(Double(x) - runs[runs.count - 1] - runs[runs.count - 2] - runs[runs.count - 3] / 2, Double(y) + 0.5)
        guard let down = across(at, SIMD2(0, 1), limit: module * 9) else { continue }
        at.y += down.middle
        guard let along = across(at, SIMD2(1, 0), limit: module * 9) else { continue }
        at.x += along.middle
        // A turned square is longer when cut straight, but the same both ways
        guard max(along.module, down.module) < 1.5 * min(along.module, down.module), across(at, SIMD2(0.7071, 0.7071), limit: module * 14, loose: true) != nil else { continue }
        let one = Mark(at: at, module: (along.module + down.module) / 2)
        if let i = found.firstIndex(where: { distance($0.at, at) < 2.5 * $0.module }) {
          let n = Double(found[i].seen)
          found[i].at = (found[i].at * n + at) / (n + 1); found[i].module = (found[i].module * n + one.module) / (n + 1); found[i].seen += 1
        } else { found.append(one) }
      }
    }
    return found
  }
  private func distance(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double { let d = a - b; return (d.x * d.x + d.y * d.y).squareRoot() }

  // MARK: Reading

  func codes() -> [Found] {
    let marks = Array(marks().sorted { $0.seen > $1.seen }.prefix(16))
    var result: [Found] = [], used: Set<Int> = []
    // Every corner with two others at a right angle and the same distance, best first
    var tries: [(score: Double, corner: Int, a: Int, b: Int)] = []
    for i in marks.indices { for j in marks.indices where j != i { for k in marks.indices where k > j && k != i {
      let u = marks[j].at - marks[i].at, v = marks[k].at - marks[i].at, a = distance(u, .zero), b = distance(v, .zero)
      let sizes = [marks[i].module, marks[j].module, marks[k].module]
      guard sizes.max()! < 1.6 * sizes.min()!, a > 10 * sizes.min()! else { continue }
      let score = abs((u * v).sum()) / (a * b) + abs(a - b) / max(a, b)
      if score < 0.5 { tries.append((score, i, j, k)) }
    } } }
    for (_, i, j, k) in tries.sorted(by: { $0.score < $1.score }).prefix(200) where used.isDisjoint(with: [i, j, k]) {
      // Both ways round, because the code may be mirrored
      let u = marks[j].at - marks[i].at, v = marks[k].at - marks[i].at, clockwise = u.x * v.y - u.y * v.x > 0
      let (right, down) = clockwise ? (j, k) : (k, j)
      let module = (marks[i].module + marks[j].module + marks[k].module) / 3
      if let code = read(marks[i].at, marks[right].at, marks[down].at, module) ?? read(marks[i].at, marks[down].at, marks[right].at, module) { result.append(code); used.formUnion([i, j, k]) }
    }
    return result
  }
  private func read(_ corner: SIMD2<Double>, _ right: SIMD2<Double>, _ down: SIMD2<Double>, _ module: Double) -> Found? {
    // The squares were measured along the picture's rows and columns, which makes turned ones look larger
    let u = right - corner, v = down - corner, length = distance(u, .zero), module = module * max(abs(u.x), abs(u.y)) / length
    let guess = Int((((length + distance(v, .zero)) / 2 / module - 10) / 4).rounded())
    for version in [0, -1, 1, -2, 2, -3, 3].map({ guess + $0 }) where (1...40).contains(version) {
      let size = version * 4 + 17, span = Double(size - 7)
      var far = right + down - corner  // where a fourth square would have its middle
      if version > 1 {
        // The small square near that corner says how much the picture leans
        let place = span - 3, expected = corner + (u + v) * (place / span), module = length / span
        if let at = smallSquare(near: expected, u / span, v / span, reach: Int((module * 4).rounded(.up))) { far = corner + (at - corner) * (span / place) }
      }
      let bend = far - right - down + corner
      func point(_ x: Double, _ y: Double) -> SIMD2<Double> { let s = (x - 3.5) / span, t = (y - 3.5) / span; return corner + u * s + v * t + bend * (s * t) }
      let grid = (0..<size).map { y in (0..<size).map { x in isDark(point(Double(x) + 0.5, Double(y) + 0.5)) } }
      if let read = qrRead(grid), let text = qrText(read.words, version) {
        let n = Double(size)
        let descriptor = CIQRCodeDescriptor(payload: Data(read.words), symbolVersion: version, maskPattern: UInt8(read.mask), errorCorrectionLevel: [.levelL, .levelM, .levelQ, .levelH][read.level])
        return Found(descriptor: descriptor, bytes: text.bytes, text: text.text, corners: [point(0, 0), point(n, 0), point(0, n), point(n, n)])
      }
    }
    return nil
  }
  private func smallSquare(near: SIMD2<Double>, _ x: SIMD2<Double>, _ y: SIMD2<Double>, reach: Int) -> SIMD2<Double>? {
    var best = 21, sum = SIMD2<Double>.zero, count = 0.0
    for j in -reach...reach { for i in -reach...reach {
      let at = near + SIMD2(Double(i), Double(j)); var right = 0
      for b in -2...2 { for a in -2...2 where isDark(at + x * Double(a) + y * Double(b)) == (max(abs(a), abs(b)) != 1) { right += 1 } }
      if right > best { best = right; sum = at; count = 1 } else if right == best, count > 0 { sum += at; count += 1 }
    } }
    return count > 0 ? sum / count : nil
  }
}

// MARK: From the squares to bytes

private func qrRead(_ grid: [[Bool]]) -> (words: [UInt8], level: Int, mask: Int)? {
  let size = grid.count, version = (size - 17) / 4
  // Its level and mask are written twice, so that one copy may be dirty
  let one = (0...5).map { (8, $0) } + [(8, 7), (8, 8), (7, 8)] + (9..<15).map { (14 - $0, 8) }
  let two = (0..<8).map { (size - 1 - $0, 8) } + (8..<15).map { (8, size - 15 + $0) }
  var best = (wrong: 4, value: 0)
  for copy in [one, two] {
    let seen = copy.enumerated().reduce(0) { $0 | (grid[$1.element.1][$1.element.0] ? 1 << $1.offset : 0) }
    for value in 0..<32 {
      var rest = value; for _ in 0..<10 { rest = rest << 1 ^ (rest >> 9) * 0x537 }
      let wrong = (((value << 10 | rest) ^ 0x5412) ^ seen).nonzeroBitCount
      if wrong < best.wrong { best = (wrong, value) }
    }
  }
  guard best.wrong < 4 else { return nil }
  let row = [1, 0, 3, 2][best.value >> 3], mask = qrMasks[best.value & 7]

  var fixed = [[Bool]](repeating: .init(repeating: false, count: size), count: size)
  func fix(_ xs: Range<Int>, _ ys: Range<Int>) { for y in ys { for x in xs { fixed[y][x] = true } } }
  fix(0..<9, 0..<9); fix((size - 8)..<size, 0..<9); fix(0..<9, (size - 8)..<size); fix(6..<7, 0..<size); fix(0..<size, 6..<7)
  if version >= 7 { fix((size - 11)..<(size - 8), 0..<6); fix(0..<6, (size - 11)..<(size - 8)) }
  let places = qrPlaces(version), last = places.count - 1
  for (i, x) in places.enumerated() { for (j, y) in places.enumerated() where !(i == 0 && j == 0 || i == 0 && j == last || i == last && j == 0) { fix((x - 2)..<(x + 3), (y - 2)..<(y + 3)) } }

  let total = qrModules(version) / 8
  var words = [UInt8](repeating: 0, count: total), next = 0
  for step in stride(from: size - 1, to: 0, by: -2) {
    let right = step <= 6 ? step - 1 : step
    for vertical in 0..<size { for j in 0..<2 {
      let x = right - j, y = (right + 1) & 2 == 0 ? size - 1 - vertical : vertical
      if !fixed[y][x], next < total * 8 { if grid[y][x] != mask(x, y) { words[next >> 3] |= 1 << UInt8(7 - next & 7) }; next += 1 }
    } }
  }
  let degree = qrCheckBytes[row][version - 1], blocks = qrBlockCounts[row][version - 1], short = blocks - total % blocks, length = total / blocks - degree
  var parts = [[UInt8]](repeating: [], count: blocks), at = 0
  for i in 0...length { for b in 0..<blocks where i < length || b >= short { parts[b].append(words[at]); at += 1 } }
  for _ in 0..<degree { for b in 0..<blocks { parts[b].append(words[at]); at += 1 } }
  var result: [UInt8] = []
  for part in parts { guard let good = corrected(part, degree) else { return nil }; result += good.dropLast(degree) }
  return (result, row, best.value & 7)
}

private let powers: [UInt8] = { var all: [UInt8] = [1]; while all.count < 255 { all.append(qrTimes(all.last!, 2)) }; return all }()
private let logs: [Int] = { var all = [Int](repeating: 0, count: 256); for (i, p) in powers.enumerated() { all[Int(p)] = i }; return all }()
private func product(_ a: UInt8, _ b: UInt8) -> UInt8 { a == 0 || b == 0 ? 0 : powers[(logs[Int(a)] + logs[Int(b)]) % 255] }
private func quotient(_ a: UInt8, _ b: UInt8) -> UInt8 { a == 0 ? 0 : powers[(logs[Int(a)] - logs[Int(b)] + 255) % 255] }
/// With the lowest power first
private func value(_ p: [UInt8], _ x: UInt8) -> UInt8 { p.reversed().reduce(0) { product($0, x) ^ $1 } }

/// Puts right up to half as many bytes as there are check bytes. Nil if more are wrong
private func corrected(_ block: [UInt8], _ degree: Int) -> [UInt8]? {
  func signs(_ block: [UInt8]) -> [UInt8] { (0..<degree).map { i in block.reduce(0) { product($0, powers[i]) ^ $1 } } }
  let s = signs(block)
  if s.allSatisfy({ $0 == 0 }) { return block }
  // Berlekamp and Massey: the polynomial whose roots are the wrong places
  var places: [UInt8] = [1], before: [UInt8] = [1], wrong = 0, gap = 1, last: UInt8 = 1
  for n in 0..<degree {
    var off = s[n]; for i in 1...max(1, wrong) where i < places.count && i <= n { off ^= product(places[i], s[n - i]) }
    if off == 0 { gap += 1; continue }
    let kept = places, factor = quotient(off, last)
    if places.count < before.count + gap { places += [UInt8](repeating: 0, count: before.count + gap - places.count) }
    for i in before.indices { places[i + gap] ^= product(factor, before[i]) }
    if 2 * wrong <= n { wrong = n + 1 - wrong; before = kept; last = off; gap = 1 } else { gap += 1 }
  }
  guard wrong * 2 <= degree else { return nil }
  // Forney: by how much each is off
  var sizes = [UInt8](repeating: 0, count: degree)
  for i in 0..<degree { for j in 0...i where j < places.count { sizes[i] ^= product(s[i - j], places[j]) } }
  let slope = places.enumerated().map { $0.offset % 2 == 1 ? $0.element : 0 }
  var fixed = block, count = 0
  for i in block.indices {
    let power = block.count - 1 - i, back = powers[(255 - power % 255) % 255]
    guard value(places, back) == 0 else { continue }
    let under = value(slope, back); guard under != 0 else { return nil }
    fixed[i] ^= quotient(value(sizes, back), under); count += 1
  }
  return count == wrong && signs(fixed).allSatisfy({ $0 == 0 }) ? fixed : nil
}

// MARK: From bytes to text

private func qrText(_ data: [UInt8], _ version: Int) -> (bytes: [UInt8], text: String)? {
  var at = 0
  let end = data.count * 8, column = version < 10 ? 0 : version < 27 ? 1 : 2
  func take(_ n: Int) -> Int? {
    guard at + n <= end else { return nil }
    defer { at += n }
    var value = 0
    for i in at..<(at + n) { let byte = Int(data[i >> 3]); value = value << 1 | byte >> (7 - i & 7) & 1 }
    return value
  }
  let letters = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:".utf8)
  var out: [UInt8] = [], text = "", kanji = false
  while end - at >= 4, let mode = take(4), mode != 0 {
    switch mode {
    case 1:
      guard var left = take([10, 12, 14][column]) else { return nil }
      while left > 0 { let n = min(3, left); guard let v = take([0, 4, 7, 10][n]) else { return nil }; let s = String(v); out += Array((String(repeating: "0", count: max(0, n - s.count)) + s).utf8); left -= n }
    case 2:
      guard var left = take([9, 11, 13][column]) else { return nil }
      while left > 0 {
        guard let v = take(left > 1 ? 11 : 6), v < 45 * 45 else { return nil }
        if left > 1 { out.append(letters[v / 45]); out.append(letters[v % 45]) } else { guard v < 45 else { return nil }; out.append(letters[v]) }
        left -= 2
      }
    case 4:
      guard let count = take(column == 0 ? 8 : 16) else { return nil }
      for _ in 0..<count { guard let v = take(8) else { return nil }; out.append(UInt8(v)) }
    case 7:  // which letters the bytes stand for. Only UTF-8 and Latin 1 are told apart, by looking
      guard let first = take(8) else { return nil }
      if first & 0x80 != 0 { guard take(first & 0x40 == 0 ? 8 : 16) != nil else { return nil } }
    case 8:
      guard let count = take([8, 10, 12][column]) else { return nil }
      for _ in 0..<count { guard let v = take(13) else { return nil }; let w = v / 0xC0 << 8 | v % 0xC0, j = w + (w < 0x1F00 ? 0x8140 : 0xC140); out += [UInt8(j >> 8), UInt8(j & 255)] }
      kanji = true
    case 3: guard take(16) != nil else { return nil }  // part of a series
    case 5: break
    case 9: guard take(8) != nil else { return nil }
    default: return nil
    }
  }
  guard !out.isEmpty else { return nil }
  text = (kanji ? String(data: Data(out), encoding: .shiftJIS) : nil) ?? String(bytes: out, encoding: .utf8) ?? String(bytes: out, encoding: .isoLatin1) ?? ""
  return (out, text)
}
