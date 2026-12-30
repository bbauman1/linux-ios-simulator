import Foundation
import Metal

// Filters that look for something in a picture: edges, distances, points, and what lies in rows and columns.

private func grayscale(_ s: Pixels, _ j: Job, _ color: SIMD4<Float>) -> [Float] {
  var g = [Float](repeating: 0, count: j.width * j.height)
  for y in 0..<j.height { for x in 0..<j.width { let c = s.at(x + j.x, y + j.y, j.edge); g[y * j.width + x] = j.sourceChannels == 1 ? c.x : bright(c, color) } }
  return g
}
/// Outlines, one pixel wide: a blur, the steepness, only the steepest places across an outline, and weak ones only where they touch strong ones.
public final class MPSImageCanny: MPSUnaryImageKernel {
  public let sigma: Float
  private let color: SIMD4<Float>, kept: UnsafeMutablePointer<Float>
  public var colorTransform: UnsafePointer<Float> { UnsafePointer(kept) }
  public var lowThreshold: Float = 0.2, highThreshold: Float = 0.4, useFastMode = false
  public init(device: any MTLDevice, linearToGrayScaleTransform t: UnsafePointer<Float>, sigma: Float) {
    self.sigma = sigma; color = vector(t); kept = .allocate(capacity: 3); for i in 0..<3 { kept[i] = t[i] }; super.init(device: device)
  }
  public override convenience init(device: any MTLDevice) { self.init(device: device, linearToGrayScaleTransform: [0.299, 0.587, 0.114], sigma: Float(2).squareRoot()) }
  deinit { kept.deallocate() }
  override var reach: (Int, Int) { let r = Int((3 * sigma).rounded(.up)) + 1; return (r, r) }
  override var work: Work {
    let color = color, low = lowThreshold, high = max(lowThreshold, highThreshold), r = max(1, Int((3 * sigma).rounded(.up))), spread = 2 * sigma * sigma
    var bell = (-r...r).map { exp(-Float($0 * $0) / max(spread, 1e-6)) }; let all = bell.reduce(0, +); bell = bell.map { $0 / all }; let weights = bell
    return { s, j in
      let w = j.width, h = j.height; var g = grayscale(s, j, color), t = g
      func at(_ v: [Float], _ x: Int, _ y: Int) -> Float { v[min(max(y, 0), h - 1) * w + min(max(x, 0), w - 1)] }
      for y in 0..<h { for x in 0..<w { var sum: Float = 0; for k in -r...r { sum += weights[k + r] * at(g, x + k, y) }; t[y * w + x] = sum } }
      for y in 0..<h { for x in 0..<w { var sum: Float = 0; for k in -r...r { sum += weights[k + r] * at(t, x, y + k) }; g[y * w + x] = sum } }
      var steep = [Float](repeating: 0, count: w * h), way = [UInt8](repeating: 0, count: w * h)
      for y in 0..<h { for x in 0..<w {
        let across = at(g, x + 1, y - 1) - at(g, x - 1, y - 1) + 2 * (at(g, x + 1, y) - at(g, x - 1, y)) + at(g, x + 1, y + 1) - at(g, x - 1, y + 1)
        let down = at(g, x - 1, y + 1) - at(g, x - 1, y - 1) + 2 * (at(g, x, y + 1) - at(g, x, y - 1)) + at(g, x + 1, y + 1) - at(g, x + 1, y - 1)
        steep[y * w + x] = (across * across + down * down).squareRoot(); let eighth = Int((atan2(down, across) / (.pi / 4)).rounded()); way[y * w + x] = UInt8((eighth + 8) % 8)
      } }
      let steps = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]; var out = Pixels(w, h), next: [Int] = [], weak = [Bool](repeating: false, count: w * h)
      for y in 0..<h { for x in 0..<w {
        let i = y * w + x, v = steep[i], (dx, dy) = steps[Int(way[i])]; guard v >= low else { continue }
        func there(_ a: Int, _ b: Int) -> Float { a >= 0 && b >= 0 && a < w && b < h ? steep[b * w + a] : 0 }
        // Of two that are equally steep, the brighter one stays, as with Apple's.
        guard v >= there(x - dx, y - dy) - v * 1e-5, v > there(x + dx, y + dy) + v * 1e-5 else { continue }
        if v >= high { out.data[i] = .one; next.append(i) } else { weak[i] = true }
      } }
      while let i = next.popLast() {
        for b in max(0, i / w - 1)...min(h - 1, i / w + 1) { for a in max(0, i % w - 1)...min(w - 1, i % w + 1) where weak[b * w + a] { weak[b * w + a] = false; out.data[b * w + a] = .one; next.append(b * w + a) } }
      }
      return out
    }
  }
}
/// How far it is to the closest pixel that isn't 0
public final class MPSImageEuclideanDistanceTransform: MPSUnaryImageKernel {
  /// Only a hint: distances beyond it come out exact too.
  public var searchLimitRadius = Float.greatestFiniteMagnitude
  override var work: Work {
    { s, j in
      // Squared distances along the columns, then the lowest of the parabolas along each row (Felzenszwalb and Huttenlocher)
      let far: Float = 1e12, w = s.width, h = s.height; var d = [Float](repeating: far, count: w * h)
      for x in 0..<w {
        var n = far; for y in 0..<h { n = s.data[y * w + x].x != 0 ? 0 : min(far, n + 1); d[y * w + x] = n }
        n = far; for y in (0..<h).reversed() { n = min(d[y * w + x], n + 1); d[y * w + x] = n }
      }
      var out = Pixels(w, h), at = [Int](repeating: 0, count: w), from = [Float](repeating: 0, count: w + 1)
      for y in 0..<h {
        let f = (0..<w).map { let v = d[y * w + $0]; return v >= far ? Float.infinity : v * v }; var k = -1
        for q in 0..<w where f[q] < .infinity {
          var start = -Float.infinity
          while k >= 0 { let p = at[k]; start = ((f[q] + Float(q * q)) - (f[p] + Float(p * p))) / Float(2 * (q - p)); if start > from[k] { break }; k -= 1; start = -.infinity }
          k += 1; at[k] = q; from[k] = start; from[k + 1] = .infinity
        }
        guard k >= 0 else { for x in 0..<w { out.data[y * w + x] = .init(repeating: Float.greatestFiniteMagnitude) }; continue }
        var i = 0; for x in 0..<w { while from[i + 1] < Float(x) { i += 1 }; let q = at[i]; out.data[y * w + x] = .init(repeating: (Float((x - q) * (x - q)) + f[q]).squareRoot()) }
      }
      return Pixels(j.width, j.height) { out.at($0 + j.x, $1 + j.y, .clamp) }
    }
  }
}

// MARK: Rows and columns

/// One pixel for each row, or for each column
public class MPSImageReduceUnary: MPSUnaryImageKernel {
  public var clipRectSource = MPSRectNoClip
  var rows: Bool { true }
  var start: Float { 0 }
  var step: @Sendable (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float> { { $0 + $1 } }
  var mean: Bool { false }
  fileprivate override init(device: any MTLDevice) { super.init(device: device) }
  override var work: Work {
    let r = clipRectSource, rows = rows, start = SIMD4<Float>(repeating: start), step = step, mean = mean
    return { s, j in
      let x0 = max(0, r.origin.x), y0 = max(0, r.origin.y), w = max(0, min(r.size.width, s.width - x0)), h = max(0, min(r.size.height, s.height - y0)), n = rows ? w : h
      return Pixels(j.width, j.height) { x, y in
        let line = rows ? y + j.y : x + j.x; guard rows ? x == 0 : y == 0, line >= 0, line < (rows ? h : w), n > 0 else { return .zero }
        var v = start; for i in 0..<n { v = step(v, rows ? s.data[(y0 + line) * s.width + x0 + i] : s.data[(y0 + i) * s.width + x0 + line]) }
        return mean ? v / Float(n) : v
      }
    }
  }
}
public final class MPSImageReduceRowSum: MPSImageReduceUnary { public override init(device: any MTLDevice) { super.init(device: device) } }
public final class MPSImageReduceRowMean: MPSImageReduceUnary { public override init(device: any MTLDevice) { super.init(device: device) }; override var mean: Bool { true } }
public final class MPSImageReduceRowMin: MPSImageReduceUnary { public override init(device: any MTLDevice) { super.init(device: device) }; override var start: Float { .infinity }; override var step: @Sendable (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float> { { pointwiseMin($0, $1) } } }
public final class MPSImageReduceRowMax: MPSImageReduceUnary { public override init(device: any MTLDevice) { super.init(device: device) }; override var start: Float { -.infinity }; override var step: @Sendable (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float> { { pointwiseMax($0, $1) } } }
public final class MPSImageReduceColumnSum: MPSImageReduceUnary { public override init(device: any MTLDevice) { super.init(device: device) }; override var rows: Bool { false } }
public final class MPSImageReduceColumnMean: MPSImageReduceUnary { public override init(device: any MTLDevice) { super.init(device: device) }; override var rows: Bool { false }; override var mean: Bool { true } }
public final class MPSImageReduceColumnMin: MPSImageReduceUnary { public override init(device: any MTLDevice) { super.init(device: device) }; override var rows: Bool { false }; override var start: Float { .infinity }; override var step: @Sendable (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float> { { pointwiseMin($0, $1) } } }
public final class MPSImageReduceColumnMax: MPSImageReduceUnary { public override init(device: any MTLDevice) { super.init(device: device) }; override var rows: Bool { false }; override var start: Float { -.infinity }; override var step: @Sendable (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float> { { pointwiseMax($0, $1) } } }

// MARK: Guided filter

/// Smooths a picture, or sharpens a rough mask, along the edges of another one (He, Sun and Tang). First a line is fitted in every window, then each pixel's line is drawn with the guidance. As Apple's do, it doesn't average the lines in between.
public final class MPSImageGuidedFilter: MPSKernel {
  public let kernelDiameter: Int
  public var epsilon: Float = 0, reconstructScale: Float = 1, reconstructOffset: Float = 0
  public init(device: any MTLDevice, kernelDiameter: Int) { precondition(kernelDiameter % 2 == 1, "the diameter must be odd"); self.kernelDiameter = kernelDiameter; super.init(device: device) }
  /// The mean over each window, where the picture's edge goes on outside
  private static func mean(_ s: Pixels, _ r: Int) -> Pixels {
    func rows(_ s: Pixels) -> Pixels {
      var out = Pixels(s.width, s.height); let n = Double(2 * r + 1), w = s.width
      for y in 0..<s.height {
        func at(_ x: Int) -> SIMD4<Double> { SIMD4<Double>(s.data[y * w + min(max(x, 0), w - 1)]) }
        var sum = SIMD4<Double>.zero; for x in -r...r { sum += at(x) }
        for x in 0..<w { out.data[y * w + x] = SIMD4<Float>(sum / n); sum += at(x + r + 1) - at(x - r) }
      }
      return out
    }
    return rows(rows(s).turned).turned
  }
  private static func combine(_ a: Pixels, _ b: Pixels, _ f: @Sendable (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float>) -> Pixels { Pixels(a.width, a.height) { f(a.data[$1 * a.width + $0], b.at($0, $1, .clamp)) } }

  /// The mask is one number for each pixel, the guidance a color: red, green and blue of the result are the slopes, alpha the height.
  public func encodeRegression(to b: any MTLCommandBuffer, sourceTexture: any MTLTexture, guidanceTexture: any MTLTexture, weightsTexture: (any MTLTexture)?, destinationCoefficientsTexture: any MTLTexture) {
    let r = kernelDiameter / 2, e = epsilon; nonisolated(unsafe) let p = sourceTexture, i = guidanceTexture, w = weightsTexture, to = destinationCoefficientsTexture
    _simRun(b) {
      let guide = Pixels(i), mask = Pixels(p), single = channels(i.pixelFormat) == 1, weight = w.map { Pixels($0) }
      let k = Pixels(guide.width, guide.height) { weight?.at($0, $1, .clamp).x ?? 1 == 0 ? .init(repeating: 1e-6) : .init(repeating: weight?.at($0, $1, .clamp).x ?? 1) }, all = Self.mean(k, r)
      func average(_ f: @escaping @Sendable (SIMD4<Float>, Float) -> SIMD4<Float>) -> Pixels {
        let m = Self.mean(Pixels(guide.width, guide.height) { x, y in var c = guide.data[y * guide.width + x]; if single { c = .init(c.x, 0, 0, 0) }; return f(c, mask.at(x, y, .clamp).x) * k.data[y * guide.width + x] }, r)
        return Self.combine(m, all) { $0 / $1 }
      }
      let first = average { c, v in .init(c.x, c.y, c.z, v) }, with = average { c, v in c * v }, squares = average { c, _ in c * c }, mixed = average { c, _ in .init(c.x * c.y, c.x * c.z, c.y * c.z, 0) }
      let lines = Pixels(guide.width, guide.height) { x, y in
        let n = y * guide.width + x, m = first.data[n], v = with.data[n] - m * m.w, q = squares.data[n] - m * m, o = mixed.data[n]
        let xx = q.x + e, yy = q.y + e, zz = q.z + e, xy = o.x - m.x * m.y, xz = o.y - m.x * m.z, yz = o.z - m.y * m.z
        if single { let a = xx > 0 ? v.x / xx : 0; return .init(a, 0, 0, m.w - a * m.x) }
        // The slopes solve three equations.
        let c0 = yy * zz - yz * yz, c1 = xz * yz - xy * zz, c2 = xy * yz - xz * yy, det = xx * c0 + xy * c1 + xz * c2; guard abs(det) > 1e-20 else { return .init(0, 0, 0, m.w) }
        let a = SIMD4<Float>(c0 * v.x + c1 * v.y + c2 * v.z, c1 * v.x + (xx * zz - xz * xz) * v.y + (xy * xz - xx * yz) * v.z, c2 * v.x + (xy * xz - xx * yz) * v.y + (xx * yy - xy * xy) * v.z, 0) / det
        return .init(a.x, a.y, a.z, m.w - (a * m).x - (a * m).y - (a * m).z)
      }
      lines.write(to)
    }
  }
  /// The coefficients may be smaller than the guidance.
  public func encodeReconstruction(to b: any MTLCommandBuffer, guidanceTexture: any MTLTexture, coefficientsTexture: any MTLTexture, destinationTexture: any MTLTexture) {
    let scale = reconstructScale, more = reconstructOffset; nonisolated(unsafe) let i = guidanceTexture, c = coefficientsTexture, to = destinationTexture
    _simRun(b) {
      let guide = Pixels(i), lines = Pixels(c), single = channels(i.pixelFormat) == 1
      Pixels(to.width, to.height) { x, y in
        let a = Self.between(lines, x, y, to.width, to.height); let g = guide.at(x, y, .clamp), v = single ? a.x * g.x + a.w : a.x * g.x + a.y * g.y + a.z * g.z + a.w
        return .init(repeating: v * scale + more)
      }.write(to)
    }
  }
  private static func between(_ s: Pixels, _ x: Int, _ y: Int, _ w: Int, _ h: Int) -> SIMD4<Float> {
    if s.width == w, s.height == h { return s.data[y * w + x] }
    let u = (Float(x) + 0.5) * Float(s.width) / Float(w) - 0.5, v = (Float(y) + 0.5) * Float(s.height) / Float(h) - 0.5, a = u.rounded(.down), b = v.rounded(.down), i = Int(a), k = Int(b)
    let top = s.at(i, k, .clamp) * (1 - u + a) + s.at(i + 1, k, .clamp) * (u - a), low = s.at(i, k + 1, .clamp) * (1 - u + a) + s.at(i + 1, k + 1, .clamp) * (u - a); return top * (1 - v + b) + low * (v - b)
  }
  /// Every channel on its own, with slopes and heights in two textures
  public func encodeRegression(commandBuffer b: any MTLCommandBuffer, source: any MTLTexture, guidance: any MTLTexture, weights: (any MTLTexture)?, destinationCoefficientsA: any MTLTexture, destinationCoefficientsB: any MTLTexture) {
    let r = kernelDiameter / 2, e = epsilon; nonisolated(unsafe) let p = source, i = guidance, w = weights, toA = destinationCoefficientsA, toB = destinationCoefficientsB
    _simRun(b) {
      let raw = Pixels(i), one = channels(i.pixelFormat) == 1, guide = one ? Pixels(raw.width, raw.height) { .init(repeating: raw.data[$1 * raw.width + $0].x) } : raw, from = Pixels(p), weight = w.map { Pixels($0) }
      let k = Pixels(guide.width, guide.height) { .init(repeating: max(1e-6, weight?.at($0, $1, .clamp).x ?? 1)) }, all = Self.mean(k, r)
      func average(_ f: @escaping @Sendable (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float>) -> Pixels {
        Self.combine(Self.mean(Pixels(guide.width, guide.height) { f(guide.data[$1 * guide.width + $0], from.at($0, $1, .clamp)) * k.data[$1 * guide.width + $0] }, r), all) { $0 / $1 }
      }
      let g = average { a, _ in a }, v = average { $1 }, gv = average { $0 * $1 }, gg = average { a, _ in a * a }
      let slopes = Pixels(guide.width, guide.height) { x, y in let n = y * guide.width + x; let q = gg.data[n] - g.data[n] * g.data[n] + e; return ((gv.data[n] - g.data[n] * v.data[n]) / q).replacing(with: 0, where: q .<= 0) }
      let heights = Pixels(guide.width, guide.height) { x, y in let n = y * guide.width + x; return v.data[n] - slopes.data[n] * g.data[n] }
      slopes.write(toA); heights.write(toB)
    }
  }
  public func encodeReconstruction(commandBuffer b: any MTLCommandBuffer, guidance: any MTLTexture, coefficientsA: any MTLTexture, coefficientsB: any MTLTexture, destination: any MTLTexture) {
    let scale = reconstructScale, more = reconstructOffset; nonisolated(unsafe) let i = guidance, ca = coefficientsA, cb = coefficientsB, to = destination
    _simRun(b) {
      let guide = Pixels(i), slopes = Pixels(ca), heights = Pixels(cb), one = channels(i.pixelFormat) == 1
      Pixels(to.width, to.height) { x, y in
        let g = guide.at(x, y, .clamp); return (Self.between(slopes, x, y, to.width, to.height) * (one ? .init(repeating: g.x) : g) + Self.between(heights, x, y, to.width, to.height)) * scale + more
      }.write(to)
    }
  }
}

// MARK: Points

public struct MPSImageKeypointData: Sendable { public var keypointCoordinate = SIMD2<UInt16>.zero, keypointColorValue: Float = 0; public init() {}; public init(keypointCoordinate: SIMD2<UInt16>, keypointColorValue: Float) { self.keypointCoordinate = keypointCoordinate; self.keypointColorValue = keypointColorValue } }
public struct MPSImageKeypointRangeInfo: Sendable { public var maximumKeypoints = 0, minimumThresholdValue: Float = 0; public init() {}; public init(maximumKeypoints: Int, minimumThresholdValue: Float) { self.maximumKeypoints = maximumKeypoints; self.minimumThresholdValue = minimumThresholdValue } }
/// The pixels of each region that are above a value, as many as fit
public final class MPSImageFindKeypoints: MPSKernel {
  public let keypointRangeInfo: MPSImageKeypointRangeInfo
  public init(device: any MTLDevice, info: UnsafePointer<MPSImageKeypointRangeInfo>) { keypointRangeInfo = info.pointee; super.init(device: device) }
  public func encode(to b: any MTLCommandBuffer, sourceTexture: any MTLTexture, regions: UnsafePointer<MTLRegion>, numberOfRegions: Int, keypointCount: any MTLBuffer, keypointCountBufferOffset: Int, keypointDataBuffer: any MTLBuffer, keypointDataBufferOffset: Int) {
    let info = keypointRangeInfo, all = Array(UnsafeBufferPointer(start: regions, count: numberOfRegions)); nonisolated(unsafe) let from = sourceTexture, count = keypointCount, data = keypointDataBuffer
    _simRun(b) {
      let s = Pixels(from), n = (count.contents() + keypointCountBufferOffset).assumingMemoryBound(to: UInt32.self), out = (data.contents() + keypointDataBufferOffset).assumingMemoryBound(to: MPSImageKeypointData.self)
      for (i, r) in all.enumerated() {
        var found = 0; let x0 = max(0, r.origin.x), y0 = max(0, r.origin.y)
        for y in y0..<max(y0, min(s.height, r.origin.y + r.size.height)) { for x in x0..<max(x0, min(s.width, r.origin.x + r.size.width)) where found < info.maximumKeypoints {
          let v = s.data[y * s.width + x].x; if v > info.minimumThresholdValue { out[i * info.maximumKeypoints + found] = .init(keypointCoordinate: .init(UInt16(x), UInt16(y)), keypointColorValue: v); found += 1 }
        } }
        n[i] = UInt32(found)
      }
    }
  }
}

// MARK: Pyramids

/// The details that each step of a pyramid loses, and the way back. Works on all levels of its textures.
public class MPSImageLaplacianPyramid: MPSImagePyramid {
  public var laplacianBias: Float = 0, laplacianScale: Float = 1
  /// A level twice as large, by the same weights
  static func larger(_ s: Pixels, _ w: Int, _ h: Int, _ weights: [Float], _ kw: Int, _ kh: Int) -> Pixels {
    Pixels(w, h) { x, y in
      var sum = SIMD4<Float>.zero, all: Float = 0
      for b in 0..<kh { let v = y + b - kh / 2; if v & 1 != 0 { continue }; for a in 0..<kw { let u = x + a - kw / 2; if u & 1 != 0 { continue }; let k = weights[b * kw + a]; sum += s.at(u >> 1, v >> 1, .clamp) * k; all += k } }
      return all == 0 ? sum : sum / all
    }
  }
  func levels(_ from: any MTLTexture, _ to: any MTLTexture) {}
  public override func encode(commandBuffer: any MTLCommandBuffer, sourceTexture: any MTLTexture, destinationTexture: any MTLTexture) {
    nonisolated(unsafe) let from = sourceTexture, to = destinationTexture, me = self; _simRun(commandBuffer) { me.levels(from, to) }
  }
  public override func encode(commandBuffer: any MTLCommandBuffer, inPlaceTexture: UnsafeMutablePointer<any MTLTexture>, fallbackCopyAllocator: MPSCopyAllocator? = nil) -> Bool { encode(commandBuffer: commandBuffer, sourceTexture: inPlaceTexture.pointee, destinationTexture: inPlaceTexture.pointee); return true }
}
/// From a pyramid of smaller and smaller pictures to one of details. The smallest level stays as it is.
public final class MPSImageLaplacianPyramidSubtract: MPSImageLaplacianPyramid {
  override func levels(_ from: any MTLTexture, _ to: any MTLTexture) {
    let n = min(from.mipmapLevelCount, to.mipmapLevelCount), all = (0..<n).map { Pixels(from, $0) }, scale = laplacianScale, bias = laplacianBias
    for l in 0..<n { let s = all[l]; if l + 1 == n { s.write(to, 0, 0, l); continue }; let up = Self.larger(all[l + 1], s.width, s.height, weights, kernelWidth, kernelHeight); Pixels(s.width, s.height) { (s.data[$1 * s.width + $0] - up.data[$1 * s.width + $0]) * scale + bias }.write(to, 0, 0, l) }
  }
}
/// From details back to pictures
public final class MPSImageLaplacianPyramidAdd: MPSImageLaplacianPyramid {
  override func levels(_ from: any MTLTexture, _ to: any MTLTexture) {
    let n = min(from.mipmapLevelCount, to.mipmapLevelCount), scale = laplacianScale, bias = laplacianBias; var last = Pixels(from, n - 1); last.write(to, 0, 0, n - 1)
    for l in (0..<n - 1).reversed() { let s = Pixels(from, l), up = Self.larger(last, s.width, s.height, weights, kernelWidth, kernelHeight); last = Pixels(s.width, s.height) { (s.data[$1 * s.width + $0] - bias) * scale + up.data[$1 * s.width + $0] }; last.write(to, 0, 0, l) }
  }
}

// MARK: Histograms

/// Gives a picture the histogram of another one: each value goes to the first one that as large a part of the wanted histogram lies below.
public final class MPSImageHistogramSpecification: MPSUnaryImageKernel {
  public let histogramInfo: MPSImageHistogramInfo
  private final class Table: @unchecked Sendable { var data: [Float] = [] }
  private let table = Table()
  public init(device: any MTLDevice, histogramInfo: UnsafePointer<MPSImageHistogramInfo>) { self.histogramInfo = histogramInfo.pointee; super.init(device: device) }
  public func encodeTransform(to b: any MTLCommandBuffer, sourceTexture: any MTLTexture, sourceHistogram: any MTLBuffer, sourceHistogramOffset: Int, desiredHistogram: any MTLBuffer, desiredHistogramOffset: Int) {
    let entries = histogramInfo.numberOfHistogramEntries, n = min(channels(sourceTexture.pixelFormat), histogramInfo.histogramForAlpha.boolValue ? 4 : 3), table = table; nonisolated(unsafe) let s = sourceHistogram, d = desiredHistogram
    _simRun(b) {
      func parts(_ p: UnsafePointer<UInt32>) -> [Double] { var sum = 0.0; let all = max(1, (0..<entries).reduce(0.0) { $0 + Double(p[$1]) }); return (0..<entries).map { sum += Double(p[$0]); return sum / all } }
      let from = (s.contents() + sourceHistogramOffset).assumingMemoryBound(to: UInt32.self), want = (d.contents() + desiredHistogramOffset).assumingMemoryBound(to: UInt32.self); table.data = []
      for c in 0..<n { let a = parts(from + c * entries), w = parts(want + c * entries); var k = 0; for i in 0..<entries { while k + 1 < entries, w[k] < a[i] - 1e-9 { k += 1 }; table.data.append(Float(k) / Float(max(1, entries - 1))) } }
    }
  }
  override var work: Work {
    let info = histogramInfo, entries = info.numberOfHistogramEntries, table = table, range = info.maxPixelValue - info.minPixelValue
    return { s, j in let t = table.data; return Pixels(j.width, j.height) {
      var p = s.at($0 + j.x, $1 + j.y, j.edge)
      for c in 0..<t.count / max(1, entries) { let v = ((p[c] - info.minPixelValue[c]) / range[c] * Float(entries - 1)).rounded(); p[c] = info.minPixelValue[c] + range[c] * t[c * entries + (v > 0 ? min(Int(v), entries - 1) : 0)] }
      return p
    } }
  }
}
/// A histogram between the smallest and the largest value that MPSImageStatisticsMinAndMax found
public final class MPSImageNormalizedHistogram: MPSKernel {
  public let histogramInfo: MPSImageHistogramInfo
  public var clipRectSource = MPSRectNoClip, zeroHistogram = true
  public init(device: any MTLDevice, histogramInfo: UnsafePointer<MPSImageHistogramInfo>) { self.histogramInfo = histogramInfo.pointee; super.init(device: device) }
  private func count(_ f: MTLPixelFormat) -> Int { let n = channels(f); return n == 4 && !histogramInfo.histogramForAlpha.boolValue ? 3 : n }
  public func histogramSize(forSourceFormat f: MTLPixelFormat) -> Int { count(f) * histogramInfo.numberOfHistogramEntries * 4 }
  public func encode(to b: any MTLCommandBuffer, sourceTexture: any MTLTexture, minmaxTexture: any MTLTexture, histogram: any MTLBuffer, histogramOffset: Int) {
    let entries = histogramInfo.numberOfHistogramEntries, r = clipRectSource, zero = zeroHistogram, n = count(sourceTexture.pixelFormat); nonisolated(unsafe) let from = sourceTexture, ends = minmaxTexture, to = histogram
    _simRun(b) {
      let e = Pixels(ends), low = e.at(0, 0, .clamp), range = e.at(1, 0, .clamp) - low, s = Pixels(from), out = (to.contents() + histogramOffset).assumingMemoryBound(to: UInt32.self); if zero { for i in 0..<n * entries { out[i] = 0 } }
      let x = max(0, r.origin.x), y = max(0, r.origin.y), w = min(r.size.width, s.width - x), h = min(r.size.height, s.height - y)
      for v in y..<y + max(0, h) { for u in x..<x + max(0, w) { let p = s.data[v * s.width + u]; for c in 0..<n { let k = range[c] > 0 ? ((p[c] - low[c]) / range[c] * Float(entries - 1)).rounded() : 0; out[c * entries + (k > 0 ? min(Int(k), entries - 1) : 0)] += 1 } } }
    }
  }
}
