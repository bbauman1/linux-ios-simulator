import Foundation
import MetalPerformanceShaders

// Arrays with small numbers, weights of one bit, matching pictures, and smoothing ray traced pictures
private final class Bits: NSObject, MPSCNNConvolutionDataSource {
  var w: [UInt32]; let d: MPSCNNConvolutionDescriptor
  init(_ w: [UInt32], _ size: Int, _ ins: Int, _ outs: Int) { self.w = w; d = MPSCNNConvolutionDescriptor(kernelWidth: size, kernelHeight: size, inputFeatureChannels: ins, outputFeatureChannels: outs) }
  func dataType() -> MPSDataType { .uInt32 }
  func descriptor() -> MPSCNNConvolutionDescriptor { d }
  func weights() -> UnsafeMutableRawPointer { w.withUnsafeMutableBytes { $0.baseAddress! } }
  func biasTerms() -> UnsafeMutablePointer<Float>? { nil }
  func load() -> Bool { true }
  func purge() {}
  func label() -> String? { "bits" }
  func copy(with zone: NSZone? = nil) -> Any { self }
}
@main struct Main {
  static let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!
  static func run<T>(_ body: (any MTLCommandBuffer) -> T) -> T { let b = queue.makeCommandBuffer()!; let r = body(b); b.commit(); b.waitUntilCompleted(); return r }
  static func array(_ sizes: [Int], _ v: [Float]) -> MPSNDArray { let a = MPSNDArray(device: device, descriptor: MPSNDArrayDescriptor(dataType: .float32, shape: sizes.reversed().map { NSNumber(value: $0) })); var w = v; a.writeBytes(&w, strideBytes: nil); return a }
  static func small(_ sizes: [Int], _ t: MPSDataType, _ v: [UInt8]) -> MPSNDArray { let a = MPSNDArray(device: device, descriptor: MPSNDArrayDescriptor(dataType: t, shape: sizes.reversed().map { NSNumber(value: $0) })); var w = v; a.writeBytes(&w, strideBytes: nil); return a }
  static func read(_ a: MPSNDArray) -> [Float] { var v = [Float](repeating: 0, count: (0..<a.numberOfDimensions).reduce(1) { $0 * a.length(ofDimension: $1) }); a.readBytes(&v, strideBytes: nil); return v }
  static func image(_ w: Int, _ h: Int, _ c: Int, _ v: [Float] = []) -> MPSImage { let i = MPSImage(device: device, imageDescriptor: MPSImageDescriptor(channelFormat: .float32, width: w, height: h, featureChannels: c)); if !v.isEmpty { i.writeBytes(v, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0) }; return i }
  static func read(_ i: MPSImage) -> [Float] { var v = [Float](repeating: 0, count: i.width * i.height * i.featureChannels); i.readBytes(&v, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0); return v }
  static func texture(_ f: MTLPixelFormat, _ w: Int, _ h: Int, _ at: ((Int, Int) -> SIMD4<Float>)? = nil) -> any MTLTexture {
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: f, width: w, height: h, mipmapped: false); d.usage = [.shaderRead, .shaderWrite]; let t = device.makeTexture(descriptor: d)!
    if let at { let v = (0..<w * h).map { at($0 % w, $0 / w) }; t.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: v, bytesPerRow: w * 16) }; return t
  }
  static func pixels(_ t: any MTLTexture) -> [SIMD4<Float>] {
    let to = texture(.rgba32Float, t.width, t.height); run { MPSImageConversion(device: device).encode(commandBuffer: $0, sourceTexture: t, destinationTexture: to) }; var v = [SIMD4<Float>](repeating: .zero, count: t.width * t.height); to.getBytes(&v, bytesPerRow: t.width * 16, from: MTLRegionMake2D(0, 0, t.width, t.height), mipmapLevel: 0); return v
  }
  static func near(_ a: [Float], _ b: [Float], _ by: Float = 1e-4) -> Bool { let ok = a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) <= by }; if !ok { print("  ", a, "instead of", b) }; return ok }

  static func main() {
    // 1 2 3 / 15 14 13, two to a byte, without a gap between the rows
    let four = small([3, 2], .uInt4, [0x21, 0xf3, 0xde, 0x00]); var back = [UInt8](repeating: 0, count: 4); four.readBytes(&back, strideBytes: nil); check(back == [0x21, 0xf3, 0xde, 0x00], "four bits, there and back")
    let plain = MPSNDArrayAffineQuantizationDescriptor(dataType: .uInt4, hasZeroPoint: false, hasMinValue: false), open = MPSNDArrayAffineInt4Dequantize(device: device, quantizationDescriptor: plain)
    check(read(run { open.encode(to: $0, sourceArrays: [four, array([1, 1], [0.5])]) }) == [0.5, 1, 1.5, 7.5, 7, 6.5], "one scale"); check(read(run { open.encode(to: $0, sourceArrays: [four, array([1, 2], [1, 10])]) }) == [1, 2, 3, 150, 140, 130], "a scale for each row")
    let signed = small([3, 2], .int4, [0x21, 0xf3, 0xde, 0x00]); check(read(run { open.encode(to: $0, sourceArrays: [signed, array([1, 1], [1])]) }) == [1, 2, 3, -1, -2, -3], "four bits with a sign")
    let whole = MPSNDArrayAffineQuantizationDescriptor(dataType: .uInt4, hasZeroPoint: true, hasMinValue: true), more = MPSNDArrayAffineInt4Dequantize(device: device, quantizationDescriptor: whole); check(read(run { more.encode(to: $0, sourceArrays: [four, array([1, 1], [2]), array([1, 2], [1, 10]), array([1, 1], [100])]) }) == [100, 102, 104, 110, 108, 106], "zero points and a smallest value")
    plain.implicitZeroPoint = true; let middle = MPSNDArrayAffineInt4Dequantize(device: device, quantizationDescriptor: plain); check(read(run { middle.encode(to: $0, sourceArrays: [four, array([1, 1], [1])]) }) == [-7, -6, -5, 7, 6, 5], "zero in the middle")
    let table = array([1, 16], (0..<16).map { Float($0 * $0) }), look = MPSNDArrayLUTDequantize(device: device); check(read(run { look.encode(to: $0, sourceArrays: [four, table]) }) == [1, 4, 9, 225, 196, 169], "a table"); check(read(run { look.encode(to: $0, sourceArrays: [four, array([16], (0..<16).map { Float($0 * $0) })]) }) == [1, 4, 9, 225, 196, 169], "a flat table")
    let two = MPSNDArrayVectorLUTDequantize(device: device, axis: 0); check(read(run { two.encode(to: $0, sourceArrays: [four, array([2, 16], (0..<32).map(Float.init))]) }) == [2, 3, 4, 5, 6, 7, 30, 31, 28, 29, 26, 27], "a table of pairs")
    let q = MPSNDArrayAffineQuantizationDescriptor(dataType: .uInt4, hasZeroPoint: false, hasMinValue: false), times = MPSNDArrayQuantizedMatrixMultiplication(device: device, leftQuantizationDescriptor: nil, rightQuantizationDescriptor: q)
    check(read(run { times.encode(to: $0, sourceArrays: [array([2, 1], [1, 10]), four, array([1, 1], [0.5])]) }) == [75.5, 71, 66.5], "a product with small weights")

    // Bits: 1 1 -1 and -1 1 1. The scale changes nothing, as with Apple.
    let i = image(1, 1, 3, [2, -3, 5]); func bits(_ t: MPSCNNBinaryConvolutionType, _ f: MPSCNNBinaryConvolutionFlags = .none) -> [Float] { let k = MPSCNNBinaryConvolution(device: device, convolutionData: Bits([0b011, 0b110], 1, 3, 2), scaleValue: 2, type: t, flags: f); k.destinationImageAllocator = MPSImage.defaultAllocator(); return read(run { k.encode(commandBuffer: $0, sourceImage: i) }) }
    check(bits(.binaryWeights) == [-6, 0], "weights of one bit"); check(bits(.XNOR) == [-1, -1], "everything of one bit"); check(bits(.AND) == [1, 1], "bits that are 0 or 1"); check(near(bits(.XNOR, .useBetaScaling), [-10 / 3, -10 / 3]), "scaled with the size of the source")
    let node = MPSCNNBinaryConvolutionNode(source: MPSNNImageNode(handle: nil), weights: Bits([0b011, 0b110], 1, 3, 2), scaleValue: 2, type: .XNOR, flags: .none), graph = MPSNNGraph(device: device, resultImage: node.resultImage, resultImageIsNeeded: true)!; graph.format = .float32; graph.destinationImageAllocator = MPSImage.defaultAllocator(); check(read(run { graph.encode(to: $0, sourceImages: [i])! }) == [-1, -1], "in a network")

    // A picture against itself, moved by one
    let a = image(4, 1, 1, [1, 2, 3, 4]), b = image(4, 1, 1, [0, 1, 2, 3]), match = MPSNNLocalCorrelation(device: device, windowInX: 1, windowInY: 0, strideInX: 1, strideInY: 1); match.destinationImageAllocator = MPSImage.defaultAllocator()
    let m = run { match.encode(commandBuffer: $0, primaryImage: a, secondaryImage: b) }; check(m.featureChannels == 3 && read(m) == [0, 0, 1, 0, 2, 4, 3, 6, 9, 8, 12, 0], "which step fits")
    // Values
    check(([1, 2, 3, 7, 10, 255, 641, 4096, 65535] as [UInt16]).allSatisfy { d in let p = MPSFindIntegerDivisionParams(d); return stride(from: 0, through: 65535, by: 1).allSatisfy { ((UInt64($0) * UInt64(p.recip) + UInt64(p.addend)) >> 16) >> UInt64(p.shift) == UInt64($0) / UInt64(d) } }, "dividing without a division")
    let batch = [a, b, a]; var seen = 0; check(MPSImageBatchIterate(batch) { _, _ in seen += 1; return 0 } == 0 && seen == 2 && MPSImageBatchIterate(batch) { _, i in i + 5 } == 5 && MPSSizeofMPSDataType(.float16) == 2 && MPSDataTypeBitsCount(.int4) == 4, "batches and sizes")
    let count = MPSCustomKernelArgumentCount(destinationTextureCount: 1, sourceTextureCount: 2, broadcastTextureCount: 1); check(MPSGetCustomKernelMaxBatchSize(count, 31) == 10 && MPSGetCustomKernelBatchedSourceIndex(count, 1, 31) == 20 && MPSGetCustomKernelBroadcastSourceIndex(count, 0, 31) == 30, "places for textures")

    // Two walls, one bright and one dark, under noise that changes with every frame
    let w = 32, h = 24; func truth(_ x: Int) -> Float { x < 16 ? 0.8 : 0.2 }; func noise(_ x: Int, _ y: Int, _ f: Int) -> Float { let v = sin(Float(x * 127 + y * 311 + f * 74)) * 43758.547; return (v - v.rounded(.down) - 0.5) * 0.4 }
    let walls = texture(.rgba32Float, w, h) { x, _ in x < 16 ? .init(1, 0, 0, 1) : .init(3, 1, 0, 0) }, tidy = MPSSVGFDenoiser(device: device); func source(_ f: Int) -> any MTLTexture { texture(.rgba32Float, w, h) { x, y in let c = truth(x) + noise(x, y, f); return .init(c, c, c, 1) } }
    func off(_ t: any MTLTexture) -> Float { let p = pixels(t); return (p.indices.reduce(Float(0)) { $0 + (p[$1].x - truth($1 % w)) * (p[$1].x - truth($1 % w)) } / Float(p.count)).squareRoot() }
    var last: any MTLTexture = walls, first: Float = 0; for f in 0..<6 { last = run { tidy.encode(commandBuffer: $0, sourceTexture: source(f), motionVectorTexture: nil, depthNormalTexture: walls, previousDepthNormalTexture: f == 0 ? nil : walls) }; if f == 0 { first = off(last) } else if f < 5 { tidy.textureAllocator.return(last) } }
    let raw = off(source(0)), end = off(last), p = pixels(last); check(first < raw / 2 && end < first && end < raw / 5, "less noise: \(raw), \(first), \(end)"); check(abs(p[12 * w + 15].x - 0.8) < 0.05 && abs(p[12 * w + 16].x - 0.2) < 0.05, "and a sharp edge")
    check((tidy.textureAllocator as! MPSSVGFDefaultTextureAllocator).allocatedTextureCount < 16, "textures are used again")
    // Frame counts in whole numbers, as an app may keep them
    let svgf = MPSSVGF(device: device), old = texture(.r32Uint, w, h), new = texture(.r32Uint, w, h), out = texture(.rgba16Float, w, h), moments = texture(.rg16Float, w, h); run { b in for _ in 0..<2 { svgf.encodeReprojection(to: b, sourceTexture: source(1), previousTexture: walls, destinationTexture: out, previousLuminanceMomentsTexture: walls, destinationLuminanceMomentsTexture: moments, previousFrameCount: old, destinationFrameCount: new, motionVectorTexture: nil, depthNormalTexture: walls, previousDepthNormalTexture: walls) } }
    var counts = [UInt32](repeating: 9, count: w * h); new.getBytes(&counts, bytesPerRow: w * 4, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0); check(counts.allSatisfy { $0 == 1 }, "frame counts: \(counts[0])")

    // A dot that moves by three pixels, over a background that stays
    func dot(_ at: Int) -> any MTLTexture { texture(.rgba32Float, w, h) { x, y in abs(x - at) < 2 && abs(y - 12) < 2 ? .init(1, 1, 1, 1) : .init(0, 0, 0, 1) } }
    let still = MPSTemporalAA(device: device), result = texture(.rgba16Float, w, h), motion = texture(.rg32Float, w, h); var three = [SIMD2<Float>](repeating: .init(3 / Float(w), 0), count: w * h); motion.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: &three, bytesPerRow: w * 8)
    run { still.encode(to: $0, sourceTexture: dot(13), previousTexture: dot(10), destinationTexture: result, motionVectorTexture: motion, depthTexture: nil) }; let r = pixels(result); check(abs(r[12 * w + 13].x - 1) < 0.01 && r[12 * w + 9].x < 0.01, "earlier frames follow the motion")
    run { still.encode(to: $0, sourceTexture: dot(25), previousTexture: dot(10), destinationTexture: result, motionVectorTexture: texture(.rg16Float, w, h), depthTexture: nil) }; check(pixels(result)[12 * w + 10].x < 0.01, "no ghosts")
    finish("small numbers")
  }
}
