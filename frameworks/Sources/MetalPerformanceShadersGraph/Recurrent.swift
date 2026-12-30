import Foundation
import MetalPerformanceShaders

// Recurrent layers, put together from smaller operations, one round per time step. Their gradients follow by themselves.

extension MPSGraph {
  private func act(_ a: MPSGraphRNNActivation, _ x: MPSGraphTensor) -> MPSGraphTensor {
    switch a {
    case .none: return x; case .relu: return reLU(with: x, name: nil); case .tanh: return tanh(with: x, name: nil); case .sigmoid: return sigmoid(with: x, name: nil)
    case .hardSigmoid: return clamp(plus(scaled(x, 0.2), 0.5), min: constant(0, dataType: x.dataType), max: constant(1, dataType: x.dataType), name: nil)
    }
  }
  private func cut(_ t: MPSGraphTensor?, _ axis: Int, _ k: Int, _ n: Int) -> MPSGraphTensor? { t.map { let l = $0.fixed("a recurrent layer"), m = l[axis < 0 ? axis + l.count : axis] / n; return n == 1 ? $0 : sliceTensor($0, dimension: axis, start: k * m, length: m, name: nil) } }
  private func turned(_ t: MPSGraphTensor) -> MPSGraphTensor { transposeTensor(t, dimension: -1, withDimension: -2, name: nil) }
  private func more(_ a: MPSGraphTensor, _ b: MPSGraphTensor?) -> MPSGraphTensor { b.map { addition(a, $0, name: nil) } ?? a }
  private func less(_ h: MPSGraphTensor, _ m: MPSGraphTensor?) -> MPSGraphTensor { m.map { multiplication(h, $0, name: nil) } ?? h }

  private struct Inputs { var x: MPSGraphTensor, r: MPSGraphTensor, w: MPSGraphTensor? = nil, b: MPSGraphTensor? = nil, m: MPSGraphTensor? = nil, p: MPSGraphTensor? = nil, h: MPSGraphTensor? = nil, c: MPSGraphTensor? = nil, b2: MPSGraphTensor? = nil }
  /// Runs a layer in one or two directions. A layer that only runs backward gives its results in the order it makes them, the last time step first, as measured on Apple's simulator.
  /// `step` gets the input of one time step and the state, and gives the new state first.
  private func layer(_ i: Inputs, gates: Int, reverse: Bool, both: Bool, outputs: [Bool], name: String?, _ step: (_ x: MPSGraphTensor, _ rT: MPSGraphTensor, _ i: Inputs, _ state: [MPSGraphTensor]) -> [MPSGraphTensor]) -> [MPSGraphTensor] {
    let s = i.x.fixed("a recurrent layer"), ways = both ? 2 : 1, hidden = i.r.fixed("a recurrent layer").last!; var all = [[MPSGraphTensor]]()
    for way in 0..<ways {
      var j = i; j.r = both ? squeeze(sliceTensor(i.r, dimension: 0, start: way, length: 1, name: nil), axis: 0, name: nil) : i.r; j.w = cut(i.w, 0, way, ways); j.b = cut(i.b, -1, way, ways); j.p = cut(i.p, -1, way, ways); j.b2 = cut(i.b2, -1, way, ways); j.h = cut(i.h, -1, way, ways); j.c = cut(i.c, -1, way, ways); j.m = cut(i.m, -1, way, i.m.map { $0.fixed("a mask").last! } == hidden * ways ? ways : 1)
      let x = more(j.w.map { matrixMultiplication(primary: i.x, secondary: turned($0), name: nil) } ?? cut(i.x, -1, way, ways)!, j.b), rT = turned(j.r), empty = constant(0, shape: [s[1], hidden].map { NSNumber(value: $0) }, dataType: i.x.dataType)
      var state = [j.h ?? empty, j.c ?? empty], kept = [[MPSGraphTensor]](repeating: [], count: outputs.count), times = Array(0..<s[0]); if way == 1 || reverse && !both { times.reverse() }
      for t in times { let out = step(sliceTensor(x, starts: [NSNumber(value: t)], ends: [NSNumber(value: t + 1)], strides: [1], startMask: 0, endMask: 0, squeezeMask: 1, name: nil), rT, j, state); for k in out.indices { kept[k].append(out[k]) }; state = [out[0], out[1]] }
      all.append(zip(kept, outputs).compactMap { k, on in on ? stack(way == 0 ? k : k.reversed(), axis: 0, name: both ? nil : name) : nil })
    }
    return both ? zip(all[0], all[1]).map { concatTensors([$0, $1], dimension: -1, name: name) } : all[0]
  }
  /// The gradients for what is there, in order. A gradient from the future belongs to the last step of each direction.
  private func gradients(_ out: [MPSGraphTensor], _ d: MPSGraphTensor, _ future: [(Int, MPSGraphTensor?)], both: Bool, reverse: Bool, _ inputs: [MPSGraphTensor?]) -> [MPSGraphTensor] {
    var start = [out[0]: d]
    for (k, g) in future { if let g {
      let n = out[k].fixed("a recurrent layer")[0], end = sliceTensor(out[k], dimension: 0, start: n - 1, length: 1, name: nil)
      let last = both ? concatTensors([cut(end, -1, 0, 2)!, cut(sliceTensor(out[k], dimension: 0, start: 0, length: 1, name: nil), -1, 1, 2)!], dimension: -1, name: nil) : end; start[last] = reshapeLike(g, last)
    } }
    let given = inputs.compactMap { $0 }, all = gradients(of: start, with: given); return given.map { all[$0]! }
  }

  // MARK: One gate

  private func simple(_ i: Inputs, _ d: MPSGraphSingleGateRNNDescriptor, training: Bool, _ name: String?) -> [MPSGraphTensor] {
    let r = layer(i, gates: 1, reverse: d.reverse, both: d.bidirectional, outputs: [true, false, training], name: name) { x, rT, i, s in let z = addition(x, matrixMultiplication(primary: less(s[0], i.m), secondary: rT, name: nil), name: nil), h = act(d.activation, z); return [h, h, z] }; return r
  }
  open func singleGateRNN(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, inputWeight: MPSGraphTensor?, bias: MPSGraphTensor?, initState: MPSGraphTensor?, mask: MPSGraphTensor?, descriptor d: MPSGraphSingleGateRNNDescriptor, name: String?) -> [MPSGraphTensor] { simple(Inputs(x: source, r: recurrentWeight, w: inputWeight, b: bias, m: mask, h: initState), d, training: d.training, name) }
  open func singleGateRNN(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, inputWeight: MPSGraphTensor?, bias: MPSGraphTensor?, initState: MPSGraphTensor?, descriptor d: MPSGraphSingleGateRNNDescriptor, name: String?) -> [MPSGraphTensor] { singleGateRNN(source, recurrentWeight: recurrentWeight, inputWeight: inputWeight, bias: bias, initState: initState, mask: nil, descriptor: d, name: name) }
  open func singleGateRNN(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, initState: MPSGraphTensor?, descriptor d: MPSGraphSingleGateRNNDescriptor, name: String?) -> [MPSGraphTensor] { singleGateRNN(source, recurrentWeight: recurrentWeight, inputWeight: nil, bias: nil, initState: initState, descriptor: d, name: name) }
  open func singleGateRNNGradients(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, sourceGradient: MPSGraphTensor, zState: MPSGraphTensor, stateGradient: MPSGraphTensor?, inputWeight: MPSGraphTensor?, bias: MPSGraphTensor?, initState: MPSGraphTensor?, mask: MPSGraphTensor?, descriptor d: MPSGraphSingleGateRNNDescriptor, name: String?) -> [MPSGraphTensor] {
    gradients(simple(Inputs(x: source, r: recurrentWeight, w: inputWeight, b: bias, m: mask, h: initState), d, training: false, nil), sourceGradient, [(0, stateGradient)], both: d.bidirectional, reverse: d.reverse, [source, recurrentWeight, inputWeight, bias, initState])
  }
  open func singleGateRNNGradients(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, sourceGradient: MPSGraphTensor, zState: MPSGraphTensor, inputWeight: MPSGraphTensor?, bias: MPSGraphTensor?, initState: MPSGraphTensor?, mask: MPSGraphTensor?, descriptor d: MPSGraphSingleGateRNNDescriptor, name: String?) -> [MPSGraphTensor] { singleGateRNNGradients(source, recurrentWeight: recurrentWeight, sourceGradient: sourceGradient, zState: zState, stateGradient: nil, inputWeight: inputWeight, bias: bias, initState: initState, mask: mask, descriptor: d, name: name) }
  open func singleGateRNNGradients(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, sourceGradient: MPSGraphTensor, zState: MPSGraphTensor, inputWeight: MPSGraphTensor?, bias: MPSGraphTensor?, initState: MPSGraphTensor?, descriptor d: MPSGraphSingleGateRNNDescriptor, name: String?) -> [MPSGraphTensor] { singleGateRNNGradients(source, recurrentWeight: recurrentWeight, sourceGradient: sourceGradient, zState: zState, inputWeight: inputWeight, bias: bias, initState: initState, mask: nil, descriptor: d, name: name) }
  open func singleGateRNNGradients(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, sourceGradient: MPSGraphTensor, zState: MPSGraphTensor, initState: MPSGraphTensor?, descriptor d: MPSGraphSingleGateRNNDescriptor, name: String?) -> [MPSGraphTensor] { singleGateRNNGradients(source, recurrentWeight: recurrentWeight, sourceGradient: sourceGradient, zState: zState, inputWeight: nil, bias: nil, initState: initState, descriptor: d, name: name) }

  // MARK: LSTM

  private func long(_ i: Inputs, _ d: MPSGraphLSTMDescriptor, outputs: [Bool], _ name: String?) -> [MPSGraphTensor] {
    layer(i, gates: 4, reverse: d.reverse, both: d.bidirectional, outputs: outputs, name: name) { x, rT, i, s in
      var z = addition(x, matrixMultiplication(primary: less(s[0], i.m), secondary: rT, name: nil), name: nil); if let p = i.p { z = addition(z, multiplication(p, concatTensors([s[1], s[1], s[1], s[1]], dimension: -1, name: nil), name: nil), name: nil) }
      let g = split(z, numSplits: 4, axis: -1, name: nil), f = d.forgetGateLast ? 2 : 1, a = act(d.inputGateActivation, g[0]), forget = act(d.forgetGateActivation, g[f]), new = act(d.cellGateActivation, g[3 - f]), o = act(d.outputGateActivation, g[3])
      let c = addition(multiplication(forget, s[1], name: nil), multiplication(a, new, name: nil), name: nil), h = multiplication(o, act(d.activation, c), name: nil); return outputs[2] ? [h, c, concatTensors(d.forgetGateLast ? [a, new, forget, o] : [a, forget, new, o], dimension: -1, name: nil)] : [h, c]
    }
  }
  open func LSTM(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, inputWeight: MPSGraphTensor?, bias: MPSGraphTensor?, initState: MPSGraphTensor?, initCell: MPSGraphTensor?, mask: MPSGraphTensor?, peephole: MPSGraphTensor?, descriptor d: MPSGraphLSTMDescriptor, name: String?) -> [MPSGraphTensor] { long(Inputs(x: source, r: recurrentWeight, w: inputWeight, b: bias, m: mask, p: peephole, h: initState, c: initCell), d, outputs: [true, d.produceCell || d.training, d.training], name) }
  open func LSTM(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, inputWeight: MPSGraphTensor?, bias: MPSGraphTensor?, initState: MPSGraphTensor?, initCell: MPSGraphTensor?, descriptor d: MPSGraphLSTMDescriptor, name: String?) -> [MPSGraphTensor] { LSTM(source, recurrentWeight: recurrentWeight, inputWeight: inputWeight, bias: bias, initState: initState, initCell: initCell, mask: nil, peephole: nil, descriptor: d, name: name) }
  open func LSTM(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, initState: MPSGraphTensor?, initCell: MPSGraphTensor?, descriptor d: MPSGraphLSTMDescriptor, name: String?) -> [MPSGraphTensor] { LSTM(source, recurrentWeight: recurrentWeight, inputWeight: nil, bias: nil, initState: initState, initCell: initCell, descriptor: d, name: name) }
  open func LSTMGradients(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, sourceGradient: MPSGraphTensor, zState: MPSGraphTensor, cellOutputFwd: MPSGraphTensor, stateGradient: MPSGraphTensor?, cellGradient: MPSGraphTensor?, inputWeight: MPSGraphTensor?, bias: MPSGraphTensor?, initState: MPSGraphTensor?, initCell: MPSGraphTensor?, mask: MPSGraphTensor?, peephole: MPSGraphTensor?, descriptor d: MPSGraphLSTMDescriptor, name: String?) -> [MPSGraphTensor] {
    gradients(long(Inputs(x: source, r: recurrentWeight, w: inputWeight, b: bias, m: mask, p: peephole, h: initState, c: initCell), d, outputs: [true, true, false], nil), sourceGradient, [(0, stateGradient), (1, cellGradient)], both: d.bidirectional, reverse: d.reverse, [source, recurrentWeight, inputWeight, bias, peephole, initState, initCell])
  }
  open func LSTMGradients(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, sourceGradient: MPSGraphTensor, zState: MPSGraphTensor, cellOutputFwd: MPSGraphTensor, inputWeight: MPSGraphTensor?, bias: MPSGraphTensor?, initState: MPSGraphTensor?, initCell: MPSGraphTensor?, mask: MPSGraphTensor?, descriptor d: MPSGraphLSTMDescriptor, name: String?) -> [MPSGraphTensor] { LSTMGradients(source, recurrentWeight: recurrentWeight, sourceGradient: sourceGradient, zState: zState, cellOutputFwd: cellOutputFwd, stateGradient: nil, cellGradient: nil, inputWeight: inputWeight, bias: bias, initState: initState, initCell: initCell, mask: mask, peephole: nil, descriptor: d, name: name) }
  open func LSTMGradients(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, sourceGradient: MPSGraphTensor, zState: MPSGraphTensor, cellOutputFwd: MPSGraphTensor, inputWeight: MPSGraphTensor?, bias: MPSGraphTensor?, initState: MPSGraphTensor?, initCell: MPSGraphTensor?, descriptor d: MPSGraphLSTMDescriptor, name: String?) -> [MPSGraphTensor] { LSTMGradients(source, recurrentWeight: recurrentWeight, sourceGradient: sourceGradient, zState: zState, cellOutputFwd: cellOutputFwd, inputWeight: inputWeight, bias: bias, initState: initState, initCell: initCell, mask: nil, descriptor: d, name: name) }
  open func LSTMGradients(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, sourceGradient: MPSGraphTensor, zState: MPSGraphTensor, cellOutputFwd: MPSGraphTensor, descriptor d: MPSGraphLSTMDescriptor, name: String?) -> [MPSGraphTensor] { LSTMGradients(source, recurrentWeight: recurrentWeight, sourceGradient: sourceGradient, zState: zState, cellOutputFwd: cellOutputFwd, inputWeight: nil, bias: nil, initState: nil, initCell: nil, descriptor: d, name: name) }

  // MARK: GRU

  private func gated(_ i: Inputs, _ d: MPSGraphGRUDescriptor, training: Bool, _ name: String?) -> [MPSGraphTensor] {
    layer(i, gates: 3, reverse: d.reverse, both: d.bidirectional, outputs: [true, false, training], name: name) { x, rT, i, s in
      // The columns of the turned weights: update, reset, output
      let g = split(x, numSplits: 3, axis: -1, name: nil), w = split(rT, numSplits: 3, axis: -1, name: nil), (u, v) = d.resetGateFirst ? (1, 0) : (0, 1), h = less(s[0], i.m); func times(_ h: MPSGraphTensor, _ k: Int) -> MPSGraphTensor { matrixMultiplication(primary: h, secondary: w[k], name: nil) }
      let z = act(d.updateGateActivation, addition(g[u], times(h, u), name: nil)), r = act(d.resetGateActivation, addition(g[v], times(h, v), name: nil))
      let c = d.resetAfter ? multiplication(more(times(h, 2), i.b2), r, name: nil) : times(less(multiplication(s[0], r, name: nil), i.m), 2), o = act(d.outputGateActivation, addition(g[2], c, name: nil)), (old, new) = d.flipZ ? (rest(z), z) : (z, rest(z))
      let out = addition(multiplication(old, s[0], name: nil), multiplication(new, o, name: nil), name: nil); return training ? [out, out, concatTensors(d.resetGateFirst ? [r, z, o] : [z, r, o], dimension: -1, name: nil)] : [out, out]
    }
  }
  open func GRU(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, inputWeight: MPSGraphTensor?, bias: MPSGraphTensor?, initState: MPSGraphTensor?, mask: MPSGraphTensor?, secondaryBias: MPSGraphTensor?, descriptor d: MPSGraphGRUDescriptor, name: String?) -> [MPSGraphTensor] { gated(Inputs(x: source, r: recurrentWeight, w: inputWeight, b: bias, m: mask, h: initState, b2: secondaryBias), d, training: d.training, name) }
  open func GRU(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, inputWeight: MPSGraphTensor?, bias: MPSGraphTensor?, initState: MPSGraphTensor?, descriptor d: MPSGraphGRUDescriptor, name: String?) -> [MPSGraphTensor] { GRU(source, recurrentWeight: recurrentWeight, inputWeight: inputWeight, bias: bias, initState: initState, mask: nil, secondaryBias: nil, descriptor: d, name: name) }
  open func GRU(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, inputWeight: MPSGraphTensor?, bias: MPSGraphTensor?, descriptor d: MPSGraphGRUDescriptor, name: String?) -> [MPSGraphTensor] { GRU(source, recurrentWeight: recurrentWeight, inputWeight: inputWeight, bias: bias, initState: nil, descriptor: d, name: name) }
  open func GRUGradients(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, sourceGradient: MPSGraphTensor, zState: MPSGraphTensor, outputFwd: MPSGraphTensor, stateGradient: MPSGraphTensor?, inputWeight: MPSGraphTensor?, bias: MPSGraphTensor?, initState: MPSGraphTensor?, mask: MPSGraphTensor?, secondaryBias: MPSGraphTensor?, descriptor d: MPSGraphGRUDescriptor, name: String?) -> [MPSGraphTensor] {
    gradients(gated(Inputs(x: source, r: recurrentWeight, w: inputWeight, b: bias, m: mask, h: initState, b2: secondaryBias), d, training: false, nil), sourceGradient, [(0, stateGradient)], both: d.bidirectional, reverse: d.reverse, [source, recurrentWeight, inputWeight, bias, initState, secondaryBias])
  }
  open func GRUGradients(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, sourceGradient: MPSGraphTensor, zState: MPSGraphTensor, outputFwd: MPSGraphTensor, inputWeight: MPSGraphTensor?, bias: MPSGraphTensor?, initState: MPSGraphTensor?, descriptor d: MPSGraphGRUDescriptor, name: String?) -> [MPSGraphTensor] { GRUGradients(source, recurrentWeight: recurrentWeight, sourceGradient: sourceGradient, zState: zState, outputFwd: outputFwd, stateGradient: nil, inputWeight: inputWeight, bias: bias, initState: initState, mask: nil, secondaryBias: nil, descriptor: d, name: name) }
  open func GRUGradients(_ source: MPSGraphTensor, recurrentWeight: MPSGraphTensor, sourceGradient: MPSGraphTensor, zState: MPSGraphTensor, outputFwd: MPSGraphTensor, inputWeight: MPSGraphTensor?, bias: MPSGraphTensor?, descriptor d: MPSGraphGRUDescriptor, name: String?) -> [MPSGraphTensor] { GRUGradients(source, recurrentWeight: recurrentWeight, sourceGradient: sourceGradient, zState: zState, outputFwd: outputFwd, inputWeight: inputWeight, bias: bias, initState: nil, descriptor: d, name: name) }
}
