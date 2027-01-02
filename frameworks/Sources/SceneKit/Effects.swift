@_implementationOnly import CBullet
import CoreGraphics
import Dispatch
import Foundation
import Metal
import QuartzCore
import simd

/// What a camera does with the finished picture: depth of field, bloom, exposure, and the mixing of its colors.
struct Effects {
  struct Values { var tone = SIMD4<Float>(1, 0, 0, 0), grade = SIMD4<Float>(1, 0, 0, 0), fringe = SIMD4<Float>.zero, focus = SIMD4<Float>.zero, lens = SIMD4<Float>.zero, size = SIMD4<Float>.zero }
  let focused: Bool
  private var values = Values()
  private var adapts = false, speeds: (Float, Float) = (0.4, 0.6)
  private let bloom: (strength: Float, from: Float, radius: Float, times: Int, spread: Float)?, table: (any MTLTexture)?

  /// Nil for a camera that leaves the picture alone.
  init?(_ c: SCNCamera, _ width: Int, _ height: Int, projection: simd_float4x4, _ canvas: Canvas) {
    func f(_ v: CGFloat) -> Float { Float(v) }
    let (w, h) = (Float(width), Float(height)); values.size = SIMD4(w, h, 1 / w, 1 / h)
    let strip = c.colorGrading.contents == nil ? nil : c.colorGrading.texture?.picture, colored = c.seen("saturation") != 1 || c.seen("contrast") != 0 || strip != nil
    focused = c.wantsDepthOfField && c.seen("fStop") > 0; guard c.wantsHDR || focused || colored else { return nil }
    if focused {
      // A lens of real size, with a scene in meters
      let focal = f(c.sensorHeight) / 2 * projection.columns.1.y / 1000, focus = max(c.seen("focusDistance"), focal * 1.01), open = focal / c.seen("fStop"), blur = open * focal / (focus - focal) / (f(c.sensorHeight) / 1000) * h / 2
      // Fitted to pictures of 100 to 1600 pixels: larger ones are blurred less than in proportion.
      values.focus = SIMD4(blur * 0.7 * 13 / h.squareRoot(), focus, 1.9 + h * 0.0165, Float(min(max(c.focalBlurSampleCount, 4), 128)))
      let p = projection   // the depth is (z * p22 + p32) / (z * p23 + p33)
      values.lens = p.columns.2.w == 0 ? SIMD4(p.columns.3.z / p.columns.2.z, -1 / p.columns.2.z, 1, 0) : SIMD4(-p.columns.3.z, -p.columns.2.z, 0, 0)
    }
    values.grade = SIMD4(c.seen("saturation"), c.seen("contrast"), 0, 1); table = strip.flatMap { $0.width == $0.height * $0.height ? $0 : nil }
    if let table { values.fringe.w = Float(table.height) } else if strip != nil { Missing.tell("a table for color grading has to be a strip of squares, as wide as its height times itself.") }
    adapts = c.wantsHDR && c.wantsExposureAdaptation; guard c.wantsHDR else { bloom = nil; return }
    if adapts { speeds = (Float(c.exposureAdaptationBrighteningSpeedFactor), Float(c.exposureAdaptationDarkeningSpeedFactor)) }
    let light = log2(max(c.seen("averageGray"), 1e-4) / (adapts ? canvas.light : 0.18)) + c.seen("exposureOffset")
    values.tone = SIMD4(pow(2, max(c.seen("minimumExposure"), min(c.seen("maximumExposure"), light))), 1 / max(c.seen("whitePoint") * c.seen("whitePoint"), 1e-6), 1, 0)
    values.grade.z = c.seen("vignettingIntensity"); values.grade.w = c.seen("vignettingPower"); values.fringe.x = c.seen("colorFringeStrength"); values.fringe.y = c.seen("colorFringeIntensity")
    bloom = c.seen("bloomIntensity") > 0 && c.seen("bloomBlurRadius") > 0 ? (c.seen("bloomIntensity"), c.seen("bloomThreshold"), c.seen("bloomBlurRadius"), max(1, c.bloomIterationCount), c.seen("bloomIterationSpread")) : nil
  }

  /// The eye gets used to how bright the picture is, a little with each frame. Called when the picture is there.
  func adapt(_ canvas: Canvas) {
    guard adapts, let t = canvas.texture("seen", .rgba16Float, 16, 16) else { return }
    var row = [SIMD4<Float>](repeating: .zero, count: 16), sum: Float = 0
    for y in 0..<16 { _simRow(t, level: 0, x: 0, y: y, &row, 16, write: false); for c in row { sum += max(0, min(1, simd_dot(c.xyz, SIMD3(0.2126, 0.7152, 0.0722)))) } }
    let now = CACurrentMediaTime(), step = Float(canvas.adapted == 0 ? 1.0 / 60 : min(1.0 / 60, now - canvas.adapted)), light = sum / 256   // never more than a sixtieth of a second for each picture, as measured
    ; canvas.adapted = now
    canvas.light += (light - canvas.light) * (1 - exp(-step * (light > canvas.light ? speeds.1 : speeds.0))); if abs(light - canvas.light) > canvas.light * 0.02 { Changes.again() }
  }

  func run(_ buffer: any MTLCommandBuffer, _ canvas: Canvas, _ picture: any MTLTexture, _ depths: (any MTLTexture)?, to end: any MTLTexture) {
    var values = values, picture = picture
    func pass(_ name: String, _ to: any MTLTexture, _ from: [(any MTLTexture)?], adds: Bool = false, _ set: (any MTLRenderCommandEncoder) -> Void) {
      let p = MTLRenderPassDescriptor(), c = p.colorAttachments[0]!; c.texture = to; c.loadAction = adds ? .load : .dontCare; c.storeAction = .store
      guard let way = Drawing.pipeline(Way(vertex: "scn_sky_vertex", fragment: name, blend: adds ? .add : nil, color: to.pixelFormat, modifiers: nil)), let e = buffer.makeRenderCommandEncoder(descriptor: p) else { return }
      e.setRenderPipelineState(way); set(e); for (i, t) in from.enumerated() { e.setFragmentTexture(t, index: i) }
      e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3); e.endEncoding()
    }
    func all(_ e: any MTLRenderCommandEncoder) { e.setFragmentBytes(&values, length: MemoryLayout<Values>.stride, index: 0) }
    let w = picture.width, h = picture.height, half = (max(1, w / 2), max(1, h / 2))
    if focused, let depths, let far = canvas.texture("far", .rgba16Float, half.0, half.1), let soft = canvas.texture("soft", .rgba16Float, half.0, half.1), let sharp = canvas.texture("focused", .rgba16Float, w, h) {
      let n = Int(values.focus.w); var spots = (0..<n).map { i -> SIMD4<Float> in let r = ((Float(i) + 0.5) / Float(n)).squareRoot(), a = Float(i) * 2.3999632; return SIMD4(cos(a) * r, sin(a) * r, r, 0) }
      pass("scn_far", far, [picture, depths], all)
      pass("scn_gather", soft, [far]) { e in all(e); e.setFragmentBytes(&spots, length: n * 16, index: 1) }
      pass("scn_near", sharp, [picture, soft, depths], all); picture = sharp
    }
    if adapts, let small = canvas.texture("seen", .rgba16Float, 16, 16) { pass("scn_small", small, [picture]) { _ in } }
    if finish(buffer, canvas, picture, end) { return }
    var glow: (any MTLTexture)?
    if let bloom, let bright = canvas.texture("bright", .rgba16Float, half.0, half.1), let side = canvas.texture("side", .rgba16Float, half.0, half.1), let sum = canvas.texture("glow", .rgba16Float, half.0, half.1) {
      var from = SIMD4<Float>(bloom.from, 0, 0, 0); pass("scn_bright", bright, [picture]) { $0.setFragmentBytes(&from, length: 16, index: 0) }
      // Each round adds a wider light.
      for i in 0..<bloom.times {
        let sigma = Effects.sigma(i, bloom.radius), share = Effects.share(i, bloom.spread)
        for (across, way) in [(true, SIMD2<Float>(1 / Float(half.0), 0)), (false, SIMD2(0, 1 / Float(half.1)))] {
          var taps = Effects.taps(sigma, way); if !across { taps = taps.map { SIMD4($0.x, $0.y, $0.z * share, 0) } }; var count = SIMD4<Int32>(Int32(taps.count), 0, 0, 0)
          pass("scn_blur", across ? side : sum, [across ? bright : side], adds: !across && i > 0) { e in e.setFragmentBytes(&taps, length: taps.count * 16, index: 0); e.setFragmentBytes(&count, length: 16, index: 1) }
        }
      }
      values.tone.w = bloom.strength; glow = sum
    }
    pass("scn_finish", end, [picture, glow ?? picture, table ?? picture], all)
  }
  private static func sigma(_ i: Int, _ radius: Float) -> Float { max(radius * (i == 0 ? 1 : i == 1 ? 1.25 : pow(2, Float(i - 1))) / 2, 0.3) }
  private static func share(_ i: Int, _ spread: Float) -> Float { i < 2 ? 1 : pow(1 + spread, Float(i - 1)) }
  /// The usual effects without shaders, many times as fast: bloom, the curve of brightness, saturation and contrast
  private func finish(_ buffer: any MTLCommandBuffer, _ canvas: Canvas, _ picture: any MTLTexture, _ end: any MTLTexture) -> Bool {
    guard scn_pictures_fit(), values.fringe.x <= 0, values.fringe.w <= 0, values.grade.z <= 0 || values.grade.w == 0, picture.pixelFormat == .rgba16Float, end.pixelFormat == .rgba8Unorm_srgb, picture.width == end.width, picture.height == end.height,
          let from = _simMemory(picture), let to = _simMemory(end) else { return false }
    let w = picture.width, h = picture.height, hw = max(1, w / 2), hh = max(1, h / 2), rounds = bloom?.times ?? 0, row = (hw + 3) & ~3, n = 63
    var shares: [Float] = [], reach: [Int32] = [], parts: [Float] = []
    for i in 0..<rounds {
      let sigma = Effects.sigma(i, bloom!.radius), far = max(2, min(32, Int((sigma * 3).rounded(.up)) + 1)), one = (0...n).map { $0 > far ? 0 : exp(-Float($0 * $0) / (2 * sigma * sigma)) }, all = one[0] + 2 * one[1...].reduce(0, +)
      shares += one.map { $0 / all }; reach.append(Int32(far)); parts.append(Effects.share(i, bloom!.spread))
    }
    nonisolated(unsafe) let sides = rounds > 0 ? canvas.floats(rounds * hh * row * 4) : nil, values = values, bloom = bloom
    _simRun(buffer) { [shares, reach, parts] in
      shares.withUnsafeBufferPointer { shares in reach.withUnsafeBufferPointer { reach in parts.withUnsafeBufferPointer { parts in
        nonisolated(unsafe) let all = ScnFinish(picture: UnsafePointer(from.bytes.assumingMemoryBound(to: UInt8.self)), out: to.bytes.assumingMemoryBound(to: UInt8.self), stride: Int64(from.stride), outStride: Int64(to.stride), width: Int32(w), height: Int32(h), halfWidth: Int32(hw), halfHeight: Int32(hh), rounds: Int32(rounds), rowFloats: Int32(row * 4),
                            shares: shares.baseAddress, parts: parts.baseAddress, reach: reach.baseAddress, sides: sides, threshold: bloom?.from ?? 0, strength: bloom?.strength ?? 0, exposure: values.tone.x, white: values.tone.y, saturation: values.grade.x, contrast: values.grade.y, curve: values.tone.z > 0)
        if rounds > 0 { Effects.rows(hh) { a, b in withUnsafePointer(to: all) { scn_bloom_rows($0, a, b) } } }
        Effects.rows(h) { a, b in withUnsafePointer(to: all) { scn_finish_rows($0, a, b) } }
      } } }
    }
    return true
  }
  /// Rows of a picture, some at a time on every core
  static func rows(_ n: Int, _ work: @escaping @Sendable (Int32, Int32) -> Void) {
    DispatchQueue.concurrentPerform(iterations: (n + 63) / 64) { work(Int32($0 * 64), Int32(min(n, $0 * 64 + 64))) }
  }
  /// A soft blur's places and shares, two pixels at a time
  private static func taps(_ sigma: Float, _ way: SIMD2<Float>) -> [SIMD4<Float>] {
    func share(_ i: Int) -> Float { exp(-Float(i * i) / (2 * sigma * sigma)) }
    let n = max(1, min(31, Int((sigma * 3).rounded(.up)))); var out = [SIMD4<Float>(0, 0, share(0), 0)]
    for i in stride(from: 1, through: n, by: 2) { let a = share(i), b = share(i + 1), at = way * (Float(i) + b / max(a + b, 1e-12)); out.append(SIMD4(at.x, at.y, a + b, 0)); out.append(SIMD4(-at.x, -at.y, a + b, 0)) }
    let all = out.reduce(0) { $0 + $1.z }; return out.map { SIMD4($0.x, $0.y, $0.z / all, 0) }
  }
}
