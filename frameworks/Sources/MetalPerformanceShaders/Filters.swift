#if canImport(CoreGraphics)
import CoreGraphics
#endif
import Foundation
import Metal

#if !canImport(CoreGraphics)
// Built without the renderer there are no color spaces, and so nothing to convert.
public final class CGColorConversionInfo { let source = 0, destination = 0 }
private final class _SimColorMapping: Sendable { init?(_ a: Int, _ b: Int) { return nil }; let isIdentity = true; func map(_ v: SIMD4<Float>) -> SIMD4<Float> { v } }
#endif

// MARK: Blurs

/// Runs `line` over the rows, then over the columns. A line comes with `pad` more pixels at both ends.
private func twice(_ s: Pixels, _ j: Job, _ padX: Int, _ padY: Int, _ line: @escaping @Sendable (_ from: UnsafePointer<SIMD4<Float>>, _ to: UnsafeMutablePointer<SIMD4<Float>>, _ n: Int, _ vertical: Bool) -> Void) -> Pixels {
  let clear = j.edge == .zero || j.edge == .constant
  /// Where each pixel of a line comes from, -1 for a clear one
  func places(_ start: Int, _ n: Int, _ pad: Int, _ size: Int) -> [Int] { (start - pad..<start + n + pad).map { $0 >= 0 && $0 < size ? $0 : clear ? -1 : place($0, size, j.edge) } }
  let w = j.width, h = j.height, xs = places(j.x, w, padX, s.width), ys = places(j.y, h, padY, s.height)
  // Only the rows that the second pass reads
  guard let top = ys.lazy.filter({ $0 >= 0 }).min(), let bottom = ys.max() else { return Pixels(w, h) }
  var half = Pixels(w, bottom - top + 1), out = Pixels(w, h)
  let first = min(max(padX - j.x, 0), xs.count), last = max(first, min(xs.count, s.width - j.x + padX))
  half.data.withUnsafeMutableBufferPointer { o in s.data.withUnsafeBufferPointer { d in
    nonisolated(unsafe) let o = o.baseAddress!, d = d.baseAddress!
    parallel(half.height, w * 8) { y in
      let row = d + (top + y) * s.width
      withUnsafeTemporaryAllocation(of: SIMD4<Float>.self, capacity: xs.count) { t in
        let t = t.baseAddress!
        for i in 0..<first { t[i] = xs[i] < 0 ? .zero : row[xs[i]] }
        if last > first { (t + first).update(from: row + xs[first], count: last - first) }
        for i in last..<xs.count { t[i] = xs[i] < 0 ? .zero : row[xs[i]] }
        line(t + padX, o + y * w, w, false)
      }
    }
  } }
  // A few columns at a time, since those lie beside each other in memory
  let some = 8
  out.data.withUnsafeMutableBufferPointer { o in half.data.withUnsafeBufferPointer { d in
    nonisolated(unsafe) let o = o.baseAddress!, d = d.baseAddress!
    parallel((w + some - 1) / some, h * some * 8) { k in
      let x = k * some, m = min(some, w - x), long = ys.count
      withUnsafeTemporaryAllocation(of: SIMD4<Float>.self, capacity: some * (long + h)) { t in
        let t = t.baseAddress!, done = t + some * long
        for i in 0..<long {
          if ys[i] < 0 { for c in 0..<m { t[c * long + i] = .zero } } else { let row = d + (ys[i] - top) * w + x; for c in 0..<m { t[c * long + i] = row[c] } }
        }
        for c in 0..<m { line(t + c * long + padY, done + c * h, h, true) }
        for y in 0..<h { let row = o + y * w + x; for c in 0..<m { row[c] = done[c * h + y] } }
      }
    }
  } }
  return out
}
private func weighted(_ x: [Float], _ y: [Float]) -> Work {
  { s, j in twice(s, j, x.count / 2, y.count / 2) { from, to, n, vertical in
    let w = vertical ? y : x, r = w.count / 2
    w.withUnsafeBufferPointer { w in for i in 0..<n { var sum = SIMD4<Float>.zero; for k in 0..<w.count { sum += from[i + k - r] * w[k] }; to[i] = sum } }
  } }
}
/// What each pixel covers of a Gaussian, as Apple's blurs weigh it
private func bell(_ sigma: Float, _ r: Int) -> [Float] {
  let k = 1 / (Double(sigma) * 2.0.squareRoot())
  // Very narrow ones take the height in the middle of a pixel.
  let w = (-r...r).map { (i: Int) -> Double in let x = Double(i); return sigma < 1 ? exp(-x * x * k * k) : erf((x + 0.5) * k) - erf((x - 0.5) * k) }
  let all = w.reduce(0, +); return w.map { Float($0 / all) }
}
/// Blurs averages of a few pixels, and draws lines between the results. The averages and the lines blur a little too, which is taken off.
/// Averages weigh closer pixels more, or a small spot would jump from one to the next as it moves.
private func wide(_ sigma: Float) -> Work {
  let f = max(2, Int(sigma / 4)), small = Float(f * f), lost = small / 3, narrow = ((sigma * sigma - lost) / small).squareRoot()
  let r = Int((3.5 * narrow).rounded(.up)), w = bell(narrow, r), pad = (r + 3) * f
  return { s, j in twice(s, j, pad, pad) { from, to, n, _ in
    let count = n / f + 3
    withUnsafeTemporaryAllocation(of: SIMD4<Float>.self, capacity: 2 * count + 2 * r) { t in
      let a = t.baseAddress! + r + 1, b = t.baseAddress! + count + 2 * r + 1
      // The middle of average k is at (k + 0.5) * f, and it reaches f to both sides; the first one needed is -1.
      withUnsafeTemporaryAllocation(of: Float.self, capacity: 2 * f) { slope in
        for i in 0..<2 * f { slope[i] = max(0, 1 - abs(Float(i - f / 2) + 0.5 - Float(f) / 2) / Float(f)) / Float(f) }
        for k in (-1 - r)..<(count - 1 + r) { let first = k * f - f / 2; var sum = SIMD4<Float>.zero; for i in 0..<2 * f where first + i < n + pad { sum += from[first + i] * slope[i] }; a[k] = sum }
      }
      for k in -1..<count - 1 { var sum = SIMD4<Float>.zero; for i in -r...r { sum += a[k + i] * w[i + r] }; b[k] = sum }
      for i in 0..<n { let c = (Float(i) + 0.5) / Float(f) - 0.5, k = c.rounded(.down), p = c - k; to[i] = b[Int(k)] * (1 - p) + b[Int(k) + 1] * p }
    }
  } }
}
public final class MPSImageGaussianBlur: MPSUnaryImageKernel {
  public let sigma: Float
  public init(device: any MTLDevice, sigma: Float) { self.sigma = sigma; super.init(device: device) }
  override var reach: (Int, Int) { let r = Int((3 * sigma).rounded(.up)); return (r, r) }
  override var work: Work {
    if sigma < 0.1 { return super.work }
    if sigma > 6 { return wide(sigma) }
    let w = bell(sigma, reach.0); return weighted(w, w)
  }
}
public class MPSImageBox: MPSUnaryImageKernel {
  public let kernelWidth: Int, kernelHeight: Int
  public init(device: any MTLDevice, kernelWidth: Int, kernelHeight: Int) { precondition(kernelWidth % 2 == 1 && kernelHeight % 2 == 1, "the kernel's width and height must be odd"); self.kernelWidth = kernelWidth; self.kernelHeight = kernelHeight; super.init(device: device) }
  override var reach: (Int, Int) { (kernelWidth / 2, kernelHeight / 2) }
  func shape(_ n: Int) -> [Float] { .init(repeating: 1 / Float(n), count: n) }
  override var work: Work { weighted(shape(kernelWidth), shape(kernelHeight)) }
}
public final class MPSImageTent: MPSImageBox {
  override func shape(_ n: Int) -> [Float] { let r = n / 2, all = Float((r + 1) * (r + 1)); return (0..<n).map { Float(r + 1 - abs($0 - r)) / all } }
}

// MARK: Neighborhoods

private func around(_ s: Pixels, _ j: Job, _ w: Int, _ h: Int, _ start: SIMD4<Float>, edge: MPSImageEdgeMode? = nil, _ step: @escaping @Sendable (_ sum: inout SIMD4<Float>, _ pixel: SIMD4<Float>, _ index: Int) -> Void) -> Pixels {
  Pixels(j.width, j.height) { x, y in
    var sum = start
    for b in 0..<h { for a in 0..<w { step(&sum, s.at(j.x + x + a - w / 2, j.y + y + b - h / 2, edge ?? j.edge), b * w + a) } }
    return sum
  }
}
public class MPSImageConvolution: MPSUnaryImageKernel {
  public let kernelWidth: Int, kernelHeight: Int
  open var bias: Float = 0
  private let weights: [Float]
  public init(device: any MTLDevice, kernelWidth: Int, kernelHeight: Int, weights: UnsafePointer<Float>) {
    self.kernelWidth = kernelWidth; self.kernelHeight = kernelHeight; self.weights = Array(UnsafeBufferPointer(start: weights, count: kernelWidth * kernelHeight)); super.init(device: device)
  }
  override var reach: (Int, Int) { (kernelWidth / 2, kernelHeight / 2) }
  override var work: Work { let w = weights, kw = kernelWidth, kh = kernelHeight, bias = SIMD4<Float>(repeating: bias); return { s, j in around(s, j, kw, kh, bias) { $0 += $1 * w[$2] } } }
}
public final class MPSImageLaplacian: MPSUnaryImageKernel {
  public var bias: Float = 0
  override var reach: (Int, Int) { (1, 1) }
  override var work: Work {
    let bias = bias
    return { s, j in Pixels(j.width, j.height) { let x = $0 + j.x, y = $1 + j.y, e = j.edge; return s.at(x - 1, y, e) + s.at(x + 1, y, e) + s.at(x, y - 1, e) + s.at(x, y + 1, e) - 4 * s.at(x, y, e) + bias } }
  }
}
public final class MPSImageSobel: MPSUnaryImageKernel {
  private let color: SIMD4<Float>, kept: UnsafeMutablePointer<Float>
  public var colorTransform: UnsafePointer<Float> { UnsafePointer(kept) }
  public init(device: any MTLDevice, linearGrayColorTransform t: UnsafePointer<Float>) { color = vector(t); kept = .allocate(capacity: 3); for i in 0..<3 { kept[i] = t[i] }; super.init(device: device) }
  public override convenience init(device: any MTLDevice) { self.init(device: device, linearGrayColorTransform: [0.299, 0.587, 0.114]) }
  deinit { kept.deallocate() }
  override var reach: (Int, Int) { (1, 1) }
  override var work: Work {
    let color = color
    return { s, j in
      let one = j.targetChannels == 1 && j.sourceChannels > 1
      return Pixels(j.width, j.height) { x, y in
        func p(_ a: Int, _ b: Int) -> SIMD4<Float> { let c = s.at(j.x + x + a, j.y + y + b, j.edge); return one ? .init(repeating: bright(c, color)) : c }
        let across = p(1, -1) - p(-1, -1) + 2 * (p(1, 0) - p(-1, 0)) + p(1, 1) - p(-1, 1), down = p(-1, 1) - p(-1, -1) + 2 * (p(0, 1) - p(0, -1)) + p(1, 1) - p(1, -1)
        var r = (across * across + down * down).squareRoot(); if j.targetChannels == 4 { r.w = s.at(j.x + x, j.y + y, j.edge).w }; return r
      }
    }
  }
}
public final class MPSImageMedian: MPSUnaryImageKernel {
  public let kernelDiameter: Int
  public init(device: any MTLDevice, kernelDiameter: Int) { self.kernelDiameter = kernelDiameter; super.init(device: device) }
  public class func maxKernelDiameter() -> Int { 9 }
  public class func minKernelDiameter() -> Int { 3 }
  override var reach: (Int, Int) { (kernelDiameter / 2, kernelDiameter / 2) }
  override var work: Work {
    let n = kernelDiameter
    return { s, j in Pixels(j.width, j.height) { x, y in
      withUnsafeTemporaryAllocation(of: Float.self, capacity: n * n) { all in
        var t = all, out = SIMD4<Float>.zero
        for c in 0..<4 {
          for b in 0..<n { for a in 0..<n { t[b * n + a] = s.at(j.x + x + a - n / 2, j.y + y + b - n / 2, j.edge)[c] } }
          t.sort(); out[c] = t[n * n / 2]
        }
        return out
      }
    } }
  }
}
public class MPSImageAreaMax: MPSUnaryImageKernel {
  public let kernelWidth: Int, kernelHeight: Int
  public init(device: any MTLDevice, kernelWidth: Int, kernelHeight: Int) { self.kernelWidth = kernelWidth; self.kernelHeight = kernelHeight; super.init(device: device); edgeMode = .clamp }
  override var reach: (Int, Int) { (kernelWidth / 2, kernelHeight / 2) }
  var least: Bool { false }
  override var work: Work {
    let rx = kernelWidth / 2, ry = kernelHeight / 2, least = least
    return { s, j in var j = j; j.edge = .clamp; return twice(s, j, rx, ry) { from, to, n, vertical in
      let r = vertical ? ry : rx
      for i in 0..<n { var v = from[i]; for k in -r...r { v = least ? pointwiseMin(v, from[i + k]) : pointwiseMax(v, from[i + k]) }; to[i] = v }
    } }
  }
}
public final class MPSImageAreaMin: MPSImageAreaMax { override var least: Bool { true } }
public class MPSImageDilate: MPSUnaryImageKernel {
  public let kernelWidth: Int, kernelHeight: Int
  let values: [Float]
  public init(device: any MTLDevice, kernelWidth: Int, kernelHeight: Int, values: UnsafePointer<Float>) {
    self.kernelWidth = kernelWidth; self.kernelHeight = kernelHeight; var v = Array(UnsafeBufferPointer(start: values, count: kernelWidth * kernelHeight)); v[kernelHeight / 2 * kernelWidth + kernelWidth / 2] = 0; self.values = v; super.init(device: device); edgeMode = .clamp
  }
  override var reach: (Int, Int) { (kernelWidth / 2, kernelHeight / 2) }
  override var work: Work { let v = values, w = kernelWidth, h = kernelHeight; return { s, j in around(s, j, w, h, .init(repeating: -.infinity), edge: .clamp) { $0 = pointwiseMax($0, $1 - v[$2]) } } }
}
public final class MPSImageErode: MPSImageDilate {
  override var work: Work { let v = values, w = kernelWidth, h = kernelHeight; return { s, j in around(s, j, w, h, .init(repeating: .infinity), edge: .clamp) { $0 = pointwiseMin($0, $1 + v[$2]) } } }
}

// MARK: Thresholds

/// Works on one number for each pixel: its only channel, or how bright it is. That number goes into all colors.
public class MPSImageThreshold: MPSUnaryImageKernel {
  public let thresholdValue: Float
  private let color: SIMD4<Float>, kept: UnsafeMutablePointer<Float>
  public var transform: UnsafePointer<Float> { UnsafePointer(kept) }
  init(_ device: any MTLDevice, _ value: Float, _ t: UnsafePointer<Float>?) { thresholdValue = value; color = vector(t); kept = .allocate(capacity: 3); for i in 0..<3 { kept[i] = color[i] }; super.init(device: device) }
  deinit { kept.deallocate() }
  var value: @Sendable (_ v: Float, _ over: Bool) -> Float { { v, _ in v } }
  override var work: Work {
    let color = color, limit = thresholdValue, value = value
    return { s, j in Pixels(j.width, j.height) { let c = s.at($0 + j.x, $1 + j.y, j.edge), v = j.sourceChannels == 1 ? c.x : bright(c, color), r = value(v, v > limit); return .init(r, r, r, 1) } }
  }
}
public class MPSImageThresholdBinary: MPSImageThreshold {
  public let maximumValue: Float
  public init(device: any MTLDevice, thresholdValue: Float, maximumValue: Float, linearGrayColorTransform transform: UnsafePointer<Float>?) { self.maximumValue = maximumValue; super.init(device, thresholdValue, transform) }
  override var value: @Sendable (Float, Bool) -> Float { let m = maximumValue; return { $1 ? m : 0 } }
}
public final class MPSImageThresholdBinaryInverse: MPSImageThresholdBinary { override var value: @Sendable (Float, Bool) -> Float { let m = maximumValue; return { $1 ? 0 : m } } }
public final class MPSImageThresholdTruncate: MPSImageThreshold {
  public init(device: any MTLDevice, thresholdValue: Float, linearGrayColorTransform transform: UnsafePointer<Float>?) { super.init(device, thresholdValue, transform) }
  override var value: @Sendable (Float, Bool) -> Float { let t = thresholdValue; return { $1 ? t : $0 } }
}
public final class MPSImageThresholdToZero: MPSImageThreshold {
  public init(device: any MTLDevice, thresholdValue: Float, linearGrayColorTransform transform: UnsafePointer<Float>?) { super.init(device, thresholdValue, transform) }
  override var value: @Sendable (Float, Bool) -> Float { { $1 ? $0 : 0 } }
}
public final class MPSImageThresholdToZeroInverse: MPSImageThreshold {
  public init(device: any MTLDevice, thresholdValue: Float, linearGrayColorTransform transform: UnsafePointer<Float>?) { super.init(device, thresholdValue, transform) }
  override var value: @Sendable (Float, Bool) -> Float { { $1 ? 0 : $0 } }
}

// MARK: Sizes and shapes

public class MPSImageScale: MPSUnaryImageKernel {
  /// The app keeps the transform's memory; its numbers are read when the filter is encoded.
  open var scaleTransform: UnsafePointer<MPSScaleTransform>?
  /// Places and weights in the source for each of n pixels. Apple's simulator takes the mean of a pixel and the one before it, and goes from mean to mean.
  func weights(_ from: Int, _ first: Int, _ n: Int, _ scale: Double, _ move: Double) -> [(at: Int, by: [Float])] {
    (first..<first + n).map { let c = (Double($0) + 0.5 - move) / scale - 0.5, k = c.rounded(.down), f = Float(c - k); return (Int(k) - 1, [(1 - f) / 2, 0.5, f / 2]) }
  }
  override var work: Work {
    let given = scaleTransform?.pointee; nonisolated(unsafe) let me = self
    return { s, j in
      let sx = given?.scaleX ?? Double(j.whole.width) / Double(s.width), sy = given?.scaleY ?? Double(j.whole.height) / Double(s.height)
      let columns = me.weights(s.width, j.clip.x, j.width, sx, given?.translateX ?? 0), lines = me.weights(s.height, j.clip.y, j.height, sy, given?.translateY ?? 0)
      let across = Pixels(j.width, s.height) { x, y in var sum = SIMD4<Float>.zero; let c = columns[x]; for (i, w) in c.by.enumerated() { sum += s.at(c.at + i, y, j.edge) * w }; return sum }
      return Pixels(j.width, j.height) { x, y in var sum = SIMD4<Float>.zero; let c = lines[y]; for (i, w) in c.by.enumerated() { sum += across.at(x, c.at + i, j.edge) * w }; return sum }
    }
  }
}
public final class MPSImageBilinearScale: MPSImageScale {}
public final class MPSImageLanczosScale: MPSImageScale {
  override func weights(_ from: Int, _ first: Int, _ n: Int, _ scale: Double, _ move: Double) -> [(at: Int, by: [Float])] {
    let wide = max(1, 1 / scale), reach = 3 * wide
    func sinc(_ x: Double) -> Double { x == 0 ? 1 : sin(.pi * x) / (.pi * x) }
    return (first..<first + n).map {
      let c = (Double($0) + 0.5 - move) / scale - 0.5, low = Int((c - reach).rounded(.up)), high = Int((c + reach).rounded(.down))
      let w = (low...max(low, high)).map { let x = (Double($0) - c) / wide; return abs(x) < 3 ? sinc(x) * sinc(x / 3) : 0 }, all = w.reduce(0, +)
      return (low, w.map { Float($0 / all) })
    }
  }
}
public final class MPSImageTranspose: MPSUnaryImageKernel { override var work: Work { { s, j in Pixels(j.width, j.height) { s.at($1 + j.y, $0 + j.x, j.edge) } } } }
public final class MPSImageIntegral: MPSUnaryImageKernel {
  override var work: Work { sums { $0 } }
}
public final class MPSImageIntegralOfSquares: MPSUnaryImageKernel {
  override var work: Work { sums { $0 * $0 } }
}
/// Everything above and to the left, with the pixel's own row and column
private func sums(_ value: @escaping @Sendable (SIMD4<Float>) -> SIMD4<Float>) -> Work {
  { s, j in
    var out = Pixels(j.width, j.height), above = [SIMD4<Double>](repeating: .zero, count: j.width)
    for y in 0..<j.height {
      var row = SIMD4<Double>.zero
      for x in 0..<j.width {
        row += SIMD4<Double>(value(s.at(x + j.x, y + j.y, j.edge))); above[x] += row; out.data[y * j.width + x] = SIMD4<Float>(above[x])
      }
    }
    return out
  }
}
public final class MPSImageConversion: MPSUnaryImageKernel {
  public let sourceAlpha: MPSAlphaType, destinationAlpha: MPSAlphaType
  private let back: SIMD4<Float>
  private let colors: _SimColorMapping?
  public init(device: any MTLDevice, srcAlpha: MPSAlphaType, destAlpha: MPSAlphaType, backgroundColor: UnsafeMutablePointer<CGFloat>?, conversionInfo: CGColorConversionInfo?) {
    colors = conversionInfo.flatMap { _SimColorMapping($0.source, $0.destination) }.flatMap { $0.isIdentity ? nil : $0 }; sourceAlpha = srcAlpha; destinationAlpha = destAlpha; back = backgroundColor.map { SIMD4(Float($0[0]), Float($0[1]), Float($0[2]), 1) } ?? SIMD4(0, 0, 0, 1); super.init(device: device)
  }
  /// Copies, also between kinds of pixels
  public override convenience init(device: any MTLDevice) { self.init(device: device, srcAlpha: .nonPremultiplied, destAlpha: .nonPremultiplied, backgroundColor: nil, conversionInfo: nil) }
  override var work: Work {
    let from = sourceAlpha, to = destinationAlpha, back = back, colors = colors
    if from == to, colors == nil { return { s, j in Pixels(j.width, j.height) { s.at($0 + j.x, $1 + j.y, j.edge) } } }
    return { s, j in Pixels(j.width, j.height) {
      var c = s.at($0 + j.x, $1 + j.y, j.edge); let a = from == .alphaIsOne ? 1 : c.w
      if let colors {  // curves apply to colors before the alpha is multiplied in
        if from == .premultiplied { c = a == 0 ? .zero : c / a }
        let m = colors.map(SIMD4(1, c.x, c.y, c.z)); c = SIMD4(m.y, m.z, m.w, 1)
        if from == .premultiplied { c *= a }
      }
      if from == to { c.w = a; return c }
      c.w = 1; var full = from == .nonPremultiplied ? c * a : c; full.w = a  // premultiplied
      switch to {
      case .premultiplied: return full
      case .alphaIsOne: var r = full + back * (1 - a); r.w = 1; return r
      case .nonPremultiplied: if a == 0 { return .zero }; var r = full / a; r.w = a; return r
      }
    } }
  }
}
public class MPSImagePyramid: MPSUnaryImageKernel {
  public let kernelWidth: Int, kernelHeight: Int
  let weights: [Float]
  public init(device: any MTLDevice, kernelWidth: Int, kernelHeight: Int, weights: UnsafePointer<Float>) { self.kernelWidth = kernelWidth; self.kernelHeight = kernelHeight; self.weights = Array(UnsafeBufferPointer(start: weights, count: kernelWidth * kernelHeight)); super.init(device: device) }
  public init(device: any MTLDevice, centerWeight a: Float) { let w = [0.25 - a / 2, 0.25, a, 0.25, 0.25 - a / 2]; kernelWidth = 5; kernelHeight = 5; weights = w.flatMap { y in w.map { $0 * y } }; super.init(device: device) }
  public override convenience init(device: any MTLDevice) { self.init(device: device, centerWeight: 0.375) }
  public override func encode(commandBuffer: any MTLCommandBuffer, inPlaceTexture: UnsafeMutablePointer<any MTLTexture>, fallbackCopyAllocator: MPSCopyAllocator? = nil) -> Bool {
    nonisolated(unsafe) let t = inPlaceTexture.pointee; let w = weights, kw = kernelWidth, kh = kernelHeight
    _simRun(commandBuffer) {
      var last = Pixels(t)
      for level in 1..<max(1, t.mipmapLevelCount) {
        let s = last
        last = Pixels(max(1, s.width / 2), max(1, s.height / 2)) { x, y in var sum = SIMD4<Float>.zero; for b in 0..<kh { for a in 0..<kw { sum += s.at(2 * x + a - kw / 2, 2 * y + b - kh / 2, .clamp) * w[b * kw + a] } }; return sum }
        last.write(t, 0, 0, level)
      }
    }
    return t.mipmapLevelCount > 1
  }
}
public final class MPSImageGaussianPyramid: MPSImagePyramid {}
