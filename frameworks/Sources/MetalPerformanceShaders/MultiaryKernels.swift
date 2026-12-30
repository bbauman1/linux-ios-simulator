import Foundation
import Metal

/// Any number of pictures in, one out. MPS itself has no kernel of this kind in public, so this one copies its first source,
/// and apps that make their own subclass override `encode`.
open class MPSCNNMultiaryKernel: MPSKernel {
  public let sourceCount: Int
  open var clipRect = MPSRectNoClip, destinationFeatureChannelOffset = 0
  open var padding: any MPSNNPadding = MPSNNDefaultPadding(method: .sizeSame), destinationImageAllocator: any MPSImageAllocator = MPSTemporaryImage.defaultAllocator()
  private struct Source { var offset = MPSOffset(), edge = MPSImageEdgeMode.zero, from = 0, most = Int.max, width = 1, height = 1, stepX = 1, stepY = 1, spreadX = 1, spreadY = 1 }
  private var all: [Source]
  public init(device: any MTLDevice, sourceCount: Int) { self.sourceCount = sourceCount; all = .init(repeating: Source(), count: max(1, sourceCount)); super.init(device: device) }
  open func offset(at i: Int) -> MPSOffset { all[i].offset }
  open func setOffset(_ v: MPSOffset, at i: Int) { all[i].offset = v }
  open func edgeMode(at i: Int) -> MPSImageEdgeMode { all[i].edge }
  open func setEdgeMode(_ v: MPSImageEdgeMode, at i: Int) { all[i].edge = v }
  open func sourceFeatureChannelOffset(at i: Int) -> Int { all[i].from }
  open func setSourceFeatureChannelOffset(_ v: Int, at i: Int) { all[i].from = v }
  open func sourceFeatureChannelMaxCount(at i: Int) -> Int { all[i].most }
  open func setSourceFeatureChannelMaxCount(_ v: Int, at i: Int) { all[i].most = v }
  open func kernelWidth(at i: Int) -> Int { all[i].width }
  open func setKernelWidth(_ v: Int, at i: Int) { all[i].width = v }
  open func kernelHeight(at i: Int) -> Int { all[i].height }
  open func setKernelHeight(_ v: Int, at i: Int) { all[i].height = v }
  open func stride(inPixelsXatIndex i: Int) -> Int { all[i].stepX }
  open func setStrideInPixelsX(_ v: Int, at i: Int) { all[i].stepX = v }
  open func stride(inPixelsYatIndex i: Int) -> Int { all[i].stepY }
  open func setStrideInPixelsY(_ v: Int, at i: Int) { all[i].stepY = v }
  open func dilationRateXatIndex(_ i: Int) -> Int { all[i].spreadX }
  open func setDilationRateX(_ v: Int, at i: Int) { all[i].spreadX = v }
  open func dilationRateYatIndex(_ i: Int) -> Int { all[i].spreadY }
  open func setDilationRateY(_ v: Int, at i: Int) { all[i].spreadY = v }
  open var isBackwards: Bool { false }
  open var isStateModified: Bool { false }
  open func isResultStateReusedAcrossBatch() -> Bool { false }
  open func appendBatchBarrier() -> Bool { false }

  open func destinationImageDescriptor(sourceImages s: [MPSImage], sourceStates: [MPSState]?) -> MPSImageDescriptor {
    let o = all[0], a = s[0], format = a.featureChannelFormat == .none ? .float16 : a.featureChannelFormat
    let d = MPSImageDescriptor(channelFormat: format, width: (a.width + o.stepX - 1) / o.stepX, height: (a.height + o.stepY - 1) / o.stepY, featureChannels: min(o.most, a.featureChannels - o.from), numberOfImages: a.numberOfImages, usage: [.shaderRead, .shaderWrite])
    return padding.destinationImageDescriptor(forSourceImages: s, sourceStates: sourceStates, for: self, suggestedDescriptor: d)
  }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImages s: [MPSImage]) -> MPSImage {
    let d = destinationImageAllocator.image(for: b, imageDescriptor: destinationImageDescriptor(sourceImages: s, sourceStates: nil), kernel: self); encode(commandBuffer: b, sourceImages: s, destinationImage: d); return d
  }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImages s: [MPSImage], destinationImage d: MPSImage) {
    let o = all[0], at = destinationFeatureChannelOffset, x0 = max(0, clipRect.origin.x), y0 = max(0, clipRect.origin.y), w = min(clipRect.size.width, d.width - x0), h = min(clipRect.size.height, d.height - y0); guard w > 0, h > 0 else { return }
    nonisolated(unsafe) let source = s[0], result = d
    _simRun(b) {
      for i in 0..<min(source.numberOfImages, result.numberOfImages) {
        let t = Tensor(source, i).channels(o.from, min(o.most, source.featureChannels - o.from))
        Tensor(w, h, t.channels) { y, to in
          for x in 0..<w {
            var u = o.offset.x + x * o.stepX, v = o.offset.y + y * o.stepY
            if u < 0 || v < 0 || u >= t.width || v >= t.height { if o.edge == .zero || o.edge == .constant { continue }; u = place(u, t.width, o.edge); v = place(v, t.height, o.edge) }
            for c in 0..<t.channels { to[x * t.channels + c] = t[u, v, c] }
          }
        }.write(result, i, x0, y0, at)
      }
    }
  }
  open func encode(commandBuffer b: any MTLCommandBuffer, sourceImages s: [MPSImage], destinationState out: UnsafeMutablePointer<MPSState?>, destinationStateIsTemporary temporary: Bool) -> MPSImage {
    let d = encode(commandBuffer: b, sourceImages: s); out.pointee = resultState(sourceImages: s, sourceStates: nil, destinationImage: d); out.pointee?.isTemporary = temporary; return d
  }
  /// The outer list has one entry for each source, the inner one for each picture of the batch.
  private func turned<T>(_ s: [[T]]) -> [[T]] { (0..<(s.first?.count ?? 0)).map { i in s.map { $0[i] } } }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, sourceImages s: [[MPSImage]]) -> [MPSImage] { turned(s).map { encode(commandBuffer: b, sourceImages: $0) } }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, sourceImages s: [[MPSImage]], destinationImages d: [MPSImage]) { for (s, d) in zip(turned(s), d) { encode(commandBuffer: b, sourceImages: s, destinationImage: d) } }
  open func encodeBatch(commandBuffer b: any MTLCommandBuffer, sourceImages s: [[MPSImage]], destinationStates out: UnsafeMutablePointer<NSArray?>, destinationStateIsTemporary temporary: Bool) -> [MPSImage] {
    let d = encodeBatch(commandBuffer: b, sourceImages: s), t = resultStateBatch(sourceImages: s, sourceStates: nil, destinationImage: d); t?.forEach { $0.isTemporary = temporary }; out.pointee = t.map { NSArray(array: $0) }; return d
  }
  open func resultState(sourceImages s: [MPSImage], sourceStates: [MPSState]?, destinationImage: MPSImage) -> MPSState? {
    let t = MPSNNMultiaryGradientState(resources: nil); t.source = (s[0].width, s[0].height, s[0].featureChannels); t.images = s; t.offsets = all.map(\.offset); return t
  }
  open func resultStateBatch(sourceImages s: [[MPSImage]], sourceStates: [[MPSState]]?, destinationImage d: [MPSImage]) -> [MPSState]? {
    if isResultStateReusedAcrossBatch(), let one = turned(s).first, let to = d.first { return resultState(sourceImages: one, sourceStates: sourceStates?.compactMap(\.first), destinationImage: to).map { t in d.map { _ in t } } }
    let t = zip(turned(s), d).enumerated().compactMap { i, p in resultState(sourceImages: p.0, sourceStates: sourceStates?.compactMap { $0.indices.contains(i) ? $0[i] : nil }, destinationImage: p.1) }; return t.isEmpty ? nil : t
  }
  open func temporaryResultState(commandBuffer: any MTLCommandBuffer, sourceImages s: [MPSImage], sourceStates: [MPSState]?, destinationImage d: MPSImage) -> MPSState? { let t = resultState(sourceImages: s, sourceStates: sourceStates, destinationImage: d); t?.isTemporary = true; return t }
  open func temporaryResultStateBatch(commandBuffer: any MTLCommandBuffer, sourceImages s: [[MPSImage]], sourceStates: [[MPSState]]?, destinationImage d: [MPSImage]) -> [MPSState]? { let t = resultStateBatch(sourceImages: s, sourceStates: sourceStates, destinationImage: d); t?.forEach { $0.isTemporary = true }; return t }
}
