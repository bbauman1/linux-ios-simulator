import Accelerate
import Foundation

/// A picture whose rows have room to spare
final class Picture<T>: @unchecked Sendable {
  var buffer: vImage_Buffer; let channels: Int
  init(_ w: Int, _ h: Int, _ channels: Int = 1, _ values: [T], zero: T) {
    let row = (w * channels + 3) * MemoryLayout<T>.stride; self.channels = channels
    buffer = vImage_Buffer(data: UnsafeMutableRawPointer.allocate(byteCount: row * h, alignment: 16), height: UInt(h), width: UInt(w), rowBytes: row); memset(buffer.data, 0, row * h)
    for i in values.indices { let y = i / (w * channels), x = i % (w * channels); buffer.data.storeBytes(of: values[i], toByteOffset: y * row + x * MemoryLayout<T>.stride, as: T.self) }
  }
  deinit { buffer.data.deallocate() }
  var all: [T] { (0..<Int(buffer.height)).flatMap { y in (0..<Int(buffer.width) * channels).map { buffer.data.load(fromByteOffset: y * buffer.rowBytes + $0 * MemoryLayout<T>.stride, as: T.self) } } }
}
func bytes(_ w: Int, _ h: Int, _ n: Int = 1, _ v: [UInt8] = []) -> Picture<UInt8> { Picture(w, h, n, v, zero: 0) }
func words(_ w: Int, _ h: Int, _ n: Int = 1, _ v: [UInt16] = []) -> Picture<UInt16> { Picture(w, h, n, v, zero: 0) }
func shorts(_ w: Int, _ h: Int, _ n: Int = 1, _ v: [Int16] = []) -> Picture<Int16> { Picture(w, h, n, v, zero: 0) }
func longs(_ w: Int, _ h: Int, _ v: [UInt32] = []) -> Picture<UInt32> { Picture(w, h, 1, v, zero: 0) }
func floats(_ w: Int, _ h: Int, _ n: Int = 1, _ v: [Float] = []) -> Picture<Float> { Picture(w, h, n, v, zero: 0) }
func close(_ a: [Float], _ b: [Float], _ off: Float = 1e-4) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs($0 - $1) <= off } }
func close(_ a: [UInt8], _ b: [UInt8], _ off: Int) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs(Int($0) - Int($1)) <= off } }
let none = vImage_Flags(kvImageNoFlags), extend = vImage_Flags(kvImageEdgeExtend), fill = vImage_Flags(kvImageBackgroundColorFill)

@main struct Tests {
  static func main() {
    formats(); fewBits(); tenBits(); planes(); video(); curves(); tables(); alpha(); shapes(); neighbors(); histograms(); channels(); finish("MoreImageTests")
  }

  static func formats() {
    let a = bytes(3, 1, 4, [255, 255, 0, 0, 0, 0, 255, 0, 255, 0, 0, 255]), p = words(3, 1)
    check(vImageConvert_ARGB8888toRGB565(&a.buffer, &p.buffer, none) == 0, "565"); same(p.all, [0xF800, 0x07E0, 0x001F], "565 values")
    let back = bytes(3, 1, 4); vImageConvert_RGB565toBGRA8888(7, &p.buffer, &back.buffer, none); same(back.all, [0, 0, 255, 7, 0, 255, 0, 7, 255, 0, 0, 7], "565 to BGRA")
    vImageConvert_ARGB8888toARGB1555(&a.buffer, &p.buffer, none); same(p.all, [0xFC00, 0x03E0, 0x801F], "1555")
    let r = bytes(1, 1, 4, [255, 0, 0, 255]), q = words(1, 1); vImageConvert_RGBA8888toRGBA5551(&r.buffer, &q.buffer, none); same(q.all, [0xF801], "5551")
    let r2 = bytes(1, 1, 4); vImageConvert_RGBA5551toRGBA8888(&q.buffer, &r2.buffer, none); same(r2.all, r.all, "5551 back"); vImageConvert_RGBA5551toRGB565(&q.buffer, &q.buffer, none); same(q.all, [0xF800], "5551 to 565 in place")
    let s = shorts(3, 1), b = bytes(3, 1, 1, [0, 128, 255]); vImageConvert_8to16Q12(&b.buffer, &s.buffer, none); same(s.all, [0, 2056, 4096], "Q12"); let b2 = bytes(3, 1); vImageConvert_16Q12to8(&s.buffer, &b2.buffer, none); same(b2.all, b.all, "Q12 back")
    let f = floats(3, 1); vImageConvert_16Q12toF(&s.buffer, &f.buffer, none); check(close(f.all, [0, 0.50195, 1]), "Q12 to float"); let h = words(3, 1); vImageConvert_16Q12to16F(&s.buffer, &h.buffer, none); same(h.all[2], Float16(1).bitPattern, "half")
    let w = words(3, 1); vImageConvert_16Fto16U(&h.buffer, &w.buffer, none); same(w.all[2], 65535, "half to 16 bits"); vImageConvert_16Uto16Q12(&w.buffer, &s.buffer, none); same(s.all, [0, 2056, 4096], "16 bits to Q12")
    let c3 = words(1, 1, 3, [1, 2, 3]), c4 = words(1, 1, 4); vImageConvert_RGB16UtoBGRA16U(&c3.buffer, nil, 9, &c4.buffer, false, none); same(c4.all, [3, 2, 1, 9], "RGB16U to BGRA16U")
    let mask = words(1, 1, 1, [32768]), big = words(1, 1, 3, [65535, 0, 65535]); vImageConvert_RGB16UtoARGB16U(&big.buffer, &mask.buffer, 9, &c4.buffer, true, none); same(c4.all, [32768, 32768, 0, 32768], "premultiplied on the way")
    vImageConvert_BGRA16UtoRGB16U(&c4.buffer, &c3.buffer, none); same(c3.all, [0, 32768, 32768], "BGRA16U to RGB16U")
    let ff = floats(1, 1, 4, [0.1, 0.2, 0.3, 0.4]), f3 = floats(1, 1, 3); vImageConvert_BGRAFFFFtoRGBFFF(&ff.buffer, &f3.buffer, none); check(close(f3.all, [0.3, 0.2, 0.1]), "BGRAFFFF to RGBFFF")
    let six = words(1, 1, 3, [257, 514, 771]), eight = bytes(1, 1, 4); vImageConvert_RGB16UToARGB8888(&six.buffer, &eight.buffer, [0, 3, 2, 1], 8, [77, 0, 0, 0], none); same(eight.all, [77, 3, 2, 1], "permuted, with one value put in")
    let wide = bytes(1, 1, 4); let tiny = bytes(2, 2, 4); same(vImageConvert_ARGB8888toRGB565(&wide.buffer, &tiny.buffer, none), kvImageRoiLargerThanInputBuffer, "result too large")
  }

  static func fewBits() {
    let bits = bytes(1, 1, 1, [0b1011_0010]); bits.buffer.width = 8; let out = bytes(8, 1); vImageConvert_Planar1toPlanar8(&bits.buffer, &out.buffer, none); same(out.all, [255, 0, 255, 255, 0, 0, 255, 0], "1 bit")
    let back = bytes(1, 1); back.buffer.width = 8; vImageConvert_Planar8toPlanar1(&out.buffer, &back.buffer, nil, Int32(kvImageConvert_DitherNone), none); same(back.buffer.data.load(as: UInt8.self), 0b1011_0010, "1 bit back")
    let two = bytes(1, 1, 1, [0b00_01_10_11]); two.buffer.width = 4; let o4 = bytes(4, 1); vImageConvert_Indexed2toPlanar8(&two.buffer, &o4.buffer, [9, 8, 7, 6], none); same(o4.all, [9, 8, 7, 6], "colors for 2 bits")
    vImageConvert_Planar2toPlanar8(&two.buffer, &o4.buffer, none); same(o4.all, [0, 85, 170, 255], "2 bits")
    let four = bytes(1, 1, 1, [0x3F]); four.buffer.width = 2; let o2 = bytes(2, 1); vImageConvert_Planar4toPlanar8(&four.buffer, &o2.buffer, none); same(o2.all, [51, 255], "4 bits")
    // Colors that the function finds by itself
    let gray = bytes(8, 1, 1, [10, 10, 10, 90, 90, 200, 200, 200]), index = bytes(2, 1); index.buffer.width = 8; var colors = [UInt8](repeating: 0, count: 4); vImageConvert_Planar8toIndexed2(&gray.buffer, &index.buffer, nil, &colors, 0, none)
    let again = bytes(8, 1); vImageConvert_Indexed2toPlanar8(&index.buffer, &again.buffer, colors, none); same(again.all, gray.all, "found colors")
    // Dithering keeps the brightness.
    let flat = bytes(64, 64, 1, [UInt8](repeating: 90, count: 4096)), one = bytes(8, 64), white = bytes(64, 64)
    for (how, name) in [(kvImageConvert_DitherOrdered, "ordered"), (kvImageConvert_DitherOrderedReproducible, "reproducible"), (kvImageConvert_DitherFloydSteinberg, "Floyd-Steinberg"), (kvImageConvert_DitherAtkinson, "Atkinson")] {
      one.buffer.width = 64; vImageConvert_Planar8toPlanar1(&flat.buffer, &one.buffer, nil, Int32(how), none); vImageConvert_Planar1toPlanar8(&one.buffer, &white.buffer, none); let mean = Double(white.all.reduce(0) { $0 + Int($1) }) / 4096; check(abs(mean - 90) < (how == kvImageConvert_DitherAtkinson ? 30 : 4), "\(name) keeps the mean: \(mean)")
    }
    let deep = words(64, 64, 1, [UInt16](repeating: 25_800, count: 4096)), eight = bytes(64, 64); vImageConvert_Planar16UtoPlanar8_dithered(&deep.buffer, &eight.buffer, Int32(kvImageConvert_DitherFloydSteinberg), none); let mean = Double(eight.all.reduce(0) { $0 + Int($1) }) / 4096; check(abs(mean - 25_800 / 257) < 0.02, "8 bits: \(mean)")
    let rgb = bytes(16, 16, 3, [UInt8](repeating: 100, count: 768)), p = words(16, 16), rgb2 = bytes(16, 16, 3); vImageConvert_RGB888toRGB565_dithered(&rgb.buffer, &p.buffer, nil, Int32(kvImageConvert_DitherOrdered), none); vImageConvert_RGB565toRGB888(&p.buffer, &rgb2.buffer, none); let m2 = Double(rgb2.all.reduce(0) { $0 + Int($1) }) / 768; check(abs(m2 - 100) < 1, "565 dithered: \(m2)")
    // Twelve bits
    let t = words(3, 1, 1, [0, 65535, 0x8000]), packed = bytes(6, 1), t2 = words(3, 1); packed.buffer.width = 3; vImageConvert_16UTo12U(&t.buffer, &packed.buffer, none); vImageConvert_12UTo16U(&packed.buffer, &t2.buffer, none); check(zip(t.all, t2.all).allSatisfy { abs(Int($0) - Int($1)) < 17 }, "12 bits \(t2.all)")
  }

  static func tenBits() {
    let a = bytes(2, 1, 4, [255, 255, 0, 128, 0, 0, 255, 0]), x = longs(2, 1); vImageConvert_ARGB8888ToARGB2101010(&a.buffer, &x.buffer, 0, 1023, nil, none); same(x.all, [0xC000_0000 | 1023 << 20 | 514, 1023 << 10], "2101010")
    let b = bytes(2, 1, 4); vImageConvert_ARGB2101010ToARGB8888(&x.buffer, &b.buffer, 0, 1023, nil, none); same(b.all, a.all, "back")
    vImageConvert_ARGB8888ToRGBA1010102(&a.buffer, &x.buffer, 64, 940, nil, none); same(x.all[0], UInt32(940 << 22 | 64 << 12 | 504 << 2 | 3), "video range"); vImageConvert_RGBA1010102ToARGB8888(&x.buffer, &b.buffer, 64, 940, nil, none); same(b.all, a.all, "video range back")
    let f = floats(1, 1, 4, [1, 0.5, 2, -1]); vImageConvert_ARGBFFFFToXRGB2101010(&f.buffer, &x.buffer, 0, 1023, [0, 3, 2, 1], none)
    let one = longs(1, 1); vImageConvert_ARGBFFFFToXRGB2101010(&f.buffer, &one.buffer, 0, 1023, [0, 3, 2, 1], none); same(one.all[0] & 0x3FFF_FFFF, 1023 << 10 | 512, "cut off, other order"); let g = floats(1, 1, 4); vImageConvert_XRGB2101010ToARGBFFFF(&one.buffer, 0.25, &g.buffer, 0, 1023, nil, none); check(close(g.all, [0.25, 0, 1, 0.5005], 1e-3), "to floats \(g.all)")
    let q = shorts(1, 1, 4, [4096, 6144, 0, 2048]); vImageConvert_ARGB16Q12ToARGB2101010(&q.buffer, &one.buffer, 0, 1023, 64, 512, nil, none); same(one.all, [0xC000_0000 | 736 << 20 | 64 << 10 | 288], "beyond the range, below the limit")
  }

  static func planes() {
    let r = bytes(2, 1, 1, [1, 2]), g = bytes(2, 1, 1, [3, 4]), b = bytes(2, 1, 1, [5, 6]), all = bytes(2, 1, 4); vImageConvert_Planar8ToBGRX8888(&b.buffer, &g.buffer, &r.buffer, 9, &all.buffer, none); same(all.all, [5, 3, 1, 9, 6, 4, 2, 9], "BGRX")
    let r2 = bytes(2, 1), g2 = bytes(2, 1), b2 = bytes(2, 1); vImageConvert_BGRX8888ToPlanar8(&all.buffer, &b2.buffer, &g2.buffer, &r2.buffer, none); same([r2.all, g2.all, b2.all], [[1, 2], [3, 4], [5, 6]], "BGRX back")
    let f = floats(2, 1, 4); vImageConvert_Planar8ToXRGBFFFF(0.5, &r.buffer, &g.buffer, &b.buffer, &f.buffer, [1, 255, 255, 255], [0, 0, 0, 0], none); check(close(f.all, [0.5, 1, 3, 5, 0.5, 2, 4, 6]), "with a range \(f.all)")
    let fr = floats(1, 1, 1, [10]), fg = floats(1, 1, 1, [15]), fb = floats(1, 1, 1, [20]), one = bytes(1, 1, 4); vImageConvert_PlanarFToXRGB8888(7, &fr.buffer, &fg.buffer, &fb.buffer, &one.buffer, [1, 20, 20, 20], [0, 10, 10, 10], none); same(one.all, [7, 0, 128, 255], "floats to bytes")
    let a = floats(1, 1), x = floats(1, 1), y = floats(1, 1), z = floats(1, 1); vImageConvert_ARGB8888toPlanarF(&one.buffer, &a.buffer, &x.buffer, &y.buffer, &z.buffer, [255, 1, 1, 1], [0, 0, 0, -1], none); check(close([a.all[0], x.all[0], y.all[0], z.all[0]], [7, 0, 0.50196, 1]), "bytes to float planes")
    let chunky = bytes(2, 1, 4), rows: [UnsafePointer<vImage_Buffer>?] = []; _ = rows
    withUnsafePointer(to: &r.buffer) { p in withUnsafePointer(to: &g.buffer) { q in var from: [UnsafePointer<vImage_Buffer>?] = [p, q], to: [UnsafeMutableRawPointer?] = [chunky.buffer.data, chunky.buffer.data + 2]; vImageConvert_PlanarToChunky8(&from, &to, 2, 4, 2, 1, chunky.buffer.rowBytes, none) } }; same(chunky.all, [1, 0, 3, 0, 2, 0, 4, 0], "chunky")
  }

  static func video() {
    var range = vImage_YpCbCrPixelRange(Yp_bias: 16, CbCr_bias: 128, YpRangeMax: 235, CbCrRangeMax: 240, YpMax: 235, YpMin: 16, CbCrMax: 240, CbCrMin: 16), to = vImage_ARGBToYpCbCr(), from = vImage_YpCbCrToARGB()
    vImageConvert_ARGBToYpCbCr_GenerateConversion(kvImage_ARGBToYpCbCrMatrix_ITU_R_601_4, &range, &to, kvImageARGB8888, kvImage422CbYpCrYp8, none); vImageConvert_YpCbCrToARGB_GenerateConversion(kvImage_YpCbCrToARGBMatrix_ITU_R_601_4, &range, &from, kvImage422CbYpCrYp8, kvImageARGB8888, none)
    // Red, green, blue and gray, each two pixels wide. Known numbers of BT.601 in video range.
    let colors: [[UInt8]] = [[255, 255, 0, 0], [255, 0, 255, 0], [255, 0, 0, 255], [255, 120, 120, 120]], a = bytes(8, 1, 4, colors.flatMap { $0 + $0 }), v = bytes(8, 1, 2), back = bytes(8, 1, 4)
    vImageConvert_ARGB8888To422CbYpCrYp8(&a.buffer, &v.buffer, &to, nil, none); check(close(v.all, [90, 81, 240, 81, 54, 145, 34, 145, 240, 41, 110, 41, 128, 119, 128, 119], 1), "2vuy \(v.all)"); vImageConvert_422CbYpCrYp8ToARGB8888(&v.buffer, &back.buffer, &from, nil, 255, none); check(close(back.all, a.all, 3), "2vuy back \(back.all)")
    vImageConvert_ARGB8888To422YpCbYpCr8(&a.buffer, &v.buffer, &to, nil, none); check(close(Array(v.all[0..<4]), [81, 90, 81, 240], 1), "yuvs"); vImageConvert_422YpCbYpCr8ToARGB8888(&v.buffer, &back.buffer, &from, nil, 255, none); check(close(back.all, a.all, 3), "yuvs back")
    let three = bytes(8, 1, 3), four = bytes(8, 1, 4); vImageConvert_ARGB8888To444CrYpCb8(&a.buffer, &three.buffer, &to, nil, none); check(close(Array(three.all[0..<3]), [240, 81, 90], 1), "v308"); vImageConvert_444CrYpCb8ToARGB8888(&three.buffer, &back.buffer, &from, nil, 255, none); check(close(back.all, a.all, 3), "v308 back")
    vImageConvert_ARGB8888To444AYpCbCr8(&a.buffer, &four.buffer, &to, nil, none); check(close(Array(four.all[0..<4]), [255, 81, 90, 240], 1), "r408"); vImageConvert_444AYpCbCr8ToARGB8888(&four.buffer, &back.buffer, &from, nil, none); check(close(back.all, a.all, 3), "r408 back")
    vImageConvert_ARGB8888To444CbYpCrA8(&a.buffer, &four.buffer, &to, nil, none); check(close(Array(four.all[0..<4]), [90, 81, 240, 255], 1), "v408")
    let y = bytes(8, 2), c = bytes(4, 1, 2), a2 = bytes(8, 2, 4, (0..<2).flatMap { _ in colors.flatMap { $0 + $0 } }); vImageConvert_ARGB8888To420Yp8_CbCr8(&a2.buffer, &y.buffer, &c.buffer, &to, nil, none); check(close(c.all, [90, 240, 54, 34, 240, 110, 128, 128], 1), "420 \(c.all)")
    let back2 = bytes(8, 2, 4); vImageConvert_420Yp8_CbCr8ToARGB8888(&y.buffer, &c.buffer, &back2.buffer, &from, nil, 255, none); check(close(back2.all, a2.all, 3), "420 back")
    // Ten bits
    range = vImage_YpCbCrPixelRange(Yp_bias: 64, CbCr_bias: 512, YpRangeMax: 940, CbCrRangeMax: 960, YpMax: 1023, YpMin: 0, CbCrMax: 1023, CbCrMin: 0); vImageConvert_ARGBToYpCbCr_GenerateConversion(kvImage_ARGBToYpCbCrMatrix_ITU_R_709_2, &range, &to, kvImageARGB8888, kvImage422CrYpCbYpCbYpCbYpCrYpCrYp10, none); vImageConvert_YpCbCrToARGB_GenerateConversion(kvImage_YpCbCrToARGBMatrix_ITU_R_709_2, &range, &from, kvImage422CrYpCbYpCbYpCbYpCrYpCrYp10, kvImageARGB8888, none)
    let v210 = bytes(32, 1); v210.buffer.width = 8; vImageConvert_ARGB8888To422CrYpCbYpCbYpCbYpCrYpCrYp10(&a.buffer, &v210.buffer, &to, nil, none); let first = v210.buffer.data.load(as: UInt32.self); check(abs(Int(first & 1023) - 409) <= 1 && abs(Int(first >> 10 & 1023) - 250) <= 1 && abs(Int(first >> 20 & 1023) - 960) <= 1, "v210 \(first & 1023) \(first >> 10 & 1023) \(first >> 20 & 1023)")
    vImageConvert_422CrYpCbYpCbYpCbYpCrYpCrYp10ToARGB8888(&v210.buffer, &back.buffer, &from, nil, 255, none); check(close(back.all, a.all, 1), "v210 back \(back.all)"); let v410 = longs(8, 1); vImageConvert_ARGB8888To444CrYpCb10(&a.buffer, &v410.buffer, &to, nil, none); vImageConvert_444CrYpCb10ToARGB8888(&v410.buffer, &back.buffer, &from, nil, 255, none); check(close(back.all, a.all, 1), "v410 back")
  }

  static func curves() {
    let f = floats(4, 1, 1, [-1, 0.25, 0.75, 3]), out = floats(4, 1); let low: [Float] = [1, 2, 0], high: [Float] = [0, 0, 4]
    low.withUnsafeBufferPointer { a in high.withUnsafeBufferPointer { b in
      var parts: [UnsafePointer<Float>?] = [a.baseAddress, b.baseAddress]; vImagePiecewisePolynomial_PlanarF(&f.buffer, &out.buffer, &parts, [0, 0.5, 1], 2, 1, none); check(close(out.all, [1, 1.5, 2.25, 4]), "polynomials \(out.all)")
      vImageSymmetricPiecewisePolynomial_PlanarF(&f.buffer, &out.buffer, &parts, [0, 0.5, 1], 2, 1, none); check(close(out.all, [-4, 1.5, 2.25, 4]), "symmetric")
      var over: [UnsafePointer<Float>?] = [b.baseAddress, b.baseAddress], under: [UnsafePointer<Float>?] = [a.baseAddress, a.baseAddress]; vImagePiecewiseRational_PlanarF(&f.buffer, &out.buffer, &over, &under, [0, 0.5, 1], 2, 1, 1, none); check(close(out.all, [0, 0.25 / 1.5, 2.25 / 2.5, 4.0 / 3]), "rational \(out.all)")
    } }
    let g = vImageCreateGammaFunction(0, kvImageGamma_sRGB_reverse_half_precision, 0), b = bytes(3, 1, 1, [0, 128, 255]), l = floats(3, 1); vImageGamma_Planar8toPlanarF(&b.buffer, &l.buffer, g, none); check(close(l.all, [0, 0.21586, 1]), "sRGB \(l.all)")
    let h = vImageCreateGammaFunction(0, kvImageGamma_sRGB_forward_half_precision, 0), b2 = bytes(3, 1); vImageGamma_PlanarFtoPlanar8(&l.buffer, &b2.buffer, h, none); same(b2.all, b.all, "sRGB back"); vImageDestroyGammaFunction(g); vImageDestroyGammaFunction(h)
    let power = vImageCreateGammaFunction(2, kvImageGamma_UseGammaValue, 0); vImageGamma_PlanarF(&f.buffer, &out.buffer, power, none); check(close(out.all, [-1, 0.0625, 0.5625, 9]), "power \(out.all)"); vImageDestroyGammaFunction(power)
    vImagePiecewiseGamma_Planar8toPlanarF(&b.buffer, &l.buffer, [1, 0, 0], 2, [0.5, 0], 200, none); check(close(l.all, [0, 0.25098, 1]), "piecewise gamma \(l.all)"); vImageSymmetricPiecewiseGamma_PlanarF(&f.buffer, &out.buffer, [1, 0, 0], 2, [0.5, 0], 0.5, none); check(close(out.all, [-1, 0.125, 0.5625, 9]), "symmetric gamma")
    let x = floats(1, 1, 1, [2]), y = floats(1, 1, 1, [3]), s = floats(1, 1), d = floats(1, 1); withUnsafePointer(to: &x.buffer) { a in withUnsafePointer(to: &y.buffer) { b in withUnsafePointer(to: &s.buffer) { c in withUnsafePointer(to: &d.buffer) { e in
      var from: [UnsafePointer<vImage_Buffer>?] = [a, b], to: [UnsafePointer<vImage_Buffer>?] = [c, e]; vImageMatrixMultiply_PlanarF(&from, &to, 2, 2, [1, 10, 100, 1000], [1, 0], [0, 5], none) } } } }; same([s.all[0], d.all[0]], [303, 3035], "matrix")
    let pixel = floats(1, 1, 4, [1, 2, 3, 4]); vImageMatrixMultiply_ARGBFFFFToPlanarF(&pixel.buffer, &s.buffer, [0, 1, 10, 100], [1, 0, 0, 0], 0.5, none); same(s.all, [432.5], "matrix to one plane")
  }

  static func tables() {
    let b = bytes(2, 1, 1, [1, 255]), f = floats(2, 1), t = (0..<256).map { Float($0) * 2 }; vImageLookupTable_Planar8toPlanarF(&b.buffer, &f.buffer, t, none); same(f.all, [2, 510], "table")
    vImageInterpolatedLookupTable_PlanarF(&f.buffer, &f.buffer, [0, 10, 40], 3, 1020, 0, none); check(close(f.all, [2 / 510 * 10, 10]), "between entries \(f.all)")
    let three = bytes(2, 1, 3); vImageLookupTable_Planar8toPlanar24(&b.buffer, &three.buffer, (0..<256).map { UInt32($0) * 0x010203 }, none); same(Array(three.all[0..<3]), [3, 2, 1], "24 bits")
    let back = bytes(2, 1), half = floats(2, 1, 1, [0, 1]); vImageLookupTable_PlanarFtoPlanar8(&half.buffer, &back.buffer, (0..<4096).map { UInt8($0 / 16) }, none); same(back.all, [0, 255], "4,096 entries")
    // Colors turned around: a table with two entries for each channel
    var data = [UInt16](); for r in 0..<2 { for g in 0..<2 { for b in 0..<2 { data += [UInt16(b * 65535), UInt16(g * 65535), UInt16(r * 65535)] } } }; var error = 0; let cube = vImageMultidimensionalTable_Create(data, 3, 3, [2, 2, 2], kvImageMDTableHint_Float, 0, &error); same(error, 0, "cube")
    let c = ([0.1, 0.5, 0.9] as [Float]).map { floats(1, 1, 1, [$0]) }, d = (0..<3).map { _ in floats(1, 1) }; vImageMultiDimensionalInterpolatedLookupTable_PlanarF(c.map(\.buffer), d.map(\.buffer), nil, cube!, kvImageFullInterpolation, none); let turned = d.flatMap(\.all); check(close(turned, [0.9, 0.5, 0.1]), "cube \(turned)"); vImageMultidimensionalTable_Release(cube)
  }

  static func alpha() {
    let t = bytes(1, 1, 1, [200]), ta = bytes(1, 1, 1, [128]), b = bytes(1, 1, 1, [100]), full = bytes(1, 1, 1, [255]), out = bytes(1, 1)
    vImageAlphaBlend_Planar8(&t.buffer, &ta.buffer, &b.buffer, &full.buffer, &full.buffer, &out.buffer, none); check(close(out.all, [150], 1), "blend \(out.all)"); vImagePremultipliedAlphaBlend_Planar8(&t.buffer, &ta.buffer, &b.buffer, &out.buffer, none); check(close(out.all, [250], 1), "premultiplied"); vImagePremultiplyData_Planar8(&t.buffer, &ta.buffer, &out.buffer, none); same(out.all, [100], "premultiply"); vImageUnpremultiplyData_Planar8(&out.buffer, &ta.buffer, &out.buffer, none); check(close(out.all, [199], 1), "and back"); vImageClipToAlpha_Planar8(&t.buffer, &ta.buffer, &out.buffer, none); same(out.all, [128], "clip")
    let top = bytes(1, 1, 4, [128, 100, 0, 0]), low = bytes(1, 1, 4, [0, 0, 200, 255]), one = bytes(1, 1, 4); vImagePremultipliedAlphaBlendWithPermute_ARGB8888(&top.buffer, &low.buffer, &one.buffer, [3, 2, 1, 0], true, none); check(close(one.all, [255, 200, 0, 0], 1), "other order below \(one.all)")
    let q = shorts(1, 1, 4, [4096, 0, 2048, 2048]); vImagePremultiplyData_RGBA16Q12(&q.buffer, &q.buffer, none); same(q.all, [2048, 0, 1024, 2048], "Q12"); vImageUnpremultiplyData_RGBA16Q12(&q.buffer, &q.buffer, none); same(q.all, [4096, 0, 2048, 2048], "Q12 back")
    let bgra = bytes(1, 1, 4, [0, 0, 100, 128]), rgb = bytes(1, 1, 3); vImageFlatten_BGRA8888ToRGB888(&bgra.buffer, &rgb.buffer, [255, 0, 0, 255], true, none); check(close(rgb.all, [100, 0, 127], 1), "flatten on blue \(rgb.all)")
  }

  static func shapes() {
    let island: [UInt8] = [1, 1, 0, 0, 0, 1, 0, 2, 0, 0, 1, 2], a = bytes(4, 3, 1, island); vImageFloodFill_Planar8(&a.buffer, nil, 0, 0, 9, 4, none); same(a.all, [9, 9, 0, 0, 0, 9, 0, 2, 0, 0, 1, 2], "4 ways"); let b = bytes(4, 3, 1, island); vImageFloodFill_Planar8(&b.buffer, nil, 0, 0, 9, 8, none); same(b.all, [9, 9, 0, 0, 0, 9, 0, 2, 0, 0, 9, 2], "8 ways")
    let ramp = floats(8, 8, 1, (0..<64).map { Float($0 % 8) }), out = floats(8, 8), filter = vImageNewResamplingFilter(1, none)
    vImageHorizontalShear_PlanarF(&ramp.buffer, &out.buffer, 0, 0, 2, 0, filter, 0, extend)
    check(close(Array(out.all[2..<8]), [0, 1, 2, 3, 4, 5], 1e-3), "moved by two \(out.all[0..<8])"); vImageHorizontalShear_PlanarF(&ramp.buffer, &out.buffer, 0, 0, 0, 1, filter, -5, fill); let rows = out.all; check(rows[0] < -4 && abs(rows[7 * 8 + 4] - 3.5) < 0.3, "the top leans to the right \(rows[60])"); vImageDestroyResamplingFilter(filter)
    let square: [(Float, Float)] = [(0, 0), (8, 0), (8, 8), (0, 8)], small: [(Float, Float)] = [(0, 0), (8, 0), (6, 8), (2, 8)]; var m = vImage_PerpsectiveTransform(); same(vImageGetPerspectiveWarp(square, small, &m, none), 0, "perspective")
    func move(_ x: Float, _ y: Float) -> [Float] { let z = m.vx * x + m.vy * y + m.v; return [(m.a * x + m.c * y + m.tx) / z, (m.b * x + m.d * y + m.ty) / z] }; for i in 0..<4 { check(close(move(square[i].0, square[i].1), [small[i].0, small[i].1], 1e-3), "corner \(i)") }
    let gray = bytes(8, 8, 1, [UInt8](repeating: 200, count: 64)), warped = bytes(8, 8); vImagePerspectiveWarp_Planar8(&gray.buffer, &warped.buffer, nil, &m, kvImageInterpolationNearest, 0, fill); same(Array(warped.all[0..<8]), [0, 0, 200, 200, 200, 200, 0, 0], "narrow at the top"); same(warped.all[56], 200, "wide at the bottom")
    let ten = longs(4, 4, [UInt32](repeating: 500 << 20 | 300 << 10 | 100, count: 16)), less = longs(2, 2); vImageScale_XRGB2101010W(&ten.buffer, &less.buffer, nil, none); same(less.all[0] & 0x3FFF_FFFF, 500 << 20 | 300 << 10 | 100, "scaled in ten bits")
  }

  static func neighbors() {
    let spot = floats(5, 5, 1, (0..<25).map { $0 == 12 ? 1 : 0 }), out = floats(5, 5), k: [Float] = [0.25, 0.5, 0.25]; vImageSepConvolve_PlanarF(&spot.buffer, &out.buffer, nil, 0, 0, k, 3, k, 3, 0, 0, extend); check(close(Array(out.all[5..<15]), [0, 0.0625, 0.125, 0.0625, 0, 0, 0.125, 0.25, 0.125, 0]), "two passes \(out.all)")
    let both = floats(5, 5); vImageConvolve_PlanarF(&spot.buffer, &both.buffer, nil, 0, 0, (0..<9).map { k[$0 / 3] * k[$0 % 3] }, 3, 3, 0, extend); check(close(out.all, both.all), "as one pass"); let sharp = floats(5, 5); vImageRichardsonLucyDeConvolve_PlanarF(&both.buffer, &sharp.buffer, nil, 0, 0, (0..<9).map { k[$0 / 3] * k[$0 % 3] }, nil, 3, 3, 0, 0, 0, 200, extend); check(sharp.all[12] > 0.9 && sharp.all[7] < 0.05, "blur taken back \(sharp.all[12])")
    let b = bytes(3, 1, 1, [0, 100, 200]), w = words(3, 1); vImageSepConvolve_Planar8to16U(&b.buffer, &w.buffer, nil, 0, 0, [1], 1, [1], 1, 257, 3, 0, extend); same(w.all, [3, 25703, 51403], "to 16 bits")
    let four = bytes(1, 1, 4, [10, 20, 30, 40]), o = bytes(1, 1, 4); let ones: [[Int16]] = [[1], [2], [3], [4]]; ones[0].withUnsafeBufferPointer { a in ones[1].withUnsafeBufferPointer { b in ones[2].withUnsafeBufferPointer { c in ones[3].withUnsafeBufferPointer { d in var all: [UnsafePointer<Int16>?] = [a.baseAddress, b.baseAddress, c.baseAddress, d.baseAddress]; vImageConvolveMultiKernel_ARGB8888(&four.buffer, &o.buffer, nil, 0, 0, &all, 1, 1, [1, 1, 1, 2], [0, 5, 0, 0], nil, extend) } } } }; same(o.all, [10, 45, 90, 80], "a kernel for each channel")
    // A PNG's rows: up, average and Paeth
    let png = bytes(3, 4, 1, [1, 2, 3, 1, 1, 1, 1, 1, 1, 1, 1, 1]); vImagePNGDecompressionFilter(&png.buffer, 0, 1, 8, 0, UInt32(kvImage_PNG_FILTER_VALUE_SUB), none); vImagePNGDecompressionFilter(&png.buffer, 1, 1, 8, 0, UInt32(kvImage_PNG_FILTER_VALUE_UP), none); vImagePNGDecompressionFilter(&png.buffer, 2, 1, 8, 0, UInt32(kvImage_PNG_FILTER_VALUE_AVG), none); vImagePNGDecompressionFilter(&png.buffer, 3, 1, 8, 0, UInt32(kvImage_PNG_FILTER_VALUE_PAETH), none); same(png.all, [1, 3, 6, 2, 4, 7, 2, 4, 6, 3, 5, 7], "PNG")
  }

  static func histograms() {
    let f = floats(4, 1, 1, [0.2, 0.3, 0.4, 0.6]), out = floats(4, 1); vImageContrastStretch_PlanarF(&f.buffer, &out.buffer, nil, 1000, 0, 1, none); check(close(out.all, [0, 0.25, 0.5, 1], 0.01), "stretch \(out.all)")
    vImageEqualization_PlanarF(&f.buffer, &out.buffer, nil, 1000, 0, 1, none); check(zip(out.all, out.all.dropFirst()).allSatisfy { $0 <= $1 } && out.all[3] > 0.7, "equal \(out.all)")
    let b = bytes(4, 1, 4, (0..<16).map { UInt8(100 + $0 / 4 * 10) }), o = bytes(4, 1, 4); vImageEndsInContrastStretch_ARGB8888(&b.buffer, &o.buffer, [0, 0, 0, 0], [0, 0, 0, 0], vImage_Flags(kvImageLeaveAlphaUnchanged)); same(Array(o.all[0..<8]), [100, 0, 0, 0, 110, 85, 85, 85], "ends")
    var want = [UInt](repeating: 0, count: 100); want[90] = 4; vImageHistogramSpecification_PlanarF(&f.buffer, &out.buffer, nil, want, 100, 0, 1, none); check(out.all.allSatisfy { $0 >= 0.89 && $0 <= 0.92 }, "like another \(out.all)")
  }

  static func channels() {
    let a = words(1, 1, 4, [1, 2, 3, 4]), one = words(1, 1); vImageExtractChannel_ARGB16U(&a.buffer, &one.buffer, 2, none); same(one.all, [3], "one channel"); vImagePermuteChannels_ARGB16F(&a.buffer, &a.buffer, [3, 2, 1, 0], none); same(a.all, [4, 3, 2, 1], "order"); vImageOverwriteChannelsWithPixel_ARGB16U([9, 8, 7, 6], &a.buffer, &a.buffer, 0b1010, none); same(a.all, [9, 3, 7, 1], "a pixel's channels")
    vImageOverwriteChannelsWithScalar_Planar16U(5, &one.buffer, none); same(one.all, [5], "one value"); let h = words(1, 1); vImageOverwriteChannelsWithScalar_Planar16F(Float16(0.5).bitPattern, &h.buffer, none); same(h.all, [Float16(0.5).bitPattern], "a half")
    let x = bytes(1, 1, 4, [1, 2, 3, 4]), y = bytes(1, 1, 4, [5, 6, 7, 8]), z = bytes(1, 1, 4); let plane = bytes(1, 1, 1, [9]); vImageOverwriteChannels_ARGB8888(&plane.buffer, &y.buffer, &z.buffer, 0b0101, none); same(z.all, [5, 9, 7, 9], "a plane in two channels"); vImageSelectChannels_ARGB8888(&x.buffer, &y.buffer, &z.buffer, 0b0101, none); same(z.all, [5, 2, 7, 4], "channels of two"); vImagePermuteChannelsWithMaskedInsert_ARGB8888(&x.buffer, &z.buffer, [3, 2, 1, 0], 0b0001, [0, 0, 0, 99], none); same(z.all, [4, 3, 2, 99], "order and mask")
    same(vImageBuffer_GetSize(&x.buffer), CGSize(width: 1, height: 1), "size")
  }
}
