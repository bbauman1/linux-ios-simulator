import Foundation
import Metal
import MetalPerformanceShaders

private final class Groups: NSObject, MPSCNNGroupNormalizationDataSource {
  let numberOfFeatureChannels = 4; var numberOfGroups = 2; let g = UnsafeMutablePointer<Float>.allocate(capacity: 4), b = UnsafeMutablePointer<Float>.allocate(capacity: 4)
  override init() { g.initialize(repeating: 2, count: 4); b.initialize(repeating: 1, count: 4) }
  func gamma() -> UnsafeMutablePointer<Float>? { g }
  func beta() -> UnsafeMutablePointer<Float>? { b }
  func label() -> String? { nil }
}
private final class Name: NSObject, MPSHandle { func label() -> String? { nil } }

@main struct MetalArraysTests {
  static func main() {
    let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!
    func run<T>(_ body: (any MTLCommandBuffer) -> T) -> T { let b = queue.makeCommandBuffer()!, r = body(b); b.commit(); b.waitUntilCompleted(); return r }
    func near(_ a: [Float], _ b: [Float], _ by: Float = 1e-4) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) <= by * max(1, abs($1)) } }
    func image(_ w: Int, _ h: Int, _ c: Int, _ v: [Float]) -> MPSImage { let i = MPSImage(device: device, imageDescriptor: MPSImageDescriptor(channelFormat: .float32, width: w, height: h, featureChannels: c)); v.withUnsafeBytes { i.writeBytes($0.baseAddress!, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0) }; return i }
    func read(_ i: MPSImage, _ k: Int = 0) -> [Float] { var v = [Float](repeating: 0, count: i.width * i.height * i.featureChannels); v.withUnsafeMutableBytes { i.readBytes($0.baseAddress!, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: k) }; return v }

    // Folding: 3 wide, 2 high, 2 channels
    let v: [Float] = [1, -1, 2, 5, 3, 0, 4, 4, 0, 2, 8, 6], s = image(3, 2, 2, v)
    func one(_ k: MPSCNNKernel) -> MPSImage { run { k.encode(commandBuffer: $0, sourceImage: s) } }
    let rows = one(MPSNNReduceRowSum(device: device)); check(rows.width == 1 && rows.height == 2 && rows.featureChannels == 2 && read(rows) == [6, 4, 12, 12], "sum of each row")
    check(read(one(MPSNNReduceRowMean(device: device))) == [2, 4 / 3, 4, 4] && read(one(MPSNNReduceRowMin(device: device))) == [1, -1, 0, 2] && read(one(MPSNNReduceRowMax(device: device))) == [3, 5, 8, 6], "mean, least and most of each row")
    let columns = one(MPSNNReduceColumnMax(device: device)); check(columns.width == 3 && columns.height == 1 && read(columns) == [4, 4, 2, 5, 8, 6], "most of each column"); check(read(one(MPSNNReduceColumnSum(device: device))) == [5, 3, 2, 7, 11, 6] && read(one(MPSNNReduceColumnMean(device: device))) == [2.5, 1.5, 1, 3.5, 5.5, 3] && read(one(MPSNNReduceColumnMin(device: device))) == [1, -1, 0, 2, 3, 0], "sum, mean and least of each column")
    let sum = MPSNNReduceFeatureChannelsSum(device: device); sum.weight = 2; check(read(one(sum)) == [0, 14, 6, 16, 4, 28] && one(sum).featureChannels == 1, "sum of the channels, with a weight")
    check(read(one(MPSNNReduceFeatureChannelsArgumentMax(device: device))) == [0, 1, 0, 0, 1, 0] && read(one(MPSNNReduceFeatureChannelsArgumentMin(device: device))) == [1, 0, 1, 0, 0, 1], "which channel is most and least")
    let part = MPSNNReduceRowSum(device: device); part.clipRectSource = MTLRegion(origin: MTLOrigin(x: 1, y: 1, z: 0), size: MTLSize(width: 2, height: 1, depth: 1)); check(read(one(part)) == [8, 8, 0, 0], "only a part of the source")

    // Moving numbers
    let pad = MPSNNPad(device: device, paddingSizeBefore: .init(x: 1, y: 0, channel: 0), paddingSizeAfter: .init(x: 0, y: 1, channel: 1)); pad.edgeMode = .constant; pad.fillValue = 9
    let padded = one(pad); check(padded.width == 4 && padded.height == 3 && padded.featureChannels == 3 && Array(read(padded)[0..<9]) == [9, 9, 9, 1, -1, 9, 2, 5, 9] && read(padded)[24...].allSatisfy { $0 == 9 }, "padding with a number")
    let mirror = MPSNNPad(device: device, paddingSizeBefore: .init(x: 1, y: 0, channel: 0), paddingSizeAfter: .init()); mirror.edgeMode = .clamp; check(Array(read(one(mirror))[0..<6]) == [1, -1, 1, -1, 2, 5], "padding with the edge")
    let shaped = run { MPSNNReshape(device: device).encode(commandBuffer: $0, sourceImage: s, reshapedWidth: 1, reshapedHeight: 3, reshapedFeatureChannels: 4) }; check(shaped.width == 1 && shaped.height == 3 && shaped.featureChannels == 4 && read(shaped) == v, "another shape keeps the order")
    let slice = MPSNNSlice(device: device); slice.sourceFeatureChannelOffset = 1; slice.offset = MPSOffset(x: 1, y: 0, z: 0); let cut = image(2, 2, 1, [0, 0, 0, 0]); run { slice.encode(commandBuffer: $0, sourceImage: s, destinationImage: cut) }; check(read(cut) == [5, 0, 2, 6], "a slice")
    let wide = image(3, 1, 1, [0, 1, 2]); check(near(read(run { MPSNNResizeBilinear(device: device, resizeWidth: 5, resizeHeight: 1, alignCorners: true).encode(commandBuffer: $0, sourceImage: wide) }), [0, 0.5, 1, 1.5, 2]), "resized, corners aligned")
    check(near(read(run { MPSNNResizeBilinear(device: device, resizeWidth: 6, resizeHeight: 1, alignCorners: false).encode(commandBuffer: $0, sourceImage: wide) }), [0, 0.5, 1, 1.5, 2, 1]), "resized, with nothing beyond the edge")
    let regions = [MPSRegion(origin: MPSOrigin(x: 0, y: 0, z: 0), size: MPSSize(width: 1, height: 1, depth: 1)), MPSRegion(origin: MPSOrigin(x: 0.5, y: 0, z: 0), size: MPSSize(width: 0.5, height: 0, depth: 1))]
    let crops = run { MPSNNCropAndResizeBilinear(device: device, resizeWidth: 3, resizeHeight: 1, numberOfRegions: 2, regions: regions).encode(commandBuffer: $0, sourceImage: wide) }; check(crops.numberOfImages == 2 && near(read(crops), [0, 1, 2]) && near(read(crops, 1), [1, 1.5, 2]), "two regions, resized")
    let compare = MPSNNCompare(device: device); func against(_ t: MPSNNComparisonType) -> [Float] { compare.comparisonType = t; return read(run { compare.encode(commandBuffer: $0, primaryImage: wide, secondaryImage: image(3, 1, 1, [1, 1, 1])) }) }
    check(against(.equal) == [0, 1, 0] && against(.less) == [1, 0, 0] && against(.greaterOrEqual) == [0, 1, 1] && against(.notEqual) == [1, 0, 1], "comparisons")
    let gram = one(MPSNNGramMatrixCalculation(device: device, alpha: 0.5)); check(near(read(gram), [47, 36.5, 36.5, 41]), "gram matrix \(read(gram))")
    let four = image(2, 1, 4, [1, 3, 10, 20, 5, 7, 30, 40]), grouped = read(run { MPSCNNGroupNormalization(device: device, dataSource: Groups()).encode(commandBuffer: $0, sourceImage: four) }), a = Float(5).squareRoot(), b = Float(125).squareRoot()
    check(near(grouped, [1 - 6 / a, 1 - 2 / a, 1 - 30 / b, 1 - 10 / b, 1 + 2 / a, 1 + 6 / a, 1 + 10 / b, 1 + 30 / b]), "group normalization \(grouped)")
    let square = image(4, 3, 1, [0, 1, 4, 9, 10, 11, 14, 19, 20, 21, 24, 29]), sample = MPSNNGridSample(device: device); func sampled(_ whole: Bool, _ v: Float) -> [Float] { sample.useGridValueAsInputCoordinate = whole; return read(run { sample.encode(commandBuffer: $0, primaryImage: square, secondaryImage: image(4, 3, 2, .init(repeating: v, count: 24))) }) }
    check(near(Array(sampled(false, 0.5)[0..<4]), [5.5, 7.5, 11.5, 7]) && near(sampled(true, 0.5), .init(repeating: 24, count: 12)), "reading where a grid says")
    let ones = image(100, 100, 1, .init(repeating: 1, count: 10000)), dropped = read(run { MPSCNNDropout(device: device, keepProbability: 0.8, seed: 7, maskStrideInPixels: MTLSize(width: 1, height: 1, depth: 1)).encode(commandBuffer: $0, sourceImage: ones) }), kept = dropped.filter { $0 != 0 }
    check(kept.allSatisfy { abs($0 - 1.25) < 1e-5 } && (7800...8200).contains(kept.count), "leaving out by chance: \(kept.count)")

    // As a network
    let input = MPSNNImageNode(handle: Name()), mean = MPSNNReductionSpatialMeanNode(source: MPSCNNDropoutNode(source: input).resultImage), graph = MPSNNGraph(device: device, resultImage: MPSNNReshapeNode(source: mean.resultImage, resultWidth: 2, resultHeight: 1, resultFeatureChannels: 1).resultImage)!; graph.format = .float32
    check(near(read(run { graph.encode(to: $0, sourceImages: [s])! }), [3, 8 / 3]), "mean of each channel, in a network")
    let same = MPSNNComparisonNode(leftSource: input, rightSource: MPSCNNNeuronPowerNode(source: input, a: 1, b: 0, c: 2).resultImage); same.comparisonType = .equal; let g2 = MPSNNGraph(device: device, resultImage: same.resultImage)!; g2.format = .float32
    check(read(run { g2.encode(to: $0, sourceImages: [image(3, 1, 1, [0, 1, 2])])! }) == [1, 1, 0], "comparing in a network")

    // Arrays
    func array(_ shape: [Int], _ v: [Float], _ t: MPSDataType = .float32) -> MPSNDArray {
      let a = MPSNDArray(device: device, descriptor: MPSNDArrayDescriptor(dataType: t, shape: shape.map { NSNumber(value: $0) }))
      switch t { case .float32: var v = v; a.writeBytes(&v, strideBytes: nil); case .int32: var i = v.map { Int32($0) }; a.writeBytes(&i, strideBytes: nil); default: fatalError() }
      return a
    }
    func shape(_ a: MPSNDArray) -> [Int] { a.descriptor().getShape().map(\.intValue) }
    func read(_ a: MPSNDArray) -> [Float] { var v = [Float](repeating: 0, count: shape(a).reduce(1, *)); a.readBytes(&v, strideBytes: nil); return v }
    let count = array([2, 3], [1, 2, 3, 4, 5, 6]); check(count.length(ofDimension: 0) == 3 && count.length(ofDimension: 1) == 2 && count.length(ofDimension: 5) == 1 && shape(count) == [2, 3] && read(count) == [1, 2, 3, 4, 5, 6], "a shape, and numbers in and out")
    check(read(MPSNDArray(device: device, scalar: 2.5)) == [2.5], "a single number")
    let d = count.descriptor(); d.transposeDimension(0, withDimension: 1); let turned = count.arrayView(with: d)!; check(shape(turned) == [3, 2] && read(turned) == [1, 4, 2, 5, 3, 6] && turned.parent === count && turned.length(ofDimension: 0) == 3, "turned without a copy")
    let e = count.descriptor(); e.sliceDimension(0, withSubrange: MPSDimensionSlice(start: 1, length: 2)); let sliced = count.arrayView(with: e)!; check(read(sliced) == [2, 3, 5, 6], "cut without a copy"); e.sliceDimension(0, withSubrange: MPSDimensionSlice(start: 0, length: 1)); check(read(count.arrayView(with: e)!) == [1, 4], "a second cut replaces the first"); e.sliceDimension(0, withSubrange: MPSDimensionSlice(start: 1, length: 2))
    e.transposeDimension(0, withDimension: 1); check(read(count.arrayView(with: e)!) == [2, 5, 3, 6] && e.dimensionOrder()[0] == 1, "cut and turned")
    let r = MPSNDArrayDescriptor(dataType: .float32, shape: [3, 2]); check(count.arrayView(with: r) == nil, "rows with gaps can't take another shape"); check(read(run { count.arrayView(with: $0, descriptor: r, aliasing: [])! }) == [1, 2, 3, 4, 5, 6], "but a copy can")
    let line = array([6], .init(repeating: 0, count: 6)); run { check(MPSNDArrayIdentity(device: device).reshape(with: $0, sourceArray: turned, shape: [6], destinationArray: nil) == nil && MPSNDArrayIdentity(device: device).reshape(with: $0, sourceArray: turned, shape: [6], destinationArray: line) === line, "reshaping needs a place for a copy") }; check(read(line) == [1, 4, 2, 5, 3, 6], "another shape for a turned one")
    let half = device.makeBuffer(length: 12)!; run { count.exportData(with: $0, to: half, destinationDataType: .float16, offset: 0, rowStrides: nil) }; let back = array([2, 3], .init(repeating: 0, count: 6)); run { back.importData(with: $0, from: half, sourceDataType: .float16, offset: 0, rowStrides: nil) }
    check(half.contents().load(as: UInt16.self) == 0x3c00 && read(back) == [1, 2, 3, 4, 5, 6], "out and in as half numbers")
    let steps = MPSNDArrayStridedSlice(device: device); steps.strides.dimensions.0 = 2; check(read(run { steps.encode(to: $0, sourceArray: count) }) == [1, 3, 4, 6], "every second number")
    let gather = MPSNDArrayGather(device: device); gather.axis = 0; let picks = array([2], [2, 0], .int32); check(read(run { gather.encode(to: $0, primarySourceArray: count, secondarySourceArray: picks) }) == [3, 1, 6, 4], "picking columns")
    gather.axis = 1; let picked = run { gather.encode(to: $0, primarySourceArray: count, secondarySourceArray: array([3], [1, 0, 1], .int32)) }; check(shape(picked) == [3, 3] && read(picked) == [4, 5, 6, 1, 2, 3, 4, 5, 6], "picking rows")
    let m = MPSNDArrayMatrixMultiplication(device: device, sourceCount: 2), product = run { m.encode(to: $0, sourceArrays: [count, turned]) }; check(shape(product) == [2, 2] && read(product) == [14, 32, 32, 77], "a matrix times itself turned")
    let batch = array([2, 1, 2], [1, 0, 0, 1]), many = run { m.encode(to: $0, sourceArrays: [batch, array([2, 1], [3, 4])]) }; check(shape(many) == [2, 1, 1] && read(many) == [3, 4], "several matrices, one repeated")
    let plus = MPSNDArrayMatrixMultiplication(device: device, sourceCount: 3); plus.alpha = 2; plus.beta = 10; check(read(run { plus.encode(to: $0, sourceArrays: [count, turned, array([2, 2], [1, 2, 3, 4])]) }) == [38, 84, 94, 194], "and a third one added")
    let shared = device.makeBuffer(length: 64)!; for i in 0..<16 { shared.contents().storeBytes(of: Float(i), toByteOffset: i * 4, as: Float.self) }
    let over = MPSNDArray(buffer: shared, offset: 16, descriptor: MPSNDArrayDescriptor(dataType: .float32, shape: [2, 4])); check(over.userBuffer() === shared && read(over) == [4, 5, 6, 7, 8, 9, 10, 11], "over somebody's buffer")
    let big = (0..<2).map { k in array([256, 256], (0..<65536).map { Float(($0 * (k + 3)) % 17) }) }, began = Date(); _ = run { m.encode(to: $0, sourceArrays: big) }; print("256 x 256 times 256 x 256: \(Int(Date().timeIntervalSince(began) * 1000)) ms")
    finish("Metal arrays")
  }
}
