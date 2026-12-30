import Foundation
import Metal

// The way back through the network layers that work on matrices, where every row is one input.
// `primarySourceMatrixOrigin` belongs to the gradient, `secondarySourceMatrixOrigin` to the other matrix.

private func part(_ limit: Int, _ size: Int, _ from: Int) -> Int { max(0, min(limit, size - from)) }
extension MPSVector {
  func put(_ i: Int, _ v: Int, _ x: Float) { if v < vectors { store(data.contents() + offset + v * vectorBytes + i * dataType.bytes, dataType, x) } }
}
public class MPSMatrixSoftMaxGradient: MPSMatrixBinaryKernel {
  public final var sourceRows = Int.max, sourceColumns = Int.max
  public override init(device: any MTLDevice) { super.init(device: device) }
  var logarithm: Bool { false }
  var another: MPSMatrixSoftMaxGradient { .init(device: device) }
  public final func copy(with zone: NSZone? = nil, device: (any MTLDevice)?) -> Self { let k = another; k.sourceRows = sourceRows; k.sourceColumns = sourceColumns; return same(k) as! Self }
  /// The results of the way there are enough: the gradient doesn't need what went in.
  public final func encode(to b: any MTLCommandBuffer, gradientMatrix g: MPSMatrix, forwardOutputMatrix y: MPSMatrix, resultMatrix o: MPSMatrix) {
    let from = primarySourceMatrixOrigin, side = secondarySourceMatrixOrigin, to = resultMatrixOrigin, rows = part(sourceRows, g.rows, from.x), columns = part(sourceColumns, g.columns, from.y), log = logarithm, all = parts(g.matrices)
    _simRun(b) {
      for m in all { parallel(rows, columns * 4) { r in
        let a = (0..<columns).map { g.value(m, r + from.x, $0 + from.y) }, v = (0..<columns).map { let x = y.value(m, r + side.x, $0 + side.y); return log ? exp(x) : x }
        let sum = log ? a.reduce(0, +) : zip(a, v).reduce(Float(0)) { $0 + $1.0 * $1.1 }
        for c in 0..<columns { store(o.place(m, r + to.x, c + to.y), o.dataType, log ? a[c] - v[c] * sum : v[c] * (a[c] - sum)) }
      } }
    }
  }
}
public final class MPSMatrixLogSoftMaxGradient: MPSMatrixSoftMaxGradient { public override init(device: any MTLDevice) { super.init(device: device) }; override var logarithm: Bool { true }; override var another: MPSMatrixSoftMaxGradient { MPSMatrixLogSoftMaxGradient(device: device) } }

public final class MPSMatrixNeuronGradient: MPSMatrixBinaryKernel {
  public var sourceNumberOfFeatureVectors = Int.max, sourceInputFeatureChannels = Int.max, alpha = 1.0
  private var neuron = MPSNNNeuronDescriptor(.none)
  public override init(device: any MTLDevice) { super.init(device: device) }
  public func setNeuronType(_ t: MPSCNNNeuronType, parameterA: Float, parameterB: Float, parameterC: Float) { neuron = .init(t, parameterA, parameterB, parameterC) }
  public func setNeuronToPReLUWithParametersA(_ a: Data) { neuron = .init(.pReLU, 0, 0, 0, a) }
  public func neuronType() -> MPSCNNNeuronType { neuron.neuronType }
  public func neuronParameterA() -> Float { neuron.a }
  public func neuronParameterB() -> Float { neuron.b }
  public func neuronParameterC() -> Float { neuron.c }
  public func copy(with zone: NSZone? = nil, device: (any MTLDevice)?) -> Self {
    let k = MPSMatrixNeuronGradient(device: device ?? self.device); (k.sourceNumberOfFeatureVectors, k.sourceInputFeatureChannels, k.alpha, k.neuron) = (sourceNumberOfFeatureVectors, sourceInputFeatureChannels, alpha, neuron.copy() as! MPSNNNeuronDescriptor); return same(k) as! Self
  }
  public func encode(to b: any MTLCommandBuffer, gradientMatrix g: MPSMatrix, inputMatrix s: MPSMatrix, biasVector: MPSVector?, resultGradientForDataMatrix o: MPSMatrix, resultGradientForBiasVector ob: MPSVector?) {
    let from = primarySourceMatrixOrigin, side = secondarySourceMatrixOrigin, to = resultMatrixOrigin, rows = part(sourceNumberOfFeatureVectors, g.rows, from.x), columns = part(sourceInputFeatureChannels, g.columns, from.y), alpha = Float(alpha), f = neuron.slope, all = parts(g.matrices)
    _simRun(b) {
      for m in all {
        var sums = [Float](repeating: 0, count: columns)
        for r in 0..<rows { for c in 0..<columns {
          let v = g.value(m, r + from.x, c + from.y) * f(alpha * s.value(m, r + side.x, c + side.y) + (biasVector?.value(c) ?? 0), c); sums[c] += v; store(o.place(m, r + to.x, c + to.y), o.dataType, alpha * v)
        } }
        if let ob { for c in 0..<columns { ob.put(c, m, sums[c]) } }
      }
    }
  }
}
/// The gradient that comes in is the one before the neuron: MPSMatrixNeuronGradient works that out.
public final class MPSMatrixFullyConnectedGradient: MPSMatrixBinaryKernel {
  public var sourceNumberOfFeatureVectors = Int.max, sourceInputFeatureChannels = Int.max, sourceOutputFeatureChannels = Int.max, alpha = 1.0
  public override init(device: any MTLDevice) { super.init(device: device) }
  public func copy(with zone: NSZone? = nil, device: (any MTLDevice)?) -> Self {
    let k = MPSMatrixFullyConnectedGradient(device: device ?? self.device); (k.sourceNumberOfFeatureVectors, k.sourceInputFeatureChannels, k.sourceOutputFeatureChannels, k.alpha) = (sourceNumberOfFeatureVectors, sourceInputFeatureChannels, sourceOutputFeatureChannels, alpha); return same(k) as! Self
  }
  /// alpha · gradient · weights, turned
  public func encodeForData(to b: any MTLCommandBuffer, gradientMatrix g: MPSMatrix, weightMatrix w: MPSMatrix, resultGradientForDataMatrix o: MPSMatrix) {
    let from = primarySourceMatrixOrigin, side = secondarySourceMatrixOrigin, to = resultMatrixOrigin, rows = part(sourceNumberOfFeatureVectors, g.rows, from.x), outs = min(part(sourceOutputFeatureChannels, g.columns, from.y), part(.max, w.columns, side.y)), ins = part(sourceInputFeatureChannels, w.rows, side.x), alpha = Float(alpha), all = parts(g.matrices)
    _simRun(b) {
      for m in all {
        let k = (0..<ins * outs).map { w.value(m, $0 / max(1, outs) + side.x, $0 % max(1, outs) + side.y) }
        parallel(rows, ins * outs) { r in
          let v = (0..<outs).map { g.value(m, r + from.x, $0 + from.y) }
          for i in 0..<ins { var sum: Float = 0; for c in 0..<outs { sum += v[c] * k[i * outs + c] }; store(o.place(m, r + to.x, i + to.y), o.dataType, alpha * sum) }
        }
      }
    }
  }
  /// alpha · input, turned · gradient, and for the bias the sum of all rows of the gradient
  public func encodeForWeightsAndBias(to b: any MTLCommandBuffer, gradientMatrix g: MPSMatrix, inputMatrix s: MPSMatrix, resultGradientForWeightMatrix o: MPSMatrix, resultGradientForBiasVector ob: MPSVector?) {
    let from = primarySourceMatrixOrigin, side = secondarySourceMatrixOrigin, to = resultMatrixOrigin, rows = part(sourceNumberOfFeatureVectors, g.rows, from.x), outs = part(sourceOutputFeatureChannels, g.columns, from.y), ins = part(sourceInputFeatureChannels, s.columns, side.y), alpha = Float(alpha), all = parts(g.matrices)
    _simRun(b) {
      for m in all {
        let v = (0..<rows * outs).map { g.value(m, $0 / max(1, outs) + from.x, $0 % max(1, outs) + from.y) }
        parallel(ins, rows * outs) { i in
          var sums = [Float](repeating: 0, count: outs); for r in 0..<rows { let x = s.value(m, r + side.x, i + side.y); for c in 0..<outs { sums[c] += x * v[r * outs + c] } }
          for c in 0..<outs { store(o.place(m, i + to.x, c + to.y), o.dataType, alpha * sums[c]) }
        }
        if let ob { for c in 0..<outs { var sum: Float = 0; for r in 0..<rows { sum += v[r * outs + c] }; ob.put(c, m, sum) } }
      }
    }
  }
}
/// Mean and variance count as worked out from this very input, so they change with it too.
public final class MPSMatrixBatchNormalizationGradient: MPSMatrixBinaryKernel {
  public var sourceNumberOfFeatureVectors = Int.max, sourceInputFeatureChannels = Int.max, epsilon = Float.leastNormalMagnitude
  private var neuron = MPSNNNeuronDescriptor(.none)
  public override init(device: any MTLDevice) { super.init(device: device) }
  public func setNeuronType(_ t: MPSCNNNeuronType, parameterA: Float, parameterB: Float, parameterC: Float) { neuron = .init(t, parameterA, parameterB, parameterC) }
  public func neuronType() -> MPSCNNNeuronType { neuron.neuronType }
  public func neuronParameterA() -> Float { neuron.a }
  public func neuronParameterB() -> Float { neuron.b }
  public func neuronParameterC() -> Float { neuron.c }
  public func copy(with zone: NSZone? = nil, device: (any MTLDevice)?) -> Self {
    let k = MPSMatrixBatchNormalizationGradient(device: device ?? self.device); (k.sourceNumberOfFeatureVectors, k.sourceInputFeatureChannels, k.epsilon, k.neuron) = (sourceNumberOfFeatureVectors, sourceInputFeatureChannels, epsilon, neuron.copy() as! MPSNNNeuronDescriptor); return same(k) as! Self
  }
  public func encode(to b: any MTLCommandBuffer, gradientMatrix g: MPSMatrix, inputMatrix s: MPSMatrix, mean meanVector: MPSVector, varianceVector: MPSVector, gammaVector: MPSVector?, betaVector: MPSVector?, resultGradientForDataMatrix o: MPSMatrix, resultGradientForGammaVector og: MPSVector?, resultGradientForBetaVector ob: MPSVector?) {
    let from = primarySourceMatrixOrigin, side = secondarySourceMatrixOrigin, to = resultMatrixOrigin, rows = part(sourceNumberOfFeatureVectors, g.rows, from.x), columns = part(sourceInputFeatureChannels, g.columns, from.y), e = epsilon, f = neuron.slope, all = parts(g.matrices)
    _simRun(b) {
      for m in all { for c in 0..<columns {
        let mean = meanVector.value(c, m), by = 1 / (varianceVector.value(c, m) + e).squareRoot(), gamma = gammaVector?.value(c, m) ?? 1, beta = betaVector?.value(c, m) ?? 0
        let x = (0..<rows).map { (s.value(m, $0 + side.x, c + side.y) - mean) * by }, v = (0..<rows).map { g.value(m, $0 + from.x, c + from.y) * f(gamma * x[$0] + beta, c) }
        let sum = v.reduce(0, +), both = zip(v, x).reduce(Float(0)) { $0 + $1.0 * $1.1 }, n = Float(max(1, rows))
        for r in 0..<rows { store(o.place(m, r + to.x, c + to.y), o.dataType, gamma * by * (v[r] - sum / n - x[r] * both / n)) }
        og?.put(c, m, both); ob?.put(c, m, sum)
      } }
    }
  }
}
