import Accelerate
import CoreGraphics
import Foundation

/// A picture and its memory
final class Picture {
    var buffer = vImage_Buffer(); let n: Int, size: Int
    init(_ w: Int, _ h: Int, _ n: Int = 1, size: Int = 1) { self.n = n; self.size = size; vImageBuffer_Init(&buffer, UInt(h), UInt(w), UInt32(n * size * 8), 0); memset(buffer.data, 0, buffer.rowBytes * h) }
    convenience init(bytes: [[UInt8]], _ n: Int = 1) { self.init(bytes[0].count / n, bytes.count, n); for (y, row) in bytes.enumerated() { for (x, v) in row.enumerated() { buffer.data.storeBytes(of: v, toByteOffset: y * buffer.rowBytes + x, as: UInt8.self) } } }
    convenience init(floats: [[Float]], _ n: Int = 1) { self.init(floats[0].count / n, floats.count, n, size: 4); for (y, row) in floats.enumerated() { for (x, v) in row.enumerated() { buffer.data.storeBytes(of: v, toByteOffset: y * buffer.rowBytes + 4 * x, as: Float.self) } } }
    deinit { free(buffer.data) }
    var bytes: [[UInt8]] { (0..<Int(buffer.height)).map { y in (0..<Int(buffer.width) * n).map { buffer.data.load(fromByteOffset: y * buffer.rowBytes + $0, as: UInt8.self) } } }
    var words: [[UInt16]] { (0..<Int(buffer.height)).map { y in (0..<Int(buffer.width) * n).map { buffer.data.load(fromByteOffset: y * buffer.rowBytes + 2 * $0, as: UInt16.self) } } }
    var floats: [[Float]] { (0..<Int(buffer.height)).map { y in (0..<Int(buffer.width) * n).map { buffer.data.load(fromByteOffset: y * buffer.rowBytes + 4 * $0, as: Float.self) } } }
}
func close(_ a: [[Float]], _ b: [[Float]], _ what: String, _ off: Float = 1e-4) { same(a.count == b.count && zip(a.joined(), b.joined()).allSatisfy { abs($0 - $1) <= off }, true, what + " \(a)") }

@main struct PictureTests {
    static func main() throws {
        let small = Picture(bytes: [[1, 2, 3], [4, 5, 6]])
        // Reflections, also in place
        var out = Picture(3, 2); same(vImageHorizontalReflect_Planar8(&small.buffer, &out.buffer, 0), 0, "status"); same(out.bytes, [[3, 2, 1], [6, 5, 4]], "horizontal reflection")
        vImageVerticalReflect_Planar8(&out.buffer, &out.buffer, 0); same(out.bytes, [[6, 5, 4], [3, 2, 1]], "vertical reflection in place")
        // Quarter turns are counterclockwise
        out = Picture(2, 3); vImageRotate90_Planar8(&small.buffer, &out.buffer, UInt8(kRotate90DegreesCounterClockwise), 9, 0); same(out.bytes, [[3, 6], [2, 5], [1, 4]], "90 degrees")
        vImageRotate90_Planar8(&small.buffer, &out.buffer, UInt8(kRotate90DegreesClockwise), 9, 0); same(out.bytes, [[4, 1], [5, 2], [6, 3]], "90 degrees clockwise")
        out = Picture(3, 2); vImageRotate90_Planar8(&small.buffer, &out.buffer, 2, 9, 0); same(out.bytes, [[6, 5, 4], [3, 2, 1]], "180 degrees")
        out = Picture(5, 2); vImageRotate90_Planar8(&small.buffer, &out.buffer, 0, 9, 0); same(out.bytes, [[9, 1, 2, 3, 9], [9, 4, 5, 6, 9]], "background")
        // Free rotation agrees with quarter turns, and needs an edge style
        let square = Picture(floats: (0..<5).map { y in (0..<5).map { Float($0 * $0 + 7 * y) } }), turned = Picture(5, 5, 1, size: 4), quarter = Picture(5, 5, 1, size: 4)
        vImageRotate90_PlanarF(&square.buffer, &quarter.buffer, 1, 0, 0); same(vImageRotate_PlanarF(&square.buffer, &turned.buffer, nil, .pi / 2, 0, vImage_Flags(kvImageBackgroundColorFill)), 0, "rotate"); close(turned.floats, quarter.floats, "a free quarter turn", 1e-3)
        same(vImageRotate_PlanarF(&square.buffer, &turned.buffer, nil, 1, 0, 0), kvImageInvalidEdgeStyle, "no edge style")
        // A transform moves up, as in Core Graphics
        var move = vImage_AffineTransform(a: 1, b: 0, c: 0, d: 1, tx: 1, ty: 1); let moved = Picture(3, 2); vImageAffineWarp_Planar8(&small.buffer, &moved.buffer, nil, &move, 9, vImage_Flags(kvImageBackgroundColorFill)); same(moved.bytes, [[9, 4, 5], [9, 9, 9]], "move by one")
        // Scaling
        let flat = Picture(bytes: Array(repeating: Array(repeating: 77, count: 40), count: 30)), less = Picture(17, 11); vImageScale_Planar8(&flat.buffer, &less.buffer, nil, 0); same(less.bytes.joined().allSatisfy { $0 == 77 }, true, "a flat picture stays flat")
        let slope = Picture(floats: Array(repeating: (0..<64).map { Float($0) }, count: 64)), half = Picture(32, 32, 1, size: 4); vImageScale_PlanarF(&slope.buffer, &half.buffer, nil, vImage_Flags(kvImageHighQualityResampling)); close([Array(half.floats[9][8..<24])], [(8..<24).map { Float($0) * 2 + 0.5 }], "half of a slope", 0.05)
        let copy = Picture(3, 2); vImageScale_Planar8(&small.buffer, &copy.buffer, nil, 0); same(copy.bytes, small.bytes, "same size")
        // Alpha
        let one = Picture(bytes: [[128, 255, 100, 0]], 4), done = Picture(1, 1, 4); vImagePremultiplyData_ARGB8888(&one.buffer, &done.buffer, 0); same(done.bytes, [[128, 128, 50, 0]], "premultiply"); vImageUnpremultiplyData_ARGB8888(&done.buffer, &done.buffer, 0); same(done.bytes, [[128, 255, 100, 0]], "and back")
        let last = Picture(bytes: [[255, 100, 0, 128]], 4); vImagePremultiplyData_RGBA8888(&last.buffer, &done.buffer, 0); same(done.bytes, [[128, 50, 0, 128]], "alpha last")
        let top = Picture(bytes: [[128, 128, 0, 0]], 4), under = Picture(bytes: [[255, 0, 0, 255]], 4); vImagePremultipliedAlphaBlend_ARGB8888(&top.buffer, &under.buffer, &done.buffer, 0); same(done.bytes, [[255, 128, 0, 127]], "blend premultiplied")
        let plain = Picture(bytes: [[128, 255, 0, 0]], 4); vImageAlphaBlend_ARGB8888(&plain.buffer, &under.buffer, &done.buffer, 0); same(done.bytes, [[255, 128, 0, 127]], "blend")
        vImageFlatten_ARGB8888(&plain.buffer, &done.buffer, [255, 0, 0, 255], false, 0); same(done.bytes, [[255, 128, 0, 127]], "flatten")
        vImageOverwriteChannelsWithScalar_ARGB8888(7, &one.buffer, &done.buffer, 0x8, 0); same(done.bytes, [[7, 255, 100, 0]], "overwrite alpha"); vImageExtractChannel_ARGB8888(&one.buffer, &moved.buffer, 2, 0)
        var color: [UInt8] = [1, 2, 3, 4]; vImageBufferFill_ARGB8888(&done.buffer, &color, 0); same(done.bytes, [[1, 2, 3, 4]], "fill")
        // Convolution, dilation and erosion
        let dot = Picture(bytes: [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 9, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]), result = Picture(5, 5)
        vImageConvolve_Planar8(&dot.buffer, &result.buffer, nil, 0, 0, [1, 2, 3, 4, 5, 6, 7, 8, 9], 3, 3, 9, 0, vImage_Flags(kvImageEdgeExtend)); same(result.bytes, [[0, 0, 0, 0, 0], [0, 9, 8, 7, 0], [0, 6, 5, 4, 0], [0, 3, 2, 1, 0], [0, 0, 0, 0, 0]], "the kernel isn't turned")
        vImageMax_Planar8(&dot.buffer, &result.buffer, nil, 0, 0, 3, 1, 0); same(result.bytes.map { $0[2] }, [0, 9, 9, 9, 0], "max"); vImageMin_Planar8(&dot.buffer, &result.buffer, nil, 0, 0, 3, 3, 0); same(result.bytes.joined().max(), 0, "min")
        // Histograms and tables
        var counts = [vImagePixelCount](repeating: 0, count: 256); vImageHistogramCalculation_Planar8(&dot.buffer, &counts, 0); same([counts[0], counts[9]], [24, 1], "histogram")
        let steps = Picture(bytes: [[50, 60, 70, 100]]), wide = Picture(4, 1); vImageContrastStretch_Planar8(&steps.buffer, &wide.buffer, 0); same(wide.bytes, [[0, 51, 102, 255]], "contrast stretch"); vImageEqualization_Planar8(&steps.buffer, &wide.buffer, 0); same(wide.bytes, [[0, 85, 170, 255]], "equalization")
        let table = (0...255).map { UInt8(255 - $0) }; vImageTableLookUp_Planar8(&steps.buffer, &wide.buffer, table, 0); same(wide.bytes, [[205, 195, 185, 155]], "table")
        // Channels and kinds of numbers
        let parts = (0..<4).map { _ in Picture(1, 1) }; vImageConvert_ARGB8888toPlanar8(&one.buffer, &parts[0].buffer, &parts[1].buffer, &parts[2].buffer, &parts[3].buffer, 0); same(parts.map { $0.bytes[0][0] }, [128, 255, 100, 0], "split"); vImageConvert_Planar8toARGB8888(&parts[3].buffer, &parts[2].buffer, &parts[1].buffer, &parts[0].buffer, &done.buffer, 0); same(done.bytes, [[0, 100, 255, 128]], "join")
        let real = Picture(3, 2, 1, size: 4); vImageConvert_Planar8toPlanarF(&small.buffer, &real.buffer, 1, 0, 0); close(real.floats, [[1, 2, 3], [4, 5, 6]].map { $0.map { $0 / 255 } }, "to floats"); vImageConvert_PlanarFtoPlanar8(&real.buffer, &copy.buffer, 1, 0, 0); same(copy.bytes, small.bytes, "and back")
        let rgb = Picture(bytes: [[10, 20, 30]], 3); vImageConvert_RGB888toBGRA8888(&rgb.buffer, nil, 255, &done.buffer, false, 0); same(done.bytes, [[30, 20, 10, 255]], "RGB to BGRA"); vImageConvert_BGRA8888toRGB888(&done.buffer, &rgb.buffer, 0); same(rgb.bytes, [[10, 20, 30]], "and back")
        let long = Picture(1, 1, 4, size: 2); vImageConvert_ARGB8888ToARGB16U(&one.buffer, &long.buffer, [0, 1, 2, 3], 0, [0, 0, 0, 0], 0); same(long.words, [[32896, 65535, 25700, 0]], "16 bits")
        let grey = Picture(1, 1); vImageMatrixMultiply_ARGB8888ToPlanar8(&one.buffer, &grey.buffer, [0, 77, 150, 29], 256, nil, 0, 0); same(grey.bytes, [[135]], "luminance")
        // Video: white, black and red, in the narrow range
        let luma = Picture(bytes: [[235, 235, 16, 16, 81, 81], [235, 235, 16, 16, 81, 81]]), chroma = Picture(bytes: [[128, 128, 128, 128, 90, 240]], 2), shown = Picture(6, 2, 4); var range = vImage_YpCbCrPixelRange(Yp_bias: 16, CbCr_bias: 128, YpRangeMax: 235, CbCrRangeMax: 240, YpMax: 235, YpMin: 16, CbCrMax: 240, CbCrMin: 16), info = vImage_YpCbCrToARGB()
        vImageConvert_YpCbCrToARGB_GenerateConversion(kvImage_YpCbCrToARGBMatrix_ITU_R_601_4, &range, &info, kvImage420Yp8_CbCr8, kvImageARGB8888, 0); vImageConvert_420Yp8_CbCr8ToARGB8888(&luma.buffer, &chroma.buffer, &shown.buffer, &info, nil, 255, 0)
        same(shown.bytes[1][0..<4], [255, 255, 255, 255], "white"); same(shown.bytes[1][8..<12], [255, 0, 0, 0], "black"); same(shown.bytes[0][16] == 255 && shown.bytes[0][17] >= 253 && shown.bytes[0][18] <= 1 && shown.bytes[0][19] <= 1, true, "red \(shown.bytes[0][16...])")
        // Core Graphics
        let space = CGColorSpaceCreateDeviceRGB(), context = CGContext(data: nil, width: 4, height: 3, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!; context.setFillColor(red: 1, green: 0, blue: 0, alpha: 1); context.fill(CGRect(x: 0, y: 0, width: 4, height: 1))
        let image = context.makeImage()!, argb = vImage_CGImageFormat(bitsPerComponent: 8, bitsPerPixel: 32, colorSpace: space, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue))!; let buffer = try vImage_Buffer(cgImage: image, format: argb); defer { buffer.free() }
        same((0..<4).map { buffer.data.load(fromByteOffset: 2 * buffer.rowBytes + $0, as: UInt8.self) }, [255, 255, 0, 0], "an image drawn into another layout"); same(buffer.data.load(as: UInt32.self), 0, "clear")
        let again = try buffer.createCGImage(format: argb); same([again.width, again.height, again.bitsPerPixel], [4, 3, 32], "createCGImage"); let own = try vImage_Buffer(cgImage: image); defer { own.free() }; same((0..<4).map { own.data.load(fromByteOffset: 2 * own.rowBytes + $0, as: UInt8.self) }, [255, 0, 0, 255], "the image's own layout")
        same(vImage_CGImageFormat(cgImage: image)?.componentCount, 4, "components")
        let big = Picture(1024, 1024, 4), other = Picture(512, 512, 4); var start = Date(); vImageScale_ARGB8888(&big.buffer, &other.buffer, nil, 0); print("  scale 1024 to 512: \(Int(Date().timeIntervalSince(start) * 1000)) ms"); start = Date(); vImagePremultiplyData_RGBA8888(&big.buffer, &big.buffer, 0); print("  premultiply: \(Int(Date().timeIntervalSince(start) * 1000)) ms")
        start = Date(); vImageConvolve_ARGB8888(&other.buffer, &other.buffer, nil, 0, 0, [Int16](repeating: 1, count: 25), 5, 5, 25, nil, 8); print("  convolve 512 by 5 x 5: \(Int(Date().timeIntervalSince(start) * 1000)) ms")
        finish("Pictures in Accelerate")
    }
}
