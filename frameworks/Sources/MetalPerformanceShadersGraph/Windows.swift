import Foundation
import MetalPerformanceShaders

// Convolution, pooling, stencils and resizing: everything that looks at neighbours

/// How a window slides along one dimension
struct Slide {
  var k = 1, stride = 1, dilation = 1, before = 0, after = 0, style = MPSGraphPaddingStyle.explicit, ceil = false
  /// How many places there are, and how much padding comes before
  func over(_ n: Int) -> (out: Int, before: Int) {
    let reach = (k - 1) * dilation + 1
    switch style {
    case .TF_SAME, .ONNX_SAME_LOWER: let out = (n + stride - 1) / stride, all = max((out - 1) * stride + reach - n, 0); return (out, style == .TF_SAME ? all / 2 : (all + 1) / 2)
    case .explicitOffset: return ((n + stride - 1) / stride, before)
    case .TF_VALID: return (max((n - reach) / stride + 1, 0), 0)
    default:
      let room = n + before + after - reach; if room < 0 { return (0, before) }; var out = (room + (ceil ? stride - 1 : 0)) / stride + 1
      // The last window has to start inside.
      if ceil, (out - 1) * stride >= n + before { out -= 1 }; return (out, before)
    }
  }
  /// For every place, which numbers of the window lie on which numbers of the source
  func pairs(_ n: Int) -> [[(k: Int, from: Int)]] { let (out, b) = over(n); return (0..<out).map { o in (0..<k).compactMap { j in let i = o * stride + j * dilation - b; return i >= 0 && i < n ? (j, i) : nil } } }
}
private func turned(_ p: [[(k: Int, from: Int)]], _ n: Int) -> [[(k: Int, from: Int)]] { var r = [[(k: Int, from: Int)]](repeating: [], count: n); for (o, l) in p.enumerated() { for x in l { r[x.from].append((x.k, o)) } }; return r }

// MARK: Convolution

/// Layouts, groups and windows of a convolution. Inside, images are [n, depth, height, width, channels] and weights [depth, height, width, groups, in, out].
private struct Convolving {
  var slides: [Slide], groups = 1, depthwise = false, data: [Int], weights: [Int]
  static func images(_ l: MPSGraphTensorNamedDataLayout) -> [Int] { switch l { case .NHWC: return [0, 1, 2, 3]; case .NCDHW: return [0, 2, 3, 4, 1]; case .NDHWC: return [0, 1, 2, 3, 4]; default: return [0, 2, 3, 1] } }
  static func kernels(_ l: MPSGraphTensorNamedDataLayout) -> [Int] { switch l { case .HWIO: return [0, 1, 2, 3]; case .DHWIO: return [0, 1, 2, 3, 4]; case .OIDHW, .NCDHW: return [2, 3, 4, 1, 0]; case .NHWC: return [1, 2, 3, 0]; case .NDHWC: return [1, 2, 3, 4, 0]; default: return [2, 3, 1, 0] } }
  private func sized(_ w: [Int]) -> [Slide] { var s = slides; for d in 0..<3 { s[d].k = w[d] }; return s }
  private func image(_ v: Value) -> Value { let t = v.transposed(data); return t.shape.count == 4 ? t.reshaped([t.shape[0], 1] + t.shape[1...]) : t }
  private func back(_ v: Value) -> Value { let s = data.count == 4 ? [v.shape[0]] + v.shape[2...] : v.shape; return v.reshaped(s).transposed(data.indices.map { data.firstIndex(of: $0)! }) }
  /// [depth, height, width, groups, in, out], whatever the layout
  private func kernel(_ v: Value) -> Value {
    let t = v.transposed(weights), s = t.shape.count == 4 ? [1] + t.shape : t.shape; if depthwise { return t.reshaped([s[0], s[1], s[2], s[3], 1, s[4]]) }
    return groups == 1 ? t.reshaped([s[0], s[1], s[2], 1, s[3], s[4]]) : t.reshaped([s[0], s[1], s[2], s[3], groups, s[4] / groups]).transposed([0, 1, 2, 4, 3, 5])
  }
  private func unkernel(_ v: Value) -> Value {
    let s = v.shape; var t = depthwise ? v.reshaped([s[0], s[1], s[2], s[3], s[5]]) : groups == 1 ? v.reshaped([s[0], s[1], s[2], s[4], s[5]]) : v.transposed([0, 1, 2, 4, 3, 5]).reshaped([s[0], s[1], s[2], s[4], s[3] * s[5]])
    if weights.count == 4 { t = t.reshaped(Array(t.shape[1...])) }; return t.transposed(weights.indices.map { weights.firstIndex(of: $0)! })
  }
  private func shape(image s: [Int]) -> [Int] { image(Value(ghost: s, .float32)).shape }

  /// The heart of all of it: every place gathers from the places of the source that its list names.
  private func run(_ x: Value, _ w: Value, _ lists: [[[(k: Int, from: Int)]]]) -> Value {
    let (g, a, b) = (w.shape[3], w.shape[4], w.shape[5]), to = [x.shape[0]] + lists.map(\.count) + [g * b], (h, l) = (to[2], to[3]), ci = g * a, co = g * b, ks = w.shape, xs = x.shape
    precondition(xs[4] == ci, "MPSGraph: the weights are for \(ci) channels, and there are \(xs[4])")
    let f: [Float] = x.floats.withUnsafeBufferPointer { x in w.floats.withUnsafeBufferPointer { w in made(to.product) { out in
      out.initialize(repeating: 0, count: to.product); guard let x = x.baseAddress, let w = w.baseAddress else { return }
      each(to[0] * to[1] * h, l * co * a * ks[0] * ks[1] * ks[2] / 2) { row in
        let n = row / (to[1] * h), d = row / h % to[1], y = row % h, line = out + row * l * co
        for q in lists[0][d] { for r in lists[1][y] {
          let from = x + ((n * xs[1] + q.from) * xs[2] + r.from) * xs[3] * ci, kern = w + (q.k * ks[1] + r.k) * ks[2] * g * a * b
          for z in 0..<l { let o = line + z * co; for s in lists[2][z] {
            let i = from + s.from * ci, e = kern + s.k * g * a * b
            if a == 1 && b == 1 { for c in 0..<g { o[c] += i[c] * e[c] } } else { for c in 0..<g { addRows(o + c * b, e + c * a * b, b, i + c * a, 1, a, b) } }
          } }
        } }
      }
    } } }
    return Value(to, x.type, floats: f)
  }
  func forward(_ x: Value, _ w: Value) -> Value {
    let x = image(x), w = kernel(w), s = sized(w.shape); if x.ghost || w.ghost { return back(Value(ghost: [x.shape[0]] + (0..<3).map { s[$0].over(x.shape[$0 + 1]).out } + [w.shape[3] * w.shape[5]], x.type)) }
    return back(run(x, w, (0..<3).map { s[$0].pairs(x.shape[$0 + 1]) }))
  }
  func toData(_ y: Value, _ w: Value, _ to: [Int]) -> Value {
    if y.ghost || w.ghost { return Value(ghost: to, y.type) }; let w = kernel(w), s = sized(w.shape), i = shape(image: to), y = image(y)
    let lists = (0..<3).map { d in let p = s[d].pairs(i[d + 1]); precondition(p.count == y.shape[d + 1], "MPSGraph: a convolution of \(to) doesn't give \(y.shape)"); return turned(p, i[d + 1]) }
    return back(run(y, w.transposed([0, 1, 2, 3, 5, 4]), lists))
  }
  func toWeights(_ y: Value, _ x: Value, _ to: [Int]) -> Value {
    if y.ghost || x.ghost { return Value(ghost: to, y.type) }; let ks = kernel(Value(ghost: to, .float32)).shape, s = sized(ks), x = image(x), y = image(y), (g, a, b) = (ks[3], ks[4], ks[5]), xs = x.shape, ys = y.shape, ci = g * a, co = g * b
    let lists = (0..<3).map { d in var r = [[(from: Int, to: Int)]](repeating: [], count: ks[d]); for (o, l) in s[d].pairs(xs[d + 1]).enumerated() { for p in l { r[p.k].append((p.from, o)) } }; return r }, across = s[2].stride
    let f: [Float] = x.floats.withUnsafeBufferPointer { x in y.floats.withUnsafeBufferPointer { y in made(ks.product) { out in
      out.initialize(repeating: 0, count: ks.product); guard let x = x.baseAddress, let y = y.baseAddress else { return }
      each(ks[0] * ks[1] * ks[2], xs.product * b / 4) { k in
        let w = lists[2][k % ks[2]]; guard let first = w.first else { return }
        for n in 0..<xs[0] { for p in lists[0][k / ks[2] / ks[1]] { for q in lists[1][k / ks[2] % ks[1]] {
          let i = x + (((n * xs[1] + p.from) * xs[2] + q.from) * xs[3] + first.from) * ci, o = y + (((n * ys[1] + p.to) * ys[2] + q.to) * ys[3] + first.to) * co
          for c in 0..<g { for r in 0..<a { addRows(out + ((k * g + c) * a + r) * b, o + c * b, co, i + c * a + r, across * ci, w.count, b) } }
        } } }
      }
    } } }
    return unkernel(Value(ks, y.type, floats: f))
  }
}
extension MPSGraphConvolution2DOpDescriptor {
  fileprivate var way: Convolving { Convolving(slides: [Slide(), Slide(stride: strideInY, dilation: dilationRateInY, before: paddingTop, after: paddingBottom, style: paddingStyle), Slide(stride: strideInX, dilation: dilationRateInX, before: paddingLeft, after: paddingRight, style: paddingStyle)], groups: groups, data: Convolving.images(dataLayout), weights: Convolving.kernels(weightsLayout)) }
}
extension MPSGraphConvolution3DOpDescriptor {
  fileprivate var way: Convolving { Convolving(slides: [Slide(stride: strideInZ, dilation: dilationRateInZ, before: paddingFront, after: paddingBack, style: paddingStyle), Slide(stride: strideInY, dilation: dilationRateInY, before: paddingTop, after: paddingBottom, style: paddingStyle), Slide(stride: strideInX, dilation: dilationRateInX, before: paddingLeft, after: paddingRight, style: paddingStyle)], groups: groups, data: Convolving.images(dataLayout), weights: Convolving.kernels(weightsLayout)) }
}
extension MPSGraphDepthwiseConvolution2DOpDescriptor {
  fileprivate var way: Convolving { Convolving(slides: [Slide(), Slide(stride: strideInY, dilation: dilationRateInY, before: paddingTop, after: paddingBottom, style: paddingStyle), Slide(stride: strideInX, dilation: dilationRateInX, before: paddingLeft, after: paddingRight, style: paddingStyle)], depthwise: true, data: Convolving.images(dataLayout), weights: Convolving.kernels(weightsLayout)) }
}
extension MPSGraphDepthwiseConvolution3DOpDescriptor {
  /// Images here are [n, depth, height, width, channels] already, and the weights one depth, height, width, channel.
  fileprivate var way: Convolving { Convolving(slides: (0..<3).map { Slide(stride: strides[$0].intValue, dilation: dilationRates[$0].intValue, before: paddingValues[$0 * 2].intValue, after: paddingValues[$0 * 2 + 1].intValue, style: paddingStyle) }, depthwise: true, data: [0, 1, 2, 3, 4], weights: [0, 1, 2, 3, 4]) }
}

extension MPSGraph {

  private func convolve(_ x: MPSGraphTensor, _ w: MPSGraphTensor, _ c: Convolving, _ name: String?) -> MPSGraphTensor {
    one("convolution", [x, w], name, { g, x, _, dy in [g.convolveBack(dy, x[1], g.shapeOf(x[0], name: nil), c, nil), g.convolveWeights(dy, x[0], g.shapeOf(x[1], name: nil), c, nil)] }) { c.forward($0[0], $0[1]) }
  }
  private func convolveBack(_ y: MPSGraphTensor, _ w: MPSGraphTensor, _ to: MPSGraphTensor, _ c: Convolving, _ name: String?) -> MPSGraphTensor {
    one("convolutionTranspose", [y, w, to], name, needs: [2], type: y.dataType, { g, x, _, dy in [g.convolve(dy, x[1], c, nil), g.convolveWeights(x[0], dy, g.shapeOf(x[1], name: nil), c, nil), nil] }) { c.toData($0[0], $0[1], $0[2].ints) }
  }
  private func convolveWeights(_ y: MPSGraphTensor, _ x: MPSGraphTensor, _ to: MPSGraphTensor, _ c: Convolving, _ name: String?) -> MPSGraphTensor {
    one("convolutionWeightsGradient", [y, x, to], name, needs: [2], type: y.dataType, { g, x, _, dw in [g.convolve(x[1], dw, c, nil), g.convolveBack(x[0], dw, g.shapeOf(x[1], name: nil), c, nil), nil] }) { c.toWeights($0[0], $0[1], $0[2].ints) }
  }
  open func convolution2D(_ source: MPSGraphTensor, weights: MPSGraphTensor, descriptor d: MPSGraphConvolution2DOpDescriptor, name: String?) -> MPSGraphTensor { convolve(source, weights, d.way, name) }
  open func convolution2DDataGradient(_ y: MPSGraphTensor, weights: MPSGraphTensor, outputShapeTensor s: MPSGraphTensor, forwardConvolutionDescriptor d: MPSGraphConvolution2DOpDescriptor, name: String?) -> MPSGraphTensor { convolveBack(y, weights, s, d.way, name) }
  open func convolution2DDataGradient(_ y: MPSGraphTensor, weights: MPSGraphTensor, outputShape s: [NSNumber], forwardConvolutionDescriptor d: MPSGraphConvolution2DOpDescriptor, name: String?) -> MPSGraphTensor { convolveBack(y, weights, list(s), d.way, name) }
  open func convolution2DWeightsGradient(_ y: MPSGraphTensor, source: MPSGraphTensor, outputShapeTensor s: MPSGraphTensor, forwardConvolutionDescriptor d: MPSGraphConvolution2DOpDescriptor, name: String?) -> MPSGraphTensor { convolveWeights(y, source, s, d.way, name) }
  open func convolution2DWeightsGradient(_ y: MPSGraphTensor, source: MPSGraphTensor, outputShape s: [NSNumber], forwardConvolutionDescriptor d: MPSGraphConvolution2DOpDescriptor, name: String?) -> MPSGraphTensor { convolveWeights(y, source, list(s), d.way, name) }
  open func convolution3D(_ source: MPSGraphTensor, weights: MPSGraphTensor, descriptor d: MPSGraphConvolution3DOpDescriptor, name: String?) -> MPSGraphTensor { convolve(source, weights, d.way, name) }
  open func convolution3DDataGradient(_ y: MPSGraphTensor, weights: MPSGraphTensor, outputShapeTensor s: MPSGraphTensor, forwardConvolutionDescriptor d: MPSGraphConvolution3DOpDescriptor, name: String?) -> MPSGraphTensor { convolveBack(y, weights, s, d.way, name) }
  open func convolution3DDataGradient(_ y: MPSGraphTensor, weights: MPSGraphTensor, outputShape s: [NSNumber], forwardConvolutionDescriptor d: MPSGraphConvolution3DOpDescriptor, name: String?) -> MPSGraphTensor { convolveBack(y, weights, list(s), d.way, name) }
  open func convolution3DWeightsGradient(_ y: MPSGraphTensor, source: MPSGraphTensor, outputShapeTensor s: MPSGraphTensor, forwardConvolutionDescriptor d: MPSGraphConvolution3DOpDescriptor, name: String?) -> MPSGraphTensor { convolveWeights(y, source, s, d.way, name) }
  open func convolution3DWeightsGradient(_ y: MPSGraphTensor, source: MPSGraphTensor, outputShape s: [NSNumber], forwardConvolutionDescriptor d: MPSGraphConvolution3DOpDescriptor, name: String?) -> MPSGraphTensor { convolveWeights(y, source, list(s), d.way, name) }
  open func convolutionTranspose2D(_ source: MPSGraphTensor, weights: MPSGraphTensor, outputShapeTensor s: MPSGraphTensor, descriptor d: MPSGraphConvolution2DOpDescriptor, name: String?) -> MPSGraphTensor { convolveBack(source, weights, s, d.way, name) }
  open func convolutionTranspose2D(_ source: MPSGraphTensor, weights: MPSGraphTensor, outputShape s: [NSNumber], descriptor d: MPSGraphConvolution2DOpDescriptor, name: String?) -> MPSGraphTensor { convolveBack(source, weights, list(s), d.way, name) }
  open func convolutionTranspose2DDataGradient(_ y: MPSGraphTensor, weights: MPSGraphTensor, outputShapeTensor: MPSGraphTensor, forwardConvolutionDescriptor d: MPSGraphConvolution2DOpDescriptor, name: String?) -> MPSGraphTensor { convolve(y, weights, d.way, name) }
  open func convolutionTranspose2DDataGradient(_ y: MPSGraphTensor, weights: MPSGraphTensor, outputShape: [NSNumber], forwardConvolutionDescriptor d: MPSGraphConvolution2DOpDescriptor, name: String?) -> MPSGraphTensor { convolve(y, weights, d.way, name) }
  open func convolutionTranspose2DWeightsGradient(_ y: MPSGraphTensor, weights source: MPSGraphTensor, outputShapeTensor s: MPSGraphTensor, forwardConvolutionDescriptor d: MPSGraphConvolution2DOpDescriptor, name: String?) -> MPSGraphTensor { convolveWeights(source, y, s, d.way, name) }
  open func convolutionTranspose2DWeightsGradient(_ y: MPSGraphTensor, weights source: MPSGraphTensor, outputShape s: [NSNumber], forwardConvolutionDescriptor d: MPSGraphConvolution2DOpDescriptor, name: String?) -> MPSGraphTensor { convolveWeights(source, y, list(s), d.way, name) }
  open func depthwiseConvolution2D(_ source: MPSGraphTensor, weights: MPSGraphTensor, descriptor d: MPSGraphDepthwiseConvolution2DOpDescriptor, name: String?) -> MPSGraphTensor { convolve(source, weights, d.way, name) }
  open func depthwiseConvolution2DDataGradient(_ y: MPSGraphTensor, weights: MPSGraphTensor, outputShape s: [NSNumber], descriptor d: MPSGraphDepthwiseConvolution2DOpDescriptor, name: String?) -> MPSGraphTensor { convolveBack(y, weights, list(s), d.way, name) }
  open func depthwiseConvolution2DWeightsGradient(_ y: MPSGraphTensor, source: MPSGraphTensor, outputShape s: [NSNumber], descriptor d: MPSGraphDepthwiseConvolution2DOpDescriptor, name: String?) -> MPSGraphTensor { convolveWeights(y, source, list(s), d.way, name) }

  /// [..., channels among depth, height, width] as [n, depth, height, width, channels], and back
  private func volumes(_ t: MPSGraphTensor, _ d: MPSGraphDepthwiseConvolution3DOpDescriptor) -> MPSGraphTensor {
    let c = d.channelDimensionIndex < 0 ? d.channelDimensionIndex + 4 : d.channelDimensionIndex; return one("volumes", [t], nil, { g, x, _, dy in [g.unvolumes(dy, g.shapeOf(x[0], name: nil), d)] }) { x in let s = x[0].shape, n = s.count - 4; return x[0].reshaped([s[..<n].reduce(1, *)] + s[n...]).transposed([0] + (0..<4).filter { $0 != c }.map { $0 + 1 } + [c + 1]) }
  }
  private func unvolumes(_ t: MPSGraphTensor, _ like: MPSGraphTensor, _ d: MPSGraphDepthwiseConvolution3DOpDescriptor) -> MPSGraphTensor {
    let c = d.channelDimensionIndex < 0 ? d.channelDimensionIndex + 4 : d.channelDimensionIndex; return one("unvolumes", [t, like], nil, needs: [1], type: t.dataType, { g, _, _, dy in [g.volumes(dy, d), nil] }) { x in var p = [1, 2, 3]; p.insert(4, at: c); let v = x[0].transposed([0] + p); return v.reshaped(x[1].ints.dropLast(4) + v.shape[1...]) }
  }
  /// The weights' multiplier is one.
  private func cubes(_ w: MPSGraphTensor, _ d: MPSGraphDepthwiseConvolution3DOpDescriptor) -> MPSGraphTensor { transpose(volumes(w, d), permutation: [1, 2, 3, 4, 0], name: nil) }
  open func depthwiseConvolution3D(_ source: MPSGraphTensor, weights: MPSGraphTensor, descriptor d: MPSGraphDepthwiseConvolution3DOpDescriptor, name: String?) -> MPSGraphTensor { identity(with: unvolumes(convolve(volumes(source, d), cubes(weights, d), d.way, nil), shapeOf(source, name: nil), d), name: name) }
  open func depthwiseConvolution3DDataGradient(_ y: MPSGraphTensor, weights: MPSGraphTensor, outputShape s: [NSNumber]?, descriptor d: MPSGraphDepthwiseConvolution3DOpDescriptor, name: String?) -> MPSGraphTensor {
    let s = s ?? y.fixed("a gradient without an output shape").map { NSNumber(value: $0) }, x = like(shape: s, y.dataType); return identity(with: gradients(of: [depthwiseConvolution3D(x, weights: weights, descriptor: d, name: nil): y], with: [x])[x]!, name: name)
  }
  open func depthwiseConvolution3DWeightsGradient(_ y: MPSGraphTensor, source: MPSGraphTensor, outputShape s: [NSNumber], descriptor d: MPSGraphDepthwiseConvolution3DOpDescriptor, name: String?) -> MPSGraphTensor {
    let w = like(shape: s, y.dataType); return identity(with: gradients(of: [depthwiseConvolution3D(source, weights: w, descriptor: d, name: nil): y], with: [w])[w]!, name: name)
  }
  private func like(shape s: [NSNumber], _ t: MPSDataType) -> MPSGraphTensor { one("zeros", [], nil, type: t) { _ in Value(0, s.map(\.intValue), t) } }
}

// MARK: Weighted sums along dimensions

/// For every place along a dimension, what it takes from where and how much of it
typealias Taps = [[(from: Int, much: Float)]]
extension Value {
  func along(_ axis: Int, _ taps: Taps) -> Value {
    var to = shape; to[axis] = taps.count; if ghost { return Value(ghost: to, type) }
    let n = shape[axis], inner = shape[(axis + 1)...].reduce(1, *), outer = shape[..<axis].reduce(1, *), m = taps.count, from = floats
    return Value(to, type, floats: from.withUnsafeBufferPointer { x in made(to.product) { o in
      o.initialize(repeating: 0, count: to.product); each(outer * m, inner * max(1, taps.first?.count ?? 1)) { r in let y = o + r * inner, p = x.baseAddress! + r / m * n * inner; for t in taps[r % m] { let q = p + t.from * inner, a = t.much; for k in 0..<inner { y[k] += a * q[k] } } }
    } })
  }
}
private func turned(_ t: Taps, _ n: Int) -> Taps { var r = Taps(repeating: [], count: n); for (o, l) in t.enumerated() { for x in l { r[x.from].append((o, x.much)) } }; return r }

extension MPSGraph {
  /// Weighted sums along some dimensions, whose taps follow from the shape and the other inputs
  private func weigh(_ title: String, _ x: MPSGraphTensor, _ others: [MPSGraphTensor], _ name: String?, _ taps: @escaping (_ shape: [Int], _ others: [Value]) -> [Int: Taps]) -> MPSGraphTensor {
    one(title, [x] + others, name, needs: Array(others.indices.map { $0 + 1 }), type: x.dataType, { g, x, _, dy in [g.weighBack(title, dy, x[0], others, nil, taps)] + others.map { _ in nil } }) { v in taps(v[0].shape, Array(v[1...])).sorted { $0.key < $1.key }.reduce(v[0]) { $0.along($1.key, $1.value) } }
  }
  private func weighBack(_ title: String, _ d: MPSGraphTensor, _ like: MPSGraphTensor, _ others: [MPSGraphTensor], _ name: String?, _ taps: @escaping ([Int], [Value]) -> [Int: Taps]) -> MPSGraphTensor {
    one(title + "Gradient", [d, like] + others, name, type: d.dataType, { g, x, _, dy in [g.weigh(title, dy, others, nil, taps), nil] + others.map { _ in nil } }) { v in
      let s = v[1].shape; return v.contains(where: \.ghost) ? Value(ghost: s, v[0].type) : taps(s, Array(v[2...])).sorted { $0.key < $1.key }.reduce(v[0]) { $0.along($1.key, turned($1.value, s[$1.key])) }
    }
  }
}

// MARK: Pooling

/// A window over four dimensions of a tensor
private struct Pool {
  var slides: [Slide], order = [0, 1, 2, 3], indices: MPSGraphPoolingReturnIndicesMode, type: MPSDataType, zeros = false
  init(_ d: MPSGraphPooling2DOpDescriptor) {
    let y = Slide(k: d.kernelHeight, stride: d.strideInY, dilation: d.dilationRateInY, before: d.paddingTop, after: d.paddingBottom, style: d.paddingStyle, ceil: d.ceilMode), x = Slide(k: d.kernelWidth, stride: d.strideInX, dilation: d.dilationRateInX, before: d.paddingLeft, after: d.paddingRight, style: d.paddingStyle, ceil: d.ceilMode)
    slides = d.dataLayout == .NHWC ? [Slide(), y, x, Slide()] : [Slide(), Slide(), y, x]; indices = d.returnIndicesMode; type = d.returnIndicesDataType; zeros = d.includeZeroPadToAverage
  }
  init(_ d: MPSGraphPooling4DOpDescriptor) {
    slides = (0..<4).map { Slide(k: d.kernelSizes[$0].intValue, stride: d.strides[$0].intValue, dilation: d.dilationRates[$0].intValue, before: d.paddingValues[$0 * 2].intValue, after: d.paddingValues[$0 * 2 + 1].intValue, style: d.paddingStyle, ceil: d.ceilMode) }
    indices = d.returnIndicesMode; type = d.returnIndicesDataType; zeros = d.includeZeroPadToAverage
  }
  func over(_ s: [Int]) -> [Int] { let e = s.count - 4; return s.enumerated().map { $0.offset < e ? $0.element : slides[$0.offset - e].over($0.element).out } }
  func taps(_ s: [Int], average: Bool) -> [Int: Taps] {
    var r = [Int: Taps](); let e = s.count - 4
    for (d, w) in slides.enumerated() where w.k > 1 || w.stride > 1 || w.before + w.after != 0 { r[d + e] = w.pairs(s[d + e]).map { l in let much = average ? 1 / Float(zeros ? w.k : max(1, l.count)) : 1; return l.map { ($0.from, much) } } }
    return r
  }
  /// The largest numbers and where they are
  func most(_ v: Value) -> (Value, [Int]) {
    let e = v.shape.count - 4; var x = v, at: [Int]?
    for d in slides.indices.reversed() where slides[d].k > 1 || slides[d].stride > 1 || slides[d].before + slides[d].after != 0 {
      let a = d + e, lists = slides[d].pairs(x.shape[a]).map { $0.map(\.from) }, n = x.shape[a], inner = x.shape[(a + 1)...].reduce(1, *), outer = x.shape[..<a].reduce(1, *), m = lists.count, f = x.floats; var to = x.shape; to[a] = m
      let from: [Int] = f.withUnsafeBufferPointer { f in made(to.product) { o in each(outer * m, inner * max(1, slides[d].k)) { r in
        let base = r / m * n * inner, l = lists[r % m]; for k in 0..<inner { guard let first = l.first else { o[r * inner + k] = -1; continue }; var best = base + first * inner + k; for i in l.dropFirst() { let p = base + i * inner + k; if f[p] > f[best] { best = p } }; o[r * inner + k] = best }
      } } }
      at = at.map { old in from.map { $0 < 0 ? -1 : old[$0] } } ?? from; x = x.picked(to, from, other: v.type.isFloat ? -.infinity : 0)
    }
    return (x, at ?? Array(0..<v.count))
  }
  private var flat: (local: Bool, dims: Int) { let m = Int(indices.rawValue); return m == 0 ? (false, 4) : ((m - 1) / 4 == 1, (m - 1) % 4 + 1) }
  /// Places in the whole tensor as the numbers an app sees
  func told(_ at: [Int], _ s: [Int], _ out: [Int]) -> [Int] {
    let (local, dims) = flat, steps = s.steps, own = out.steps, e = s.count - 4, sizes = local ? slides.map(\.k) : Array(s[e...]), inner = sizes.steps
    return at.enumerated().map { o, p in
      var r = 0; for d in 4 - dims..<4 { var x = p / steps[d + e] % s[d + e]; if local { let w = slides[d]; x = (x - (o / own[d + e] % out[d + e] * w.stride - w.over(s[d + e]).before)) / w.dilation }; r += x * inner[d] }; return r
    }
  }
  func untold(_ v: [Int], _ s: [Int], _ out: [Int]) -> [Int] {
    let (local, dims) = flat, steps = s.steps, own = out.steps, e = s.count - 4, sizes = local ? slides.map(\.k) : Array(s[e...]), inner = sizes.steps
    return v.enumerated().map { o, r in
      var p = 0
      for d in s.indices {
        let c = o / own[d] % out[d]; guard d >= e else { p += c * steps[d]; continue }
        let w = slides[d - e], start = c * w.stride - w.over(s[d]).before; if d - e < 4 - dims { p += max(0, start) * steps[d]; continue }
        let x = r / inner[d - e] % sizes[d - e]; p += (local ? start + x * w.dilation : x) * steps[d]
      }
      return p
    }
  }
}
extension MPSGraph {
  private func maximum(_ x: MPSGraphTensor, _ p: Pool, _ name: String?) -> [MPSGraphTensor] {
    add("maxPooling", [x], name, outputs: 2, types: [x.dataType, p.type], gradient: { g, x, y, dy in [dy[0].map { g.most($0, x[0], p, nil) }] }) { x, _ in
      let to = p.over(x[0].shape); if x[0].ghost { return [Value(ghost: to, x[0].type), Value(ghost: to, p.type)] }; let (v, at) = p.most(x[0]); return [v, Value(to, p.type, ints: p.told(at, x[0].shape, to))]
    }
  }
  private func most(_ d: MPSGraphTensor, _ x: MPSGraphTensor, _ p: Pool, _ name: String?) -> MPSGraphTensor { one("maxPoolingGradient", [d, x], name) { $0[0].ghost || $0[1].ghost ? Value(ghost: $0[1].shape, $0[0].type) : $0[0].gathered(at: p.most($0[1]).1, in: $0[1].shape) } }
  private func most(_ d: MPSGraphTensor, _ indices: MPSGraphTensor, _ s: MPSGraphTensor, _ p: Pool, _ name: String?) -> MPSGraphTensor { one("maxPoolingGradient", [d, indices, s], name, needs: [2]) { v in let s = v[2].ints; return v.contains(where: \.ghost) ? Value(ghost: s, v[0].type) : v[0].gathered(at: p.untold(v[1].ints, s, v[0].shape), in: s) } }
  private func average(_ x: MPSGraphTensor, _ p: Pool, _ name: String?) -> MPSGraphTensor { weigh("avgPooling", x, [], name) { s, _ in p.taps(s, average: true) } }
  open func maxPooling2D(withSourceTensor x: MPSGraphTensor, descriptor d: MPSGraphPooling2DOpDescriptor, name: String?) -> MPSGraphTensor { maximum(x, Pool(d), name)[0] }
  open func maxPooling2DReturnIndices(_ x: MPSGraphTensor, descriptor d: MPSGraphPooling2DOpDescriptor, name: String?) -> [MPSGraphTensor] { maximum(x, Pool(d), name) }
  open func maxPooling4D(_ x: MPSGraphTensor, descriptor d: MPSGraphPooling4DOpDescriptor, name: String?) -> MPSGraphTensor { maximum(x, Pool(d), name)[0] }
  open func maxPooling4DReturnIndices(_ x: MPSGraphTensor, descriptor d: MPSGraphPooling4DOpDescriptor, name: String?) -> [MPSGraphTensor] { maximum(x, Pool(d), name) }
  open func maxPooling2DGradient(withGradientTensor g: MPSGraphTensor, sourceTensor x: MPSGraphTensor, descriptor d: MPSGraphPooling2DOpDescriptor, name: String?) -> MPSGraphTensor { most(g, x, Pool(d), name) }
  open func maxPooling4DGradient(_ g: MPSGraphTensor, source x: MPSGraphTensor, descriptor d: MPSGraphPooling4DOpDescriptor, name: String?) -> MPSGraphTensor { most(g, x, Pool(d), name) }
  open func maxPooling2DGradient(withGradientTensor g: MPSGraphTensor, indicesTensor: MPSGraphTensor, outputShapeTensor s: MPSGraphTensor, descriptor d: MPSGraphPooling2DOpDescriptor, name: String?) -> MPSGraphTensor { most(g, indicesTensor, s, Pool(d), name) }
  open func maxPooling2DGradient(withGradientTensor g: MPSGraphTensor, indicesTensor: MPSGraphTensor, outputShape s: [NSNumber], descriptor d: MPSGraphPooling2DOpDescriptor, name: String?) -> MPSGraphTensor { most(g, indicesTensor, list(s), Pool(d), name) }
  open func maxPooling4DGradient(withGradientTensor g: MPSGraphTensor, indicesTensor: MPSGraphTensor, outputShapeTensor s: MPSGraphTensor, descriptor d: MPSGraphPooling4DOpDescriptor, name: String?) -> MPSGraphTensor { most(g, indicesTensor, s, Pool(d), name) }
  open func maxPooling4DGradient(withGradientTensor g: MPSGraphTensor, indicesTensor: MPSGraphTensor, outputShape s: [NSNumber], descriptor d: MPSGraphPooling4DOpDescriptor, name: String?) -> MPSGraphTensor { most(g, indicesTensor, list(s), Pool(d), name) }
  open func avgPooling2D(withSourceTensor x: MPSGraphTensor, descriptor d: MPSGraphPooling2DOpDescriptor, name: String?) -> MPSGraphTensor { average(x, Pool(d), name) }
  open func avgPooling4D(_ x: MPSGraphTensor, descriptor d: MPSGraphPooling4DOpDescriptor, name: String?) -> MPSGraphTensor { average(x, Pool(d), name) }
  open func avgPooling2DGradient(withGradientTensor g: MPSGraphTensor, sourceTensor x: MPSGraphTensor, descriptor d: MPSGraphPooling2DOpDescriptor, name: String?) -> MPSGraphTensor { let p = Pool(d); return weighBack("avgPooling", g, x, [], name) { s, _ in p.taps(s, average: true) } }
  open func avgPooling4DGradient(_ g: MPSGraphTensor, source x: MPSGraphTensor, descriptor d: MPSGraphPooling4DOpDescriptor, name: String?) -> MPSGraphTensor { let p = Pool(d); return weighBack("avgPooling", g, x, [], name) { s, _ in p.taps(s, average: true) } }
  open func L2NormPooling4D(_ x: MPSGraphTensor, descriptor d: MPSGraphPooling4DOpDescriptor, name: String?) -> MPSGraphTensor { let p = Pool(d); return squareRoot(with: weigh("sumPooling", square(with: x, name: nil), [], nil) { s, _ in p.taps(s, average: false) }, name: name) }
  open func L2NormPooling4DGradient(_ g: MPSGraphTensor, source x: MPSGraphTensor, descriptor d: MPSGraphPooling4DOpDescriptor, name: String?) -> MPSGraphTensor {
    let p = Pool(d); return multiplication(x, weighBack("sumPooling", divisionNoNaN(g, L2NormPooling4D(x, descriptor: d, name: nil), name: nil), x, [], nil) { s, _ in p.taps(s, average: false) }, name: name)
  }

  // MARK: Windows as columns

  /// [n, channels, places in the window, windows]
  private func columns(_ x: Value, _ d: MPSGraphImToColOpDescriptor, _ fill: Double) -> Value {
    let first = d.dataLayout != .NHWC, x = first ? x : x.transposed([0, 3, 1, 2]), s = x.shape, y = Slide(k: d.kernelHeight, stride: d.strideInY, dilation: d.dilationRateInY, before: d.paddingTop, after: d.paddingBottom), z = Slide(k: d.kernelWidth, stride: d.strideInX, dilation: d.dilationRateInX, before: d.paddingLeft, after: d.paddingRight)
    let (h, w) = (y.over(s[2]).out, z.over(s[3]).out), to = [s[0], s[1], y.k * z.k, h * w]; if x.ghost { let g = Value(ghost: to, x.type); return first ? g : g.transposed([0, 3, 2, 1]) }
    var places = [Int](); for a in 0..<y.k { for b in 0..<z.k { for i in 0..<h { for j in 0..<w { let r = i * y.stride + a * y.dilation - y.before, c = j * z.stride + b * z.dilation - z.before; places.append(r >= 0 && r < s[2] && c >= 0 && c < s[3] ? r * s[3] + c : -1) } } } }
    let v = x.picked(to, (0..<s[0] * s[1]).flatMap { m in places.map { $0 < 0 ? -1 : m * s[2] * s[3] + $0 } }, other: fill); return first ? v : v.transposed([0, 3, 2, 1])
  }
  open func imToCol(_ x: MPSGraphTensor, descriptor d: MPSGraphImToColOpDescriptor, name: String?) -> MPSGraphTensor { let d = d.copy() as! MPSGraphImToColOpDescriptor; return move("imToCol", x, [], name) { [unowned self] x, _, fill in columns(x, d, fill) } }
  open func colToIm(_ x: MPSGraphTensor, outputShape: [NSNumber], descriptor d: MPSGraphImToColOpDescriptor, name: String?) -> MPSGraphTensor {
    let d = d.copy() as! MPSGraphImToColOpDescriptor, s = outputShape.map(\.intValue); return one("colToIm", [x], name, { g, _, _, dy in [g.imToCol(dy, descriptor: d, name: nil)] }) { [unowned self] x in x[0].ghost ? Value(ghost: s, x[0].type) : x[0].gathered(at: columns(.places(s), d, -1).i, in: s) }
  }

  // MARK: Stencils

  open func stencil(withSourceTensor source: MPSGraphTensor, weightsTensor: MPSGraphTensor, descriptor d: MPSGraphStencilOpDescriptor, name: String?) -> MPSGraphTensor {
    let d = d.copy() as! MPSGraphStencilOpDescriptor, mode = d.reductionMode, place = mode == .argumentMin || mode == .argumentMax
    /// For every place of the window and every dimension, where to read
    func reads(_ s: [Int], _ k: [Int]) -> ([Int], [[[Int]]]) {
      let e = s.count - 4, w = (0..<4).map { Slide(k: k[$0], stride: d.strides[$0].intValue, dilation: d.dilationRates[$0].intValue, before: d.paddingStyle == .explicitOffset ? -d.offsets[$0].intValue : d.explicitPadding[$0 * 2].intValue, after: d.explicitPadding[$0 * 2 + 1].intValue, style: d.paddingStyle) }
      let all = (0..<4).map { a in let (n, b) = w[a].over(s[a + e]); return (0..<k[a]).map { j in (0..<n).map { inside($0 * w[a].stride + j * w[a].dilation - b, s[a + e], d.boundaryMode) ?? -1 } } }
      return (s[..<e] + all.map { $0[0].count }, all)
    }
    func lists(_ all: [[[Int]]], _ s: [Int], _ k: [Int], _ j: Int) -> [Int] { let steps = k.steps, e = s.count - 4; return crossed(s[..<e].map { Array(0..<$0) } + (0..<4).map { all[$0][j / steps[$0] % k[$0]] }, s) }
    return one("stencil", [source, weightsTensor], name, type: place ? .int32 : source.dataType, mode != .sum ? nil : { g, x, _, dy in [
      g.one("stencilGradient", [dy, x[0], x[1]], nil) { v in
        let s = v[1].shape; if v.contains(where: \.ghost) { return Value(ghost: s, v[0].type) }; let (_, all) = reads(s, v[2].shape)
        return (0..<v[2].count).reduce(Value(0, s, v[0].type)) { sum, j in let w = v[2].f[j]; return sum.scattered(mapped(v[0]) { $0 * w }, at: lists(all, s, v[2].shape, j), .add) }
      }, g.one("stencilWeightsGradient", [dy, x[0], x[1]], nil) { v in
        if v.contains(where: \.ghost) { return Value(ghost: v[2].shape, v[0].type) }; let (_, all) = reads(v[1].shape, v[2].shape)
        return Value(v[2].shape, v[0].type, floats: (0..<v[2].count).map { j in zip(v[0].f, v[1].picked(v[0].shape, lists(all, v[1].shape, v[2].shape, j), other: Double(d.paddingConstant)).f).reduce(0) { $0 + $1.0 * $1.1 } })
      }] }) { v in
      let (to, all) = reads(v[0].shape, v[1].shape); if v[0].ghost || v[1].ghost { return Value(ghost: to, place ? .int32 : v[0].type) }
      var best: Value?, at = Value(0, to, .int32); let fill = d.boundaryMode == .constant ? Double(d.paddingConstant) : 0
      for j in 0..<v[1].count {
        let w = v[1].f[j], x = mapped(v[0].picked(to, lists(all, v[0].shape, v[1].shape, j), other: fill)) { $0 * w }; guard let old = best else { best = x; continue }
        switch mode {
        case .sum: best = pairwise(old, x) { $0 + $1 }; case .product: best = pairwise(old, x) { $0 * $1 }; case .min: best = pairwise(old, x) { min($0, $1) }; case .max: best = pairwise(old, x) { max($0, $1) }
        case .argumentMin, .argumentMax: for k in 0..<x.count where mode == .argumentMin ? x.f[k] < best!.f[k] : x.f[k] > best!.f[k] { best!.f[k] = x.f[k]; at.i[k] = j }
        }
      }
      return place ? at : best!
    }
  }
}

// MARK: Resizing

private func rounded(_ x: Float, _ m: MPSGraphResizeNearestRoundingMode) -> Int {
  switch m {
  case .roundPreferCeil: return Int((x + 0.5).rounded(.down)); case .roundPreferFloor: return Int((x - 0.5).rounded(.up)); case .ceil: return Int(x.rounded(.up)); case .floor: return Int(x.rounded(.down)); case .roundToEven: return Int(x.rounded(.toNearestOrEven))
  case .roundToOdd: let f = x.rounded(.down); return x - f == 0.5 ? (Int(f) & 1 == 1 ? Int(f) : Int(f) + 1) : Int(x.rounded())
  }
}
private enum Fit { case centered(Bool, corners: Bool), given }
private struct Resizing {
  var linear = false, rounding = MPSGraphResizeNearestRoundingMode.roundPreferCeil, fit: Fit, layout: MPSGraphTensorNamedDataLayout? = nil
  /// Which dimensions the size speaks of
  func dims(_ rank: Int) -> [Int] { switch layout { case nil: return Array(0..<rank); case .NHWC, .HWC: return [rank - 3, rank - 2]; default: return [rank - 2, rank - 1] } }
  func taps(_ s: [Int], _ size: [Int], _ scale: [Float], _ offset: [Float]) -> [Int: Taps] {
    var r = [Int: Taps]()
    for (k, d) in dims(s.count).enumerated() {
      let n = s[d], m = size[k]; var by = Float(m) / Float(n), move: Float = 0
      switch fit { case .centered(let center, let corners): if corners { by = n > 1 && m > 1 ? Float(m - 1) / Float(n - 1) : by } else if center { move = by * 0.5 - 0.5 }; case .given: by = scale[k]; move = offset[k] }
      if n == m && by == 1 && move == 0 { continue }
      r[d] = (0..<m).map { o in
        let x = (Float(o) - move) / by; func near(_ i: Int) -> Int { min(max(i, 0), n - 1) }
        if !linear { return [(near(rounded(x, rounding)), 1)] }; let low = x.rounded(.down), t = x - low, a = near(Int(low)), b = near(Int(low) + 1); return a == b || t == 0 ? [(from: a, much: Float(1))] : [(from: a, much: 1 - t), (from: b, much: t)]
      }
    }
    return r
  }
}
extension MPSGraph {
  private func taps(_ r: Resizing, given pair: Bool = false) -> ([Int], [Value]) -> [Int: Taps] {
    { s, o in if pair { let f = o[1].floats, n = f.count / 2; return r.taps(s, o[0].ints, Array(f[..<n]), Array(f[n...])) }; return r.taps(s, o[0].ints, o.count > 1 ? o[1].floats : [], o.count > 2 ? o[2].floats : []) }
  }
  /// A gradient has the size of what came out.
  private func sized(_ g: MPSGraphTensor, _ r: Resizing) -> MPSGraphTensor { if let s = g.sizes, !s.contains(-1) { return list(r.dims(s.count).map { s[$0] }) }; return one("shapeOf", [g], nil, type: .int32) { v in let d = r.dims(v[0].shape.count); return v[0].ghost ? Value(ghost: [d.count], .int32) : Value([d.count], .int32, ints: d.map { v[0].shape[$0] }) } }
  private func resize(_ x: MPSGraphTensor, _ size: MPSGraphTensor, _ others: [MPSGraphTensor] = [], _ r: Resizing, _ name: String?) -> MPSGraphTensor { let go = taps(r, given: others.count == 1); return weigh("resize", x, [size] + others, name, go) }
  private func resizeBack(_ g: MPSGraphTensor, _ x: MPSGraphTensor, _ others: [MPSGraphTensor] = [], _ r: Resizing, _ name: String?) -> MPSGraphTensor { weighBack("resize", g, x, [sized(g, r)] + others, name, taps(r, given: others.count == 1)) }
  open func resize(_ x: MPSGraphTensor, size: [NSNumber], mode: MPSGraphResizeMode, centerResult: Bool, alignCorners: Bool, layout: MPSGraphTensorNamedDataLayout, name: String?) -> MPSGraphTensor { resize(x, sizeTensor: list(size), mode: mode, centerResult: centerResult, alignCorners: alignCorners, layout: layout, name: name) }
  open func resize(_ x: MPSGraphTensor, sizeTensor s: MPSGraphTensor, mode: MPSGraphResizeMode, centerResult c: Bool, alignCorners a: Bool, layout: MPSGraphTensorNamedDataLayout, name: String?) -> MPSGraphTensor { resize(x, s, [], Resizing(linear: mode == .bilinear, fit: .centered(c, corners: a), layout: layout), name) }
  open func resize(_ x: MPSGraphTensor, sizeTensor s: MPSGraphTensor, mode: MPSGraphResizeMode, centerResult c: Bool, alignCorners a: Bool, name: String?) -> MPSGraphTensor { resize(x, s, [], Resizing(linear: mode == .bilinear, fit: .centered(c, corners: a)), name) }
  open func resize(_ x: MPSGraphTensor, sizeTensor s: MPSGraphTensor, scaleOffsetTensor o: MPSGraphTensor, mode: MPSGraphResizeMode, layout: MPSGraphTensorNamedDataLayout, name: String?) -> MPSGraphTensor { resize(x, s, [o], Resizing(linear: mode == .bilinear, fit: .given, layout: layout), name) }
  open func resize(_ x: MPSGraphTensor, sizeTensor s: MPSGraphTensor, scaleTensor: MPSGraphTensor, offsetTenor: MPSGraphTensor, mode: MPSGraphResizeMode, name: String?) -> MPSGraphTensor { resize(x, s, [scaleTensor, offsetTenor], Resizing(linear: mode == .bilinear, fit: .given), name) }
  open func resizeBilinear(_ x: MPSGraphTensor, sizeTensor s: MPSGraphTensor, centerResult c: Bool, alignCorners a: Bool, layout: MPSGraphTensorNamedDataLayout, name: String?) -> MPSGraphTensor { resize(x, s, [], Resizing(linear: true, fit: .centered(c, corners: a), layout: layout), name) }
  open func resizeBilinear(_ x: MPSGraphTensor, sizeTensor s: MPSGraphTensor, centerResult c: Bool, alignCorners a: Bool, name: String?) -> MPSGraphTensor { resize(x, s, [], Resizing(linear: true, fit: .centered(c, corners: a)), name) }
  open func resizeBilinear(_ x: MPSGraphTensor, sizeTensor s: MPSGraphTensor, scaleOffsetTensor o: MPSGraphTensor, layout: MPSGraphTensorNamedDataLayout, name: String?) -> MPSGraphTensor { resize(x, s, [o], Resizing(linear: true, fit: .given, layout: layout), name) }
  open func resizeBilinear(_ x: MPSGraphTensor, sizeTensor s: MPSGraphTensor, scaleTensor: MPSGraphTensor, offsetTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { resize(x, s, [scaleTensor, offsetTensor], Resizing(linear: true, fit: .given), name) }
  open func resizeNearest(_ x: MPSGraphTensor, sizeTensor s: MPSGraphTensor, nearestRoundingMode n: MPSGraphResizeNearestRoundingMode, centerResult c: Bool, alignCorners a: Bool, layout: MPSGraphTensorNamedDataLayout, name: String?) -> MPSGraphTensor { resize(x, s, [], Resizing(rounding: n, fit: .centered(c, corners: a), layout: layout), name) }
  open func resizeNearest(_ x: MPSGraphTensor, sizeTensor s: MPSGraphTensor, nearestRoundingMode n: MPSGraphResizeNearestRoundingMode, centerResult c: Bool, alignCorners a: Bool, name: String?) -> MPSGraphTensor { resize(x, s, [], Resizing(rounding: n, fit: .centered(c, corners: a)), name) }
  open func resizeNearest(_ x: MPSGraphTensor, sizeTensor s: MPSGraphTensor, scaleOffsetTensor o: MPSGraphTensor, nearestRoundingMode n: MPSGraphResizeNearestRoundingMode, layout: MPSGraphTensorNamedDataLayout, name: String?) -> MPSGraphTensor { resize(x, s, [o], Resizing(rounding: n, fit: .given, layout: layout), name) }
  open func resizeNearest(_ x: MPSGraphTensor, sizeTensor s: MPSGraphTensor, scaleTensor: MPSGraphTensor, offsetTensor: MPSGraphTensor, nearestRoundingMode n: MPSGraphResizeNearestRoundingMode, name: String?) -> MPSGraphTensor { resize(x, s, [scaleTensor, offsetTensor], Resizing(rounding: n, fit: .given), name) }
  open func resize(withGradientTensor g: MPSGraphTensor, input: MPSGraphTensor, mode: MPSGraphResizeMode, centerResult c: Bool, alignCorners a: Bool, layout: MPSGraphTensorNamedDataLayout, name: String?) -> MPSGraphTensor { resizeBack(g, input, [], Resizing(linear: mode == .bilinear, fit: .centered(c, corners: a), layout: layout), name) }
  open func resize(withGradientTensor g: MPSGraphTensor, input: MPSGraphTensor, scaleOffsetTensor o: MPSGraphTensor, mode: MPSGraphResizeMode, layout: MPSGraphTensorNamedDataLayout, name: String?) -> MPSGraphTensor { resizeBack(g, input, [o], Resizing(linear: mode == .bilinear, fit: .given, layout: layout), name) }
  open func resize(withGradientTensor g: MPSGraphTensor, input: MPSGraphTensor, scale: MPSGraphTensor, offsetTensor: MPSGraphTensor, mode: MPSGraphResizeMode, name: String?) -> MPSGraphTensor { resizeBack(g, input, [scale, offsetTensor], Resizing(linear: mode == .bilinear, fit: .given), name) }
  open func resizeBilinear(withGradientTensor g: MPSGraphTensor, input: MPSGraphTensor, centerResult c: Bool, alignCorners a: Bool, layout: MPSGraphTensorNamedDataLayout, name: String?) -> MPSGraphTensor { resizeBack(g, input, [], Resizing(linear: true, fit: .centered(c, corners: a), layout: layout), name) }
  open func resizeBilinear(withGradientTensor g: MPSGraphTensor, input: MPSGraphTensor, scaleOffsetTensor o: MPSGraphTensor, layout: MPSGraphTensorNamedDataLayout, name: String?) -> MPSGraphTensor { resizeBack(g, input, [o], Resizing(linear: true, fit: .given, layout: layout), name) }
  open func resizeBilinear(withGradientTensor g: MPSGraphTensor, input: MPSGraphTensor, scale: MPSGraphTensor, offsetTensor: MPSGraphTensor, name: String?) -> MPSGraphTensor { resizeBack(g, input, [scale, offsetTensor], Resizing(linear: true, fit: .given), name) }
  open func resizeNearest(withGradientTensor g: MPSGraphTensor, input: MPSGraphTensor, nearestRoundingMode n: MPSGraphResizeNearestRoundingMode, centerResult c: Bool, alignCorners a: Bool, layout: MPSGraphTensorNamedDataLayout, name: String?) -> MPSGraphTensor { resizeBack(g, input, [], Resizing(rounding: n, fit: .centered(c, corners: a), layout: layout), name) }
  open func resizeNearest(withGradientTensor g: MPSGraphTensor, input: MPSGraphTensor, scaleOffsetTensor o: MPSGraphTensor, nearestRoundingMode n: MPSGraphResizeNearestRoundingMode, layout: MPSGraphTensorNamedDataLayout, name: String?) -> MPSGraphTensor { resizeBack(g, input, [o], Resizing(rounding: n, fit: .given, layout: layout), name) }
  open func resizeNearest(withGradientTensor g: MPSGraphTensor, input: MPSGraphTensor, scale: MPSGraphTensor, offsetTensor: MPSGraphTensor, nearestRoundingMode n: MPSGraphResizeNearestRoundingMode, name: String?) -> MPSGraphTensor { resizeBack(g, input, [scale, offsetTensor], Resizing(rounding: n, fit: .given), name) }

  // MARK: Reading at coordinates

  open func sampleGrid(withSourceTensor x: MPSGraphTensor, coordinateTensor: MPSGraphTensor, layout: MPSGraphTensorNamedDataLayout, normalizeCoordinates: Bool, relativeCoordinates: Bool, alignCorners: Bool, paddingMode: MPSGraphPaddingMode, samplingMode: MPSGraphResizeMode, constantValue: Double, name: String?) -> MPSGraphTensor {
    sample(x, coordinateTensor, layout, normalizeCoordinates, relativeCoordinates, alignCorners, paddingMode, samplingMode == .bilinear, .roundPreferCeil, constantValue, name)
  }
  open func sampleGrid(withSourceTensor x: MPSGraphTensor, coordinateTensor: MPSGraphTensor, layout: MPSGraphTensorNamedDataLayout, normalizeCoordinates: Bool, relativeCoordinates: Bool, alignCorners: Bool, paddingMode: MPSGraphPaddingMode, nearestRoundingMode: MPSGraphResizeNearestRoundingMode, constantValue: Double, name: String?) -> MPSGraphTensor {
    sample(x, coordinateTensor, layout, normalizeCoordinates, relativeCoordinates, alignCorners, paddingMode, false, nearestRoundingMode, constantValue, name)
  }
  private func sample(_ x: MPSGraphTensor, _ at: MPSGraphTensor, _ layout: MPSGraphTensorNamedDataLayout, _ normal: Bool, _ relative: Bool, _ corners: Bool, _ pad: MPSGraphPaddingMode, _ linear: Bool, _ round: MPSGraphResizeNearestRoundingMode, _ fill: Double, _ name: String?) -> MPSGraphTensor {
    let last = layout == .NHWC
    /// For every sample up to four places in the image and how much of each
    func reads(_ c: Value, _ h: Int, _ w: Int) -> [[(Int, Float)]] {
      let f = c.floats, (oh, ow) = (c.shape[1], c.shape[2])
      func along(_ g: Float, _ k: Int, _ out: Int, _ n: Int) -> [(Int, Float)] {
        var x = g; if normal { x = corners ? (g + 1) / 2 * Float(n - 1) : ((g + 1) * Float(n) - 1) / 2 } else if !corners && !relative { x = g - 0.5 }
        if relative { let own = corners ? (out > 1 ? Float(k) / Float(out - 1) * Float(n - 1) : 0) : (Float(k) + 0.5) / Float(out) * Float(n) - 0.5; x = own + (normal ? (corners ? g / 2 * Float(n - 1) : g / 2 * Float(n)) : g) }
        func to(_ i: Int) -> Int { inside(i, n, pad) ?? -1 }; if !x.isFinite { return [(-1, 1)] }; if !linear { return [(to(rounded(x, round)), Float(1))] }; let low = x.rounded(.down), t = x - low; return t == 0 ? [(to(Int(low)), Float(1))] : [(to(Int(low)), Float(1) - t), (to(Int(low) + 1), t)]
      }
      return (0..<c.count / 2).map { k in let a = along(f[k * 2], k % ow, ow, w), b = along(f[k * 2 + 1], k / ow % oh, oh, h); return b.flatMap { y in a.map { x in (y.0 < 0 || x.0 < 0 ? -1 : y.0 * w + x.0, y.1 * x.1) } } }
    }
    func sizes(_ s: [Int]) -> (Int, Int, Int, Int) { last ? (s[0], s[3], s[1], s[2]) : (s[0], s[1], s[2], s[3]) }
    /// Visits every number that comes out together with what it is made of
    func visit(_ s: [Int], _ c: Value, _ go: (_ out: Int, _ from: Int, _ much: Float) -> Void) {
      let (n, ch, h, w) = sizes(s), all = reads(c, h, w), per = c.shape[1] * c.shape[2]
      for b in 0..<n { for k in 0..<per { for r in all[c.shape[0] == 1 ? k : b * per + k] { for z in 0..<ch { go(last ? (b * per + k) * ch + z : (b * ch + z) * per + k, r.0 < 0 ? -1 : last ? (b * h * w + r.0) * ch + z : (b * ch + z) * h * w + r.0, r.1) } } } }
    }
    return one("sampleGrid", [x, at], name, type: x.dataType, { g, x, _, dy in [g.one("sampleGridGradient", [dy, x[0], x[1]], nil) { v in
      if v.contains(where: \.ghost) { return Value(ghost: v[1].shape, v[0].type) }; var out = Value(0, v[1].shape, v[0].type); let d = v[0].f; visit(v[1].shape, v[2]) { o, from, much in if from >= 0 { out.f[from] += d[o] * much } }; return out
    }, nil] }) { v in
      let (n, ch, _, _) = sizes(v[0].shape), to = last ? [n, v[1].shape[1], v[1].shape[2], ch] : [n, ch, v[1].shape[1], v[1].shape[2]]; if v[0].ghost || v[1].ghost { return Value(ghost: to, v[0].type) }
      var out = Value(0, to, v[0].type); let f = v[0].f, none = Float(fill); visit(v[0].shape, v[1]) { o, from, much in out.f[o] += (from < 0 ? none : f[from]) * much }; return out
    }
  }
}
