import CoreVideo
import Foundation
import IOSurface
import MetalPerformanceShadersGraph

// Rules at the edges: odd sizes, empty parts, several pictures at once, and what has to wait
private final class Weights: NSObject, MPSCNNConvolutionDataSource {
  let d: MPSCNNConvolutionDescriptor, w: UnsafeMutablePointer<Float>
  init(_ d: MPSCNNConvolutionDescriptor) { self.d = d; let n = d.kernelWidth * d.kernelHeight * d.inputFeatureChannels * d.outputFeatureChannels; w = .allocate(capacity: n); w.initialize(repeating: 1, count: n) }
  func dataType() -> MPSDataType { .float32 }
  func descriptor() -> MPSCNNConvolutionDescriptor { d }
  func weights() -> UnsafeMutableRawPointer { UnsafeMutableRawPointer(w) }
  func biasTerms() -> UnsafeMutablePointer<Float>? { nil }
  func load() -> Bool { true }
  func purge() {}
  func label() -> String? { "ones" }
  func copy(with zone: NSZone? = nil) -> Any { self }
}
private final class Name: NSObject, MPSHandle { func label() -> String? { "x" }; static let supportsSecureCoding = true; override init() {}; init?(coder: NSCoder) {}; func encode(with c: NSCoder) {} }
@main struct Main {
  static let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!
  static func run<T>(_ body: (any MTLCommandBuffer) -> T) -> T { let b = queue.makeCommandBuffer()!; let r = body(b); b.commit(); b.waitUntilCompleted(); return r }
  static func image(_ w: Int, _ h: Int, _ c: Int, _ v: [Float]) -> MPSImage { let i = MPSImage(device: device, imageDescriptor: MPSImageDescriptor(channelFormat: .float32, width: w, height: h, featureChannels: c)); i.writeBytes(v, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0); return i }
  static func read(_ i: MPSImage) -> [Float] {
    if i.featureChannelFormat == .float16 { var v = [Float16](repeating: 0, count: i.width * i.height * i.featureChannels); i.readBytes(&v, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0); return v.map(Float.init) }
    var v = [Float](repeating: 0, count: i.width * i.height * i.featureChannels); i.readBytes(&v, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0); return v }

  static func main() {
    // Memory
    let h = MTLHeapDescriptor(); h.size = 1 << 20; let heap = device.makeHeap(descriptor: h)!, t = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: 400, height: 400, mipmapped: false); t.storageMode = heap.storageMode
    for i in 0..<5 { check(heap.makeTexture(descriptor: t) != nil, "a heap takes texture \(i) after the one before is gone") }; same(heap.usedSize, 0, "an empty heap")
    do {
      let first = heap.makeTexture(descriptor: t)!; check(heap.makeTexture(descriptor: t) == nil, "a full heap"); check(!first.isAliasable(), "not aliasable at first")
      first.makeAliasable(); first.makeAliasable(); let second = heap.makeTexture(descriptor: t); check(second != nil && first.isAliasable(), "memory of an aliasable texture is given out again")
      let b = heap.makeBuffer(length: 1024, options: .init(rawValue: heap.resourceOptions.rawValue))!; b.makeAliasable(); check(b.isAliasable(), "an aliasable buffer")
    }
    same(heap.usedSize, 0, "a heap counts aliasable memory once")
    let none = MTLTensorDescriptor(); none.dataType = .none; none.dimensions = MTLTensorExtents([4, 4])!; check((try? device.makeTensor(descriptor: none)) == nil, "a tensor without a type")
    func planes(_ size: Int?) -> IOSurface? {
      var one: [IOSurfacePropertyKey: Any] = [.planeWidth: 64, .planeHeight: 64, .planeBytesPerElement: 1, .planeBytesPerRow: 64]; if let size { one[.planeSize] = size }
      return IOSurface(properties: [.width: 64, .height: 64, .pixelFormat: 0x34323076, .planeInfo: [one, one]])
    }
    same(planes(nil)?.planeCount, 2, "planes with typed keys"); check(planes(64) == nil, "planes that are too small for their rows"); check((planes(8192)?.allocationSize ?? 0) >= 16384, "planes with room")
    var b: CVPixelBuffer?; CVPixelBufferCreate(nil, 32, 8, kCVPixelFormatType_32BGRA, [kCVPixelBufferExtendedPixelsLeftKey: 16, kCVPixelBufferExtendedPixelsRightKey: 16] as NSDictionary, &b)
    let row = CVPixelBufferGetBytesPerRow(b!);
    var m = CVMutablePixelBuffer(unsafeBuffer: b!); same(m.accessUnsafeMutableRawPlaneBytes { $0[0].bytes.count }, row * 8 - 64, "bytes of a plane with room on its left")

    // Layers and networks
    let sub = MPSCNNSubPixelConvolutionDescriptor(kernelWidth: 3, kernelHeight: 3, inputFeatureChannels: 1, outputFeatureChannels: 4); sub.subPixelScaleFactor = 2
    let layer = MPSCNNConvolution(device: device, weights: Weights(sub)); layer.padding = MPSNNDefaultPadding(method: .validOnly)
    let nine = image(5, 4, 1, .init(repeating: 1, count: 20)), out = run { layer.encode(commandBuffer: $0, sourceImage: nine) }
    same([out.width, out.height, out.featureChannels], [6, 4, 1], "a layer that spreads its channels, without padding"); same(read(out), .init(repeating: 9, count: 24), "and its numbers")
    let up = run { MPSCNNUpsamplingNearest(device: device, integerScaleFactorX: 3, integerScaleFactorY: 2).encode(commandBuffer: $0, sourceImage: nine) }; same([up.width, up.height], [15, 8], "a larger picture")
    let bytes = MPSImage(device: device, imageDescriptor: MPSImageDescriptor(channelFormat: .unorm8, width: 2, height: 2, featureChannels: 1)); bytes.writeBytes([UInt8](repeating: 255, count: 4), dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0)
    let input = MPSNNImageNode(handle: Name()), four = MPSCNNNeuronLinearNode(source: input, a: 4, b: 0), graph = MPSNNGraph(device: device, resultImage: four.resultImage)!, big = run { graph.encode(to: $0, sourceImages: [bytes])! }
    check(big.featureChannelFormat == .float16 && read(big) == [4, 4, 4, 4], "a network's results aren't cut off like its source: \(read(big))")
    let mean = MPSNNReductionSpatialMeanNode(source: input); mean.clipRectSource = MTLRegionMake2D(1, 1, 2, 2); let part = MPSNNGraph(device: device, resultImage: mean.resultImage)!
    same(read(run { part.encode(to: $0, sourceImages: [image(4, 4, 1, (0..<16).map(Float.init))])! }), [7.5], "the mean of a part")
    let drop = MPSCNNDropout(device: device, keepProbability: 0.5, seed: 3, maskStrideInPixels: MTLSize(width: 1, height: 1, depth: 1)), ones = (0..<2).map { _ in image(16, 16, 1, .init(repeating: 1, count: 256)) }; var states: NSArray?
    let (left, back) = run { b in let d = drop.encodeBatch(commandBuffer: b, sourceImages: ones, destinationStates: &states, destinationStateIsTemporary: false); return (d, MPSCNNDropoutGradient(device: device, keepProbability: 0.5, seed: 3, maskStrideInPixels: MTLSize(width: 1, height: 1, depth: 1)).encodeBatch(commandBuffer: b, sourceGradients: ones, sourceImages: ones, gradientStates: states as! [MPSState])) }
    check(read(left[0]) != read(left[1]), "each picture loses others"); for i in 0..<2 { check(read(left[i]) == read(back[i]), "the way back of picture \(i) leaves out the same") }
    func small(_ sizes: [NSNumber], _ v: [UInt8]) -> MPSNDArray { let a = MPSNDArray(device: device, descriptor: MPSNDArrayDescriptor(dataType: .uInt4, shape: sizes)); var w = v; a.writeBytes(&w, strideBytes: nil); return a }
    check(small([2, 3], [0x21, 0x03, 0x54, 0x06]).arrayView(with: MPSNDArrayDescriptor(dataType: .uInt4, shape: [3, 2])) == nil, "rows that end inside a byte need a copy")

    // Graphs
    let g = MPSGraph(), x = g.placeholder(shape: [2, 3], dataType: .float32, name: nil), product = g.reductionProduct(with: x, axis: 1, name: nil), slope = g.gradients(of: g.reductionSum(with: product, axes: [0, 1], name: nil), with: [x], name: nil)[x]!
    func fed(_ v: [Float], _ s: [NSNumber]) -> MPSGraphTensorData { MPSGraphTensorData(device: MPSGraphDevice(mtlDevice: device), data: v.withUnsafeBytes { Data($0) }, shape: s, dataType: .float32) }
    func floats(_ d: MPSGraphTensorData) -> [Float] { var v = [Float](repeating: 0, count: d.shape.reduce(1) { $0 * $1.intValue }); d.mpsndarray().readBytes(&v, strideBytes: nil); return v }
    same(floats(g.run(feeds: [x: fed([2, 0, 3, 0, 0, 5], [2, 3])], targetTensors: [slope], targetOperations: nil)[slope]!), [0, 6, 0, 0, 0, 0], "the slope of a product with zeros")
    let axis = g.placeholder(shape: [1], dataType: .int32, name: nil), at = g.constant(Data([1, 0, 0, 0, 0, 0, 0, 0]), shape: [2, 1], dataType: .int32), taken = g.gatherAlongAxisTensor(axis, updates: x, indices: at, name: nil)
    let one = MPSGraphTensorData(device: MPSGraphDevice(mtlDevice: device), data: Data([1, 0, 0, 0]), shape: [1], dataType: .int32); same(floats(g.run(feeds: [x: fed([1, 2, 3, 4, 5, 6], [2, 3]), axis: one], targetTensors: [taken], targetOperations: nil)[taken]!), [2, 4], "an axis that is fed")
    // A graph that waits holds up what comes after it in the same buffer, and only that.
    let event = device.makeSharedEvent()!, e = MPSGraphExecutionDescriptor(); e.wait(for: event, value: 1)
    let twice = g.multiplication(x, g.constant(2, dataType: .float32), name: nil), c = MPSCommandBuffer(from: queue), result = g.encode(to: c, feeds: [x: fed([1, 2, 3, 4, 5, 6], [2, 3])], targetTensors: [twice], targetOperations: nil, executionDescriptor: e)[twice]!
    let copy = MPSNDArray(device: device, descriptor: result.mpsndarray().descriptor()); result.mpsndarray().encodeCopy(to: copy, c); c.commit(); check(c.status != .completed, "the buffer waits")
    event.signaledValue = 1; c.waitUntilCompleted(); var v = [Float](repeating: 0, count: 6); copy.readBytes(&v, strideBytes: nil); same(v, [2, 4, 6, 8, 10, 12], "what follows sees the graph's result")
    finish("rules")
  }
}

extension MPSNDArray { fileprivate func encodeCopy(to b: MPSNDArray, _ c: MPSCommandBuffer) {
  let n = resourceSize(), t = device.makeBuffer(length: max(n, 64), options: [])!; exportData(with: c, to: t, destinationDataType: .float32, offset: 0, rowStrides: nil); b.importData(with: c, from: t, sourceDataType: .float32, offset: 0, rowStrides: nil) } }
