import Foundation
import Metal

@main struct Main {
  static let device = MTLCreateSystemDefaultDevice()!
  static func make(_ f: MTLPixelFormat, _ w: Int, _ h: Int, levels: Int = 1) -> (any MTLTexture)? {
    let d = MTLTextureDescriptor(); d.pixelFormat = f; d.width = w; d.height = h; d.mipmapLevelCount = levels; return device.makeTexture(descriptor: d)
  }
  static func pixel(_ t: any MTLTexture, _ x: Int, _ y: Int, level: Int = 0) -> [Int] { var v = SIMD4<Float>(); _simRow(t, level: level, x: x, y: y, &v, 1, write: false); return (0..<4).map { v[$0] }.map { Int(($0 * 255).rounded()) } }
  static func fill(_ t: any MTLTexture, _ bytes: [UInt8], row: Int) { t.replace(region: MTLRegionMake2D(0, 0, t.width, t.height), mipmapLevel: 0, withBytes: bytes, bytesPerRow: row) }
  static func u32(_ v: [Int]) -> [UInt8] { v.flatMap { v in (0..<4).map { UInt8(v >> ($0 * 8) & 255) } } }

  static func main() throws {
    // What Arm's astcenc makes of two blocks of 6 x 6 pixels, both next to each other
    let first: [UInt8] = [4, 73, 128, 39, 25, 119, 113, 249, 236, 231, 72, 144, 207, 108, 160, 163], second: [UInt8] = [24, 65, 227, 107, 40, 50, 90, 229, 201, 142, 70, 118, 148, 207, 91, 60]
    let astc = make(.astc_6x6_ldr, 12, 6)!; fill(astc, first + second, row: 32)
    same([pixel(astc, 0, 0), pixel(astc, 5, 0), pixel(astc, 2, 3), pixel(astc, 5, 5)], [[139, 139, 69, 209], [57, 116, 69, 116], [139, 139, 69, 209], [186, 104, 163, 116]], "ASTC")
    same([pixel(astc, 6, 0), pixel(astc, 11, 0), pixel(astc, 8, 3), pixel(astc, 11, 5)], [[201, 148, 94, 13], [201, 147, 93, 185], [201, 148, 93, 128], [201, 148, 94, 70]], "ASTC, two parts")
    let edge = make(.astc_6x6_ldr, 8, 3)!; fill(edge, first + second, row: 32); same([pixel(edge, 2, 2), pixel(edge, 6, 0)], [pixel(astc, 2, 2), pixel(astc, 6, 0)], "a texture that ends inside a block")
    same(astc.pixelFormat, .astc_6x6_ldr, "it says its own format")
    for f in [204, 205, 206, 207, 208, 210, 211, 212, 213, 214, 215, 216, 217, 218, 186, 200] as [UInt] {
      let t = make(MTLPixelFormat(rawValue: f)!, 13, 13)!, one: [UInt8] = [0xFC, 0xFD, 255, 255, 255, 255, 255, 255, 0, 255, 0, 0, 0, 0, 255, 255]
      fill(t, (0..<16).flatMap { _ in one }, row: 64); check(pixel(t, 12, 12) == [255, 0, 0, 255], "one color, format \(f)")
    }

    // BC1: red and blue ends, and the two colors between them, a row each
    let bc1: [UInt8] = [0x00, 0xF8, 0x1F, 0x00, 0x00, 0x55, 0xAA, 0xFF], b = make(.bc1_rgba, 4, 4)!; fill(b, bc1, row: 8)
    same((0..<4).map { pixel(b, 1, $0) }, [[255, 0, 0, 255], [0, 0, 255, 255], [170, 0, 85, 255], [85, 0, 170, 255]], "BC1")
    let bc4 = make(.bc4_rUnorm, 4, 4)!; fill(bc4, [255, 0, 0, 0, 0, 0, 0, 0b0010_0100], row: 8); same([pixel(bc4, 0, 0)[0], pixel(bc4, 3, 3)[0]], [255, 0], "BC4")
    let bc5 = make(.bc5_rgSnorm, 4, 4)!; fill(bc5, [127, 0, 0, 0, 0, 0, 0, 0, 0x81, 0, 0, 0, 0, 0, 0, 0], row: 16); same(Array(pixel(bc5, 2, 2)[0..<2]), [255, -255], "BC5 with signs")
    // ETC2: one base color for both halves, and the smallest steps up and down
    let etc = make(.etc2_rgb8, 4, 4)!; fill(etc, [0x80, 0x40, 0x20, 0b0000_0010, 0, 0, 0, 0], row: 8); same(pixel(etc, 0, 0), [0x84 + 2, 0x42 + 2, 0x21 + 2, 255], "ETC2")
    let eac = make(.eac_r11Snorm, 4, 4)!; fill(eac, [0x81, 0, 0, 0, 0, 0, 0, 0], row: 8); check(pixel(eac, 0, 0)[0] < -250, "EAC with signs: \(pixel(eac, 0, 0))")
    let plain = make(.eac_r11Unorm, 4, 4)!; fill(plain, [255, 0, 0, 0, 0, 0, 0, 0], row: 8); same(pixel(plain, 3, 3)[0], 254, "EAC: 2041 of 2047")

    // Copied from a buffer, and between textures
    let buffer = device.makeBuffer(bytes: first + second, length: 32, options: [])!, there = make(.astc_6x6_ldr, 12, 6)!, copy = make(.astc_6x6_ldr, 12, 6)!, commands = device.makeCommandQueue()!.makeCommandBuffer()!, blit = commands.makeBlitCommandEncoder()!
    blit.copy(from: buffer, sourceOffset: 0, sourceBytesPerRow: 32, sourceBytesPerImage: 32, sourceSize: MTLSize(width: 12, height: 6, depth: 1), to: there, destinationSlice: 0, destinationLevel: 0, destinationOrigin: MTLOrigin()); blit.copy(from: there, to: copy)
    blit.endEncoding(); commands.commit(); commands.waitUntilCompleted(); same([pixel(copy, 5, 5), pixel(copy, 11, 0)], [pixel(astc, 5, 5), pixel(astc, 11, 0)], "copies")
    let view = astc.makeTextureView(pixelFormat: .astc_6x6_srgb); check(view != nil && pixel(view!, 0, 0)[0] < 100, "the same pixels as sRGB")
    check(make(.pvrtc_rgba_4bpp, 12, 8) == nil && make(.astc_4x4_hdr, 8, 8) == nil, "formats that don't work here")

    // Files. KTX with two levels, KTX 2, and PVR
    let magic: [UInt8] = [0xAB, 0x4B, 0x54, 0x58, 0x20], end: [UInt8] = [0xBB, 0x0D, 0x0A, 0x1A, 0x0A]
    let ktx = magic + [0x31, 0x31] + end + u32([0x0403_0201, 0, 1, 0, 0x93B4, 0x1908, 12, 6, 0, 0, 1, 2, 0, 32]) + first + second + u32([16]) + second
    let one = try _simTexture(file: Data(ktx), device: device, srgb: nil) { _ in }; check(one?.mipmapLevelCount == 2 && one?.pixelFormat == .astc_6x6_ldr, "KTX"); if let one { same([pixel(one, 5, 5), pixel(one, 0, 0, level: 1)], [pixel(astc, 5, 5), pixel(astc, 6, 0)], "its pixels") }
    let ktx2 = magic + [0x32, 0x30] + end + u32([165, 1, 12, 6, 0, 0, 1, 1, 0]) + u32([0, 0, 0, 0, 0, 0, 0, 0]) + u32([104, 0, 32, 0, 32, 0]) + first + second
    let two = try _simTexture(file: Data(ktx2), device: device, srgb: true) { $0.usage = .shaderRead }; check(two?.pixelFormat == .astc_6x6_srgb, "KTX 2: \(two?.pixelFormat as Any)")
    let pvr = u32([0x0352_5650, 0, 31, 0, 0, 0, 6, 12, 1, 1, 1, 1, 0]) + first + second
    let three = try _simTexture(file: Data(pvr), device: device, srgb: nil) { _ in }; check(three.map { pixel($0, 11, 0) } == pixel(astc, 11, 0), "PVR")
    check(try _simTexture(file: Data([1, 2, 3]), device: device, srgb: nil) { _ in } == nil, "another file")
    do { _ = try _simTexture(file: Data(ktx.dropLast(20)), device: device, srgb: nil) { _ in }; check(false, "a file that is cut off") } catch { check(true, "") }

    // PVRTC: sums over all pixels, which an independent decoder (texture2ddecoder) gives for the same bytes
    var seed = 7; let noise = (0..<256).map { _ in seed = (seed * 1_103_515_245 + 12345) & 0x7FFF_FFFF; return UInt8(seed >> 16 & 255) }
    func sum(_ t: any MTLTexture) -> Int { var h = 0; for y in 0..<t.height { for x in 0..<t.width { for v in pixel(t, x, y) { h = (h * 31 + v) & 0xFFFF_FFFF } } }; return h }
    let four = make(.pvrtc_rgba_4bpp, 32, 16)!; fill(four, noise, row: 0); same(sum(four), 2_547_624_601, "PVRTC with 4 bits")
    let bits = make(.pvrtc_rgba_2bpp, 32, 16)!; fill(bits, noise, row: 0); same(sum(bits), 2_373_542_296, "PVRTC with 2 bits")
    let solid = make(.pvrtc_rgb_4bpp, 32, 16)!; fill(solid, noise, row: 0); same(Array(pixel(solid, 9, 7)[0..<3]) + [255], pixel(solid, 9, 7), "PVRTC without alpha")
    // An old PVR file with a second level, 16 x 8
    let old = u32([52, 16, 32, 1, 0x8219, 320, 4, 0, 0, 0, 1, 0x2152_5650, 1]) + noise + noise[0..<64]
    let six = try _simTexture(file: Data(old), device: device, srgb: nil) { _ in }; check(six?.pixelFormat == .pvrtc_rgba_4bpp && six?.mipmapLevelCount == 2 && six.map(sum) == 2_547_624_601, "PVR, second version")

    let large = make(.astc_6x6_ldr, 2048, 2048)!, data = (0..<342 * 171).flatMap { _ in first + second }, t = Date(); fill(large, data, row: 342 * 16)
    print("2048 x 2048 pixels of ASTC 6x6 unpacked in \(Int(Date().timeIntervalSince(t) * 1000)) ms")
    finish("Compressed textures")
  }
}
