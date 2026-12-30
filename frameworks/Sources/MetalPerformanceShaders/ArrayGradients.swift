import Foundation
import Metal

// The way back through kernels on arrays. A state keeps what the way there knew: its settings and the sizes of its sources.

open class MPSNDArrayGradientState: MPSState {
  var sizes: [[Int]] = [], steps: [Int] = [], axis = 0
}
public final class MPSNDArrayGatherGradientState: MPSNDArrayGradientState {}

open class MPSNDArrayMultiaryGradientKernel: MPSNDArrayMultiaryBase {
  let index: Int
  public init(device: any MTLDevice, sourceCount count: Int, sourceGradientIndex: Int) { index = sourceGradientIndex; super.init(device: device, sourceCount: count) }
  /// Gradient and sources in, the gradient of source `index` out
  func back(_ t: MPSState) -> @Sendable (MPSNDArray, [MPSNDArray], MPSNDArray) -> Void { { g, _, d in g.moveInto(d) } }
  open override func destinationArrayDescriptor(forSourceArrays sources: [MPSNDArray], sourceState: MPSState?) -> MPSNDArrayDescriptor { let s = sources[min(index, sources.count - 1)]; return MPSNDArrayDescriptor(s.dataType, s.sizes) }
  final func run(_ b: any MTLCommandBuffer, _ s: [MPSNDArray], _ g: MPSNDArray, _ t: MPSState, _ d: MPSNDArray) { let back = back(t); _simRun(b) { back(g, s, d) } }
  final func run(_ b: any MTLCommandBuffer, _ s: [MPSNDArray], _ g: MPSNDArray, _ t: MPSState) -> MPSNDArray { let d = destinationArrayAllocator.array(for: b, arrayDescriptor: destinationArrayDescriptor(forSourceArrays: s, sourceState: t), kernel: self); run(b, s, g, t, d); return d }
  open func encode(to b: any MTLCommandBuffer, sourceArrays s: [MPSNDArray], sourceGradient g: MPSNDArray, gradientState t: MPSState) -> MPSNDArray { run(b, s, g, t) }
  open func encode(to b: any MTLCommandBuffer, sourceArrays s: [MPSNDArray], sourceGradient g: MPSNDArray, gradientState t: MPSState, destinationArray d: MPSNDArray) { run(b, s, g, t, d) }
}
open class MPSNDArrayUnaryGradientKernel: MPSNDArrayMultiaryGradientKernel {
  public init(device: any MTLDevice) { super.init(device: device, sourceCount: 1, sourceGradientIndex: 0) }
  open func encode(to b: any MTLCommandBuffer, sourceArray s: MPSNDArray, sourceGradient g: MPSNDArray, gradientState t: MPSState) -> MPSNDArray { run(b, [s], g, t) }
  open func encode(to b: any MTLCommandBuffer, sourceArray s: MPSNDArray, sourceGradient g: MPSNDArray, gradientState t: MPSState, destinationArray d: MPSNDArray) { run(b, [s], g, t, d) }
}
open class MPSNDArrayBinaryPrimaryGradientKernel: MPSNDArrayMultiaryGradientKernel {
  public init(device: any MTLDevice) { super.init(device: device, sourceCount: 2, sourceGradientIndex: 0) }
  open func encode(to b: any MTLCommandBuffer, primarySourceArray p: MPSNDArray, secondarySourceArray s: MPSNDArray, sourceGradient g: MPSNDArray, gradientState t: MPSState) -> MPSNDArray { run(b, [p, s], g, t) }
  open func encode(to b: any MTLCommandBuffer, primarySourceArray p: MPSNDArray, secondarySourceArray s: MPSNDArray, sourceGradient g: MPSNDArray, gradientState t: MPSState, destinationArray d: MPSNDArray) { run(b, [p, s], g, t, d) }
}
open class MPSNDArrayBinarySecondaryGradientKernel: MPSNDArrayMultiaryGradientKernel {
  public init(device: any MTLDevice) { super.init(device: device, sourceCount: 2, sourceGradientIndex: 1) }
  open func encode(to b: any MTLCommandBuffer, primarySourceArray p: MPSNDArray, secondarySourceArray s: MPSNDArray, sourceGradient g: MPSNDArray, gradientState t: MPSState) -> MPSNDArray { run(b, [p, s], g, t) }
  open func encode(to b: any MTLCommandBuffer, primarySourceArray p: MPSNDArray, secondarySourceArray s: MPSNDArray, sourceGradient g: MPSNDArray, gradientState t: MPSState, destinationArray d: MPSNDArray) { run(b, [p, s], g, t, d) }
}
/// Puts every number back where it was taken from, and 0 in between.
public final class MPSNDArrayStridedSliceGradient: MPSNDArrayUnaryGradientKernel {
  override func back(_ t: MPSState) -> @Sendable (MPSNDArray, [MPSNDArray], MPSNDArray) -> Void {
    let steps = (t as? MPSNDArrayGradientState)?.steps ?? []
    return { g, _, d in
      d.fill([Float](repeating: 0, count: d.sizes.reduce(1, *))); let k = d.sizes.indices.map { $0 < steps.count ? steps[$0] : 1 }
      let kept: [Int] = d.sizes.indices.map { (d.sizes[$0] + k[$0] - 1) / k[$0] }, apart: [Int] = d.sizes.indices.map { d.strides[$0] * k[$0] }
      g.moveInto(MPSNDArray(d.data, d.offset, d.dataType, kept, apart, nil, own: true))
    }
  }
}
/// Adds every slice to the place it was picked from.
public final class MPSNDArrayGatherGradient: MPSNDArrayBinaryPrimaryGradientKernel {
  override func back(_ t: MPSState) -> @Sendable (MPSNDArray, [MPSNDArray], MPSNDArray) -> Void {
    let axis = (t as? MPSNDArrayGradientState)?.axis ?? 0
    return { g, s, d in
      let picks = s[1].numbers(), v = g.numbers(), before = d.sizes[..<axis].reduce(1, *), n = d.sizes[axis], after = d.sizes[(axis + 1)...].reduce(1, *); guard v.count == before * after * picks.count else { return }
      var r = [Float](repeating: 0, count: before * n * after)
      for k in 0..<after { for (j, p) in picks.enumerated() where p >= 0 && Int(p) < n { let from = (k * picks.count + j) * before, to = (k * n + Int(p)) * before; for i in 0..<before { r[to + i] += v[from + i] } } }
      d.fill(r)
    }
  }
}
