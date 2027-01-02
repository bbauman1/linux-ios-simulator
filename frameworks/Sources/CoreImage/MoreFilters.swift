import Foundation
import CoreGraphics
import CoreText

// Filters added after measuring Apple's: codes and text as pictures, distances, turning in space, keystones.

/// A picture of a code: dark modules on white, with an edge around. Rows go from the top down.
private func picture(_ rows: [[Bool]], edge: Int, tall: Int = 1) -> CIImage {
  let across = rows[0].count, up = rows.count * tall, w = across + 2 * edge, h = up + 2 * edge
  return CIImage(CGRect(x: 0, y: 0, width: w, height: h)) { Pixels($0) { x, y in
    guard x >= 0, y >= 0, x < w, y < h else { return .zero }
    let i = x - edge, j = y - edge
    return i >= 0 && j >= 0 && i < across && j < up && rows[rows.count - 1 - j / tall][i] ? .init(0, 0, 0, 1) : .one
  } }.samplingNearest()
}
private func message(_ f: CIFilter) -> [UInt8]? { (f.value(forKey: "inputMessage") as? Data ?? (f.value(forKey: "inputMessage") as? NSData).map { $0 as Data }).map { [UInt8]($0) } }
private func whole(_ f: CIFilter, _ key: String) -> Int? { f.value(forKey: key) == nil ? nil : Int(f.number(key)) }

/// Places seen by a camera in front of the middle of a picture, turned in space
private struct Turned {
  var m: [[Double]], f: Double, middle: CGPoint, shift = CGPoint.zero
  init(_ m: [[Double]], _ image: CIImage, _ focal: Float) {
    let e = image.extent
    self.m = m; f = hypot(e.width, e.height) * Double(max(focal, 0.1)) / hypot(36, 24); middle = CGPoint(x: e.midX, y: e.midY)
    if let p = look(0, 0) { shift = p }
  }
  private func look(_ x: Double, _ y: Double) -> CGPoint? {
    let v = m.map { $0[0] * x + $0[1] * y + $0[2] * f }; return v[2] <= 0 ? nil : CGPoint(x: v[0] / v[2] * f, y: v[1] / v[2] * f)
  }
  func draw(_ image: CIImage) -> CIImage? {
    let e = image.extent, corners = [CGPoint(x: e.minX, y: e.minY), CGPoint(x: e.maxX, y: e.minY), CGPoint(x: e.maxX, y: e.maxY), CGPoint(x: e.minX, y: e.maxY)].compactMap { look($0.x - middle.x, $0.y - middle.y) }.map { CGPoint(x: $0.x - shift.x + middle.x, y: $0.y - shift.y + middle.y) }
    guard corners.count == 4 else { return nil }
    let x = corners.map(\.x), y = corners.map(\.y), back = Projection(corners).inverted
    let frame = CGRect(x: x.min()!, y: y.min()!, width: x.max()! - x.min()!, height: y.max()! - y.min()!)
    guard frame.width < 30000, frame.height < 30000 else { return nil }
    return image.warped(frame.insetBy(dx: 1e-6, dy: 1e-6).integral) { p in let q = back(Double(p.x), Double(p.y)); return Spot(Float(e.minX) + q.x * Float(e.width), Float(e.minY) + q.y * Float(e.height)) }
  }
}
private func times(_ a: [[Double]], _ b: [[Double]]) -> [[Double]] { (0..<3).map { i in (0..<3).map { j in (0..<3).reduce(0) { $0 + a[i][$1] * b[$1][j] } } } }
private func about(x a: Double) -> [[Double]] { [[1, 0, 0], [0, cos(a), -sin(a)], [0, sin(a), cos(a)]] }
private func about(y a: Double) -> [[Double]] { [[cos(a), 0, sin(a)], [0, 1, 0], [-sin(a), 0, cos(a)]] }
private func about(z a: Double) -> [[Double]] { [[cos(a), -sin(a), 0], [sin(a), cos(a), 0], [0, 0, 1]] }
/// Makes two lines that should be upright (or level) so
private func keystone(upright: Bool) -> Recipe {
  Recipe(["inputFocalLength": 28], images: [kCIInputImageKey, "inputTopLeft", "inputTopRight", "inputBottomRight", "inputBottomLeft"]) { f in
    guard let image = f.image() else { return nil }
    let e = image.extent, focal = f.number("inputFocalLength"), far = hypot(e.width, e.height) * Double(max(focal, 0.1)) / hypot(36, 24)
    func corner(_ key: String, _ x: CGFloat, _ y: CGFloat) -> [Double] { let p = f.value(forKey: key) == nil ? CGPoint(x: x, y: y) : f.point(key); return [p.x - e.midX, p.y - e.midY, 1] }
    func cross(_ a: [Double], _ b: [Double]) -> [Double] { [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]] }
    let tl = corner("inputTopLeft", e.minX, e.maxY), tr = corner("inputTopRight", e.maxX, e.maxY), br = corner("inputBottomRight", e.maxX, e.minY), bl = corner("inputBottomLeft", e.minX, e.minY)
    var v = upright ? cross(cross(bl, tl), cross(br, tr)) : cross(cross(tl, tr), cross(bl, br)); v[2] *= far
    guard v[0] != 0 || v[1] != 0 else { return image }
    if v[upright ? 1 : 0] < 0 { v = v.map { -$0 } }
    let turn = upright ? about(z: atan2(v[0], v[1])) : about(z: -atan2(v[1], v[0])), flat = hypot(v[0], v[1])
    return Turned(times(upright ? about(x: -atan2(v[2], flat)) : about(y: atan2(v[2], flat)), turn), image, focal).draw(image)
  }
}

/// How far the nearest marked pixel of a grid is, as long as it is nearer than `reach`
private func nearest(_ grid: Area, _ marked: [Bool], reach: Float) -> (Int, Int) -> Float {
  let far = Int32.max / 4, w = grid.width, h = grid.height
  var gap = [Int32](repeating: far, count: w * h)  // to the nearest one in the same column
  for x in 0..<w {
    var last = far; for y in 0..<h { last = marked[y * w + x] ? 0 : min(last + 1, far); gap[y * w + x] = last }
    last = far; for y in (0..<h).reversed() { last = marked[y * w + x] ? 0 : min(last + 1, far); gap[y * w + x] = min(gap[y * w + x], last) }
  }
  return { [gap] x, y in
    let row = min(max(y - grid.y, 0), h - 1), more = abs(y - grid.y - row), column = x - grid.x, r = Int(reach.rounded(.up))
    var best = reach * reach
    guard more <= r, column + r >= 0, column - r < w else { return reach }
    for i in max(column - r, 0)...min(column + r, w - 1) where gap[row * w + i] < far { let dx = Float(i - column), dy = Float(Int(gap[row * w + i]) + more); best = min(best, dx * dx + dy * dy) }
    return best.squareRoot()
  }
}
private func distances(signed: Bool) -> Recipe {
  Recipe(["inputMaximumDistance": 10]) { f in
    guard let image = f.image(), !image.extent.isInfinite else { return nil }
    let reach = min(max(f.number("inputMaximumDistance"), 1e-3), 4096), render = image.render, grid = Area(image.extent.insetBy(dx: -1, dy: -1))
    let found = Cache { () -> (inside: [Bool], out: (Int, Int) -> Float, into: (Int, Int) -> Float) in
      let inside = render(grid).data.map { $0.x >= 0.5 }
      // From above and below a column, the gap only grows by the way to the grid's edge
      return (inside, nearest(grid, inside, reach: reach), signed ? nearest(grid, inside.map(!), reach: reach) : { _, _ in 0 })
    }
    return CIImage(.infinite) { area in
      let (inside, out, into) = found.value
      return Pixels(area) { x, y in
        let i = x - grid.x, j = y - grid.y, within = i >= 0 && j >= 0 && i < grid.width && j < grid.height && inside[j * grid.width + i]
        return .init((within ? -into(x, y) : out(x, y)) / reach, 0, 0, 1)
      }
    }
  }
}

/// Text as a picture, as large as the text itself
private func drawn(_ text: NSAttributedString, scale: CGFloat, padding: CGFloat) -> CIImage? {
  guard text.length > 0, scale > 0 else { return nil }
  let setter = CTFramesetterCreateWithAttributedString(text as! CFAttributedString), huge = CGSize(width: 1e6, height: 1e6)
  let size = CTFramesetterSuggestFrameSizeWithConstraints(setter, CFRange(location: 0, length: 0), nil, huge, nil)
  let w = Int(((size.width + 2 * padding) * scale).rounded(.up)), h = Int(((size.height + 2 * padding) * scale).rounded(.up))
  guard w > 0, h > 0, w < 30000, h < 30000, let context = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
  context.scaleBy(x: scale, y: scale)
  let frame = CTFramesetterCreateFrame(setter, CFRange(location: 0, length: 0), CGPath(rect: CGRect(x: padding, y: padding, width: size.width.rounded(.up) + 1, height: size.height), transform: nil), nil)
  CTFrameDraw(frame, context)
  return context.makeImage().map { CIImage(cgImage: $0) }
}

/// How far a place is from a square with round corners: negative inside
private func toSquare(_ p: Spot, _ middle: Spot, _ half: Float, _ round: Float) -> Float {
  let q = Spot(abs(p.x - middle.x), abs(p.y - middle.y)) - Spot(repeating: half - round)
  return Spot(max(q.x, 0), max(q.y, 0)).length + min(max(q.x, q.y), 0) - round
}

func addMoreFilters(_ all: inout [String: Recipe]) {
  func code(_ name: String, _ make: @escaping ([UInt8]) -> [Bool]?) {
    all[name] = Recipe(["inputQuietSpace": 10, "inputBarcodeHeight": 32], images: ["inputMessage"]) { f in
      guard let text = message(f), let bars = make(text) else { return nil }
      return picture([bars], edge: min(max(Int(f.number("inputQuietSpace")), 0), 100), tall: min(max(Int(f.number("inputBarcodeHeight")), 1), 500))
    }
  }
  code("CICode39BarcodeGenerator", code39); code("CICodabarBarcodeGenerator", codabar); code("CIEAN13BarcodeGenerator", ean13); code("CIInterleaved2of5BarcodeGenerator", twoOfFive)
  all["CIPDF417BarcodeGenerator"] = Recipe(images: ["inputMessage", "inputMinWidth", "inputMaxWidth", "inputMinHeight", "inputMaxHeight", "inputDataColumns", "inputRows", "inputPreferredAspectRatio", "inputCompactionMode", "inputCompactStyle", "inputCorrectionLevel", "inputAlwaysSpecifyCompaction"]) { f in
    guard let text = message(f), !text.isEmpty, let words = pdf417Words(text, mode: whole(f, "inputCompactionMode") ?? 0, always: f.number("inputAlwaysSpecifyCompaction") != 0) else { return nil }
    var wish = PDF417Wishes(columns: whole(f, "inputDataColumns"), rows: whole(f, "inputRows"), level: whole(f, "inputCorrectionLevel"), compact: f.number("inputCompactStyle") != 0)
    if f.value(forKey: "inputPreferredAspectRatio") != nil { wish.ratio = Double(f.number("inputPreferredAspectRatio")) }
    func range(_ a: String, _ b: String) -> ClosedRange<Int> { let low = whole(f, a) ?? 0; return low...max(whole(f, b) ?? Int.max, low) }
    wish.width = range("inputMinWidth", "inputMaxWidth"); wish.height = range("inputMinHeight", "inputMaxHeight")
    return pdf417(words, wish).map { picture($0, edge: 2, tall: 3) }
  }
  all["CIAztecCodeGenerator"] = Recipe(["inputCorrectionLevel": 23], images: ["inputMessage", "inputLayers", "inputCompactStyle"]) { f in
    guard let text = message(f), !text.isEmpty else { return nil }
    return aztec(text, percent: min(max(Int(f.number("inputCorrectionLevel")), 5), 95), layers: whole(f, "inputLayers"), compact: whole(f, "inputCompactStyle").map { $0 != 0 }).map { picture($0, edge: 2) }
  }
  all["CIBarcodeGenerator"] = Recipe(images: ["inputBarcodeDescriptor"]) { f in
    switch f.value(forKey: "inputBarcodeDescriptor") {
    case let code as CIQRCodeDescriptor:
      let row = [CIQRCodeDescriptor.ErrorCorrectionLevel.levelL: 0, .levelM: 1, .levelQ: 2, .levelH: 3][code.errorCorrectionLevel]!, version = code.symbolVersion
      guard (1...40).contains(version), code.maskPattern < 8, code.errorCorrectedPayload.count == qrModules(version) / 8 - qrCheckBytes[row][version - 1] * qrBlockCounts[row][version - 1] else { return nil }
      return picture(qrSquare([UInt8](code.errorCorrectedPayload), row: row, version: version, mask: Int(code.maskPattern)), edge: 1)
    case let code as CIAztecCodeDescriptor:
      let n = code.layerCount <= 2 ? 6 : code.layerCount <= 8 ? 8 : code.layerCount <= 22 ? 10 : 12, count = code.dataCodewordCount, compact = code.isCompact
      guard (1...(compact ? 4 : 32)).contains(code.layerCount), count > 0, count < ((compact ? 88 : 112) + 16 * code.layerCount) * code.layerCount / n, count <= (compact ? 64 : 2048), code.errorCorrectedPayload.count * 8 >= count * n else { return nil }
      let bits = code.errorCorrectedPayload.flatMap { byte in (0..<8).map { Int(byte >> (7 - $0) & 1) } }
      return picture(aztecSquare((0..<count).map { i in (0..<n).reduce(0) { $0 << 1 | bits[i * n + $1] } }, compact, code.layerCount), edge: 2)
    default: return nil
    }
  }
  all["CIRoundedQRCodeGenerator"] = Recipe(["inputCorrectionLevel": "M", "inputScale": 16, "inputRoundedMarkers": 1, "inputRoundedData": true, "inputCenterSpaceSize": 0.25, "inputColor0": CIColor.white, "inputColor1": CIColor.black], images: ["inputMessage"]) { f in
    guard let text = message(f), var code = qrCode(text, level: f.value(forKey: "inputCorrectionLevel") as? String ?? "M") else { return nil }
    code.reverse()  // from the bottom up
    let n = code.count, s = min(max(f.number(kCIInputScaleKey).rounded(), 1), 64), style = Int(f.number("inputRoundedMarkers")), soft = f.number("inputRoundedData") != 0
    let hole = Float(n) * min(max(f.number("inputCenterSpaceSize"), 0), 1 / 3) / 2, middle = Float(n) / 2, back = f.color("inputColor0").premultiplied, front = f.color("inputColor1").premultiplied, side = Int(s) * (n + 2)
    let corners = [Spot(3.5, 3.5), Spot(3.5, Float(n) - 3.5), Spot(Float(n) - 3.5, Float(n) - 3.5)]
    func inMarker(_ i: Int, _ j: Int) -> Bool { i < 8 && (j < 8 || j >= n - 8) || i >= n - 8 && j >= n - 8 }
    func dark(_ i: Int, _ j: Int) -> Bool { i >= 0 && j >= 0 && i < n && j < n && !inMarker(i, j) && code[j][i] && !(hole > 0 && abs(Float(i) + 0.5 - middle) < hole && abs(Float(j) + 0.5 - middle) < hole) }
    // Outer edge, hole and inner square of a corner mark, and how round each is
    let shape: [(half: Float, round: Float)] = style <= 0 ? [(3.5, 0), (2.5, 0), (1.5, 0)] : style == 1 ? [(3.44, 1.5), (2.44, 0.75), (1.4, 0.6)] : [(3.44, 3.44), (2.44, 2.44), (1.4, 1.4)]
    return CIImage(CGRect(x: 0, y: 0, width: side, height: side)) { Pixels($0) { x, y in
      guard x >= 0, y >= 0, x < side, y < side else { return .zero }
      let p = Spot((Float(x) + 0.5) / s - 1, (Float(y) + 0.5) / s - 1), i = Int(p.x.rounded(.down)), j = Int(p.y.rounded(.down))
      var share: Float = 0
      func cover(_ far: Float) -> Float { min(max(0.5 - far * s, 0), 1) }
      if let c = corners.first(where: { abs(p.x - $0.x) < 3.6 && abs(p.y - $0.y) < 3.6 }) {
        let v = shape.map { cover(toSquare(p, c, $0.half, $0.round)) }; share = v[0] - v[1] + v[2]
      } else if dark(i, j) {
        let u = p.x - Float(i) - 0.5, v = p.y - Float(j) - 0.5
        share = soft && !dark(i + (u > 0 ? 1 : -1), j) && !dark(i, j + (v > 0 ? 1 : -1)) ? cover(Spot(u, v).length - 0.5) : 1
      }
      return mix(back, front, share)
    } }
  }
  all["CITextImageGenerator"] = Recipe(["inputFontName": "HelveticaNeue", "inputFontSize": 12, "inputScaleFactor": 1, "inputPadding": 0], images: ["inputText"]) { f in
    guard let text = f.value(forKey: "inputText") as? String else { return nil }
    let font = CTFontCreateWithName((f.value(forKey: "inputFontName") as? String ?? "HelveticaNeue") as! CFString, CGFloat(max(f.number("inputFontSize"), 1)), nil)
    return drawn(NSAttributedString(string: text, attributes: [.init("NSFont"): font, .init("CTForegroundColor"): CGColor(red: 1, green: 1, blue: 1, alpha: 1)]), scale: CGFloat(f.number("inputScaleFactor")), padding: CGFloat(f.number("inputPadding")))
  }
  all["CIAttributedTextImageGenerator"] = Recipe(["inputScaleFactor": 1, "inputPadding": 0], images: ["inputText"]) { f in
    (f.value(forKey: "inputText") as? NSAttributedString).flatMap { drawn($0, scale: CGFloat(f.number("inputScaleFactor")), padding: CGFloat(f.number("inputPadding"))) }
  }
  // Lines from the first two numbers of each vector to the last two
  all["CIMeshGenerator"] = Recipe([kCIInputWidthKey: 1.5, kCIInputColorKey: CIColor.white], images: ["inputMesh"]) { f in
    guard let mesh = f.value(forKey: "inputMesh") as? [CIVector], !mesh.isEmpty else { return nil }
    let lines = mesh.filter { $0.count >= 4 }.map { (Spot(Float($0.x), Float($0.y)), Spot(Float($0.z), Float($0.w))) }, half = max(f.number(kCIInputWidthKey), 0) / 2, color = f.color(kCIInputColorKey).premultiplied
    guard !lines.isEmpty else { return nil }
    let x = lines.flatMap { [$0.0.x, $0.1.x] }, y = lines.flatMap { [$0.0.y, $0.1.y] }, edge = half + 0.5
    return CIImage(CGRect(x: Double(x.min()! - edge), y: Double(y.min()! - edge), width: Double(x.max()! - x.min()! + 2 * edge), height: Double(y.max()! - y.min()! + 2 * edge)).integral) { area in
      var out = Pixels(area)
      for (a, b) in lines {
        let d = b - a, long = max(d.x * d.x + d.y * d.y, 1e-9)
        let i0 = max(Int((min(a.x, b.x) - edge).rounded(.down)), area.x), i1 = min(Int((max(a.x, b.x) + edge).rounded(.up)), area.x + area.width), j0 = max(Int((min(a.y, b.y) - edge).rounded(.down)), area.y), j1 = min(Int((max(a.y, b.y) + edge).rounded(.up)), area.y + area.height)
        guard i0 < i1, j0 < j1 else { continue }
        for j in j0..<j1 { for i in i0..<i1 {
          let p = Spot(Float(i) + 0.5, Float(j) + 0.5) - a, t = min(max((p.x * d.x + p.y * d.y) / long, 0), 1), share = min(max(edge - (p - d * t).length, 0), 1), k = (j - area.y) * area.width + i - area.x
          if share > 0 { out.data[k] = color * share + out.data[k] * (1 - color.w * share) }
        } }
      }
      return out
    }
  }

  all["CIClamp"] = Recipe([kCIInputExtentKey: CIVector(x: 0, y: 0, z: 0, w: 0)]) { f in f.image().map { image in let r = f.rect(kCIInputExtentKey); return (r.isEmpty ? image : image.cropped(to: r)).clampedToExtent() } }
  all["CISampleNearest"] = Recipe { $0.image()?.samplingNearest() }
  all["CIMaximumScaleTransform"] = Recipe([kCIInputScaleKey: 1, kCIInputAspectRatioKey: 1]) { f in
    guard let image = f.image() else { return nil }
    let sy = f.number(kCIInputScaleKey), sx = sy * f.number(kCIInputAspectRatioKey); guard sx > 0, sy > 0 else { return nil }
    let render = image.render, e = image.extent
    if sx >= 1, sy >= 1 { return image.transformed(by: .init(scaleX: CGFloat(sx), y: CGFloat(sy))) }
    return CIImage(CGRect(x: e.minX * CGFloat(sx), y: e.minY * CGFloat(sy), width: e.width * CGFloat(sx), height: e.height * CGFloat(sy)).integral) { area in
      func low(_ v: Int, _ s: Float) -> Int { Int((Float(v) / s + 1e-3).rounded(.down)) }
      func high(_ v: Int, _ s: Float) -> Int { max(Int((Float(v + 1) / s - 1e-3).rounded(.up)), low(v, s) + 1) }
      let part = Area(CGRect(x: low(area.x, sx), y: low(area.y, sy), width: high(area.x + area.width, sx) - low(area.x, sx), height: high(area.y + area.height, sy) - low(area.y, sy))), all = render(part)
      return Pixels(area) { x, y in var most = SIMD4<Float>(repeating: -.infinity); for j in low(y, sy)..<high(y, sy) { for i in low(x, sx)..<high(x, sx) { let v = all.at(i, j); most.replace(with: v, where: v .> most) } }; return most }
    }
  }
  let turnedOver = Recipe { f in f.image()?.mapped { v in var v = v; v.x = min(1 / v.x, 65504); return v } }
  all["CIDepthToDisparity"] = turnedOver; all["CIDisparityToDepth"] = turnedOver
  all["CIDistanceGradientFromRedMask"] = distances(signed: false); all["CISignedDistanceGradientFromRedMask"] = distances(signed: true)
  // Bright values bend towards what the display can show; those up to 1 stay when they fit
  func bent(_ image: CIImage, from: Float, to: Float) -> CIImage {
    let to = max(to, 1), knee = to * 0.75
    return image.mapped { v in
      let most = max(v.x, v.y, v.z); if from <= to ? most <= to : most <= knee { return v }
      let new = from <= to ? to : { let room = to - knee, over = min(most, from) - knee, all = from - knee; return knee + over * (1 + over * room / (all * all)) / (1 + over / room) }()
      return keepAlpha(v * (min(new, to) / most), v.w)
    }
  }
  all["CIToneMapHeadroom"] = Recipe(["inputTargetHeadroom": 1], images: [kCIInputImageKey, "inputSourceHeadroom"]) { f in f.image().map { bent($0, from: f.value(forKey: "inputSourceHeadroom") == nil ? 1 : f.number("inputSourceHeadroom"), to: f.number("inputTargetHeadroom")) } }
  all["CISystemToneMap"] = Recipe(["inputDisplayHeadroom": 1], images: [kCIInputImageKey, "inputPreferredDynamicRange"]) { f in f.image().map { bent($0, from: 1, to: f.number("inputDisplayHeadroom")) } }
  all["CIAreaBoundsRed"] = Recipe([kCIInputExtentKey: CIVector(x: 0, y: 0, z: 0, w: 0)]) { f in
    guard let image = f.image() else { return nil }
    let r = f.rect(kCIInputExtentKey), rect = r.isEmpty ? image.extent : r.intersection(image.extent), render = image.render
    let found = Cache { () -> SIMD4<Float> in
      let part = Area(rect), all = render(part); var x0 = Int.max, y0 = Int.max, x1 = Int.min, y1 = Int.min
      for (k, v) in all.data.enumerated() where v.x > 0 { let i = k % part.width, j = k / part.width; x0 = min(x0, i); x1 = max(x1, i + 1); y0 = min(y0, j); y1 = max(y1, j + 1) }
      return x1 < x0 ? .zero : .init(Float(x0 + part.x), Float(y0 + part.y), Float(x1 - x0), Float(y1 - y0))
    }
    return CIImage(CGRect(x: 0, y: 0, width: 1, height: 1)) { let v = found.value; return Pixels($0) { x, y in x == 0 && y == 0 ? v : .zero } }
  }
  all["CISeimensStarGenerator"] = Recipe([kCIInputCenterKey: CIVector(x: 150, y: 150), kCIInputRadiusKey: 150, "inputCount": 12, kCIInputAngleKey: 0, "inputColor0": CIColor.white, "inputColor1": CIColor.black], images: []) { f in
    let c = f.spot(kCIInputCenterKey), r = max(f.number(kCIInputRadiusKey), 0), count = max(f.number("inputCount").rounded(), 1), turn = f.number(kCIInputAngleKey), a = f.color("inputColor0").premultiplied, b = f.color("inputColor1").premultiplied
    return CIImage(CGRect(x: Double(c.x - r), y: Double(c.y - r), width: Double(2 * r), height: Double(2 * r))) { Pixels($0) { x, y in
      let d = Spot(Float(x) + 0.5, Float(y) + 0.5) - c, l = d.length
      // The way to the nearest edge between two colors, in pixels
      let wave = cos(count * (atan2(d.y, d.x) - turn)), way = asin(wave) / count * l
      return mix(.zero, mix(a, b, min(max(way + 0.5, 0), 1)), min(max(r - l + 0.5, 0), 1))
    } }
  }

  all["CIPerspectiveRotate"] = Recipe(["inputFocalLength": 28, "inputPitch": 0, "inputYaw": 0, "inputRoll": 0]) { f in
    guard let image = f.image() else { return nil }
    return Turned(times(about(z: -Double(f.number("inputRoll"))), times(about(y: -Double(f.number("inputYaw"))), about(x: -Double(f.number("inputPitch"))))), image, f.number("inputFocalLength")).draw(image)
  }
  all["CIKeystoneCorrectionVertical"] = keystone(upright: true); all["CIKeystoneCorrectionHorizontal"] = keystone(upright: false); all["CIKeystoneCorrectionCombined"] = keystone(upright: true)
  // The picture inside itself, again and again, wound into a spiral
  all["CIDroste"] = Recipe(["inputInsetPoint0": CIVector(x: 200, y: 200), "inputInsetPoint1": CIVector(x: 400, y: 400), "inputStrands": 1, "inputPeriodicity": 1, "inputRotation": 0, "inputZoom": 1]) { f in
    guard let image = f.image(), !image.extent.isInfinite, !image.extent.isEmpty else { return nil }
    let a = f.spot("inputInsetPoint0"), b = f.spot("inputInsetPoint1"), low = Spot(min(a.x, b.x), min(a.y, b.y)), high = Spot(max(a.x, b.x), max(a.y, b.y)), e = image.extent, size = Spot(Float(e.width), Float(e.height)), from = Spot(Float(e.minX), Float(e.minY))
    let inset = high - low; guard inset.x > 0, inset.y > 0, low.x >= from.x, low.y >= from.y, high.x <= from.x + size.x, high.y <= from.y + size.y, inset.x < size.x, inset.y < size.y else { return image.cropped(to: CGRect(x: e.maxX - 1, y: e.minY, width: 1, height: 1)).clampedToExtent() }
    let k = size / inset, scale = (k.x * k.y).squareRoot(), log2 = log(scale), c = (low * k - from) / (k - .one), strands = f.number("inputStrands").rounded(), period = max(f.number("inputPeriodicity").rounded(), 1), turn = f.number("inputRotation"), zoom = max(f.number("inputZoom"), 1e-3)
    let slant = atan(log2 * strands / (2 * .pi * period)), shrink = cos(slant)
    return image.warped(.infinite) { p in
      let d = p - c, l = max(d.length, 1e-6), u = log(l / zoom), v = atan2(d.y, d.x) + turn
      // Turns the plane of logarithms, so that going around once leads one picture deeper
      let s = (u * cos(slant) + v * sin(slant)) / shrink, t = (v * cos(slant) - u * sin(slant)) / shrink
      var q = Spot(cos(t), sin(t)) * exp(s)
      for _ in 0..<64 { let r = c + q; if r.x < from.x || r.y < from.y || r.x >= from.x + size.x || r.y >= from.y + size.y { q = q / k } else { break } }
      for _ in 0..<64 { let r = c + q; if r.x >= low.x, r.y >= low.y, r.x < high.x, r.y < high.y { q = q * k } else { break } }
      return c + q
    }
  }
}

// MARK: The typed names

public protocol CIDepthToDisparity: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIDisparityToDepth: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CISystemToneMap: CIFilterProtocol { var inputImage: CIImage? { get set }; var displayHeadroom: Float { get set }; var preferredDynamicRange: CIDynamicRangeOption? { get set } }
public protocol CIToneMapHeadroom: CIFilterProtocol { var inputImage: CIImage? { get set }; var sourceHeadroom: Float { get set }; var targetHeadroom: Float { get set } }
public protocol CIDroste: CIFilterProtocol { var inputImage: CIImage? { get set }; var insetPoint0: CGPoint { get set }; var insetPoint1: CGPoint { get set }; var strands: Float { get set }; var periodicity: Float { get set }; var rotation: Float { get set }; var zoom: Float { get set } }
public protocol CIAttributedTextImageGenerator: CIFilterProtocol { var text: NSAttributedString { get set }; var scaleFactor: Float { get set }; var padding: Float { get set } }
public protocol CITextImageGenerator: CIFilterProtocol { var text: String { get set }; var fontName: String { get set }; var fontSize: Float { get set }; var scaleFactor: Float { get set }; var padding: Float { get set } }
public protocol CIAztecCodeGenerator: CIFilterProtocol { var message: Data { get set }; var correctionLevel: Float { get set }; var layers: Float { get set }; var compactStyle: Float { get set } }
public protocol CIBarcodeGenerator: CIFilterProtocol { var barcodeDescriptor: CIBarcodeDescriptor { get set } }
public protocol CIMeshGenerator: CIFilterProtocol { var width: Float { get set }; var color: CIColor { get set }; var mesh: [Any] { get set } }
public protocol CIPDF417BarcodeGenerator: CIFilterProtocol {
  var message: Data { get set }; var minWidth: Float { get set }; var maxWidth: Float { get set }; var minHeight: Float { get set }; var maxHeight: Float { get set }; var dataColumns: Float { get set }; var rows: Float { get set }
  var preferredAspectRatio: Float { get set }; var compactionMode: Float { get set }; var compactStyle: Float { get set }; var correctionLevel: Float { get set }; var alwaysSpecifyCompaction: Float { get set }
}
public protocol CIRoundedQRCodeGenerator: CIFilterProtocol { var message: Data { get set }; var correctionLevel: String { get set }; var scale: Float { get set }; var roundedMarkers: Int { get set }; var roundedData: Bool { get set }; var centerSpaceSize: Float { get set }; var color0: CIColor { get set }; var color1: CIColor { get set } }
public protocol CIKeystoneCorrectionCombined: CIFourCoordinateGeometryFilter { var focalLength: Float { get set } }
public protocol CIKeystoneCorrectionHorizontal: CIFourCoordinateGeometryFilter { var focalLength: Float { get set } }
public protocol CIKeystoneCorrectionVertical: CIFourCoordinateGeometryFilter { var focalLength: Float { get set } }
public protocol CIPerspectiveRotate: CIFilterProtocol { var inputImage: CIImage? { get set }; var focalLength: Float { get set }; var pitch: Float { get set }; var yaw: Float { get set }; var roll: Float { get set } }
public protocol CIAreaBoundsRed: CIAreaReductionFilter {}
public protocol CIMaximumScaleTransform: CIFilterProtocol { var inputImage: CIImage? { get set }; var scale: Float { get set }; var aspectRatio: Float { get set } }
public protocol CIDistanceGradientFromRedMask: CIFilterProtocol { var inputImage: CIImage? { get set }; var maximumDistance: Float { get set } }
public protocol CISignedDistanceGradientFromRedMask: CIFilterProtocol { var inputImage: CIImage? { get set }; var maximumDistance: Float { get set } }

extension CITypedFilter: CIDepthToDisparity, CIDisparityToDepth, CISystemToneMap, CIToneMapHeadroom, CIDroste, CIAttributedTextImageGenerator, CITextImageGenerator, CIAztecCodeGenerator, CIBarcodeGenerator, CIMeshGenerator, CIPDF417BarcodeGenerator, CIRoundedQRCodeGenerator, CIKeystoneCorrectionCombined, CIKeystoneCorrectionHorizontal, CIKeystoneCorrectionVertical, CIPerspectiveRotate, CIAreaBoundsRed, CIMaximumScaleTransform, CIDistanceGradientFromRedMask, CISignedDistanceGradientFromRedMask {
  public var displayHeadroom: Float { get { number("inputDisplayHeadroom") } set { set(newValue, "inputDisplayHeadroom") } }
  public var sourceHeadroom: Float { get { number("inputSourceHeadroom") } set { set(newValue, "inputSourceHeadroom") } }
  public var targetHeadroom: Float { get { number("inputTargetHeadroom") } set { set(newValue, "inputTargetHeadroom") } }
  public var strands: Float { get { number("inputStrands") } set { set(newValue, "inputStrands") } }
  public var periodicity: Float { get { number("inputPeriodicity") } set { set(newValue, "inputPeriodicity") } }
  public var zoom: Float { get { number("inputZoom") } set { set(newValue, "inputZoom") } }
  public var scaleFactor: Float { get { number("inputScaleFactor") } set { set(newValue, "inputScaleFactor") } }
  public var padding: Float { get { number("inputPadding") } set { set(newValue, "inputPadding") } }
  public var fontSize: Float { get { number("inputFontSize") } set { set(newValue, "inputFontSize") } }
  public var layers: Float { get { number("inputLayers") } set { set(newValue, "inputLayers") } }
  public var compactStyle: Float { get { number("inputCompactStyle") } set { set(newValue, "inputCompactStyle") } }
  public var minWidth: Float { get { number("inputMinWidth") } set { set(newValue, "inputMinWidth") } }
  public var maxWidth: Float { get { number("inputMaxWidth") } set { set(newValue, "inputMaxWidth") } }
  public var minHeight: Float { get { number("inputMinHeight") } set { set(newValue, "inputMinHeight") } }
  public var maxHeight: Float { get { number("inputMaxHeight") } set { set(newValue, "inputMaxHeight") } }
  public var dataColumns: Float { get { number("inputDataColumns") } set { set(newValue, "inputDataColumns") } }
  public var rows: Float { get { number("inputRows") } set { set(newValue, "inputRows") } }
  public var preferredAspectRatio: Float { get { number("inputPreferredAspectRatio") } set { set(newValue, "inputPreferredAspectRatio") } }
  public var compactionMode: Float { get { number("inputCompactionMode") } set { set(newValue, "inputCompactionMode") } }
  public var alwaysSpecifyCompaction: Float { get { number("inputAlwaysSpecifyCompaction") } set { set(newValue, "inputAlwaysSpecifyCompaction") } }
  public var centerSpaceSize: Float { get { number("inputCenterSpaceSize") } set { set(newValue, "inputCenterSpaceSize") } }
  public var focalLength: Float { get { number("inputFocalLength") } set { set(newValue, "inputFocalLength") } }
  public var pitch: Float { get { number("inputPitch") } set { set(newValue, "inputPitch") } }
  public var yaw: Float { get { number("inputYaw") } set { set(newValue, "inputYaw") } }
  public var roll: Float { get { number("inputRoll") } set { set(newValue, "inputRoll") } }
  public var maximumDistance: Float { get { number("inputMaximumDistance") } set { set(newValue, "inputMaximumDistance") } }
  public var insetPoint0: CGPoint { get { point("inputInsetPoint0") } set { set(CIVector(cgPoint: newValue), "inputInsetPoint0") } }
  public var insetPoint1: CGPoint { get { point("inputInsetPoint1") } set { set(CIVector(cgPoint: newValue), "inputInsetPoint1") } }
  public var preferredDynamicRange: CIDynamicRangeOption? { get { value(forKey: "inputPreferredDynamicRange") as? CIDynamicRangeOption } set { set(newValue, "inputPreferredDynamicRange") } }
  public var barcodeDescriptor: CIBarcodeDescriptor { get { value(forKey: "inputBarcodeDescriptor") as? CIBarcodeDescriptor ?? CIBarcodeDescriptor() } set { set(newValue, "inputBarcodeDescriptor") } }
  public var mesh: [Any] { get { value(forKey: "inputMesh") as? [Any] ?? [] } set { set(newValue, "inputMesh") } }
  public var roundedMarkers: Int { get { Int(number("inputRoundedMarkers")) } set { set(newValue, "inputRoundedMarkers") } }
  public var roundedData: Bool { get { number("inputRoundedData") != 0 } set { set(newValue, "inputRoundedData") } }
  public var fontName: String { get { value(forKey: "inputFontName") as? String ?? "" } set { set(newValue, "inputFontName") } }
  @_implements(CITextImageGenerator, text) public var _plainText: String { get { value(forKey: "inputText") as? String ?? "" } set { set(newValue, "inputText") } }
  @_implements(CIAttributedTextImageGenerator, text) public var _richText: NSAttributedString { get { value(forKey: "inputText") as? NSAttributedString ?? NSAttributedString(string: "") } set { set(newValue, "inputText") } }
  @_implements(CIAztecCodeGenerator, correctionLevel) public var _aztecLevel: Float { get { number("inputCorrectionLevel") } set { set(newValue, "inputCorrectionLevel") } }
  @_implements(CIPDF417BarcodeGenerator, correctionLevel) public var _pdf417Level: Float { get { number("inputCorrectionLevel") } set { set(newValue, "inputCorrectionLevel") } }
}
extension CIFilter {
  public class func depthToDisparity() -> any CIFilter & CIDepthToDisparity { typed("CIDepthToDisparity") }
  public class func disparityToDepth() -> any CIFilter & CIDisparityToDepth { typed("CIDisparityToDepth") }
  public class func droste() -> any CIFilter & CIDroste { typed("CIDroste") }
  public class func attributedTextImageGenerator() -> any CIFilter & CIAttributedTextImageGenerator { typed("CIAttributedTextImageGenerator") }
  public class func aztecCodeGenerator() -> any CIFilter & CIAztecCodeGenerator { typed("CIAztecCodeGenerator") }
  public class func barcodeGenerator() -> any CIFilter & CIBarcodeGenerator { typed("CIBarcodeGenerator") }
  public class func pdf417BarcodeGenerator() -> any CIFilter & CIPDF417BarcodeGenerator { typed("CIPDF417BarcodeGenerator") }
  public class func textImageGenerator() -> any CIFilter & CITextImageGenerator { typed("CITextImageGenerator") }
  public class func keystoneCorrectionCombined() -> any CIFilter & CIKeystoneCorrectionCombined { typed("CIKeystoneCorrectionCombined") }
  public class func keystoneCorrectionHorizontal() -> any CIFilter & CIKeystoneCorrectionHorizontal { typed("CIKeystoneCorrectionHorizontal") }
  public class func keystoneCorrectionVertical() -> any CIFilter & CIKeystoneCorrectionVertical { typed("CIKeystoneCorrectionVertical") }
  public class func perspectiveRotate() -> any CIFilter & CIPerspectiveRotate { typed("CIPerspectiveRotate") }
  public class func areaBoundsRed() -> any CIFilter & CIAreaBoundsRed { typed("CIAreaBoundsRed") }
  public class func maximumScaleTransform() -> any CIFilter & CIMaximumScaleTransform { typed("CIMaximumScaleTransform") }
  public class func toneMapHeadroom() -> any CIFilter & CIToneMapHeadroom { typed("CIToneMapHeadroom") }
  public class func distanceGradientFromRedMask() -> any CIFilter & CIDistanceGradientFromRedMask { typed("CIDistanceGradientFromRedMask") }
  public class func roundedQRCodeGenerator() -> any CIFilter & CIRoundedQRCodeGenerator { typed("CIRoundedQRCodeGenerator") }
  public class func signedDistanceGradientFromRedMask() -> any CIFilter & CISignedDistanceGradientFromRedMask { typed("CISignedDistanceGradientFromRedMask") }
  public class func systemToneMap() -> any CIFilter & CISystemToneMap { typed("CISystemToneMap") }
  public class func meshGenerator() -> any CIFilter & CIMeshGenerator { typed("CIMeshGenerator") }
}

// Some filters have a property of the same name with another type: `text`, `size`, `correctionLevel`. Objective-C finds it by the
// name alone, so these filters get a class of their own.
#if SIM_OBJC_RUNTIME
private final class TextFilter: CITypedFilter, @unchecked Sendable {}
private final class CropFilter: CITypedFilter, @unchecked Sendable {}
private final class LevelFilter: CITypedFilter, @unchecked Sendable {}
private func add(_ type: AnyClass, _ name: String, _ work: Any, _ types: String) { class_replaceMethod(type, NSSelectorFromString(name), imp_implementationWithBlock(work), types) }
private let ready: Void = {
  add(TextFilter.self, "text", { ($0 as! CIFilter).value(forKey: "inputText") as AnyObject } as @convention(block) (AnyObject) -> AnyObject, "@16@0:8")
  add(TextFilter.self, "setText:", { ($0 as! CIFilter).setValue($1, forKey: "inputText") } as @convention(block) (AnyObject, AnyObject) -> Void, "v24@0:8@16")
  add(CropFilter.self, "size", { ($0 as! CITypedFilter)._stretchSize } as @convention(block) (AnyObject) -> CGPoint, "{CGPoint=dd}16@0:8")
  add(CropFilter.self, "setSize:", { ($0 as! CITypedFilter)._stretchSize = $1 } as @convention(block) (AnyObject, CGPoint) -> Void, "v32@0:8{CGPoint=dd}16")
  add(LevelFilter.self, "correctionLevel", { ($0 as! CITypedFilter)._aztecLevel } as @convention(block) (AnyObject) -> Float, "f16@0:8")
  add(LevelFilter.self, "setCorrectionLevel:", { ($0 as! CITypedFilter)._aztecLevel = $1 } as @convention(block) (AnyObject, Float) -> Void, "v20@0:8f16")
}()
func made(_ name: String, _ recipe: Recipe) -> CITypedFilter {
  _ = ready
  switch name {
  case "CITextImageGenerator", "CIAttributedTextImageGenerator": return TextFilter(name: name, recipe: recipe)
  case "CIStretchCrop": return CropFilter(name: name, recipe: recipe)
  case "CIAztecCodeGenerator", "CIPDF417BarcodeGenerator": return LevelFilter(name: name, recipe: recipe)
  default: return CITypedFilter(name: name, recipe: recipe)
  }
}
#else
func made(_ name: String, _ recipe: Recipe) -> CITypedFilter { CITypedFilter(name: name, recipe: recipe) }
#endif
