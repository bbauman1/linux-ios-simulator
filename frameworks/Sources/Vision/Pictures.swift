import CoreGraphics
import CoreImage
@_exported import Foundation

// Finds things in pictures by plain geometry: outlines, four-cornered shapes, lines of text, the horizon, what stands out, and how one
// picture moved against another. No trained model is involved, so faces, bodies, animals and the words themselves are not recognized.

typealias _Spot = SIMD2<Float>

/// One value per pixel. The first row is the top one.
struct _Plane {
  let width: Int, height: Int
  var v: [Float]
  init(_ width: Int, _ height: Int, _ v: [Float]? = nil) { self.width = width; self.height = height; self.v = v ?? [Float](repeating: 0, count: width * height) }
  subscript(_ x: Int, _ y: Int) -> Float {
    get { v[min(max(y, 0), height - 1) * width + min(max(x, 0), width - 1)] }
    set { v[y * width + x] = newValue }
  }
  /// The value between pixels; the middle of the first pixel is at 0.
  func at(_ x: Float, _ y: Float) -> Float {
    let x0 = x.rounded(.down), y0 = y.rounded(.down), fx = x - x0, fy = y - y0, i = Int(max(-9, min(x0, 1e6))), j = Int(max(-9, min(y0, 1e6)))
    return (self[i, j] * (1 - fx) + self[i + 1, j] * fx) * (1 - fy) + (self[i, j + 1] * (1 - fx) + self[i + 1, j + 1] * fx) * fy
  }
  var flipped: _Plane { _Plane(width, height, v.map { 1 - $0 }) }
  /// The mean of a square around every pixel
  func blurred(_ r: Int) -> _Plane {
    guard r > 0 else { return self }
    func pass(_ from: [Float], _ w: Int, _ h: Int) -> [Float] {  // along rows, and turned over, so that the second call does the columns
      var out = [Float](repeating: 0, count: from.count); let part = 1 / Float(2 * r + 1)
      for y in 0..<h {
        let row = y * w; var sum: Float = 0
        for x in -r...r { sum += from[row + min(max(x, 0), w - 1)] }
        for x in 0..<w { out[x * h + y] = sum * part; sum += from[row + min(x + r + 1, w - 1)] - from[row + max(x - r, 0)] }
      }
      return out
    }
    return _Plane(width, height, pass(pass(v, width, height), height, width))
  }
  var halved: _Plane {
    var out = _Plane(max(1, width / 2), max(1, height / 2))
    for y in 0..<out.height { for x in 0..<out.width { out[x, y] = (self[2 * x, 2 * y] + self[2 * x + 1, 2 * y] + self[2 * x, 2 * y + 1] + self[2 * x + 1, 2 * y + 1]) / 4 } }
    return out
  }
  /// The value that best splits the pixels into dark and light (Otsu's method)
  var split: Float {
    var count = [Float](repeating: 0, count: 256); for p in v { count[Int(max(0, min(255, p * 255)))] += 1 }
    let total = Float(v.count), sum = (0..<256).reduce(Float(0)) { $0 + Float($1) * count[$1] }
    var below: Float = 0, sumBelow: Float = 0, best: Float = -1, first = 127, last = 127
    for t in 0..<256 {
      below += count[t]; sumBelow += Float(t) * count[t]
      guard below > 0, below < total else { continue }
      let d = sumBelow / below - (sum - sumBelow) / (total - below), score = below * (total - below) * d * d
      if score > best * 1.000001 { best = score; first = t; last = t } else if score > best * 0.999999 { last = t }
    }
    return (Float(first + last) / 2 + 0.5) / 255
  }
}
struct _Colors {
  var red: _Plane, green: _Plane, blue: _Plane
  var width: Int { red.width }; var height: Int { red.height }
  var gray: _Plane { _Plane(width, height, (0..<red.v.count).map { 0.299 * red.v[$0] + 0.587 * green.v[$0] + 0.114 * blue.v[$0] }) }
  subscript(_ i: Int) -> SIMD3<Float> { SIMD3(red.v[i], green.v[i], blue.v[i]) }
}

/// The picture that a request looks at, or the part of it that its region of interest names
final class _Picture: @unchecked Sendable {
  let image: CIImage, width: Int, height: Int
  private var whole: (data: [UInt8], width: Int, height: Int)?
  private let lock = NSLock()
  init?(_ image: CIImage?) {
    guard let image, !image.extent.isInfinite, image.extent.width >= 1, image.extent.height >= 1 else { return nil }
    self.image = image; width = Int(image.extent.width.rounded()); height = Int(image.extent.height.rounded())
  }
  private var bytes: (data: [UInt8], width: Int, height: Int) {
    lock.withLock {
      if let whole { return whole }
      var data = [UInt8](repeating: 255, count: width * height * 4)
      data.withUnsafeMutableBytes { b in
        guard let c = CGContext(data: b.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
          !image._drawWritten(in: c), let picture = CIContext().createCGImage(image, from: image.extent) else { return }
        c.draw(picture, in: CGRect(x: 0, y: 0, width: width, height: height))  // over white, so what is see-through counts as white
      }
      whole = (data, width, height); return whole!
    }
  }
  /// The size in pixels of a region
  func size(_ region: CGRect) -> CGSize { CGSize(width: CGFloat(width) * region.width, height: CGFloat(height) * region.height) }
  /// The region made smaller, so that its longer side has at most this many pixels. Every pixel is the mean of those it stands for.
  func colors(_ region: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1), longest: Int, exactly: (Int, Int)? = nil) -> _Colors {
    let b = bytes, x0 = max(0, min(b.width - 1, Int((region.minX * CGFloat(b.width)).rounded()))), y0 = max(0, min(b.height - 1, Int(((1 - region.maxY) * CGFloat(b.height)).rounded())))
    let w = max(1, min(b.width - x0, Int((region.width * CGFloat(b.width)).rounded()))), h = max(1, min(b.height - y0, Int((region.height * CGFloat(b.height)).rounded())))
    let scale = min(1, Double(longest) / Double(max(w, h))), ow = exactly?.0 ?? max(1, Int((Double(w) * scale).rounded())), oh = exactly?.1 ?? max(1, Int((Double(h) * scale).rounded()))
    var out = _Colors(red: _Plane(ow, oh), green: _Plane(ow, oh), blue: _Plane(ow, oh))
    b.data.withUnsafeBufferPointer { p in
      for y in 0..<oh {
        let top = y * h / oh, bottom = max(top + 1, (y + 1) * h / oh)
        for x in 0..<ow {
          let left = x * w / ow, right = max(left + 1, (x + 1) * w / ow); var r = 0, g = 0, bl = 0
          for yy in top..<bottom { var i = ((y0 + yy) * b.width + x0 + left) * 4; for _ in left..<right { r += Int(p[i]); g += Int(p[i + 1]); bl += Int(p[i + 2]); i += 4 } }
          let part = 1 / (Float((bottom - top) * (right - left)) * 255), o = y * ow + x
          out.red.v[o] = Float(r) * part; out.green.v[o] = Float(g) * part; out.blue.v[o] = Float(bl) * part
        }
      }
    }
    return out
  }
  func gray(_ region: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1), longest: Int) -> _Plane { colors(region, longest: longest).gray }
}

// MARK: Outlines

/// The closed lines between what is lighter than `level` and what is darker, with the light side to the left when seen on the picture.
/// So a line around something light has a positive area with y upwards, and one around a hole in it a negative one.
func _loops(_ p: _Plane, level: Float) -> [[_Spot]] {
  // One pixel of dark around the picture closes every line
  let w = p.width + 2, h = p.height + 2
  var v = [Float](repeating: min(0, level - 1), count: w * h)
  for y in 0..<p.height { for x in 0..<p.width { v[(y + 1) * w + x + 1] = p.v[y * p.width + x] } }
  var next = [Int32](repeating: -1, count: 2 * w * h), starts: [Int32] = []
  for y in 0..<(h - 1) {
    for x in 0..<(w - 1) {
      let i = y * w + x, kind = (v[i] > level ? 1 : 0) | (v[i + 1] > level ? 2 : 0) | (v[i + w + 1] > level ? 4 : 0) | (v[i + w] > level ? 8 : 0)
      if kind == 0 || kind == 15 { continue }
      let t = 2 * i, l = 2 * i + 1, b = 2 * (i + w), r = 2 * (i + 1) + 1
      func join(_ from: Int, _ to: Int) { next[from] = Int32(to); starts.append(Int32(from)) }
      switch kind {
      case 1: join(l, t); case 2: join(t, r); case 4: join(r, b); case 8: join(b, l)
      case 3: join(l, r); case 6: join(t, b); case 12: join(r, l); case 9: join(b, t)
      case 7: join(l, b); case 11: join(b, r); case 13: join(r, t); case 14: join(t, l)
      case 5: join(l, t); join(r, b)
      default: join(t, r); join(b, l)
      }
    }
  }
  var out: [[_Spot]] = []
  for start in starts where next[Int(start)] >= 0 {
    var loop: [_Spot] = [], at = Int(start)
    while next[at] >= 0 {
      let i = at / 2, x = i % w, y = i / w, other = at % 2 == 0 ? i + 1 : i + w, a = v[i], b = v[other], part = max(0, min(1, (level - a) / (b - a)))
      // Outside the picture there is nothing: lines stay on its edge
      let spot = at % 2 == 0 ? _Spot(Float(x) + part - 0.5, Float(y) - 0.5) : _Spot(Float(x) - 0.5, Float(y) + part - 0.5)
      loop.append(_Spot(max(0, min(Float(p.width), spot.x)), max(0, min(Float(p.height), spot.y))))
      let to = Int(next[at]); next[at] = -1; at = to
    }
    if loop.count >= 4 { out.append(loop) }
  }
  return out
}
/// Positive if the points go counterclockwise on the picture (y downwards)
func _area(_ p: [_Spot]) -> Float {
  var sum: Float = 0; guard var last = p.last else { return 0 }
  for q in p { sum += q.x * last.y - last.x * q.y; last = q }
  return sum / 2
}
func _length(_ v: _Spot) -> Float { (v.x * v.x + v.y * v.y).squareRoot() }
func _distance(_ p: _Spot, _ a: _Spot, _ b: _Spot) -> Float {
  let d = b - a, l = d.x * d.x + d.y * d.y; guard l > 0 else { return _length(p - a) }
  let t = max(0, min(1, ((p.x - a.x) * d.x + (p.y - a.y) * d.y) / l)); return _length(p - a - d * t)
}
func _contains(_ loop: [_Spot], _ p: _Spot) -> Bool {
  var inside = false; guard var a = loop.last else { return false }
  for b in loop { if (a.y > p.y) != (b.y > p.y), p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x { inside.toggle() }; a = b }
  return inside
}
/// Leaves out points as long as no point is farther than `epsilon` from the new line (Douglas and Peucker's method, for a closed line)
func _simplified(_ p: [_Spot], _ epsilon: Float) -> [_Spot] {
  guard p.count > 3 else { return p }
  let a = p.indices.max { _length(p[$0] - p[0]) < _length(p[$1] - p[0]) }!, b = p.indices.max { _length(p[$0] - p[a]) < _length(p[$1] - p[a]) }!
  let (lo, hi) = (min(a, b), max(a, b)); if lo == hi { return [p[0]] }
  var keep = [Bool](repeating: false, count: p.count * 2); let twice = p + p; keep[lo] = true; keep[hi] = true
  var open = [(lo, hi), (hi, lo + p.count)]
  while let (from, to) = open.popLast() {
    var far: Float = epsilon, at = -1
    for i in (from + 1)..<max(from + 1, to) { let d = _distance(twice[i], twice[from], twice[to]); if d > far { far = d; at = i } }
    if at >= 0 { keep[at] = true; open.append((from, at)); open.append((at, to)) }
  }
  return p.indices.filter { keep[$0] || keep[$0 + p.count] }.map { p[$0] }
}
func _hull(_ points: [_Spot]) -> [_Spot] {
  let p = points.sorted { ($0.x, $0.y) < ($1.x, $1.y) }; guard p.count > 2 else { return p }
  func half(_ p: [_Spot]) -> [_Spot] {
    var out: [_Spot] = []
    for q in p { while out.count > 1, case let (a, b) = (out[out.count - 2], out[out.count - 1]), (b.x - a.x) * (q.y - a.y) - (b.y - a.y) * (q.x - a.x) <= 0 { out.removeLast() }; out.append(q) }
    out.removeLast(); return out
  }
  return half(p) + half(p.reversed())
}
/// The smallest circle around the points
func _circle(_ points: [_Spot]) -> (center: _Spot, radius: Float) {
  let p = _hull(points); guard var c = p.first else { return (.zero, 0) }
  var r: Float = 0
  func holds(_ q: _Spot) -> Bool { _length(q - c) <= r * 1.00001 + 1e-7 }
  func two(_ a: _Spot, _ b: _Spot) { c = (a + b) / 2; r = _length(a - b) / 2 }
  for i in p.indices where !holds(p[i]) {
    c = p[i]; r = 0
    for j in 0..<i where !holds(p[j]) {
      two(p[i], p[j])
      for k in 0..<j where !holds(p[k]) {
        let a = p[j] - p[i], b = p[k] - p[i], d = 2 * (a.x * b.y - a.y * b.x); if abs(d) < 1e-12 { continue }
        let aa = a.x * a.x + a.y * a.y, bb = b.x * b.x + b.y * b.y, o = _Spot(b.y * aa - a.y * bb, a.x * bb - b.x * aa) / d
        c = p[i] + o; r = _length(o)
      }
    }
  }
  return (c, r)
}

// MARK: Shapes with four corners

struct _Quad {
  /// Upper left, upper right, lower right, lower left; from 0 to 1 with y downwards
  var corners: [_Spot], confidence: Float
  var box: (_Spot, _Spot) { (corners.reduce(corners[0]) { pointwiseMin($0, $1) }, corners.reduce(corners[0]) { pointwiseMax($0, $1) }) }
}
/// Four-cornered shapes with straight sides, the surest first. Sizes and angles are those on the picture itself.
func _quads(_ colors: _Colors, aspect: ClosedRange<Float>, minimumSize: Float, tolerance: Float, confidence least: Float) -> [_Quad] {
  let w = Float(colors.width), h = Float(colors.height), short = min(w, h); var found: [_Quad] = []
  func look(_ loop: [_Spot]) {
    let around = abs(_area(loop)); guard around >= minimumSize * minimumSize * short * short * 0.5, around > 30, around < w * h * 0.98 else { return }
    let hull = _hull(loop), size = _length(_Spot(w, h)); var epsilon = around.squareRoot() * 0.02, shape = _simplified(hull, epsilon)
    while shape.count > 4, epsilon < around.squareRoot() * 0.2 { epsilon *= 1.2; shape = _simplified(hull, epsilon) }
    guard shape.count == 4 else { return }
    // Straight lines through the middle of each side meet in the true corners, also where those are rounded
    var lines: [(at: _Spot, along: _Spot)] = []
    for i in 0..<4 {
      let a = shape[i], b = shape[(i + 1) % 4], d = b - a, l = d.x * d.x + d.y * d.y
      let near = loop.filter { p in let t = ((p.x - a.x) * d.x + (p.y - a.y) * d.y) / l; return t > 0.18 && t < 0.82 && _distance(p, a, b) < max(2, epsilon * 1.5) }
      guard near.count >= 3 else { return }
      let mean = near.reduce(_Spot.zero, +) / Float(near.count); var xx: Float = 0, xy: Float = 0, yy: Float = 0
      for p in near { let q = p - mean; xx += q.x * q.x; xy += q.x * q.y; yy += q.y * q.y }
      let angle = 0.5 * atan2f(2 * xy, xx - yy); lines.append((mean, _Spot(cosf(angle), sinf(angle))))
    }
    var corners: [_Spot] = []
    for i in 0..<4 {
      let (p, d) = lines[(i + 3) % 4], (q, e) = lines[i], cross = d.x * e.y - d.y * e.x; guard abs(cross) > 0.05 else { return }
      let t = ((q.x - p.x) * e.y - (q.y - p.y) * e.x) / cross, at = p + d * t
      guard _length(at - shape[i]) < around.squareRoot() * 0.35 else { return }
      corners.append(at)
    }
    // Straight sides: how far the line is from the shape, not counting the corners
    var off: Float = 0, n: Float = 0
    for p in loop { off += (0..<4).map { _distance(p, corners[$0], corners[($0 + 1) % 4]) }.min()!; n += 1 }
    let sides = (0..<4).map { _length(corners[($0 + 1) % 4] - corners[$0]) }, whole = abs(_area(corners)); guard whole > 0, sides.min()! > 2 else { return }
    let straight = max(0, 1 - max(0, off / n - 0.35) / around.squareRoot() * 25), full = min(1, around / whole), sure = straight * (full > 0.97 ? 1 : full)
    guard sure >= max(0.55, least) else { return }
    for i in 0..<4 {
      let a = corners[(i + 3) % 4] - corners[i], b = corners[(i + 1) % 4] - corners[i], angle = acosf(max(-1, min(1, (a.x * b.x + a.y * b.y) / (_length(a) * _length(b))))) * 180 / .pi
      guard abs(angle - 90) <= tolerance else { return }
    }
    let one = (sides[0] + sides[2]) / 2, two = (sides[1] + sides[3]) / 2, ratio = min(one, two) / max(one, two)
    guard aspect.contains(ratio) || abs(ratio - aspect.lowerBound) < 0.005 || abs(ratio - aspect.upperBound) < 0.005, min(one, two) >= minimumSize * short * 0.98 else { return }
    // Not the edge of the picture itself
    guard corners.filter({ $0.x < 1.5 || $0.y < 1.5 || $0.x > w - 1.5 || $0.y > h - 1.5 }).count < 3, corners.allSatisfy({ $0.x > -2 && $0.y > -2 && $0.x < w + 2 && $0.y < h + 2 }) else { return }
    if _area(corners) > 0 { corners.reverse() }  // clockwise on the picture
    let first = corners.indices.min { corners[$0].x + corners[$0].y < corners[$1].x + corners[$1].y }!
    found.append(_Quad(corners: (0..<4).map { let c = corners[(first + $0) % 4]; return _Spot(max(0, min(1, c.x / w)), max(0, min(1, c.y / h))) }, confidence: sure))
    _ = size
  }
  let gray = colors.gray, planes = [gray, colors.red, colors.blue]
  for (i, plane) in planes.enumerated() {
    if i > 0, zip(plane.v, gray.v).allSatisfy({ abs($0 - $1) < 0.02 }) { continue }
    let split = plane.split
    for level in Set([split, 0.15, 0.3, 0.45, 0.6, 0.75, 0.9].filter { $0 == split || abs($0 - split) > 0.04 }) {
      for loop in _loops(plane, level: level) { look(loop) }
      for loop in _loops(plane.flipped, level: 1 - level) where _area(loop) > 0 { look(loop) }
    }
  }
  var out: [_Quad] = []
  for q in found.sorted(by: { ($0.confidence, abs(_area($0.corners))) > ($1.confidence, abs(_area($1.corners))) }) where !out.contains(where: { _overlap($0.box, q.box) > 0.8 }) { out.append(q) }
  return out
}
func _overlap(_ a: (_Spot, _Spot), _ b: (_Spot, _Spot)) -> Float {
  func area(_ r: (_Spot, _Spot)) -> Float { max(0, r.1.x - r.0.x) * max(0, r.1.y - r.0.y) }
  let both = area((pointwiseMax(a.0, b.0), pointwiseMin(a.1, b.1))), all = area(a) + area(b) - both; return all > 0 ? both / all : 0
}

// MARK: Pieces of a picture

struct _Piece { var x0: Int, y0: Int, x1: Int, y1: Int, count: Int, label: Int32; var width: Int { x1 - x0 + 1 }; var height: Int { y1 - y0 + 1 } }
/// Neighboring pixels that are all set, also diagonally, make one piece. Labels start at 1.
func _pieces(_ on: [Bool], _ w: Int, _ h: Int) -> (pieces: [_Piece], labels: [Int32]) {
  var labels = [Int32](repeating: 0, count: w * h), pieces: [_Piece] = [], open: [Int] = []
  for start in 0..<(w * h) where on[start] && labels[start] == 0 {
    let label = Int32(pieces.count + 1); var piece = _Piece(x0: w, y0: h, x1: 0, y1: 0, count: 0, label: label)
    labels[start] = label; open.append(start)
    while let i = open.popLast() {
      let x = i % w, y = i / w; piece.x0 = min(piece.x0, x); piece.x1 = max(piece.x1, x); piece.y0 = min(piece.y0, y); piece.y1 = max(piece.y1, y); piece.count += 1
      for yy in max(0, y - 1)...min(h - 1, y + 1) { for xx in max(0, x - 1)...min(w - 1, x + 1) { let j = yy * w + xx; if on[j], labels[j] == 0 { labels[j] = label; open.append(j) } } }
    }
    pieces.append(piece)
  }
  return (pieces, labels)
}
/// Lines of text, from top to bottom, each with its characters from left to right. In pixels of the plane.
func _textLines(_ p: _Plane) -> [(line: _Piece, characters: [_Piece])] {
  let mean = p.blurred(max(4, max(p.width, p.height) / 50)); var lines: [(line: _Piece, characters: [_Piece])] = []
  func join(_ a: _Piece, _ b: _Piece) -> _Piece { _Piece(x0: min(a.x0, b.x0), y0: min(a.y0, b.y0), x1: max(a.x1, b.x1), y1: max(a.y1, b.y1), count: a.count + b.count, label: a.label) }
  for dark in [true, false] {
    let on = p.v.indices.map { dark ? mean.v[$0] - p.v[$0] > 0.08 : p.v[$0] - mean.v[$0] > 0.08 }, all = _pieces(on, p.width, p.height).pieces
    let small = all.filter { $0.count >= 3 }
    var letters = small.filter { $0.height >= 4 && $0.height <= p.height / 3 && $0.width <= $0.height * 9 && Double($0.count) < Double($0.width * $0.height) * 0.97 || ($0.height >= 5 && $0.height > $0.width * 2) }
    letters.sort { $0.x0 < $1.x0 }
    var group = Array(letters.indices); func top(_ i: Int) -> Int { var i = i; while group[i] != i { group[i] = group[group[i]]; i = group[i] }; return i }
    for i in letters.indices {
      let a = letters[i]
      for j in (i + 1)..<max(i + 1, letters.count) {
        let b = letters[j], high = max(a.height, b.height), low = min(a.height, b.height); if b.x0 - a.x1 > a.height * 4 { break }
        if b.x0 - a.x1 <= Int(Double(high) * 1.1) + 1, min(a.y1, b.y1) - max(a.y0, b.y0) + 1 > low / 2, high * 10 <= low * 28 { group[top(j)] = top(i) }
      }
    }
    for (_, members) in Dictionary(grouping: letters.indices, by: { top($0) }) where members.count >= 2 {
      var line = letters[members[0]], characters = members.map { letters[$0] }; for m in members { line = join(line, letters[m]) }
      guard line.width > line.height else { continue }
      // Dots and accents belong to the character that they are above or below
      let within = small.filter { s in s.y0 >= line.y0 - line.height / 3 && s.y1 <= line.y1 + line.height / 4 && s.x0 >= line.x0 && s.x1 <= line.x1 && s.height < line.height && !characters.contains { $0.label == s.label } }
      for s in within { if let i = characters.firstIndex(where: { min($0.x1, s.x1) - max($0.x0, s.x0) >= min($0.width, s.width) / 2 }) { characters[i] = join(characters[i], s); line = join(line, s) } }
      characters.sort { $0.x0 < $1.x0 }
      lines.append((line, characters.reduce(into: []) { out, c in if let last = out.last, c.x1 <= last.x1 { out[out.count - 1] = join(last, c) } else { out.append(c) } }))
    }
  }
  // The insides of letters look like letters of the opposite color
  var out: [(line: _Piece, characters: [_Piece])] = []
  for l in lines.sorted(by: { $0.line.width * $0.line.height > $1.line.width * $1.line.height }) {
    let a = l.line; if !out.contains(where: { o in let b = o.line; return max(0, min(a.x1, b.x1) - max(a.x0, b.x0)) * max(0, min(a.y1, b.y1) - max(a.y0, b.y0)) * 2 > a.width * a.height }) { out.append(l) }
  }
  return out.sorted { ($0.line.y0, $0.line.x0) < ($1.line.y0, $1.line.x0) }
}

// MARK: What stands out

/// How much each pixel differs from the picture as a whole, from 0 to 1
func _standingOut(_ c: _Colors, towardsMiddle: Bool) -> _Plane {
  let r = max(1, min(c.width, c.height) / 24), n = Float(c.red.v.count); var out = _Plane(c.width, c.height)
  for (p, weight) in [(c.gray, Float(1)), (_Plane(c.width, c.height, zip(c.red.v, c.green.v).map { $0 - $1 }), 1.4), (_Plane(c.width, c.height, zip(zip(c.red.v, c.green.v), c.blue.v).map { ($0.0 + $0.1) / 2 - $1 }), 1)] {
    let mean = p.v.reduce(0, +) / n, soft = p.blurred(r); for i in out.v.indices { let d = (soft.v[i] - mean) * weight; out.v[i] += d * d }
  }
  for i in out.v.indices {
    out.v[i] = out.v[i].squareRoot()
    if towardsMiddle { let x = (Float(i % c.width) + 0.5) / Float(c.width) - 0.5, y = (Float(i / c.width) + 0.5) / Float(c.height) - 0.5; out.v[i] *= expf(-(x * x + y * y) * 3) }
  }
  let low = out.v.min()!, high = out.v.max()!; guard high - low > 0.02 else { return _Plane(c.width, c.height) }
  return _Plane(c.width, c.height, out.v.map { ($0 - low) / (high - low) })
}
/// Things in front of a background that is even or changes slowly: 0 for the background, 1 and up for each thing, the largest first
func _subjects(_ c: _Colors) -> (labels: [UInt8], count: Int) {
  let w = c.width, h = c.height, n = w * h; guard w > 4, h > 4 else { return ([UInt8](repeating: 0, count: n), 0) }
  var edge: [Int] = []; for x in 0..<w { edge.append(x); edge.append((h - 1) * w + x) }; for y in 1..<(h - 1) { edge.append(y * w); edge.append(y * w + w - 1) }
  // The colors along the picture's edge, the most common first. Those of only a few pixels may be a thing that reaches the edge.
  var bins: [SIMD3<Int>: (SIMD3<Float>, Float)] = [:]
  for i in edge { let p = c[i], k = SIMD3(Int(p.x * 7.99), Int(p.y * 7.99), Int(p.z * 7.99)), old = bins[k] ?? (.zero, 0); bins[k] = (old.0 + p, old.1 + 1) }
  let ground = bins.values.filter { $0.1 > Float(edge.count) * 0.03 }.map { $0.0 / $0.1 }
  func far(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> Float { let d = a - b; return (d * d).sum().squareRoot() }
  var back = [Bool](repeating: false, count: n), open: [Int] = []
  for i in edge where ground.contains(where: { far($0, c[i]) < 0.16 }) { back[i] = true; open.append(i) }
  while let i = open.popLast() {
    let x = i % w, y = i / w, p = c[i]
    for j in [x > 0 ? i - 1 : -1, x < w - 1 ? i + 1 : -1, y > 0 ? i - w : -1, y < h - 1 ? i + w : -1] where j >= 0 && !back[j] {
      let q = c[j]; if far(p, q) < 0.06, ground.contains(where: { far($0, q) < 0.2 }) { back[j] = true; open.append(j) }
    }
  }
  let found = _pieces(back.map { !$0 }, w, h), things = found.pieces.filter { $0.count > n / 200 && min($0.width, $0.height) > 3 }.sorted { $0.count > $1.count }.prefix(20)
  guard let first = things.first, first.count < n * 95 / 100 else { return ([UInt8](repeating: 0, count: n), 0) }
  var to = [UInt8](repeating: 0, count: found.pieces.count + 1); for (i, t) in things.enumerated() { to[Int(t.label)] = UInt8(i + 1) }
  return (found.labels.map { to[Int($0)] }, things.count)
}
/// The angle of the longest straight line that is nearly level, in radians and counterclockwise, and how sure that is
func _horizon(_ p: _Plane) -> (angle: Double, confidence: Float)? {
  let w = p.width, h = p.height; guard w > 16, h > 16 else { return nil }
  let soft = p.blurred(1); var strong: [(x: Float, y: Float, size: Float)] = []
  for y in 1..<(h - 1) { for x in 1..<(w - 1) { let dx = soft[x + 1, y] - soft[x - 1, y], dy = soft[x, y + 1] - soft[x, y - 1]; if abs(dy) > 0.06, abs(dy) >= abs(dx) { strong.append((Float(x - w / 2), Float(y - h / 2), min(0.4, abs(dy)))) } } }
  if strong.count > 8000 { strong.sort { $0.size > $1.size }; strong.removeLast(strong.count - 8000) }
  let reach = Int(Float(w * w + h * h).squareRoot() / 2) + 2; var best: (Float, Int) = (0, 0), votes = [Float](repeating: 0, count: 181)
  for t in 0...180 {
    let a = (Float(t) / 2 - 45) * .pi / 180, s = sinf(a), c = cosf(a); var count = [Float](repeating: 0, count: 2 * reach)
    for q in strong { count[Int(q.y * c + q.x * s) + reach] += 1 }
    votes[t] = count.max()!; if votes[t] > best.0 { best = (votes[t], t) }
  }
  guard best.0 > Float(w) * 0.5 else { return nil }
  var angle = Double(best.1) / 2 - 45
  if best.1 > 0, best.1 < 180 { let a = votes[best.1 - 1], b = votes[best.1 + 1], d = a - 2 * best.0 + b; if d < 0 { angle += Double((a - b) / d) / 4 } }
  return (angle * .pi / 180, min(1, best.0 / Float(w)))
}

// MARK: Two pictures

/// How well the second picture, moved by this much, covers the first, from -1 to 1
private func _alike(_ a: _Plane, _ b: _Plane, _ dx: Int, _ dy: Int, step: Int = 1) -> Float {
  let x0 = max(0, dx), x1 = min(a.width, b.width + dx), y0 = max(0, dy), y1 = min(a.height, b.height + dy); guard (x1 - x0) * 3 > a.width, (y1 - y0) * 3 > a.height else { return -1 }
  var sa: Float = 0, sb: Float = 0, aa: Float = 0, bb: Float = 0, ab: Float = 0, n: Float = 0
  a.v.withUnsafeBufferPointer { p in b.v.withUnsafeBufferPointer { q in
    for y in stride(from: y0, to: y1, by: step) { for x in stride(from: x0, to: x1, by: step) { let s = p[y * a.width + x], t = q[(y - dy) * b.width + x - dx]; sa += s; sb += t; aa += s * s; bb += t * t; ab += s * t; n += 1 } }
  } }
  let va = aa - sa * sa / n, vb = bb - sb * sb / n; guard va > n * 1e-6, vb > n * 1e-6 else { return 0 }
  return (ab - sa * sb / n) / (va * vb).squareRoot()
}
/// How far the second picture has to move to cover the first, in parts of its size with y downwards
func _shift(_ first: _Picture, _ second: _Picture) -> (_Spot, confidence: Float) {
  var a = [first.colors(longest: 384).gray], b = [second.colors(longest: 384, exactly: (a[0].width, a[0].height)).gray]
  while max(a.last!.width, a.last!.height) > 48, min(a.last!.width, a.last!.height) > 16 { a.append(a.last!.halved); b.append(b.last!.halved) }
  var at = (0, 0), best: Float = -2; let small = a.last!, w = small.width / 2, h = small.height / 2
  for dy in -h...h { for dx in -w...w { let s = _alike(small, b.last!, dx, dy) - Float(abs(dx) + abs(dy)) * 1e-5; if s > best { best = s; at = (dx, dy) } } }
  for level in (0..<(a.count - 1)).reversed() {
    let mid = (at.0 * 2, at.1 * 2); best = -2
    for dy in (mid.1 - 2)...(mid.1 + 2) { for dx in (mid.0 - 2)...(mid.0 + 2) { let s = _alike(a[level], b[level], dx, dy, step: level == 0 ? 2 : 1); if s > best { best = s; at = (dx, dy) } } }
  }
  func between(_ l: Float, _ r: Float) -> Float { let d = l - 2 * best + r; return d < -1e-6 && l > -1 && r > -1 ? max(-0.5, min(0.5, (l - r) / d / 2)) : 0 }
  func like(_ x: Int, _ y: Int) -> Float { _alike(a[0], b[0], x, y, step: 2) }; best = like(at.0, at.1)
  // A picture that fits exactly has not moved by part of a pixel
  let part = best > 0.99995 ? _Spot.zero : _Spot(between(like(at.0 - 1, at.1), like(at.0 + 1, at.1)), between(like(at.0, at.1 - 1), like(at.0, at.1 + 1)))
  return ((_Spot(Float(at.0), Float(at.1)) + part) / _Spot(Float(a[0].width), Float(a[0].height)), max(0, best))
}
/// The projection that lays the second picture over the first: rows of a 3 by 3 matrix, for places from 0 to 1 with y downwards
func _projection(_ first: _Picture, _ second: _Picture) -> (m: [Double], confidence: Float) {
  let start = _shift(first, second); var h: [Double] = [1, 0, -Double(start.0.x), 0, 1, -Double(start.0.y), 0, 0, 1]  // from the first to the second
  var a = [first.colors(longest: 256).gray], b = [second.colors(longest: 256, exactly: (a[0].width, a[0].height)).gray]
  while max(a.last!.width, a.last!.height) > 64 { a.append(a.last!.halved); b.append(b.last!.halved) }
  var error = 1.0
  for level in a.indices.reversed() {
    let p = a[level].blurred(1), q = b[level].blurred(1), w = p.width, high = p.height, fw = Double(w), fh = Double(high)
    for _ in 0..<25 {
      var m = [Double](repeating: 0, count: 64), g = [Double](repeating: 0, count: 8), sum = 0.0, n = 0.0
      for y in stride(from: 1, to: high - 1, by: level == 0 ? 2 : 1) {
        for x in stride(from: 1, to: w - 1, by: level == 0 ? 2 : 1) {
          let u = (Double(x) + 0.5) / fw, v = (Double(y) + 0.5) / fh, d = h[6] * u + h[7] * v + 1, s = (h[0] * u + h[1] * v + h[2]) / d, t = (h[3] * u + h[4] * v + h[5]) / d
          let sx = s * fw - 0.5, sy = t * fh - 0.5; guard sx > 1, sy > 1, sx < fw - 2, sy < fh - 2 else { continue }
          let fx = Float(sx), fy = Float(sy), e = Double(p.v[y * w + x] - q.at(fx, fy)), gx = Double(q.at(fx + 0.5, fy) - q.at(fx - 0.5, fy)) * fw / d, gy = Double(q.at(fx, fy + 0.5) - q.at(fx, fy - 0.5)) * fh / d
          let k = 1 / (1 + e * e * 100), both = -(gx * s + gy * t)  // what does not fit at all counts less
          let j = (gx * u, gx * v, gx, gy * u, gy * v, gy, both * u, both * v)
          withUnsafeBytes(of: j) { r in let j = r.bindMemory(to: Double.self); for i in 0..<8 { g[i] += k * j[i] * e; for l in i..<8 { m[i * 8 + l] += k * j[i] * j[l] } } }
          sum += abs(e); n += 1
        }
      }
      guard n > 50 else { return ([1, 0, Double(start.0.x), 0, 1, Double(start.0.y), 0, 0, 1], start.confidence) }
      error = sum / n
      for i in 0..<8 { m[i * 8 + i] = m[i * 8 + i] * 1.0001 + 1e-9; for l in 0..<i { m[i * 8 + l] = m[l * 8 + i] } }
      guard let step = _solved(m, g) else { break }
      for i in 0..<8 { h[i] += step[i] }
      if step.map({ abs($0) }).max()! < 1e-6 { break }
    }
  }
  let back = _inverse(h); return (back ?? [1, 0, 0, 0, 1, 0, 0, 0, 1], Float(max(0, 1 - error * 5)))
}
/// Solves m · x = g for a square m given by rows
func _solved(_ m: [Double], _ g: [Double]) -> [Double]? {
  let n = g.count; var m = m, g = g
  for i in 0..<n {
    let p = (i..<n).max { abs(m[$0 * n + i]) < abs(m[$1 * n + i]) }!; guard abs(m[p * n + i]) > 1e-14 else { return nil }
    if p != i { for k in 0..<n { m.swapAt(p * n + k, i * n + k) }; g.swapAt(p, i) }
    for r in (i + 1)..<max(i + 1, n) { let f = m[r * n + i] / m[i * n + i]; if f != 0 { for k in i..<n { m[r * n + k] -= f * m[i * n + k] }; g[r] -= f * g[i] } }
  }
  for i in (0..<n).reversed() { for k in (i + 1)..<max(i + 1, n) { g[i] -= m[i * n + k] * g[k] }; g[i] /= m[i * n + i] }
  return g
}
func _inverse(_ m: [Double]) -> [Double]? {
  var out = [Double](repeating: 0, count: 9)
  for c in 0..<3 { guard let x = _solved(m, (0..<3).map { $0 == c ? 1 : 0 }) else { return nil }; for r in 0..<3 { out[r * 3 + c] = x[r] } }
  let k = out[8]; return abs(k) > 1e-12 ? out.map { $0 / k } : nil
}
/// For every pixel of the first picture made small, how far it is to the same thing in the second, in parts of the picture
func _flow(_ first: _Picture, _ second: _Picture) -> (x: _Plane, y: _Plane) {
  let a = first.colors(longest: 192).gray, b = second.colors(longest: 192, exactly: (a.width, a.height)).gray, step = 4, r = 4, reach = 10
  var gx = _Plane((a.width + step - 1) / step, (a.height + step - 1) / step), gy = gx
  for y in 0..<gx.height { for x in 0..<gx.width {
    let cx = x * step + step / 2, cy = y * step + step / 2; var cost = [Float](repeating: 0, count: (2 * reach + 1) * (2 * reach + 1)), best = Float.infinity, at = (0, 0)
    for dy in -reach...reach { for dx in -reach...reach {
      var s: Float = Float(dx * dx + dy * dy) * 1e-5; for v in -r...r { for u in -r...r { let d = a[cx + u, cy + v] - b[cx + u + dx, cy + v + dy]; s += d * d } }
      cost[(dy + reach) * (2 * reach + 1) + dx + reach] = s; if s < best { best = s; at = (dx, dy) }
    } }
    func part(_ l: (Int, Int), _ r: (Int, Int)) -> Float {
      guard best > 1e-3, max(abs(l.0), abs(l.1), abs(r.0), abs(r.1)) <= reach else { return 0 }
      let p = cost[(l.1 + reach) * (2 * reach + 1) + l.0 + reach], q = cost[(r.1 + reach) * (2 * reach + 1) + r.0 + reach], d = p - 2 * best + q; return d > 1e-9 ? max(-0.5, min(0.5, (p - q) / d / 2)) : 0
    }
    gx[x, y] = (Float(at.0) + part((at.0 - 1, at.1), (at.0 + 1, at.1))) / Float(a.width); gy[x, y] = (Float(at.1) + part((at.0, at.1 - 1), (at.0, at.1 + 1))) / Float(a.height)
  } }
  // Even areas say little about where they went: the middle one of nine neighbors counts
  func middle(_ p: _Plane) -> _Plane { var out = p; for y in 0..<p.height { for x in 0..<p.width { out[x, y] = (0..<9).map { p[x + $0 % 3 - 1, y + $0 / 3 - 1] }.sorted()[4] } }; return out }
  return (middle(gx), middle(gy))
}

/// Remembers how something looks and finds it again in the next picture
final class _Follower {
  private var look: [_Plane], size: _Spot  // the size on the picture, in parts of it
  private(set) var center: _Spot
  private let nx: Int, ny: Int
  init(_ picture: _Picture, _ box: CGRect) {
    let w = Float(box.width) * Float(picture.width), h = Float(box.height) * Float(picture.height), k = 20 / max(1, max(w, h))
    nx = max(6, Int(w * k)); ny = max(6, Int(h * k)); size = _Spot(Float(box.width), Float(box.height)); center = _Spot(Float(box.midX), 1 - Float(box.midY)); look = []
    look = seen(small(picture), center, 1)
  }
  private func small(_ p: _Picture) -> _Colors { p.colors(longest: 0, exactly: (max(8, min(p.width, Int(Float(nx) / max(0.02, size.x)))), max(8, min(p.height, Int(Float(ny) / max(0.02, size.y)))))) }
  private func seen(_ c: _Colors, _ at: _Spot, _ scale: Float) -> [_Plane] {
    [c.red, c.green, c.blue].map { p in
      var out = _Plane(nx, ny)
      for y in 0..<ny { for x in 0..<nx { let q = at + (_Spot((Float(x) + 0.5) / Float(nx), (Float(y) + 0.5) / Float(ny)) - 0.5) * size * scale; out[x, y] = p.at(q.x * Float(p.width) - 0.5, q.y * Float(p.height) - 0.5) } }
      return out
    }
  }
  private func score(_ a: [_Plane]) -> Float {
    var sa: Float = 0, sb: Float = 0, aa: Float = 0, bb: Float = 0, ab: Float = 0, off: Float = 0, n: Float = 0
    for (p, q) in zip(a, look) { for i in p.v.indices { let s = p.v[i], t = q.v[i]; sa += s; sb += t; aa += s * s; bb += t * t; ab += s * t; off += abs(s - t); n += 1 } }
    let va = aa - sa * sa / n, vb = bb - sb * sb / n, like = va > n * 1e-5 && vb > n * 1e-5 ? (ab - sa * sb / n) / (va * vb).squareRoot() : (abs(va - vb) < n * 1e-4 ? 1 : 0)
    return like - off / n * 1.5
  }
  func next(_ picture: _Picture) -> (box: CGRect, confidence: Float) {
    let c = small(picture), pixel = _Spot(1 / Float(c.width), 1 / Float(c.height)); var best = (score(seen(c, center, 1)), center, Float(1)); let from = center
    for y in stride(from: -24, through: 24, by: 2) { for x in stride(from: -24, through: 24, by: 2) {
      let at = from + _Spot(Float(x), Float(y)) * pixel; guard at.x > 0, at.y > 0, at.x < 1, at.y < 1 else { continue }
      let s = score(seen(c, at, 1)) - Float(x * x + y * y) * 2e-5; if s > best.0 { best = (s, at, 1) }
    } }
    for step in [Float(1), 0.5, 0.25] { let mid = best; for scale in [mid.2 * 0.95, mid.2, mid.2 * 1.05] { for y in -1...1 { for x in -1...1 {
      let at = mid.1 + _Spot(Float(x), Float(y)) * pixel * step, s = score(seen(c, at, scale)); if s > best.0 + (scale == mid.2 ? 0 : 0.002) { best = (s, at, scale) }
    } } } }
    let sure = max(0, min(1, best.0))
    if sure > 0.3 { center = best.1; size *= best.2 }
    if sure > 0.75 { let now = seen(c, center, 1); for i in look.indices { for j in look[i].v.indices { look[i].v[j] = look[i].v[j] * 0.9 + now[i].v[j] * 0.1 } } }
    let half = size / 2; return (CGRect(x: CGFloat(center.x - half.x), y: CGFloat(1 - center.y - half.y), width: CGFloat(size.x), height: CGFloat(size.y)), sure)
  }
}

/// 768 numbers that describe a picture: where its edges run in which direction, and its colors. Similar pictures have similar numbers.
func _print(_ c: _Colors) -> [Float] {
  let g = c.gray, w = c.width, h = c.height; var edges = [Float](repeating: 0, count: 512), places = [Float](repeating: 0, count: 96), all = [Float](repeating: 0, count: 160)
  for y in 0..<h { for x in 0..<w {
    let dx = g[x + 1, y] - g[x - 1, y], dy = g[x, y + 1] - g[x, y - 1], size = _length(_Spot(dx, dy)), p = c[y * w + x]
    let cx = (Float(x) + 0.5) * 8 / Float(w) - 0.5, cy = (Float(y) + 0.5) * 8 / Float(h) - 0.5, turn = (atan2f(dy, dx) / .pi + 1).truncatingRemainder(dividingBy: 1) * 8
    if size > 0.01 {  // shared between neighbors, so that a small move changes little
      for (ix, fx) in [(Int(cx.rounded(.down)), 1 - (cx - cx.rounded(.down))), (Int(cx.rounded(.down)) + 1, cx - cx.rounded(.down))] where ix >= 0 && ix < 8 {
        for (iy, fy) in [(Int(cy.rounded(.down)), 1 - (cy - cy.rounded(.down))), (Int(cy.rounded(.down)) + 1, cy - cy.rounded(.down))] where iy >= 0 && iy < 8 {
          let t = Int(turn) % 8, f = turn - turn.rounded(.down); edges[(iy * 8 + ix) * 8 + t] += size * fx * fy * (1 - f); edges[(iy * 8 + ix) * 8 + (t + 1) % 8] += size * fx * fy * f
        }
      }
    }
    let cell = (y * 4 / h * 4 + x * 4 / w) * 6; for i in 0..<3 { places[cell + i] += p[i]; places[cell + 3 + i] += p[i] * p[i] }
    let high = p.max(), low = p.min(), full = high > 0 ? (high - low) / high : 0
    if full < 0.15 || high < 0.1 { all[128 + min(31, Int(high * 32))] += 1 } else {
      var hue: Float = high == p.x ? (p.y - p.z) / (high - low) : high == p.y ? 2 + (p.z - p.x) / (high - low) : 4 + (p.x - p.y) / (high - low); if hue < 0 { hue += 6 }
      all[min(15, Int(hue / 6 * 16)) * 8 + min(1, Int(full * 2)) * 4 + min(3, Int(high * 4))] += 1
    }
  } }
  let part = 16 / Float(w * h)
  for i in 0..<16 { for k in 0..<3 { let m = places[i * 6 + k] * part, s = places[i * 6 + 3 + k] * part; places[i * 6 + k] = m - 0.5; places[i * 6 + 3 + k] = max(0, s - m * m).squareRoot() } }
  func even(_ v: [Float], _ weight: Float) -> [Float] { let v = v.map { $0 < 0 ? -(-$0).squareRoot() : $0.squareRoot() }, l = v.reduce(0) { $0 + $1 * $1 }.squareRoot(); return l > 0 ? v.map { $0 / l * weight } : v }
  return even(edges, 0.72) + even(places, 0.49) + even(all, 0.49)
}
