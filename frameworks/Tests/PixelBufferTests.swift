import CoreImage
import CoreML
import CoreMedia
import CoreVideo
import Foundation
import VideoToolbox
import Vision

func made(_ w: Int, _ h: Int, _ f: OSType) -> CVPixelBuffer { var b: CVPixelBuffer?; same(CVPixelBufferCreate(kCFAllocatorDefault, w, h, f, [kCVPixelBufferCGImageCompatibilityKey: true] as NSDictionary, &b), kCVReturnSuccess, "make"); return b! }
/// Red, green, blue and white quarters
func quarters(_ w: Int, _ h: Int) -> [UInt8] { (0..<h).flatMap { y in (0..<w).flatMap { x -> [UInt8] in y < h / 2 ? x < w / 2 ? [255, 0, 0, 255] : [0, 255, 0, 255] : x < w / 2 ? [0, 0, 255, 255] : [255, 255, 255, 255] } } }
func near(_ a: [UInt8], _ b: [UInt8], _ by: Int) -> Bool { a.count == b.count && zip(a, b).allSatisfy { abs(Int($0) - Int($1)) <= by } }

@main struct PixelBufferTests {
  static func main() {
    // Layout
    let b = made(30, 20, kCVPixelFormatType_32BGRA)
    same(CVPixelBufferGetWidth(b), 30, "width"); same(CVPixelBufferGetBytesPerRow(b), 128, "rows are multiples of 64 bytes"); check(!CVPixelBufferIsPlanar(b), "one plane"); same(CVPixelBufferGetPlaneCount(b), 0, "no planes")
    let v = made(31, 21, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange)
    same(CVPixelBufferGetPlaneCount(v), 2, "two planes"); same(CVPixelBufferGetWidthOfPlane(v, 1), 16, "half, rounded up"); same(CVPixelBufferGetHeightOfPlane(v, 1), 11, "half the height")
    check(CVPixelBufferGetBaseAddressOfPlane(v, 1)! > CVPixelBufferGetBaseAddressOfPlane(v, 0)!, "colors after brightness")
    var none: CVPixelBuffer?; same(CVPixelBufferCreate(nil, 4, 4, 12345, nil, &none), kCVReturnInvalidPixelFormat, "unknown format"); same(CVPixelBufferCreate(nil, 0, 4, kCVPixelFormatType_32BGRA, nil, &none), kCVReturnInvalidSize, "no size")

    // Colors through every format
    let picture = quarters(16, 8)
    for (f, by) in [(kCVPixelFormatType_32BGRA, 0), (kCVPixelFormatType_32ARGB, 0), (kCVPixelFormatType_32RGBA, 0), (kCVPixelFormatType_24RGB, 0), (kCVPixelFormatType_64RGBAHalf, 1), (kCVPixelFormatType_128RGBAFloat, 0), (kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, 3), (kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, 3), (kCVPixelFormatType_420YpCbCr8Planar, 3), (kCVPixelFormatType_444YpCbCr8BiPlanarFullRange, 3)] {
      let one = made(16, 8, f); check(one._simFill(rgba: picture, rowBytes: 64), "fill \(f)"); check(near(one._simRGBA()!, picture, by), "colors of \(f)")
    }
    // Memory of the app's own
    nonisolated(unsafe) let own = UnsafeMutableRawPointer.allocate(byteCount: 64, alignment: 16); nonisolated(unsafe) var freed = false
    do { var x: CVPixelBuffer?; CVPixelBufferCreateWithBytes(nil, 4, 4, kCVPixelFormatType_32BGRA, own, 16, { _, p in freed = p == UnsafeRawPointer(own) }, nil, nil, &x); check(CVPixelBufferGetBaseAddress(x!) == own, "same memory"); check(!freed, "still in use") }
    check(freed, "given back"); own.deallocate()

    CVBufferSetAttachment(b, kCVImageBufferColorPrimariesKey, kCVImageBufferColorPrimaries_P3_D65, .shouldPropagate); CVBufferSetAttachment(b, "mine", NSNumber(value: 3), .shouldNotPropagate)
    let c = made(4, 4, kCVPixelFormatType_32BGRA); CVBufferPropagateAttachments(b, c)
    same(CVBufferCopyAttachment(c, kCVImageBufferColorPrimariesKey, nil) as? NSString, kCVImageBufferColorPrimaries_P3_D65, "goes along"); check(CVBufferCopyAttachment(c, "mine", nil) == nil, "stays")

    var pool: CVPixelBufferPool?; same(CVPixelBufferPoolCreate(nil, nil, [kCVPixelBufferWidthKey: 8, kCVPixelBufferHeightKey: 6, kCVPixelBufferPixelFormatTypeKey: kCVPixelFormatType_32BGRA] as NSDictionary, &pool), 0, "pool")
    var pooled: CVPixelBuffer?; CVPixelBufferPoolCreatePixelBuffer(nil, pool!, &pooled); same(CVPixelBufferGetHeight(pooled!), 6, "from the pool")

    // Core Image
    let q = made(16, 8, kCVPixelFormatType_32BGRA); q._simFill(rgba: picture, rowBytes: 64)
    let image = CIImage(cvPixelBuffer: q); same(image.extent, CGRect(x: 0, y: 0, width: 16, height: 8), "extent"); check(image.pixelBuffer === q, "keeps the buffer")
    let into = made(16, 8, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange); CIContext().render(image, to: into); check(near(into._simRGBA()!, picture, 3), "drawn into video colors")
    let small = made(16, 8, kCVPixelFormatType_32BGRA); CIContext().render(image, to: small, bounds: CGRect(x: 0, y: 0, width: 8, height: 4), colorSpace: CGColorSpaceCreateDeviceRGB())
    let s = small._simRGBA()!; same(Array(s[(7 * 16) * 4..<(7 * 16) * 4 + 4]), [0, 0, 255, 255], "blue is lower left"); same(Array(s[0..<4]), [0, 0, 0, 0], "outside the bounds nothing changes")

    // VideoToolbox
    var cg: CGImage?; same(VTCreateCGImageFromCVPixelBuffer(q, options: nil, imageOut: &cg), 0, "picture"); same(cg?.width, 16, "its width")
    var transfer: VTPixelTransferSession?; VTPixelTransferSessionCreate(allocator: nil, pixelTransferSessionOut: &transfer)
    let big = made(32, 16, kCVPixelFormatType_32ARGB); same(VTPixelTransferSessionTransferImage(transfer!, from: q, to: big), 0, "transfer"); let g = big._simRGBA()!
    same(Array(g[0..<4]), [255, 0, 0, 255], "red stays upper left"); same(Array(g[(31) * 4..<32 * 4]), [0, 255, 0, 255], "green upper right")
    var rotation: VTPixelRotationSession?; VTPixelRotationSessionCreate(nil, &rotation); VTSessionSetProperty(rotation!, key: kVTPixelRotationPropertyKey_Rotation, value: kVTRotation_CW90)
    let turned = made(8, 16, kCVPixelFormatType_32BGRA); same(VTPixelRotationSessionRotateImage(rotation!, q, turned), 0, "rotate"); let t = turned._simRGBA()!
    same(Array(t[0..<4]), [0, 0, 255, 255], "a quarter turn right brings blue up"); same(Array(t[7 * 4..<8 * 4]), [255, 0, 0, 255], "and red to the right")

    // Samples with a picture
    var format: CMVideoFormatDescription?; CMVideoFormatDescriptionCreateForImageBuffer(allocator: nil, imageBuffer: q, formatDescriptionOut: &format); same(format?.dimensions.width, 16, "format's width")
    var timing = CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 30), presentationTimeStamp: CMTime(value: 5, timescale: 30), decodeTimeStamp: .invalid), sample: CMSampleBuffer?
    same(CMSampleBufferCreateReadyWithImageBuffer(allocator: nil, imageBuffer: q, formatDescription: format!, sampleTiming: &timing, sampleBufferOut: &sample), 0, "sample"); same(CMSampleBufferGetImageBuffer(sample!), q, "its picture"); same(sample!.presentationTimeStamp.seconds, 5.0 / 30, "its time")
    same(CMSampleBufferCreateReadyWithImageBuffer(allocator: nil, imageBuffer: b, formatDescription: format!, sampleTiming: &timing, sampleBufferOut: &sample), kCMSampleBufferError_InvalidMediaFormat, "another size")

    // JPEG video there and back, and codecs that are not here
    var coder: VTCompressionSession?; same(VTCompressionSessionCreate(allocator: nil, width: 16, height: 8, codecType: kCMVideoCodecType_H264, encoderSpecification: nil, imageBufferAttributes: nil, compressedDataAllocator: nil, outputCallback: nil, refcon: nil, compressionSessionOut: &coder), kVTCouldNotFindVideoEncoderErr, "no H.264")
    same(VTCompressionSessionCreate(allocator: nil, width: 16, height: 8, codecType: kCMVideoCodecType_JPEG, encoderSpecification: nil, imageBufferAttributes: nil, compressedDataAllocator: nil, outputCallback: nil, refcon: nil, compressionSessionOut: &coder), 0, "JPEG")
    let plain = made(16, 8, kCVPixelFormatType_32BGRA); plain._simFill(rgba: (0..<128).flatMap { _ in [200, 100, 50, 255] as [UInt8] }, rowBytes: 64); nonisolated(unsafe) var packed: CMSampleBuffer?, back: CVImageBuffer?
    VTCompressionSessionEncodeFrame(coder!, imageBuffer: plain, presentationTimeStamp: .zero, duration: .invalid, frameProperties: nil, infoFlagsOut: nil) { _, _, s in packed = s }
    var decoder: VTDecompressionSession?; VTDecompressionSessionCreate(allocator: nil, formatDescription: packed!.formatDescription!, decoderSpecification: nil, imageBufferAttributes: nil, outputCallback: nil, decompressionSessionOut: &decoder)
    VTDecompressionSessionDecodeFrame(decoder!, sampleBuffer: packed!, flags: [], infoFlagsOut: nil) { _, _, b, _, _ in back = b }
    check(near(back!._simRGBA()!, plain._simRGBA()!, 4), "the same colors after JPEG")

    // Blocks
    var block: CMBlockBuffer?; CMBlockBufferCreateEmpty(allocator: nil, capacity: 0, flags: 0, blockBufferOut: &block); check(CMBlockBufferIsEmpty(block!), "empty")
    for part in [[1, 2, 3], [4, 5]] as [[UInt8]] { let p = CMBlockBuffer(copying: Data(part)); same(CMBlockBufferAppendBufferReference(block!, targetBBuf: p, offsetToData: 0, dataLength: 0, flags: 0), 0, "append") }
    same(CMBlockBufferGetDataLength(block!), 5, "length"); check(!CMBlockBufferIsRangeContiguous(block!, atOffset: 0, length: 5), "in two pieces"); var bytes = [UInt8](repeating: 0, count: 3); CMBlockBufferCopyDataBytes(block!, atOffset: 1, dataLength: 3, destination: &bytes); same(bytes, [2, 3, 4], "across pieces")
    var length = 0, total = 0, pointer: UnsafeMutablePointer<CChar>?; CMBlockBufferGetDataPointer(block!, atOffset: 3, lengthAtOffsetOut: &length, totalLengthOut: &total, dataPointerOut: &pointer); same([length, total, Int(pointer!.pointee)], [2, 5, 4], "pointer")
    var whole: CMBlockBuffer?; CMBlockBufferCreateContiguous(allocator: nil, sourceBuffer: block!, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: 0, flags: 0, blockBufferOut: &whole); check(CMBlockBufferIsRangeContiguous(whole!, atOffset: 0, length: 0), "in one piece"); same(CMBlockBufferCopyDataBytes(whole!, atOffset: 4, dataLength: 2, destination: &bytes), kCMBlockBufferBadLengthParameterErr, "too far")
    let raw = malloc(8)!; var fromC: CMBlockBuffer?; same(CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: raw, blockLength: 8, blockAllocator: kCFAllocatorNull, customBlockSource: nil, offsetToData: 0, dataLength: 8, flags: 0, blockBufferOut: &fromC), 0, "borrowed memory"); fromC = nil; free(raw)

    // Sound
    var sound = AudioStreamBasicDescription(mSampleRate: 8000, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked, mBytesPerPacket: 4, mFramesPerPacket: 1, mBytesPerFrame: 4, mChannelsPerFrame: 2, mBitsPerChannel: 16, mReserved: 0), heard: CMAudioFormatDescription?
    CMAudioFormatDescriptionCreate(allocator: nil, asbd: &sound, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &heard); same(CMAudioFormatDescriptionGetStreamBasicDescription(heard!)?.pointee.mSampleRate, 8000, "sample rate")
    same(CMAudioFormatDescriptionGetChannelLayout(heard!, sizeOut: nil) == nil, true, "no layout given")
    var layout = AudioChannelLayout(), arranged: CMAudioFormatDescription?, layoutSize = 0; layout.mChannelLayoutTag = kAudioChannelLayoutTag_Stereo
    CMAudioFormatDescriptionCreate(allocator: nil, asbd: &sound, layoutSize: MemoryLayout<AudioChannelLayout>.size, layout: &layout, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &arranged)
    same(CMAudioFormatDescriptionGetChannelLayout(arranged!, sizeOut: &layoutSize)?.pointee.mChannelLayoutTag, kAudioChannelLayoutTag_Stereo, "layout of the channels"); same(layoutSize, MemoryLayout<AudioChannelLayout>.size, "its size"); same(arranged == heard, false, "a layout makes a difference")
    same(CMAudioFormatDescriptionGetRichestDecodableFormat(arranged!)?.pointee.mASBD.mSampleRate, 8000, "richest format"); same(CMAudioFormatDescriptionGetMostCompatibleFormat(heard!)?.pointee.mChannelLayoutTag, kAudioChannelLayoutTag_Stereo, "its channels")
    let waves = (0..<200).map { Int16($0) }, wave = waves.withUnsafeBytes { CMBlockBuffer(copying: Data($0)) }; var tune: CMSampleBuffer?
    CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: wave, formatDescription: heard!, sampleCount: 100, presentationTimeStamp: .zero, packetDescriptions: nil, sampleBufferOut: &tune)
    same(tune!.duration.seconds, 100.0 / 8000, "duration"); same(CMSampleBufferGetTotalSampleSize(tune!), 400, "size"); let one = tune!.singleSampleBuffers()[10]; same(one.presentationTimeStamp.seconds, 10.0 / 8000, "a sample's time"); same(try? one.dataBuffer!.dataBytes(), Data([20, 0, 21, 0]), "a sample's bytes")
    same(try? tune!.withAudioBufferList { list, _ in Int(list[0].mData!.assumingMemoryBound(to: Int16.self)[5]) + list.count * 1000 }, 1005, "as a buffer list")

    // The older matrix, there and back
    let older = made(16, 8, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange), red = (0..<128).flatMap { _ in [255, 0, 0, 255] as [UInt8] }; CVBufferSetAttachment(older, kCVImageBufferYCbCrMatrixKey, kCVImageBufferYCbCrMatrix_ITU_R_601_4, .shouldPropagate)
    older._simFill(rgba: red, rowBytes: 64); CVPixelBufferLockBaseAddress(older, .readOnly); same(CVPixelBufferGetBaseAddressOfPlane(older, 0)!.load(as: UInt8.self), 76, "BT.601 brightness of red"); CVPixelBufferUnlockBaseAddress(older, .readOnly); check(near(older._simRGBA()!, red, 4), "BT.601 and back")

    // An H.264 stream's own facts: 1280 × 720
    let facts: [UInt8] = [0x67, 0x64, 0x00, 0x1F, 0xAC, 0xD9, 0x40, 0x50, 0x05, 0xBB, 0x01, 0x10, 0x00, 0x00, 0x03, 0x00, 0x10, 0x00, 0x00, 0x03, 0x03, 0xC0, 0xF1, 0x83, 0x19, 0x60]
    let stream = try? CMFormatDescription(h264ParameterSets: [Data(facts), Data([0x68, 0xEB, 0xE3, 0xCB, 0x22, 0xC0])]); same(stream?.dimensions.width, 1280, "H.264 width"); same(stream?.dimensions.height, 720, "H.264 height")
    var count = 0, set: UnsafePointer<UInt8>?, size = 0; CMVideoFormatDescriptionGetH264ParameterSetAtIndex(stream!, parameterSetIndex: 1, parameterSetPointerOut: &set, parameterSetSizeOut: &size, parameterSetCountOut: &count, nalUnitHeaderLengthOut: nil); same([count, size, Int(set![0])], [2, 6, 0x68], "its second set")

    // Core ML and Vision
    let value = try? MLFeatureValue(cgImage: cg!, pixelsWide: 32, pixelsHigh: 32, pixelFormatType: kCVPixelFormatType_32ARGB); same(CVPixelBufferGetHeight(value!.imageBufferValue!), 32, "a model's input"); check(value?.type == .image, "kind")
    let request = VNDetectBarcodesRequest(); try? VNImageRequestHandler(cvPixelBuffer: q).perform([request]); check(request.results?.isEmpty == true, "no codes")
    finish("Pixel buffers")
  }
}
