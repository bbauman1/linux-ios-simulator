import CoreGraphics
import Foundation
import MetalPerformanceShaders

// Pictures from one color space to another. The numbers come from the matrices and curves of the standards.
@main struct Main {
  static let device = MTLCreateSystemDefaultDevice()!, queue = device.makeCommandQueue()!
  static func texture(_ v: [SIMD4<Float>]) -> any MTLTexture {
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba32Float, width: v.count, height: 1, mipmapped: false); d.usage = [.shaderRead, .shaderWrite]
    let t = device.makeTexture(descriptor: d)!; t.replace(region: MTLRegionMake2D(0, 0, v.count, 1), mipmapLevel: 0, withBytes: v, bytesPerRow: v.count * 16); return t
  }
  static func convert(_ v: [SIMD4<Float>], _ from: CFString, _ to: CFString, _ a: MPSAlphaType = .nonPremultiplied, _ b: MPSAlphaType? = nil) -> [SIMD4<Float>] {
    let info = CGColorConversionInfo(src: CGColorSpace(name: from)!, dst: CGColorSpace(name: to)!)!, source = texture(v), target = texture(v), c = queue.makeCommandBuffer()!
    MPSImageConversion(device: device, srcAlpha: a, destAlpha: b ?? a, backgroundColor: nil, conversionInfo: info).encode(commandBuffer: c, sourceTexture: source, destinationTexture: target); c.commit(); c.waitUntilCompleted()
    var out = v; target.getBytes(&out, bytesPerRow: v.count * 16, from: MTLRegionMake2D(0, 0, v.count, 1), mipmapLevel: 0); return out
  }
  static func near(_ a: SIMD4<Float>, _ b: SIMD4<Float>, _ by: Float = 0.002) -> Bool { let d = a - b; return (0..<4).allSatisfy { abs(d[$0]) <= by } }
  static func main() {
    let s = CGColorSpace.sRGB, line = CGColorSpace.linearSRGB, p3 = CGColorSpace.displayP3
    let half = convert([SIMD4(0.5, 0.5, 0.5, 1), SIMD4(1, 0, 0, 0.25)], s, line)
    check(near(half[0], SIMD4(0.2140, 0.2140, 0.2140, 1)), "sRGB to light: \(half[0])"); check(near(half[1], SIMD4(1, 0, 0, 0.25)), "alpha stays: \(half[1])")
    let red = convert([SIMD4(1, 0, 0, 1), SIMD4(1, 1, 1, 1)], s, p3)
    check(near(red[0], SIMD4(0.9175, 0.2003, 0.1386, 1)), "sRGB's red in Display P3: \(red[0])"); check(near(red[1], SIMD4(1, 1, 1, 1)), "white stays white: \(red[1])")
    let wide = convert([SIMD4(1, 0, 0, 1)], p3, s)[0], open = convert([SIMD4(1, 0, 0, 1)], p3, CGColorSpace.extendedSRGB)[0]
    check(near(wide, SIMD4(1, 0, 0, 1)), "P3's red cut to sRGB: \(wide)"); check(near(open, SIMD4(1.0930, -0.2267, -0.1501, 1), 0.003), "P3's red in extended sRGB: \(open)")
    // Premultiplied colors are divided by their alpha before the curve, and multiplied again.
    let soft = convert([SIMD4(0.25, 0.25, 0.25, 0.5), .zero], s, line, .premultiplied)
    check(near(soft[0], SIMD4(0.1070, 0.1070, 0.1070, 0.5)), "premultiplied: \(soft[0])"); check(soft[1] == .zero, "nothing stays nothing: \(soft[1])")
    let both = convert([SIMD4(0.5, 0.5, 0.5, 0.5)], s, line, .nonPremultiplied, .premultiplied)[0]; check(near(both, SIMD4(0.1070, 0.1070, 0.1070, 0.5)), "alpha changes too: \(both)")
    let same = convert([SIMD4(0.3, 0.6, 0.9, 0.7)], s, s)[0]; check(near(same, SIMD4(0.3, 0.6, 0.9, 0.7), 1e-6), "one space: \(same)")
    finish("color conversion")
  }
}
