import CoreGraphics
import Foundation

// Finds barcodes made of bars in a picture and reads them: EAN-13 (UPC-A with a 0 in front), EAN-8, UPC-E, Code 128, Code 39 and Interleaved 2 of 5.
// It looks along many lines in twelve directions, and believes what several neighboring lines say.

/// `kinds` are the names that Vision has for them, such as "EAN13", and "QR". Nil looks for all.
public func _barcodes(in image: CIImage, _ kinds: Set<String>? = nil) -> [_QRCode] {
  func wants(_ kind: String) -> Bool { kinds?.contains(kind) ?? true }
  var all = wants("QR") ? _qrCodes(in: image) : []
  let bars = ["EAN13", "EAN8", "UPCE", "Code128", "Code39", "ITF14", "I2of5"]
  if bars.contains(where: wants), let light = Lines(image) { all += light.codes().filter { wants($0.kind) } }
  return all
}

/// The widths of Code 128's 106 characters and its end
private let code128Widths: [[Int]] = """
  212222 222122 222221 121223 121322 131222 122213 122312 132212 221213 221312 231212 112232 122132 122231 113222 123122 123221 223211 221132 221231 213212 223112 312131 311222 321122 321221 \
  312212 322112 322211 212123 212321 232121 111323 131123 131321 112313 132113 132311 211313 231113 231311 112133 112331 132131 113123 113321 133121 313121 211331 231131 213113 213311 213131 \
  311123 311321 331121 312113 312311 332111 314111 221411 431111 111224 111422 121124 121421 141122 141221 112214 112412 122114 122411 142112 142211 241211 221114 413111 241112 134111 111242 \
  121142 121241 114212 124112 124211 411212 421112 421211 212141 214121 412121 111143 111341 131141 114113 114311 411113 411311 113141 114131 311141 411131 211412 211214 211232 2331112
  """.split(separator: " ").map { $0.compactMap(\.wholeNumberValue) }

private struct Lines {
  let width: Int, height: Int, light: [Float], area: Area, scale: CGFloat
  init?(_ image: CIImage) {
    let extent = image.extent
    guard !extent.isInfinite, !extent.isEmpty else { return nil }
    let longest = max(extent.width, extent.height); scale = longest > 1600 ? 1600 / longest : 1
    let small = scale < 1 ? image.transformed(by: .init(scaleX: scale, y: scale)) : image
    area = Area(small.extent)
    let pixels = small.render(area), w = area.width, h = area.height
    guard w >= 30, h >= 1 else { return nil }
    width = w; height = h
    var all = [Float](repeating: 1, count: w * h)
    for y in 0..<h { for x in 0..<w {
      let p = pixels.data[(h - 1 - y) * w + x]
      all[y * w + x] = encoded(max(0, 0.2126 * p.x + 0.7152 * p.y + 0.0722 * p.z + (1 - p.w)))
    } }
    light = all
  }

  private struct Seen { var kind: String, text: String, line: Int, start: SIMD2<Double>, end: SIMD2<Double> }

  func codes() -> [_QRCode] {
    var found: [_QRCode] = []
    for step in [0, 6, 1, 11, 2, 10, 3, 9, 4, 8, 5, 7] {
      let a = Double(step) * .pi / 12, along = SIMD2(cos(a), sin(a)), across = SIMD2(-sin(a), cos(a)), middle = SIMD2(Double(width), Double(height)) / 2
      let half = (abs(across.x) * Double(width) + abs(across.y) * Double(height)) / 2, gap = max(2, half / 40)
      var seen: [Seen] = [], line = 0
      for offset in stride(from: -half + gap / 2, to: half, by: gap) {
        line += 1
        let base = middle + across * offset
        guard let (from, to) = inside(base, along) else { continue }
        let start = base + along * from, length = to - from
        // Edges are in the middle of dark and light, but which middle depends on whether the picture was scaled in linear light.
        for (first, edges) in self.edges(start, along, length, at: [0.5, 0.73, 0.62]) where edges.count > 25 {
          func see(_ code: Bars.Code, _ line: Int, _ p: Double, _ q: Double) {
            if seen.last.map({ $0.line == line && $0.text == code.1 }) != true { seen.append(Seen(kind: code.0, text: code.1, line: line, start: start + along * p, end: start + along * q)) }
          }
          let forth = Bars(edges, isDark: first).all
          for c in forth { see(c, line, c.2, c.3) }
          // The same from the other end
          let back = Bars(edges.reversed().map { length - $0 }, isDark: edges.count % 2 == 1 ? !first : first).all
          for c in back { see(c, -line, length - c.2, length - c.3) }
          if !forth.isEmpty || !back.isEmpty { break }
        }
      }
      for (_, all) in Dictionary(grouping: seen, by: { "\($0.kind) \($0.text) \($0.line > 0)" }).sorted(by: { $0.key < $1.key }) {
        // Codes without a check digit need more lines.
        guard all.count >= (["Code39", "I2of5"].contains(all[0].kind) ? 4 : 2), !found.contains(where: { $0.kind == all[0].kind && $0.text == all[0].text }) else { continue }
        let forth = all[0].line > 0, top = forth ? all.first! : all.last!, bottom = forth ? all.last! : all.first!, more = across * (forth ? gap / 2 : -gap / 2)
        found.append(_QRCode(bytes: [UInt8](all[0].text.utf8), text: all[0].text, topLeft: out(top.start - more), topRight: out(top.end - more), bottomLeft: out(bottom.start + more), bottomRight: out(bottom.end + more), kind: all[0].kind))
      }
    }
    return found
  }
  private func out(_ p: SIMD2<Double>) -> CGPoint { CGPoint(x: (Double(area.x) + p.x) / Double(scale), y: (Double(area.y + height) - p.y) / Double(scale)) }

  /// The part of a line that lies in the picture
  private func inside(_ p: SIMD2<Double>, _ d: SIMD2<Double>) -> (Double, Double)? {
    var a = -Double.infinity, b = Double.infinity
    for (p, d, size) in [(p.x, d.x, Double(width - 1)), (p.y, d.y, Double(height - 1))] {
      if abs(d) < 1e-9 { if p < 0 || p > size { return nil }; continue }
      let s = -p / d, t = (size - p) / d; a = max(a, min(s, t)); b = min(b, max(s, t))
    }
    return b - a > 30 ? (a, b) : nil
  }
  private func at(_ p: SIMD2<Double>) -> Float {
    let x = min(max(p.x, 0), Double(width - 1)), y = min(max(p.y, 0), Double(height - 1)), i = min(Int(x), max(width - 2, 0)), j = min(Int(y), max(height - 2, 0)), u = Float(x - Double(i)), v = Float(y - Double(j)), down = height > 1 ? width : 0
    return light.withUnsafeBufferPointer { l in
      let k = j * width + i
      return (l[k] * (1 - u) + l[k + 1] * u) * (1 - v) + (l[k + down] * (1 - u) + l[k + down + 1] * u) * v
    }
  }
  /// Where dark and light change along a line, and whether it begins dark. The limit lies between the darkest and the lightest of the neighborhood, for each of `parts`.
  private func edges(_ p: SIMD2<Double>, _ d: SIMD2<Double>, _ length: Double, at parts: [Float]) -> [(Bool, [Double])] {
    let n = Int(length) + 1, block = 24, blocks = (n + block - 1) / block
    var values = [Float](repeating: 0, count: n), low = [Float](repeating: 1, count: blocks), high = [Float](repeating: 0, count: blocks)
    for i in 0..<n { let v = at(p + d * Double(i)); values[i] = v; low[i / block] = min(low[i / block], v); high[i / block] = max(high[i / block], v) }
    let near = (0..<blocks).map { b in
      let near = max(0, b - 2)...min(blocks - 1, b + 2), l = low[near].min()!, h = high[near].max()!
      return h - l >= 0.12 ? (l, h) as (Float, Float)? : nil
    }
    // Light falls unevenly, so near ones count. But in a soft picture narrow bars are never as dark as wide ones, which may be further away.
    // So the whole line comes next, without the few darkest and lightest: the border of a blurred picture is one of those.
    let sorted = values.sorted(), l = sorted[n / 50], h = sorted[n - 1 - n / 50]
    if h - l < 0.12, near.allSatisfy({ $0 == nil }) { return [] }
    let all = [near] + (h - l >= 0.12 ? [[(Float, Float)?](repeating: (l, h), count: blocks)] : [])
    return all.flatMap { ranges in parts.map { part in
      let limits = ranges.map { r in r.map { $0.0 + ($0.1 - $0.0) * part } ?? -1 }
      var all: [Double] = [], last = values[0] - limits[0]
      let first = last < 0
      for i in 1..<n {
        let v = values[i] - limits[i / block]
        if (v < 0) != (last < 0) { all.append(Double(i) - 1 + Double(last / (last - v))) }
        last = v
      }
      return (first, all)
    } }
  }
}

private let eanWidths: [[Double]] = [[3, 2, 1, 1], [2, 2, 2, 1], [2, 1, 2, 2], [1, 4, 1, 1], [1, 1, 3, 2], [1, 2, 3, 1], [1, 1, 1, 4], [1, 3, 1, 2], [1, 2, 1, 3], [3, 1, 1, 2]]
/// Which of the left six digits are written the other way round, for the first digit of an EAN-13. UPC-E says its check digit like that.
private let eanFirst = [0b000000, 0b001011, 0b001101, 0b001110, 0b010011, 0b011001, 0b011100, 0b010101, 0b010110, 0b011010], upcCheck = [0b111000, 0b110100, 0b110010, 0b110001, 0b101100, 0b100110, 0b100011, 0b101010, 0b101001, 0b100101]
private let code39: [Int: Character] = {
  let bits = [0x034, 0x121, 0x061, 0x160, 0x031, 0x130, 0x070, 0x025, 0x124, 0x064, 0x109, 0x049, 0x148, 0x019, 0x118, 0x058, 0x00D, 0x10C, 0x04C, 0x01C, 0x103, 0x043, 0x142, 0x013, 0x112, 0x052, 0x007, 0x106, 0x046, 0x016,
              0x181, 0x0C1, 0x1C0, 0x091, 0x190, 0x0D0, 0x085, 0x184, 0x0C4, 0x0A8, 0x0A2, 0x08A, 0x02A, 0x094]
  return Dictionary(uniqueKeysWithValues: zip(bits, "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ-. $/+%*"))
}()
private let twoOfFive = [0b00110: 0, 0b10001: 1, 0b01001: 2, 0b11000: 3, 0b00101: 4, 0b10100: 5, 0b01100: 6, 0b00011: 7, 0b10010: 8, 0b01010: 9]

/// The bars and gaps along one line
private struct Bars {
  let edges: [Double], widths: [Double], first: Int
  /// The width `i` lies between the edges `i` and `i + 1`. `first` is the first dark one.
  init(_ e: [Double], isDark: Bool) { edges = e; widths = zip(e, e.dropFirst()).map { $1 - $0 }; first = isDark ? 1 : 0 }

  typealias Code = (String, String, Double, Double)
  var all: [Code] {
    var found: [Code] = [], i = first
    while i + 20 < widths.count {
      if let (kind, text, count) = ean(i) ?? code128(i) ?? code39(i) ?? twoOfFive(i) { found.append((kind, text, edges[i], edges[i + count])); i += count + 1 } else { i += 2 }
    }
    return found
  }
  /// Enough white before `i`, and after `i` + `count`
  private func isAlone(_ i: Int, _ count: Int, _ white: Double) -> Bool { (i == 0 || widths[i - 1] >= white) && (i + count >= widths.count || widths[i + count] >= white) }
  private func same(_ r: Range<Int>, _ unit: Double) -> Bool { widths[r].allSatisfy { abs($0 - unit) < unit * 0.6 } }

  private func ean(_ i: Int) -> (String, String, Int)? {
    let unit = (widths[i] + widths[i + 1] + widths[i + 2]) / 3
    guard same(i..<i + 3, unit), i == 0 || widths[i - 1] >= unit * 5 else { return nil }
    func digit(_ k: Int) -> (Int, Bool)? {
      let w = widths[k..<k + 4].map { $0 }, sum = w.reduce(0, +)
      guard abs(sum / 7 - unit) < unit * 0.35 else { return nil }
      var best = (1.6, 0, false), next = 9.0
      for (n, p) in eanWidths.enumerated() { for back in [false, true] {
        var e = 0.0
        for j in 0..<4 { e += abs(w[j] * 7 / sum - p[back ? 3 - j : j]) }
        if e < best.0 { next = best.0; best = (e, n, back) } else { next = min(next, e) }
      } }
      return best.0 < 1.6 && next - best.0 > 0.15 ? (best.1, best.2) : nil
    }
    func half(_ k: Int, _ n: Int) -> ([Int], Int)? {
      var digits: [Int] = [], turned = 0
      for j in 0..<n { guard let (d, back) = digit(k + j * 4) else { return nil }; digits.append(d); turned = turned * 2 + (back ? 1 : 0) }
      return (digits, turned)
    }
    func isRight(_ d: [Int]) -> Bool { d.reversed().enumerated().reduce(0) { $0 + $1.element * ($1.offset % 2 == 1 ? 3 : 1) } % 10 == 0 }
    if i + 59 <= widths.count, isAlone(i, 59, unit * 4), same(i + 27..<i + 32, unit), let (a, turned) = half(i + 3, 6), let one = eanFirst.firstIndex(of: turned), case let (b, 0)? = half(i + 32, 6), isRight([one] + a + b) {
      return ("EAN13", ([one] + a + b).map(String.init).joined(), 59)
    }
    if i + 43 <= widths.count, isAlone(i, 43, unit * 4), same(i + 19..<i + 24, unit), case let (a, 0)? = half(i + 3, 4), case let (b, 0)? = half(i + 24, 4), isRight(a + b) { return ("EAN8", (a + b).map(String.init).joined(), 43) }
    if i + 33 <= widths.count, isAlone(i, 33, unit * 4), same(i + 27..<i + 33, unit), let (a, turned) = half(i + 3, 6) {
      // The twelve digits that it is short for
      let long = switch a[5] { case 0, 1, 2: [a[0], a[1], a[5], 0, 0, 0, 0, a[2], a[3], a[4]]; case 3: [a[0], a[1], a[2], 0, 0, 0, 0, 0, a[3], a[4]]; case 4: [a[0], a[1], a[2], a[3], 0, 0, 0, 0, 0, a[4]]; default: [a[0], a[1], a[2], a[3], a[4], 0, 0, 0, 0, a[5]] }
      for system in 0...1 {
        if let check = upcCheck.firstIndex(of: system == 0 ? turned : ~turned & 63), isRight([system] + long + [check]) { return ("UPCE", ([system] + a + [check]).map(String.init).joined(), 33) }
      }
    }
    return nil
  }

  private func code128(_ i: Int) -> (String, String, Int)? {
    func value(_ k: Int) -> Int? {
      let w = widths[k..<k + 6], sum = w.reduce(0, +)
      var best = (2.2, -1)
      for (n, p) in code128Widths[0..<106].enumerated() {
        var e = 0.0
        for j in 0..<6 { e += abs(w[k + j] * 11 / sum - Double(p[j])) }
        if e < best.0 { best = (e, n) }
      }
      return best.1 >= 0 ? best.1 : nil
    }
    guard i + 19 <= widths.count, let start = value(i), start >= 103 else { return nil }
    let size = widths[i..<i + 6].reduce(0, +), unit = size / 11
    guard i == 0 || widths[i - 1] >= unit * 5 else { return nil }
    var values = [start], k = i + 6
    while true {
      guard k + 7 <= widths.count else { return nil }
      let w = widths[k..<k + 7], sum = w.reduce(0, +)
      if zip(w, code128Widths[106]).allSatisfy({ abs($0 * 13 / sum - Double($1)) < 0.7 }), abs(sum / 13 - unit) < unit * 0.3, k + 7 >= widths.count || widths[k + 7] >= unit * 5 { break }
      guard let v = value(k), v < 103, abs(widths[k..<k + 6].reduce(0, +) - size) < size * 0.3 else { return nil }
      values.append(v); k += 6
    }
    guard values.count > 2, let check = values.popLast(), values.enumerated().reduce(0, { $0 + $1.element * max(1, $1.offset) }) % 103 == check else { return nil }
    var set = start - 103, text = "", shifted = false
    for (n, v) in values.dropFirst().enumerated() {
      let now = shifted ? 1 - set : set; shifted = false
      if v == 102 { if n > 0 { text.append("\u{1d}") }; continue }
      if now == 2 { if v < 100 { text += v < 10 ? "0\(v)" : "\(v)" } else { set = 101 - v }; continue }
      switch v {
      case 0..<64: text.unicodeScalars.append(Unicode.Scalar(UInt8(v + 32)))
      case 64..<96: text.unicodeScalars.append(Unicode.Scalar(UInt8(now == 0 ? v - 64 : v + 32)))
      case 98: shifted = true
      case 99: set = 2
      case 100 where now == 0: set = 1
      case 101 where now == 1: set = 0
      default: break
      }
    }
    return ("Code128", text, k + 7 - i)
  }

  /// Which of `n` widths are wide, if they come in two clearly different sizes
  private func wide(_ all: [Double], _ count: Int) -> Int? {
    let sorted = all.sorted(by: >), limit = (sorted[count - 1] + sorted[count]) / 2
    guard sorted[count - 1] > sorted[count] * 1.4, sorted[0] < sorted[count - 1] * 2, sorted[count] < sorted.last! * 2.5 else { return nil }
    return all.reduce(0) { $0 * 2 + ($1 > limit ? 1 : 0) }
  }
  private func code39(_ i: Int) -> (String, String, Int)? {
    var text = "", k = i, size = 0.0
    while k + 9 <= widths.count {
      let part = Array(widths[k..<k + 9]), sum = part.reduce(0, +)
      if k == i { size = sum; guard i == 0 || widths[i - 1] >= sum / 4 else { return nil } }
      guard abs(sum - size) < size * 0.25, let bits = wide(part, 3), let c = Barcode39.table[bits] else { return nil }
      if k == i { guard c == "*" else { return nil } } else if c == "*" {
        return !text.isEmpty && (k + 9 >= widths.count || widths[k + 9] >= size / 4) ? ("Code39", text, k + 9 - i) : nil
      } else { text.append(c) }
      guard k + 9 < widths.count, widths[k + 9] < size / 3 else { return nil }
      k += 10
    }
    return nil
  }
  private func twoOfFive(_ i: Int) -> (String, String, Int)? {
    let unit = widths[i..<i + 4].reduce(0, +) / 4
    guard same(i..<i + 4, unit), i == 0 || widths[i - 1] >= unit * 5 else { return nil }
    var digits: [Int] = [], k = i + 4
    while k + 10 <= widths.count, let a = wide(stride(from: k, to: k + 10, by: 2).map { widths[$0] }, 2), let b = wide(stride(from: k + 1, to: k + 10, by: 2).map { widths[$0] }, 2), let x = Barcode39.two[a], let y = Barcode39.two[b] { digits += [x, y]; k += 10 }
    guard digits.count >= 6, k + 3 <= widths.count, widths[k] > unit * 1.5, widths[k + 1] < unit * 1.5, widths[k + 2] < unit * 1.5, k + 3 >= widths.count || widths[k + 3] >= unit * 5 else { return nil }
    let isRight = digits.count == 14 && digits.reversed().enumerated().reduce(0) { $0 + $1.element * ($1.offset % 2 == 1 ? 3 : 1) } % 10 == 0
    return (isRight ? "ITF14" : "I2of5", digits.map(String.init).joined(), k + 3 - i)
  }
}
private enum Barcode39 { static let table = code39, two = twoOfFive }
