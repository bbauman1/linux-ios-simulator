import CoreGraphics
import CoreVideo
import Foundation

// Core Video's rarer names: padding around pictures, formats and what is known of them, and the typed buffers and attachments of iOS 26 and 27.

func made(_ w: Int, _ h: Int, _ f: OSType, _ more: [CFString: Any] = [:]) -> CVPixelBuffer { let d = NSMutableDictionary(); for (k, v) in more { d[k] = v }; var b: CVPixelBuffer?; same(CVPixelBufferCreate(nil, w, h, f, d, &b), kCVReturnSuccess, "make \(f)"); return b! }

@main struct CoreVideoNamesTests {
  // Apart from `finish`, which never returns: optimized code of Swift 6.3 lets go of a value with one owner too early in a function that ends that way.
  static func main() throws { try run(); finish("Core Video names") }
  static func run() throws {
    // Padding: room around the picture that repeats its edge
    let p = made(4, 3, kCVPixelFormatType_32BGRA, [kCVPixelBufferExtendedPixelsLeftKey: 2, kCVPixelBufferExtendedPixelsRightKey: 3, kCVPixelBufferExtendedPixelsTopKey: 1, kCVPixelBufferExtendedPixelsBottomKey: 2])
    var l = 0, r = 0, t = 0, u = 0; CVPixelBufferGetExtendedPixels(p, &l, &r, &t, &u); check(l >= 2 && r >= 3 && t >= 1 && u >= 2, "room on all sides")
    let base = CVPixelBufferGetBaseAddress(p)!, row = CVPixelBufferGetBytesPerRow(p)
    for y in 0..<3 { for x in 0..<4 { base.storeBytes(of: UInt32(y * 10 + x), toByteOffset: y * row + x * 4, as: UInt32.self) } }
    same(CVPixelBufferFillExtendedPixels(p), kCVReturnSuccess, "fill")
    func at(_ x: Int, _ y: Int) -> UInt32 { base.load(fromByteOffset: y * row + x * 4, as: UInt32.self) }
    same(at(-2, 0), 0, "left"); same(at(6, 1), 13, "right"); same(at(2, -1), 2, "top"); same(at(-1, 4), 20, "corner"); same(at(6, 4), 23, "other corner"); same(at(1, 1), 11, "the picture stays")

    // Every known format can be described, and most can be made
    let known = CVPixelFormatDescriptionArrayCreateWithAllPixelFormatTypes(nil)! as NSArray; check(known.count > 60, "\(known.count) formats")
    let d = CVPixelFormatDescriptionCreateWithPixelFormatType(nil, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange)! as NSDictionary
    same((d[kCVPixelFormatPlanes] as? NSArray)?.count, 2, "two planes")

    // Names for numbers, both ways
    same(CVYCbCrMatrixGetIntegerCodePointForString(kCVImageBufferYCbCrMatrix_ITU_R_2020), 9, "matrix")
    same(CVColorPrimariesGetStringForIntegerCodePoint(1)?.takeUnretainedValue(), kCVImageBufferColorPrimaries_ITU_R_709_2, "primaries"); same(CVTransferFunctionGetIntegerCodePointForString("nothing" as CFString), 2, "unknown")

    // A buffer with an owner
    var a = CVPixelBufferCreationAttributes(pixelFormatType: .init(rawValue: kCVPixelFormatType_32BGRA), size: .init(width: 8, height: 4), compatibility: [.metalTexture], bytesPerRowAlignment: 128)
    a.backing = .ioSurface
    var one = try CVMutablePixelBuffer(a)
    same(one.size, .init(width: 8, height: 4), "size"); check(!one.isPlanar, "one piece"); same(one.planeCount, 0, "no planes"); same(one.planeProperties[0].bytesPerRow % 128, 0, "rows as asked")
    check(one.withUnsafeBackingIOSurfaceIfPresent { $0.width } == 8, "a surface")
    one.accessUnsafeMutableRawPlaneBytes { planes in for i in planes[0].bytes.indices { planes[0].bytes[i] = UInt8(truncatingIfNeeded: i) } }
    one.attachments.colorPrimaries = .itu_R_709_2
    one.attachments.cleanAperture = .init(width: 6, height: 4, horizontalOffset: 1, verticalOffset: 0)
    one.attachments.chromaField = .init(fieldLocation: .progressive(.left), subsampling: .`4:2:0`)
    one.withUnsafeBuffer { b in
      same(CVBufferCopyAttachment(b, kCVImageBufferColorPrimariesKey, nil) as? NSString, kCVImageBufferColorPrimaries_ITU_R_709_2, "the old way sees it")
      same(CVBufferCopyAttachment(b, kCVImageBufferChromaLocationTopFieldKey, nil) as? NSString, kCVImageBufferChromaLocation_Left, "a value under several keys")
      same(CVImageBufferGetCleanRect(b).width, 6, "clean part"); CVBufferSetAttachment(b, kCVImageBufferGammaLevelKey, NSNumber(value: 2.2), .shouldNotPropagate)
    }
    same(one.attachments.gammaLevel.map { Int(($0 * 10).rounded()) }, 22, "and the new way sees the old"); same(one.attachments.attachedMode(of: \.gammaLevel), .shouldNotPropagate, "how it was attached")
    same(one.attachments.chromaField?.fieldLocation, .progressive(.left), "chroma"); check(one.attachments.transferFunction == nil, "nothing there")
    let kept = one.attachments.copy(); same(kept.cleanAperture?.width, 6, "copy")
    let c = one.creationAttributes; same(c.size, a.size, "attributes again"); check(c.compatibility.contains(.metalTexture), "for Metal")
    check(one.isCompatibleWith(a), "fits"); var other = a; other.size.width = 9; check(!one.isCompatibleWith(other), "doesn't fit")
    let read = CVReadOnlyPixelBuffer(one); same(read.accessUnsafeRawPlaneBytes { $0[0].bytes[5] }, 5, "to read"); same(read.attachments.colorPrimaries, .itu_R_709_2, "attachments go along")
    do { a.size = .init(width: 0, height: 1); _ = try CVMutablePixelBuffer(a); check(false, "no width") } catch let e as CVError { check(e == .invalidSize || e == .invalidArgument, "error \(e)") }

    // What several users ask for
    let f1 = CVPixelFormatType(rawValue: kCVPixelFormatType_32BGRA), f2 = CVPixelFormatType(rawValue: kCVPixelFormatType_32RGBA)
    let x = CVPixelBufferAttributes(pixelFormatTypes: [f1, f2], size: .init(width: 8, height: 8), bytesPerRowAlignment: 16), y = CVPixelBufferAttributes(pixelFormatTypes: [f2], compatibility: [.metalTexture], bytesPerRowAlignment: 64)
    let both = CVPixelBufferAttributes(merging: [x, y]); same(both?.pixelFormatTypes, [f2], "format for both"); same(both?.bytesPerRowAlignment, 64, "the larger one"); same(both?.size?.width, 8, "size"); check(both?.compatibility.contains(.metalTexture) == true, "for Metal")
    check(CVPixelBufferAttributes(merging: [x, .init(size: .init(width: 9, height: 8))]) == nil, "two sizes")
    var old: CFDictionary?; same(CVPixelBufferCreateResolvedAttributesDictionary(nil, [[kCVPixelBufferWidthKey: 4] as NSDictionary, [kCVPixelBufferHeightKey: 5] as NSDictionary] as NSArray, &old), kCVReturnSuccess, "the old way"); same(old?.count, 2, "both parts")

    // A pool with a limit
    let pool = try CVMutablePixelBuffer.Pool(pixelBufferAttributes: .init(pixelFormatType: f1, size: .init(width: 4, height: 4)))
    let first = try pool.makeMutablePixelBuffer(.init(allocationThreshold: 1))
    do { _ = try pool.makeMutablePixelBuffer(.init(allocationThreshold: 1)); check(false, "over the limit") } catch let e as CVError { same(e, .wouldExceedAllocationThreshold, "limit") }
    same(first.size.width, 4, "from the pool"); pool.flush()

    // Raw pictures
    var raw = CVAttachmentContainer<CVPixelBufferAttachmentKeyDefinitions>()
    raw.proResRawMetadata = .init(blackLevel: 256, whiteLevel: 4095, whiteBalanceRedFactor: 2, whiteBalanceBlueFactor: 1.5, colorMatrix: [1, 0, 0, 0, 1, 0, 0, 0, 1], gainFactor: 1.25)
    raw.senselArrayPattern = .bayerGBRG
    same(raw.proResRawMetadata?.whiteLevel, 4095, "white"); same(raw.proResRawMetadata?.colorMatrix[4], 1, "matrix"); check(raw.proResRawMetadata?.whiteBalanceCCT == nil, "not given"); same(raw.senselArrayPattern, .bayerGBRG, "pattern")
  }
}
