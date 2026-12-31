import CoreGraphics
import Foundation
import ImageIO

// Pictures and contexts with 16 or 32 bits for each component, and Radiance files.

let halfInfo = CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.floatComponents.rawValue | CGBitmapInfo.byteOrder16Little.rawValue
let floatInfo = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.floatComponents.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
let linear = CGColorSpace(name: CGColorSpace.extendedLinearSRGB)!, srgb = CGColorSpace(name: CGColorSpace.sRGB)!, extended = CGColorSpace(name: CGColorSpace.extendedSRGB)!

func floats(_ w: Int, _ h: Int, _ space: CGColorSpace = linear) -> CGContext {
  CGContext(data: nil, width: w, height: h, bitsPerComponent: 32, bytesPerRow: w * 16, space: space, bitmapInfo: floatInfo)!
}
extension CGContext {
  func at(_ x: Int, _ y: Int) -> SIMD4<Float> { data!.loadUnaligned(fromByteOffset: y * bytesPerRow + x * 16, as: SIMD4<Float>.self) }
}
func near(_ a: SIMD4<Float>, _ b: SIMD4<Float>, _ by: Float = 0.003) -> Bool { (0..<4).allSatisfy { abs(a[$0] - b[$0]) <= by } }
func picture(_ values: [SIMD4<Float>], _ w: Int, _ h: Int, _ space: CGColorSpace = linear) -> CGImage {
  let data = values.withUnsafeBytes { Data($0) }
  return CGImage(width: w, height: h, bitsPerComponent: 32, bitsPerPixel: 128, bytesPerRow: w * 16, space: space, bitmapInfo: CGBitmapInfo(rawValue: floatInfo), provider: CGDataProvider(data: data as NSData)!, decode: nil, shouldInterpolate: true, intent: .defaultIntent)!
}

@main struct Main {
  static func main() {
    // A file of two packed rows
    var file = Data("#?RADIANCE\n# made here\nFORMAT=32-bit_rle_rgbe\n\n-Y 2 +X 8\n".utf8)
    file += [2, 2, 0, 8, 136, 128, 136, 64, 136, 0, 136, 130] as [UInt8]      // 2, 1, 0
    file += [2, 2, 0, 8, 8, 128, 1, 2, 3, 4, 5, 6, 7, 136, 0, 136, 0, 136, 129] as [UInt8]
    let source = CGImageSourceCreateWithData(file as NSData, nil)!, image = CGImageSourceCreateImageAtIndex(source, 0, nil)!
    check(CGImageSourceGetType(source)! as String == "public.radiance" && CGImageSourceGetCount(source) == 1 && CGImageSourceGetStatus(source) == .statusComplete, "Radiance type")
    check(image.width == 8 && image.height == 2 && image.bitsPerComponent == 16 && image.bitsPerPixel == 64 && image.bitmapInfo.contains(.floatComponents), "Radiance layout")
    let hdr = floats(8, 2); hdr.draw(image, in: CGRect(x: 0, y: 0, width: 8, height: 2))
    check(near(hdr.at(3, 0), [2, 1, 0, 1], 0), "beyond white \(hdr.at(3, 0))")
    check(near(hdr.at(0, 1), [1, 0, 0, 1], 0) && near(hdr.at(2, 1), [2.0 / 128, 0, 0, 1], 0), "second row \(hdr.at(2, 1))")
    let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any]
    check(info?["PixelWidth"] as? Int == 8 && info?["Depth"] as? Int == 16, "Radiance properties")
    let cut = CGImageSourceCreateWithData(file.dropLast(9) as NSData, nil)!
    check(CGImageSourceGetStatus(cut) == .statusUnexpectedEOF && CGImageSourceCreateImageAtIndex(cut, 0, nil) != nil, "a file that is cut off")
    check(CGImageSourceCreateWithData(Data("#?RADIANCE\n\n-Y 9999999 +X 2\n".utf8) as NSData, nil).map(CGImageSourceGetCount) == 0, "a size that is wrong")
    let small = CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 4] as [CFString: Any] as NSDictionary)
    check(small?.width == 4 && small?.height == 1, "thumbnail")

    // As a 3D engine loads it
    let halves = CGContext(data: nil, width: 8, height: 2, bitsPerComponent: image.bitsPerComponent, bytesPerRow: 8 * 2 * 4, space: linear, bitmapInfo: halfInfo)!
    halves.draw(image, in: CGRect(x: 0, y: 0, width: 8, height: 2))
    let raw = halves.data!.assumingMemoryBound(to: UInt16.self)
    check(raw[0] == 0x4000 && raw[1] == 0x3c00 && raw[2] == 0 && raw[3] == 0x3c00, "halves \(raw[0]), \(raw[1])")
    check(halves.bitsPerComponent == 16 && halves.bitsPerPixel == 64 && halves.makeImage()?.bitsPerComponent == 16, "context of halves")

    // Ordinary drawing in linear light
    let c = floats(10, 10)
    c.setFillColor(CGColor(srgbRed: 0.5, green: 0, blue: 1, alpha: 1)); c.fill(CGRect(x: 0, y: 5, width: 5, height: 5))
    check(near(c.at(1, 1), [0.2159, 0, 1, 1]) && c.at(6, 1) == .zero && c.at(1, 8) == .zero, "fill \(c.at(1, 1))")
    c.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.5)); c.fill(CGRect(x: 0, y: 0, width: 10, height: 10))
    check(near(c.at(1, 1), [0.608, 0.5, 1, 1], 0.006), "over \(c.at(1, 1))"); check(near(c.at(8, 8), [0.5, 0.5, 0.5, 0.5], 0.006), "half \(c.at(8, 8))")
    c.clear(CGRect(x: 0, y: 0, width: 10, height: 5)); check(c.at(1, 8) == .zero && c.at(1, 1) != .zero, "clear")
    let bright = floats(4, 4), white = picture([SIMD4](repeating: [4, 4, 4, 1], count: 4), 2, 2)
    bright.draw(white, in: CGRect(x: 0, y: 0, width: 4, height: 4)); check(near(bright.at(2, 2), [4, 4, 4, 1]), "larger \(bright.at(2, 2))")
    bright.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1)); bright.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
    check(near(bright.at(2, 2), [4, 4, 4, 1], 0) && near(bright.at(0, 3), [1, 0, 0, 1]), "what isn't drawn on stays bright")
    bright.setBlendMode(.multiply); bright.setFillColor(CGColor(srgbRed: 0, green: 1, blue: 0, alpha: 1)); bright.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
    check(near(bright.at(0, 3), [0, 0, 0, 1]) && near(bright.at(2, 2), [4, 4, 4, 1], 0), "multiply \(bright.at(0, 3))")

    // Upright, turned, clipped and see-through
    let four = picture([[3, 0, 0, 1], [0, 3, 0, 1], [0, 0, 3, 1], [1, 1, 1, 1]], 2, 2), d = floats(2, 2)
    d.draw(four, in: CGRect(x: 0, y: 0, width: 2, height: 2)); check(near(d.at(0, 0), [3, 0, 0, 1], 0) && near(d.at(0, 1), [0, 0, 3, 1], 0), "upright")
    let turned = floats(2, 2); turned.translateBy(x: 0, y: 2); turned.scaleBy(x: 1, y: -1); turned.draw(four, in: CGRect(x: 0, y: 0, width: 2, height: 2))
    check(near(turned.at(0, 0), [0, 0, 3, 1], 0) && near(turned.at(1, 1), [0, 3, 0, 1], 0), "upside down \(turned.at(0, 0))")
    let e = floats(4, 4); e.saveGState(); e.clip(to: CGRect(x: 0, y: 2, width: 2, height: 2)); e.setAlpha(0.5); e.draw(white, in: CGRect(x: 0, y: 0, width: 4, height: 4)); e.restoreGState()
    check(near(e.at(0, 0), [2, 2, 2, 0.5], 0.01) && e.at(3, 0) == .zero && e.at(0, 3) == .zero, "clip and alpha \(e.at(0, 0))")
    let less = floats(1, 1); less.draw(four, in: CGRect(x: 0, y: 0, width: 1, height: 1)); check(near(less.at(0, 0), [1, 1, 1, 1], 0.01), "smaller is the mean \(less.at(0, 0))")

    // Between spaces, and to 8 bits
    let s = floats(2, 2, extended); s.draw(four, in: CGRect(x: 0, y: 0, width: 2, height: 2)); check(near(s.at(0, 0), [1.6125, 0, 0, 1], 0.01), "extended sRGB \(s.at(0, 0))")
    let plain = CGContext(data: nil, width: 2, height: 2, bitsPerComponent: 8, bytesPerRow: 8, space: srgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    plain.draw(picture([SIMD4](repeating: [0.2159, 3, 0, 1], count: 4), 2, 2), in: CGRect(x: 0, y: 0, width: 2, height: 2))
    let p = plain.data!.assumingMemoryBound(to: UInt8.self); check(abs(Int(p[0]) - 128) <= 1 && p[1] == 255 && p[2] == 0, "8 bits \(p[0]), \(p[1])")
    let part = four.cropping(to: CGRect(x: 1, y: 0, width: 1, height: 2))!, one = floats(1, 2); one.draw(part, in: CGRect(x: 0, y: 0, width: 1, height: 2))
    check(part.bitsPerComponent == 32 && near(one.at(0, 0), [0, 3, 0, 1], 0) && near(one.at(0, 1), [1, 1, 1, 1], 0), "part")

    // 16 bits without a point, the higher byte first unless told otherwise
    let words = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 16, bytesPerRow: 8, space: srgb, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder16Little.rawValue)!
    words.setFillColor(CGColor(srgbRed: 1, green: 0.2, blue: 0, alpha: 1)); words.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
    let w = words.data!.assumingMemoryBound(to: UInt16.self); check(w[0] == 65535 && abs(Int(w[1]) - 13107) < 70 && w[2] == 0 && w[3] == 65535, "words \(w[0]), \(w[1])")
    let gray = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 32, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.linearGray)!, bitmapInfo: CGBitmapInfo.floatComponents.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
    check(gray != nil && gray?.bitsPerPixel == 32, "gray")
    finish("deep pictures")
  }
}
