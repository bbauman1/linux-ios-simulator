import Foundation
import MetalPerformanceShaders

@main struct Main {
  static let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!
  static func texture(_ w: Int, _ h: Int, _ format: MTLPixelFormat = .r32Float, mipmapped: Bool = false, _ value: (Int, Int) -> Float = { _, _ in 0 }) -> any MTLTexture {
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: w, height: h, mipmapped: mipmapped); d.usage = [.shaderRead, .shaderWrite]
    let t = device.makeTexture(descriptor: d)!
    if format == .r32Float { let v = (0..<w * h).map { value($0 % w, $0 / w) }; t.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: v, bytesPerRow: w * 4) }
    return t
  }
  static func read(_ t: any MTLTexture, level: Int = 0) -> [Float] {
    let w = max(1, t.width >> level), h = max(1, t.height >> level); var v = [Float](repeating: 0, count: w * h); t.getBytes(&v, bytesPerRow: w * 4, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: level); return v
  }
  static func run(_ body: (any MTLCommandBuffer) -> Void) { let b = queue.makeCommandBuffer()!; body(b); b.commit(); b.waitUntilCompleted() }
  static func filter(_ k: MPSUnaryImageKernel, _ s: any MTLTexture, _ w: Int? = nil, _ h: Int? = nil) -> [Float] {
    let out = texture(w ?? s.width, h ?? s.height); run { k.encode(commandBuffer: $0, sourceTexture: s, destinationTexture: out) }; return read(out)
  }
  static func near(_ a: [Float], _ b: [Float], _ by: Float = 1e-4) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) <= by } }

  static func main() {
    check(MPSSupportsMTLDevice(device) && !MPSSupportsMTLDevice(nil), "the device is supported")
    let dot = texture(5, 5) { $0 == 2 && $1 == 2 ? 1 : 0 }, ramp = texture(4, 4) { Float($0 + 4 * $1) }

    // Blurs keep the sum of a dot that is far from the edges.
    for sigma in [1, 4, 6.5, 12] as [Float] {
      let big = texture(121, 121) { $0 == 60 && $1 == 60 ? 1 : 0 }, out = filter(MPSImageGaussianBlur(device: device, sigma: sigma), big)
      check(abs(out.reduce(0, +) - 1) < 0.005, "blur \(sigma) keeps the light: \(out.reduce(0, +))")
      let spread = (0..<121 * 121).reduce(Float(0)) { let x = Float($1 % 121 - 60); return $0 + out[$1] * x * x }
      check(abs(spread - sigma * sigma) < 0.08 * sigma * sigma, "blur \(sigma) is that wide: \(spread.squareRoot())")
      check(abs(out[60 * 121 + 60] * 2 * .pi * sigma * sigma - 1) < 0.08, "blur \(sigma) has a Gaussian's height")
    }
    let box = filter(MPSImageBox(device: device, kernelWidth: 3, kernelHeight: 1), dot)
    check(near(Array(box[10..<15]), [0, 1 / 3, 1 / 3, 1 / 3, 0]) && box[7] == 0, "box")
    let tent = filter(MPSImageTent(device: device, kernelWidth: 3, kernelHeight: 3), dot); check(near([tent[12], tent[11], tent[6]], [0.25, 0.125, 0.0625]), "tent")
    let even = texture(4, 4) { _, _ in 1 }, soft = MPSImageBox(device: device, kernelWidth: 3, kernelHeight: 3)
    check(near([filter(soft, even)[0]], [4 / 9]), "outside is zero at first"); soft.edgeMode = .clamp; check(near(filter(soft, even), .init(repeating: 1, count: 16)), "or like the edge")

    // Neighborhoods
    check(near([filter(MPSImageLaplacian(device: device), dot)[12], filter(MPSImageLaplacian(device: device), dot)[7]], [-4, 1]), "Laplacian")
    let sobel = filter(MPSImageSobel(device: device), ramp); check(near([sobel[5]], [Float(8 * 8 + 32 * 32).squareRoot()], 1e-3), "Sobel \(sobel[5])")
    let shift = MPSImageConvolution(device: device, kernelWidth: 3, kernelHeight: 3, weights: [0, 0, 0, 0, 2, 0, 0, 0, 0]); shift.bias = 1; check(filter(shift, ramp)[5] == 11, "convolution with a bias")
    check(filter(MPSImageMedian(device: device, kernelDiameter: 3), dot)[12] == 0 && filter(MPSImageMedian(device: device, kernelDiameter: 3), ramp)[5] == 5, "median")
    check(filter(MPSImageAreaMax(device: device, kernelWidth: 3, kernelHeight: 3), ramp)[0] == 5 && filter(MPSImageAreaMin(device: device, kernelWidth: 3, kernelHeight: 3), ramp)[15] == 10, "largest and smallest")
    let nine = [Float](repeating: 0.5, count: 9)
    check(filter(MPSImageDilate(device: device, kernelWidth: 3, kernelHeight: 3, values: nine), dot)[6] == 0.5 && filter(MPSImageErode(device: device, kernelWidth: 3, kernelHeight: 3, values: nine), dot)[12] == 0.5, "dilate and erode")

    // Thresholds
    let limit: Float = 7
    same(filter(MPSImageThresholdBinary(device: device, thresholdValue: limit, maximumValue: 2, linearGrayColorTransform: nil), ramp)[6...8].map { $0 }, [0, 0, 2], "binary")
    same(filter(MPSImageThresholdBinaryInverse(device: device, thresholdValue: limit, maximumValue: 2, linearGrayColorTransform: nil), ramp)[6...8].map { $0 }, [2, 2, 0], "inverse")
    same(filter(MPSImageThresholdTruncate(device: device, thresholdValue: limit, linearGrayColorTransform: nil), ramp)[6...8].map { $0 }, [6, 7, 7], "truncate")
    same(filter(MPSImageThresholdToZero(device: device, thresholdValue: limit, linearGrayColorTransform: nil), ramp)[6...8].map { $0 }, [0, 0, 8], "to zero")
    same(filter(MPSImageThresholdToZeroInverse(device: device, thresholdValue: limit, linearGrayColorTransform: nil), ramp)[6...8].map { $0 }, [6, 7, 0], "to zero inverse")

    // Sizes
    let small = filter({ let k = MPSImageBilinearScale(device: device); k.edgeMode = .clamp; return k }(), ramp, 2, 2); check(near(small, [1.25, 3, 8.25, 10]), "half the size \(small)")
    let lanczos = MPSImageLanczosScale(device: device); lanczos.edgeMode = .clamp; let wide = filter(lanczos, even, 9, 7); check(near(wide, .init(repeating: 1, count: 63)), "Lanczos keeps an even picture even")
    let turned = filter(MPSImageTranspose(device: device), ramp); check(turned[1] == 4 && turned[4] == 1, "transpose")
    let sums = filter(MPSImageIntegral(device: device), ramp); check(sums[0] == 0 && sums[5] == 10 && sums[15] == 120, "integral \(sums)")
    let part = MPSImageBox(device: device, kernelWidth: 1, kernelHeight: 1); part.offset = MPSOffset(x: 1, y: 2, z: 0); part.clipRect = MTLRegionMake2D(1, 1, 1, 1)
    let moved = filter(part, ramp); check(moved[5] == 14 && moved.filter { $0 != 0 }.count == 1, "offset and clip rectangle \(moved)")

    var chain: any MTLTexture = texture(8, 8, mipmapped: true) { x, _ in x < 4 ? 0 : 1 }
    run { MPSImageGaussianPyramid(device: device).encode(commandBuffer: $0, inPlaceTexture: &chain, fallbackCopyAllocator: nil) }
    let half = read(chain, level: 1); check(half[0] == 0 && half[3] == 1 && half[1] > 0 && half[1] < 0.5 && half[2] > 0.5, "pyramid \(half[0..<4])")

    // Two pictures
    let sum = texture(4, 4), add = MPSImageAdd(device: device); add.primaryScale = 2; add.bias = 1; run { add.encode(commandBuffer: $0, primaryTexture: ramp, secondaryTexture: even, destinationTexture: sum) }; check(read(sum)[3] == 8, "add")
    run { MPSImageSubtract(device: device).encode(commandBuffer: $0, primaryTexture: ramp, secondaryTexture: even, destinationTexture: sum) }; check(read(sum)[3] == 2, "subtract")
    var place: any MTLTexture = texture(4, 4) { _, _ in 3 }; run { MPSImageThresholdBinary(device: device, thresholdValue: 1, maximumValue: 9, linearGrayColorTransform: nil).encode(commandBuffer: $0, inPlaceTexture: &place, fallbackCopyAllocator: nil) }; check(read(place)[3] == 9, "in place")

    // Numbers about a picture
    same(filter(MPSImageStatisticsMinAndMax(device: device), ramp, 2, 1), [0, 15], "smallest and largest"); check(near(filter(MPSImageStatisticsMeanAndVariance(device: device), ramp, 2, 1), [7.5, 21.25]), "mean and variance")
    var info = MPSImageHistogramInfo(numberOfHistogramEntries: 16, histogramForAlpha: false, minPixelValue: .zero, maxPixelValue: .init(repeating: 15))
    let histogram = MPSImageHistogram(device: device, histogramInfo: &info), counts = device.makeBuffer(length: histogram.histogramSize(forSourceFormat: .r32Float), options: [])!
    run { histogram.encode(to: $0, sourceTexture: ramp, histogram: counts, histogramOffset: 0) }
    same((0..<16).map { counts.contents().load(fromByteOffset: $0 * 4, as: UInt32.self) }, .init(repeating: 1, count: 16), "histogram"); same(counts.length, 64, "its size")

    // Matrices: 2 x 3 times 3 x 2
    func matrix(_ rows: Int, _ columns: Int, _ v: [Float]) -> MPSMatrix {
      let m = MPSMatrix(device: device, descriptor: MPSMatrixDescriptor(rows: rows, columns: columns, rowBytes: MPSMatrixDescriptor.rowBytes(fromColumns: columns, dataType: .float32), dataType: .float32))
      for i in v.indices { (m.data.contents() + i / columns * m.rowBytes + i % columns * 4).storeBytes(of: v[i], as: Float.self) }; return m
    }
    let result = matrix(2, 2, [0, 0, 0, 0]); run { MPSMatrixMultiplication(device: device, resultRows: 2, resultColumns: 2, interiorColumns: 3).encode(commandBuffer: $0, leftMatrix: matrix(2, 3, [1, 2, 3, 4, 5, 6]), rightMatrix: matrix(3, 2, [7, 8, 9, 10, 11, 12]), resultMatrix: result) }
    same((0..<4).map { (result.data.contents() + $0 / 2 * result.rowBytes + $0 % 2 * 4).load(as: Float.self) }, [58, 64, 139, 154], "matrices")

    let screen = texture(1179, 2556, .bgra8Unorm), out = texture(1179, 2556, .bgra8Unorm)
    for sigma in [4, 20] as [Float] { let t = Date(); run { MPSImageGaussianBlur(device: device, sigma: sigma).encode(commandBuffer: $0, sourceTexture: screen, destinationTexture: out) }; print("full screen blur, sigma \(Int(sigma)): \(Int(Date().timeIntervalSince(t) * 1000)) ms") }
    finish("MetalPerformanceShaders")
  }
}
