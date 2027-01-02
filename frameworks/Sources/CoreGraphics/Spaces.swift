import Foundation

// What the numbers of a color space mean: a curve for each component and a matrix to CIE XYZ, lit by D50 as in ICC profiles.
// Device spaces count as sRGB. Gray and CMYK keep the simple conversions of Color.swift, since a real press profile is a large table.

struct SpaceDefinition: Hashable, Sendable, Codable {
  enum Curve: Hashable, Sendable, Codable {
    case linear, gamma(Double), srgb, video, pq, hlg
    /// ICC's most general formula: (a·x + b)^g + e from d on, and c·x + f below
    case formula(g: Double, a: Double, b: Double, c: Double, d: Double, e: Double, f: Double)
    case table([Double])

    /// To light. Values below zero mirror those above, as in Apple's extended spaces.
    func light(_ x: Double) -> Double {
      if x < 0 { return -light(-x) }
      switch self {
      case .linear: return x
      case .gamma(let g): return pow(x, g)
      case .srgb: return x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4)
      case .video: return x < 0.081 ? x / 4.5 : pow((x + 0.099) / 1.099, 1 / 0.45)
      case .pq:  // 1 is the white of ordinary pictures, 203 of 10,000 candelas
        let p = pow(x, 1 / 78.84375), top = max(p - 0.8359375, 0)
        return pow(top / (18.8515625 - 18.6875 * p), 1 / 0.1593017578125) * 10000 / 203
      case .hlg:
        let scene = x <= 0.5 ? x * x / 3 : (exp((x - 0.55991073) / 0.17883277) + 0.28466892) / 12
        return pow(scene, 1.2) * 1000 / 203
      case .formula(let g, let a, let b, let c, let d, let e, let f): return x >= d ? pow(max(a * x + b, 0), g) + e : c * x + f
      case .table(let t):
        let at = min(x, 1) * Double(t.count - 1), i = min(Int(at), t.count - 2)
        return t[i] + (t[i + 1] - t[i]) * (at - Double(i))
      }
    }
    func value(_ y: Double) -> Double {
      if y < 0 { return -value(-y) }
      switch self {
      case .linear: return y
      case .gamma(let g): return pow(y, 1 / g)
      case .srgb: return y <= 0.0031308 ? y * 12.92 : 1.055 * pow(y, 1 / 2.4) - 0.055
      case .video: return y < 0.018 ? y * 4.5 : 1.099 * pow(y, 0.45) - 0.099
      case .pq:
        let p = pow(y * 203 / 10000, 0.1593017578125)
        return pow((0.8359375 + 18.8515625 * p) / (1 + 18.6875 * p), 78.84375)
      case .hlg:
        let scene = pow(y * 203 / 1000, 1 / 1.2)
        return scene <= 1.0 / 12 ? sqrt(3 * scene) : 0.17883277 * log(12 * scene - 0.28466892) + 0.55991073
      case .formula(let g, let a, let b, let c, let d, let e, let f):
        if y < pow(max(a * d + b, 0), g) + e { return c == 0 ? 0 : (y - f) / c }
        return a == 0 ? 0 : (pow(max(y - e, 0), 1 / g) - b) / a
      case .table(let t):  // rises, so halving finds the place
        var low = 0, high = t.count - 1
        while high - low > 1 { let middle = (low + high) / 2; if t[middle] <= y { low = middle } else { high = middle } }
        let step = t[high] - t[low]
        return min(max((Double(low) + (step > 0 ? (y - t[low]) / step : 0)) / Double(t.count - 1), 0), 1)
      }
    }
  }
  enum Kind: Hashable, Sendable, Codable { case rgb, gray, xyz, lab([Double]) }  // Lab holds the range of a and b

  var kind = Kind.rgb
  var curves: [Curve]
  var toXYZ: Matrix  // D50
  /// Keeps values outside 0 to 1
  var isExtended = false

  /// XYZ of a white from its place on the color chart
  static func white(_ x: Double, _ y: Double) -> [Double] { [x / y, 1, (1 - x - y) / y] }
  static let d50 = [0.9642, 1, 0.8249], d65 = white(0.3127, 0.3290)

  init(_ curve: Curve, _ primaries: [Double], white: [Double] = SpaceDefinition.d65, isExtended: Bool = false) {
    let columns = (0..<3).map { Self.white(primaries[$0 * 2], primaries[$0 * 2 + 1]) }
    let m = Matrix((0..<3).flatMap { row in columns.map { $0[row] } })
    let scale = m.inverse!.times(white)
    curves = [curve, curve, curve]; self.isExtended = isExtended
    toXYZ = Matrix.adapting(white).times(Matrix((0..<9).map { m.v[$0] * scale[$0 % 3] }))
  }
  init(kind: Kind, curves: [Curve], toXYZ: Matrix) { (self.kind, self.curves, self.toXYZ) = (kind, curves, toXYZ) }

  func xyz(_ v: [Double]) -> [Double] {
    switch kind {
    case .rgb: return toXYZ.times([curves[0].light(v[0]), curves[1].light(v[1]), curves[2].light(v[2])])
    case .gray: let y = curves[0].light(v[0]); return Self.d50.map { $0 * y }
    case .xyz: return toXYZ.times(Array(v[0..<3]))
    case .lab:
      let y = (v[0] + 16) / 116, all = [y + v[1] / 500, y, y - v[2] / 200]
      return zip(all, Self.d50).map { f, w in w * (f > 6.0 / 29 ? f * f * f : (f - 4.0 / 29) * 108 / 841) }
    }
  }
  func values(_ xyz: [Double]) -> [Double] {
    switch kind {
    case .rgb:
      let light = toXYZ.inverse?.times(xyz) ?? [0, 0, 0]
      return (0..<3).map { let x = curves[$0].value(light[$0]); return isExtended ? x : min(max(x, 0), 1) }
    case .gray: return [min(max(curves[0].value(xyz[1]), 0), 1)]
    case .xyz: return toXYZ.inverse?.times(xyz) ?? xyz
    case .lab(let range):
      let f = zip(xyz, Self.d50).map { x, w in let t = x / w; return t > 216.0 / 24389 ? cbrt(t) : t * 841 / 108 + 4.0 / 29 }
      return [min(max(116 * f[1] - 16, 0), 100), min(max(500 * (f[0] - f[1]), range[0]), range[1]), min(max(200 * (f[1] - f[2]), range[2]), range[3])]
    }
  }

  // MARK: Named spaces

  private static let rec709 = [0.64, 0.33, 0.30, 0.60, 0.15, 0.06], p3 = [0.680, 0.320, 0.265, 0.690, 0.150, 0.060], rec2020 = [0.708, 0.292, 0.170, 0.797, 0.131, 0.046]
  static let srgb = SpaceDefinition(.srgb, rec709)
  static let named: [String: SpaceDefinition] = {
    let gray = Matrix([1, 0, 0, 0, 1, 0, 0, 0, 1])
    var all: [String: SpaceDefinition] = [
      "DeviceRGB": srgb, "SRGB": srgb, "ExtendedSRGB": .init(.srgb, rec709, isExtended: true), "LinearSRGB": .init(.linear, rec709), "ExtendedLinearSRGB": .init(.linear, rec709, isExtended: true),
      "GenericRGB": .init(.gamma(1.8), [0.63, 0.34, 0.295, 0.605, 0.155, 0.077]), "GenericRGBLinear": .init(.linear, [0.63, 0.34, 0.295, 0.605, 0.155, 0.077]),
      "AdobeRGB1998": .init(.gamma(563.0 / 256), [0.64, 0.33, 0.21, 0.71, 0.15, 0.06]),
      "ROMMRGB": .init(.formula(g: 1.8, a: 1, b: 0, c: 1.0 / 16, d: 1.0 / 32, e: 0, f: 0), [0.7347, 0.2653, 0.1596, 0.8404, 0.0366, 0.0001], white: d50),
      "ACESCGLinear": .init(.linear, [0.713, 0.293, 0.165, 0.830, 0.128, 0.044], white: white(0.32168, 0.33767), isExtended: true),
      "DCIP3": .init(.gamma(2.6), p3, white: white(0.314, 0.351)),
      "GenericXYZ": .init(kind: .xyz, curves: [], toXYZ: gray), "GenericLab": .init(kind: .lab([-128, 127, -128, 127]), curves: [], toXYZ: gray),
      "LinearGray": .init(kind: .gray, curves: [.linear], toXYZ: gray), "ExtendedLinearGray": .init(kind: .gray, curves: [.linear], toXYZ: gray),
      "CoreMedia709": .init(.gamma(1.961), rec709), "ITUR_709": .init(.video, rec709), "ITUR_709_PQ": .init(.pq, rec709), "ITUR_709_HLG": .init(.hlg, rec709),
      "ITUR_2020_sRGBGamma": .init(.srgb, rec2020), "ITUR_2020_PQ_EOTF": .init(.pq, rec2020), "ITUR_2100_PQ": .init(.pq, rec2020), "ITUR_2100_HLG": .init(.hlg, rec2020), "DisplayP3_PQ_EOTF": .init(.pq, p3)]
    for (name, primaries, curve) in [("DisplayP3", p3, Curve.srgb), ("ITUR_2020", rec2020, .video)] {
      all[name] = .init(curve, primaries); all["Extended" + name] = .init(curve, primaries, isExtended: true)
      all["Linear" + name] = .init(.linear, primaries); all["ExtendedLinear" + name] = .init(.linear, primaries, isExtended: true)
      all[name + "_PQ"] = .init(.pq, primaries); all[name + "_HLG"] = .init(.hlg, primaries)
    }
    return all
  }()
}

/// Three rows of three
struct Matrix: Hashable, Sendable, Codable {
  var v: [Double]
  init(_ v: [Double]) { self.v = v }
  func times(_ x: [Double]) -> [Double] { (0..<3).map { v[$0 * 3] * x[0] + v[$0 * 3 + 1] * x[1] + v[$0 * 3 + 2] * x[2] } }
  func times(_ m: Matrix) -> Matrix {
    let columns = (0..<3).map { c in times([m.v[c], m.v[c + 3], m.v[c + 6]]) }
    return Matrix((0..<9).map { columns[$0 % 3][$0 / 3] })
  }
  var inverse: Matrix? {
    func minor(_ a: Int, _ b: Int, _ c: Int, _ d: Int) -> Double { v[a] * v[d] - v[b] * v[c] }
    let c = [minor(4, 5, 7, 8), -minor(3, 5, 6, 8), minor(3, 4, 6, 7)], det = v[0] * c[0] + v[1] * c[1] + v[2] * c[2]
    guard abs(det) > 1e-12 else { return nil }
    return Matrix([c[0], -minor(1, 2, 7, 8), minor(1, 2, 4, 5), c[1], minor(0, 2, 6, 8), -minor(0, 2, 3, 5), c[2], -minor(0, 1, 6, 7), minor(0, 1, 3, 4)].map { $0 / det })
  }
  /// How eyes that got used to `white` see things under D50, after Bradford
  static func adapting(_ white: [Double]) -> Matrix {
    let cone = Matrix([0.8951, 0.2664, -0.1614, -0.7502, 1.7135, 0.0367, 0.0389, -0.0685, 1.0296]), from = cone.times(white), to = cone.times(SpaceDefinition.d50)
    return cone.inverse!.times(Matrix([to[0] / from[0], 0, 0, 0, to[1] / from[1], 0, 0, 0, to[2] / from[2]])).times(cone)
  }
}

extension CGColorSpace {
  var definition: SpaceDefinition? { custom ?? SpaceDefinition.named[String(identifier.dropFirst("kCGColorSpace".count))] }

  public convenience init?(calibratedGrayWhitePoint white: UnsafePointer<CGFloat>, blackPoint: UnsafePointer<CGFloat>?, gamma: CGFloat) {
    guard gamma > 0, white[1] == 1 else { return nil }
    self.init(.monochrome, .init(kind: .gray, curves: [.gamma(Double(gamma))], toXYZ: Matrix([1, 0, 0, 0, 1, 0, 0, 0, 1])))
  }
  public convenience init?(calibratedRGBWhitePoint white: UnsafePointer<CGFloat>, blackPoint: UnsafePointer<CGFloat>?, gamma: UnsafePointer<CGFloat>?, matrix: UnsafePointer<CGFloat>?) {
    guard white[1] == 1, white[0] > 0, white[2] > 0 else { return nil }
    // The matrix comes one color after the other: XYZ of red, then of green, then of blue.
    var m = Matrix([1, 0, 0, 0, 1, 0, 0, 0, 1])
    if let matrix { for i in 0..<9 { m.v[i] = Double(matrix[i % 3 * 3 + i / 3]) } }
    let curves: [SpaceDefinition.Curve] = (0..<3).map { i in .gamma(gamma.map { Double($0[i]) } ?? 1) }
    self.init(.rgb, .init(kind: .rgb, curves: curves, toXYZ: Matrix.adapting((0..<3).map { Double(white[$0]) }).times(m)))
  }
  public convenience init?(labWhitePoint white: UnsafePointer<CGFloat>, blackPoint: UnsafePointer<CGFloat>?, range: UnsafePointer<CGFloat>?) {
    guard white[1] == 1 else { return nil }
    self.init(.lab, .init(kind: .lab(range.map { r in (0..<4).map { Double(r[$0]) } } ?? [-100, 100, -100, 100]), curves: [], toXYZ: Matrix([1, 0, 0, 0, 1, 0, 0, 0, 1])))
  }

  // MARK: ICC profiles

  /// Profiles made of curves and a matrix, as displays and cameras have. Tables for print count as plain CMYK, and others return nil.
  public convenience init?(iccData: CFTypeRef) {
    guard let data = (iccData as? NSData).map({ Data(referencing: $0) }) ?? (iccData as? CGDataProvider)?.data.map({ Data(referencing: $0) }) else { return nil }
    self.init(profile: [UInt8](data))
  }
  convenience init?(profile b: [UInt8]) {
    func word(_ i: Int) -> Int { half(i) << 16 | half(i + 2) }
    func half(_ i: Int) -> Int { i >= 0 && i + 2 <= b.count ? Int(b[i]) << 8 | Int(b[i + 1]) : 0 }
    func text(_ i: Int) -> String { i + 4 <= b.count ? String(decoding: b[i..<i + 4], as: UTF8.self) : "" }
    func fixed(_ i: Int) -> Double { Double(Int32(truncatingIfNeeded: word(i))) / 65536 }
    guard b.count >= 132, text(36) == "acsp" else { return nil }
    var tags: [String: Int] = [:]
    for i in 0..<min(word(128), 200) { tags[text(132 + i * 12)] = word(136 + i * 12) }
    func curve(_ tag: String) -> SpaceDefinition.Curve? {
      guard let at = tags[tag] else { return nil }
      if text(at) == "curv" {
        let count = word(at + 8); guard count <= 65536, at + 12 + count * 2 <= b.count else { return nil }
        return count == 0 ? .linear : count == 1 ? .gamma(Double(half(at + 12)) / 256) : .table((0..<count).map { Double(half(at + 12 + $0 * 2)) / 65535 })
      }
      guard text(at) == "para" else { return nil }
      let p = (0..<7).map { fixed(at + 12 + $0 * 4) }
      switch half(at + 8) {
      case 0: return .gamma(p[0])
      case 1: return p[1] == 0 ? nil : .formula(g: p[0], a: p[1], b: p[2], c: 0, d: -p[2] / p[1], e: 0, f: 0)
      case 2: return p[1] == 0 ? nil : .formula(g: p[0], a: p[1], b: p[2], c: 0, d: -p[2] / p[1], e: p[3], f: p[3])
      case 3: return .formula(g: p[0], a: p[1], b: p[2], c: p[3], d: p[4], e: 0, f: 0)
      case 4: return .formula(g: p[0], a: p[1], b: p[2], c: p[3], d: p[4], e: p[5], f: p[6])
      default: return nil
      }
    }
    switch text(16) {
    case "RGB ":
      guard let r = curve("rTRC"), let g = curve("gTRC"), let bl = curve("bTRC"), let x = tags["rXYZ"], let y = tags["gXYZ"], let z = tags["bXYZ"] else { return nil }
      let m = Matrix((0..<3).flatMap { row in [x, y, z].map { fixed($0 + 8 + row * 4) } })
      guard m.inverse != nil else { return nil }
      self.init(.rgb, .init(kind: .rgb, curves: [r, g, bl], toXYZ: m), icc: b)
    case "GRAY":
      guard let k = curve("kTRC") else { return nil }
      self.init(.monochrome, .init(kind: .gray, curves: [k], toXYZ: Matrix([1, 0, 0, 0, 1, 0, 0, 0, 1])), icc: b)
    case "CMYK": self.init(.cmyk, nil, icc: b)
    default: return nil
    }
  }

  /// The profile that the space was made from, or one of version 4 written here. Lab, XYZ, CMYK and patterns have none.
  public func copyICCData() -> CFData? {
    if let icc { return Data(icc) as NSData }
    let gray = model == .monochrome
    guard gray || model == .rgb else { return nil }
    let d = definition ?? (gray ? SpaceDefinition(kind: .gray, curves: [identifier.contains("Extended") ? .srgb : .gamma(2.2)], toXYZ: Matrix([1, 0, 0, 0, 1, 0, 0, 0, 1])) : .srgb)
    func word(_ n: Int) -> [UInt8] { [24, 16, 8, 0].map { UInt8(truncatingIfNeeded: n >> $0) } }
    func fixed(_ x: Double) -> [UInt8] { word(Int((x * 65536).rounded())) }
    func xyz(_ v: [Double]) -> [UInt8] { Array("XYZ ".utf8) + word(0) + v.flatMap(fixed) }
    func text(_ s: String) -> [UInt8] {
      let letters = s.utf16.flatMap { [UInt8($0 >> 8), UInt8($0 & 255)] }
      return Array("mluc".utf8) + word(0) + word(1) + word(12) + Array("enUS".utf8) + word(letters.count) + word(28) + letters
    }
    func curve(_ c: SpaceDefinition.Curve) -> [UInt8] {
      func formula(_ kind: Int, _ p: [Double]) -> [UInt8] { Array("para".utf8) + word(0) + word(kind << 16) + p.flatMap(fixed) }
      func table(_ t: [Double]) -> [UInt8] {
        Array("curv".utf8) + word(0) + word(t.count) + t.flatMap { x -> [UInt8] in let n = Int((min(max(x, 0), 1) * 65535).rounded()); return [UInt8(n >> 8), UInt8(n & 255)] }
      }
      switch c {
      case .linear: return Array("curv".utf8) + word(0) + word(0)
      case .gamma(let g): return formula(0, [g])
      case .srgb: return formula(3, [2.4, 1 / 1.055, 0.055 / 1.055, 1 / 12.92, 0.04045])
      case .video: return formula(3, [1 / 0.45, 1 / 1.099, 0.099 / 1.099, 1 / 4.5, 0.081])
      case .formula(let g, let a, let b, let c, let d, let e, let f): return formula(4, [g, a, b, c, d, e, f])
      case .table(let t): return table(t)
      case .pq, .hlg: let top = c.light(1); return table((0..<4096).map { c.light(Double($0) / 4095) / top })
      }
    }
    var tags: [(String, [UInt8])] = [("desc", text(["kCGColorSpaceSRGB": "sRGB IEC61966-2.1", "kCGColorSpaceDisplayP3": "Display P3"][identifier] ?? (identifier.isEmpty ? "Custom" : String(identifier.dropFirst("kCGColorSpace".count))))), ("cprt", text("Public domain")), ("wtpt", xyz(SpaceDefinition.d50))]
    if gray { tags.append(("kTRC", curve(d.curves[0]))) } else {
      for (i, name) in ["r", "g", "b"].enumerated() { tags.append((name + "XYZ", xyz([0, 1, 2].map { d.toXYZ.v[$0 * 3 + i] }))) }
      for (i, name) in ["r", "g", "b"].enumerated() { tags.append((name + "TRC", curve(d.curves[i]))) }
    }
    // Equal tags share their bytes.
    var table = word(tags.count), body: [UInt8] = [], places: [[UInt8]: Int] = [:]
    let start = 132 + tags.count * 12
    for (name, bytes) in tags {
      let at = places[bytes] ?? start + body.count
      if places[bytes] == nil { places[bytes] = at; body += bytes; while body.count % 4 != 0 { body.append(0) } }
      table += Array(name.utf8) + word(at) + word(bytes.count)
    }
    var header = word(start + body.count) + word(0) + word(0x0430_0000) + Array("mntr".utf8) + Array((gray ? "GRAY" : "RGB ").utf8) + Array("XYZ ".utf8)
    for n in [2026, 1, 1, 0, 0, 0] { header += [UInt8(n >> 8), UInt8(n & 255)] }
    header += Array("acsp".utf8) + [UInt8](repeating: 0, count: 28) + SpaceDefinition.d50.flatMap(fixed)
    header += [UInt8](repeating: 0, count: 128 - header.count)
    return Data(header + table + body) as NSData
  }
  /// A name, or the bytes of a profile
  public func copyPropertyList() -> CFPropertyList? { icc == nil && custom == nil ? name.map { $0 as CFPropertyList } : copyICCData().map { $0 as CFPropertyList } }
  public convenience init?(propertyListPlist list: CFPropertyList) {
    if let name = list as? NSString { self.init(name: name) } else { self.init(iccData: list as AnyObject) }
  }

  nonisolated(unsafe) public static let genericLab: CFString = "kCGColorSpaceGenericLab", rommrgb: CFString = "kCGColorSpaceROMMRGB", acescgLinear: CFString = "kCGColorSpaceACESCGLinear"
  nonisolated(unsafe) public static let coreMedia709: CFString = "kCGColorSpaceCoreMedia709", itur_709_HLG: CFString = "kCGColorSpaceITUR_709_HLG", itur_709_PQ: CFString = "kCGColorSpaceITUR_709_PQ"
  nonisolated(unsafe) public static let displayP3_HLG: CFString = "kCGColorSpaceDisplayP3_HLG", displayP3_PQ: CFString = "kCGColorSpaceDisplayP3_PQ", displayP3_PQ_EOTF: CFString = "kCGColorSpaceDisplayP3_PQ_EOTF"
  nonisolated(unsafe) public static let itur_2020_HLG: CFString = "kCGColorSpaceITUR_2020_HLG", itur_2020_PQ: CFString = "kCGColorSpaceITUR_2020_PQ", itur_2020_PQ_EOTF: CFString = "kCGColorSpaceITUR_2020_PQ_EOTF"
  nonisolated(unsafe) public static let itur_2020_sRGBGamma: CFString = "kCGColorSpaceITUR_2020_sRGBGamma", linearITUR_2020: CFString = "kCGColorSpaceLinearITUR_2020"
  nonisolated(unsafe) public static let extendedITUR_2020: CFString = "kCGColorSpaceExtendedITUR_2020", extendedLinearITUR_2020: CFString = "kCGColorSpaceExtendedLinearITUR_2020"
  nonisolated(unsafe) public static let itur_2100_HLG: CFString = "kCGColorSpaceITUR_2100_HLG", itur_2100_PQ: CFString = "kCGColorSpaceITUR_2100_PQ"
}

/// Colors of one space in another, for vImage: gray or red, green and blue, and light in between.
public final class _SimColorMapping: @unchecked Sendable {
  /// Tables for values from 0 to 1. The second one goes by the square root of the light, to be exact where it is dark.
  private let toLight: [[Float]], fromLight: [[Float]], matrix: [Float], from: SpaceDefinition, to: SpaceDefinition
  private static let size = 4096
  public let isIdentity: Bool
  public init?(_ source: CGColorSpace, _ target: CGColorSpace) {
    guard let from = source.definition ?? (source.model == .monochrome ? SpaceDefinition(kind: .gray, curves: [.gamma(2.2)], toXYZ: Matrix([1, 0, 0, 0, 1, 0, 0, 0, 1])) : nil), let to = target.definition ?? (target.model == .monochrome ? SpaceDefinition(kind: .gray, curves: [.gamma(2.2)], toXYZ: Matrix([1, 0, 0, 0, 1, 0, 0, 0, 1])) : nil) else { return nil }
    func fits(_ s: SpaceDefinition) -> Bool { s.kind == .rgb || s.kind == .gray }; guard fits(from), fits(to) else { return nil }
    self.from = from; self.to = to; isIdentity = from.kind == to.kind && from.curves == to.curves && from.toXYZ == to.toXYZ
    func three<T>(_ a: [T]) -> [T] { a.count == 3 ? a : [a[0], a[0], a[0]] }; let n = Self.size
    toLight = three(from.curves).map { c in (0...n).map { Float(c.light(Double($0) / Double(n))) } }; fromLight = three(to.curves).map { c in (0...n).map { let r = Double($0) / Double(n); return Float(c.value(r * r)) } }
    // Gray has the light of D50, and gives its Y to all three.
    func toXYZ(_ s: SpaceDefinition) -> Matrix { s.kind == .gray ? Matrix((0..<9).map { SpaceDefinition.d50[$0 / 3] / 3 }) : s.toXYZ }
    let back = to.kind == .gray ? Matrix([0, 1, 0, 0, 1, 0, 0, 1, 0]) : to.toXYZ.inverse ?? Matrix([1, 0, 0, 0, 1, 0, 0, 0, 1]); matrix = back.times(toXYZ(from)).v.map(Float.init)
  }
  @inline(__always) private static func look(_ t: [Float], _ x: Float) -> Float { let at = x * Float(size), i = min(Int(at), size - 1); return t[i] + (t[i + 1] - t[i]) * (at - Float(i)) }
  /// The first number stays, since it is the alpha.
  public func map(_ p: SIMD4<Float>) -> SIMD4<Float> {
    if isIdentity { return p }; var light = SIMD3<Float>(), out = p
    for i in 0..<3 { let x = p[i + 1]; light[i] = x >= 0 && x <= 1 ? Self.look(toLight[i], x) : Float(from.curves[from.curves.count == 3 ? i : 0].light(Double(x))) }
    for i in 0..<3 {
      let y = matrix[i * 3] * light[0] + matrix[i * 3 + 1] * light[1] + matrix[i * 3 + 2] * light[2]
      out[i + 1] = y >= 0 && y <= 1 ? Self.look(fromLight[i], y.squareRoot()) : to.isExtended ? Float(to.curves[to.curves.count == 3 ? i : 0].value(Double(y))) : y < 0 ? 0 : 1
    }
    return out
  }
}
extension CGColorSpace {
  /// For vImage's own primaries and curves: `formula` turns light into values and back.
  public static func _simRGB(primaries: [Double], white: (Double, Double), curve: [Double]) -> CGColorSpace { CGColorSpace(.rgb, SpaceDefinition(.table(curve), primaries, white: SpaceDefinition.white(white.0, white.1))) }
  public static func _simGray(curve: [Double]) -> CGColorSpace { CGColorSpace(.monochrome, SpaceDefinition(kind: .gray, curves: [.table(curve)], toXYZ: Matrix([1, 0, 0, 0, 1, 0, 0, 0, 1]))) }
}
