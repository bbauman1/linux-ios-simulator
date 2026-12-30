import Foundation
import MetalPerformanceShaders

// Recurrent layers: against the formulas of the documentation, written out here a second time, and gradients against small steps.
private final class Source: NSObject, MPSCNNConvolutionDataSource {
  var w: [Float], b: [Float]?; let d: MPSCNNConvolutionDescriptor
  init(_ outs: Int, _ ins: Int, _ w: [Float], _ b: [Float]? = nil, _ type: MPSCNNNeuronType = .none, _ size: Int = 1) { self.w = w; self.b = b; d = MPSCNNConvolutionDescriptor(kernelWidth: size, kernelHeight: size, inputFeatureChannels: ins, outputFeatureChannels: outs); d.setNeuronType(type, parameterA: 1, parameterB: 1) }
  func dataType() -> MPSDataType { .float32 }
  func descriptor() -> MPSCNNConvolutionDescriptor { d }
  func weights() -> UnsafeMutableRawPointer { w.withUnsafeMutableBytes { $0.baseAddress! } }
  func biasTerms() -> UnsafeMutablePointer<Float>? { b == nil ? nil : b!.withUnsafeMutableBufferPointer { $0.baseAddress! } }
  func load() -> Bool { true }
  func purge() {}
  func label() -> String? { "made up" }
  func copy(with zone: NSZone? = nil) -> Any { self }
}
@main struct Main {
  static let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!, ins = 3, outs = 2, rows = 2
  static func run(_ body: (any MTLCommandBuffer) -> Void) { let b = queue.makeCommandBuffer()!; body(b); b.commit(); b.waitUntilCompleted() }
  static func matrix(_ rows: Int, _ columns: Int, _ v: [Float] = []) -> MPSMatrix {
    let m = MPSMatrix(device: device, descriptor: .init(rows: rows, columns: columns, rowBytes: MPSMatrixDescriptor.rowBytes(forColumns: columns, dataType: .float32), dataType: .float32)); put(m, v); return m
  }
  static func put(_ m: MPSMatrix, _ v: [Float]) { let half = m.dataType == .float16; for i in v.indices { let p = m.data.contents() + i / m.columns * m.rowBytes; if half { p.storeBytes(of: Float16(v[i]), toByteOffset: i % m.columns * 2, as: Float16.self) } else { p.storeBytes(of: v[i], toByteOffset: i % m.columns * 4, as: Float.self) } } }
  static func read(_ m: MPSMatrix) -> [Float] { (0..<m.rows * m.columns).map { let p = m.data.contents() + $0 / m.columns * m.rowBytes, c = $0 % m.columns; return m.dataType == .float16 ? Float(p.load(fromByteOffset: c * 2, as: Float16.self)) : p.load(fromByteOffset: c * 4, as: Float.self) } }
  static func image(_ w: Int, _ h: Int, _ c: Int, _ v: [Float] = []) -> MPSImage { let i = MPSImage(device: device, imageDescriptor: MPSImageDescriptor(channelFormat: .float32, width: w, height: h, featureChannels: c)); if !v.isEmpty { i.writeBytes(v, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0) }; return i }
  static func read(_ i: MPSImage) -> [Float] { var v = [Float](repeating: 0, count: i.width * i.height * i.featureChannels); i.readBytes(&v, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0); return v }
  static func near(_ a: [Float], _ b: [Float], _ by: Float = 1e-4) -> Bool { let ok = a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) <= by }; if !ok { print("  ", a, "instead of", b) }; return ok }
  static func wild(_ n: Int, _ seed: Int) -> [Float] { (0..<n).map { sin(Float($0 * 7 + seed * 13) * 1.37) * 0.8 } }
  static func w(_ seed: Int) -> [Float] { wild(outs * ins, seed) }
  static func u(_ seed: Int) -> [Float] { wild(outs * outs, seed) }

  static func single() -> MPSRNNDescriptor {
    let d = MPSRNNSingleGateDescriptor.createRNNSingleGateDescriptor(withInputFeatureChannels: ins, outputFeatureChannels: outs); d.inputWeights = Source(outs, ins, w(1), wild(outs, 2), .tanH); d.recurrentWeights = Source(outs, outs, u(3)); return d
  }
  static func lstm(diagonal: Bool = false) -> MPSRNNDescriptor {
    let d = MPSLSTMDescriptor.createLSTMDescriptor(withInputFeatureChannels: ins, outputFeatureChannels: outs); d.memoryWeightsAreDiagonal = diagonal; func v(_ s: Int) -> Source { diagonal ? Source(outs, 1, wild(outs, s)) : Source(outs, outs, u(s)) }
    d.inputGateInputWeights = Source(outs, ins, w(1), wild(outs, 2), .sigmoid); d.inputGateRecurrentWeights = Source(outs, outs, u(3)); d.inputGateMemoryWeights = v(4)
    d.forgetGateInputWeights = Source(outs, ins, w(5), wild(outs, 6), .sigmoid); d.forgetGateRecurrentWeights = Source(outs, outs, u(7)); d.forgetGateMemoryWeights = v(8)
    d.cellGateInputWeights = Source(outs, ins, w(9), wild(outs, 10), .tanH); d.cellGateRecurrentWeights = Source(outs, outs, u(11)); d.cellGateMemoryWeights = v(12)
    d.outputGateInputWeights = Source(outs, ins, w(13), wild(outs, 14), .sigmoid); d.outputGateRecurrentWeights = Source(outs, outs, u(15)); d.outputGateMemoryWeights = v(16); return d
  }
  static func gru(_ p: Float = 1, flip: Bool = false) -> MPSRNNDescriptor {
    let d = MPSGRUDescriptor.createGRUDescriptor(withInputFeatureChannels: ins, outputFeatureChannels: outs); d.gatePnormValue = p; d.flipOutputGates = flip
    d.inputGateInputWeights = Source(outs, ins, w(1), wild(outs, 2), .sigmoid); d.inputGateRecurrentWeights = Source(outs, outs, u(3)); d.recurrentGateInputWeights = Source(outs, ins, w(4), wild(outs, 5), .sigmoid); d.recurrentGateRecurrentWeights = Source(outs, outs, u(6))
    d.outputGateInputWeights = Source(outs, ins, w(7), wild(outs, 8), .tanH); d.outputGateRecurrentWeights = Source(outs, outs, u(9)); d.outputGateInputGateWeights = Source(outs, outs, u(10)); return d
  }
  /// The formulas for one input
  static func by(_ m: [Float], _ v: [Float]) -> [Float] { (0..<m.count / v.count).map { r in v.indices.reduce(Float(0)) { $0 + m[r * v.count + $1] * v[$1] } } }
  static func sum(_ all: [Float]...) -> [Float] { all[0].indices.map { i in all.reduce(Float(0)) { $0 + $1[i] } } }
  static func mul(_ a: [Float], _ b: [Float]) -> [Float] { zip(a, b).map(*) }
  static func sig(_ v: [Float]) -> [Float] { v.map { 1 / (1 + exp(-$0)) } }
  static func lstmStep(_ x: [Float], _ h: [Float], _ c: [Float], diagonal: Bool) -> ([Float], [Float]) {
    func v(_ s: Int, _ c: [Float]) -> [Float] { diagonal ? mul(wild(outs, s), c) : by(u(s), c) }; func gate(_ s: Int, _ c: [Float]) -> [Float] { sum(by(w(s), x), by(u(s + 2), h), v(s + 3, c), wild(outs, s + 1)) }
    let i = sig(gate(1, c)), f = sig(gate(5, c)), n = gate(9, c).map(tanh), c1 = sum(mul(f, c), mul(i, n)); return (mul(sig(gate(13, c1)), c1.map(tanh)), c1)
  }
  static func gruStep(_ x: [Float], _ h: [Float], _ p: Float, flip: Bool) -> [Float] {
    let z = sig(sum(by(w(1), x), by(u(3), h), wild(outs, 2))), r = sig(sum(by(w(4), x), by(u(6), h), wild(outs, 5))), n = sum(by(w(7), x), by(u(9), mul(r, h)), by(u(10), mul(z, h)), wild(outs, 8)).map(tanh), k = z.map { pow(1 - pow($0, p), 1 / p) }
    return flip ? sum(mul(k, h), mul(z, n)) : sum(mul(k, n), mul(z, h))
  }
  static func split(_ v: [Float], _ n: Int) -> [[Float]] { stride(from: 0, to: v.count, by: n).map { Array(v[$0..<$0 + n]) } }

  static func main() {
    let x = (0..<4).map { wild(rows * ins, 20 + $0) }, zero = [Float](repeating: 0, count: outs)
    func infer(_ d: [MPSRNNDescriptor], _ x: [[Float]], _ from: MPSRNNRecurrentMatrixState? = nil, _ states: NSMutableArray? = nil, all: Bool = false) -> [[Float]] {
      let k = MPSRNNMatrixInferenceLayer(device: device, rnnDescriptors: d), o = x.map { _ in matrix(rows, outs) }; k.storeAllIntermediateStates = all; run { k.encodeSequence(commandBuffer: $0, sourceMatrices: x.map { matrix(rows, ins, $0) }, destinationMatrices: o, recurrentInputState: from, recurrentOutputStates: states) }; return o.map(read)
    }
    func follow(_ step: ([Float], [Float], [Float]) -> ([Float], [Float])) -> [[Float]] { var h = [zero, zero], c = h; return x.map { v in for (r, one) in split(v, ins).enumerated() { (h[r], c[r]) = step(one, h[r], c[r]) }; return h[0] + h[1] } }
    let first = infer([single()], x); check(near(first.flatMap { $0 }, follow { x, h, _ in (sum(by(w(1), x), by(u(3), h), wild(outs, 2)).map(tanh), h) }.flatMap { $0 }), "a single gate")
    for diagonal in [false, true] { check(near(infer([lstm(diagonal: diagonal)], x).flatMap { $0 }, follow { lstmStep($0, $1, $2, diagonal: diagonal) }.flatMap { $0 }), "LSTM\(diagonal ? ", diagonal memory" : "")") }
    for (p, flip) in [(Float(1), false), (1, true), (2, false)] { check(near(infer([gru(p, flip: flip)], x).flatMap { $0 }, follow { x, h, _ in (gruStep(x, h, p, flip: flip), h) }.flatMap { $0 }), "GRU, \(p)\(flip ? ", flipped" : "")") }
    // In two halves
    let whole = infer([lstm()], x), states = NSMutableArray(), half = infer([lstm()], Array(x[..<2]), nil, states, all: true); check(states.count == 2 && half == Array(whole[..<2]), "every step's state")
    let last = states[1] as! MPSRNNRecurrentMatrixState; check(near(read(last.getRecurrentOutputMatrix(forLayerIndex: 0)!), whole[1]) && last.getMemoryCellMatrix(forLayerIndex: 0) != nil && last.getMemoryCellMatrix(forLayerIndex: 1) == nil, "what a state holds")
    check(near(infer([lstm()], Array(x[2...]), last).flatMap { $0 }, whole[2...].flatMap { $0 }), "going on from a state")
    // Two layers, and both directions
    let small = MPSRNNSingleGateDescriptor.createRNNSingleGateDescriptor(withInputFeatureChannels: outs, outputFeatureChannels: outs); small.inputWeights = Source(outs, outs, u(30)); let stacked = infer([single(), small], x); check(near(stacked[3], split(first[3], outs).flatMap { by(u(30), $0) }), "a stack of two")
    let back = gru(); back.layerSequenceDirection = .backward; let pair = MPSRNNMatrixInferenceLayer(device: device, rnnDescriptors: [single(), back]), turned = Array(infer([gru()], x.reversed()).reversed())
    func two(_ mode: MPSRNNBidirectionalCombineMode, _ n: Int) -> ([[Float]], [[Float]]) { pair.bidirectionalCombineMode = mode; let a = x.map { _ in matrix(rows, n) }, b = x.map { _ in matrix(rows, outs) }; run { pair.encodeBidirectionalSequence(commandBuffer: $0, sourceSequence: x.map { matrix(rows, ins, $0) }, destinationForwardMatrices: a, destinationBackwardMatrices: mode == .none ? b : nil) }; return (a.map(read), b.map(read)) }
    let apart = two(.none, outs); check(near(apart.0.flatMap { $0 }, first.flatMap { $0 }) && near(apart.1.flatMap { $0 }, turned.flatMap { $0 }), "both directions, apart")
    check(near(two(.add, outs).0[1], sum(first[1], turned[1])), "both directions, added"); check(near(two(.concatenate, outs * 2).0[2], split(first[2], outs)[0] + split(turned[2], outs)[0] + split(first[2], outs)[1] + split(turned[2], outs)[1]), "both directions, side by side")
    // Images: the same with one pixel for each input, then with a larger kernel
    let pixels = MPSRNNImageInferenceLayer(device: device, rnnDescriptor: lstm()), o = x.map { _ in image(rows, 1, outs) }, kept = NSMutableArray(); run { pixels.encodeSequence(commandBuffer: $0, sourceImages: x.map { image(rows, 1, ins, $0) }, destinationImages: o, recurrentInputState: nil, recurrentOutputStates: kept) }
    check(near(o.flatMap(read), whole.flatMap { $0 }) && near(read((kept[0] as! MPSRNNRecurrentImageState).getRecurrentOutputImage(forLayerIndex: 0)!), whole[3]), "images")
    let large = MPSRNNSingleGateDescriptor.createRNNSingleGateDescriptor(withInputFeatureChannels: 1, outputFeatureChannels: 1); large.inputWeights = Source(1, 1, .init(repeating: 1, count: 9), nil, .none, 3); large.recurrentWeights = Source(1, 1, [2])
    let conv = MPSRNNImageInferenceLayer(device: device, rnnDescriptor: large), spread = [image(3, 3, 1), image(3, 3, 1)], dot: [Float] = [1, 0, 0, 0, 0, 0, 0, 0, 0]; run { conv.encodeSequence(commandBuffer: $0, sourceImages: [image(3, 3, 1, dot), image(3, 3, 1, dot)], destinationImages: spread, recurrentInputState: nil, recurrentOutputStates: nil) }
    check(read(spread[0]) == [1, 1, 0, 1, 1, 0, 0, 0, 0] && read(spread[1]) == [3, 3, 0, 3, 3, 0, 0, 0, 0], "a 3 x 3 kernel")

    // Training
    for (name, d) in [("single gate", single()), ("LSTM", lstm()), ("LSTM, diagonal memory", lstm(diagonal: true)), ("GRU", gru()), ("GRU, 2", gru(2)), ("GRU, flipped", gru(1, flip: true))] {
      let list = NSMutableArray(), k = MPSRNNMatrixTrainingLayer(device: device, rnnDescriptor: d, trainableWeights: list), weights = list as! [MPSMatrix], g = x.indices.map { wild(rows * outs, 50 + $0) }, seen = NSMutableArray(), out = x.map { _ in matrix(rows, outs) }
      func ahead(_ x: [[Float]], _ states: NSMutableArray = []) -> Float { run { k.encodeForwardSequence(commandBuffer: $0, sourceMatrices: x.map { matrix(rows, ins, $0) }, destinationMatrices: out, trainingStates: states, weights: weights) }; return zip(out.flatMap(read), g.flatMap { $0 }).reduce(0) { $0 + $1.0 * $1.1 } }
      _ = ahead(x, seen); check(near(out.flatMap(read), infer([d], x).flatMap { $0 }, 0.002), "\(name): training gives the same results")
      let grads = NSMutableArray(), dx = x.map { _ in matrix(rows, ins) }; k.createWeightGradientMatrices(grads, dataType: .float32); let dw = grads as! [MPSMatrix]
      func way() { run { k.encodeGradientSequence(commandBuffer: $0, forwardSources: x.map { matrix(rows, ins, $0) }, sourceGradients: g.map { matrix(rows, outs, $0) }, destinationGradients: dx, weightGradients: dw, trainingStates: seen as! [MPSRNNMatrixTrainingState], weights: weights) } }
      way(); let slopes = x.indices.map { i in x[i].indices.map { j -> Float in var a = x, b = x; a[i][j] += 0.01; b[i][j] -= 0.01; return (ahead(a) - ahead(b)) / 0.02 } }; check(near(dx.flatMap(read), slopes.flatMap { $0 }, 0.005), "\(name): gradient of the inputs")
      let real = weights.map { m in let v = read(m); return v.indices.map { j -> Float in var a = v, b = v; a[j] += 0.03125; b[j] -= 0.03125; put(m, a); let up = ahead(x); put(m, b); let down = ahead(x); put(m, v); return (up - down) / 0.0625 } }
      let once = dw.map(read); check(near(once.flatMap { $0 }, real.flatMap { $0 }, 0.01), "\(name): gradient of the weights"); k.accumulateWeightGradients = true; way(); check(near(dw.flatMap(read), once.flatMap { $0 }.map { $0 * 2 }), "\(name): added up")
    }
    let list = NSMutableArray(), k = MPSRNNMatrixTrainingLayer(device: device, rnnDescriptor: gru(), trainableWeights: list), copy = matrix(outs, ins); run { k.encodeCopyWeights(commandBuffer: $0, weights: list as! [MPSMatrix], matrixId: .gruOutputGateInputWeights, matrix: copy, copyFromWeightsToMatrix: true, matrixOffset: MTLOrigin(x: 0, y: 0, z: 0)) }; check(near(read(copy), w(7), 0.001), "weights by name"); check((list as! [MPSMatrix]).map { [$0.rows, $0.columns] } == [[ins, outs], [1, outs], [outs, outs], [ins, outs], [1, outs], [outs, outs], [ins, outs], [1, outs], [outs, outs], [outs, outs]], "how Apple's matrices lie")
    finish("recurrent layers")
  }
}
