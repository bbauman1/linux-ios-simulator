import CoreGraphics
import CoreVideo
import Foundation

// What the numbers in a video stand for: how brightness and color were made from red, green and blue, which red, green and blue they are, and
// how they grow with light. Measured on Apple's iOS 18.0 and 27.2 simulators, which agree: a file that says nothing counts as BT.709, except
// one of 640 x 480, which counts as BT.601. Sizes in between that weren't measured: 720 x 480 and others of old television.
struct VideoColors: Sendable, Equatable {
  /// By Core Video's names, nil if the file doesn't say
  var matrix: String?, primaries: String?, transfer: String?
  static let hd = VideoColors(matrix: "ITU_R_709_2", primaries: "ITU_R_709_2", transfer: "ITU_R_709_2")
  private static let matrices = ["bt709": "ITU_R_709_2", "smpte170m": "ITU_R_601_4", "bt470bg": "ITU_R_601_4", "smpte240m": "SMPTE_240M_1995", "bt2020nc": "ITU_R_2020", "bt2020c": "ITU_R_2020"]
  private static let reds = ["bt709": "ITU_R_709_2", "smpte170m": "SMPTE_C", "smpte240m": "SMPTE_C", "bt470bg": "EBU_3213", "bt2020": "ITU_R_2020", "smpte432": "P3_D65", "smpte431": "DCI_P3"]
  private static let curves = ["bt709": "ITU_R_709_2", "smpte170m": "ITU_R_709_2", "smpte240m": "SMPTE_240M_1995", "iec61966-2-1": "IEC_sRGB", "bt2020-10": "ITU_R_2020", "bt2020-12": "ITU_R_2020", "smpte2084": "SMPTE_ST_2084_PQ", "arib-std-b67": "ITU_R_2100_HLG", "linear": "Linear"]

  init(matrix: String? = nil, primaries: String? = nil, transfer: String? = nil) { self.matrix = matrix; self.primaries = primaries; self.transfer = transfer }
  /// ffprobe's description of a stream
  init(_ s: [String: Any]) {
    func name(_ key: String, _ all: [String: String]) -> String? { (s[key] as? String).flatMap { all[$0] } }
    matrix = name("color_space", Self.matrices); primaries = name("color_primaries", Self.reds); transfer = name("color_transfer", Self.curves)
  }
  init(_ b: CVPixelBuffer) {
    func name(_ key: CFString) -> String? { CVBufferCopyAttachment(b, key, nil) as? String }
    matrix = name(kCVImageBufferYCbCrMatrixKey); primaries = name(kCVImageBufferColorPrimariesKey); transfer = name(kCVImageBufferTransferFunctionKey)
  }
  /// With what the file leaves out
  func filled(_ size: CGSize, _ codec: String = "") -> VideoColors {
    let m = matrix ?? (size == CGSize(width: 640, height: 480) || codec == "mjpeg" ? "ITU_R_601_4" : "ITU_R_709_2")
    return VideoColors(matrix: m, primaries: primaries ?? (m == "ITU_R_601_4" ? "SMPTE_C" : m == "ITU_R_2020" ? m : "ITU_R_709_2"), transfer: transfer ?? "ITU_R_709_2")
  }
  /// ffmpeg's name for the matrix
  var name: String { ["ITU_R_601_4": "smpte170m", "SMPTE_240M_1995": "smpte240m", "ITU_R_2020": "bt2020"][matrix ?? ""] ?? "bt709" }
  /// For ffmpeg's `scale`: from this matrix to the same or another. It counts only where one side is stored as brightness and color.
  func scale(to other: VideoColors? = nil) -> String { ":in_color_matrix=\(name):out_color_matrix=\((other ?? self).name)" }
  /// ffmpeg's arguments that note the colors in a file
  var arguments: [String] {
    func first(_ all: [String: String], _ v: String?, _ usual: [String]) -> String? { v.flatMap { v in usual.first { all[$0] == v } ?? all.first { $0.value == v }?.key } }
    var a: [String] = []
    if let m = first(Self.matrices, matrix, ["smpte170m", "bt2020nc"]) { a += ["-colorspace", m] }
    if let p = first(Self.reds, primaries, ["smpte170m"]) { a += ["-color_primaries", p] }
    if let t = first(Self.curves, transfer, ["bt709", "bt2020-10"]) { a += ["-color_trc", t] }
    return a
  }
  func attach(to b: CVPixelBuffer) {
    for (key, v) in [(kCVImageBufferYCbCrMatrixKey, matrix), (kCVImageBufferColorPrimariesKey, primaries), (kCVImageBufferTransferFunctionKey, transfer)] { if let v { CVBufferSetAttachment(b, key, v as CFString, .shouldPropagate) } }
  }
  var facts: [String: AnyObject] {
    var all: [String: AnyObject] = [:]
    for (key, v) in [(kCVImageBufferYCbCrMatrixKey, matrix), (kCVImageBufferColorPrimariesKey, primaries), (kCVImageBufferTransferFunctionKey, transfer)] { if let v { all[key as String] = v as NSString } }
    return all
  }

  // MARK: Pictures
  // A picture from a video keeps the video's color space at Apple, whose curve is a power of 1.961. Pictures are sRGB here, so their numbers change.

  /// Red, green and blue as columns, scaled so that together they are white
  private static func light(_ primaries: String?) -> [[Double]]? {
    let p: [(Double, Double)]
    switch primaries { case "SMPTE_C": p = [(0.63, 0.34), (0.31, 0.595), (0.155, 0.07)]; case "EBU_3213": p = [(0.64, 0.33), (0.29, 0.6), (0.15, 0.06)]; case "P3_D65": p = [(0.68, 0.32), (0.265, 0.69), (0.15, 0.06)]
    case "ITU_R_2020": p = [(0.708, 0.292), (0.17, 0.797), (0.131, 0.046)]; case "ITU_R_709_2": p = [(0.64, 0.33), (0.3, 0.6), (0.15, 0.06)]; default: return nil }
    let a = (0..<3).map { r in p.map { (x, y) in [x / y, 1, (1 - x - y) / y][r] } }, white = [0.3127 / 0.329, 1, (1 - 0.3127 - 0.329) / 0.329]
    let i = inverse(a), k = (0..<3).map { r in (0..<3).reduce(0) { $0 + i[r][$1] * white[$1] } }
    return a.map { row in (0..<3).map { row[$0] * k[$0] } }
  }
  private static func inverse(_ m: [[Double]]) -> [[Double]] {
    func c(_ r: Int, _ s: Int) -> Double { let a = (r + 1) % 3, b = (r + 2) % 3, d = (s + 1) % 3, e = (s + 2) % 3; return m[a][d] * m[b][e] - m[a][e] * m[b][d] }
    let det = (0..<3).reduce(0) { $0 + m[0][$1] * c(0, $1) }
    return (0..<3).map { r in (0..<3).map { c($0, r) / det } }
  }
  /// Changes pixels of four bytes from this color space to sRGB. `red` and `blue` say where those two are.
  func toSRGB(_ p: UnsafeMutablePointer<UInt8>, count: Int, red: Int, blue: Int) {
    guard transfer == nil || transfer == "ITU_R_709_2" || transfer == "SMPTE_240M_1995" || transfer == "ITU_R_2020", let from = Self.light(primaries ?? "ITU_R_709_2"), let srgb = Self.light("ITU_R_709_2") else { return }
    func bent(_ v: Double) -> Double { v <= 0.0031308 ? 12.92 * v : 1.055 * pow(v, 1 / 2.4) - 0.055 }
    if primaries == nil || primaries == "ITU_R_709_2" {
      let table = (0..<256).map { UInt8((bent(pow(Double($0) / 255, 1.961)) * 255).rounded()) }
      table.withUnsafeBufferPointer { t in for i in 0..<count { let q = p + i * 4; q[red] = t[Int(q[red])]; q[1] = t[Int(q[1])]; q[blue] = t[Int(q[blue])] } }
      return
    }
    let back = Self.inverse(srgb), m = (0..<3).map { r in (0..<3).map { c in Float((0..<3).reduce(0) { $0 + back[r][$1] * from[$1][c] }) } }
    let line = (0..<256).map { Float(pow(Double($0) / 255, 1.961)) }, curve = (0...4096).map { UInt8((bent(Double($0) / 4096) * 255).rounded()) }
    let rows = m.map { SIMD3<Float>($0[0], $0[1], $0[2]) }, (r0, r1, r2) = (rows[0], rows[1], rows[2])
    line.withUnsafeBufferPointer { line in curve.withUnsafeBufferPointer { curve in
      for i in 0..<count {
        let q = p + i * 4, v = SIMD3<Float>(line[Int(q[red])], line[Int(q[1])], line[Int(q[blue])])
        func one(_ r: SIMD3<Float>) -> UInt8 { curve[Int(max(0, min(1, (r * v).sum())) * 4096 + 0.5)] }
        q[red] = one(r0); q[1] = one(r1); q[blue] = one(r2)
      }
    } }
  }
}
