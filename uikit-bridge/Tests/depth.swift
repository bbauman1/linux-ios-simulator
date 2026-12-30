import AVFoundation
import UIKit

// Depth maps, and capture classes that say there is no such device
@main struct Main {
  static func main() throws {
    func check(_ ok: Bool, _ what: String) { if ok { good += 1 } else { print("FAILED: \(what)") }; all += 1 }
    var good = 0, all = 0
    let bytes = [1, 2, 4, 0.5, 8, 16].map(Float.init).withUnsafeBytes { Data($0) }
    let about: [String: Any] = ["Width": 3, "Height": 2, "BytesPerRow": 12, "PixelFormat": Int(kCVPixelFormatType_DepthFloat32)]
    let depth = try AVDepthData(fromDictionaryRepresentation: [kCGImageAuxiliaryDataInfoData as String: bytes, kCGImageAuxiliaryDataInfoDataDescription as String: about])
    func values(_ d: AVDepthData) -> [Float] {
      let m = d.converting(toDepthDataType: d.depthDataType == kCVPixelFormatType_DisparityFloat16 || d.depthDataType == kCVPixelFormatType_DisparityFloat32 ? kCVPixelFormatType_DisparityFloat32 : kCVPixelFormatType_DepthFloat32).depthDataMap
      return (0..<CVPixelBufferGetHeight(m)).flatMap { y in (0..<CVPixelBufferGetWidth(m)).map { CVPixelBufferGetBaseAddress(m)!.load(fromByteOffset: y * CVPixelBufferGetBytesPerRow(m) + $0 * 4, as: Float.self) } }
    }
    check(values(depth) == [1, 2, 4, 0.5, 8, 16], "a depth map")
    check(values(depth.converting(toDepthDataType: kCVPixelFormatType_DisparityFloat16)) == [1, 0.5, 0.25, 2, 0.125, 0.0625], "disparity is the reciprocal")
    check(values(depth.applyingExifOrientation(.right)) == [0.5, 1, 8, 2, 16, 4] && values(depth.applyingExifOrientation(.left)) == [4, 16, 2, 8, 1, 0.5] && values(depth.applyingExifOrientation(.down)) == [16, 8, 0.5, 4, 2, 1], "turned upright")
    check(values(depth.applyingExifOrientation(.leftMirrored)) == [1, 0.5, 2, 8, 4, 16] && values(depth.applyingExifOrientation(.rightMirrored)) == [16, 4, 8, 2, 0.5, 1], "mirrored")
    var kind: NSString?; let back = depth.dictionaryRepresentation(forAuxiliaryDataType: &kind)!
    check(kind == kCGImageAuxiliaryDataTypeDepth as NSString, "its kind"); check(values(try AVDepthData(fromDictionaryRepresentation: back)) == values(depth), "there and back")
    check((try? AVDepthData(fromDictionaryRepresentation: [:])) == nil, "nothing isn't a depth map")
    let sound = AVCaptureAudioDataOutput(), far = AVCaptureDepthDataOutput(), session = AVCaptureMultiCamSession(), together = AVCaptureDataOutputSynchronizer(dataOutputs: [sound, far])
    session.addOutput(sound); check(session.outputs.count == 1 && together.dataOutputs.count == 2 && !AVCaptureMultiCamSession.isMultiCamSupported, "outputs without devices")
    print("depth: \(good) of \(all) passed")
  }
}
