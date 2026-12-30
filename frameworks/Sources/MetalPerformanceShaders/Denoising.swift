import Foundation
import Metal

// Making a ray traced picture smooth with the help of the frames before it.
// Schied and others, "Spatiotemporal Variance-Guided Filtering" (2017), and Karis, "High Quality Temporal Supersampling" (2014).
// Colors have their variance in alpha. Depth and normal share a texture: depth first, then the normal. Motion is a share of the picture's size, from where a pixel was to where it is.
// The details follow what Apple's simulator gives (test-apps/metal-probe, train-smooth).

public enum MPSTemporalWeighting: UInt, Sendable { case average = 0, exponentialMovingAverage }

private let light = SIMD4<Float>(0.212_671, 0.715_160, 0.072_169, 0)
/// With one channel, the variance sits next to it, in green.
private func opened(_ p: Pixels, _ channels: Int) -> Pixels { guard channels == 1 else { return p }; var p = p; for i in p.data.indices { let c = p.data[i]; p.data[i] = .init(c.x, 0, 0, c.y) }; return p }
private func closed(_ c: SIMD4<Float>, _ channels: Int) -> SIMD4<Float> { channels == 1 ? .init(c.x, c.w, 0, 0) : c }
private func brightness(_ c: SIMD4<Float>, _ channels: Int) -> Float { channels == 1 ? c.x : (c * light).sum() }
extension Pixels {
  /// Between four pixels, where those at the edge go on outside
  fileprivate func smooth(_ u: Float, _ v: Float) -> SIMD4<Float> {
    let u = max(-1, min(Float(width), u)), v = max(-1, min(Float(height), v)), x = Int(u.rounded(.down)), y = Int(v.rounded(.down)), a = u - Float(x), b = v - Float(y)
    return (at(x, y, .clamp) * (1 - a) + at(x + 1, y, .clamp) * a) * (1 - b) + (at(x, y + 1, .clamp) * (1 - a) + at(x + 1, y + 1, .clamp) * a) * b
  }
  /// Between four pixels; `ok` leaves some of them out. Nil if none is left.
  fileprivate func mixed(_ u: Float, _ v: Float, _ ok: (Int, Int) -> Bool) -> (SIMD4<Float>, Float)? {
    let x = Int(u.rounded(.down)), y = Int(v.rounded(.down)), a = u - Float(x), b = v - Float(y); var sum = SIMD4<Float>.zero, all: Float = 0
    for (dx, dy, k) in [(0, 0, (1 - a) * (1 - b)), (1, 0, a * (1 - b)), (0, 1, (1 - a) * b), (1, 1, a * b)] where k > 0 { let i = x + dx, j = y + dy; if i >= 0, j >= 0, i < width, j < height, ok(i, j) { sum += data[j * width + i] * k; all += k } }
    return all > 0.01 ? (sum / all, all) : nil
  }
}

open class MPSTemporalAA: MPSKernel {
  /// How much of the new picture goes into the result
  open var blendFactor: Float = 0.1
  public override init(device: any MTLDevice) { super.init(device: device) }
  open func copy(with zone: NSZone? = nil, device: (any MTLDevice)?) -> Self { let k = MPSTemporalAA(device: device ?? self.device); k.blendFactor = blendFactor; return k as! Self }
  open func encode(to b: any MTLCommandBuffer, sourceTexture s: any MTLTexture, previousTexture p: any MTLTexture, destinationTexture d: any MTLTexture, motionVectorTexture m: (any MTLTexture)?, depthTexture z: (any MTLTexture)?) {
    let much = blendFactor; nonisolated(unsafe) let s = s, p = p, d = d, m = m, z = z
    _simRun(b) {
      let now = Pixels(s), old = Pixels(p), motion = m.map { Pixels($0) }, depth = z.map { Pixels($0) }
      Pixels(d.width, d.height) { x, y in
        let c = now.at(x, y, .clamp); var low = c, high = c, near = (x, y), v = SIMD4<Float>.zero
        if let motion {
          for j in -1...1 { for i in -1...1 { let n = now.at(x + i, y + j, .clamp); low = pointwiseMin(low, n); high = pointwiseMax(high, n) } }
          // The nearest surface around a pixel says where it came from, so that edges move with what is in front. Outside of the picture depth and motion read as zero.
          func inside(_ p: (Int, Int)) -> Bool { p.0 >= 0 && p.1 >= 0 && p.0 < now.width && p.1 < now.height }
          if let depth { var first = depth.at(x, y, .clamp).x; for p in [(x - 2, y - 2), (x + 2, y - 2), (x - 2, y + 2), (x + 2, y + 2)] { let z = inside(p) ? depth.at(p.0, p.1, .clamp).x : 0; if z < first { first = z; near = p } } }
          if inside(near) { v = motion.at(near.0, near.1, .clamp) }
        }
        var o = old.smooth(Float(x) - v.x * Float(now.width), Float(y) - v.y * Float(now.height)); if motion != nil { o = pointwiseMin(pointwiseMax(o, low), high) }
        o = o * (1 - much) + c * much; o.w = 1; return o
      }.write(d)
    }
  }
}

open class MPSSVGF: MPSKernel {
  open var depthWeight: Float = 1, normalWeight: Float = 128, luminanceWeight: Float = 4, temporalWeighting = MPSTemporalWeighting.average, temporalReprojectionBlendFactor: Float = 0.2, reprojectionThreshold: Float = 0.01
  open var minimumFramesForVarianceEstimation = 4, varianceEstimationRadius = 3, varianceEstimationSigma: Float = 2, variancePrefilterRadius = 1, variancePrefilterSigma: Float = 1.33, bilateralFilterRadius = 2, bilateralFilterSigma: Float = 1.2, channelCount = 3, channelCount2 = 3
  public override init(device: any MTLDevice) { super.init(device: device) }
  open func copy(with zone: NSZone? = nil, device: (any MTLDevice)?) -> Self {
    let k = MPSSVGF(device: device ?? self.device); (k.depthWeight, k.normalWeight, k.luminanceWeight, k.temporalWeighting, k.temporalReprojectionBlendFactor, k.reprojectionThreshold) = (depthWeight, normalWeight, luminanceWeight, temporalWeighting, temporalReprojectionBlendFactor, reprojectionThreshold)
    (k.minimumFramesForVarianceEstimation, k.varianceEstimationRadius, k.varianceEstimationSigma, k.variancePrefilterRadius, k.variancePrefilterSigma) = (minimumFramesForVarianceEstimation, varianceEstimationRadius, varianceEstimationSigma, variancePrefilterRadius, variancePrefilterSigma)
    (k.bilateralFilterRadius, k.bilateralFilterSigma, k.channelCount, k.channelCount2) = (bilateralFilterRadius, bilateralFilterSigma, channelCount, channelCount2); return k as! Self
  }
  /// How much two surfaces belong together
  private func alike() -> @Sendable (SIMD4<Float>, SIMD4<Float>) -> Float {
    let deep = depthWeight, bent = normalWeight
    return { a, b in let d = abs(a.x - b.x) / deep, n = max(0, a.y * b.y + a.z * b.z + a.w * b.w); return exp(-d) * pow(n, bent) }
  }

  // First step: adds what earlier frames knew about the same place.
  open func encodeReprojection(to b: any MTLCommandBuffer, sourceTexture s: any MTLTexture, previousTexture p: any MTLTexture, destinationTexture d: any MTLTexture, previousLuminanceMomentsTexture pm: any MTLTexture, destinationLuminanceMomentsTexture dm: any MTLTexture, previousFrameCount pc: any MTLTexture, destinationFrameCount dc: any MTLTexture, motionVectorTexture m: (any MTLTexture)?, depthNormalTexture n: (any MTLTexture)?, previousDepthNormalTexture pn: (any MTLTexture)?) {
    encodeReprojection(to: b, sourceTexture: s, previousTexture: p, destinationTexture: d, previousLuminanceMomentsTexture: pm, destinationLuminanceMomentsTexture: dm, sourceTexture2: nil, previousTexture2: nil, destinationTexture2: nil, previousLuminanceMomentsTexture2: nil, destinationLuminanceMomentsTexture2: nil, previousFrameCount: pc, destinationFrameCount: dc, motionVectorTexture: m, depthNormalTexture: n, previousDepthNormalTexture: pn)
  }
  open func encodeReprojection(to b: any MTLCommandBuffer, sourceTexture s: any MTLTexture, previousTexture p: any MTLTexture, destinationTexture d: any MTLTexture, previousLuminanceMomentsTexture pm: any MTLTexture, destinationLuminanceMomentsTexture dm: any MTLTexture, sourceTexture2 s2: (any MTLTexture)?, previousTexture2 p2: (any MTLTexture)?, destinationTexture2 d2: (any MTLTexture)?, previousLuminanceMomentsTexture2 pm2: (any MTLTexture)?, destinationLuminanceMomentsTexture2 dm2: (any MTLTexture)?, previousFrameCount pc: any MTLTexture, destinationFrameCount dc: any MTLTexture, motionVectorTexture m: (any MTLTexture)?, depthNormalTexture n: (any MTLTexture)?, previousDepthNormalTexture pn: (any MTLTexture)?) {
    let how = temporalWeighting, much = temporalReprojectionBlendFactor, limit = reprojectionThreshold, channels = [channelCount, channelCount2]
    nonisolated(unsafe) var sets = [(s, p, d, pm, dm)]; if let s2, let p2, let d2, let pm2, let dm2 { sets.append((s2, p2, d2, pm2, dm2)) }; nonisolated(unsafe) let all = sets, pc = pc, dc = dc, m = m, n = n, pn = pn
    _simRun(b) {
      let motion = m.map { Pixels($0) }, surface = n.map { Pixels($0) }, before = pn.map { Pixels($0) }, counts = Pixels(pc)
      /// What another picture has where a pixel was, from those of the four pixels there that show the same surface. Without motion everything is still where it was.
      @Sendable func look(_ t: Pixels, _ x: Int, _ y: Int) -> SIMD4<Float>? {
        guard let v = motion?.at(x, y, .clamp) else { return t.at(x, y, .clamp) }; let here = surface?.at(x, y, .clamp)
        return t.mixed(Float(x) - v.x * Float(t.width), Float(y) - v.y * Float(t.height)) { i, j in guard let here, let there = before?.data[j * before!.width + i] else { return true }; return abs(here.x - there.x) <= limit * max(1, abs(here.x)) && here.y * there.y + here.z * there.z + here.w * there.w > 0.9 || here == there }?.0
      }
      // The count is the one of the pixel itself, not of where it was.
      let long = Pixels(dc.width, dc.height) { x, y in .init(repeating: look(counts, x, y) == nil ? 1 : (counts.at(x, y, .clamp).x + 1).rounded()) }; long.write(dc)
      for (k, (s, p, d, pm, dm)) in all.enumerated() {
        let now = Pixels(s), old = Pixels(p), oldMoments = Pixels(pm)
        @Sendable func share(_ x: Int, _ y: Int) -> Float { let n = long.at(x, y, .clamp).x; return how == .average ? 1 / n : n <= 1 ? 1 : much }
        @Sendable func moments(_ x: Int, _ y: Int) -> SIMD4<Float> { let l = brightness(now.at(x, y, .clamp), channels[k]), new = SIMD4<Float>(l, l * l, 0, 0); guard let o = look(oldMoments, x, y) else { return new }; let a = share(x, y); return o * (1 - a) + new * a }
        Pixels(dm.width, dm.height) { x, y in moments(x, y) }.write(dm)
        Pixels(d.width, d.height) { x, y in
          let c = now.at(x, y, .clamp), a = share(x, y), o = look(old, x, y); var r = o.map { $0 * (1 - a) + c * a } ?? c; r.w = 1; return r
        }.write(d)
      }
    }
  }
  // Second step: where few frames are known, the variance comes from the pixels around.
  open func encodeVarianceEstimation(to b: any MTLCommandBuffer, sourceTexture s: any MTLTexture, luminanceMomentsTexture q: any MTLTexture, destinationTexture d: any MTLTexture, frameCount c: any MTLTexture, depthNormalTexture n: (any MTLTexture)?) {
    encodeVarianceEstimation(to: b, sourceTexture: s, luminanceMomentsTexture: q, destinationTexture: d, sourceTexture2: nil, luminanceMomentsTexture2: nil, destinationTexture2: nil, frameCount: c, depthNormalTexture: n)
  }
  open func encodeVarianceEstimation(to b: any MTLCommandBuffer, sourceTexture s: any MTLTexture, luminanceMomentsTexture q: any MTLTexture, destinationTexture d: any MTLTexture, sourceTexture2 s2: (any MTLTexture)?, luminanceMomentsTexture2 q2: (any MTLTexture)?, destinationTexture2 d2: (any MTLTexture)?, frameCount c: any MTLTexture, depthNormalTexture n: (any MTLTexture)?) {
    let least = Float(minimumFramesForVarianceEstimation), r = varianceEstimationRadius, wide = varianceEstimationSigma, alike = alike(), channels = [channelCount, channelCount2]
    nonisolated(unsafe) var sets = [(s, q, d)]; if let s2, let q2, let d2 { sets.append((s2, q2, d2)) }; nonisolated(unsafe) let all = sets, c = c, n = n
    _simRun(b) {
      let counts = Pixels(c), surface = n.map { Pixels($0) }
      for (k, (s, q, d)) in all.enumerated() {
        let count = channels[k], color = opened(Pixels(s), count), moments = Pixels(q)
        Pixels(d.width, d.height) { x, y in
          var o = color.at(x, y, .clamp); let long = counts.at(x, y, .clamp).x, own = moments.at(x, y, .clamp); if long >= least { o.w = max(0, own.y - own.x * own.x); return closed(o, count) }
          let here = surface?.at(x, y, .clamp); var sum = SIMD4<Float>.zero, w: Float = 0
          for j in -r...r { for i in -r...r { let u = x + i, v = y + j
            let k = exp(-Float(i * i + j * j) / (2 * wide * wide)) * (here.map { alike($0, surface!.at(u, v, .clamp)) } ?? 1); sum += moments.at(u, v, .clamp) * k; w += k } }
          guard w > 0 else { return closed(o, count) }; let mean = sum / w; o.w = max(0, mean.y - mean.x * mean.x); return closed(o, count)
        }.write(d)
      }
    }
  }
  // Third step, a few times with growing distance: smooths, but not across edges.
  open func encodeBilateralFilter(to b: any MTLCommandBuffer, stepDistance: Int, sourceTexture s: any MTLTexture, destinationTexture d: any MTLTexture, depthNormalTexture n: any MTLTexture) { encodeBilateralFilter(to: b, stepDistance: stepDistance, sourceTexture: s, destinationTexture: d, sourceTexture2: nil, destinationTexture2: nil, depthNormalTexture: n) }
  open func encodeBilateralFilter(to b: any MTLCommandBuffer, stepDistance step: Int, sourceTexture s: any MTLTexture, destinationTexture d: any MTLTexture, sourceTexture2 s2: (any MTLTexture)?, destinationTexture2 d2: (any MTLTexture)?, depthNormalTexture n: any MTLTexture) {
    let r = bilateralFilterRadius, wide = bilateralFilterSigma, pre = variancePrefilterRadius, preWide = variancePrefilterSigma, bright = luminanceWeight, alike = alike(), channels = [channelCount, channelCount2]
    nonisolated(unsafe) var sets = [(s, d)]; if let s2, let d2 { sets.append((s2, d2)) }; nonisolated(unsafe) let all = sets, n = n
    _simRun(b) {
      let surface = Pixels(n)
      for (k, (s, d)) in all.enumerated() {
        let count = channels[k], color = opened(Pixels(s), count)
        Pixels(d.width, d.height) { x, y in
          let own = color.at(x, y, .clamp), here = surface.at(x, y, .clamp), l = brightness(own, count); var spread: Float = 0, all: Float = 0
          for j in -pre...pre { for i in -pre...pre { let w = exp(-Float(i * i + j * j) / (2 * preWide * preWide)); spread += color.at(x + i, y + j, .clamp).w * w; all += w } }
          let edge = bright * (spread / all).squareRoot() + 1e-6; var sum = own, w: Float = 1, noise = own.w
          for j in -r...r { for i in -r...r where i != 0 || j != 0 { let u = x + i * step, v = y + j * step
            let c = color.at(u, v, .clamp), a = exp(-Float(i * i + j * j) / (2 * wide * wide)) * alike(here, surface.at(u, v, .clamp)) * exp(-abs(brightness(c, count) - l) / edge); sum += c * a; w += a; noise += c.w * a * a } }
          var o = sum / w; o.w = noise / (w * w); return closed(o, count)
        }.write(d)
      }
    }
  }
}

public protocol MPSSVGFTextureAllocator: NSObjectProtocol {
  func texture(with pixelFormat: MTLPixelFormat, width: Int, height: Int) -> (any MTLTexture)?
  func `return`(_ texture: any MTLTexture)
}
/// Keeps textures that come back, for the next one who asks for the same kind.
public final class MPSSVGFDefaultTextureAllocator: NSObject, MPSSVGFTextureAllocator {
  public let device: any MTLDevice
  public private(set) var allocatedTextureCount = 0
  private var free: [any MTLTexture] = []
  public init(device: any MTLDevice) { self.device = device }
  public func texture(with f: MTLPixelFormat, width: Int, height: Int) -> (any MTLTexture)? {
    if let i = free.firstIndex(where: { $0.pixelFormat == f && $0.width == width && $0.height == height }) { return free.remove(at: i) }
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: f, width: width, height: height, mipmapped: false); d.usage = [.shaderRead, .shaderWrite]; d.storageMode = .private; let t = device.makeTexture(descriptor: d); if t != nil { allocatedTextureCount += 1 }; return t
  }
  public func `return`(_ texture: any MTLTexture) { free.append(texture) }
  public func reset() { free = []; allocatedTextureCount = 0 }
}
/// All steps in a row, with the pictures that have to stay from one frame to the next
public final class MPSSVGFDenoiser: NSObject {
  public let svgf: MPSSVGF, textureAllocator: any MPSSVGFTextureAllocator
  public var bilateralFilterIterations = 5
  private struct Past { var color: any MTLTexture, moments: any MTLTexture }
  private var past: [Past] = [], count: (any MTLTexture)?
  public init(SVGF: MPSSVGF, textureAllocator: any MPSSVGFTextureAllocator) { svgf = SVGF; self.textureAllocator = textureAllocator }
  public convenience init(device: any MTLDevice) { self.init(SVGF: MPSSVGF(device: device), textureAllocator: MPSSVGFDefaultTextureAllocator(device: device)) }
  /// Call it after a cut to another scene.
  public func clearTemporalHistory() { for p in past { textureAllocator.return(p.color); textureAllocator.return(p.moments) }; if let count { textureAllocator.return(count) }; past = []; count = nil }
  public func releaseTemporaryTextures() { (textureAllocator as? MPSSVGFDefaultTextureAllocator)?.reset() }
  public func encode(commandBuffer b: any MTLCommandBuffer, sourceTexture s: any MTLTexture, motionVectorTexture: (any MTLTexture)?, depthNormalTexture: any MTLTexture, previousDepthNormalTexture: (any MTLTexture)?) -> any MTLTexture { run(b, [s], motionVectorTexture, depthNormalTexture, previousDepthNormalTexture)[0] }
  public func encode(commandBuffer b: any MTLCommandBuffer, sourceTexture s: any MTLTexture, destinationTexture d: UnsafeMutablePointer<any MTLTexture>, sourceTexture2 s2: (any MTLTexture)?, destinationTexture2 d2: UnsafeMutablePointer<any MTLTexture>?, motionVectorTexture: (any MTLTexture)?, depthNormalTexture: any MTLTexture, previousDepthNormalTexture: (any MTLTexture)?) {
    let r = run(b, [s] + (s2.map { [$0] } ?? []), motionVectorTexture, depthNormalTexture, previousDepthNormalTexture); d.pointee = r[0]; if r.count > 1 { d2?.pointee = r[1] }
  }
  private func run(_ b: any MTLCommandBuffer, _ s: [any MTLTexture], _ motion: (any MTLTexture)?, _ surface: any MTLTexture, _ before: (any MTLTexture)?) -> [any MTLTexture] {
    let w = s[0].width, h = s[0].height
    func make(_ f: MTLPixelFormat) -> any MTLTexture { guard let t = textureAllocator.texture(with: f, width: w, height: h) else { fatalError("MPSSVGFDenoiser: the allocator gave no texture") }; return t }
    func fresh(_ f: MTLPixelFormat) -> any MTLTexture { let t = make(f); nonisolated(unsafe) let u = t; _simRun(b) { Pixels(u.width, u.height) { _, _ in .zero }.write(u) }; return t }
    if past.count != s.count || past[0].color.width != w || past[0].color.height != h { clearTemporalHistory(); past = s.map { _ in Past(color: fresh(.rgba16Float), moments: fresh(.rg16Float)) }; count = fresh(.r16Float) }
    var now = s.map { _ in Past(color: make(.rgba16Float), moments: make(.rg16Float)) }; let counts = make(.r16Float), two = s.count > 1
    svgf.encodeReprojection(to: b, sourceTexture: s[0], previousTexture: past[0].color, destinationTexture: now[0].color, previousLuminanceMomentsTexture: past[0].moments, destinationLuminanceMomentsTexture: now[0].moments, sourceTexture2: two ? s[1] : nil, previousTexture2: two ? past[1].color : nil, destinationTexture2: two ? now[1].color : nil, previousLuminanceMomentsTexture2: two ? past[1].moments : nil, destinationLuminanceMomentsTexture2: two ? now[1].moments : nil, previousFrameCount: count!, destinationFrameCount: counts, motionVectorTexture: motion, depthNormalTexture: before == nil ? nil : surface, previousDepthNormalTexture: before)
    clearTemporalHistory(); var smooth = s.map { _ in make(.rgba16Float) }
    svgf.encodeVarianceEstimation(to: b, sourceTexture: now[0].color, luminanceMomentsTexture: now[0].moments, destinationTexture: smooth[0], sourceTexture2: two ? now[1].color : nil, luminanceMomentsTexture2: two ? now[1].moments : nil, destinationTexture2: two ? smooth[1] : nil, frameCount: counts, depthNormalTexture: surface)
    for i in 0..<bilateralFilterIterations {
      let next = s.map { _ in make(.rgba16Float) }; svgf.encodeBilateralFilter(to: b, stepDistance: 1 << i, sourceTexture: smooth[0], destinationTexture: next[0], sourceTexture2: two ? smooth[1] : nil, destinationTexture2: two ? next[1] : nil, depthNormalTexture: surface)
      // The picture after the first pass is what the next frame builds on.
      if i == 0 { for k in s.indices { textureAllocator.return(now[k].color); now[k].color = next[k]; textureAllocator.return(smooth[k]) } } else { for k in s.indices where smooth[k] !== now[k].color { textureAllocator.return(smooth[k]) } }
      smooth = next
    }
    past = now; count = counts; return smooth
  }
}
