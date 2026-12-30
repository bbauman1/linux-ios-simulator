import CoreVideo
import Foundation
import IOSurface
import Metal

// Metal textures and pixel buffers on one IOSurface, and what this device declines.
@main struct Main {
  static let device = MTLCreateSystemDefaultDevice()!
  static func wrapped(_ library: any MTLLibrary, _ reflection: AutoreleasingUnsafeMutablePointer<MTLAutoreleasedComputePipelineReflection?>?) throws -> any MTLComputePipelineState {
    try device.makeComputePipelineState(function: library.makeFunction(name: "invert")!, options: [.argumentInfo], reflection: reflection)
  }
  static func main() throws {
    // A shader writes into a surface, and everybody sees it
    let s = IOSurface(properties: [.width: 20, .height: 10, .bytesPerElement: 4, .pixelFormat: kCVPixelFormatType_32BGRA])!
    let row = s.bytesPerRow
    for y in 0..<10 { for x in 0..<20 { (s.baseAddress + y * row + x * 4).storeBytes(of: SIMD4<UInt8>(10, 20, 30, 255), as: SIMD4<UInt8>.self) } }
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: 20, height: 10, mipmapped: false); d.usage = [.shaderRead, .shaderWrite]
    let t = device.makeTexture(descriptor: d, iosurface: s, plane: 0)!
    check(t.iosurface === s, "its surface"); same(t.iosurfacePlane, 0, "its plane"); check(t.makeTextureView(pixelFormat: .bgra8Unorm)?.iosurface === s, "a view's surface")
    check(device.makeTexture(descriptor: d)?.iosurface == nil, "no surface")
    let library = try device.makeLibrary(source: """
      #include <metal_stdlib>
      using namespace metal;
      kernel void invert(texture2d<float, access::read_write> t [[texture(0)]], uint2 p [[thread_position_in_grid]]) { float4 c = t.read(p); t.write(float4(1 - c.rgb, c.a), p); }
      """, options: nil)
    var seen: MTLAutoreleasedComputePipelineReflection?
    let invert = try withUnsafeMutablePointer(to: &seen) { try wrapped(library, AutoreleasingUnsafeMutablePointer($0)) }
    check(seen?.bindings.first?.name == "t", "reflection through an Objective-C pointer")
    let b = device.makeCommandQueue()!.makeCommandBuffer()!, e = b.makeComputeCommandEncoder()!
    e.setComputePipelineState(invert); e.setTexture(t, index: 0); e.dispatchThreads(MTLSize(width: 20, height: 10, depth: 1), threadsPerThreadgroup: MTLSize(width: 4, height: 4, depth: 1)); e.endEncoding(); b.commit(); b.waitUntilCompleted()
    same((s.baseAddress + 9 * row + 19 * 4).load(as: SIMD4<UInt8>.self), SIMD4(245, 235, 225, 255), "the shader wrote into the surface")

    var made: Unmanaged<CVPixelBuffer>?
    same(CVPixelBufferCreateWithIOSurface(nil, s, nil, &made), kCVReturnSuccess, "a pixel buffer on it")
    let p = made!.takeRetainedValue()
    same(CVPixelBufferGetWidth(p), 20, "width"); same(CVPixelBufferGetBytesPerRow(p), row, "rows"); check(CVPixelBufferGetBaseAddress(p) == s.baseAddress, "the same memory")
    check(CVPixelBufferGetIOSurface(p)?.takeUnretainedValue() === s, "and back"); check(!CVPixelBufferIsPlanar(p), "no planes")
    let odd = IOSurface(properties: [.width: 20, .height: 10, .bytesPerElement: 4, .pixelFormat: 1234])!
    same(CVPixelBufferCreateWithIOSurface(nil, odd, nil, &made), kCVReturnInvalidPixelFormat, "a format nobody knows"); check(made == nil, "nothing made")

    // Pixel buffers that ask for a surface, with two planes
    var q: CVPixelBuffer?
    same(CVPixelBufferCreate(nil, 21, 11, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, [kCVPixelBufferIOSurfacePropertiesKey: [:] as NSDictionary] as NSDictionary, &q), kCVReturnSuccess, "with a surface")
    let two = CVPixelBufferGetIOSurface(q)!.takeUnretainedValue()
    same(two.planeCount, 2, "planes"); same(two.pixelFormat, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, "format"); same(CVPixelBufferGetPlaneCount(q!), 2, "planes of the buffer")
    same(two.widthOfPlane(at: 1), 11, "colors are half as wide"); same(two.heightOfPlane(at: 1), 6, "and high"); same(CVPixelBufferGetWidthOfPlane(q!, 1), 11, "the same from the buffer")
    check(CVPixelBufferGetBaseAddressOfPlane(q!, 1) == two.baseAddressOfPlane(at: 1) && CVPixelBufferGetBytesPerRowOfPlane(q!, 1) == two.bytesPerRowOfPlane(at: 1), "the second plane's place")
    let c = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rg8Unorm, width: 11, height: 6, mipmapped: false), colors = device.makeTexture(descriptor: c, iosurface: two, plane: 1)!
    same(colors.iosurfacePlane, 1, "the texture's plane"); var some: [UInt8] = [7, 9]; colors.replace(region: MTLRegionMake2D(10, 5, 1, 1), mipmapLevel: 0, withBytes: &some, bytesPerRow: 2)
    same((CVPixelBufferGetBaseAddressOfPlane(q!, 1)! + 5 * two.bytesPerRowOfPlane(at: 1) + 20).load(as: SIMD2<UInt8>.self), SIMD2(7, 9), "written through the texture")
    c.width = 12; check(device.makeTexture(descriptor: c, iosurface: two, plane: 1) == nil, "wider than the plane"); check(device.makeTexture(descriptor: d, iosurface: s, plane: 1) == nil, "no such plane")
    var plain: CVPixelBuffer?; CVPixelBufferCreate(nil, 4, 4, kCVPixelFormatType_32BGRA, nil, &plain); check(CVPixelBufferGetIOSurface(plain) == nil, "nobody asked for one")
    weak var gone: IOSurface?; do { let short = IOSurface(properties: [.width: 4, .height: 4, .bytesPerElement: 4])!; gone = short; let u = device.makeTexture(descriptor: { d.width = 4; d.height = 4; return d }(), iosurface: short, plane: 0); check(u != nil, "small") }
    check(gone == nil, "the surface goes with its texture")

    // What is declined
    check(!device.supportsRasterizationRateMap(layerCount: 1), "no rate maps")
    let map = MTLRasterizationRateMapDescriptor(screenSize: MTLSize(width: 100, height: 50, depth: 0), layer: .init(horizontal: [1, 0.5, 1], vertical: [0.25, 1]), label: "map")
    same(map.layerCount, 1, "layers"); same(map.layers[0]!.horizontal[1], 0.5, "a rate"); same(map.layer(at: 0)!.sampleCount.height, 2, "rows")
    let copy = map.copy() as! MTLRasterizationRateMapDescriptor; copy.layers[0]!.vertical[0] = 1; same(map.layers[0]!.vertical[0], 0.25, "a copy is its own"); check(device.makeRasterizationRateMap(descriptor: map) == nil, "declined")
    let tile = MTLTileRenderPipelineDescriptor(); tile.tileFunction = library.makeFunction(name: "invert"); tile.colorAttachments[0].pixelFormat = .bgra8Unorm
    do { _ = try device.makeRenderPipelineState(tileDescriptor: tile, options: [], reflection: nil); check(false, "tile shaders") } catch { check((error as? MTLLibraryError)?.code == .unsupported, "tile shaders: \(error)") }
    var places = [MTLSamplePosition](repeating: .init(x: 0, y: 0), count: 2); device.__getDefaultSamplePositions(&places, count: 2); same(places[0].x, 0.75, "sample places")
    finish("Shared memory")
  }
}
