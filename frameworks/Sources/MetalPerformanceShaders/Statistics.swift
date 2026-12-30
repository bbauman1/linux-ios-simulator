import Foundation
import Metal

private func each(_ s: Pixels, _ r: MTLRegion, _ body: (SIMD4<Float>) -> Void) -> Int {
  let x = max(0, r.origin.x), y = max(0, r.origin.y), w = min(r.size.width, s.width - x), h = min(r.size.height, s.height - y); guard w > 0, h > 0 else { return 0 }
  for b in y..<y + h { for a in x..<x + w { body(s.data[b * s.width + a]) } }
  return w * h
}
/// Results are pixels of a tiny texture.
public class MPSImageStatistics: MPSUnaryImageKernel {
  open var clipRectSource = MPSRectNoClip
  var results: @Sendable (Pixels, MTLRegion) -> [SIMD4<Float>] { { _, _ in [] } }
  public override func encode(commandBuffer: any MTLCommandBuffer, sourceTexture: any MTLTexture, destinationTexture: any MTLTexture) {
    nonisolated(unsafe) let from = sourceTexture, to = destinationTexture; let results = results, r = clipRectSource, x = offset.x, y = offset.y
    _simRun(commandBuffer) { let all = results(Pixels(from), r); var out = Pixels(min(all.count, to.width - x), 1); for i in 0..<out.width { out.data[i] = all[i] }; out.write(to, x, y) }
  }
}
public final class MPSImageStatisticsMinAndMax: MPSImageStatistics {
  override var results: @Sendable (Pixels, MTLRegion) -> [SIMD4<Float>] { { s, r in var low = SIMD4<Float>(repeating: .infinity), high = -low; _ = each(s, r) { low = pointwiseMin(low, $0); high = pointwiseMax(high, $0) }; return [low, high] } }
}
private let moments: @Sendable (Pixels, MTLRegion) -> [SIMD4<Float>] = { s, r in
  var sum = SIMD4<Double>.zero, squares = SIMD4<Double>.zero; let n = Double(max(1, each(s, r) { let v = SIMD4<Double>($0); sum += v; squares += v * v })), mean = sum / n
  return [SIMD4<Float>(mean), SIMD4<Float>(squares / n - mean * mean)]
}
public final class MPSImageStatisticsMean: MPSImageStatistics { override var results: @Sendable (Pixels, MTLRegion) -> [SIMD4<Float>] { { [moments($0, $1)[0]] } } }
public final class MPSImageStatisticsMeanAndVariance: MPSImageStatistics { override var results: @Sendable (Pixels, MTLRegion) -> [SIMD4<Float>] { moments } }

public struct MPSImageHistogramInfo: Sendable {
  public var numberOfHistogramEntries = 0, histogramForAlpha = ObjCBool(false), minPixelValue = SIMD4<Float>.zero, maxPixelValue = SIMD4<Float>.zero
  public init() {}
  public init(numberOfHistogramEntries: Int, histogramForAlpha: ObjCBool, minPixelValue: SIMD4<Float>, maxPixelValue: SIMD4<Float>) { self.numberOfHistogramEntries = numberOfHistogramEntries; self.histogramForAlpha = histogramForAlpha; self.minPixelValue = minPixelValue; self.maxPixelValue = maxPixelValue }
}
/// Counts as 32-bit numbers: all entries of red, then green, blue and alpha
public final class MPSImageHistogram: MPSKernel {
  public let histogramInfo: MPSImageHistogramInfo
  public var clipRectSource = MPSRectNoClip, zeroHistogram = true, minPixelThresholdValue = SIMD4<Float>(repeating: -.infinity)
  public init(device: any MTLDevice, histogramInfo: UnsafePointer<MPSImageHistogramInfo>) { self.histogramInfo = histogramInfo.pointee; super.init(device: device) }
  private func count(_ f: MTLPixelFormat) -> Int { let n = channels(f); return n == 4 && !histogramInfo.histogramForAlpha.boolValue ? 3 : n }
  public func histogramSize(forSourceFormat f: MTLPixelFormat) -> Int { count(f) * histogramInfo.numberOfHistogramEntries * 4 }
  public func encode(to commandBuffer: any MTLCommandBuffer, sourceTexture: any MTLTexture, histogram: any MTLBuffer, histogramOffset: Int) {
    let info = histogramInfo, r = clipRectSource, zero = zeroHistogram, least = minPixelThresholdValue, n = count(sourceTexture.pixelFormat), entries = info.numberOfHistogramEntries
    nonisolated(unsafe) let from = sourceTexture, to = histogram
    _simRun(commandBuffer) {
      let out = (to.contents() + histogramOffset).assumingMemoryBound(to: UInt32.self), k = SIMD4<Float>(repeating: Float(entries - 1)) / (info.maxPixelValue - info.minPixelValue)
      if zero { for i in 0..<n * entries { out[i] = 0 } }
      _ = each(Pixels(from), r) { p in
        for c in 0..<n where p[c] >= least[c] { let v = ((p[c] - info.minPixelValue[c]) * k[c]).rounded(); out[c * entries + (v > 0 ? min(Int(v), entries - 1) : 0)] += 1 }
      }
    }
  }
}
/// Spreads the values evenly, by a histogram that MPSImageHistogram made with the same settings
public final class MPSImageHistogramEqualization: MPSUnaryImageKernel {
  public let histogramInfo: MPSImageHistogramInfo
  private final class Table: @unchecked Sendable { var data: [Float] = [] }
  private let table = Table()
  public init(device: any MTLDevice, histogramInfo: UnsafePointer<MPSImageHistogramInfo>) { self.histogramInfo = histogramInfo.pointee; super.init(device: device) }
  public func encodeTransform(to commandBuffer: any MTLCommandBuffer, sourceTexture: any MTLTexture, histogram: any MTLBuffer, histogramOffset: Int) {
    let entries = histogramInfo.numberOfHistogramEntries, n = min(channels(sourceTexture.pixelFormat), histogramInfo.histogramForAlpha.boolValue ? 4 : 3), table = table; nonisolated(unsafe) let h = histogram
    _simRun(commandBuffer) {
      let from = (h.contents() + histogramOffset).assumingMemoryBound(to: UInt32.self); table.data = []
      for c in 0..<n { var sum = 0.0; let all = max(1, (0..<entries).reduce(0.0) { $0 + Double(from[c * entries + $1]) }); for i in 0..<entries { sum += Double(from[c * entries + i]); table.data.append(Float(sum / all)) } }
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
