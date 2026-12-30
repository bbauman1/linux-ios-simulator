// Writes down numbers from Metal, Metal Performance Shaders, Core Image, Core Video and Model I/O, so that ours can be compared with them.
// Launch arguments:
//   -section <name>   only one section, so that one that stops the app doesn't take the others with it. Without it, all of them.
// Each section writes Documents/metal-probe-<section>.json, a dictionary of names and numbers. The screen lists the same.
// Only public API. One file, iOS 18 or later.
import CoreImage
import CoreVideo
import IOSurface
import Metal
import MetalKit
import MetalPerformanceShaders
import MetalPerformanceShadersGraph
import ModelIO
import UIKit

typealias Section = [String: [Double]]
let device = MTLCreateSystemDefaultDevice()!
let queue = device.makeCommandQueue()!

func run(_ body: (any MTLCommandBuffer) -> Void) { let b = queue.makeCommandBuffer()!; body(b); b.commit(); b.waitUntilCompleted() }

// MARK: Networks

/// Kernels with the weights 1, 2, 3 and so on, so that a turned or moved one shows
final class Counting: NSObject, MPSCNNConvolutionDataSource {
    let about: MPSCNNConvolutionDescriptor
    let numbers: UnsafeMutablePointer<Float>
    init(_ width: Int, _ height: Int, _ from: Int = 1, _ to: Int = 1, stride: Int = 1) {
        about = MPSCNNConvolutionDescriptor(kernelWidth: width, kernelHeight: height, inputFeatureChannels: from, outputFeatureChannels: to)
        about.strideInPixelsX = stride; about.strideInPixelsY = stride
        let n = width * height * from * to
        numbers = .allocate(capacity: n)
        for i in 0..<n { numbers[i] = Float(i + 1) }
    }
    func dataType() -> MPSDataType { .float32 }
    func descriptor() -> MPSCNNConvolutionDescriptor { about }
    func weights() -> UnsafeMutableRawPointer { UnsafeMutableRawPointer(numbers) }
    func biasTerms() -> UnsafeMutablePointer<Float>? { nil }
    func load() -> Bool { true }
    func purge() {}
    func label() -> String? { "counting" }
    func copy(with zone: NSZone? = nil) -> Any { self }
}
func image(_ width: Int, _ height: Int, _ channels: Int = 1, _ value: (Int, Int, Int) -> Float = { _, _, _ in 0 }) -> MPSImage {
    let i = MPSImage(device: device, imageDescriptor: MPSImageDescriptor(channelFormat: .float32, width: width, height: height, featureChannels: channels))
    var all: [Float] = []
    for y in 0..<height { for x in 0..<width { for c in 0..<channels { all.append(value(x, y, c)) } } }
    i.writeBytes(&all, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0)
    return i
}
func numbers(_ i: MPSImage) -> [Double] {
    var all = [Float](repeating: 0, count: i.width * i.height * i.featureChannels)
    i.readBytes(&all, dataLayout: .HeightxWidthxFeatureChannels, imageIndex: 0)
    return [Double(i.width), Double(i.height)] + all.map(Double.init)
}
func point(_ width: Int, _ height: Int, _ x: Int, _ y: Int) -> MPSImage { image(width, height) { u, v, _ in u == x && v == y ? 1 : 0 } }

let kernels = [(1, 1), (2, 2), (3, 3), (3, 2), (4, 4)]
func transposed() -> Section {
    var out = Section()
    for (w, h) in kernels { for stride in [1, 2] {
        let name = "kernel \(w)x\(h) stride \(stride)"
        // One bright pixel, into a result that has room on every side
        func draw(_ change: (MPSCNNConvolutionTranspose) -> Void) -> [Double] {
            let l = MPSCNNConvolutionTranspose(device: device, weights: Counting(w, h, stride: stride)), to = image(9, 9); change(l); run { l.encode(commandBuffer: $0, sourceImage: point(5, 5, 2, 2), destinationImage: to) }; return numbers(to)
        }
        out[name] = draw { _ in }
        out[name + ", kernelOffsetX 1"] = draw { $0.kernelOffsetX = 1 }
        out[name + ", offset 1"] = draw { $0.offset = MPSOffset(x: 1, y: 0, z: 0) }
        save(out)
    } }
    let l = MPSCNNConvolutionTranspose(device: device, weights: Counting(2, 1, 2, 3)), to = image(5, 1, 3)
    run { l.encode(commandBuffer: $0, sourceImage: image(3, 1, 2) { x, _, c in x == 1 && c == 1 ? 1 : 0 }, destinationImage: to) }
    out["2 channels to 3"] = numbers(to)
    return out
}
/// The kernel picks the size of the result. Saved after each one, because Metal stops the app where a result would be empty.
func transposed(_ kind: MPSNNPaddingMethod) -> Section {
    var out = Section()
    for size in [5, 3] { for (w, h) in kernels { for stride in [2, 1] {
        let l = MPSCNNConvolutionTranspose(device: device, weights: Counting(w, h, stride: stride)), from = image(size, size) { x, y, _ in Float(y * size + x + 1) }, name = "\(size) wide, kernel \(w)x\(h) stride \(stride)"
        l.padding = MPSNNDefaultPadding(method: kind); l.destinationImageAllocator = MPSImage.defaultAllocator()
        out["started " + name] = [1]; save(out)
        var to: MPSImage?
        run { b in to = l.encode(commandBuffer: b, sourceImage: from) }
        out[name] = numbers(to!); out[name + ", offsets"] = [l.offset.x, l.offset.y, l.kernelOffsetX, l.kernelOffsetY].map(Double.init); save(out)
    } } }
    return out
}
func padding() -> Section {
    var out = Section()
    let methods: [(String, MPSNNPaddingMethod)] = [("same", .sizeSame), ("same bottom right", [.sizeSame, .addRemainderToBottomRight]), ("same top right", [.sizeSame, .addRemainderToTopRight]), ("same top left aligned", [.sizeSame, .alignTopLeft]),
                                                   ("valid", []), ("valid bottom right", .addRemainderToBottomRight), ("full", .sizeFull)]
    for n in [5, 6] { for k in [2, 3, 4] { for stride in [1, 2, 3] { for (name, method) in methods {
        let l = MPSCNNConvolution(device: device, weights: Counting(k, 1, stride: stride)), from = image(n, 3) { x, y, _ in y == 1 ? Float(x + 1) : 0 }
        l.padding = MPSNNDefaultPadding(method: method); l.destinationImageAllocator = MPSImage.defaultAllocator()
        var to: MPSImage?
        run { to = l.encode(commandBuffer: $0, sourceImage: from) }
        out["\(n) wide, kernel \(k), stride \(stride), \(name)"] = [Double(l.offset.x), Double(l.offset.y)] + numbers(to!)
    } } } }
    for (name, pool) in [("average", MPSCNNPoolingAverage(device: device, kernelWidth: 3, kernelHeight: 1, strideInPixelsX: 2, strideInPixelsY: 1)), ("max", MPSCNNPoolingMax(device: device, kernelWidth: 3, kernelHeight: 1, strideInPixelsX: 2, strideInPixelsY: 1))] as [(String, MPSCNNPooling)] {
        for (edge, mode) in [("zero", MPSImageEdgeMode.zero), ("clamp", .clamp)] {
            pool.edgeMode = mode; let to = image(4, 1); run { pool.encode(commandBuffer: $0, sourceImage: image(7, 1) { x, _, _ in Float(x + 1) }, destinationImage: to) }
            out["pooling \(name), \(edge)"] = numbers(to)
        }
    }
    return out
}
func upsampling() -> Section {
    var out = Section()
    let from = image(3, 2) { x, y, _ in Float(x * x + 10 * y) }
    for f in [2, 3] {
        var layers: [(String, MPSCNNKernel)] = [("nearest", MPSCNNUpsamplingNearest(device: device, integerScaleFactorX: f, integerScaleFactorY: f))]
        for corners in [false, true] { layers.append(("bilinear" + (corners ? ", corners" : ""), MPSCNNUpsamplingBilinear(device: device, integerScaleFactorX: f, integerScaleFactorY: f, alignCorners: corners))) }
        for (name, l) in layers { let to = image(3 * f, 2 * f); run { l.encode(commandBuffer: $0, sourceImage: from, destinationImage: to) }; out["\(name) \(f)"] = numbers(to) }
    }
    return out
}

// MARK: Filters

func texture(_ width: Int, _ height: Int, _ value: (Int, Int) -> Float) -> any MTLTexture {
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .r32Float, width: width, height: height, mipmapped: false)
    d.usage = [.shaderRead, .shaderWrite]; d.storageMode = .shared
    let t = device.makeTexture(descriptor: d)!
    var all: [Float] = []
    for y in 0..<height { for x in 0..<width { all.append(value(x, y)) } }
    t.replace(region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0, withBytes: &all, bytesPerRow: width * 4)
    return t
}
func row(_ t: any MTLTexture, _ y: Int) -> [Double] {
    var all = [Float](repeating: 0, count: t.width); t.getBytes(&all, bytesPerRow: t.width * 4, from: MTLRegionMake2D(0, y, t.width, 1), mipmapLevel: 0); return all.map(Double.init)
}
func filters() -> Section {
    var out = Section()
    // A blur shows its own shape around one bright pixel
    for sigma in [0.5, 1, 1.5, 2, 3, 5, 10, 20] as [Float] {
        let n = 129, from = texture(n, n) { $0 == 64 && $1 == 64 ? 10000 : 0 }, to = texture(n, n) { _, _ in 0 }
        run { MPSImageGaussianBlur(device: device, sigma: sigma).encode(commandBuffer: $0, sourceTexture: from, destinationTexture: to) }
        out["blur \(sigma)"] = row(to, 64)
    }
    let wild = texture(7, 7) { x, y in Float((x * 7 + y * y * 5) % 11) / 10 }
    let all: [(String, MPSUnaryImageKernel)] = [
        ("box 3x5", MPSImageBox(device: device, kernelWidth: 3, kernelHeight: 5)), ("tent 3x3", MPSImageTent(device: device, kernelWidth: 3, kernelHeight: 3)), ("tent 5x5", MPSImageTent(device: device, kernelWidth: 5, kernelHeight: 5)),
        ("median 3", MPSImageMedian(device: device, kernelDiameter: 3)), ("largest 3x3", MPSImageAreaMax(device: device, kernelWidth: 3, kernelHeight: 3)), ("smallest 3x3", MPSImageAreaMin(device: device, kernelWidth: 3, kernelHeight: 3)),
        ("sobel", MPSImageSobel(device: device)), ("laplacian", MPSImageLaplacian(device: device)), ("integral", MPSImageIntegral(device: device)),
        ("convolution 3x1", MPSImageConvolution(device: device, kernelWidth: 3, kernelHeight: 1, weights: [1, 2, 4]))]
    for (name, f) in all { for (edge, mode) in [("zero", MPSImageEdgeMode.zero), ("clamp", .clamp)] {
        if f is MPSImageMedian, mode == .zero { continue }
        f.edgeMode = mode; let to = texture(7, 7) { _, _ in 0 }; run { f.encode(commandBuffer: $0, sourceTexture: wild, destinationTexture: to) }
        out["\(name), \(edge)"] = (0..<7).flatMap { row(to, $0) }
    } }
    for (name, f) in [("bilinear", MPSImageBilinearScale(device: device)), ("lanczos", MPSImageLanczosScale(device: device))] as [(String, MPSImageScale)] { for n in [4, 10, 14] {
        let to = texture(n, n) { _, _ in 0 }; run { f.encode(commandBuffer: $0, sourceTexture: wild, destinationTexture: to) }
        out["\(name), 7 to \(n)"] = (0..<n).flatMap { row(to, $0) }
    } }
    return out
}

/// The same with 16-bit numbers, which every device can read between pixels
func smooth(_ width: Int, _ height: Int, _ value: (Int, Int) -> Float) -> any MTLTexture {
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .r16Float, width: width, height: height, mipmapped: false)
    d.usage = [.shaderRead, .shaderWrite]; d.storageMode = .shared
    let t = device.makeTexture(descriptor: d)!
    var all: [Float16] = []
    for y in 0..<height { for x in 0..<width { all.append(Float16(value(x, y))) } }
    t.replace(region: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0, withBytes: &all, bytesPerRow: width * 2)
    return t
}
func smoothRow(_ t: any MTLTexture, _ y: Int) -> [Double] {
    var all = [Float16](repeating: 0, count: t.width); t.getBytes(&all, bytesPerRow: t.width * 2, from: MTLRegionMake2D(0, y, t.width, 1), mipmapLevel: 0); return all.map { Double($0) }
}
func whole(_ t: any MTLTexture) -> [Double] { (0..<t.height).flatMap { row(t, $0) } }
func scaling() -> Section {
    var out = Section()
    let wild = smooth(7, 7) { x, y in Float((x * 7 + y * y * 5) % 11) / 10 }
    for (name, f) in [("bilinear", MPSImageBilinearScale(device: device)), ("lanczos", MPSImageLanczosScale(device: device))] as [(String, MPSImageScale)] { for n in [4, 7, 10, 14] {
        out[name + " edge"] = [Double(f.edgeMode.rawValue)]
        for (edge, mode) in [("zero", MPSImageEdgeMode.zero), ("clamp", .clamp)] {
            f.edgeMode = mode; let to = smooth(n, n) { _, _ in 0 }; run { f.encode(commandBuffer: $0, sourceTexture: wild, destinationTexture: to) }
            out["\(name), 7 to \(n), \(edge)"] = (0..<n).flatMap { smoothRow(to, $0) }
        }
    } }
    for sigma in [0.6, 0.7, 0.8, 0.9, 1, 3, 10, 20] as [Float] {
        let from = smooth(129, 129) { $0 == 64 && $1 == 64 ? 10000 : 0 }, to = smooth(129, 129) { _, _ in 0 }
        run { MPSImageGaussianBlur(device: device, sigma: sigma).encode(commandBuffer: $0, sourceTexture: from, destinationTexture: to) }
        out["blur \(sigma)"] = smoothRow(to, 64)
    }
    return out
}
func lookup() -> Section {
    var out = Section()
    func apply(_ name: String, _ f: MPSUnaryImageKernel, _ from: any MTLTexture, _ w: Int, _ h: Int) { let to = texture(w, h) { _, _ in 0 }; run { f.encode(commandBuffer: $0, sourceTexture: from, destinationTexture: to) }; out[name] = whole(to); save(out) }
    let ramp = texture(7, 5) { x, y in Float((x * 7 + y * y * 5) % 11) / 10 }
    apply("row sum", MPSImageReduceRowSum(device: device), ramp, 1, 5); apply("column mean", MPSImageReduceColumnMean(device: device), ramp, 7, 1)
    apply("distance", MPSImageEuclideanDistanceTransform(device: device), texture(9, 7) { ($0, $1) == (2, 3) || ($0, $1) == (8, 0) ? 1 : 0 }, 9, 7)
    apply("distance, nothing there", MPSImageEuclideanDistanceTransform(device: device), texture(3, 3) { _, _ in 0 }, 3, 3)
    let canny = MPSImageCanny(device: device), square = texture(24, 24) { (6..<18).contains($0) && (6..<18).contains($1) ? 1 : 0 }
    out["canny settings"] = [Double(canny.sigma), Double(canny.lowThreshold), Double(canny.highThreshold), canny.useFastMode ? 1 : 0, Double(canny.edgeMode.rawValue)] + (0..<3).map { Double(canny.colorTransform[$0]) }
    for fast in [true, false] { canny.useFastMode = fast; apply("canny, fast \(fast)", canny, square, 24, 24) }
    let guide = texture(9, 9) { x, y in Float((x * 3 + y * 5) % 7) / 7 }, mask = texture(9, 9) { x, y in Float((x * x + y * 2) % 5) / 5 }, a = texture(9, 9) { _, _ in 0 }, b = texture(9, 9) { _, _ in 0 }, guided = MPSImageGuidedFilter(device: device, kernelDiameter: 3)
    out["guided settings"] = [Double(guided.epsilon), Double(guided.reconstructScale), Double(guided.reconstructOffset)]; guided.epsilon = 0.01
    run { guided.encodeRegression(commandBuffer: $0, source: mask, guidance: guide, weights: nil, destinationCoefficientsA: a, destinationCoefficientsB: b) }
    out["guided slopes"] = whole(a); out["guided heights"] = whole(b)
    return out
}
func matrices() -> Section {
    var out = Section()
    func make(_ rows: Int, _ columns: Int, _ v: [Float] = [], _ type: MPSDataType = .float32) -> MPSMatrix {
        let bytes = MPSMatrixDescriptor.rowBytes(forColumns: columns, dataType: type), m = MPSMatrix(device: device, descriptor: MPSMatrixDescriptor(rows: rows, columns: columns, rowBytes: bytes, dataType: type))
        for i in v.indices { m.data.contents().storeBytes(of: v[i], toByteOffset: i / columns * bytes + i % columns * 4, as: Float.self) }
        return m
    }
    func floats(_ m: MPSMatrix) -> [Double] { (0..<m.rows * m.columns).map { Double(m.data.contents().load(fromByteOffset: $0 / m.columns * m.rowBytes + $0 % m.columns * 4, as: Float.self)) } }
    func wholes(_ m: MPSMatrix) -> [Double] { (0..<m.rows * m.columns).map { Double(m.data.contents().load(fromByteOffset: $0 / m.columns * m.rowBytes + $0 % m.columns * 4, as: UInt32.self)) } }
    let a = make(3, 3, [2, 1, 1, 4, 3, 3, 8, 7, 9]), lu = make(3, 3), pivots = make(1, 3, [], .uInt32), info = device.makeBuffer(length: 4, options: .storageModeShared)!
    run { MPSMatrixDecompositionLU(device: device, rows: 3, columns: 3).encode(commandBuffer: $0, sourceMatrix: a, resultMatrix: lu, pivotIndices: pivots, info: info) }
    out["lu"] = floats(lu); out["lu pivots"] = wholes(pivots); out["lu status"] = [Double(info.contents().load(as: Int32.self))]
    let s = make(3, 3, [4, 12, -16, 12, 37, -43, -16, -43, 98])
    for lower in [true, false] { let l = make(3, 3); run { MPSMatrixDecompositionCholesky(device: device, lower: lower, order: 3).encode(commandBuffer: $0, sourceMatrix: s, resultMatrix: l, status: info) }; out["cholesky, lower \(lower)"] = floats(l) }
    let index = make(2, 2, [], .uInt32), best = make(2, 2); run { MPSMatrixFindTopK(device: device, numberOfTopKValues: 2).encode(commandBuffer: $0, inputMatrix: make(2, 4, [3, 9, 1, 7, 5, 5, 8, 0]), resultIndexMatrix: index, resultValueMatrix: best) }
    out["top"] = floats(best); out["top places"] = wholes(index); save(out)
    for seed in [0, 5] {
        let p = make(1, 16, [], .uInt32), q = make(1, 16, [], .uInt32), r = make(1, 16), t = make(1, 16)
        let normal = MPSMatrixRandomDistributionDescriptor.normalDistributionDescriptor(withMean: 0, standardDeviation: 1), even = MPSMatrixRandomDistributionDescriptor.uniformDistributionDescriptor(withMinimum: 0, maximum: 1)
        run {
            MPSMatrixRandomPhilox(device: device, destinationDataType: .uInt32, seed: seed).encode(commandBuffer: $0, destinationMatrix: p); MPSMatrixRandomMTGP32(device: device, destinationDataType: .uInt32, seed: seed).encode(commandBuffer: $0, destinationMatrix: q)
            MPSMatrixRandomPhilox(device: device, destinationDataType: .float32, seed: seed, distributionDescriptor: even).encode(commandBuffer: $0, destinationMatrix: r); MPSMatrixRandomPhilox(device: device, destinationDataType: .float32, seed: seed, distributionDescriptor: normal).encode(commandBuffer: $0, destinationMatrix: t)
        }
        out["philox \(seed)"] = wholes(p); out["mtgp32 \(seed)"] = wholes(q); out["philox \(seed), even"] = floats(r); out["philox \(seed), normal"] = floats(t); save(out)
    }
    return out
}
/// Every point, normal, texture coordinate and triangle of small shapes
func shapes() -> Section {
    var out = Section()
    let a = MTKMeshBufferAllocator(device: device)
    func add(_ name: String, _ m: MDLMesh) {
        let v = m.vertexAttributeData(forAttributeNamed: MDLVertexAttributePosition, as: .float3)!
        out[name + ", points"] = (0..<m.vertexCount).flatMap { i in (0..<3).map { Double((v.dataStart + i * v.stride).loadUnaligned(fromByteOffset: $0 * 4, as: Float.self)) } }
        if let v = m.vertexAttributeData(forAttributeNamed: MDLVertexAttributeNormal, as: .float3) { out[name + ", normals"] = (0..<m.vertexCount).flatMap { i in (0..<3).map { Double((v.dataStart + i * v.stride).loadUnaligned(fromByteOffset: $0 * 4, as: Float.self)) } } }
        if let v = m.vertexAttributeData(forAttributeNamed: MDLVertexAttributeTextureCoordinate, as: .float2) { out[name + ", places in a picture"] = (0..<m.vertexCount).flatMap { i in (0..<2).map { Double((v.dataStart + i * v.stride).loadUnaligned(fromByteOffset: $0 * 4, as: Float.self)) } } }
        for (k, s) in (m.submeshes as! [MDLSubmesh]).enumerated() {
            let map = s.indexBuffer(asIndexType: .uInt32).map(), p = map.bytes
            out["\(name), triangles \(k)"] = withExtendedLifetime(map) { (0..<s.indexCount).map { Double(p.loadUnaligned(fromByteOffset: $0 * 4, as: UInt32.self)) } }
        }
        save(out)
    }
    add("box", MDLMesh(boxWithExtent: [2, 4, 6], segments: [1, 1, 2], inwardNormals: false, geometryType: .triangles, allocator: a)); add("sphere", MDLMesh(sphereWithExtent: [2, 4, 6], segments: [4, 3], inwardNormals: false, geometryType: .triangles, allocator: a))
    add("cylinder", MDLMesh(cylinderWithExtent: [2, 4, 6], segments: [4, 2], inwardNormals: false, topCap: true, bottomCap: true, geometryType: .triangles, allocator: a)); add("cylinder, open", MDLMesh(cylinderWithExtent: [2, 4, 6], segments: [4, 2], inwardNormals: false, topCap: false, bottomCap: false, geometryType: .triangles, allocator: a))
    add("cone", MDLMesh(coneWithExtent: [2, 4, 6], segments: [4, 2], inwardNormals: false, cap: true, geometryType: .triangles, allocator: a)); add("capsule", MDLMesh(capsuleWithExtent: [2, 6, 2], cylinderSegments: [4, 2], hemisphereSegments: 2, inwardNormals: false, geometryType: .triangles, allocator: a))
    add("hemisphere", MDLMesh(hemisphereWithExtent: [2, 4, 6], segments: [4, 2], inwardNormals: false, cap: true, geometryType: .triangles, allocator: a)); add("icosahedron", MDLMesh(icosahedronWithExtent: [2, 2, 2], inwardNormals: false, geometryType: .triangles, allocator: a))
    // Seen from the inside, other counts, and a sheet
    add("box, inside", MDLMesh(boxWithExtent: [2, 4, 6], segments: [2, 3, 1], inwardNormals: true, geometryType: .triangles, allocator: a)); add("sphere, inside", MDLMesh(sphereWithExtent: [2, 4, 6], segments: [3, 4], inwardNormals: true, geometryType: .triangles, allocator: a))
    add("cylinder, inside", MDLMesh(cylinderWithExtent: [2, 4, 6], segments: [3, 1], inwardNormals: true, topCap: true, bottomCap: false, geometryType: .triangles, allocator: a)); add("cone, inside", MDLMesh(coneWithExtent: [2, 4, 6], segments: [3, 1], inwardNormals: true, cap: false, geometryType: .triangles, allocator: a))
    add("capsule, inside", MDLMesh(capsuleWithExtent: [2, 6, 2], cylinderSegments: [3, 1], hemisphereSegments: 3, inwardNormals: true, geometryType: .triangles, allocator: a)); add("hemisphere, open", MDLMesh(hemisphereWithExtent: [2, 4, 6], segments: [3, 3], inwardNormals: false, cap: false, geometryType: .triangles, allocator: a))
    add("sheet", MDLMesh(planeWithExtent: [2, 4, 0], segments: [2, 3], geometryType: .triangles, allocator: a)); add("icosahedron, inside", MDLMesh(icosahedronWithExtent: [2, 2, 2], inwardNormals: true, geometryType: .triangles, allocator: a))
    // What the sizes above leave open: they give the same share to a side and to its caps
    for (name, e) in [("round", SIMD3<Float>(1, 5, 1)), ("flat", [3, 1, 2])] {
        add("cone, \(name)", MDLMesh(coneWithExtent: e, segments: [3, 3], inwardNormals: false, cap: false, geometryType: .triangles, allocator: a)); add("cylinder, \(name)", MDLMesh(cylinderWithExtent: e, segments: [3, 1], inwardNormals: false, topCap: true, bottomCap: true, geometryType: .triangles, allocator: a))
        add("capsule, \(name)", MDLMesh(capsuleWithExtent: e, cylinderSegments: [3, 1], hemisphereSegments: 2, inwardNormals: false, geometryType: .triangles, allocator: a))
    }
    for cap in [false, true] { for h in [2, 3, 4] { add("hemisphere, \(h) rows, cap \(cap)", MDLMesh(hemisphereWithExtent: [1, 1, 1], segments: [3, UInt32(h)], inwardNormals: false, cap: cap, geometryType: .triangles, allocator: a)) } }
    add("floor", MDLMesh(planeWithExtent: [2, 0, 4], segments: [2, 1], geometryType: .triangles, allocator: a)); add("wall", MDLMesh(planeWithExtent: [0, 2, 4], segments: [2, 1], geometryType: .triangles, allocator: a)); add("one side", MDLMesh.newPlane(withDimensions: [2, 4], segments: [1, 2], geometryType: .triangles, allocator: a))
    for (name, g) in [("quads", MDLGeometryType.quads), ("lines", .lines)] {
        add("box, \(name)", MDLMesh(boxWithExtent: [1, 1, 1], segments: [1, 1, 1], inwardNormals: false, geometryType: g, allocator: a)); add("sheet, \(name)", MDLMesh(planeWithExtent: [1, 1, 0], segments: [2, 1], geometryType: g, allocator: a))
    }
    add("sphere, lines", MDLMesh(sphereWithExtent: [1, 1, 1], segments: [3, 2], inwardNormals: false, geometryType: .lines, allocator: a))  // no quads: Model I/O stops the app
    for (name, g) in [("lines", MDLGeometryType.lines), ("quads", .quads)] { add("cylinder, \(name)", MDLMesh(cylinderWithExtent: [1, 1, 1], segments: [3, 1], inwardNormals: false, topCap: true, bottomCap: false, geometryType: g, allocator: a)) }
    return out
}

// MARK: The device, memory and other frameworks

func about() -> Section {
    func b(_ v: Bool) -> [Double] { [v ? 1 : 0] }
    var out: Section = ["performance shaders": b(MPSSupportsMTLDevice(device)), "rate maps": b(device.supportsRasterizationRateMap(layerCount: 1)), "sparse tile": [Double(device.sparseTileSizeInBytes)],
        "sample places settable": b(device.areProgrammableSamplePositionsSupported), "raster order groups": b(device.areRasterOrderGroupsSupported), "barycentric": b(device.supportsShaderBarycentricCoordinates), "32-bit filtering": b(device.supports32BitFloatFiltering),
        "32-bit samples": b(device.supports32BitMSAA), "query lod": b(device.supportsQueryTextureLOD), "raytracing": b(device.supportsRaytracing), "function pointers": b(device.supportsFunctionPointers), "dynamic libraries": b(device.supportsDynamicLibraries),
        "bc textures": b(device.supportsBCTextureCompression), "argument buffers": [Double(device.argumentBuffersSupport.rawValue)], "read write textures": [Double(device.readWriteTextureSupport.rawValue)], "unified memory": b(device.hasUnifiedMemory),
        "threads per threadgroup": [device.maxThreadsPerThreadgroup.width, device.maxThreadsPerThreadgroup.height, device.maxThreadsPerThreadgroup.depth].map(Double.init), "threadgroup memory": [Double(device.maxThreadgroupMemoryLength)], "longest buffer": [Double(device.maxBufferLength)]]
    for n in [1, 2, 4, 8] { out["\(n) samples"] = b(device.supportsTextureSampleCount(n)); if device.supportsTextureSampleCount(n) { out["places of \(n) samples"] = device.getDefaultSamplePositions(sampleCount: n).flatMap { [Double($0.x), Double($0.y)] } } }
    for (name, f) in [("apple1", MTLGPUFamily.apple1), ("apple2", .apple2), ("apple3", .apple3), ("apple4", .apple4), ("apple5", .apple5), ("apple6", .apple6), ("apple7", .apple7), ("apple8", .apple8), ("common1", .common1), ("common2", .common2), ("common3", .common3), ("metal3", .metal3)] { out["family " + name] = b(device.supportsFamily(f)) }
    for (name, f) in [("rgba8", MTLPixelFormat.rgba8Unorm), ("r8", .r8Unorm), ("rgba32", .rgba32Float)] { out["alignment " + name] = [Double(device.minimumLinearTextureAlignment(for: f)), Double(device.minimumTextureBufferAlignment(for: f))] }
    return out
}
func memory() -> Section {
    var out = Section()
    for h in [1, 2, 3, 8, 9, 16, 17, 100] { var b: CVPixelBuffer?; CVPixelBufferCreate(nil, 64, h, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, nil, &b); if let b { out["420f, 64 x \(h)"] = [Double(CVPixelBufferGetBytesPerRow(b)), Double(CVPixelBufferGetDataSize(b))] } }
    for w in [1, 5, 17, 100, 393, 1000] {
        let s = IOSurface(properties: [.width: w, .height: 3, .bytesPerElement: 4, .pixelFormat: kCVPixelFormatType_32BGRA])!; out["surface \(w)"] = [Double(s.bytesPerRow), Double(s.allocationSize), Double(s.planeCount)]
        for (kind, format) in [("bgra", kCVPixelFormatType_32BGRA), ("420f", kCVPixelFormatType_420YpCbCr8BiPlanarFullRange), ("gray", kCVPixelFormatType_OneComponent8)] { for shared in [false, true] {
            var b: CVPixelBuffer?
            CVPixelBufferCreate(nil, w, 3, format, shared ? [kCVPixelBufferIOSurfacePropertiesKey: [String: Any]()] as CFDictionary : nil, &b)
            guard let b else { continue }
            out["buffer \(kind) \(w)" + (shared ? " on a surface" : "")] = [Double(CVPixelBufferGetBytesPerRow(b)), Double(CVPixelBufferGetDataSize(b))] + (0..<CVPixelBufferGetPlaneCount(b)).map { Double(CVPixelBufferGetBytesPerRowOfPlane(b, $0)) }
        } }
    }
    out["alignment"] = [kIOSurfaceBytesPerRow, kIOSurfaceAllocSize, kIOSurfacePlaneOffset, kIOSurfaceWidth].map { Double(IOSurfaceGetPropertyAlignment($0)) }
    out["largest"] = [kIOSurfaceBytesPerRow, kIOSurfaceWidth, kIOSurfaceHeight].map { Double(IOSurfaceGetPropertyMaximum($0)) }
    return out
}
func pictures() -> Section {
    // Rows of a texture are 1, 2 and 3. Which one does Core Image draw first?
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: 1, height: 3, mipmapped: false); d.usage = [.shaderRead, .shaderWrite]
    let t = device.makeTexture(descriptor: d)!, context = CIContext(mtlDevice: device, options: [.workingColorSpace: NSNull(), .outputColorSpace: NSNull()])
    var bytes: [UInt8] = [10, 0, 0, 255, 20, 0, 0, 255, 30, 0, 0, 255]; t.replace(region: MTLRegionMake2D(0, 0, 1, 3), mipmapLevel: 0, withBytes: &bytes, bytesPerRow: 4)
    let picture = CIImage(mtlTexture: t, options: [.colorSpace: NSNull()])!
    var out = Section(), back = [UInt8](repeating: 0, count: 12)
    context.render(picture, toBitmap: &back, rowBytes: 4, bounds: picture.extent, format: .RGBA8, colorSpace: nil); out["texture to bitmap"] = stride(from: 0, to: 12, by: 4).map { Double(back[$0]) }
    let u = device.makeTexture(descriptor: d)!; run { context.render(picture, to: u, commandBuffer: $0, bounds: picture.extent, colorSpace: CGColorSpaceCreateDeviceRGB()) }
    u.getBytes(&back, bytesPerRow: 4, from: MTLRegionMake2D(0, 0, 1, 3), mipmapLevel: 0); out["texture to texture"] = stride(from: 0, to: 12, by: 4).map { Double(back[$0]) }
    return out
}
func models() -> Section {
    var out = Section()
    let a = MTKMeshBufferAllocator(device: device)
    func add(_ name: String, _ m: MDLMesh) {
        let b = m.boundingBox; out[name] = [Double(m.vertexCount), Double((m.submeshes?.firstObject as? MDLSubmesh)?.indexCount ?? 0)] + [b.minBounds.x, b.minBounds.y, b.minBounds.z, b.maxBounds.x, b.maxBounds.y, b.maxBounds.z].map(Double.init)
    }
    add("box", MDLMesh(boxWithExtent: [2, 4, 6], segments: [1, 2, 3], inwardNormals: false, geometryType: .triangles, allocator: a)); add("sphere", MDLMesh(sphereWithExtent: [2, 4, 6], segments: [8, 6], inwardNormals: false, geometryType: .triangles, allocator: a))
    add("plane", MDLMesh(planeWithExtent: [2, 4, 0], segments: [2, 3], geometryType: .triangles, allocator: a)); add("cylinder", MDLMesh(cylinderWithExtent: [2, 4, 6], segments: [8, 3], inwardNormals: false, topCap: true, bottomCap: true, geometryType: .triangles, allocator: a))
    add("cone", MDLMesh(coneWithExtent: [2, 4, 6], segments: [8, 3], inwardNormals: false, cap: true, geometryType: .triangles, allocator: a)); add("capsule", MDLMesh(capsuleWithExtent: [2, 6, 2], cylinderSegments: [8, 3], hemisphereSegments: 4, inwardNormals: false, geometryType: .triangles, allocator: a))
    return out
}

// MARK: More of a network's kernels

/// The picture that most of these start from: 3 wide, 2 high, 2 channels
let small: [Float] = [1, -1, 2, 5, 3, 0, 4, 4, 0, 2, 8, 6]
func start() -> MPSImage { image(3, 2, 2) { small[($1 * 3 + $0) * 2 + $2] } }
func result(_ body: (any MTLCommandBuffer) -> MPSImage) -> [Double] { var r: MPSImage!; run { r = body($0) }; return [Double(r.featureChannels), Double(r.numberOfImages)] + numbers(r) }
func folding() -> Section {
    var out = Section()
    let all: [(String, MPSNNReduceUnary)] = [("row min", MPSNNReduceRowMin(device: device)), ("row max", MPSNNReduceRowMax(device: device)), ("row mean", MPSNNReduceRowMean(device: device)), ("row sum", MPSNNReduceRowSum(device: device)),
        ("column min", MPSNNReduceColumnMin(device: device)), ("column max", MPSNNReduceColumnMax(device: device)), ("column mean", MPSNNReduceColumnMean(device: device)), ("column sum", MPSNNReduceColumnSum(device: device)),
        ("channels min", MPSNNReduceFeatureChannelsMin(device: device)), ("channels max", MPSNNReduceFeatureChannelsMax(device: device)), ("channels mean", MPSNNReduceFeatureChannelsMean(device: device)), ("channels sum", MPSNNReduceFeatureChannelsSum(device: device)),
        ("channels where min", MPSNNReduceFeatureChannelsArgumentMin(device: device)), ("channels where max", MPSNNReduceFeatureChannelsArgumentMax(device: device))]
    for (name, k) in all {
        k.destinationImageAllocator = MPSImage.defaultAllocator()
        out[name] = result { k.encode(commandBuffer: $0, sourceImage: start()) }
        let six = image(2, 2, 6) { x, y, c in Float((x * 5 + y * 3 + c * 7) % 11) - 4 }
        out[name + ", six channels"] = result { k.encode(commandBuffer: $0, sourceImage: six) }; save(out)
    }
    return out
}
func foldingPart() -> Section {
    var out = Section()
    for (name, k) in [("row", MPSNNReduceRowSum(device: device) as MPSNNReduceUnary), ("column", MPSNNReduceColumnSum(device: device)), ("channels", MPSNNReduceFeatureChannelsSum(device: device))] {
        k.destinationImageAllocator = MPSImage.defaultAllocator(); k.clipRectSource = MTLRegion(origin: MTLOrigin(x: 1, y: 1, z: 0), size: MTLSize(width: 2, height: 1, depth: 1))
        out[name] = result { k.encode(commandBuffer: $0, sourceImage: start()) }; save(out)
    }
    return out
}
func padding(_ edge: MPSImageEdgeMode) -> Section {
    var out = Section(); let from = image(3, 2) { x, y, _ in Float(1 + x + y * 3) }
    for n in [1, 2] {
        let k = MPSNNPad(device: device, paddingSizeBefore: MPSImageCoordinate(x: n, y: 0, channel: 0), paddingSizeAfter: MPSImageCoordinate(x: 1, y: n, channel: 0))
        k.edgeMode = edge; k.fillValue = 9; k.destinationImageAllocator = MPSImage.defaultAllocator()
        out["\(n)"] = result { k.encode(commandBuffer: $0, sourceImage: from) }; save(out)
    }
    let k = MPSNNPad(device: device, paddingSizeBefore: MPSImageCoordinate(x: 0, y: 0, channel: 4), paddingSizeAfter: MPSImageCoordinate(x: 0, y: 0, channel: 4))
    k.edgeMode = edge; k.fillValue = 9; k.destinationImageAllocator = MPSImage.defaultAllocator()
    out["channels"] = result { k.encode(commandBuffer: $0, sourceImage: image(1, 1, 4) { Float($2 + 1) }) }
    return out
}
func reshaping() -> Section {
    var out = Section(); let k = MPSNNReshape(device: device); k.destinationImageAllocator = MPSImage.defaultAllocator()
    for (w, h, c) in [(1, 3, 4), (6, 2, 1), (1, 1, 12), (2, 3, 2)] { out["\(w) x \(h) x \(c)"] = result { k.encode(commandBuffer: $0, sourceImage: start(), reshapedWidth: w, reshapedHeight: h, reshapedFeatureChannels: c) }; save(out) }
    return out
}
func resizing() -> Section {
    var out = Section(); let from = image(4, 3) { x, y, _ in Float(x * x + y * 10) }
    for align in [false, true] { for (w, h) in [(8, 6), (7, 5), (2, 2), (3, 7), (1, 1)] where !align || w > 1 {  // Apple's one pixel with aligned corners is not a number
        let k = MPSNNResizeBilinear(device: device, resizeWidth: w, resizeHeight: h, alignCorners: align); k.destinationImageAllocator = MPSImage.defaultAllocator()
        out["\(w) x \(h), corners \(align)"] = result { k.encode(commandBuffer: $0, sourceImage: from) }; save(out)
    } }
    return out
}
func regions() -> Section {
    var out = Section(); let from = image(5, 3) { x, y, _ in Float(x * x + y * 100) }
    for (name, x, y, w, h) in [("all", 0.0, 0.0, 1.0, 1.0), ("part", 0.25, 0.5, 0.5, 0.5), ("in pixels", 1, 1, 3, 1), ("outside", -0.5, 0, 2, 1)] {
        let r = [MPSRegion(origin: MPSOrigin(x: x, y: y, z: 0), size: MPSSize(width: w, height: h, depth: 1))]
        for (rw, rh) in [(3, 2), (5, 3)] {
            let k = MPSNNCropAndResizeBilinear(device: device, resizeWidth: rw, resizeHeight: rh, numberOfRegions: 1, regions: r), to = image(rw, rh)
            run { k.encode(commandBuffer: $0, sourceImage: from, destinationImage: to) }; out["\(name), \(rw) x \(rh)"] = numbers(to); save(out)
        }
    }
    return out
}
func comparing() -> Section {
    var out = Section(); let a = image(5, 1) { x, _, _ in [0, 1, 2, 1.05, 0.9][x] }, one = image(5, 1) { _, _, _ in 1 }
    for (name, t) in [("equal", MPSNNComparisonType.equal), ("not equal", .notEqual), ("less", .less), ("less or equal", .lessOrEqual), ("greater", .greater), ("greater or equal", .greaterOrEqual)] { for near: Float in [0, 0.07] {
        let k = MPSNNCompare(device: device), to = image(5, 1); k.comparisonType = t; k.threshold = near
        run { k.encode(commandBuffer: $0, primaryImage: a, secondaryImage: one, destinationImage: to) }; out["\(name), \(near)"] = numbers(to); save(out)
    } }
    return out
}
func gram() -> Section {
    let k = MPSNNGramMatrixCalculation(device: device, alpha: 0.5); k.destinationImageAllocator = MPSImage.defaultAllocator()
    return ["two channels": result { k.encode(commandBuffer: $0, sourceImage: start()) }, "six": result { k.encode(commandBuffer: $0, sourceImage: image(3, 2, 6) { Float($0 + 2 * $1 - $2) }) }]
}
final class Groups: NSObject, MPSCNNGroupNormalizationDataSource {
    let numberOfFeatureChannels = 8, two = UnsafeMutablePointer<Float>.allocate(capacity: 8), one = UnsafeMutablePointer<Float>.allocate(capacity: 8); var numberOfGroups: Int
    init(_ n: Int) { numberOfGroups = n; for i in 0..<8 { two[i] = Float(2 + i); one[i] = 1 } }
    required init?(coder: NSCoder) { nil }
    func gamma() -> UnsafeMutablePointer<Float>? { two }
    func beta() -> UnsafeMutablePointer<Float>? { one }
    func label() -> String? { "groups" }
    func copy(with zone: NSZone? = nil) -> Any { self }
}
func groups() -> Section {
    var out = Section(); let from = image(3, 2, 8) { Float(($0 * 7 + $1 * 5 + $2 * 3) % 13) }
    for n in [1, 2, 4] { let k = MPSCNNGroupNormalization(device: device, dataSource: Groups(n)), to = image(3, 2, 8); run { k.encode(commandBuffer: $0, sourceImage: from, destinationImage: to) }; out["\(n)"] = numbers(to); save(out) }
    return out
}
func grid() -> Section {
    var out = Section(); let from = image(4, 3) { x, y, _ in Float(x * x + y * 10) }
    for whole in [false, true] { for (name, f) in [("nothing", { _, _, _ in 0 } as (Int, Int, Int) -> Float), ("half", { _, _, _ in 0.5 }), ("one to the right", { $2 == 0 ? 1 : 0 }), ("place", { $2 == 0 ? Float($0) : Float($1) })] {
        let k = MPSNNGridSample(device: device), to = image(4, 3); k.useGridValueAsInputCoordinate = whole
        run { k.encode(commandBuffer: $0, primaryImage: from, secondaryImage: image(4, 3, 2, f), destinationImage: to) }; out["\(name), \(whole)"] = numbers(to); save(out)
    } }
    return out
}
func weighted() -> Section {
    var out = Section(); let from = image(2, 2, 4) { Float(1 + $0 + $1 * 2 + $2 * 4) }, w = image(2, 2, 4) { $2 == 1 ? 0 : Float($0 + $1 + $2) }
    for (name, k) in [("mean", MPSNNReduceFeatureChannelsAndWeightsMean(device: device) as MPSNNReduceBinary), ("sum", MPSNNReduceFeatureChannelsAndWeightsSum(device: device)), ("sum by weights", MPSNNReduceFeatureChannelsAndWeightsSum(device: device, doWeightedSumByNonZeroWeights: true))] {
        k.destinationImageAllocator = MPSImage.defaultAllocator(); out[name] = result { k.encode(commandBuffer: $0, primaryImage: from, secondaryImage: w) }; save(out)
    }
    return out
}
func defaults() -> Section {
    let i = MPSNNImageNode(handle: nil), e = MPSCNNNeuronExponentialNode(source: i), l = MPSCNNNeuronLogarithmNode(source: i), p = MPSCNNNeuronPowerNode(source: i), s = MPSCNNSpatialNormalizationNode(source: i), c = MPSCNNLocalContrastNormalizationNode(source: i), d = MPSCNNDropoutNode(source: i), pool = MPSCNNDilatedPoolingMaxNode(source: i, filterSize: 3)
    let m = MPSNDArrayMatrixMultiplication(device: device, sourceCount: 2), g = MPSNDArrayGather(device: device), t = MPSNDArrayStridedSlice(device: device).strides.dimensions, compare = MPSNNCompare(device: device)
    return ["exponential": [e.a, e.b, e.c].map(Double.init), "logarithm": [l.a, l.b, l.c].map(Double.init), "power": [p.a, p.b, p.c].map(Double.init), "spatial": [Double(s.kernelWidth), Double(s.kernelHeight), Double(s.alpha), Double(s.beta), Double(s.delta)],
            "contrast": [Double(c.kernelWidth), Double(c.kernelHeight)] + [c.alpha, c.beta, c.delta, c.p0, c.pm, c.ps].map(Double.init), "dropout": [Double(d.keepProbability), Double(d.seed), Double(d.maskStrideInPixels.width), Double(d.maskStrideInPixels.depth)], "dilated": [Double(pool.dilationRateX), Double(pool.dilationRateY)],
            "matrices": [m.alpha, m.beta], "gather": [Double(g.axis)], "strides": [Double(t.0), Double(t.1), Double(t.15)], "compare": [Double(compare.comparisonType.rawValue), Double(compare.threshold)]]
}

// MARK: Arrays

func array(_ shape: [Int], _ type: MPSDataType = .float32, _ value: (Int) -> Int = { $0 + 1 }) -> MPSNDArray {
    let a = MPSNDArray(device: device, descriptor: MPSNDArrayDescriptor(dataType: type, shape: shape.map { NSNumber(value: $0) })), n = shape.reduce(1, *)
    if type == .int32 { var v = (0..<n).map { Int32(value($0)) }; a.writeBytes(&v, strideBytes: nil) } else { var v = (0..<n).map { Float(value($0)) }; a.writeBytes(&v, strideBytes: nil) }
    return a
}
/// The number of dimensions, their lengths from 0 on, and what is inside
func numbers(_ a: MPSNDArray?) -> [Double] {
    guard let a else { return [-1] }
    let sizes = (0..<a.numberOfDimensions).map { a.length(ofDimension: $0) }; var v = [Float](repeating: 0, count: sizes.reduce(1, *)); a.readBytes(&v, strideBytes: nil)
    return [Double(sizes.count)] + sizes.map(Double.init) + v.map(Double.init)
}
func arrays() -> Section {
    var out = Section(); let a = array([2, 3, 4])
    out["whole"] = numbers(a); out["shape"] = a.descriptor().getShape().map(\.doubleValue); out["scalar"] = numbers(MPSNDArray(device: device, scalar: 2.5)); out["beyond"] = [Double(a.length(ofDimension: 7))]
    for (name, change) in [("turned", { $0.transposeDimension(0, withDimension: 1) }), ("cut", { $0.sliceDimension(0, withSubrange: MPSDimensionSlice(start: 1, length: 2)) }),
        ("cut, then turned", { $0.sliceDimension(0, withSubrange: MPSDimensionSlice(start: 1, length: 2)); $0.transposeDimension(0, withDimension: 1) }),
        ("turned, then cut", { $0.transposeDimension(0, withDimension: 1); $0.sliceDimension(0, withSubrange: MPSDimensionSlice(start: 1, length: 2)) }),
        ("cut twice", { $0.sliceDimension(0, withSubrange: MPSDimensionSlice(start: 1, length: 3)); $0.sliceDimension(0, withSubrange: MPSDimensionSlice(start: 1, length: 1)) }),
        ("turned twice", { $0.transposeDimension(0, withDimension: 1); $0.transposeDimension(1, withDimension: 2) })] as [(String, (MPSNDArrayDescriptor) -> Void)] {
        let d = a.descriptor(); change(d); let order = d.dimensionOrder()
        out[name + ", description"] = d.getShape().map(\.doubleValue) + (0..<3).map { Double(order[$0]) } + (0..<3).flatMap { let r = d.sliceRange(forDimension: $0); return [Double(r.start), Double(r.length)] }; save(out)
        out[name] = numbers(a.arrayView(with: d)); save(out)
    }
    return out
}
func arrayShapes() -> Section {
    var out = Section(); let odd = array([2, 3]), even = array([2, 4]), k = MPSNDArrayIdentity(device: device)
    for (name, a, shape) in [("odd rows", odd, [3, 2]), ("even rows", even, [4, 2]), ("odd, one line", odd, [6]), ("even, three", even, [2, 2, 2])] {
        run { out[name + ", kernel"] = [k.reshape(with: $0, sourceArray: a, shape: shape.map { NSNumber(value: $0) }, destinationArray: nil) == nil ? 0 : 1] }
        var r: MPSNDArray?; run { r = k.reshape(with: $0, sourceArray: a, shape: shape.map { NSNumber(value: $0) }, destinationArray: nil) }; out[name] = numbers(r); save(out)
    }
    return out
}
func arrayMemory() -> Section {
    var out = Section()
    for (name, type) in [("float32", MPSDataType.float32), ("float16", .float16), ("uInt8", .uInt8)] { for shape in [[1], [3], [2, 3], [2, 4], [5, 17]] { for tight in [false, true] {
        let d = MPSNDArrayDescriptor(dataType: type, shape: shape.map { NSNumber(value: $0) }); d.preferPackedRows = tight; out["\(name) \(shape), packed \(tight)"] = [Double(MPSNDArray(device: device, descriptor: d).resourceSize())]
    } } }
    return out
}
func arrayBuffer() -> Section {
    var out = Section(); let b = device.makeBuffer(length: 1024, options: .storageModeShared)!; for i in 0..<256 { b.contents().storeBytes(of: Float(i), toByteOffset: i * 4, as: Float.self) }
    for tight in [true, false] { let d = MPSNDArrayDescriptor(dataType: .float32, shape: [2, 3]); d.preferPackedRows = tight; out["packed \(tight)"] = numbers(MPSNDArray(buffer: b, offset: 0, descriptor: d)); save(out) }
    return out
}
func arrayMath() -> Section {
    var out = Section(); let a = array([2, 3]), b = array([3, 2]), m = MPSNDArrayMatrixMultiplication(device: device, sourceCount: 2); m.destinationArrayAllocator = MPSNDArray.defaultAllocator()
    func add(_ name: String, _ body: (any MTLCommandBuffer) -> MPSNDArray) { var r: MPSNDArray!; run { r = body($0) }; out[name] = numbers(r); save(out) }
    add("matrices") { m.encode(to: $0, sourceArrays: [a, b]) }; add("several") { m.encode(to: $0, sourceArrays: [array([2, 2, 3]), array([2, 3, 2])]) }; add("one repeated") { m.encode(to: $0, sourceArrays: [array([2, 2, 3]), b]) }
    let s = MPSNDArrayStridedSlice(device: device); s.destinationArrayAllocator = MPSNDArray.defaultAllocator(); s.strides.dimensions = (2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1); add("every second") { s.encode(to: $0, sourceArray: array([2, 5])) }
    let g = MPSNDArrayGather(device: device); g.destinationArrayAllocator = MPSNDArray.defaultAllocator(); for axis in [0, 1] { g.axis = axis; add("gather, axis \(axis)") { g.encode(to: $0, primarySourceArray: array([2, 3, 4]), secondarySourceArray: array([2], .int32) { 1 - $0 }) } }
    return out
}
func arraySums() -> Section {
    let m = MPSNDArrayMatrixMultiplication(device: device, sourceCount: 3); m.destinationArrayAllocator = MPSNDArray.defaultAllocator(); m.alpha = 2; m.beta = 10; var r: MPSNDArray!
    run { r = m.encode(to: $0, sourceArrays: [array([2, 3]), array([3, 2]), array([2, 2])]) }; return ["and a third": numbers(r)]
}

// MARK: Graphs

/// Collects results of small graphs. Each name also gets an entry with its shape.
final class Graphs {
    var out = Section(), tried: [String] = []
    let list = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("tried.txt")
    /// With -resume, a section goes on after the entry that stopped the app.
    init() {
        guard UserDefaults.standard.bool(forKey: "resume") else { return }
        tried = ((try? String(contentsOf: list, encoding: .utf8)) ?? "").split(separator: "\n").map(String.init)
        out = (try? JSONSerialization.jsonObject(with: Data(contentsOf: file(current)))) as? Section ?? [:]
    }
    func values(_ d: MPSGraphTensorData) -> [Double] {
        let a = d.mpsndarray(), n = d.shape.reduce(1) { $0 * $1.intValue }; guard n > 0 else { return [] }
        switch d.dataType {
        case .float32: var v = [Float](repeating: 0, count: n); a.readBytes(&v, strideBytes: nil); return v.map(clean)
        case .complexFloat32: var v = [Float](repeating: 0, count: n * 2); a.readBytes(&v, strideBytes: nil); return v.map(clean)
        case .int32: var v = [Int32](repeating: 0, count: n); a.readBytes(&v, strideBytes: nil); return v.map(Double.init)
        case .int64: var v = [Int64](repeating: 0, count: n); a.readBytes(&v, strideBytes: nil); return v.map(Double.init)
        default: var v = [UInt8](repeating: 0, count: n); a.readBytes(&v, strideBytes: nil); return v.map(Double.init)
        }
    }
    /// JSON has no infinity and no NaN
    private func clean(_ x: Float) -> Double { x.isFinite ? Double(x) : x.isNaN ? -12345 : x > 0 ? 1e30 : -1e30 }
    func add(_ name: String, _ make: (MPSGraph) -> [MPSGraphTensor?]) {
        guard !tried.contains(name) else { return }
        tried.append(name); try! tried.joined(separator: "\n").write(to: list, atomically: true, encoding: .utf8)
        fed = [:]; let g = MPSGraph(), t = make(g).compactMap { $0 }, r = g.run(feeds: fed, targetTensors: t, targetOperations: nil)
        for (k, one) in t.enumerated() { let d = r[one]!, title = t.count == 1 ? name : "\(name), \(k)"; out[title] = values(d); out[title + ", shape"] = d.shape.map(\.doubleValue) }
        save(out)
    }
    /// The same for numbers that don't come from a graph
    func note(_ name: String, _ make: () -> Section) {
        guard !tried.contains(name) else { return }
        tried.append(name); try! tried.joined(separator: "\n").write(to: list, atomically: true, encoding: .utf8)
        for (k, v) in make() { out[k == "" ? name : "\(name), \(k)"] = v.map { clean(Float($0)) } }
        save(out)
    }
}
/// Apple's simulator can't make constants of some sizes, so some sections feed their numbers.
nonisolated(unsafe) var feeding = false
nonisolated(unsafe) var fed: [MPSGraphTensor: MPSGraphTensorData] = [:]
extension MPSGraph {
    func feed(_ d: Data, _ shape: [Int], _ type: MPSDataType) -> MPSGraphTensor {
        let s = shape.map { NSNumber(value: $0) }, t = placeholder(shape: s, dataType: type, name: nil); fed[t] = MPSGraphTensorData(device: MPSGraphDevice(mtlDevice: device), data: d, shape: s, dataType: type); return t
    }
    func list(_ v: [Float], _ shape: [Int]) -> MPSGraphTensor { feeding ? feed(v.withUnsafeBufferPointer { Data(buffer: $0) }, shape, .float32) : constant(v.withUnsafeBufferPointer { Data(buffer: $0) }, shape: shape.map { NSNumber(value: $0) }, dataType: .float32) }
    func whole(_ v: [Int32], _ shape: [Int]) -> MPSGraphTensor { feeding ? feed(v.withUnsafeBufferPointer { Data(buffer: $0) }, shape, .int32) : constant(v.withUnsafeBufferPointer { Data(buffer: $0) }, shape: shape.map { NSNumber(value: $0) }, dataType: .int32) }
    /// 1, 2, 3 and so on
    func counting(_ shape: [Int]) -> MPSGraphTensor { list((0..<shape.reduce(1, *)).map { Float($0 + 1) }, shape) }
    /// Numbers without an order, between -1 and 1
    func wild(_ shape: [Int], _ seed: Int = 0) -> MPSGraphTensor { list((0..<shape.reduce(1, *)).map { Float((($0 + seed) * 37 + ($0 + seed) * ($0 + seed) * 11) % 101) / 50 - 1 }, shape) }
}
func graphMath() -> Section {
    let c = Graphs()
    c.add("sum of all") { [$0.reductionSum(with: $0.counting([2, 3]), axes: nil, name: nil)] }
    c.add("largest of all") { [$0.reductionMaximum(with: $0.counting([2, 3]), axes: nil, name: nil)] }
    for (n, t) in [("none", MPSGraphLossReductionType.none), ("sum", .sum), ("mean", .mean)] {
        c.add("cross entropy, \(n)") { [$0.softMaxCrossEntropy($0.wild([2, 3, 4]), labels: $0.list((0..<24).map { $0 % 4 == 1 ? 1 : 0 }, [2, 3, 4]), axis: 2, reuctionType: t, name: nil)] }
    }
    return c.out
}
func graphWindows() -> Section {
    let c = Graphs()
    for (n, l) in [("NCHW", MPSGraphTensorNamedDataLayout.NCHW), ("NHWC", .NHWC)] {
        c.add("columns, \(n)") { g in
            let d = MPSGraphImToColOpDescriptor(kernelWidth: 2, kernelHeight: 2, strideInX: 1, strideInY: 1, dilationRateInX: 1, dilationRateInY: 1, dataLayout: l)!
            return [g.imToCol(g.counting(n == "NCHW" ? [1, 2, 3, 4] : [1, 3, 4, 2]), descriptor: d, name: nil)]
        }
    }
    for center in [false, true] { for corners in [false, true] { for (m, mode) in [("nearest", MPSGraphResizeMode.nearest), ("linear", .bilinear)] { for size in [3, 7, 10] {
        c.add("resize \(m) to \(size), centered \(center), corners \(corners)") { [$0.resize($0.wild([1, 5, 5, 1]), size: [NSNumber(value: size), NSNumber(value: size)], mode: mode, centerResult: center, alignCorners: corners, layout: .NHWC, name: nil)] }
    } } } }
    for (n, r) in [("prefer ceil", MPSGraphResizeNearestRoundingMode.roundPreferCeil), ("prefer floor", .roundPreferFloor), ("ceil", .ceil), ("floor", .floor), ("to even", .roundToEven), ("to odd", .roundToOdd)] {
        c.add("nearest, \(n)") { [$0.resizeNearest($0.counting([1, 1, 6, 1]), sizeTensor: $0.whole([1, 4], [2]), nearestRoundingMode: r, centerResult: true, alignCorners: false, layout: .NHWC, name: nil)] }
    }
    c.add("resize with scale and offset") { [$0.resize($0.wild([1, 4, 4, 1]), sizeTensor: $0.whole([6, 6], [2]), scaleOffsetTensor: $0.list([1.5, 1.5, 0.25, 0.25], [4]), mode: .bilinear, layout: .NHWC, name: nil)] }
    for (n, p) in [("constant", MPSGraphPaddingMode.constant), ("reflect", .reflect), ("symmetric", .symmetric), ("clamp", .clampToEdge), ("zero", .zero)] {
        c.add("pad, \(n)") { [$0.padTensor($0.counting([3, 4]), with: p, leftPadding: [1, 2], rightPadding: [2, 1], constantValue: 9, name: nil)] }
    }
    c.add("largest and where") { g in
        let d = MPSGraphPooling4DOpDescriptor(kernelSizes: [1, 1, 2, 2], strides: [1, 1, 2, 2], dilationRates: [1, 1, 1, 1], paddingValues: [0, 0, 0, 0, 0, 0, 0, 0], paddingStyle: .explicit)!; d.returnIndicesMode = .globalFlatten4D; d.returnIndicesDataType = .int32
        return g.maxPooling4DReturnIndices(g.wild([1, 2, 4, 4]), descriptor: d, name: nil)
    }
    for zeros in [false, true] { for ceil in [false, true] {
        c.add("average pooling, zeros \(zeros), ceil \(ceil)") { g in
            let d = MPSGraphPooling2DOpDescriptor(kernelWidth: 3, kernelHeight: 3, strideInX: 2, strideInY: 2, dilationRateInX: 1, dilationRateInY: 1, paddingLeft: 1, paddingRight: 1, paddingTop: 1, paddingBottom: 1, paddingStyle: .explicit, dataLayout: .NCHW)!
            d.includeZeroPadToAverage = zeros; d.ceilMode = ceil; return [g.avgPooling2D(withSourceTensor: g.counting([1, 1, 6, 6]), descriptor: d, name: nil)]
        }
    } }
    return c.out
}
func graphMathFed() -> Section {
    feeding = true; let c = Graphs()
    let v: [Float] = [-3.5, -2.5, -1.5, -0.5, -0.0, 0.5, 1.5, 2.5, 3.5]
    c.add("round") { let x = $0.list(v, [9]); return [$0.round(with: x, name: nil), $0.rint(with: x, name: nil), $0.sign(with: x, name: nil), $0.signbit(with: x, name: nil), $0.truncate(x, name: nil)] }
    c.add("modulo") { let x = $0.list(v, [9]), y = $0.list([2, -2, 2, -2, 2, -2, 2, -2, 2], [9]); return [$0.modulo(x, y, name: nil), $0.floorModulo(x, y, name: nil)] }
    c.add("whole division") { let x = $0.whole([-7, -7, 7, 7, 5], [5]), y = $0.whole([2, -2, 2, -2, 5], [5]); return [$0.division(x, y, name: nil), $0.modulo(x, y, name: nil), $0.floorModulo(x, y, name: nil)] }
    c.add("maximum with NaN") { let x = $0.list([.nan, 1, 2], [3]), y = $0.list([3, .nan, 1], [3]); return [$0.maximum(x, y, name: nil), $0.maximumWithNaNPropagation(x, y, name: nil), $0.minimum(x, y, name: nil)] }
    c.add("variance") { [$0.variance(of: $0.counting([2, 3]), axes: [1], name: nil), $0.mean(of: $0.counting([2, 3]), axes: [0, 1], name: nil)] }
    c.add("softmax") { [$0.softMax(with: $0.wild([2, 4]), axis: 1, name: nil)] }
    c.add("top two") { $0.topK($0.wild([2, 6]), k: 2, name: nil) }
    c.add("order") { let x = $0.list([3, 1, 3, 2, 1], [5]); return [$0.argSort(x, axis: 0, name: nil), $0.argSort(x, axis: 0, descending: true, name: nil), $0.reductionArgMaximum(with: x, axis: 0, name: nil), $0.reductionArgMinimum(with: x, axis: 0, name: nil)] }
    c.add("cumulative") { let x = $0.counting([2, 3]); return [$0.cumulativeSum(x, axis: 1, exclusive: true, reverse: false, name: nil), $0.cumulativeSum(x, axis: 1, exclusive: false, reverse: true, name: nil), $0.cumulativeMaximum($0.wild([2, 3]), axis: 1, name: nil)] }
    c.add("where not zero") { [$0.nonZeroIndices($0.list([0, 1, 2, 0, 3, 0], [2, 3]), name: nil)] }
    c.add("bands") { [$0.bandPart($0.counting([4, 4]), numLower: 1, numUpper: 0, name: nil), $0.bandPart($0.counting([4, 4]), numLower: -1, numUpper: 1, name: nil)] }
    c.add("coordinates") { [$0.coordinate(alongAxis: 1, withShape: [2, 3], name: nil)] }
    return c.out
}
func graphWindowsFed() -> Section {
    feeding = true; let c = Graphs()
    for (n, s) in [("same", MPSGraphPaddingStyle.TF_SAME), ("same, more first", .ONNX_SAME_LOWER), ("valid", .TF_VALID)] {
        c.add("convolution, \(n)") { g in
            let d = MPSGraphConvolution2DOpDescriptor(strideInX: 2, strideInY: 2, dilationRateInX: 1, dilationRateInY: 1, groups: 1, paddingStyle: s, dataLayout: .NHWC, weightsLayout: .HWIO)!
            return [g.convolution2D(g.counting([1, 6, 6, 1]), weights: g.counting([3, 3, 1, 1]), descriptor: d, name: nil)]
        }
    }
    c.add("stencil") { g in let d = MPSGraphStencilOpDescriptor(paddingStyle: .TF_SAME)!; return [g.stencil(withSourceTensor: g.counting([1, 4, 4, 1]), weightsTensor: g.counting([1, 3, 3, 1]), descriptor: d, name: nil)] }
    return c.out
}
func graphGrid() -> Section {
    let c = Graphs()
    for normal in [true, false] { for relative in [false, true] { for corners in [false, true] {
        c.add("normalized \(normal), relative \(relative), corners \(corners)") { [$0.sampleGrid(withSourceTensor: $0.counting([1, 4, 5, 1]), coordinateTensor: $0.list([-0.5, 0.25, 0, 0, 0.5, 0.75, 1, -1, 1.25, 2, 3, 1], [1, 2, 3, 2]), layout: .NHWC, normalizeCoordinates: normal, relativeCoordinates: relative, alignCorners: corners, paddingMode: .zero, samplingMode: .bilinear, constantValue: 0, name: nil)] }
    } } }
    return c.out
}
func graphRecurrent() -> Section {
    let c = Graphs(), steps = 3, n = 2, i = 2
    func input(_ g: MPSGraph) -> MPSGraphTensor { g.wild([steps, 1, i]) }
    for back in [false, true] { for both in [false, true] {
        let k = both ? 2 : 1
        c.add("simple, reverse \(back), both ways \(both)") { g in
            let d = MPSGraphSingleGateRNNDescriptor(); d.reverse = back; d.bidirectional = both; d.activation = .tanh
            return g.singleGateRNN(input(g), recurrentWeight: g.wild(both ? [2, n, n] : [n, n], 5), inputWeight: g.wild([k * n, i], 9), bias: nil, initState: nil, descriptor: d, name: nil)
        }
        c.add("LSTM, reverse \(back), both ways \(both)") { g in
            let d = MPSGraphLSTMDescriptor(); d.reverse = back; d.bidirectional = both; d.produceCell = true
            return g.LSTM(input(g), recurrentWeight: g.wild(both ? [2, 4 * n, n] : [4 * n, n], 5), inputWeight: g.wild([k * 4 * n, i], 9), bias: g.wild([k * 4 * n], 3), initState: nil, initCell: nil, descriptor: d, name: nil)
        }
    } }
    c.add("LSTM, forget gate last") { g in
        let d = MPSGraphLSTMDescriptor(); d.forgetGateLast = true; d.produceCell = true
        return g.LSTM(input(g), recurrentWeight: g.wild([4 * n, n], 5), inputWeight: g.wild([4 * n, i], 9), bias: g.wild([4 * n], 3), initState: nil, initCell: nil, descriptor: d, name: nil)
    }
    for first in [false, true] { for after in [false, true] { for flip in [false, true] {
        c.add("GRU, reset first \(first), reset after \(after), flip \(flip)") { g in
            let d = MPSGraphGRUDescriptor(); d.resetGateFirst = first; d.resetAfter = after; d.flipZ = flip
            return g.GRU(input(g), recurrentWeight: g.wild([3 * n, n], 5), inputWeight: g.wild([3 * n, i], 9), bias: g.wild([3 * n], 3), initState: g.list([0.5, -0.25], [1, n]), descriptor: d, name: nil)
        }
    } } }
    return c.out
}
func graphActivations() -> Section {
    let c = Graphs()
    for (name, a) in [("none", MPSGraphRNNActivation.none), ("relu", .relu), ("tanh", .tanh), ("sigmoid", .sigmoid), ("hardSigmoid", .hardSigmoid)] {
        c.add(name) { g in
            let d = MPSGraphSingleGateRNNDescriptor(); d.activation = a
            return [g.singleGateRNN(g.list([-4, -2, -1, 0, 0.5, 1, 2, 4], [1, 8, 1]), recurrentWeight: g.list([0], [1, 1]), inputWeight: g.list([1], [1, 1]), bias: nil, initState: nil, descriptor: d, name: nil)[0]]
        }
    }
    return c.out
}
/// The generator's state is fed: seven whole numbers.
func graphRandom() -> Section {
    feeding = true; let c = Graphs()
    for (n, v) in [("zeros", [0, 0, 0, 0, 0, 0, 0]), ("1 to 7", [1, 2, 3, 4, 5, 6, 7]), ("first is 1", [1, 0, 0, 0, 0, 0, 0]), ("fifth is 1", [0, 0, 0, 0, 1, 0, 0]), ("last is 1", [0, 0, 0, 0, 0, 0, 1])] as [(String, [Int32])] {
        c.add("even, \(n)") { $0.randomUniformTensor(withShape: [11], stateTensor: $0.whole(v, [7]), name: nil) }
    }
    let v: [Int32] = [1, 2, 3, 4, 5, 6, 7]
    c.add("whole numbers") { let d = MPSGraphRandomOpDescriptor(distribution: .uniform, dataType: .int32)!; d.minInteger = 0; d.maxInteger = 1000; return $0.randomTensor(withShape: [11], descriptor: d, stateTensor: $0.whole(v, [7]), name: nil) }
    for (n, m) in [("inverse", MPSGraphRandomNormalSamplingMethod.invCDF), ("Box-Muller", .boxMuller)] {
        c.add("normal, \(n)") { let d = MPSGraphRandomOpDescriptor(distribution: .normal, dataType: .float32)!; d.mean = 0; d.standardDeviation = 1; d.samplingMethod = m; return $0.randomTensor(withShape: [11], descriptor: d, stateTensor: $0.whole(v, [7]), name: nil) }
        c.add("cut off normal, \(n)") { let d = MPSGraphRandomOpDescriptor(distribution: .truncatedNormal, dataType: .float32)!; d.mean = 0; d.standardDeviation = 1; d.min = -1; d.max = 1; d.samplingMethod = m; return $0.randomTensor(withShape: [11], descriptor: d, stateTensor: $0.whole(v, [7]), name: nil) }
    }
    for seed in [0, 1, 7, 123456789] { c.add("state, seed \(seed)") { [$0.randomPhiloxStateTensor(withSeed: seed, name: nil)] } }
    c.add("state from parts") { [$0.randomPhiloxStateTensor(withCounterLow: 1, counterHigh: 2, key: 3, name: nil)] }
    for seed in [1, 7] { c.add("even, seed \(seed)") { [$0.randomUniformTensor(withShape: [11], seed: seed, name: nil)] } }
    c.add("dropout") { g in let x = g.dropout(g.list(.init(repeating: 1, count: 1000), [1000]), rate: 0.25, name: nil); return [g.reductionMaximum(with: x, axis: 0, name: nil)] }
    return c.out
}
func graphFourier() -> Section {
    let c = Graphs()
    for (n, m) in [("none", MPSGraphFFTScalingMode.none), ("size", .size), ("unitary", .unitary)] {
        c.add("real to half, \(n)") { let d = MPSGraphFFTDescriptor(); d.scalingMode = m; return [$0.realToHermiteanFFT($0.wild([2, 8]), axes: [1], descriptor: d, name: nil)] }
        c.add("back, \(n)") { let d = MPSGraphFFTDescriptor(), e = MPSGraphFFTDescriptor(); e.scalingMode = m; e.inverse = true; return [$0.HermiteanToRealFFT($0.realToHermiteanFFT($0.wild([2, 8]), axes: [1], descriptor: d, name: nil), axes: [1], descriptor: e, name: nil)] }
    }
    return c.out
}
func graphSparse() -> Section {
    let c = Graphs()
    c.add("rows and columns") { g in
        let s = g.sparseTensor(sparseTensorWithType: .COO, tensors: [g.list([1, 2, 3], [3]), g.whole([0, 1, 2], [3]), g.whole([1, 0, 1], [3])], shape: [3, 3], dataType: .float32, name: nil)
        return [g.matrixMultiplication(primary: s, secondary: g.counting([3, 2]), name: nil)]
    }
    return c.out
}
func graphBoxes() -> Section {
    let c = Graphs()
    c.add("kept boxes") { g in
        [g.nonMaximumSuppression(withBoxesTensor: g.list([0, 0, 10, 10, 1, 1, 11, 11, 20, 20, 30, 30], [1, 3, 4]), scoresTensor: g.list([0.9, 0.2, 0.8, 0.3, 0.1, 0.7], [1, 3, 2]), iouThreshold: 0.5, scoreThreshold: 0.15, perClassSuppression: true, coordinateMode: .explicit, name: nil)]
    }
    return c.out
}

// MARK: Training

func losses() -> Section {
    let c = Graphs(), y: [Float] = [0.3, 0.9, 0.55, 0.125, 0.7, 0.45, 0.2, 0.8, 0.6, 0.35, 0.65, 0.15], t: [Float] = [0, 1, 0.5, 0.25, 0.6, 0.15, 1, 0, 0.75, 0.4, 0.3, 0.9], w: [Float] = [1, 0, 2, 0.5, 1, 0, 1, 3, 0, 1, 1, 0.25]
    let size = MTLSize(width: 2, height: 2, depth: 3), whole = MTLSize(width: 1, height: 1, depth: 1)
    func bytes(_ v: [Float]) -> MPSCNNLossDataDescriptor { MPSCNNLossDataDescriptor(data: v.withUnsafeBufferPointer { Data(buffer: $0) }, layout: .HeightxWidthxFeatureChannels, size: size)! }
    func picture(_ v: [Float]) -> MPSImage { image(2, 2, 3) { v[($1 * 2 + $0) * 3 + $2] } }
    let kinds: [(String, MPSCNNLossType)] = [("absolute", .meanAbsoluteError), ("squared", .meanSquaredError), ("softmax", .softMaxCrossEntropy), ("sigmoid", .sigmoidCrossEntropy), ("categories", .categoricalCrossEntropy), ("hinge", .hinge), ("huber", .huber), ("cosine", .cosineDistance), ("log", .log), ("divergence", .kullbackLeiblerDivergence)]
    let sums: [(String, MPSCNNReductionType)] = [("none", .none), ("sum", .sum), ("mean", .mean), ("used", .sumByNonZeroWeights)]
    func about(_ type: MPSCNNLossType, _ how: MPSCNNReductionType) -> MPSCNNLossDescriptor { let d = MPSCNNLossDescriptor(type: type, reductionType: how); if type == .softMaxCrossEntropy { d.numberOfClasses = 3 }; if type == .huber { d.delta = 0.25 }; return d }
    func first(_ d: MPSCNNLossDescriptor, weights: Bool = false, _ n: Int = 1) -> Section {
        let l = (0..<n).map { _ in MPSCNNLossLabels(device: device, lossImageSize: d.reductionType == .none ? size : whole, labelsDescriptor: bytes(t), weightsDescriptor: weights ? bytes(w) : nil) }
        let k = MPSCNNLoss(device: device, lossDescriptor: d), to = (0..<n).map { _ in image(2, 2, 3) }
        run { k.encode(commandBuffer: $0, sourceImages: (0..<n).map { i in picture(i == 0 ? y : Array(y.reversed())) }, labels: l, destinationImages: to) }
        var out: Section = ["loss": numbers(l[0].lossImage()), "gradient": numbers(to[0])]; if n > 1 { out["second loss"] = numbers(l[1].lossImage()); out["second gradient"] = numbers(to[1]) }; return out
    }
    func second(_ d: MPSCNNLossDescriptor, weights: Bool = false, by: Float = 2) -> Section {
        let there = MPSNNForwardLoss(device: device, lossDescriptor: d), back = MPSNNLossGradient(device: device, lossDescriptor: d); there.destinationImageAllocator = MPSImage.defaultAllocator(); back.destinationImageAllocator = MPSImage.defaultAllocator()
        var o: [MPSImage] = [], g: [MPSImage] = []
        run {
            o = there.encodeBatch(commandBuffer: $0, sourceImages: [picture(y)], labels: [picture(t)], weights: weights ? [picture(w)] : nil, outStates: nil, isTemporary: false)
            g = back.encodeBatch(commandBuffer: $0, sourceGradients: [image(o[0].width, o[0].height, o[0].featureChannels) { _, _, _ in by }], sourceImages: [picture(y)], labels: [picture(t)], weights: weights ? [picture(w)] : nil, sourceStates: nil)
        }
        return ["loss": numbers(o[0]), "channels": [Double(o[0].featureChannels)], "gradient": numbers(g[0])]
    }
    c.note("defaults") { let d = MPSCNNLossDescriptor(type: .huber, reductionType: .sum); return ["": [Double(d.weight), Double(d.labelSmoothing), Double(d.numberOfClasses), Double(d.epsilon), Double(d.delta), d.reduceAcrossBatch ? 1 : 0]] }
    for (n, k) in kinds { for (m, h) in sums { c.note("\(n), \(m)") { first(about(k, h)) }; c.note("\(n), \(m), two kernels") { second(about(k, h)) } } }
    for (n, k) in kinds { c.note("\(n), weights, sum") { first(about(k, .sum), weights: true) }; c.note("\(n), weights, used") { first(about(k, .sumByNonZeroWeights), weights: true) } }
    c.note("squared, weights, two kernels") { second(about(.meanSquaredError, .mean), weights: true) }
    for (n, k) in [kinds[2], kinds[3]] { c.note("\(n), smooth") { let d = about(k, .sum); d.labelSmoothing = 0.3; return first(d) } }
    c.note("squared, weight 3") { let d = about(.meanSquaredError, .mean); d.weight = 3; return first(d) }
    for (m, h) in sums { c.note("squared, batch, \(m)") { first(about(.meanSquaredError, h), 2) }; c.note("squared, whole batch, \(m)") { let d = about(.meanSquaredError, h); d.reduceAcrossBatch = true; return first(d, 2) } }
    c.note("squared, gradient of the labels") {
        let k = MPSNNLossGradient(device: device, lossDescriptor: about(.meanSquaredError, .sum)); k.computeLabelGradients = true; k.destinationImageAllocator = MPSImage.defaultAllocator(); var g: [MPSImage] = []
        run { g = k.encodeBatch(commandBuffer: $0, sourceGradients: [image(1, 1, 1) { _, _, _ in 1 }], sourceImages: [picture(y)], labels: [picture(t)], weights: nil, sourceStates: nil) }; return ["": numbers(g[0])]
    }
    return c.out
}
func optimizers() -> Section {
    let c = Graphs(), g: [Float] = [1, -2, 0.5, 0], v: [Float] = [1, 2, -3, 0.25]
    func vector(_ v: [Float]) -> MPSVector { MPSVector(buffer: device.makeBuffer(bytes: v, length: v.count * 4, options: .storageModeShared)!, descriptor: MPSVectorDescriptor(length: v.count, dataType: .float32)) }
    func list(_ v: MPSVector) -> [Double] { (0..<4).map { Double(v.data.contents().assumingMemoryBound(to: Float.self)[$0]) } }
    func about(_ type: MPSNNRegularizationType = .None, _ much: Float = 0, rescale: Float = 1, clip: Bool = false) -> MPSNNOptimizerDescriptor { MPSNNOptimizerDescriptor(learningRate: 0.1, gradientRescale: rescale, applyGradientClipping: clip, gradientClipMax: 0.75, gradientClipMin: -1, regularizationType: type, regularizationScale: much) }
    /// Three steps with the same gradient, and what is remembered after each
    func steps(_ memory: [[Float]] = [], _ go: (any MTLCommandBuffer, MPSVector, MPSVector, [MPSVector]) -> Void) -> Section {
        let slope = vector(g), values = vector(v), m = memory.map(vector); var out = Section()
        for i in 1...3 { run { go($0, slope, values, m) }; out["step \(i)"] = list(values); for (k, x) in m.enumerated() { out["step \(i), memory \(k)"] = list(x) } }; return out
    }
    let zero: [Float] = [0, 0, 0, 0]
    for (n, d) in [("plain", about()), ("L1", about(.L1, 0.5)), ("L2", about(.L2, 0.5)), ("scaled", about(rescale: 2)), ("limits", about(clip: true)), ("limits and scaled", about(rescale: 2, clip: true)), ("limits and L2", about(.L2, 0.5, clip: true))] {
        c.note("descent, \(n)") { let o = MPSNNOptimizerStochasticGradientDescent(device: device, momentumScale: 0, useNesterovMomentum: false, optimizerDescriptor: d); return steps { b, g, v, _ in o.encode(commandBuffer: b, inputGradientVector: g, inputValuesVector: v, inputMomentumVector: nil, resultValuesVector: v) } }
    }
    for (n, nesterov) in [("momentum", false), ("Nesterov", true)] {
        c.note("descent, \(n)") { let o = MPSNNOptimizerStochasticGradientDescent(device: device, momentumScale: 0.5, useNesterovMomentum: nesterov, optimizerDescriptor: about()); return steps([zero]) { o.encode(commandBuffer: $0, inputGradientVector: $1, inputValuesVector: $2, inputMomentumVector: $3[0], resultValuesVector: $2) } }
    }
    c.note("RMSProp") { let o = MPSNNOptimizerRMSProp(device: device, decay: 0.75, epsilon: 0.01, optimizerDescriptor: about()); return steps([zero]) { o.encode(commandBuffer: $0, inputGradientVector: $1, inputValuesVector: $2, inputSumOfSquaresVector: $3[0], resultValuesVector: $2) } }
    c.note("Adam") { let o = MPSNNOptimizerAdam(device: device, beta1: 0.8, beta2: 0.9, epsilon: 0.01, timeStep: 0, optimizerDescriptor: about()); var out = steps([zero, zero]) { o.encode(commandBuffer: $0, inputGradientVector: $1, inputValuesVector: $2, inputMomentumVector: $3[0], inputVelocityVector: $3[1], resultValuesVector: $2) }; out["time"] = [Double(o.timeStep)]; return out }
    c.note("Adam, largest") { let o = MPSNNOptimizerAdam(device: device, beta1: 0.8, beta2: 0.9, epsilon: 0.01, timeStep: 0, optimizerDescriptor: about()); return steps([zero, zero, [0.3, 0.3, 0.3, 0.3]]) { o.encode(commandBuffer: $0, inputGradientVector: $1, inputValuesVector: $2, inputMomentumVector: $3[0], inputVelocityVector: $3[1], maximumVelocityVector: $3[2], resultValuesVector: $2) } }
    c.note("defaults") {
        let s = MPSNNOptimizerStochasticGradientDescent(device: device, learningRate: 0.1), r = MPSNNOptimizerRMSProp(device: device, learningRate: 0.1), a = MPSNNOptimizerAdam(device: device, learningRate: 0.1)
        return ["descent": [Double(s.momentumScale), s.useNesterovMomentum ? 1 : 0, Double(s.gradientRescale), s.applyGradientClipping ? 1 : 0, Double(s.gradientClipMin), Double(s.gradientClipMax)], "RMSProp": [r.decay, Double(r.epsilon)], "Adam": [a.beta1, a.beta2, Double(a.epsilon), Double(a.timeStep)]]
    }
    return c.out
}
/// A small network that a loss trains. Says which gradients reach the layers.
func trainingGraphs() -> Section {
    let c = Graphs()
    final class Watched: NSObject, MPSCNNConvolutionDataSource {
        let about: MPSCNNConvolutionDescriptor, w: UnsafeMutablePointer<Float>, n: Int; var inside = 0, after = 0, slope: [Double] = []
        init(_ k: Int, _ from: Int, _ to: Int) { about = MPSCNNConvolutionDescriptor(kernelWidth: k, kernelHeight: k, inputFeatureChannels: from, outputFeatureChannels: to); n = k * k * from * to; w = .allocate(capacity: n); for i in 0..<n { w[i] = Float((i * 7 + 3) % 11) / 10 - 0.5 } }
        func dataType() -> MPSDataType { .float32 }
        func descriptor() -> MPSCNNConvolutionDescriptor { about }
        func weights() -> UnsafeMutableRawPointer { UnsafeMutableRawPointer(w) }
        func biasTerms() -> UnsafeMutablePointer<Float>? { nil }
        func load() -> Bool { true }
        func purge() {}
        func label() -> String? { "watched" }
        func copy(with zone: NSZone? = nil) -> Any { self }
        func update(with b: any MTLCommandBuffer, gradientState: MPSCNNConvolutionGradientState, sourceState: MPSCNNConvolutionWeightsAndBiasesState) -> MPSCNNConvolutionWeightsAndBiasesState? { inside += 1; return sourceState }
        func update(with g: MPSCNNConvolutionGradientState, sourceState: MPSCNNConvolutionWeightsAndBiasesState) -> Bool { after += 1; slope = (0..<n).map { Double(g.gradientForWeights.contents().assumingMemoryBound(to: Float.self)[$0]) }; return true }
    }
    for (n, style) in [("style not set", MPSNNTrainingStyle?.none), ("after", .updateDeviceCPU), ("inside", .updateDeviceGPU), ("not trained", .some([]))] {
        c.note("network, \(n)") {
            let one = Watched(3, 2, 4), two = Watched(2, 4, 3), l = (0..<2).map { i in MPSCNNLossLabels(device: device, labelsDescriptor: MPSCNNLossDataDescriptor(data: [Float(i), 0.5, 0.25].withUnsafeBufferPointer { Data(buffer: $0) }, layout: .HeightxWidthxFeatureChannels, size: MTLSize(width: 1, height: 1, depth: 3))!) }
            let a = MPSCNNConvolutionNode(source: MPSNNImageNode(handle: nil), weights: one), b = MPSCNNNeuronTanHNode(source: a.resultImage), p = MPSCNNPoolingMaxNode(source: b.resultImage, filterSize: 2), f = MPSCNNFullyConnectedNode(source: p.resultImage, weights: two), s = MPSCNNSoftMaxNode(source: f.resultImage)
            let given = Double(a.trainingStyle.rawValue); if let style { a.trainingStyle = style; f.trainingStyle = style }
            var steps = 0; let ends = MPSCNNLossNode(source: s.resultImage, lossDescriptor: MPSCNNLossDescriptor(type: .meanSquaredError, reductionType: .sum)).trainingGraph(withSourceGradient: nil) { _, _, _, _ in steps += 1 }!
            let graph = MPSNNGraph(device: device, resultImage: ends[0].resultImage, resultImageIsNeeded: true)!; graph.format = .float32; var o: [MPSImage]?
            run { b in o = graph.encodeBatch(to: b, sourceImages: [(0..<2).map { i in image(4, 4, 2) { Float(($0 * 3 + $1 * 5 + $2 * 7 + i) % 8) / 8 } }], sourceStates: [l]) }
            return ["loss": l.flatMap { numbers($0.lossImage()) }, "gradient": o.map { numbers($0[0]) } ?? [], "first weights": one.slope, "second weights": two.slope, "calls": [one.inside, one.after, two.inside, two.after].map(Double.init), "steps": [Double(steps), Double(ends.count)], "standard style": [given]]
        }
    }
    // What the gradient kernels take as their source: the layer's source, or its result
    for (n, k) in [("softmax", MPSCNNSoftMaxGradient(device: device) as MPSCNNGradientKernel), ("log softmax", MPSCNNLogSoftMaxGradient(device: device))] {
        c.note("gradient, \(n)") {
            let there: MPSCNNKernel = n == "softmax" ? MPSCNNSoftMax(device: device) : MPSCNNLogSoftMax(device: device), s = image(2, 1, 3) { Float($0 + $2 * 2) / 4 }, d = image(2, 1, 3), g = image(2, 1, 3) { $0 == 0 && $2 == 1 ? 1 : 0 }, one = image(2, 1, 3), two = image(2, 1, 3)
            run { b in let t = there.resultState(sourceImage: s, sourceStates: nil, destinationImage: d); there.encode(commandBuffer: b, sourceImage: s, destinationImage: d); guard let t else { return }
                k.encode(commandBuffer: b, sourceGradient: g, sourceImage: s, gradientState: t, destinationGradient: one); k.encode(commandBuffer: b, sourceGradient: g, sourceImage: d, gradientState: t, destinationGradient: two) }
            return ["with the source": numbers(one), "with the result": numbers(two), "result": numbers(d)]
        }
    }
    return c.out
}

// MARK: Recurrent layers

/// Weights of one gate, all different
final class Weights: NSObject, MPSCNNConvolutionDataSource {
    let about: MPSCNNConvolutionDescriptor, w: UnsafeMutablePointer<Float>, b: UnsafeMutablePointer<Float>?
    init(_ outs: Int, _ ins: Int, _ seed: Int, bias: Bool = false, _ type: MPSCNNNeuronType = .none, size: Int = 1) {
        about = MPSCNNConvolutionDescriptor(kernelWidth: size, kernelHeight: size, inputFeatureChannels: ins, outputFeatureChannels: outs)
        if type != .none { about.fusedNeuronDescriptor = MPSNNNeuronDescriptor.cnnNeuronDescriptor(with: type, a: 1, b: 1) }
        let n = outs * ins * size * size, v = wild(n, seed); w = .allocate(capacity: n); for i in 0..<n { w[i] = v[i] }
        if bias { let v = wild(outs, seed + 1), p = UnsafeMutablePointer<Float>.allocate(capacity: outs); for i in 0..<outs { p[i] = v[i] }; b = p } else { b = nil }
    }
    func dataType() -> MPSDataType { .float32 }
    func descriptor() -> MPSCNNConvolutionDescriptor { about }
    func weights() -> UnsafeMutableRawPointer { UnsafeMutableRawPointer(w) }
    func biasTerms() -> UnsafeMutablePointer<Float>? { b }
    func load() -> Bool { true }
    func purge() {}
    func label() -> String? { "wild" }
    func copy(with zone: NSZone? = nil) -> Any { self }
}
func wild(_ n: Int, _ seed: Int) -> [Float] { (0..<n).map { i in sin(Float(i * 7 + seed * 13) * 1.37) * 0.8 } }
func matrix(_ rows: Int, _ columns: Int, _ v: [Float] = []) -> MPSMatrix {
    let m = MPSMatrix(device: device, descriptor: MPSMatrixDescriptor(rows: rows, columns: columns, rowBytes: MPSMatrixDescriptor.rowBytes(forColumns: columns, dataType: .float32), dataType: .float32))
    for i in v.indices { (m.data.contents() + i / columns * m.rowBytes + i % columns * 4).storeBytes(of: v[i], as: Float.self) }
    return m
}
func list(_ m: MPSMatrix) -> [Double] { (0..<m.rows * m.columns).map { Double((m.data.contents() + $0 / m.columns * m.rowBytes + $0 % m.columns * 4).load(as: Float.self)) } }
/// The layers: three numbers in, two out
func recurrentKinds() -> [(String, MPSRNNDescriptor)] {
    let ins = 3, outs = 2
    let one = MPSRNNSingleGateDescriptor.createRNNSingleGateDescriptor(withInputFeatureChannels: ins, outputFeatureChannels: outs)
    one.inputWeights = Weights(outs, ins, 1, bias: true, .tanH); one.recurrentWeights = Weights(outs, outs, 3)
    var all: [(String, MPSRNNDescriptor)] = [("one gate", one)]
    for (name, memory, diagonal) in [("LSTM without memory", false, false), ("LSTM", true, false), ("LSTM, diagonal", true, true)] {
        let d = MPSLSTMDescriptor.createLSTMDescriptor(withInputFeatureChannels: ins, outputFeatureChannels: outs); d.memoryWeightsAreDiagonal = diagonal
        func m(_ s: Int) -> Weights? { memory ? diagonal ? Weights(outs, 1, s) : Weights(outs, outs, s) : nil }
        d.inputGateInputWeights = Weights(outs, ins, 1, bias: true, .sigmoid); d.inputGateRecurrentWeights = Weights(outs, outs, 3); d.inputGateMemoryWeights = m(4)
        d.forgetGateInputWeights = Weights(outs, ins, 5, bias: true, .sigmoid); d.forgetGateRecurrentWeights = Weights(outs, outs, 7); d.forgetGateMemoryWeights = m(8)
        d.cellGateInputWeights = Weights(outs, ins, 9, bias: true, .tanH); d.cellGateRecurrentWeights = Weights(outs, outs, 11); d.cellGateMemoryWeights = m(12)
        d.outputGateInputWeights = Weights(outs, ins, 13, bias: true, .sigmoid); d.outputGateRecurrentWeights = Weights(outs, outs, 15); d.outputGateMemoryWeights = m(16)
        all.append((name, d))
    }
    for (name, p, flip) in [("GRU", Float(1), false), ("GRU, flipped", 1, true), ("GRU, norm 2", 2, false)] {
        let d = MPSGRUDescriptor.createGRUDescriptor(withInputFeatureChannels: ins, outputFeatureChannels: outs); d.gatePnormValue = p; d.flipOutputGates = flip
        d.inputGateInputWeights = Weights(outs, ins, 1, bias: true, .sigmoid); d.inputGateRecurrentWeights = Weights(outs, outs, 3)
        d.recurrentGateInputWeights = Weights(outs, ins, 4, bias: true, .sigmoid); d.recurrentGateRecurrentWeights = Weights(outs, outs, 6)
        d.outputGateInputWeights = Weights(outs, ins, 7, bias: true, .tanH); d.outputGateRecurrentWeights = Weights(outs, outs, 9); d.outputGateInputGateWeights = Weights(outs, outs, 10)
        all.append((name, d))
    }
    return all
}
/// Four steps with two rows each
func recurrent() -> Section {
    let c = Graphs(), x = (0..<4).map { wild(6, 20 + $0) }
    func go(_ k: MPSRNNMatrixInferenceLayer, _ from: MPSRNNRecurrentMatrixState? = nil, _ states: NSMutableArray? = nil, x: [[Float]]) -> [Double] {
        let to = x.map { _ in matrix(2, 2) }; run { k.encodeSequence(commandBuffer: $0, sourceMatrices: x.map { matrix(2, 3, $0) }, destinationMatrices: to, recurrentInputState: from, recurrentOutputStates: states) }; return to.flatMap(list)
    }
    for (n, d) in recurrentKinds() { c.note(n) { ["": go(MPSRNNMatrixInferenceLayer(device: device, rnnDescriptor: d), x: x)] } }
    c.note("LSTM, in halves") {
        let k = MPSRNNMatrixInferenceLayer(device: device, rnnDescriptor: recurrentKinds()[2].1), states = NSMutableArray(); k.storeAllIntermediateStates = true
        let a = go(k, nil, states, x: Array(x[..<2])), n = states.count; guard let last = states.lastObject as? MPSRNNRecurrentMatrixState else { return ["first": a, "states": [Double(n)]] }
        return ["first": a, "states": [Double(n)], "output": last.getRecurrentOutputMatrix(forLayerIndex: 0).map(list) ?? [], "memory": last.getMemoryCellMatrix(forLayerIndex: 0).map(list) ?? [], "second": go(k, last, nil, x: Array(x[2...]))]
    }
    c.note("two layers") {
        let two = MPSRNNSingleGateDescriptor.createRNNSingleGateDescriptor(withInputFeatureChannels: 2, outputFeatureChannels: 2); two.inputWeights = Weights(2, 2, 30); two.recurrentWeights = Weights(2, 2, 31)
        return ["": go(MPSRNNMatrixInferenceLayer(device: device, rnnDescriptors: [recurrentKinds()[0].1, two]), x: x)]
    }
    for (n, m, wide) in [("apart", MPSRNNBidirectionalCombineMode.none, 2), ("added", .add, 2), ("side by side", .concatenate, 4)] {
        c.note("both ways, \(n)") {
            let back = recurrentKinds()[4].1; back.layerSequenceDirection = .backward; let k = MPSRNNMatrixInferenceLayer(device: device, rnnDescriptors: [recurrentKinds()[0].1, back]); k.bidirectionalCombineMode = m
            let a = x.map { _ in matrix(2, wide) }, b = x.map { _ in matrix(2, 2) }
            run { k.encodeBidirectionalSequence(commandBuffer: $0, sourceSequence: x.map { matrix(2, 3, $0) }, destinationForwardMatrices: a, destinationBackwardMatrices: m == .none ? b : nil) }
            return ["first": a.flatMap(list), "second": b.flatMap(list)]
        }
    }
    for (n, i) in [("one gate", 0), ("LSTM", 2), ("GRU", 4)] {
        c.note("pictures, \(n)") {
            let k = MPSRNNImageInferenceLayer(device: device, rnnDescriptor: recurrentKinds()[i].1), to = x.map { _ in image(2, 1, 2) }
            run { k.encodeSequence(commandBuffer: $0, sourceImages: x.map { v in image(2, 1, 3) { v[$0 * 3 + $2] } }, destinationImages: to, recurrentInputState: nil, recurrentOutputStates: nil) }
            return ["": to.flatMap(numbers)]
        }
    }
    c.note("pictures, 3 x 3") {
        let d = MPSRNNSingleGateDescriptor.createRNNSingleGateDescriptor(withInputFeatureChannels: 1, outputFeatureChannels: 1); d.inputWeights = Weights(1, 1, 1, size: 3); d.recurrentWeights = Weights(1, 1, 3, size: 3)
        let k = MPSRNNImageInferenceLayer(device: device, rnnDescriptor: d), to = (0..<2).map { _ in image(4, 3, 1) }
        run { k.encodeSequence(commandBuffer: $0, sourceImages: [point(4, 3, 1, 1), image(4, 3)], destinationImages: to, recurrentInputState: nil, recurrentOutputStates: nil) }; return ["": to.flatMap(numbers)]
    }
    return c.out
}
/// In which order and form the weights come, and their gradients
func recurrentTraining() -> Section {
    let c = Graphs(), x = (0..<4).map { wild(6, 20 + $0) }, g = (0..<4).map { wild(4, 50 + $0) }
    for (n, d) in recurrentKinds() {
        c.note(n) {
            let found = NSMutableArray(), k = MPSRNNMatrixTrainingLayer(device: device, rnnDescriptor: d, trainableWeights: found), w = found.compactMap { $0 as? MPSMatrix }, states = NSMutableArray(), to = x.map { _ in matrix(2, 2) }, from = x.map { matrix(2, 3, $0) }
            run { b in w.forEach { $0.synchronize(on: b) } }
            var out: Section = ["sizes": w.flatMap { [Double($0.rows), Double($0.columns)] }, "weights": w.flatMap(list)]
            run { k.encodeForwardSequence(commandBuffer: $0, sourceMatrices: from, destinationMatrices: to, trainingStates: states, weights: w) }; out["result"] = to.flatMap(list); out["states"] = [Double(states.count)]
            let slopes = NSMutableArray(), dx = x.map { _ in matrix(2, 3) }; k.createWeightGradientMatrices(slopes, dataType: .float32); let dw = slopes.compactMap { $0 as? MPSMatrix }
            run { k.encodeGradientSequence(commandBuffer: $0, forwardSources: from, sourceGradients: g.map { matrix(2, 2, $0) }, destinationGradients: dx, weightGradients: dw, trainingStates: states.compactMap { $0 as? MPSRNNMatrixTrainingState }, weights: w) }
            out["input gradients"] = dx.flatMap(list); out["weight gradients"] = dw.flatMap(list); return out
        }
    }
    let ids: [(String, Int, MPSRNNMatrixId, Int, Int)] = [("one gate, input", 0, .SingleGateInputWeights, 2, 3), ("one gate, recurrent", 0, .singleGateRecurrentWeights, 2, 2), ("one gate, bias", 0, .singleGateBiasTerms, 2, 1), ("LSTM, forget input", 2, .lstmForgetGateInputWeights, 2, 3), ("LSTM, memory of the cell gate", 2, .lstmMemoryGateMemoryWeights, 2, 2), ("GRU, output input", 4, .gruOutputGateInputWeights, 2, 3), ("GRU, output input gate", 4, .gruOutputGateInputGateWeights, 2, 2)]
    for (n, i, id, rows, columns) in ids {
        c.note("copied, \(n)") {
            let found = NSMutableArray(), k = MPSRNNMatrixTrainingLayer(device: device, rnnDescriptor: recurrentKinds()[i].1, trainableWeights: found), m = matrix(rows, columns)
            run { k.encodeCopyWeights(commandBuffer: $0, weights: found.compactMap { $0 as? MPSMatrix }, matrixId: id, matrix: m, copyFromWeightsToMatrix: true, matrixOffset: MTLOrigin(x: 0, y: 0, z: 0)) }; return ["": list(m)]
        }
    }
    return c.out
}

// MARK: Boxes, small numbers and bits

/// Two boxes for each of 2 x 2 cells: x, y, width, height, confidence and two classes
func boxLoss() -> Section {
    let c = Graphs(), anchors: [Float] = [0.4, 0.5, 0.2, 0.2], n = 14, size = MTLSize(width: 2, height: 2, depth: 14)
    var y = wild(2 * 2 * n, 3), t = [Float](repeating: 0, count: 2 * 2 * n); y[4] = 1.2
    t.replaceSubrange(0..<7, with: [0.4, 0.6, 0.1, -0.2, 1, 1, 0]); t.replaceSubrange((3 * n + 7)..<(3 * n + 14), with: [0.7, 0.3, -0.1, 0.3, 1, 0, 1])
    func about(_ r: MPSCNNReductionType) -> MPSCNNYOLOLossDescriptor {
        let d = MPSCNNYOLOLossDescriptor.cnnLossDescriptor(withXYLossType: .sigmoidCrossEntropy, whLossType: .huber, confidenceLossType: .sigmoidCrossEntropy, classesLossType: .softMaxCrossEntropy, reductionType: r, anchorBoxes: anchors.withUnsafeBufferPointer { Data(buffer: $0) }, numberOfAnchorBoxes: 2)
        d.classesLossDescriptor.numberOfClasses = 2; return d
    }
    func go(_ d: MPSCNNYOLOLossDescriptor) -> Section {
        let k = MPSCNNYOLOLoss(device: device, lossDescriptor: d), to = image(2, 2, n), l = MPSCNNLossLabels(device: device, lossImageSize: d.reductionType == .none ? size : MTLSize(width: 1, height: 1, depth: 1), labelsDescriptor: MPSCNNLossDataDescriptor(data: t.withUnsafeBufferPointer { Data(buffer: $0) }, layout: .HeightxWidthxFeatureChannels, size: size)!, weightsDescriptor: nil)
        run { k.encode(commandBuffer: $0, sourceImage: image(2, 2, n) { y[($1 * 2 + $0) * n + $2] }, labels: l, destinationImage: to) }; return ["gradient": numbers(to), "loss": numbers(l.lossImage())]
    }
    c.note("defaults") {
        let d = about(.sum), k = d.whLossDescriptor
        return ["": [d.scaleXY, d.scaleWH, d.scaleNoObject, d.scaleObject, d.scaleClass, d.minIOUForObjectPresence, d.maxIOUForObjectAbsence].map(Double.init) + [d.rescore ? 1 : 0, d.reduceAcrossBatch ? 1 : 0], "delta and weight": [Double(k.delta), Double(k.weight), Double(k.reductionType.rawValue)]]
    }
    c.note("sum") { go(about(.sum)) }; c.note("sum, not rescored") { let d = about(.sum); d.rescore = false; return go(d) }
    // One part at a time
    for (n, one) in [("place", 0), ("size", 1), ("nothing there", 2), ("something there", 3), ("class", 4)] { c.note("only \(n)") {
        let d = about(.sum); d.rescore = false; d.scaleXY = one == 0 ? 1 : 0; d.scaleWH = one == 1 ? 1 : 0; d.scaleNoObject = one == 2 ? 1 : 0; d.scaleObject = one == 3 ? 1 : 0; d.scaleClass = one == 4 ? 1 : 0; return go(d)
    } }
    c.note("none") { go(about(.none)) }; c.note("mean") { go(about(.mean)) }
    return c.out
}
func smallNumbers() -> Section {
    let c = Graphs()
    func array(_ shape: [Int], _ t: MPSDataType, _ bytes: UnsafeRawBufferPointer) -> MPSNDArray { let a = MPSNDArray(device: device, descriptor: MPSNDArrayDescriptor(dataType: t, shape: shape.map { NSNumber(value: $0) })); a.writeBytes(UnsafeMutableRawPointer(mutating: bytes.baseAddress!), strideBytes: nil); return a }
    func floats(_ shape: [Int], _ v: [Float]) -> MPSNDArray { v.withUnsafeBytes { array(shape, .float32, $0) } }
    func four(_ shape: [Int], _ t: MPSDataType, _ v: [UInt8]) -> MPSNDArray { v.withUnsafeBytes { array(shape, t, $0) } }
    func go(_ k: MPSNDArrayMultiaryKernel, _ s: [MPSNDArray]) -> Section {
        k.destinationArrayAllocator = MPSNDArray.defaultAllocator(); var o: MPSNDArray?; run { o = k.encode(to: $0, sourceArrays: s) }; guard let o else { return [:] }
        var v = [Float](repeating: 0, count: (0..<o.numberOfDimensions).reduce(1) { $0 * o.length(ofDimension: $1) }); o.readBytes(&v, strideBytes: nil); return ["": v.map(Double.init), "sizes": (0..<o.numberOfDimensions).map { Double(o.length(ofDimension: $0)) }]
    }
    // Two rows of four, and two rows of three, to see where a row begins
    let eight: [UInt8] = [0x21, 0x43, 0xef, 0xcd]
    c.note("4 bits, there and back") { let a = four([2, 3], .uInt4, [0x21, 0x03, 0xef, 0x0d]); var v = [UInt8](repeating: 0, count: 8); a.readBytes(&v, strideBytes: nil); return ["": v.map(Double.init)] }
    for (n, t) in [("without sign", MPSDataType.uInt4), ("with sign", .int4)] {
        c.note("one scale, \(n)") { go(MPSNDArrayAffineInt4Dequantize(device: device, quantizationDescriptor: MPSNDArrayAffineQuantizationDescriptor(dataType: t, hasZeroPoint: false, hasMinValue: false)), [four([2, 4], t, eight), floats([1, 1], [0.5])]) }
        c.note("middle, \(n)") { let d = MPSNDArrayAffineQuantizationDescriptor(dataType: t, hasZeroPoint: false, hasMinValue: false); d.implicitZeroPoint = true; return go(MPSNDArrayAffineInt4Dequantize(device: device, quantizationDescriptor: d), [four([2, 4], t, eight), floats([1, 1], [1])]) }
    }
    c.note("a scale for each row") { go(MPSNDArrayAffineInt4Dequantize(device: device, quantizationDescriptor: MPSNDArrayAffineQuantizationDescriptor(dataType: .uInt4, hasZeroPoint: false, hasMinValue: false)), [four([2, 4], .uInt4, eight), floats([2, 1], [1, 10])]) }
    c.note("smallest value") { go(MPSNDArrayAffineInt4Dequantize(device: device, quantizationDescriptor: MPSNDArrayAffineQuantizationDescriptor(dataType: .uInt4, hasZeroPoint: false, hasMinValue: true)), [four([2, 4], .uInt4, eight), floats([2, 1], [1, 10]), floats([2, 1], [100, 1000])]) }
    c.note("product") { go(MPSNDArrayQuantizedMatrixMultiplication(device: device, leftQuantizationDescriptor: nil, rightQuantizationDescriptor: MPSNDArrayAffineQuantizationDescriptor(dataType: .uInt4, hasZeroPoint: false, hasMinValue: false)), [floats([1, 2], [1, 10]), four([2, 4], .uInt4, eight), floats([2, 1], [1, 10])]) }
    let squares = (0..<16).map { Float($0 * $0) }
    for (n, s) in [("16", [16]), ("16 x 1", [16, 1]), ("1 x 1 x 16 x 1", [1, 1, 16, 1])] { c.note("table, \(n)") { go(MPSNDArrayLUTDequantize(device: device), [four([2, 4], .uInt4, eight), floats(s, squares)]) } }
    for a in 0..<2 { c.note("table of pairs, axis \(a)") { go(MPSNDArrayVectorLUTDequantize(device: device, axis: a), [four([2, 4], .uInt4, eight), floats([1, 1, 16, 2], (0..<32).map(Float.init))]) } }
    // Weights of one bit: 3 channels to 2, then 3 x 3 pixels
    final class Bits: NSObject, MPSCNNConvolutionDataSource {
        let about: MPSCNNConvolutionDescriptor, w: UnsafeMutablePointer<UInt32>
        init(_ v: [UInt32], _ size: Int, _ ins: Int, _ outs: Int) { about = MPSCNNConvolutionDescriptor(kernelWidth: size, kernelHeight: size, inputFeatureChannels: ins, outputFeatureChannels: outs); w = .allocate(capacity: v.count); for i in v.indices { w[i] = v[i] } }
        func dataType() -> MPSDataType { .uInt32 }
        func descriptor() -> MPSCNNConvolutionDescriptor { about }
        func weights() -> UnsafeMutableRawPointer { UnsafeMutableRawPointer(w) }
        func biasTerms() -> UnsafeMutablePointer<Float>? { nil }
        func load() -> Bool { true }
        func purge() {}
        func label() -> String? { "bits" }
        func copy(with zone: NSZone? = nil) -> Any { self }
    }
    for (n, t) in [("weights", MPSCNNBinaryConvolutionType.binaryWeights), ("XNOR", .XNOR), ("AND", .AND)] { for beta in [false, true] {
        let flags: MPSCNNBinaryConvolutionFlags = beta ? .useBetaScaling : .none, end = beta ? ", scaled" : ""
        c.note("bits, \(n)\(end)") { let k = MPSCNNBinaryConvolution(device: device, convolutionData: Bits([0b011, 0b110], 1, 3, 2), scaleValue: 2, type: t, flags: flags), v: [Float] = [2, -3, 5, -1, 0, 4], o = image(2, 1, 2); run { k.encode(commandBuffer: $0, sourceImage: image(2, 1, 3) { v[$0 * 3 + $2] }, destinationImage: o) }; return ["": numbers(o)] }
        c.note("bits, 3 x 3, \(n)\(end)") { let k = MPSCNNBinaryConvolution(device: device, convolutionData: Bits([1, 0, 1, 1, 0, 0, 0, 1, 1], 3, 1, 1), scaleValue: 1, type: t, flags: flags), o = image(4, 3); run { k.encode(commandBuffer: $0, sourceImage: image(4, 3) { x, y, _ in Float((x * 5 + y * 3) % 7) - 2.5 }, destinationImage: o) }; return ["": numbers(o)] }
    } }
    for (n, x, y) in [("in a row", 1, 0), ("window 3 x 3", 1, 1)] { c.note("correlation, \(n)") {
        let k = MPSNNLocalCorrelation(device: device, windowInX: x, windowInY: y, strideInX: 1, strideInY: 1), o = image(4, 2, (2 * x + 1) * (2 * y + 1)); run { k.encode(commandBuffer: $0, primaryImage: image(4, 2) { a, b, _ in Float(a + 4 * b + 1) }, secondaryImage: image(4, 2) { a, b, _ in Float(a * a + b + 1) }, destinationImage: o) }; return ["": numbers(o)]
    } }
    return c.out
}

// MARK: Smoothing ray traced pictures

/// 12 x 8 pixels: a near wall on the left, a far one on the right, under made-up noise
func smoothing() -> Section {
    let c = Graphs(), w = 12, h = 8
    func half(_ f: MTLPixelFormat, _ v: (Int, Int) -> [Float]) -> any MTLTexture {
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: f, width: w, height: h, mipmapped: false); d.usage = [.shaderRead, .shaderWrite]; let t = device.makeTexture(descriptor: d)!; var all: [Float16] = []
        for y in 0..<h { for x in 0..<w { all += v(x, y).map { Float16($0) } } }; t.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: &all, bytesPerRow: all.count / h * 2); return t
    }
    func back(_ t: any MTLTexture, _ n: Int) -> [Double] { var all = [Float16](repeating: 0, count: w * h * n); t.getBytes(&all, bytesPerRow: w * n * 2, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0); return all.map(Double.init) }
    func noise(_ s: Int) -> any MTLTexture { half(.rgba16Float) { x, y in let e = sin(Float(x * 7 + y * 31 + s * 13) * 1.37) * 0.2, v: Float = x < 6 ? 0.8 : 0.3; return [v + e, v + e * 0.5, v, 0.02] } }
    func empty(_ f: MTLPixelFormat, _ n: Int) -> any MTLTexture { half(f) { _, _ in .init(repeating: 0, count: n) } }
    let walls = half(.rgba16Float) { x, _ in x < 6 ? [1, 0, 0, 1] : [3, 1, 0, 0] }, slope = half(.rgba16Float) { x, _ in [1 + Float(x) * 0.1, 0, 0, 1] }, moved = half(.rg16Float) { _, _ in [1, 0] }, counts = half(.r16Float) { x, _ in [Float(x % 5)] }, moments = half(.rg16Float) { x, y in [0.5 + Float(x) * 0.01, 0.3 + Float(y) * 0.01] }
    c.note("defaults") {
        let k = MPSSVGF(device: device), a = MPSTemporalAA(device: device)
        return ["": [k.depthWeight, k.normalWeight, k.luminanceWeight, k.temporalReprojectionBlendFactor, k.reprojectionThreshold, k.varianceEstimationSigma, k.variancePrefilterSigma, k.bilateralFilterSigma, a.blendFactor].map(Double.init) + [k.minimumFramesForVarianceEstimation, k.varianceEstimationRadius, k.variancePrefilterRadius, k.bilateralFilterRadius, k.channelCount, k.channelCount2, Int(k.temporalWeighting.rawValue)].map(Double.init)]
    }
    for (n, motion, way) in [("still, average", false, MPSTemporalWeighting.average), ("still, moving average", false, .exponentialMovingAverage), ("moved, average", true, .average)] { c.note("reprojection, \(n)") {
        let k = MPSSVGF(device: device), o = empty(.rgba16Float, 4), m = empty(.rg16Float, 2), t = empty(.r16Float, 1); k.temporalWeighting = way
        run { k.encodeReprojection(to: $0, sourceTexture: noise(1), previousTexture: noise(2), destinationTexture: o, previousLuminanceMomentsTexture: moments, destinationLuminanceMomentsTexture: m, previousFrameCount: counts, destinationFrameCount: t, motionVectorTexture: motion ? moved : nil, depthNormalTexture: walls, previousDepthNormalTexture: walls) }
        return ["": back(o, 4), "moments": back(m, 2), "frames": back(t, 1)]
    } }
    for (n, d) in [("walls", walls), ("slope", slope)] {
        c.note("variance, \(n)") { let k = MPSSVGF(device: device), o = empty(.rgba16Float, 4); run { k.encodeVarianceEstimation(to: $0, sourceTexture: noise(1), luminanceMomentsTexture: moments, destinationTexture: o, frameCount: counts, depthNormalTexture: d) }; return ["": back(o, 4)] }
        for step in [1, 2] { c.note("filter, \(n), \(step) apart") { let k = MPSSVGF(device: device), o = empty(.rgba16Float, 4); run { k.encodeBilateralFilter(to: $0, stepDistance: step, sourceTexture: noise(1), destinationTexture: o, depthNormalTexture: d) }; return ["": back(o, 4)] } }
    }
    // One bright pixel and weights that let everything through, to see the kernel alone
    let dot = half(.rgba16Float) { x, y in x == 6 && y == 4 ? [1, 1, 1, 1] : [0, 0, 0, 0] }, flat = half(.rgba16Float) { _, _ in [1, 0, 0, 1] }
    for light in [Float(1000), 4] { c.note("filter, one pixel, \(Int(light))") { let k = MPSSVGF(device: device), o = empty(.rgba16Float, 4); k.luminanceWeight = light; run { k.encodeBilateralFilter(to: $0, stepDistance: 1, sourceTexture: dot, destinationTexture: o, depthNormalTexture: flat) }; return ["": back(o, 4)] } }
    c.note("filter, slope, one pixel") { let k = MPSSVGF(device: device), o = empty(.rgba16Float, 4); k.luminanceWeight = 1000; run { k.encodeBilateralFilter(to: $0, stepDistance: 1, sourceTexture: dot, destinationTexture: o, depthNormalTexture: slope) }; return ["": back(o, 4)] }
    let depth = half(.r16Float) { x, _ in [x < 6 ? 0.2 : 0.6] }
    for (n, motion, deep) in [("still", false, false), ("moved", true, false), ("moved, with depth", true, true)] { c.note("over time, \(n)") {
        let k = MPSTemporalAA(device: device), o = empty(.rgba16Float, 4); run { k.encode(to: $0, sourceTexture: noise(1), previousTexture: noise(2), destinationTexture: o, motionVectorTexture: motion ? moved : nil, depthTexture: deep ? depth : nil) }; return ["": back(o, 4)]
    } }
    return c.out
}

// MARK: A second look at what the first left open

/// Copies weights into matrices of the layer's own types, with a bias as a column.
func weightCopies() -> Section {
    let c = Graphs(), kinds = recurrentKinds()
    let ids: [(String, Int, MPSRNNMatrixId, Int, Int, MPSDataType)] = [
        ("one gate, input", 0, .SingleGateInputWeights, 2, 3, .float16), ("one gate, recurrent", 0, .singleGateRecurrentWeights, 2, 2, .float16), ("one gate, bias", 0, .singleGateBiasTerms, 2, 1, .float32),
        ("LSTM, forget input", 2, .lstmForgetGateInputWeights, 2, 3, .float16), ("LSTM, forget bias", 2, .lstmForgetGateBiasTerms, 2, 1, .float32), ("LSTM, forget memory", 2, .lstmForgetGateMemoryWeights, 2, 2, .float32), ("GRU, output input", 4, .gruOutputGateInputWeights, 2, 3, .float16)]
    for (n, i, id, rows, columns, type) in ids { c.note(n) {
        let found = NSMutableArray(), k = MPSRNNMatrixTrainingLayer(device: device, rnnDescriptor: kinds[i].1, trainableWeights: found), row = MPSMatrixDescriptor.rowBytes(forColumns: columns, dataType: type)
        let m = MPSMatrix(device: device, descriptor: MPSMatrixDescriptor(rows: rows, columns: columns, rowBytes: row, dataType: type))
        run { k.encodeCopyWeights(commandBuffer: $0, weights: found.compactMap { $0 as? MPSMatrix }, matrixId: id, matrix: m, copyFromWeightsToMatrix: true, matrixOffset: MTLOrigin(x: 0, y: 0, z: 0)) }
        return ["": (0..<rows * columns).map { let p = m.data.contents() + $0 / columns * row; return type == .float16 ? Double(p.load(fromByteOffset: $0 % columns * 2, as: Float16.self)) : Double(p.load(fromByteOffset: $0 % columns * 4, as: Float.self)) }]
    } }
    return c.out
}

/// Boxes with sizes above zero, in grids of other shapes and with other losses
func moreBoxes() -> Section {
    let c = Graphs(); typealias Loss = MPSCNNLossType
    /// Real boxes: cell, box, x, y, width, height, class
    func go(_ w: Int, _ h: Int, _ anchors: [Float], _ classes: Int, _ real: [(Int, Int, [Float], Int)], _ kinds: [Loss] = [.sigmoidCrossEntropy, .huber, .sigmoidCrossEntropy, .softMaxCrossEntropy], how: MPSCNNReductionType = .none, _ change: (MPSCNNYOLOLossDescriptor) -> Void = { _ in }) -> Section {
        let boxes = anchors.count / 2, each = 5 + classes, n = boxes * each, y = wild(w * h * n, 7); var t = [Float](repeating: 0, count: w * h * n)
        for (cell, box, place, kind) in real { let at = cell * n + box * each; for i in 0..<4 { t[at + i] = place[i] }; t[at + 4] = 1; t[at + 5 + kind] = 1 }
        let d = MPSCNNYOLOLossDescriptor.cnnLossDescriptor(withXYLossType: kinds[0], whLossType: kinds[1], confidenceLossType: kinds[2], classesLossType: kinds[3], reductionType: how, anchorBoxes: anchors.withUnsafeBufferPointer { Data(buffer: $0) }, numberOfAnchorBoxes: boxes)
        if kinds[3] == .softMaxCrossEntropy { d.classesLossDescriptor.numberOfClasses = classes }
        (d.scaleXY, d.scaleWH, d.scaleNoObject, d.scaleObject, d.scaleClass) = (1, 1, 1, 1, 1); change(d)
        let size = MTLSize(width: w, height: h, depth: n), k = MPSCNNYOLOLoss(device: device, lossDescriptor: d), to = image(w, h, n), l = MPSCNNLossLabels(device: device, lossImageSize: how == .none ? size : MTLSize(width: 1, height: 1, depth: 1), labelsDescriptor: MPSCNNLossDataDescriptor(data: t.withUnsafeBufferPointer { Data(buffer: $0) }, layout: .HeightxWidthxFeatureChannels, size: size)!, weightsDescriptor: nil)
        run { k.encode(commandBuffer: $0, sourceImage: image(w, h, n) { y[($1 * w + $0) * n + $2] }, labels: l, destinationImage: to) }; return ["gradient": numbers(to), "loss": numbers(l.lossImage())]
    }
    let one: [(Int, Int, [Float], Int)] = [(0, 0, [0.4, 0.6, 0.5, 0.4], 0)], two: [(Int, Int, [Float], Int)] = [(1, 0, [0.3, 0.7, 0.6, 0.5], 1), (3, 0, [0.6, 0.2, 0.3, 0.8], 2)]
    c.note("1 x 1, one box") { go(1, 1, [0.5, 0.6], 2, one) }
    c.note("1 x 1, one box, one class") { go(1, 1, [0.5, 0.6], 1, one) }
    c.note("1 x 1, one box, three classes") { go(1, 1, [0.5, 0.6], 3, one) }
    c.note("2 x 1, one box") { go(2, 1, [0.5, 0.6], 2, one) }
    c.note("2 x 2, one box") { go(2, 2, [0.5, 0.6], 2, one) }
    c.note("2 x 2, two boxes") { go(2, 2, [0.5, 0.6, 0.3, 0.2], 2, one) }
    c.note("2 x 2, two boxes, second") { go(2, 2, [0.5, 0.6, 0.3, 0.2], 2, [(3, 1, [0.4, 0.6, 0.5, 0.4], 0)]) }
    c.note("3 x 2, one box, three classes") { go(3, 2, [0.5, 0.6], 3, two) }
    c.note("3 x 2, sum") { go(3, 2, [0.5, 0.6], 3, two, how: .sum) }; c.note("3 x 2, mean") { go(3, 2, [0.5, 0.6], 3, two, how: .mean) }
    c.note("3 x 2, used") { go(3, 2, [0.5, 0.6], 3, two, how: .sumByNonZeroWeights) }
    c.note("3 x 2, squared") { go(3, 2, [0.5, 0.6], 3, two, [.meanSquaredError, .meanSquaredError, .meanSquaredError, .meanSquaredError]) }
    c.note("3 x 2, absolute") { go(3, 2, [0.5, 0.6], 3, two, [.meanAbsoluteError, .meanAbsoluteError, .meanAbsoluteError, .sigmoidCrossEntropy]) }
    c.note("3 x 2, large boxes") { go(3, 2, [2, 3], 3, two) }
    c.note("3 x 2, any overlap counts") { go(3, 2, [2, 3], 3, two) { $0.minIOUForObjectPresence = 0.1; $0.maxIOUForObjectAbsence = 0.05 } }
    c.note("3 x 2, scales") { go(3, 2, [0.5, 0.6], 3, two) { ($0.scaleXY, $0.scaleWH, $0.scaleNoObject, $0.scaleObject, $0.scaleClass) = (2, 3, 5, 7, 11) } }
    return c.out
}

/// Smoothing again, with counts in whole numbers, motion as a share of the picture and weights other than the usual ones
func moreSmoothing() -> Section {
    let c = Graphs(), w = 12, h = 8
    func half(_ f: MTLPixelFormat, _ v: (Int, Int) -> [Float]) -> any MTLTexture {
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: f, width: w, height: h, mipmapped: false); d.usage = [.shaderRead, .shaderWrite]; let t = device.makeTexture(descriptor: d)!; var all: [Float16] = []
        for y in 0..<h { for x in 0..<w { all += v(x, y).map { Float16($0) } } }; t.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: &all, bytesPerRow: all.count / h * 2); return t
    }
    func whole(_ v: (Int, Int) -> Int) -> any MTLTexture {
        let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .r16Uint, width: w, height: h, mipmapped: false); d.usage = [.shaderRead, .shaderWrite]; let t = device.makeTexture(descriptor: d)!; var all: [UInt16] = []
        for y in 0..<h { for x in 0..<w { all.append(UInt16(v(x, y))) } }; t.replace(region: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0, withBytes: &all, bytesPerRow: w * 2); return t
    }
    func back(_ t: any MTLTexture, _ n: Int) -> [Double] { var all = [Float16](repeating: 0, count: w * h * n); t.getBytes(&all, bytesPerRow: w * n * 2, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0); return all.map(Double.init) }
    func backWhole(_ t: any MTLTexture) -> [Double] { var all = [UInt16](repeating: 0, count: w * h); t.getBytes(&all, bytesPerRow: w * 2, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0); return all.map(Double.init) }
    func noise(_ s: Int) -> any MTLTexture { half(.rgba16Float) { x, y in let e = sin(Float(x * 7 + y * 31 + s * 13) * 1.37) * 0.2, v: Float = x < 6 ? 0.8 : 0.3; return [v + e, v + e * 0.5, v, 0.02] } }
    func empty(_ f: MTLPixelFormat, _ n: Int) -> any MTLTexture { half(f) { _, _ in .init(repeating: 0, count: n) } }
    func motion(_ x: Float, _ y: Float) -> any MTLTexture { half(.rg16Float) { _, _ in [x / Float(w), y / Float(h)] } }
    let walls = half(.rgba16Float) { x, _ in x < 6 ? [1, 0, 0, 1] : [3, 1, 0, 0] }, slope = half(.rgba16Float) { x, _ in [1 + Float(x) * 0.1, 0, 0, 1] }
    let flat = half(.rgba16Float) { _, _ in [1, 0, 0, 1] }, bent = half(.rgba16Float) { x, y in let a = Float(x + y) * 0.1; return [1, sin(a), 0, cos(a)] }
    let moments = half(.rg16Float) { x, y in [0.5 + Float(x) * 0.01, 0.3 + Float(y) * 0.01] }
    func reproject(_ k: MPSSVGF, _ m: (any MTLTexture)?, _ now: any MTLTexture, _ before: any MTLTexture) -> Section {
        let o = empty(.rgba16Float, 4), q = empty(.rg16Float, 2), t = whole { _, _ in 0 }
        run { k.encodeReprojection(to: $0, sourceTexture: noise(1), previousTexture: noise(2), destinationTexture: o, previousLuminanceMomentsTexture: moments, destinationLuminanceMomentsTexture: q, previousFrameCount: whole { x, y in (x + y) % 7 }, destinationFrameCount: t, motionVectorTexture: m, depthNormalTexture: now, previousDepthNormalTexture: before) }
        return ["": back(o, 4), "moments": back(q, 2), "frames": backWhole(t)]
    }
    for (n, way) in [("average", MPSTemporalWeighting.average), ("moving average", .exponentialMovingAverage)] { c.note("reprojection, still, \(n)") { let k = MPSSVGF(device: device); k.temporalWeighting = way; return reproject(k, nil, flat, flat) } }
    for (n, x, y) in [("one to the right", 1, 0), ("one down", 0, 1), ("half", 0.5, 0), ("a quarter both ways", 0.25, -0.25)] as [(String, Float, Float)] { c.note("reprojection, \(n)") { reproject(MPSSVGF(device: device), motion(x, y), flat, flat) }; c.note("reprojection, \(n), walls") { reproject(MPSSVGF(device: device), motion(x, y), walls, walls) } }
    // Depths and normals that are off by a little more from pixel to pixel
    for limit in [Float(0.01), 0.1] {
        for deep in [Float(1), 4] { c.note("reprojection, depth, \(deep), \(limit)") { let k = MPSSVGF(device: device); k.reprojectionThreshold = limit; return reproject(k, nil, half(.rgba16Float) { _, _ in [deep, 0, 0, 1] }, half(.rgba16Float) { x, y in [deep + Float(x + y * 12) * 0.005, 0, 0, 1] }) } }
        c.note("reprojection, normals, \(limit)") { let k = MPSSVGF(device: device); k.reprojectionThreshold = limit; return reproject(k, nil, flat, half(.rgba16Float) { x, y in let a = Float(x + y * 12) * 0.02; return [1, sin(a), 0, cos(a)] }) }
    }
    for least in [4, 2] { c.note("variance, frames, \(least)") { let k = MPSSVGF(device: device), o = empty(.rgba16Float, 4); k.minimumFramesForVarianceEstimation = least; run { k.encodeVarianceEstimation(to: $0, sourceTexture: noise(1), luminanceMomentsTexture: moments, destinationTexture: o, frameCount: whole { x, _ in x % 7 }, depthNormalTexture: flat) }; return ["": back(o, 4)] } }
    for (n, s) in [("slope", slope), ("bent", bent)] { for (deep, turn) in [(Float(1), Float(128)), (3, 8)] { c.note("filter, \(n), \(Int(deep))") { let k = MPSSVGF(device: device), o = empty(.rgba16Float, 4); k.depthWeight = deep; k.normalWeight = turn; run { k.encodeBilateralFilter(to: $0, stepDistance: 1, sourceTexture: noise(1), destinationTexture: o, depthNormalTexture: s) }; return ["": back(o, 4)] } } }
    c.note("filter, one channel") { let k = MPSSVGF(device: device), o = empty(.rgba16Float, 4); k.channelCount = 1; run { k.encodeBilateralFilter(to: $0, stepDistance: 1, sourceTexture: noise(1), destinationTexture: o, depthNormalTexture: flat) }; return ["": back(o, 4)] }
    let step = half(.r16Float) { x, _ in [x < 6 ? 0.2 : 0.6] }, deep = half(.r16Float) { x, y in [0.5 + Float((x * 5 + y * 3) % 11) * 0.02] }, each = half(.rg16Float) { x, y in [Float(x % 3 - 1) / 12, Float(y % 3 - 1) / 8] }
    for (n, m, z) in [("depth only", nil, step), ("no motion", motion(0, 0), nil), ("one to the right", motion(1, 0), nil), ("one down", motion(0, 1), nil), ("half", motion(0.5, 0.25), nil), ("own motion", each, nil), ("own motion, step", each, step), ("own motion, depths", each, deep)] as [(String, (any MTLTexture)?, (any MTLTexture)?)] { c.note("over time, \(n)") {
        let k = MPSTemporalAA(device: device), o = empty(.rgba16Float, 4); run { k.encode(to: $0, sourceTexture: noise(1), previousTexture: noise(2), destinationTexture: o, motionVectorTexture: m, depthTexture: z) }; return ["": back(o, 4)]
    } }
    return c.out
}


let sections: [(String, () -> Section)] = [("train-recurrent", recurrent), ("train-recurrent-weights", recurrentTraining), ("train-boxes", boxLoss), ("train-small", smallNumbers), ("train-smooth", smoothing), ("train-copies", weightCopies), ("train-boxes-more", moreBoxes), ("train-smooth-more", moreSmoothing),
    ("train-losses", losses), ("train-optimizers", optimizers), ("train-graphs", trainingGraphs), ("about", about), ("memory", memory), ("pictures", pictures), ("filters", filters), ("scaling", scaling), ("lookup", lookup), ("matrices", matrices), ("transposed", transposed), ("transposed-same", { transposed(.sizeSame) }),
    ("transposed-full", { transposed(.sizeFull) }), ("transposed-valid", { transposed([]) }), ("padding", padding), ("upsampling", upsampling), ("models", models), ("shapes", shapes), ("folding", folding), ("folding-part", foldingPart), ("pad-zero", { padding(.zero) }), ("pad-clamp", { padding(.clamp) }), ("pad-constant", { padding(.constant) }),
    ("pad-mirror", { padding(.mirror) }), ("pad-mirror-edge", { padding(.mirrorWithEdge) }), ("reshaping", reshaping), ("resizing", resizing), ("regions", regions), ("comparing", comparing), ("gram", gram), ("groups", groups), ("grid", grid), ("weighted", weighted),
    ("defaults", defaults), ("arrays", arrays), ("array-shapes", arrayShapes), ("array-memory", arrayMemory), ("array-buffer", arrayBuffer), ("array-math", arrayMath), ("array-sums", arraySums),
    ("graph-math", graphMath), ("graph-math-fed", graphMathFed), ("graph-windows", graphWindows), ("graph-windows-fed", graphWindowsFed), ("graph-grid", graphGrid), ("graph-recurrent", graphRecurrent), ("graph-activations", graphActivations), ("graph-random", graphRandom), ("graph-fourier", graphFourier), ("graph-sparse", graphSparse), ("graph-boxes", graphBoxes)]
nonisolated(unsafe) var current = ""
/// What is there so far, in case Metal stops the app
func save(_ all: Section) {
    try! JSONSerialization.data(withJSONObject: all, options: [.sortedKeys, .prettyPrinted]).write(to: file(current))
}
func file(_ section: String) -> URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("metal-probe-\(section).json") }

@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let text = UITextView(), page = UIViewController(), only = UserDefaults.standard.string(forKey: "section")
        text.isEditable = false; text.font = .monospacedSystemFont(ofSize: 10, weight: .regular); text.text = "Metal, in numbers\n"
        for (name, section) in sections where only == nil || only == name {
            current = name
            let all = section(); save(all); try! Data(name.utf8).write(to: file(name).deletingLastPathComponent().appendingPathComponent("finished.txt"))
            text.text += "\(name): \(all.count) entries\n"
        }
        text.text += "done"
        page.view = text
        window = UIWindow(frame: UIScreen.main.bounds); window?.rootViewController = page; window?.makeKeyAndVisible()
        return true
    }
}
