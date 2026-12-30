import Foundation
import Metal

// How weights follow their gradients. The formulas are the usual ones from the papers, in the order that Apple's simulator showed (test-apps/metal-probe, section train-optimizers).

public enum MPSNNRegularizationType: UInt, Sendable { case None = 0, L1, L2 }
open class MPSNNOptimizerDescriptor: NSObject {
  open var learningRate: Float, gradientRescale: Float, applyGradientClipping: Bool, gradientClipMax: Float, gradientClipMin: Float, regularizationScale: Float, regularizationType: MPSNNRegularizationType
  public init(learningRate: Float, gradientRescale: Float, applyGradientClipping: Bool, gradientClipMax: Float, gradientClipMin: Float, regularizationType: MPSNNRegularizationType, regularizationScale: Float) {
    self.learningRate = learningRate; self.gradientRescale = gradientRescale; self.applyGradientClipping = applyGradientClipping; self.gradientClipMax = gradientClipMax; self.gradientClipMin = gradientClipMin; self.regularizationType = regularizationType; self.regularizationScale = regularizationScale
  }
  public convenience init(learningRate: Float, gradientRescale: Float, regularizationType: MPSNNRegularizationType, regularizationScale: Float) { self.init(learningRate: learningRate, gradientRescale: gradientRescale, applyGradientClipping: false, gradientClipMax: 0, gradientClipMin: 0, regularizationType: regularizationType, regularizationScale: regularizationScale) }
}

/// Numbers in a vector, matrix or buffer, by index. It holds on to the buffer, since an app may let go of it before the commands run.
struct Line: @unchecked Sendable {
  let keep: any MTLBuffer, start: UnsafeMutableRawPointer, type: MPSDataType, rows: Int, columns: Int, rowBytes: Int
  init(_ v: MPSVector) { keep = v.data; start = v.data.contents() + v.offset; type = v.dataType; rows = v.vectors; columns = v.length; rowBytes = v.vectorBytes }
  init(_ m: MPSMatrix) { keep = m.data; start = m.data.contents() + m.offset; type = m.dataType; rows = m.rows; columns = m.columns; rowBytes = m.rowBytes }
  init(_ b: any MTLBuffer, _ n: Int) { self.init(b, 0, n) }
  init(_ b: any MTLBuffer, _ offset: Int, _ n: Int) { keep = b; start = b.contents() + offset; type = .float32; rows = 1; columns = n; rowBytes = n * 4 }
  subscript(_ r: Int, _ c: Int) -> Float {
    get { let p = start + r * rowBytes + c * type.bytes; return type == .float16 ? Float(p.load(as: Float16.self)) : p.load(as: Float.self) }
    nonmutating set { let p = start + r * rowBytes + c * type.bytes; if type == .float16 { p.storeBytes(of: Float16(newValue), as: Float16.self) } else { p.storeBytes(of: newValue, as: Float.self) } }
  }
}
open class MPSNNOptimizer: MPSKernel {
  open private(set) var learningRate: Float
  public let gradientRescale: Float, gradientClipMax: Float, gradientClipMin: Float, regularizationScale: Float, regularizationType: MPSNNRegularizationType
  open var applyGradientClipping: Bool
  init(_ d: any MTLDevice, _ o: MPSNNOptimizerDescriptor) { learningRate = o.learningRate; gradientRescale = o.gradientRescale; applyGradientClipping = o.applyGradientClipping; gradientClipMax = o.gradientClipMax; gradientClipMin = o.gradientClipMin; regularizationScale = o.regularizationScale; regularizationType = o.regularizationType; super.init(device: d) }
  open func setLearningRate(_ newLearningRate: Float) { learningRate = newLearningRate }
  /// The new value, from the gradient, the old value and what is remembered between steps
  typealias Rule = @Sendable (_ g: Float, _ v: Float, _ memory: inout (Float, Float, Float)) -> Float
  var rule: Rule { { _, v, _ in v } }
  /// One step for all numbers. `memory` holds up to three lists that are read and written.
  func step(_ b: any MTLCommandBuffer, _ gradient: Line, _ value: Line, _ memory: [Line?], _ to: Line) {
    let rule = rule, scale = gradientRescale, clip = applyGradientClipping, low = gradientClipMin, high = gradientClipMax, type = regularizationType, much = regularizationScale
    _simRun(b) { parallel(value.rows, value.columns * 8) { r in for c in 0..<value.columns {
      var g = gradient[r, c]; let v = value[r, c]; if clip { g = min(max(g, low), high) }; g *= scale
      if type == .L1 { g += v > 0 ? much : v < 0 ? -much : 0 } else if type == .L2 { g += much * v }
      var m: (Float, Float, Float) = (memory[0]?[r, c] ?? 0, memory[1]?[r, c] ?? 0, memory[2]?[r, c] ?? 0); to[r, c] = rule(g, v, &m); memory[0]?[r, c] = m.0; memory[1]?[r, c] = m.1; memory[2]?[r, c] = m.2
    } } }
  }
  /// Weights first, then biases, each with its own part of the memory
  func step(_ b: any MTLCommandBuffer, _ g: MPSCNNConvolutionGradientState, _ s: MPSCNNConvolutionWeightsAndBiasesState, _ memory: [[MPSVector]?], _ to: MPSCNNConvolutionWeightsAndBiasesState) {
    let n = Weights.count(g.layer), out = g.layer.outputFeatureChannels; func part(_ i: Int) -> [Line?] { memory.map { m in m.flatMap { $0.indices.contains(i) ? Line($0[i]) : nil } } }
    step(b, Line(g.gradientForWeights, n), Line(s.weights, s.weightsOffset, n), part(0), Line(to.weights, to.weightsOffset, n))
    if let bias = s.biases, let toBias = to.biases { step(b, Line(g.gradientForBiases, out), Line(bias, s.biasesOffset, out), part(1), Line(toBias, to.biasesOffset, out)) }
  }
  /// Gamma first, then beta
  func step(_ b: any MTLCommandBuffer, _ g: MPSCNNBatchNormalizationState, _ s: MPSCNNBatchNormalizationState, _ memory: [[MPSVector]?], _ to: MPSCNNNormalizationGammaAndBetaState) {
    let n = g.batchNormalization.numberOfFeatureChannels; func part(_ i: Int) -> [Line?] { memory.map { m in m.flatMap { $0.indices.contains(i) ? Line($0[i]) : nil } } }
    step(b, Line(g.gradientForGamma()!, n), Line(s.gamma()!, n), part(0), Line(to.gamma, n)); step(b, Line(g.gradientForBeta()!, n), Line(s.beta()!, n), part(1), Line(to.beta, n))
  }
  /// Counts a step, for the ones that need it.
  func count() {}
}
public final class MPSNNOptimizerStochasticGradientDescent: MPSNNOptimizer {
  public let momentumScale: Float, useNesterovMomentum: Bool
  public var useNestrovMomentum: Bool { useNesterovMomentum }
  public init(device: any MTLDevice, momentumScale: Float, useNesterovMomentum: Bool, optimizerDescriptor: MPSNNOptimizerDescriptor) { self.momentumScale = momentumScale; self.useNesterovMomentum = useNesterovMomentum; super.init(device, optimizerDescriptor) }
  public convenience init(device: any MTLDevice, momentumScale: Float, useNestrovMomentum: Bool, optimizerDescriptor: MPSNNOptimizerDescriptor) { self.init(device: device, momentumScale: momentumScale, useNesterovMomentum: useNestrovMomentum, optimizerDescriptor: optimizerDescriptor) }
  public convenience init(device: any MTLDevice, learningRate: Float) { self.init(device: device, momentumScale: 0, useNesterovMomentum: false, optimizerDescriptor: MPSNNOptimizerDescriptor(learningRate: learningRate, gradientRescale: 1, applyGradientClipping: false, gradientClipMax: 1, gradientClipMin: -1, regularizationType: .None, regularizationScale: 0)) }
  override var rule: Rule { let rate = learningRate, keep = momentumScale, ahead = useNesterovMomentum; return { g, v, m in if ahead { m.0 = keep * m.0 + g; return v - rate * (keep * m.0 + g) }; m.0 = keep * m.0 + rate * g; return v - m.0 } }
  public func encode(commandBuffer b: any MTLCommandBuffer, inputGradientVector g: MPSVector, inputValuesVector v: MPSVector, inputMomentumVector m: MPSVector?, resultValuesVector r: MPSVector) { step(b, Line(g), Line(v), [m.map { Line($0) }, nil, nil], Line(r)) }
  public func encode(commandBuffer b: any MTLCommandBuffer, inputGradientMatrix g: MPSMatrix, inputValuesMatrix v: MPSMatrix, inputMomentumMatrix m: MPSMatrix?, resultValuesMatrix r: MPSMatrix) { step(b, Line(g), Line(v), [m.map { Line($0) }, nil, nil], Line(r)) }
  public func encode(commandBuffer b: any MTLCommandBuffer, convolutionGradientState g: MPSCNNConvolutionGradientState, convolutionSourceState s: MPSCNNConvolutionWeightsAndBiasesState, inputMomentumVectors m: [MPSVector]?, resultState r: MPSCNNConvolutionWeightsAndBiasesState) { step(b, g, s, [m, nil, nil], r) }
  public func encode(commandBuffer b: any MTLCommandBuffer, batchNormalizationState s: MPSCNNBatchNormalizationState, inputMomentumVectors m: [MPSVector]?, resultState r: MPSCNNNormalizationGammaAndBetaState) { step(b, s, s, [m, nil, nil], r) }
  public func encode(commandBuffer b: any MTLCommandBuffer, batchNormalizationGradientState g: MPSCNNBatchNormalizationState, batchNormalizationSourceState s: MPSCNNBatchNormalizationState, inputMomentumVectors m: [MPSVector]?, resultState r: MPSCNNNormalizationGammaAndBetaState) { step(b, g, s, [m, nil, nil], r) }
}
public final class MPSNNOptimizerRMSProp: MPSNNOptimizer {
  public let decay: Double, epsilon: Float
  public init(device: any MTLDevice, decay: Double, epsilon: Float, optimizerDescriptor: MPSNNOptimizerDescriptor) { self.decay = decay; self.epsilon = epsilon; super.init(device, optimizerDescriptor) }
  public convenience init(device: any MTLDevice, learningRate: Float) { self.init(device: device, decay: 0.9, epsilon: 1e-8, optimizerDescriptor: MPSNNOptimizerDescriptor(learningRate: learningRate, gradientRescale: 1, regularizationType: .None, regularizationScale: 0)) }
  override var rule: Rule { let rate = learningRate, keep = Float(decay), e = epsilon; return { g, v, m in m.0 = keep * m.0 + (1 - keep) * g * g; return v - rate * g / (m.0.squareRoot() + e) } }
  public func encode(commandBuffer b: any MTLCommandBuffer, inputGradientVector g: MPSVector, inputValuesVector v: MPSVector, inputSumOfSquaresVector m: MPSVector, resultValuesVector r: MPSVector) { step(b, Line(g), Line(v), [Line(m), nil, nil], Line(r)) }
  public func encode(commandBuffer b: any MTLCommandBuffer, inputGradientMatrix g: MPSMatrix, inputValuesMatrix v: MPSMatrix, inputSumOfSquaresMatrix m: MPSMatrix, resultValuesMatrix r: MPSMatrix) { step(b, Line(g), Line(v), [Line(m), nil, nil], Line(r)) }
  public func encode(commandBuffer b: any MTLCommandBuffer, convolutionGradientState g: MPSCNNConvolutionGradientState, convolutionSourceState s: MPSCNNConvolutionWeightsAndBiasesState, inputSumOfSquaresVectors m: [MPSVector]?, resultState r: MPSCNNConvolutionWeightsAndBiasesState) { step(b, g, s, [m, nil, nil], r) }
  public func encode(commandBuffer b: any MTLCommandBuffer, batchNormalizationState s: MPSCNNBatchNormalizationState, inputSumOfSquaresVectors m: [MPSVector]?, resultState r: MPSCNNNormalizationGammaAndBetaState) { step(b, s, s, [m, nil, nil], r) }
  public func encode(commandBuffer b: any MTLCommandBuffer, batchNormalizationGradientState g: MPSCNNBatchNormalizationState, batchNormalizationSourceState s: MPSCNNBatchNormalizationState, inputSumOfSquaresVectors m: [MPSVector]?, resultState r: MPSCNNNormalizationGammaAndBetaState) { step(b, g, s, [m, nil, nil], r) }
}
/// Every call counts as one step in time, unless the app sets `timeStep` itself.
public final class MPSNNOptimizerAdam: MPSNNOptimizer {
  public let beta1: Double, beta2: Double, epsilon: Float
  public var timeStep: Int
  public init(device: any MTLDevice, beta1: Double, beta2: Double, epsilon: Float, timeStep: Int, optimizerDescriptor: MPSNNOptimizerDescriptor) { self.beta1 = beta1; self.beta2 = beta2; self.epsilon = epsilon; self.timeStep = timeStep; super.init(device, optimizerDescriptor) }
  public convenience init(device: any MTLDevice, learningRate: Float) { self.init(device: device, beta1: 0.9, beta2: 0.999, epsilon: 1e-8, timeStep: 0, optimizerDescriptor: MPSNNOptimizerDescriptor(learningRate: learningRate, gradientRescale: 1, regularizationType: .None, regularizationScale: 0)) }
  override var rule: Rule {
    let t = Double(max(1, timeStep)), rate = Float(Double(learningRate) * (1 - pow(beta2, t)).squareRoot() / (1 - pow(beta1, t))), one = Float(beta1), two = Float(beta2), e = epsilon
    return { g, v, m in m.0 = one * m.0 + (1 - one) * g; m.1 = two * m.1 + (1 - two) * g * g; m.2 = max(m.2, m.1); return v - rate * m.0 / (m.2.squareRoot() + e) }
  }
  override func count() { timeStep += 1 }
  // Without a list for the largest velocity, the rule sees 0 there every time, so the present velocity counts.
  public func encode(commandBuffer b: any MTLCommandBuffer, inputGradientVector g: MPSVector, inputValuesVector v: MPSVector, inputMomentumVector m: MPSVector, inputVelocityVector n: MPSVector, resultValuesVector r: MPSVector) { encode(commandBuffer: b, inputGradientVector: g, inputValuesVector: v, inputMomentumVector: m, inputVelocityVector: n, maximumVelocityVector: nil, resultValuesVector: r) }
  public func encode(commandBuffer b: any MTLCommandBuffer, inputGradientVector g: MPSVector, inputValuesVector v: MPSVector, inputMomentumVector m: MPSVector, inputVelocityVector n: MPSVector, maximumVelocityVector x: MPSVector?, resultValuesVector r: MPSVector) { count(); step(b, Line(g), Line(v), [Line(m), Line(n), x.map { Line($0) }], Line(r)) }
  public func encode(commandBuffer b: any MTLCommandBuffer, inputGradientMatrix g: MPSMatrix, inputValuesMatrix v: MPSMatrix, inputMomentumMatrix m: MPSMatrix, inputVelocityMatrix n: MPSMatrix, resultValuesMatrix r: MPSMatrix) { encode(commandBuffer: b, inputGradientMatrix: g, inputValuesMatrix: v, inputMomentumMatrix: m, inputVelocityMatrix: n, maximumVelocityMatrix: nil, resultValuesMatrix: r) }
  public func encode(commandBuffer b: any MTLCommandBuffer, inputGradientMatrix g: MPSMatrix, inputValuesMatrix v: MPSMatrix, inputMomentumMatrix m: MPSMatrix, inputVelocityMatrix n: MPSMatrix, maximumVelocityMatrix x: MPSMatrix?, resultValuesMatrix r: MPSMatrix) { count(); step(b, Line(g), Line(v), [Line(m), Line(n), x.map { Line($0) }], Line(r)) }
  public func encode(commandBuffer b: any MTLCommandBuffer, convolutionGradientState g: MPSCNNConvolutionGradientState, convolutionSourceState s: MPSCNNConvolutionWeightsAndBiasesState, inputMomentumVectors m: [MPSVector]?, inputVelocityVectors n: [MPSVector]?, resultState r: MPSCNNConvolutionWeightsAndBiasesState) { count(); step(b, g, s, [m, n, nil], r) }
  public func encode(commandBuffer b: any MTLCommandBuffer, convolutionGradientState g: MPSCNNConvolutionGradientState, convolutionSourceState s: MPSCNNConvolutionWeightsAndBiasesState, inputMomentumVectors m: [MPSVector], inputVelocityVectors n: [MPSVector], maximumVelocityVectors x: [MPSVector]?, resultState r: MPSCNNConvolutionWeightsAndBiasesState) { count(); step(b, g, s, [m, n, x], r) }
  public func encode(commandBuffer b: any MTLCommandBuffer, batchNormalizationState s: MPSCNNBatchNormalizationState, inputMomentumVectors m: [MPSVector]?, inputVelocityVectors n: [MPSVector]?, resultState r: MPSCNNNormalizationGammaAndBetaState) { count(); step(b, s, s, [m, n, nil], r) }
  public func encode(commandBuffer b: any MTLCommandBuffer, batchNormalizationState s: MPSCNNBatchNormalizationState, inputMomentumVectors m: [MPSVector], inputVelocityVectors n: [MPSVector], maximumVelocityVectors x: [MPSVector]?, resultState r: MPSCNNNormalizationGammaAndBetaState) { count(); step(b, s, s, [m, n, x], r) }
  public func encode(commandBuffer b: any MTLCommandBuffer, batchNormalizationGradientState g: MPSCNNBatchNormalizationState, batchNormalizationSourceState s: MPSCNNBatchNormalizationState, inputMomentumVectors m: [MPSVector]?, inputVelocityVectors n: [MPSVector]?, resultState r: MPSCNNNormalizationGammaAndBetaState) { count(); step(b, g, s, [m, n, nil], r) }
  public func encode(commandBuffer b: any MTLCommandBuffer, batchNormalizationGradientState g: MPSCNNBatchNormalizationState, batchNormalizationSourceState s: MPSCNNBatchNormalizationState, inputMomentumVectors m: [MPSVector], inputVelocityVectors n: [MPSVector], maximumVelocityVectors x: [MPSVector]?, resultState r: MPSCNNNormalizationGammaAndBetaState) { count(); step(b, g, s, [m, n, x], r) }
}
