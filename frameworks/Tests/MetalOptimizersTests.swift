import Foundation
import Metal
import MetalPerformanceShaders

// How weights follow their gradients, one small list of numbers at a time

nonisolated(unsafe) private let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!
private func vector(_ v: [Float]) -> MPSVector { MPSVector(buffer: device.makeBuffer(bytes: v, length: v.count * 4, options: [])!, descriptor: MPSVectorDescriptor(length: v.count, dataType: .float32)) }
private func matrix(_ v: [Float], _ columns: Int) -> MPSMatrix { MPSMatrix(buffer: device.makeBuffer(bytes: v, length: v.count * 4, options: [])!, descriptor: MPSMatrixDescriptor(rows: v.count / columns, columns: columns, rowBytes: columns * 4, dataType: .float32)) }
private func list(_ b: any MTLBuffer, _ n: Int = 3) -> [Float] { Array(UnsafeBufferPointer(start: b.contents().assumingMemoryBound(to: Float.self), count: n)) }
private func near(_ a: [Float], _ b: [Float]) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) < 2e-5 } }
private func run(_ f: (any MTLCommandBuffer) -> Void) { let b = queue.makeCommandBuffer()!; f(b); b.commit(); b.waitUntilCompleted() }

@main struct Tests {
  static func main() {
    let g: [Float] = [1, -2, 0.5], v: [Float] = [1, 2, -3]
    func plain(_ type: MPSNNRegularizationType = .None, _ scale: Float = 0, rescale: Float = 1) -> MPSNNOptimizerDescriptor { MPSNNOptimizerDescriptor(learningRate: 0.1, gradientRescale: rescale, regularizationType: type, regularizationScale: scale) }
    func descend(_ o: MPSNNOptimizerStochasticGradientDescent, momentum: MPSVector? = nil, steps: Int = 1) -> [Float] {
      let values = vector(v), slope = vector(g); for _ in 0..<steps { run { o.encode(commandBuffer: $0, inputGradientVector: slope, inputValuesVector: values, inputMomentumVector: momentum, resultValuesVector: values) } }; return list(values.data)
    }
    check(near(descend(.init(device: device, learningRate: 0.1)), [0.9, 2.2, -3.05]), "a plain step")
    check(near(descend(.init(device: device, momentumScale: 0, useNesterovMomentum: false, optimizerDescriptor: plain(rescale: 2))), [0.8, 2.4, -3.1]), "a scaled gradient")
    let clipped = MPSNNOptimizerDescriptor(learningRate: 0.1, gradientRescale: 1, applyGradientClipping: true, gradientClipMax: 0.75, gradientClipMin: -1, regularizationType: .None, regularizationScale: 0)
    check(near(descend(.init(device: device, momentumScale: 0, useNesterovMomentum: false, optimizerDescriptor: clipped)), [0.925, 2.1, -3.05]), "a gradient with limits")
    check(near(descend(.init(device: device, momentumScale: 0, useNesterovMomentum: false, optimizerDescriptor: plain(.L2, 0.5))), [0.85, 2.1, -2.9]), "L2")
    check(near(descend(.init(device: device, momentumScale: 0, useNesterovMomentum: false, optimizerDescriptor: plain(.L1, 0.5))), [0.85, 2.15, -3]), "L1")
    let m = vector([0, 0, 0]); check(near(descend(.init(device: device, momentumScale: 0.5, useNesterovMomentum: false, optimizerDescriptor: plain()), momentum: m, steps: 2), [0.75, 2.5, -3.125]) && near(list(m.data), [0.15, -0.3, 0.075]), "momentum")

    let a = matrix(v, 3), slope = matrix(g, 3), squares = matrix([0, 0, 0], 3); let root = MPSNNOptimizerRMSProp(device: device, decay: 0.75, epsilon: 0, optimizerDescriptor: plain())
    run { root.encode(commandBuffer: $0, inputGradientMatrix: slope, inputValuesMatrix: a, inputSumOfSquaresMatrix: squares, resultValuesMatrix: a) }
    check(near(list(a.data), [0.8, 2.2, -3.2]) && near(list(squares.data), [0.25, 1, 0.0625]), "RMSProp")

    // The first step of Adam is as long as the learning rate, whatever the gradient
    let adam = MPSNNOptimizerAdam(device: device, learningRate: 0.1), x = vector(v), d = vector(g), first = vector([0, 0, 0]), second = vector([0, 0, 0])
    func go() { run { adam.encode(commandBuffer: $0, inputGradientVector: d, inputValuesVector: x, inputMomentumVector: first, inputVelocityVector: second, resultValuesVector: x) } }
    go(); check(near(list(x.data), [0.9, 2.1, -3.1]) && adam.timeStep == 1, "Adam's first step"); go(); check(near(list(x.data), [0.8, 2.2, -3.2]) && adam.timeStep == 2, "and the next"); adam.setLearningRate(0.2); go(); check(near(list(x.data), [0.6, 2.4, -3.4]), "a new learning rate")
    // The largest velocity so far stays
    let most = vector([100, 100, 100]), y = vector(v); run { MPSNNOptimizerAdam(device: device, learningRate: 0.1).encode(commandBuffer: $0, inputGradientVector: d, inputValuesVector: y, inputMomentumVector: vector([0, 0, 0]), inputVelocityVector: vector([0, 0, 0]), maximumVelocityVector: most, resultValuesVector: y) }
    check(abs(list(y.data)[0] - 1) < 0.001 && list(most.data) == [100, 100, 100], "Adam with the largest velocity")
    finish("optimizers")
  }
}
