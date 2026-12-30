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

func transposed() -> Section {
    var out = Section()
    for (w, h) in [(2, 2), (3, 3), (3, 2), (4, 4)] { for stride in [1, 2] {
        let name = "kernel \(w)x\(h) stride \(stride)"
        func layer() -> MPSCNNConvolutionTranspose { MPSCNNConvolutionTranspose(device: device, weights: Counting(w, h, stride: stride)) }
        // One bright pixel, into a result that has room on every side
        func draw(_ change: (MPSCNNConvolutionTranspose) -> Void) -> [Double] {
            let l = layer(), to = image(9, 9); change(l); run { l.encode(commandBuffer: $0, sourceImage: point(5, 5, 2, 2), destinationImage: to) }; return numbers(to)
        }
        out[name] = draw { _ in }
        out[name + ", kernelOffsetX 1"] = draw { $0.kernelOffsetX = 1 }
        out[name + ", offset 1"] = draw { $0.offset = MPSOffset(x: 1, y: 0, z: 0) }
        for (method, kind) in [("same", MPSNNPaddingMethod.sizeSame), ("valid", []), ("full", .sizeFull)] {
            let l = layer(), from = image(3, 3) { x, y, _ in Float(y * 3 + x + 1) }
            l.padding = MPSNNDefaultPadding(method: kind)
            var to: MPSImage?
            run { b in l.destinationImageAllocator = MPSImage.defaultAllocator(); to = l.encode(commandBuffer: b, sourceImage: from) }
            out[name + ", " + method] = numbers(to!)
            out[name + ", " + method + ", offsets"] = [l.offset.x, l.offset.y, l.kernelOffsetX, l.kernelOffsetY].map(Double.init)
        }
    } }
    let l = MPSCNNConvolutionTranspose(device: device, weights: Counting(2, 1, 2, 3)), to = image(5, 1, 3)
    run { l.encode(commandBuffer: $0, sourceImage: image(3, 1, 2) { x, _, c in x == 1 && c == 1 ? 1 : 0 }, destinationImage: to) }
    out["2 channels to 3"] = numbers(to)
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

let sections: [(String, () -> Section)] = [("about", about), ("memory", memory), ("pictures", pictures), ("filters", filters), ("transposed", transposed), ("padding", padding), ("upsampling", upsampling), ("models", models)]

@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let text = UITextView(), page = UIViewController(), folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0], only = UserDefaults.standard.string(forKey: "section")
        text.isEditable = false; text.font = .monospacedSystemFont(ofSize: 10, weight: .regular); text.text = "Metal, in numbers\n"
        for (name, section) in sections where only == nil || only == name {
            let all = section()
            do {
                try JSONSerialization.data(withJSONObject: all, options: [.sortedKeys, .prettyPrinted]).write(to: folder.appendingPathComponent("metal-probe-\(name).json"))
                text.text += "\(name): \(all.count) entries\n"
            } catch { text.text += "\(name): \(error)\n" }
        }
        text.text += "done"
        page.view = text
        window = UIWindow(frame: UIScreen.main.bounds); window?.rootViewController = page; window?.makeKeyAndVisible()
        return true
    }
}
