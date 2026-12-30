import Foundation
import MetalPerformanceShaders

// Expected numbers are worked out by hand, or come from Apple's simulator where a comment says so.
@main struct Main {
  static let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!
  static func run(_ body: (any MTLCommandBuffer) -> Void) { let b = queue.makeCommandBuffer()!; body(b); b.commit(); b.waitUntilCompleted() }
  static func matrix(_ rows: Int, _ columns: Int, _ v: [Float] = [], _ t: MPSDataType = .float32) -> MPSMatrix {
    let m = MPSMatrix(device: device, descriptor: .init(rows: rows, columns: columns, rowBytes: MPSMatrixDescriptor.rowBytes(forColumns: columns, dataType: t), dataType: t))
    for i in v.indices { (m.data.contents() + i / columns * m.rowBytes + i % columns * 4).storeBytes(of: v[i], as: Float.self) }; return m
  }
  static func vector(_ v: [Float]) -> MPSVector { let o = MPSVector(device: device, descriptor: .init(length: v.count, dataType: .float32)); for i in v.indices { o.data.contents().storeBytes(of: v[i], toByteOffset: i * 4, as: Float.self) }; return o }
  static func read(_ m: MPSMatrix) -> [Float] { (0..<m.rows * m.columns).map { (m.data.contents() + $0 / m.columns * m.rowBytes + $0 % m.columns * 4).load(as: Float.self) } }
  static func whole(_ m: MPSMatrix) -> [UInt32] { (0..<m.rows * m.columns).map { (m.data.contents() + $0 / m.columns * m.rowBytes + $0 % m.columns * 4).load(as: UInt32.self) } }
  static func near(_ a: [Float], _ b: [Float], _ by: Float = 1e-4) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) <= by } }
  static func texture(_ w: Int, _ h: Int, _ f: MTLPixelFormat = .r32Float, levels: Bool = false, _ value: (Int, Int) -> Float = { _, _ in 0 }) -> any MTLTexture {
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: f, width: w, height: h, mipmapped: levels); d.usage = [.shaderRead, .shaderWrite]; let t = device.makeTexture(descriptor: d)!
    if f == .r32Float { let v = (0..<w * h).map { value($0 % w, $0 / w) }; t.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: v, bytesPerRow: w * 4) }; return t
  }
  static func read(_ t: any MTLTexture, _ level: Int = 0) -> [Float] { let w = max(1, t.width >> level), h = max(1, t.height >> level); var v = [Float](repeating: 0, count: w * h); t.getBytes(&v, bytesPerRow: w * 4, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: level); return v }
  static func filter(_ k: MPSUnaryImageKernel, _ s: any MTLTexture, _ w: Int? = nil, _ h: Int? = nil) -> [Float] { let o = texture(w ?? s.width, h ?? s.height); run { k.encode(commandBuffer: $0, sourceTexture: s, destinationTexture: o) }; return read(o) }

  static func main() {
    // Equations
    let a = matrix(3, 3, [2, 1, 1, 4, 3, 3, 8, 7, 9]), lu = matrix(3, 3), pivots = matrix(1, 3, [], .uInt32), b = matrix(3, 2, [4, 1, 10, 2, 24, 3]), x = matrix(3, 2), info = device.makeBuffer(length: 4, options: [])!
    run { MPSMatrixDecompositionLU(device: device, rows: 3, columns: 3).encode(commandBuffer: $0, sourceMatrix: a, resultMatrix: lu, pivotIndices: pivots, info: info); MPSMatrixSolveLU(device: device, transpose: false, order: 3, numberOfRightHandSides: 2).encode(commandBuffer: $0, sourceMatrix: lu, rightHandSideMatrix: b, pivotIndices: pivots, solutionMatrix: x) }
    func times(_ m: [Float], _ v: [Float], turned: Bool = false) -> [Float] { (0..<6).map { i in (0..<3).reduce(0) { $0 + m[turned ? $1 * 3 + i / 2 : i / 2 * 3 + $1] * v[$1 * 2 + i % 2] } } }
    check(info.contents().load(as: Int32.self) == 0 && whole(pivots)[0] == 2 && read(lu)[0] == 8, "LU takes the largest first")
    check(near(times(read(a), read(x)), read(b)), "LU solves")
    run { MPSMatrixSolveLU(device: device, transpose: true, order: 3, numberOfRightHandSides: 2).encode(commandBuffer: $0, sourceMatrix: lu, rightHandSideMatrix: b, pivotIndices: pivots, solutionMatrix: x) }
    check(near(times(read(a), read(x), turned: true), read(b)), "LU solves for the turned matrix")
    run { MPSMatrixDecompositionLU(device: device, rows: 2, columns: 2).encode(commandBuffer: $0, sourceMatrix: matrix(2, 2, [1, 2, 2, 4]), resultMatrix: matrix(2, 2), pivotIndices: matrix(1, 2, [], .uInt32), info: info) }
    check(info.contents().load(as: Int32.self) == MPSMatrixDecompositionStatus.singular.rawValue, "LU says that a matrix is singular")
    let s = matrix(3, 3, [4, 12, -16, 12, 37, -43, -16, -43, 98])
    for lower in [true, false] {
      let l = matrix(3, 3); run { MPSMatrixDecompositionCholesky(device: device, lower: lower, order: 3).encode(commandBuffer: $0, sourceMatrix: s, resultMatrix: l, status: info); MPSMatrixSolveCholesky(device: device, upper: !lower, order: 3, numberOfRightHandSides: 2).encode(commandBuffer: $0, sourceMatrix: l, rightHandSideMatrix: b, solutionMatrix: x) }
      check(near(read(l), lower ? [2, 12, -16, 6, 1, -43, -8, 5, 3] : [2, 6, -8, 12, 1, 5, -16, -43, 3]), "Cholesky \(lower)"); check(near(times(read(s), read(x)), read(b), 2e-2), "Cholesky solves \(times(read(s), read(x)))")
    }
    run { MPSMatrixDecompositionCholesky(device: device, lower: true, order: 2).encode(commandBuffer: $0, sourceMatrix: matrix(2, 2, [1, 2, 2, 1]), resultMatrix: matrix(2, 2), status: info) }
    check(info.contents().load(as: Int32.self) == MPSMatrixDecompositionStatus.nonPositiveDefinite.rawValue, "Cholesky says no")
    let t = matrix(2, 2, [2, 3, 9, 4]), r = matrix(2, 2, [8, 2, 4, 8])
    for (right, upper, turn, unit) in (0..<16).map({ ($0 & 1 != 0, $0 & 2 != 0, $0 & 4 != 0, $0 & 8 != 0) }) {
      let o = matrix(2, 2); run { MPSMatrixSolveTriangular(device: device, right: right, upper: upper, transpose: turn, unit: unit, order: 2, numberOfRightHandSides: 2, alpha: 2).encode(commandBuffer: $0, sourceMatrix: t, rightHandSideMatrix: r, solutionMatrix: o) }
      var m: [Float] = [unit ? 1 : 2, upper ? 3 : 0, upper ? 0 : 9, unit ? 1 : 4]; if turn { m.swapAt(1, 2) }; let v = read(o), (p, q) = right ? (v, m) : (m, v)
      check(near([p[0] * q[0] + p[1] * q[2], p[0] * q[1] + p[1] * q[3], p[2] * q[0] + p[3] * q[2], p[2] * q[1] + p[3] * q[3]], [16, 4, 8, 16], 1e-3), "triangle: right \(right), upper \(upper), turned \(turn), unit \(unit)")
    }

    // Copies and layers
    let six = matrix(2, 3, [1, 2, 3, 4, 5, 6]), into = matrix(4, 4)
    run { MPSMatrixCopy(device: device, copyRows: 2, copyColumns: 3, sourcesAreTransposed: false, destinationsAreTransposed: true).encode(commandBuffer: $0, copyDescriptor: .init(sourceMatrix: six, destinationMatrix: into, offsets: .init(sourceRowOffset: 0, sourceColumnOffset: 0, destinationRowOffset: 1, destinationColumnOffset: 2))) }
    check(read(into) == [0, 0, 0, 0, 0, 0, 1, 4, 0, 0, 2, 5, 0, 0, 3, 6], "a turned copy")
    let picture = MPSImage(device: device, imageDescriptor: .init(channelFormat: .float32, width: 2, height: 1, featureChannels: 3)), back = matrix(1, 6)
    run { MPSMatrixCopyToImage(device: device, dataLayout: .HeightxWidthxFeatureChannels).encode(commandBuffer: $0, sourceMatrix: matrix(1, 6, [1, 2, 3, 4, 5, 6]), destinationImage: picture); MPSImageCopyToMatrix(device: device, dataLayout: .featureChannelsxHeightxWidth).encode(commandBuffer: $0, sourceImage: picture, destinationMatrix: back) }
    check(read(back) == [1, 4, 2, 5, 3, 6], "to a picture and back")
    let index = matrix(2, 2, [], .uInt32), best = matrix(2, 2), top = MPSMatrixFindTopK(device: device, numberOfTopKValues: 2); top.indexOffset = 10
    run { top.encode(commandBuffer: $0, inputMatrix: matrix(2, 4, [3, 9, 1, 7, 5, 5, 8, 0]), resultIndexMatrix: index, resultValueMatrix: best) }; check(read(best) == [9, 7, 8, 5] && whole(index) == [11, 13, 12, 10], "the largest two")
    let soft = matrix(2, 3), less = matrix(2, 3); run { MPSMatrixSoftMax(device: device).encode(commandBuffer: $0, inputMatrix: six, resultMatrix: soft); MPSMatrixLogSoftMax(device: device).encode(commandBuffer: $0, inputMatrix: six, resultMatrix: less) }
    check(near(read(soft), [0.0900306, 0.2447285, 0.6652409, 0.0900306, 0.2447285, 0.6652409]) && near(read(less), read(soft).map { log($0) }), "soft maximum")
    let full = MPSMatrixFullyConnected(device: device), y = matrix(2, 2); full.alpha = 0.5; full.setNeuronType(.reLU, parameterA: 0, parameterB: 0, parameterC: 0)
    run { full.encode(commandBuffer: $0, inputMatrix: six, weightMatrix: matrix(3, 2, [1, 0, 0, 1, 1, -2]), biasVector: vector([1, 2]), resultMatrix: y) }; check(near(read(y), [3, 0, 6, 0]), "fully connected \(read(y))")
    let norm = MPSMatrixBatchNormalization(device: device), mean = vector([0, 0, 0]), wide = vector([0, 0, 0]), n = matrix(2, 3); norm.computeStatistics = true
    run { norm.encode(commandBuffer: $0, inputMatrix: six, meanVector: mean, varianceVector: wide, gammaVector: nil, betaVector: nil, resultMatrix: n) }; check(near(read(n), [-1, -1, -1, 1, 1, 1]), "batch normalization \(read(n))")
    let sum = matrix(2, 3); run { MPSMatrixSum(device: device, count: 2, rows: 2, columns: 3, transpose: false).encode(to: $0, sourceMatrices: [six, six], resultMatrix: sum, scale: vector([1, 2]), offsetVector: nil, biasVector: vector([1, 0, 0]), start: 0) }; check(read(sum) == [4, 6, 9, 13, 15, 18], "sum")

    // Random numbers. The known answer is from the authors' own test file (philox4x32-10, all zero).
    let zero = MPSMatrixRandomPhilox(device: device, destinationDataType: .uInt32, seed: 0), four = matrix(1, 4, [], .uInt32); run { zero.encode(commandBuffer: $0, destinationMatrix: four) }
    check(whole(four) == [0x6627_e8d5, 0xe169_c58d, 0xbc57_ac4c, 0x9b00_dbd8], "Philox's known answer")
    // From Apple's simulator, iOS 18.0
    let next = matrix(1, 8, [], .uInt32), bells = matrix(1, 4); run { MPSMatrixRandomPhilox(device: device, destinationDataType: .uInt32, seed: 5).encode(commandBuffer: $0, destinationMatrix: next); MPSMatrixRandomPhilox(device: device, destinationDataType: .float32, seed: 5, distributionDescriptor: .normalDistributionDescriptor(withMean: 0, standardDeviation: 1)).encode(commandBuffer: $0, destinationMatrix: bells) }
    check(near([Float(whole(next)[4]) / 4294967296, Float(whole(next)[7]) / 4294967296], [0.278512, 0.0715512], 1e-5) && near(read(bells), [0.7256789, -1.4779773, 2.1378798, 1.8213998], 1e-5), "Philox goes on as Apple's, \(read(bells))")
    let many = matrix(100, 100); run { MPSMatrixRandomMTGP32(device: device, destinationDataType: .float32, seed: 5, distributionDescriptor: .normalDistributionDescriptor(withMean: 3, standardDeviation: 2)).encode(commandBuffer: $0, destinationMatrix: many) }
    let v = read(many), m = v.reduce(0, +) / 1e4, d = (v.reduce(0) { $0 + ($1 - m) * ($1 - m) } / 1e4).squareRoot(); check(abs(m - 3) < 0.08 && abs(d - 2) < 0.06, "normal numbers: \(m), \(d)")
    run { MPSMatrixRandomPhilox(device: device, destinationDataType: .float32, seed: 1, distributionDescriptor: .uniformDistributionDescriptor(withMinimum: -1, maximum: 1)).encode(commandBuffer: $0, destinationMatrix: many) }
    check(read(many).allSatisfy { $0 >= -1 && $0 < 1 } && abs(read(many).reduce(0, +)) < 200, "even numbers")

    // Sending off work in parts
    let parts = MPSCommandBuffer(from: queue), half = matrix(2, 3), scale = MPSMatrixNeuron(device: device); scale.alpha = 0.5
    scale.encode(commandBuffer: parts, inputMatrix: six, biasVector: nil, resultMatrix: half); check(read(half)[0] == 0, "nothing runs before it's sent off"); let first = parts.rootCommandBuffer; parts.commitAndContinue(); first.waitUntilCompleted()
    check(read(half) == [0.5, 1, 1.5, 2, 2.5, 3], "the first part ran"); scale.encode(commandBuffer: parts, inputMatrix: half, biasVector: nil, resultMatrix: half); parts.commit(); parts.waitUntilCompleted(); check(read(half)[5] == 1.5, "and the second")

    // Pictures
    let square = texture(24, 24) { (6..<18).contains($0) && (6..<18).contains($1) ? 1 : 0 }, edges = filter(MPSImageCanny(device: device), square), lit = edges.filter { $0 == 1 }.count
    check(lit >= 36 && lit <= 52 && edges.allSatisfy { $0 == 0 || $0 == 1 } && edges[12 * 24 + 12] == 0 && edges[0] == 0, "an outline one pixel wide: \(lit)")
    let far = filter(MPSImageEuclideanDistanceTransform(device: device), texture(9, 7) { ($0, $1) == (2, 3) || ($0, $1) == (8, 0) ? 1 : 0 })
    check(near(far, (0..<63).map { let x = Float($0 % 9), y = Float($0 / 9); return min(hypot(x - 2, y - 3), hypot(x - 8, y)) }), "distances")
    let ramp = texture(4, 3) { Float($0 + 4 * $1) }
    func reduce(_ k: MPSImageReduceUnary, _ w: Int, _ h: Int) -> [Float] { filter(k, ramp, w, h) }
    check(reduce(MPSImageReduceRowSum(device: device), 1, 3) == [6, 22, 38] && reduce(MPSImageReduceRowMean(device: device), 1, 3) == [1.5, 5.5, 9.5] && reduce(MPSImageReduceRowMax(device: device), 1, 3) == [3, 7, 11] && reduce(MPSImageReduceRowMin(device: device), 1, 3) == [0, 4, 8], "rows")
    check(reduce(MPSImageReduceColumnSum(device: device), 4, 1) == [12, 15, 18, 21] && reduce(MPSImageReduceColumnMean(device: device), 4, 1) == [4, 5, 6, 7] && reduce(MPSImageReduceColumnMax(device: device), 4, 1) == [8, 9, 10, 11] && reduce(MPSImageReduceColumnMin(device: device), 4, 1) == [0, 1, 2, 3], "columns")
    let guide = texture(16, 16) { x, _ in x < 8 ? 0 : 1 }, rough = texture(16, 16) { x, y in (x < 8 ? 0.2 : 0.8) + ((x + y) % 2 == 0 ? 0.05 : -0.05) }, lines = texture(16, 16, .rgba32Float), clean = texture(16, 16), guided = MPSImageGuidedFilter(device: device, kernelDiameter: 5); guided.epsilon = 1e-4
    run { guided.encodeRegression(to: $0, sourceTexture: rough, guidanceTexture: guide, weightsTexture: nil, destinationCoefficientsTexture: lines); guided.encodeReconstruction(to: $0, guidanceTexture: guide, coefficientsTexture: lines, destinationTexture: clean) }
    let c = read(clean); check(c.enumerated().allSatisfy { abs($1 - ($0 % 16 < 8 ? 0.2 : 0.8)) < 0.035 }, "a guided filter smooths and keeps the edge")
    let levels = texture(16, 16, levels: true) { x, y in Float((x * 5 + y * 3) % 7) }, details = texture(16, 16, levels: true), again = texture(16, 16, levels: true)
    run { b in var l = levels; _ = MPSImageGaussianPyramid(device: device).encode(commandBuffer: b, inPlaceTexture: &l, fallbackCopyAllocator: nil); MPSImageLaplacianPyramidSubtract(device: device).encode(commandBuffer: b, sourceTexture: levels, destinationTexture: details); MPSImageLaplacianPyramidAdd(device: device).encode(commandBuffer: b, sourceTexture: details, destinationTexture: again) }
    check(near(read(again), read(levels)) && near(read(again, 2), read(levels, 2)) && !near(read(details), read(levels)), "a pyramid of details and back")
    var about = MPSImageHistogramInfo(numberOfHistogramEntries: 256, histogramForAlpha: false, minPixelValue: .zero, maxPixelValue: .init(repeating: 1)); let from = texture(16, 16) { x, y in Float(y * 16 + x) / 255 }, want = texture(16, 16) { x, y in Float(y * 16 + x) / 510 }
    let h1 = device.makeBuffer(length: 1024, options: [])!, h2 = device.makeBuffer(length: 1024, options: [])!, count = MPSImageHistogram(device: device, histogramInfo: &about), fit = MPSImageHistogramSpecification(device: device, histogramInfo: &about), fitted = texture(16, 16)
    run { count.encode(to: $0, sourceTexture: from, histogram: h1, histogramOffset: 0); count.encode(to: $0, sourceTexture: want, histogram: h2, histogramOffset: 0); fit.encodeTransform(to: $0, sourceTexture: from, sourceHistogram: h1, sourceHistogramOffset: 0, desiredHistogram: h2, desiredHistogramOffset: 0); fit.encode(commandBuffer: $0, sourceTexture: from, destinationTexture: fitted) }
    check(near(read(fitted), read(want), 0.006), "one picture gets the other's histogram")
    var range = MPSImageKeypointRangeInfo(maximumKeypoints: 4, minimumThresholdValue: 9.5), region = MTLRegionMake2D(0, 0, 4, 3); let found = device.makeBuffer(length: 4, options: [])!, points = device.makeBuffer(length: 64, options: [])!
    run { MPSImageFindKeypoints(device: device, info: &range).encode(to: $0, sourceTexture: ramp, regions: &region, numberOfRegions: 1, keypointCount: found, keypointCountBufferOffset: 0, keypointDataBuffer: points, keypointDataBufferOffset: 0) }
    let p = points.contents().load(as: MPSImageKeypointData.self); check(found.contents().load(as: UInt32.self) == 2 && p.keypointCoordinate == .init(2, 2) && p.keypointColorValue == 10, "points")

    // Around one bright pixel, from Apple's simulator, iOS 18.0
    let dot = texture(129, 129) { $0 == 64 && $1 == 64 ? 10000 : 0 }
    func blur(_ sigma: Float) -> [Float] { Array(filter(MPSImageGaussianBlur(device: device, sigma: sigma), dot)[64 * 129 + 64..<64 * 129 + 67]) }
    check(near(blur(1), [1466.824, 926.0598, 232.3391], 2) && near(blur(2), [390.0684, 345.1429, 239.1083], 1), "narrow blurs \(blur(1)) \(blur(2))")
    check(near(blur(10), [15.80524, 15.73459, 15.51402], 0.2) && near(blur(20), [3.948756, 3.944106, 3.929735], 0.08), "wide blurs \(blur(10)) \(blur(20))")
    finish("MatrixTools")
  }
}
