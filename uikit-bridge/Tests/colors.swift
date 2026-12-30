import AVFoundation
import UIKit

// The colors of a video on their way through AVFoundation. The numbers are those of Apple's iOS 18.0 and 27.2 simulators.
@main final class App: UIResponder, UIApplicationDelegate {
  var window: UIWindow?
  func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    window = UIWindow(frame: UIScreen.main.bounds); window!.rootViewController = UIViewController(); window!.makeKeyAndVisible()
    Task { @MainActor in
      let folder = FileManager.default.temporaryDirectory.appendingPathComponent("colors-" + UUID().uuidString)
      do { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); try await Test.run(folder) } catch { fatalError("\(error)") }
      try? FileManager.default.removeItem(at: folder); print("colors: all passed"); exit(0)
    }
    return true
  }
}
@MainActor enum Test {
  static let given: [[Int]] = [[255, 59, 48], [52, 199, 89], [0, 122, 255], [128, 128, 128]]
  static func close(_ a: [[Int]], _ b: [[Int]], _ what: String, by: Int = 3) { precondition(zip(a.joined(), b.joined()).allSatisfy { abs($0 - $1) <= by } && a.count == b.count, "\(what): \(a), not \(b)") }

  static func pixels(_ b: CVPixelBuffer) -> [[Int]] {
    CVPixelBufferLockBaseAddress(b, .readOnly); defer { CVPixelBufferUnlockBaseAddress(b, .readOnly) }
    let w = CVPixelBufferGetWidth(b), y = CVPixelBufferGetHeight(b) / 2
    return (0..<4).map { i in
      let x = w * (2 * i + 1) / 8
      if CVPixelBufferIsPlanar(b) {
        let l = CVPixelBufferGetBaseAddressOfPlane(b, 0)!.assumingMemoryBound(to: UInt8.self), c = CVPixelBufferGetBaseAddressOfPlane(b, 1)!.assumingMemoryBound(to: UInt8.self), at = y / 2 * CVPixelBufferGetBytesPerRowOfPlane(b, 1) + x / 2 * 2
        return [Int(l[y * CVPixelBufferGetBytesPerRowOfPlane(b, 0) + x]), Int(c[at]), Int(c[at + 1])]
      }
      let p = CVPixelBufferGetBaseAddress(b)!.assumingMemoryBound(to: UInt8.self) + y * CVPixelBufferGetBytesPerRow(b) + x * 4
      return [Int(p[2]), Int(p[1]), Int(p[0])]
    }
  }
  static func matrix(_ b: CVPixelBuffer) -> String? { CVBufferCopyAttachment(b, kCVImageBufferYCbCrMatrixKey, nil) as? String }
  static func write(_ to: URL, _ w: Int, _ h: Int, _ tags: [String: String]?, buffer: CFString? = nil) async throws -> AVURLAsset {
    let writer = try AVAssetWriter(outputURL: to, fileType: .mov); var s: [String: Any] = [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: w, AVVideoHeightKey: h]
    if let tags { s[AVVideoColorPropertiesKey] = tags }
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: s), adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: w, kCVPixelBufferHeightKey as String: h])
    writer.add(input); writer.startWriting(); writer.startSession(atSourceTime: .zero)
    for n in 0..<4 {
      while !input.isReadyForMoreMediaData { try await Task.sleep(for: .milliseconds(2)) }
      var made: CVPixelBuffer?; CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &made); let b = made!
      CVPixelBufferLockBaseAddress(b, []); let row = CVPixelBufferGetBytesPerRow(b), p = CVPixelBufferGetBaseAddress(b)!.assumingMemoryBound(to: UInt8.self)
      for x in 0..<w { let c = given[x * 4 / w]; for k in 0..<3 { p[x * 4 + k] = UInt8(c[2 - k]) }; p[x * 4 + 3] = 255 }
      for y in 1..<h { memcpy(p + y * row, p, w * 4) }
      CVPixelBufferUnlockBaseAddress(b, []); if let buffer { CVBufferSetAttachment(b, kCVImageBufferYCbCrMatrixKey, buffer, .shouldPropagate) }
      precondition(adaptor.append(b, withPresentationTime: CMTime(value: Int64(n), timescale: 30)))
    }
    input.markAsFinished(); await writer.finishWriting(); if let e = writer.error { throw e }
    return AVURLAsset(url: to)
  }
  static func read(_ a: AVAsset, _ kind: OSType) async throws -> CVPixelBuffer {
    let r = try AVAssetReader(asset: a), out = AVAssetReaderTrackOutput(track: try await a.loadTracks(withMediaType: .video)[0], outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kind])
    r.add(out); r.startReading(); return out.copyNextSampleBuffer()!.imageBuffer!
  }
  static func image(_ a: AVAsset) async throws -> [[Int]] {
    let i = try await AVAssetImageGenerator(asset: a).image(at: .zero).image; var p = [UInt8](repeating: 0, count: i.width * i.height * 4)
    CGContext(data: &p, width: i.width, height: i.height, bitsPerComponent: 8, bytesPerRow: i.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height))
    return (0..<4).map { let q = (i.height / 2 * i.width + i.width * (2 * $0 + 1) / 8) * 4; return [Int(p[q]), Int(p[q + 1]), Int(p[q + 2])] }
  }
  static func noted(_ a: AVAsset) async throws -> String? { CMFormatDescriptionGetExtension(try await a.loadTracks(withMediaType: .video)[0].load(.formatDescriptions)[0], extensionKey: kCMFormatDescriptionExtension_YCbCrMatrix) as? String }

  static func run(_ folder: URL) async throws {
    let bgra = kCVPixelFormatType_32BGRA, yuv = kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
    let stored = [[102, 103, 215], [153, 94, 68], [107, 199, 69], [126, 128, 128]], old = [[239, 39, 50], [64, 222, 91], [12, 126, 249], [128, 128, 128]]
    let bright = [[255, 67, 54], [59, 206, 99], [0, 133, 255], [139, 139, 139]], oldBright = [[235, 57, 56], [90, 223, 101], [44, 139, 250], [139, 139, 139]]
    let hd = [AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2, AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2, AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2]

    // Nothing noted: stored as BT.709. One of 640 x 480 is taken for BT.601 when it is read, others aren't.
    let small = try await write(folder.appendingPathComponent("small.mov"), 640, 480, nil), large = try await write(folder.appendingPathComponent("large.mov"), 1280, 720, nil)
    for (a, seen, shown, m) in [(small, old, oldBright, "ITU_R_601_4"), (large, given, bright, "ITU_R_709_2")] {
      let none = try await noted(a), x = try await read(a, yuv), y = try await read(a, bgra), i = try await image(a)
      precondition(none == nil && matrix(x) == m && matrix(y) == m, "\(m): \(none ?? "-") \(matrix(x) ?? "-") \(matrix(y) ?? "-")")
      close(pixels(x), stored, "stored, \(m)"); close(pixels(y), seen, "bgra, \(m)"); close(i, shown, "a picture, \(m)")
    }
    // What the settings or the frames say is in the file.
    let told = try await write(folder.appendingPathComponent("told.mov"), 640, 480, hd), n = try await noted(told); precondition(n == "ITU_R_709_2")
    close(pixels(try await read(told, bgra)), given, "told")
    let framed = try await write(folder.appendingPathComponent("framed.mov"), 1280, 720, nil, buffer: kCVImageBufferYCbCrMatrix_ITU_R_601_4), f = try await noted(framed); precondition(f == "ITU_R_601_4")
    close(pixels(try await read(framed, bgra)), given, "from frames that say BT.601")

    // An export through a composition is BT.709 and keeps how the colors look.
    let e = AVAssetExportSession(asset: small, presetName: AVAssetExportPresetHighestQuality)!, to = folder.appendingPathComponent("out.mov")
    e.videoComposition = try await AVMutableVideoComposition.videoComposition(withPropertiesOf: small); e.outputURL = to; e.outputFileType = .mov; await e.export(); precondition(e.status == .completed)
    let out = AVURLAsset(url: to), o = try await noted(out); precondition(o == "ITU_R_709_2"); close(pixels(try await read(out, yuv)), [[91, 110, 208], [170, 86, 72], [116, 191, 84], [126, 128, 128]], "exported", by: 4)
  }
}
