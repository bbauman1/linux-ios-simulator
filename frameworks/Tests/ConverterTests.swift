import Accelerate
import CoreGraphics
import CoreVideo
import Foundation

let rgb = CGColorSpaceCreateDeviceRGB(), srgb = CGColorSpace(name: CGColorSpace.sRGB)!, gray = CGColorSpaceCreateDeviceGray(), p3 = CGColorSpace(name: CGColorSpace.displayP3)!
func format(_ bits: Int, _ all: Int, _ info: UInt32, _ space: CGColorSpace = srgb) -> vImage_CGImageFormat { vImage_CGImageFormat(bitsPerComponent: bits, bitsPerPixel: all, colorSpace: space, bitmapInfo: .init(rawValue: info))! }
/// Runs bytes of one pixel or a few through a converter
func turned(_ bytes: [UInt8], _ w: Int, _ a: vImage_CGImageFormat, _ b: vImage_CGImageFormat, background: [CGFloat]? = nil) -> [UInt8] {
  var a = a, b = b, error = 0, input = bytes; guard let c = vImageConverter_CreateWithCGImageFormat(&a, &b, background, 0, &error)?.takeRetainedValue() else { return [UInt8(truncatingIfNeeded: error)] }
  var out = [UInt8](repeating: 0, count: w * Int(b.bitsPerPixel) / 8)
  let n = input.count, m = out.count; input.withUnsafeMutableBytes { i in out.withUnsafeMutableBytes { o in var s = vImage_Buffer(data: i.baseAddress, height: 1, width: UInt(w), rowBytes: n), d = vImage_Buffer(data: o.baseAddress, height: 1, width: UInt(w), rowBytes: m); vImageConvert_AnyToAny(c, &s, &d, nil, 0) } }; return out
}
func near(_ a: [UInt8], _ b: [UInt8], _ off: Int = 1) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs(Int($0) - Int($1)) <= off } }
func filled(_ code: OSType, _ w: Int, _ h: Int) -> CVPixelBuffer { var b: CVPixelBuffer?; _ = CVPixelBufferCreate(nil, w, h, code, nil, &b); return b! }

@main struct Tests {
  static func main() throws {
    // Orders of channels
    let rgba = format(8, 32, 3), bgra = format(8, 32, 4 | 0x2000), argb = format(8, 32, 4), rgbx = format(8, 32, 5), multiplied = format(8, 32, 1), three = format(8, 24, 0)
    same(turned([10, 20, 30, 40], 1, rgba, bgra), [30, 20, 10, 40], "RGBA to BGRA"); same(turned([10, 20, 30, 40], 1, rgba, argb), [40, 10, 20, 30], "RGBA to ARGB"); same(turned([30, 20, 10, 40], 1, bgra, three), [10, 20, 30], "BGRA to RGB"); same(turned([1, 2, 3], 1, three, rgbx), [1, 2, 3, 255], "a pixel without alpha is filled up")
    same(turned([200, 100, 50, 128], 1, rgba, multiplied), [100, 50, 25, 128], "multiplied"); check(near(turned([100, 50, 25, 128], 1, multiplied, rgba), [199, 100, 50, 128]), "and back")
    same(turned([200, 100, 50, 0], 1, rgba, three, background: [1, 1, 1]), [255, 255, 255], "background where nothing is"); check(near(turned([0, 0, 0, 128], 1, rgba, three, background: [1, 1, 1]), [127, 127, 127]), "half of the background")
    // Depths
    same(turned([0, 128, 255, 255], 1, rgba, format(16, 64, 3 | 0x1000)), [0, 0, 0x80, 0x80, 0xFF, 0xFF, 0xFF, 0xFF], "16 bits"); same(turned([1, 2, 255, 255], 1, rgba, format(16, 64, 3 | 0x4000 >> 2)).count, 8, "size")
    let floats = turned([0, 51, 255, 255], 1, rgba, format(32, 128, 3 | 0x2100)).withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }; check(abs(floats[1] - 0.2) < 1e-6 && floats[2] == 1, "floats"); let half = turned([0, 51, 255, 255], 1, rgba, format(16, 64, 3 | 0x1100)).withUnsafeBytes { Array($0.bindMemory(to: Float16.self)) }; check(abs(half[1] - 0.2) < 1e-3 && half[3] == 1, "halves")
    let back = turned(turned([9, 88, 177, 250], 1, rgba, format(16, 64, 3 | 0x1100)), 1, format(16, 64, 3 | 0x1100), rgba); same(back, [9, 88, 177, 250], "halves and back"); same(turned([255, 0, 0, 255], 1, rgba, format(5, 16, 6 | 0x1000)), [0, 0xFC], "red in 5 bits"); same(turned([0, 0x7C], 1, format(5, 16, 6 | 0x1000), rgba), [255, 0, 0, 255], "and back")
    // Color spaces
    same(turned([255, 255, 255, 255], 1, rgba, format(8, 32, 3, p3)), [255, 255, 255, 255], "white stays white"); check(near(turned([255, 0, 0, 255], 1, rgba, format(8, 32, 3, p3)), [234, 51, 35, 255]), "sRGB's red in P3"); check(near(turned([234, 51, 35, 255], 1, format(8, 32, 3, p3), rgba), [255, 0, 0, 255], 2), "and back")
    let dim = turned([128, 128, 128, 255], 1, rgba, format(8, 8, 0, CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)!)); check(near(dim, [128], 1), "gray \(dim)"); same(turned([255], 1, format(8, 8, 0, CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)!), rgba), [255, 255, 255, 255], "white from gray")
    let light = turned([255, 128, 0, 255], 1, rgba, format(32, 128, 3 | 0x2100, CGColorSpace(name: CGColorSpace.linearSRGB)!)).withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }; check(abs(light[1] - 0.2159) < 1e-3 && abs(light[2]) < 1e-3, "linear light \(light)")
    // Formats
    var a = rgba, b = format(8, 32, 3), c = bgra; check(vImageCGImageFormat_IsEqual(&a, &b) && !vImageCGImageFormat_IsEqual(&a, &c), "equal formats"); same(vImageCGImageFormat_GetComponentCount(&a), 4, "four"); var t = three; same(vImageCGImageFormat_GetComponentCount(&t), 3, "three")
    // Planes: one buffer for each channel
    let planar = try vImageConverter.make(sourceFormat: rgba, destinationFormat: format(8, 8, 3)); same(planar.destinationBufferCount, 4, "four planes"); same(planar.sourceBufferCount, 1, "from one"); same(planar.destinationBuffers(colorSpace: rgb), [.rgbRed, .rgbGreen, .rgbBlue, .alpha], "what the planes are"); same(planar.sourceBuffers(colorSpace: rgb), [.coreGraphics], "one picture")
    var pixels: [UInt8] = [1, 2, 3, 4, 5, 6, 7, 8], out = [UInt8](repeating: 0, count: 8)
    pixels.withUnsafeMutableBytes { i in out.withUnsafeMutableBytes { o in var s = vImage_Buffer(data: i.baseAddress, height: 1, width: 2, rowBytes: 8); let d = (0..<4).map { vImage_Buffer(data: o.baseAddress! + 2 * $0, height: 1, width: 2, rowBytes: 2) }; same(vImageConvert_AnyToAny(planar, &s, d, nil, 0), 0, "status") } }; same(out, [1, 5, 2, 6, 3, 7, 4, 8], "planes")
    // Video
    same(vImageConverter_GetNumberOfSourceBuffers(planar), 1, "count in C"); let video = vImageCVImageFormat.make(format: .format420YpCbCr8BiPlanarVideoRange, matrix: kvImage_ARGBToYpCbCrMatrix_ITU_R_709_2.pointee, chromaSiting: .left, colorSpace: srgb)!
    same(video.channels, [.luminance, .Cb, .Cr], "channels"); same(video.channelDescription(bufferType: .luminance)?.zero, 16, "black"); same(video.channelDescription(bufferType: .Cb)?.full, 240, "strongest color"); same(video.chromaSiting, .left, "place of the colors"); same(video.formatCode, kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, "code"); same(video.channelCount, 3, "count")
    for (code, matrix, tolerance) in [(kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, kCVImageBufferYCbCrMatrix_ITU_R_709_2, 3), (kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, kCVImageBufferYCbCrMatrix_ITU_R_601_4, 3), (kCVPixelFormatType_420YpCbCr8Planar, kCVImageBufferYCbCrMatrix_ITU_R_601_4, 3), (kCVPixelFormatType_422YpCbCr8, kCVImageBufferYCbCrMatrix_ITU_R_709_2, 3), (kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange, kCVImageBufferYCbCrMatrix_ITU_R_2020, 1), (kCVPixelFormatType_444YpCbCr10BiPlanarFullRange, kCVImageBufferYCbCrMatrix_ITU_R_709_2, 1), (kCVPixelFormatType_4444AYpCbCr8, kCVImageBufferYCbCrMatrix_ITU_R_601_4, 3), (kCVPixelFormatType_422YpCbCr10, kCVImageBufferYCbCrMatrix_ITU_R_709_2, 1)] {
      let film = filled(code, 6, 4); CVBufferSetAttachment(film, kCVImageBufferYCbCrMatrixKey, matrix, .shouldPropagate); CVBufferSetAttachment(film, kCVImageBufferChromaLocationTopFieldKey, kCVImageBufferChromaLocation_Left, .shouldPropagate); CVBufferSetAttachment(film, kCVImageBufferCGColorSpaceKey, srgb, .shouldPropagate)
      var source = [UInt8](); for y in 0..<4 { for x in 0..<6 { source += y < 2 ? (x < 2 ? [200, 30, 60, 255] : x < 4 ? [255, 255, 255, 255] : [0, 0, 0, 255]) : [40, 180, 90, 255] } }
      var f = rgba; let name = String(decoding: withUnsafeBytes(of: code.bigEndian) { Array($0) }, as: UTF8.self)
      source.withUnsafeMutableBytes { i in var s = vImage_Buffer(data: i.baseAddress, height: 4, width: 6, rowBytes: 24); same(vImageBuffer_CopyToCVPixelBuffer(&s, &f, film, nil, nil, 0), 0, "\(name): in") }
      var result = vImage_Buffer(); same(vImageBuffer_InitWithCVPixelBuffer(&result, &f, film, nil, nil, 0), 0, "\(name): out"); let got = (0..<4).flatMap { y in (0..<24).map { result.data.load(fromByteOffset: y * result.rowBytes + $0, as: UInt8.self) } }; check(near(got, source, tolerance), "\(name): the same colors \(got.prefix(12))"); free(result.data)
    }
    // White is 235 in video, and black 16.
    let film = filled(kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, 2, 2); var white = [UInt8](repeating: 255, count: 16), f = rgba; let siting = vImageCVImageFormat_Create(kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, kvImage_ARGBToYpCbCrMatrix_ITU_R_601_4, kCVImageBufferChromaLocation_Center, srgb, 0).takeRetainedValue()
    white.withUnsafeMutableBytes { i in var s = vImage_Buffer(data: i.baseAddress, height: 2, width: 2, rowBytes: 8); vImageBuffer_CopyToCVPixelBuffer(&s, &f, film, siting, nil, 0) }; CVPixelBufferLockBaseAddress(film, .readOnly); same(CVPixelBufferGetBaseAddressOfPlane(film, 0)!.load(as: UInt8.self), 235, "white"); same(CVPixelBufferGetBaseAddressOfPlane(film, 1)!.load(as: UInt8.self), 128, "no color"); CVPixelBufferUnlockBaseAddress(film, .readOnly)
    // What is missing is said.
    var error = 0; let bare = vImageCVImageFormat_Create(kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, nil, nil, nil, 0).takeRetainedValue(); check(vImageConverter_CreateForCVToCGImageFormat(bare, &f, nil, 0, &error) == nil, "no converter"); same(error, kvImageCVImageFormat_ColorSpace, "no color space"); bare.colorSpace = srgb; _ = vImageConverter_CreateForCVToCGImageFormat(bare, &f, nil, 0, &error); same(error, kvImageCVImageFormat_ConversionMatrix, "no matrix"); vImageCVImageFormat_CopyConversionMatrix(bare, kvImage_ARGBToYpCbCrMatrix_ITU_R_601_4, 1); _ = vImageConverter_CreateForCVToCGImageFormat(bare, &f, nil, 0, &error); same(error, kvImageCVImageFormat_ChromaSiting, "no siting"); bare.chromaSiting = .center; check(vImageConverter_CreateForCVToCGImageFormat(bare, &f, nil, 0, &error)?.takeRetainedValue() != nil && error == 0, "complete")
    var threw: vImage.Error?; do { _ = try vImageConverter.make(sourceFormat: vImageCVImageFormat.make(format: .format1Monochrome, colorSpace: gray)!, destinationFormat: rgba) } catch { threw = error as? vImage.Error }; same(threw, .invalidCVImageFormat, "bits aren't converted")
    let copy = vImageCVImageFormat_Copy(video).takeRetainedValue(); copy.chromaSiting = .top; same(video.chromaSiting, .left, "a copy of its own"); var kind: vImageMatrixType = 9; check(vImageCVImageFormat_GetConversionMatrix(copy, &kind) != nil && kind == 1, "matrix"); same(vImageCVImageFormat.make(format: .format32BGRA, colorSpace: srgb)?.channels, [.rgbRed, .rgbGreen, .rgbBlue, .alpha], "channels of a picture")
    // Into the pixel buffer itself
    let screen = filled(kCVPixelFormatType_32BGRA, 2, 1), to = vImageCVImageFormat.make(format: .format32BGRA, colorSpace: srgb)!, into = try vImageConverter.make(sourceFormat: rgba, destinationFormat: to); CVPixelBufferLockBaseAddress(screen, []); var place = vImage_Buffer(); same(vImageBuffer_InitForCopyToCVPixelBuffer(&place, into, screen, 512), 0, "place"); same(place.data, CVPixelBufferGetBaseAddress(screen), "its memory")
    try pixels.withUnsafeMutableBytes { i in try into.convert(source: vImage_Buffer(data: i.baseAddress, height: 1, width: 2, rowBytes: 8), destination: &place) }; same((0..<8).map { place.data.load(fromByteOffset: $0, as: UInt8.self) }, [3, 2, 1, 4, 7, 6, 5, 8], "written there"); CVPixelBufferUnlockBaseAddress(screen, []); check(try !into.mustOperateOutOfPlace(source: place, destination: place) && planar.mustOperateOutOfPlace(source: place, destination: place), "in place")
    // Color spaces from numbers: sRGB's own
    var primaries = vImageRGBPrimaries(red_x: 0.64, green_x: 0.3, blue_x: 0.15, white_x: 0.3127, red_y: 0.33, green_y: 0.6, blue_y: 0.06, white_y: 0.329), curve = vImageTransferFunction(c0: 1.055, c1: 1, c2: 0, c3: -0.055, gamma: 1 / 2.4, cutoff: 0.0031308, c4: 12.92, c5: 0)
    let own = vImageCreateRGBColorSpaceWithPrimariesAndTransferFunction(&primaries, &curve, .defaultIntent, 0, &error).takeRetainedValue(); check(near(turned([200, 100, 50, 255, 5, 3, 90, 255], 2, rgba, format(8, 32, 3, own)), [200, 100, 50, 255, 5, 3, 90, 255]), "sRGB by its numbers")
    var point = vImageWhitePoint(white_x: 0.3127, white_y: 0.329); let dark = vImageCreateMonochromeColorSpaceWithWhitePointAndTransferFunction(&point, &curve, .defaultIntent, 0, &error).takeRetainedValue(); same(dark.numberOfComponents, 1, "gray"); check(near(turned([90, 90, 90, 255], 1, rgba, format(8, 8, 0, dark)), [90]), "gray by its numbers")
    finish("Converter")
  }
}
