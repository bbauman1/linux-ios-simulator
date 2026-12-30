import Foundation
import Metal

// Recurrent layers on matrices, where every row is one input of a batch, and on images. The formulas are the ones in the
// documentation of MPSRNNSingleGateDescriptor, MPSLSTMDescriptor and MPSGRUDescriptor.

public enum MPSRNNSequenceDirection: UInt, Sendable { case forward = 0, backward }
public enum MPSRNNBidirectionalCombineMode: UInt, Sendable { case none = 0, add, concatenate }
public enum MPSRNNMatrixId: UInt, Sendable {
  case SingleGateInputWeights = 0, singleGateRecurrentWeights, singleGateBiasTerms
  case lstmInputGateInputWeights, lstmInputGateRecurrentWeights, lstmInputGateMemoryWeights, lstmInputGateBiasTerms
  case lstmForgetGateInputWeights, lstmForgetGateRecurrentWeights, lstmForgetGateMemoryWeights, lstmForgetGateBiasTerms
  case lstmMemoryGateInputWeights, lstmMemoryGateRecurrentWeights, lstmMemoryGateMemoryWeights, lstmMemoryGateBiasTerms
  case lstmOutputGateInputWeights, lstmOutputGateRecurrentWeights, lstmOutputGateMemoryWeights, lstmOutputGateBiasTerms
  case gruInputGateInputWeights, gruInputGateRecurrentWeights, gruInputGateBiasTerms
  case gruRecurrentGateInputWeights, gruRecurrentGateRecurrentWeights, gruRecurrentGateBiasTerms
  case gruOutputGateInputWeights, gruOutputGateRecurrentWeights, gruOutputGateInputGateWeights, gruOutputGateBiasTerms
}

// MARK: Descriptions

open class MPSRNNDescriptor: NSObject {
  open var inputFeatureChannels = 0, outputFeatureChannels = 0, layerSequenceDirection = MPSRNNSequenceDirection.forward, useFloat32Weights = false
  /// The input goes into every gate as it is, whatever its weights are.
  open var useLayerInputUnitTransformMode = false
  public required override init() {}
  fileprivate func cell(_ d: any MTLDevice) -> Cell { fatalError("MPSRNNDescriptor: use MPSRNNSingleGateDescriptor, MPSLSTMDescriptor or MPSGRUDescriptor") }
  fileprivate func start(_ d: any MTLDevice) -> Cell { let c = Cell(d, inputFeatureChannels, outputFeatureChannels); c.plain = useLayerInputUnitTransformMode; c.backward = layerSequenceDirection == .backward; return c }
}
/// h1 = g(W x + U h0 + b)
public final class MPSRNNSingleGateDescriptor: MPSRNNDescriptor {
  public var inputWeights: (any MPSCNNConvolutionDataSource)?, recurrentWeights: (any MPSCNNConvolutionDataSource)?
  public class func createRNNSingleGateDescriptor(withInputFeatureChannels i: Int, outputFeatureChannels o: Int) -> Self { let d = self.init(); d.inputFeatureChannels = i; d.outputFeatureChannels = o; return d }
  fileprivate override func cell(_ d: any MTLDevice) -> Cell { let c = start(d); c.kind = .single; c.gate(0, inputWeights, recurrentWeights, nil, .SingleGateInputWeights, .singleGateRecurrentWeights, nil, .singleGateBiasTerms); return c }
}
public final class MPSLSTMDescriptor: MPSRNNDescriptor {
  /// The memory's weights are one number for each channel instead of a matrix.
  public var memoryWeightsAreDiagonal = false
  public var inputGateInputWeights: (any MPSCNNConvolutionDataSource)?, inputGateRecurrentWeights: (any MPSCNNConvolutionDataSource)?, inputGateMemoryWeights: (any MPSCNNConvolutionDataSource)?
  public var forgetGateInputWeights: (any MPSCNNConvolutionDataSource)?, forgetGateRecurrentWeights: (any MPSCNNConvolutionDataSource)?, forgetGateMemoryWeights: (any MPSCNNConvolutionDataSource)?
  public var outputGateInputWeights: (any MPSCNNConvolutionDataSource)?, outputGateRecurrentWeights: (any MPSCNNConvolutionDataSource)?, outputGateMemoryWeights: (any MPSCNNConvolutionDataSource)?
  public var cellGateInputWeights: (any MPSCNNConvolutionDataSource)?, cellGateRecurrentWeights: (any MPSCNNConvolutionDataSource)?, cellGateMemoryWeights: (any MPSCNNConvolutionDataSource)?
  public var cellToOutputNeuronType = MPSCNNNeuronType.tanH, cellToOutputNeuronParamA: Float = 1, cellToOutputNeuronParamB: Float = 1, cellToOutputNeuronParamC: Float = 1
  public class func createLSTMDescriptor(withInputFeatureChannels i: Int, outputFeatureChannels o: Int) -> Self { let d = self.init(); d.inputFeatureChannels = i; d.outputFeatureChannels = o; return d }
  fileprivate override func cell(_ d: any MTLDevice) -> Cell {
    let c = start(d); c.kind = .lstm; c.diagonal = memoryWeightsAreDiagonal; c.last = MPSNNNeuronDescriptor(cellToOutputNeuronType, cellToOutputNeuronParamA, cellToOutputNeuronParamB, cellToOutputNeuronParamC)
    c.gate(0, inputGateInputWeights, inputGateRecurrentWeights, inputGateMemoryWeights, .lstmInputGateInputWeights, .lstmInputGateRecurrentWeights, .lstmInputGateMemoryWeights, .lstmInputGateBiasTerms)
    c.gate(1, forgetGateInputWeights, forgetGateRecurrentWeights, forgetGateMemoryWeights, .lstmForgetGateInputWeights, .lstmForgetGateRecurrentWeights, .lstmForgetGateMemoryWeights, .lstmForgetGateBiasTerms)
    c.gate(2, cellGateInputWeights, cellGateRecurrentWeights, cellGateMemoryWeights, .lstmMemoryGateInputWeights, .lstmMemoryGateRecurrentWeights, .lstmMemoryGateMemoryWeights, .lstmMemoryGateBiasTerms)
    c.gate(3, outputGateInputWeights, outputGateRecurrentWeights, outputGateMemoryWeights, .lstmOutputGateInputWeights, .lstmOutputGateRecurrentWeights, .lstmOutputGateMemoryWeights, .lstmOutputGateBiasTerms); return c
  }
}
public final class MPSGRUDescriptor: MPSRNNDescriptor {
  public var inputGateInputWeights: (any MPSCNNConvolutionDataSource)?, inputGateRecurrentWeights: (any MPSCNNConvolutionDataSource)?
  public var recurrentGateInputWeights: (any MPSCNNConvolutionDataSource)?, recurrentGateRecurrentWeights: (any MPSCNNConvolutionDataSource)?
  public var outputGateInputWeights: (any MPSCNNConvolutionDataSource)?, outputGateRecurrentWeights: (any MPSCNNConvolutionDataSource)?, outputGateInputGateWeights: (any MPSCNNConvolutionDataSource)?
  public var gatePnormValue: Float = 1, flipOutputGates = false
  public class func createGRUDescriptor(withInputFeatureChannels i: Int, outputFeatureChannels o: Int) -> Self { let d = self.init(); d.inputFeatureChannels = i; d.outputFeatureChannels = o; return d }
  fileprivate override func cell(_ d: any MTLDevice) -> Cell {
    let c = start(d); c.kind = .gru; c.power = gatePnormValue; c.flip = flipOutputGates
    c.gate(0, inputGateInputWeights, inputGateRecurrentWeights, nil, .gruInputGateInputWeights, .gruInputGateRecurrentWeights, nil, .gruInputGateBiasTerms)
    c.gate(1, recurrentGateInputWeights, recurrentGateRecurrentWeights, nil, .gruRecurrentGateInputWeights, .gruRecurrentGateRecurrentWeights, nil, .gruRecurrentGateBiasTerms)
    c.gate(2, outputGateInputWeights, outputGateRecurrentWeights, outputGateInputGateWeights, .gruOutputGateInputWeights, .gruOutputGateRecurrentWeights, .gruOutputGateInputGateWeights, .gruOutputGateBiasTerms); return c
  }
}

// MARK: Working it out

/// Numbers on their way through a layer: a row of channels for each input or pixel
private final class Node { var v: [Float], g: [Float] = []; init(_ v: [Float]) { self.v = v } }
/// Remembers the steps, so that they can be gone back.
private final class Tape {
  let width: Int, height: Int; var back: [() -> Void] = [], record: Bool
  var rows: Int { width * height }
  init(_ width: Int, _ height: Int, record: Bool = false) { self.width = width; self.height = height; self.record = record }
  func goBack() { for b in back.reversed() { b() } }
  private func grow(_ n: Node) { if n.g.isEmpty { n.g = .init(repeating: 0, count: n.v.count) } }
  func add(_ a: Node?, _ b: Node?) -> Node? {
    guard let a, let b else { return a ?? b }; let o = Node(zip(a.v, b.v).map(+))
    if record { back.append { [self] in guard !o.g.isEmpty else { return }; grow(a); for i in o.g.indices { a.g[i] += o.g[i] }; grow(b); for i in o.g.indices { b.g[i] += o.g[i] } } }; return o
  }
  func times(_ a: Node, _ b: Node) -> Node {
    let o = Node(zip(a.v, b.v).map(*)); if record { back.append { [self] in guard !o.g.isEmpty else { return }; grow(a); for i in o.g.indices { a.g[i] += o.g[i] * b.v[i] }; grow(b); for i in o.g.indices { b.g[i] += o.g[i] * a.v[i] } } }; return o
  }
  /// Any function of single numbers, with its slope
  func bend(_ a: Node, _ n: Int, _ f: (Float, Int) -> Float, _ slope: @escaping (Float, Int) -> Float) -> Node {
    let o = Node(a.v.indices.map { f(a.v[$0], $0 % n) }); if record { back.append { [self] in guard !o.g.isEmpty else { return }; grow(a); for i in o.g.indices { a.g[i] += o.g[i] * slope(a.v[i], i % n) } } }; return o
  }
  func mix(_ w: Part?, _ x: Node) -> Node? {
    guard let w else { return nil }; let ins = w.ins, outs = w.outs, rows = rows
    guard x.v.count == rows * ins else { fatalError("a recurrent layer needs \(ins) channels, not \(x.v.count / max(1, rows))") }
    if let c = w.convolution { let r = c(Tensor(width, height, ins, data: x.v), Frame(width: width, height: height, windowX: w.wide, windowY: w.high, wholeWidth: width, wholeHeight: height)); return Node(r.data) }
    var y = [Float](repeating: 0, count: rows * outs)
    y.withUnsafeMutableBufferPointer { y in x.v.withUnsafeBufferPointer { x in w.v.withUnsafeBufferPointer { w in
      nonisolated(unsafe) let y = y.baseAddress!, x = x.baseAddress!, w = w.baseAddress!
      parallel(rows, ins * outs) { r in for o in 0..<outs { y[r * outs + o] = dot(x + r * ins, w + o * ins, ins) } }
    } } }
    let o = Node(y)
    if record { back.append { [self] in
      guard !o.g.isEmpty else { return }; grow(x); if w.g.isEmpty { w.g = .init(repeating: 0, count: w.v.count) }
      for r in 0..<rows { for k in 0..<outs { let s = o.g[r * outs + k]; if s != 0 { for i in 0..<ins { x.g[r * ins + i] += s * w.v[k * ins + i]; w.g[k * ins + i] += s * x.v[r * ins + i] } } } }
    } }
    return o
  }
  /// One number for each channel, times the channel or just added
  func each(_ w: Part?, _ x: Node, _ n: Int) -> Node? {
    guard let w else { return nil }; let o = Node(x.v.indices.map { x.v[$0] * w.v[$0 % n] })
    if record { back.append { [self] in guard !o.g.isEmpty else { return }; grow(x); if w.g.isEmpty { w.g = .init(repeating: 0, count: w.v.count) }; for i in o.g.indices { x.g[i] += o.g[i] * w.v[i % n]; w.g[i % n] += o.g[i] * x.v[i] } } }; return o
  }
  func plus(_ w: Part?, _ x: Node, _ n: Int) -> Node {
    guard let w else { return x }; let o = Node(x.v.indices.map { x.v[$0] + w.v[$0 % n] })
    if record { back.append { [self] in guard !o.g.isEmpty else { return }; grow(x); if w.g.isEmpty { w.g = .init(repeating: 0, count: w.v.count) }; for i in o.g.indices { x.g[i] += o.g[i]; w.g[i % n] += o.g[i] } } }; return o
  }
}
/// Weights: a row of input channels for each output channel, or one number for each channel
private final class Part {
  var v: [Float], g: [Float] = [], ins: Int, outs: Int, line: Bool, wide = 1, high = 1, convolution: Layer?
  init(_ v: [Float], _ outs: Int, _ ins: Int, line: Bool = false) { self.v = v; self.ins = ins; self.outs = outs; self.line = line }
}
/// One layer. After it is made, only the training layer changes copies of its weights.
private final class Cell: @unchecked Sendable {
  enum Kind { case single, lstm, gru }
  struct Gate { var x: MPSRNNMatrixId, h: MPSRNNMatrixId, c: MPSRNNMatrixId?, b: MPSRNNMatrixId, neuron = MPSNNNeuronDescriptor(.none) }
  let device: any MTLDevice, ins: Int, outs: Int; var kind = Kind.single, plain = false, backward = false, diagonal = false, flip = false, power: Float = 1, last = MPSNNNeuronDescriptor(.none), gates: [Gate] = [], parts: [MPSRNNMatrixId: Part] = [:]
  init(_ d: any MTLDevice, _ ins: Int, _ outs: Int) { device = d; self.ins = ins; self.outs = outs }
  /// The input's weights bring the gate's bias and neuron with them.
  func gate(_ i: Int, _ x: (any MPSCNNConvolutionDataSource)?, _ h: (any MPSCNNConvolutionDataSource)?, _ c: (any MPSCNNConvolutionDataSource)?, _ xi: MPSRNNMatrixId, _ hi: MPSRNNMatrixId, _ ci: MPSRNNMatrixId?, _ bi: MPSRNNMatrixId) {
    var g = Gate(x: xi, h: hi, c: ci, b: bi)
    for (s, id) in [(x, xi), (h, hi), (c, ci)] as [((any MPSCNNConvolutionDataSource)?, MPSRNNMatrixId?)] {
      guard let s, let id else { continue }; let line = diagonal && id == ci, d = line ? MPSCNNConvolutionDescriptor(kernelWidth: 1, kernelHeight: 1, inputFeatureChannels: 1, outputFeatureChannels: outs) : s.descriptor(), w = Weights(s, d), p = Part(w.kernel, d.outputFeatureChannels, d.inputFeatureChannels, line: line)
      if id == xi { g.neuron = d.fusedNeuronDescriptor.copy() as! MPSNNNeuronDescriptor; if let b = w.bias { parts[bi] = Part(b, outs, 1, line: true) } }
      if d.kernelWidth * d.kernelHeight > 1 || d.split > 1 { p.wide = d.kernelWidth; p.high = d.kernelHeight; let k = d.copy() as! MPSCNNConvolutionDescriptor; k.fusedNeuronDescriptor = .init(.none); p.convolution = w.kernel.withUnsafeBufferPointer { MPSCNNConvolution(device: device, convolutionDescriptor: k, kernelWeights: $0.baseAddress!, biasTerms: nil, flags: .none).convolve(neuron: false) } }
      if !(id == xi && plain) { parts[id] = p }
    }
    gates.append(g)
  }
  /// What stands inside a gate's neuron, and the neuron
  private func run(_ t: Tape, _ i: Int, _ p: [MPSRNNMatrixId: Part], _ x: Node, _ more: Node?) -> Node {
    let g = gates[i], a = t.add(plain ? x : t.mix(p[g.x], x), more) ?? Node(.init(repeating: 0, count: t.rows * outs)); return bend(t, t.plus(p[g.b], a, outs), g.neuron)
  }
  private func bend(_ t: Tape, _ x: Node, _ n: MPSNNNeuronDescriptor) -> Node { n.neuronType == .none ? x : t.bend(x, outs, n.function, n.slope) }
  func step(_ t: Tape, _ p: [MPSRNNMatrixId: Part], _ x: Node, _ h0: Node, _ c0: Node?) -> (h: Node, c: Node?) {
    switch kind {
    case .single: return (run(t, 0, p, x, t.mix(p[gates[0].h], h0)), nil)
    case .lstm:
      let c0 = c0!; func memory(_ i: Int, _ c: Node) -> Node? { let w = gates[i].c.flatMap { p[$0] }; return diagonal ? t.each(w, c, outs) : t.mix(w, c) }
      func gate(_ i: Int, _ c: Node) -> Node { run(t, i, p, x, t.add(t.mix(p[gates[i].h], h0), memory(i, c))) }
      let i = gate(0, c0), f = gate(1, c0), n = gate(2, c0), c1 = t.add(t.times(f, c0), t.times(i, n))!, o = gate(3, c1); return (t.times(o, bend(t, c1, last)), c1)
    case .gru:
      let z = run(t, 0, p, x, t.mix(p[gates[0].h], h0)), r = run(t, 1, p, x, t.mix(p[gates[1].h], h0)), h = run(t, 2, p, x, t.add(p[gates[2].h].flatMap { t.mix($0, t.times(r, h0)) }, gates[2].c.flatMap { p[$0] }.flatMap { t.mix($0, t.times(z, h0)) })), e = power
      let rest = e == 1 ? t.bend(z, outs, { v, _ in 1 - v }, { _, _ in -1 }) : t.bend(z, outs, { v, _ in pow(1 - pow(v, e), 1 / e) }, { v, _ in -pow(1 - pow(v, e), 1 / e - 1) * pow(v, e - 1) })
      return (flip ? t.add(t.times(rest, h0), t.times(z, h))! : t.add(t.times(rest, h), t.times(z, h0))!, nil)
    }
  }
}
extension MPSMatrix {
  fileprivate func rows(_ columns: Int, _ move: Int) -> [Float] { let c = min(columns, self.columns); var v = [Float](repeating: 0, count: rows * columns); for r in 0..<rows { for i in 0..<c { v[r * columns + i] = loaded(place(0, r, i) + move, dataType) } }; return v }
  fileprivate func fill(_ v: [Float], _ columns: Int, _ move: Int = 0, from: Int = 0) { for r in 0..<min(rows, v.count / max(1, columns)) { for i in 0..<min(columns, self.columns - from) { store(place(0, r, from + i) + move, dataType, v[r * columns + i]) } } }
}

// MARK: What goes from one run to the next

public final class MPSRNNRecurrentMatrixState: MPSState {
  let outputs: [MPSMatrix], memories: [MPSMatrix?]
  fileprivate init(_ cells: [Cell], _ d: any MTLDevice, _ rows: Int) {
    func make(_ n: Int) -> MPSMatrix { MPSMatrix(device: d, descriptor: .init(rows: rows, columns: n, rowBytes: MPSMatrixDescriptor.rowBytes(forColumns: n, dataType: .float32), dataType: .float32)) }
    outputs = cells.map { make($0.outs) }; memories = cells.map { $0.kind == .lstm ? make($0.outs) : nil }; super.init(resources: nil)
  }
  public func getRecurrentOutputMatrix(forLayerIndex i: Int) -> MPSMatrix? { outputs.indices.contains(i) ? outputs[i] : nil }
  public func getMemoryCellMatrix(forLayerIndex i: Int) -> MPSMatrix? { memories.indices.contains(i) ? memories[i] : nil }
}
public final class MPSRNNRecurrentImageState: MPSState {
  let outputs: [MPSImage], memories: [MPSImage?]
  fileprivate init(_ cells: [Cell], _ d: any MTLDevice, _ w: Int, _ h: Int) {
    func make(_ n: Int) -> MPSImage { MPSImage(device: d, imageDescriptor: MPSImageDescriptor(channelFormat: .float32, width: w, height: h, featureChannels: n)) }
    outputs = cells.map { make($0.outs) }; memories = cells.map { $0.kind == .lstm ? make($0.outs) : nil }; super.init(resources: nil)
  }
  public func getRecurrentOutputImage(forLayerIndex i: Int) -> MPSImage? { outputs.indices.contains(i) ? outputs[i] : nil }
  public func getMemoryCellImage(forLayerIndex i: Int) -> MPSImage? { memories.indices.contains(i) ? memories[i] : nil }
}

/// A stack of layers going through a sequence, one after the other in each step
private struct Stack {
  let cells: [Cell]; var h: [Node], c: [Node?], tape: Tape
  init(_ cells: [Cell], _ w: Int, _ height: Int) { self.cells = cells; tape = Tape(w, height); let n = w * height; h = cells.map { Node(.init(repeating: 0, count: n * $0.outs)) }; c = cells.map { $0.kind == .lstm ? Node(.init(repeating: 0, count: n * $0.outs)) : nil } }
  mutating func step(_ x: [Float]) -> [Float] { var x = Node(x); for i in cells.indices { let r = cells[i].step(tape, cells[i].parts, x, h[i], c[i]); h[i] = r.h; c[i] = r.c; x = r.h }; return x.v }
}
/// First the forward layers in one direction, then the backward layers in the other, and both together as the mode says
private func both(_ cells: [Cell], _ mode: MPSRNNBidirectionalCombineMode, _ size: (Int, Int), _ count: Int, _ read: (Int) -> [Float], _ one: (Int, [Float], Int) -> Void, _ two: (Int, [Float], Int) -> Void) {
  let there = cells.filter { !$0.backward }, back = cells.filter { $0.backward }; guard !there.isEmpty, !back.isEmpty else { fatalError("a sequence in both directions needs layers in both directions") }
  let n = there.last!.outs, m = back.last!.outs; var a = Stack(there, size.0, size.1), b = Stack(back, size.0, size.1), first: [[Float]] = []
  for i in 0..<count { first.append(a.step(read(i))) }
  for i in (0..<count).reversed() {
    let v = b.step(read(i))
    switch mode {
    case .none: one(i, first[i], n); two(i, v, m)
    case .add: one(i, zip(first[i], v).map(+), n)
    case .concatenate:
      var all: [Float] = []; for r in 0..<v.count / m { all += first[i][r * n..<(r + 1) * n]; all += v[r * m..<(r + 1) * m] }
      one(i, all, n + m)
    }
  }
}

// MARK: Layers

public final class MPSRNNMatrixInferenceLayer: MPSKernel {
  private let cells: [Cell]
  public var inputFeatureChannels: Int { cells[0].ins }
  public var outputFeatureChannels: Int { cells.last!.outs }
  public var numberOfLayers: Int { cells.count }
  public var recurrentOutputIsTemporary = false, storeAllIntermediateStates = false, bidirectionalCombineMode = MPSRNNBidirectionalCombineMode.none
  private init(_ d: any MTLDevice, _ c: [Cell]) { cells = c; super.init(device: d) }
  public convenience init(device: any MTLDevice, rnnDescriptor d: MPSRNNDescriptor) { self.init(device, [d.cell(device)]) }
  public convenience init(device: any MTLDevice, rnnDescriptors: [MPSRNNDescriptor]) { precondition(!rnnDescriptors.isEmpty, "MPSRNNMatrixInferenceLayer: no layers"); self.init(device, rnnDescriptors.map { $0.cell(device) }) }
  public func copy(with zone: NSZone? = nil, device: (any MTLDevice)?) -> Self { let k = MPSRNNMatrixInferenceLayer(device ?? self.device, cells); (k.recurrentOutputIsTemporary, k.storeAllIntermediateStates, k.bidirectionalCombineMode, k.label) = (recurrentOutputIsTemporary, storeAllIntermediateStates, bidirectionalCombineMode, label); return k as! Self }
  public func encodeSequence(commandBuffer b: any MTLCommandBuffer, sourceMatrices s: [MPSMatrix], destinationMatrices d: [MPSMatrix], recurrentInputState: MPSRNNRecurrentMatrixState?, recurrentOutputStates: NSMutableArray?) { encodeSequence(commandBuffer: b, sourceMatrices: s, sourceOffsets: nil, destinationMatrices: d, destinationOffsets: nil, recurrentInputState: recurrentInputState, recurrentOutputStates: recurrentOutputStates) }
  /// Offsets are in bytes, one for each matrix.
  public func encodeSequence(commandBuffer b: any MTLCommandBuffer, sourceMatrices s: [MPSMatrix], sourceOffsets: UnsafeMutablePointer<Int>?, destinationMatrices d: [MPSMatrix], destinationOffsets: UnsafeMutablePointer<Int>?, recurrentInputState from: MPSRNNRecurrentMatrixState?, recurrentOutputStates out: NSMutableArray?) {
    guard let rows = s.first?.rows else { return }; let cells = cells, before = s.indices.map { sourceOffsets?[$0] ?? 0 }, after = d.indices.map { destinationOffsets?[$0] ?? 0 }
    let states = s.indices.map { i -> MPSRNNRecurrentMatrixState? in guard let out, storeAllIntermediateStates || i == s.count - 1 else { return nil }; let t = MPSRNNRecurrentMatrixState(cells, device, rows); t.isTemporary = recurrentOutputIsTemporary; out.add(t); return t }
    nonisolated(unsafe) let given = from, made = states
    _simRun(b) {
      var k = Stack(cells, rows, 1); if let given { for (i, c) in cells.enumerated() where i < given.outputs.count { k.h[i] = Node(given.outputs[i].rows(c.outs, 0)); if let m = given.memories[i], c.kind == .lstm { k.c[i] = Node(m.rows(c.outs, 0)) } } }
      for i in s.indices {
        let v = k.step(s[i].rows(cells[0].ins, before[i])); if i < d.count { d[i].fill(v, cells.last!.outs, after[i]) }
        if let t = made[i] { for (j, c) in cells.enumerated() { t.outputs[j].fill(k.h[j].v, c.outs); if let m = k.c[j] { t.memories[j]?.fill(m.v, c.outs) } } }
      }
    }
  }
  public func encodeBidirectionalSequence(commandBuffer b: any MTLCommandBuffer, sourceSequence s: [MPSMatrix], destinationForwardMatrices d: [MPSMatrix], destinationBackwardMatrices e: [MPSMatrix]?) {
    guard let rows = s.first?.rows else { return }; let cells = cells, mode = bidirectionalCombineMode
    _simRun(b) { both(cells, mode, (rows, 1), s.count, { s[$0].rows(cells[0].ins, 0) }, { d[$0].fill($1, $2) }, { e?[$0].fill($1, $2) }) }
  }
}
/// The same with convolutions. All images of a layer have the size of its source.
public final class MPSRNNImageInferenceLayer: MPSCNNKernel {
  private let cells: [Cell]
  public var inputFeatureChannels: Int { cells[0].ins }
  public var outputFeatureChannels: Int { cells.last!.outs }
  public var numberOfLayers: Int { cells.count }
  public var recurrentOutputIsTemporary = false, storeAllIntermediateStates = false, bidirectionalCombineMode = MPSRNNBidirectionalCombineMode.none
  private init(_ d: any MTLDevice, _ c: [Cell]) { cells = c; super.init(device: d) }
  public convenience init(device: any MTLDevice, rnnDescriptor d: MPSRNNDescriptor) { self.init(device, [d.cell(device)]) }
  public convenience init(device: any MTLDevice, rnnDescriptors: [MPSRNNDescriptor]) { precondition(!rnnDescriptors.isEmpty, "MPSRNNImageInferenceLayer: no layers"); self.init(device, rnnDescriptors.map { $0.cell(device) }) }
  public func copy(with zone: NSZone? = nil, device: (any MTLDevice)?) -> Self { let k = MPSRNNImageInferenceLayer(device ?? self.device, cells); (k.recurrentOutputIsTemporary, k.storeAllIntermediateStates, k.bidirectionalCombineMode, k.label) = (recurrentOutputIsTemporary, storeAllIntermediateStates, bidirectionalCombineMode, label); return k as! Self }
  public func encodeSequence(commandBuffer b: any MTLCommandBuffer, sourceImages s: [MPSImage], destinationImages d: [MPSImage], recurrentInputState from: MPSRNNRecurrentImageState?, recurrentOutputStates out: NSMutableArray?) {
    guard let w = s.first?.width, let h = s.first?.height else { return }; let cells = cells
    let states = s.indices.map { i -> MPSRNNRecurrentImageState? in guard let out, storeAllIntermediateStates || i == s.count - 1 else { return nil }; let t = MPSRNNRecurrentImageState(cells, device, w, h); t.isTemporary = recurrentOutputIsTemporary; out.add(t); return t }
    nonisolated(unsafe) let given = from, made = states, s = s, d = d
    _simRun(b) {
      var k = Stack(cells, w, h); if let given { for (i, c) in cells.enumerated() where i < given.outputs.count { k.h[i] = Node(Tensor(given.outputs[i], 0).data); if let m = given.memories[i], c.kind == .lstm { k.c[i] = Node(Tensor(m, 0).data) } } }
      func write(_ v: [Float], _ n: Int, _ to: MPSImage) { Tensor(w, h, n, data: v).write(to, 0, 0, 0, 0) }
      for i in s.indices {
        let v = k.step(Tensor(s[i], 0).data); if i < d.count { write(v, cells.last!.outs, d[i]) }
        if let t = made[i] { for (j, c) in cells.enumerated() { write(k.h[j].v, c.outs, t.outputs[j]); if let m = k.c[j], let to = t.memories[j] { write(m.v, c.outs, to) } } }
      }
    }
  }
  public func encodeBidirectionalSequence(commandBuffer b: any MTLCommandBuffer, sourceSequence s: [MPSImage], destinationForwardImages d: [MPSImage], destinationBackwardImages e: [MPSImage]?) {
    guard let w = s.first?.width, let h = s.first?.height else { return }; let cells = cells, mode = bidirectionalCombineMode; nonisolated(unsafe) let s = s, d = d, e = e
    _simRun(b) { both(cells, mode, (w, h), s.count, { Tensor(s[$0], 0).data }, { Tensor(w, h, $2, data: $1).write(d[$0], 0, 0, 0, 0) }, { i, v, n in if let e { Tensor(w, h, n, data: v).write(e[i], 0, 0, 0, 0) } }) }
  }
}

// MARK: Training

/// What one step read: the state before it
public final class MPSRNNMatrixTrainingState: MPSState, @unchecked Sendable { fileprivate var h: [Float] = [], c: [Float]? }
/// One layer whose weights are matrices that the app holds, with the gradients of a whole sequence.
/// In what order the matrices come is up to the system: `encodeCopyWeights` finds one by its name.
public final class MPSRNNMatrixTrainingLayer: MPSKernel {
  /// Where a gate's weights lie in the list of matrices, as Apple's have them: what works on the input is turned round, and an LSTM keeps the four gates' side by side in one matrix, with their biases in the next.
  private struct Place { var id: MPSRNNMatrixId, matrix: Int, across: Int, turned: Bool }
  private let cell: Cell, places: [Place], sizes: [(rows: Int, columns: Int, half: Bool)]
  public var inputFeatureChannels: Int { cell.ins }
  public var outputFeatureChannels: Int { cell.outs }
  public var storeAllIntermediateStates = false, recurrentOutputIsTemporary = false, trainingStateIsTemporary = false, accumulateWeightGradients = false
  private init(_ d: any MTLDevice, _ c: Cell) { cell = c; var places: [Place] = [], sizes: [(rows: Int, columns: Int, half: Bool)] = []; let n = c.outs
    func one(_ id: MPSRNNMatrixId?, turned: Bool = false, half: Bool = false) {
      guard let id, let p = c.parts[id] else { return }; let rows = p.line ? 1 : p.outs, columns = p.v.count / rows
      places.append(Place(id: id, matrix: sizes.count, across: 0, turned: turned)); sizes.append((turned ? columns : rows, turned ? rows : columns, half))
    }
    if c.kind == .lstm {
      let x = c.gates.indices.filter { c.parts[c.gates[$0].x] != nil }, b = c.gates.indices.filter { c.parts[c.gates[$0].b] != nil }
      if !x.isEmpty { places += x.map { Place(id: c.gates[$0].x, matrix: 0, across: $0 * n, turned: true) }; sizes.append((c.ins, 4 * n, true)) }
      if !b.isEmpty { places += b.map { Place(id: c.gates[$0].b, matrix: sizes.count, across: $0 * n, turned: false) }; sizes.append((1, 4 * n, false)) }
      for g in c.gates { one(g.h, half: true); one(g.c) }
    } else { for g in c.gates { one(g.x, turned: true, half: true); one(g.b); one(g.h, half: true); one(g.c, half: true) } }
    self.places = places; self.sizes = sizes; super.init(device: d); if let p = c.parts.values.first(where: { $0.convolution != nil }) { fatalError("MPSRNNMatrixTrainingLayer: a kernel of \(p.wide) x \(p.high) needs images") } }
  public convenience init(device: any MTLDevice, rnnDescriptor d: MPSRNNDescriptor, trainableWeights: NSMutableArray) { self.init(device, d.cell(device)); let all = matrices(nil); for p in places { fill(all[p.matrix], p, cell.parts[p.id]!.v) }; all.forEach { trainableWeights.add($0) } }
  private func fill(_ m: MPSMatrix, _ p: Place, _ v: [Float]) { let w = cell.parts[p.id]!, rows = w.line ? 1 : w.outs, columns = v.count / rows; for r in 0..<rows { for c in 0..<columns { store(m.place(0, p.turned ? c : r, p.across + (p.turned ? r : c)), m.dataType, v[r * columns + c]) } } }
  private func values(_ m: MPSMatrix, _ p: Place) -> [Float] { let w = cell.parts[p.id]!, rows = w.line ? 1 : w.outs, columns = w.v.count / rows; var v = [Float](repeating: 0, count: w.v.count); for r in 0..<rows { for c in 0..<columns { v[r * columns + c] = loaded(m.place(0, p.turned ? c : r, p.across + (p.turned ? r : c)), m.dataType) } }; return v }
  public func copy(with zone: NSZone? = nil, device: (any MTLDevice)?) -> Self { let k = MPSRNNMatrixTrainingLayer(device ?? self.device, cell); (k.storeAllIntermediateStates, k.recurrentOutputIsTemporary, k.trainingStateIsTemporary, k.accumulateWeightGradients, k.label) = (storeAllIntermediateStates, recurrentOutputIsTemporary, trainingStateIsTemporary, accumulateWeightGradients, label); return k as! Self }
  /// A row for each output channel; biases and diagonals are one row.
  private func matrices(_ t: MPSDataType?) -> [MPSMatrix] { sizes.map { let t = t ?? ($0.half ? .float16 : .float32); return MPSMatrix(device: device, descriptor: .init(rows: $0.rows, columns: $0.columns, rowBytes: MPSMatrixDescriptor.rowBytes(forColumns: $0.columns, dataType: t), dataType: t)) } }
  public func createWeightMatrices(_ out: NSMutableArray) { matrices(nil).forEach { out.add($0) } }
  public func createWeightGradientMatrices(_ out: NSMutableArray, dataType: MPSDataType) { matrices(dataType).forEach { out.add($0) } }
  public func createTemporaryWeightGradientMatrices(_ out: NSMutableArray, dataType: MPSDataType, commandBuffer: any MTLCommandBuffer) { createWeightGradientMatrices(out, dataType: dataType) }
  public func encodeCopyWeights(commandBuffer b: any MTLCommandBuffer, weights: [MPSMatrix], matrixId: MPSRNNMatrixId, matrix m: MPSMatrix, copyFromWeightsToMatrix there: Bool, matrixOffset o: MTLOrigin) {
    guard let p = places.first(where: { $0.id == matrixId }), p.matrix < weights.count else { return }; let w = weights[p.matrix], part = cell.parts[matrixId]!, tall = part.line ? 1 : part.outs, wide = part.v.count / tall
    // Apple's wants the terms of a bias as a column; a row works here too.
    let column = part.line && m.columns - o.y == 1 && wide > 1
    _simRun(b) { for r in 0..<tall { for c in 0..<wide {
      let (y, x) = column ? (c, r) : (r, c); guard y + o.x < m.rows, x + o.y < m.columns else { continue }
      let far = m.place(0, y + o.x, x + o.y), near = w.place(0, p.turned ? c : r, p.across + (p.turned ? r : c))
      if there { store(far, m.dataType, loaded(near, w.dataType)) } else { store(near, w.dataType, loaded(far, m.dataType)) }
    } } }
  }
  private func parts(_ w: [MPSMatrix]) -> [MPSRNNMatrixId: Part] { var r: [MPSRNNMatrixId: Part] = [:]; for q in places where q.matrix < w.count { let p = cell.parts[q.id]!; r[q.id] = Part(values(w[q.matrix], q), p.outs, p.ins, line: p.line) }; return r }

  public func encodeForwardSequence(commandBuffer b: any MTLCommandBuffer, sourceMatrices s: [MPSMatrix], destinationMatrices d: [MPSMatrix], trainingStates: NSMutableArray, weights: [MPSMatrix]) { encodeForwardSequence(commandBuffer: b, sourceMatrices: s, sourceOffsets: nil, destinationMatrices: d, destinationOffsets: nil, trainingStates: trainingStates, recurrentInputState: nil, recurrentOutputStates: nil, weights: weights) }
  public func encodeForwardSequence(commandBuffer b: any MTLCommandBuffer, sourceMatrices s: [MPSMatrix], sourceOffsets: UnsafeMutablePointer<Int>?, destinationMatrices d: [MPSMatrix], destinationOffsets: UnsafeMutablePointer<Int>?, trainingStates: NSMutableArray, recurrentInputState from: MPSRNNRecurrentMatrixState?, recurrentOutputStates out: NSMutableArray?, weights: [MPSMatrix]) {
    guard let rows = s.first?.rows else { return }; let before = s.indices.map { sourceOffsets?[$0] ?? 0 }, after = d.indices.map { destinationOffsets?[$0] ?? 0 }, seen = s.map { _ in let t = MPSRNNMatrixTrainingState(resources: nil); t.isTemporary = trainingStateIsTemporary; trainingStates.add(t); return t }
    let states = s.indices.map { i -> MPSRNNRecurrentMatrixState? in guard let out, storeAllIntermediateStates || i == s.count - 1 else { return nil }; let t = MPSRNNRecurrentMatrixState([cell], device, rows); t.isTemporary = recurrentOutputIsTemporary; out.add(t); return t }
    nonisolated(unsafe) let given = from, made = states, me = self
    _simRun(b) {
      let cell = me.cell, p = me.parts(weights), n = cell.outs, t = Tape(rows, 1), none = [Float](repeating: 0, count: rows * n); var h = Node(given?.outputs[0].rows(n, 0) ?? none), c = cell.kind == .lstm ? Node(given?.memories[0]?.rows(n, 0) ?? none) : nil
      for i in s.indices {
        seen[i].h = h.v; seen[i].c = c?.v; let r = cell.step(t, p, Node(s[i].rows(cell.ins, before[i])), h, c); h = r.h; c = r.c; if i < d.count { d[i].fill(h.v, n, after[i]) }
        if let t = made[i] { t.outputs[0].fill(h.v, n); if let c { t.memories[0]?.fill(c.v, n) } }
      }
    }
  }
  public func encodeGradientSequence(commandBuffer b: any MTLCommandBuffer, forwardSources: [MPSMatrix], sourceGradients: [MPSMatrix], destinationGradients: [MPSMatrix]?, weightGradients: [MPSMatrix]?, trainingStates: [MPSRNNMatrixTrainingState], weights: [MPSMatrix]) { encodeGradientSequence(commandBuffer: b, forwardSources: forwardSources, forwardSourceOffsets: nil, sourceGradients: sourceGradients, sourceOffsets: nil, destinationGradients: destinationGradients, destinationOffsets: nil, weightGradients: weightGradients, trainingStates: trainingStates, recurrentInputState: nil, recurrentOutputStates: nil, weights: weights) }
  /// Goes from the last step to the first. The recurrent states here are gradients of the output and the memory.
  public func encodeGradientSequence(commandBuffer b: any MTLCommandBuffer, forwardSources s: [MPSMatrix], forwardSourceOffsets: UnsafeMutablePointer<Int>?, sourceGradients g: [MPSMatrix], sourceOffsets: UnsafeMutablePointer<Int>?, destinationGradients d: [MPSMatrix]?, destinationOffsets: UnsafeMutablePointer<Int>?, weightGradients: [MPSMatrix]?, trainingStates: [MPSRNNMatrixTrainingState], recurrentInputState from: MPSRNNRecurrentMatrixState?, recurrentOutputStates out: NSMutableArray?, weights: [MPSMatrix]) {
    guard let rows = s.first?.rows else { return }; let first = s.indices.map { forwardSourceOffsets?[$0] ?? 0 }, before = g.indices.map { sourceOffsets?[$0] ?? 0 }, after = s.indices.map { d == nil ? 0 : destinationOffsets?[$0] ?? 0 }, add = accumulateWeightGradients
    let states = s.indices.reversed().map { i -> (Int, MPSRNNRecurrentMatrixState?) in guard let out, storeAllIntermediateStates || i == 0 else { return (i, nil) }; let t = MPSRNNRecurrentMatrixState([cell], device, rows); t.isTemporary = recurrentOutputIsTemporary; out.add(t); return (i, t) }
    nonisolated(unsafe) let given = from, made = states, me = self
    _simRun(b) {
      let cell = me.cell, p = me.parts(weights), n = cell.outs; var dh = given?.outputs[0].rows(n, 0) ?? .init(repeating: 0, count: rows * n), dc = given?.memories[0]?.rows(n, 0) ?? []
      for (i, state) in made {
        let t = Tape(rows, 1, record: true), x = Node(s[i].rows(cell.ins, first[i])), h0 = Node(trainingStates[i].h), c0 = trainingStates[i].c.map { Node($0) }, r = cell.step(t, p, x, h0, c0)
        r.h.g = zip(g[i].rows(n, before[i]), dh).map(+); if let c = r.c { c.g = dc.isEmpty ? .init(repeating: 0, count: c.v.count) : dc }; t.goBack()
        func got(_ a: Node) -> [Float] { a.g.isEmpty ? .init(repeating: 0, count: a.v.count) : a.g }
        dh = got(h0); if let c0 { dc = got(c0) }; d?[i].fill(got(x), cell.ins, after[i]); if let state { state.outputs[0].fill(dh, n); state.memories[0]?.fill(dc, n) }
      }
      for q in me.places { guard let m = weightGradients?[q.matrix] else { break }; let w = p[q.id]!; var v = w.g.isEmpty ? [Float](repeating: 0, count: w.v.count) : w.g; if add { v = zip(v, me.values(m, q)).map(+) }; me.fill(m, q, v) }
    }
  }
}
