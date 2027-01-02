import CoreMedia
import CoreVideo
import Foundation
import VideoToolbox

/// H.264 made and read again with VideoToolbox. Needs the libavcodec that comes with ffmpeg.
@main struct VideoCodecTests {
  nonisolated(unsafe) static var failed = 0
  static func same<T: Equatable>(_ a: T, _ b: T, _ what: String) { if a != b { failed += 1; print("FAIL \(what): \(a), expected \(b)") } }

  /// A gray picture with an orange square that moves
  static func paint(_ b: CVPixelBuffer, _ step: Int) {
    let w = CVPixelBufferGetWidth(b), h = CVPixelBufferGetHeight(b); var rgba = [UInt8](repeating: 255, count: w * h * 4)
    for y in 0..<h { for x in 0..<w { let i = (y * w + x) * 4, inside = (y / 32 == 1) && x / 32 == 1 + step / 4; (rgba[i], rgba[i + 1], rgba[i + 2]) = inside ? (230, 120, 20) : (90, 90, 90) } }
    _ = b._simFill(rgba: rgba, rowBytes: w * 4)
  }
  static func color(_ b: CVPixelBuffer, _ x: Int, _ y: Int) -> [Int] { let c = b._simRGBA()!, i = (y * CVPixelBufferGetWidth(b) + x) * 4; return c[i..<i + 3].map { Int($0) } }
  static func near(_ a: [Int], _ b: [Int], _ what: String) { if zip(a, b).contains(where: { abs($0 - $1) > 12 }) { failed += 1; print("FAIL \(what): \(a), expected about \(b)") } }

  static func main() {
    var coder: VTCompressionSession?
    same(VTCompressionSessionCreate(allocator: nil, width: 320, height: 128, codecType: kCMVideoCodecType_HEVC, encoderSpecification: nil, imageBufferAttributes: nil, compressedDataAllocator: nil, outputCallback: nil, refcon: nil, compressionSessionOut: &coder), kVTCouldNotFindVideoEncoderErr, "no HEVC")
    same(VTCopySupportedPropertyDictionaryForEncoder(width: 1920, height: 1080, codecType: kCMVideoCodecType_HEVC), kVTCouldNotFindVideoEncoderErr, "nothing about HEVC")
    same(VTCompressionSessionCreate(allocator: nil, width: 320, height: 128, codecType: kCMVideoCodecType_H264, encoderSpecification: nil, imageBufferAttributes: nil, compressedDataAllocator: nil, outputCallback: nil, refcon: nil, compressionSessionOut: &coder), 0, "H.264")
    guard let coder else { print("no encoder"); exit(1) }
    VTSessionSetProperties(coder, propertyDictionary: [kVTCompressionPropertyKey_AverageBitRate: 1_000_000, kVTCompressionPropertyKey_ExpectedFrameRate: 30, kVTCompressionPropertyKey_MaxKeyFrameInterval: 10, kVTCompressionPropertyKey_ProfileLevel: kVTProfileLevel_H264_Main_AutoLevel] as NSDictionary)
    same(VTCompressionSessionPrepareToEncodeFrames(coder), 0, "prepared")
    guard let pool = VTCompressionSessionGetPixelBufferPool(coder) else { print("no pool"); exit(1) }
    var samples: [CMSampleBuffer] = []
    for i in 0..<16 {
      var b: CVPixelBuffer?
      if i < 8 { CVPixelBufferPoolCreatePixelBuffer(nil, pool, &b); same(CVPixelBufferGetPixelFormatType(b!), kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, "the pool's format") } else { CVPixelBufferCreate(nil, 320, 128, kCVPixelFormatType_32BGRA, nil, &b) }
      paint(b!, i)
      let r = VTCompressionSessionEncodeFrame(coder, imageBuffer: b!, presentationTimeStamp: CMTime(value: Int64(i), timescale: 30), duration: CMTime(value: 1, timescale: 30), frameProperties: i == 5 ? [kVTEncodeFrameOptionKey_ForceKeyFrame: true] as NSDictionary : nil, infoFlagsOut: nil) { r, _, s in
        same(r, 0, "picture \(i)"); if let s { samples.append(s) }
      }
      same(r, 0, "encoding \(i)")
    }
    VTCompressionSessionCompleteFrames(coder, untilPresentationTimeStamp: .invalid)
    same(samples.count, 16, "samples")
    same(samples.indices.filter { samples[$0].sampleAttachments[0][.notSync] == nil }, [0, 5, 15], "pictures that stand on their own")
    let format = samples[0].formatDescription!; same(format.parameterSets.count, 2, "parameter sets"); same(Int(format.parameterSets[0][1]), 77, "Main profile")

    // With the settings in a box, as from a file, and as parameter sets, as from a network
    var bare: CMFormatDescription?
    format.parameterSets.withPointers { p, n in _ = CMVideoFormatDescriptionCreateFromH264ParameterSets(allocator: nil, parameterSetCount: 2, parameterSetPointers: p, parameterSetSizes: n, nalUnitHeaderLength: 4, formatDescriptionOut: &bare) }
    same(bare?.dimensions.width, 320, "width in the settings")
    for (name, f) in [("box", format), ("sets", bare!)] {
      for pixels in [kCVPixelFormatType_32BGRA, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange] {
        var decoder: VTDecompressionSession?
        same(VTDecompressionSessionCreate(allocator: nil, formatDescription: f, decoderSpecification: nil, imageBufferAttributes: [kCVPixelBufferPixelFormatTypeKey: pixels] as NSDictionary, outputCallback: nil, decompressionSessionOut: &decoder), 0, "a decoder, \(name)")
        var times: [Int64] = []
        for s in samples {
          VTDecompressionSessionDecodeFrame(decoder!, sampleBuffer: s, flags: [], infoFlagsOut: nil) { r, _, b, at, _ in
            same(r, 0, "decoding"); guard let b else { failed += 1; return }
            let i = Int(at.value); times.append(at.value); same(CVPixelBufferGetPixelFormatType(b), pixels, "format")
            near(color(b, 48 + i / 4 * 32, 48), [230, 120, 20], "the square in picture \(i), \(name), \(pixels == kCVPixelFormatType_32BGRA ? "BGRA" : "420f")"); near(color(b, 8, 8), [90, 90, 90], "the ground in picture \(i), \(name)")
          }
        }
        VTDecompressionSessionFinishDelayedFrames(decoder!); same(times, Array(0..<16), "pictures in order, \(name)")
        VTDecompressionSessionInvalidate(decoder!)
      }
    }
    var decoder: VTDecompressionSession?; VTDecompressionSessionCreate(formatDescription: format, decompressionSessionOut: &decoder)
    same(VTDecompressionSessionCanAcceptFormatDescription(decoder!, formatDescription: format), true, "its own format")
    VTCompressionSessionInvalidate(coder); print(failed == 0 ? "ok" : "\(failed) failed"); exit(failed == 0 ? 0 : 1)
  }
}
extension [Data] {
  func withPointers(_ body: (UnsafePointer<UnsafePointer<UInt8>>, UnsafePointer<Int>) -> Void) {
    let all = map { d in let p = UnsafeMutablePointer<UInt8>.allocate(capacity: d.count); d.copyBytes(to: p, count: d.count); return UnsafePointer(p) }
    all.withUnsafeBufferPointer { p in map(\.count).withUnsafeBufferPointer { body(p.baseAddress!, $0.baseAddress!) } }; all.forEach { $0.deallocate() }
  }
}
