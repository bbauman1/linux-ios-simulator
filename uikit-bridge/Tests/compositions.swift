import AVFoundation
import CoreImage
import UIKit

// Video compositions for thumbnails, exports, readers and players, volumes over time, and a player's frames as pixel buffers

/// An app's own compositor: it swaps red and blue, and mixes nothing else.
final class Swapping: NSObject, AVVideoCompositing {
  nonisolated(unsafe) static var made = 0, contexts = 0, sizes: Set<Int> = []
  override init() { super.init(); Self.made += 1 }
  var sourcePixelBufferAttributes: [String: Any]? { [kCVPixelBufferPixelFormatTypeKey as String: [kCVPixelFormatType_32BGRA]] }
  var requiredPixelBufferAttributesForRenderContext: [String: Any] { [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA] }
  func renderContextChanged(_ c: AVVideoCompositionRenderContext) { Self.contexts += 1 }
  func startRequest(_ r: AVAsynchronousVideoCompositionRequest) {
    guard let from = r.sourceFrame(byTrackID: r.sourceTrackIDs[0].int32Value), let to = r.renderContext.newPixelBuffer(), let own = r.videoCompositionInstruction as? Own else { r.finish(with: AVError(.unknown)); return }
    precondition(own.note == "mine"); Self.sizes.insert(CVPixelBufferGetWidth(from))
    let r = r
    DispatchQueue.global().async {  // apps finish on queues of their own
      CVPixelBufferLockBaseAddress(from, .readOnly); CVPixelBufferLockBaseAddress(to, [])
      let a = CVPixelBufferGetBaseAddress(from)!.assumingMemoryBound(to: UInt8.self), b = CVPixelBufferGetBaseAddress(to)!.assumingMemoryBound(to: UInt8.self)
      for y in 0..<CVPixelBufferGetHeight(to) { for x in 0..<CVPixelBufferGetWidth(to) {
        let p = a + y * CVPixelBufferGetBytesPerRow(from) + x * 4, q = b + y * CVPixelBufferGetBytesPerRow(to) + x * 4; q[0] = p[2]; q[1] = p[1]; q[2] = p[0]; q[3] = 255 } }
      CVPixelBufferUnlockBaseAddress(from, .readOnly); CVPixelBufferUnlockBaseAddress(to, [])
      r.finish(withComposedVideoFrame: to)
    }
  }
}
final class Own: NSObject, AVVideoCompositionInstructionProtocol {
  let timeRange: CMTimeRange, note = "mine", enablePostProcessing = false, containsTweening = true, passthroughTrackID = kCMPersistentTrackID_Invalid
  let requiredSourceTrackIDs: [NSValue]?
  init(_ r: CMTimeRange, _ id: CMPersistentTrackID) { timeRange = r; requiredSourceTrackIDs = [NSNumber(value: id)] }
}
final class Listener: NSObject, AVPlayerItemOutputPullDelegate {
  nonisolated(unsafe) var ready = 0, flushed = 0
  func outputMediaDataWillChange(_ sender: AVPlayerItemOutput) { ready += 1 }
  func outputSequenceWasFlushed(_ output: AVPlayerItemOutput) { flushed += 1 }
}

@main final class App: UIResponder, UIApplicationDelegate {
  var window: UIWindow?
  func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    window = UIWindow(frame: UIScreen.main.bounds); window!.rootViewController = UIViewController(); window!.makeKeyAndVisible()
    Task { @MainActor in
      let folder = FileManager.default.temporaryDirectory.appendingPathComponent("compositions-" + UUID().uuidString)
      do { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); let (asset, own) = try await Test.files(folder); await Test.play(asset, own) } catch { fatalError("\(error)") }
      try? FileManager.default.removeItem(at: folder); exit(0)
    }
    return true
  }
}
@MainActor enum Test {
  typealias Color = (r: Int, g: Int, b: Int)
  static func near(_ a: Color, _ b: Color, _ by: Int = 12) -> Bool { abs(a.r - b.r) <= by && abs(a.g - b.g) <= by && abs(a.b - b.b) <= by }
  static func color(_ b: CVPixelBuffer, _ x: Int, _ y: Int) -> Color {
    CVPixelBufferLockBaseAddress(b, .readOnly); defer { CVPixelBufferUnlockBaseAddress(b, .readOnly) }
    let p = CVPixelBufferGetBaseAddress(b)!.assumingMemoryBound(to: UInt8.self) + y * CVPixelBufferGetBytesPerRow(b) + x * 4; return (Int(p[2]), Int(p[1]), Int(p[0]))
  }
  static func color(_ i: CGImage, _ x: Int, _ y: Int) -> Color {
    var bytes = [UInt8](repeating: 0, count: i.width * i.height * 4)
    bytes.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: i.width, height: i.height, bitsPerComponent: 8, bytesPerRow: i.width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height)) }
    let p = (y * i.width + x) * 4; return (Int(bytes[p]), Int(bytes[p + 1]), Int(bytes[p + 2]))
  }
  static func wait(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }
  static func time(_ s: Double) -> CMTime { CMTime(seconds: s, preferredTimescale: 600) }
  /// Two seconds, 20 frames a second, 128 x 96: the left half green, 6 brighter with every frame, the right half red. With a steady sound.
  static func movie(_ url: URL, turned: Bool) async throws {
    let writer = try AVAssetWriter(outputURL: url, fileType: .mov), video = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 128, AVVideoHeightKey: 96])
    let sound = AVAssetWriterInput(mediaType: .audio, outputSettings: nil), adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: video, sourcePixelBufferAttributes: nil)
    if turned { video.transform = CGAffineTransform(rotationAngle: .pi / 2) }
    writer.add(video); writer.add(sound); precondition(writer.startWriting()); writer.startSession(atSourceTime: .zero)
    for n in 0..<40 {
      var b: CVPixelBuffer?; CVPixelBufferCreate(nil, 128, 96, kCVPixelFormatType_32BGRA, nil, &b); CVPixelBufferLockBaseAddress(b!, [])
      let p = CVPixelBufferGetBaseAddress(b!)!.assumingMemoryBound(to: UInt8.self), row = CVPixelBufferGetBytesPerRow(b!)
      for y in 0..<96 { for x in 0..<128 { let q = p + y * row + x * 4, left = x < 64; q[0] = 0; q[1] = left ? UInt8(n * 6) : 0; q[2] = left ? 0 : 255; q[3] = 255 } }
      CVPixelBufferUnlockBaseAddress(b!, []); precondition(adaptor.append(b!, withPresentationTime: CMTime(value: Int64(n), timescale: 20)))
    }
    let d = AudioStreamBasicDescription(mSampleRate: 44100, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked, mBytesPerPacket: 4, mFramesPerPacket: 1, mBytesPerFrame: 4, mChannelsPerFrame: 1, mBitsPerChannel: 32, mReserved: 0)
    for k in 0..<20 {
      let wave = (0..<4410).map { Float(sin(Double(k * 4410 + $0) * 441 * 2 * .pi / 44100) * 0.5) }; var block: CMBlockBuffer?
      _ = CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: 17640, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: 17640, flags: kCMBlockBufferAssureMemoryNowFlag, blockBufferOut: &block)
      _ = wave.withUnsafeBytes { CMBlockBufferReplaceDataBytes(with: $0.baseAddress!, blockBuffer: block!, offsetIntoDestination: 0, dataLength: 17640) }
      let sample = try CMSampleBuffer(dataBuffer: block, formatDescription: CMFormatDescription(audioStreamBasicDescription: d), numSamples: 4410, sampleTimings: [CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 44100), presentationTimeStamp: CMTime(value: Int64(k * 4410), timescale: 44100), decodeTimeStamp: .invalid)], sampleSizes: [4]); precondition(sound.append(sample))
    }
    video.markAsFinished(); sound.markAsFinished(); await writer.finishWriting(); precondition(writer.status == .completed, "\(String(describing: writer.error))")
  }
  /// The loudest value in every tenth of a second
  static func loudness(_ asset: AVAsset, _ mix: AVAudioMix?) async throws -> [Float] {
    let reader = try AVAssetReader(asset: asset), out = AVAssetReaderAudioMixOutput(audioTracks: try await asset.loadTracks(withMediaType: .audio), audioSettings: [AVFormatIDKey: kAudioFormatLinearPCM, AVLinearPCMIsFloatKey: true, AVLinearPCMBitDepthKey: 32, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 1])
    out.audioMix = mix; reader.add(out); precondition(reader.startReading()); var all: [Float] = []
    while let s = out.copyNextSampleBuffer() { let b = s.dataBuffer!; var v = [Float](repeating: 0, count: b.dataLength / 4); _ = v.withUnsafeMutableBytes { CMBlockBufferCopyDataBytes(b, atOffset: 0, dataLength: b.dataLength, destination: $0.baseAddress!) }; all += v }
    precondition(reader.status == .completed)
    return stride(from: 0, to: all.count - 4409, by: 4410).map { all[$0..<$0 + 4410].map(abs).max()! }
  }

  static func files(_ folder: URL) async throws -> (AVURLAsset, AVVideoComposition) {
    let file = folder.appendingPathComponent("plain.mov"), other = folder.appendingPathComponent("turned.mov"); try await movie(file, turned: false); try await movie(other, turned: true)
    let asset = AVURLAsset(url: file), track = try await asset.loadTracks(withMediaType: .video)[0], length = try await asset.load(.duration), whole = CMTimeRange(start: .zero, duration: length)

    // The properties of an asset, upright
    let upright = try await AVMutableVideoComposition.videoComposition(withPropertiesOf: AVURLAsset(url: other))
    precondition(upright.renderSize == CGSize(width: 96, height: 128) && abs(upright.frameDuration.seconds - 0.05) < 1e-4 && upright.instructions.count == 1, "\(upright.renderSize) \(upright.frameDuration)")
    let turned = AVAssetImageGenerator(asset: AVURLAsset(url: other)); turned.videoComposition = upright
    let up = try await turned.image(at: time(1)).image; precondition(up.width == 96 && up.height == 128 && near(color(up, 48, 20), (0, 120, 0)) && near(color(up, 48, 110), (255, 0, 0)), "\(color(up, 48, 20)) \(color(up, 48, 110))")

    // Layers with ramps: moved right by 32 on a blue ground, fading out during the second second, cropped to the upper half
    let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: track); layer.setTransform(CGAffineTransform(translationX: 32, y: 0), at: .zero); layer.setCropRectangle(CGRect(x: 0, y: 0, width: 128, height: 48), at: .zero)
    layer.setOpacityRamp(fromStartOpacity: 1, toEndOpacity: 0, timeRange: CMTimeRange(start: time(1), duration: time(1)))
    var s: Float = 0, e: Float = 0, r = CMTimeRange.zero; precondition(layer.getOpacityRamp(for: time(1.5), startOpacity: &s, endOpacity: &e, timeRange: &r) && s == 1 && e == 0 && r.start == time(1) && !layer.getOpacityRamp(for: time(0.5), startOpacity: nil, endOpacity: nil, timeRange: nil))
    let instruction = AVMutableVideoCompositionInstruction(); instruction.timeRange = whole; instruction.layerInstructions = [layer]; instruction.backgroundColor = CGColor(red: 0, green: 0, blue: 1, alpha: 1)
    let layers = AVMutableVideoComposition(); layers.renderSize = CGSize(width: 128, height: 96); layers.frameDuration = CMTime(value: 1, timescale: 20); layers.instructions = [instruction]
    precondition(instruction.containsTweening && layers.isValid(for: asset, timeRange: whole, validationDelegate: nil))
    let thumbs = AVAssetImageGenerator(asset: asset); thumbs.videoComposition = layers
    let a = try await thumbs.image(at: time(0.5)).image, b = try await thumbs.image(at: time(1.5)).image
    precondition(near(color(a, 10, 20), (0, 0, 255)) && near(color(a, 60, 20), (0, 60, 0)) && near(color(a, 110, 20), (255, 0, 0)) && near(color(a, 110, 70), (0, 0, 255)), "\(color(a, 10, 20)) \(color(a, 60, 20)) \(color(a, 110, 20)) \(color(a, 110, 70))")
    precondition(near(color(b, 110, 20), (128, 0, 128)), "\(color(b, 110, 20))")
    instruction.timeRange = CMTimeRange(start: .zero, duration: time(1)); let gap = layers.mutableCopy() as! AVMutableVideoComposition; gap.instructions = [instruction.copy() as! AVVideoCompositionInstruction]; precondition(!gap.isValid(for: asset, timeRange: whole, validationDelegate: nil)); instruction.timeRange = whole

    // The app's compositor and Core Image filters
    let own = AVMutableVideoComposition(); own.renderSize = CGSize(width: 128, height: 96); own.frameDuration = CMTime(value: 1, timescale: 20); own.customVideoCompositorClass = Swapping.self; own.instructions = [Own(whole, track.trackID)]
    let swapped = AVAssetImageGenerator(asset: asset); swapped.videoComposition = own
    let blue = try await swapped.image(at: time(1)).image; precondition(near(color(blue, 100, 40), (0, 0, 255)) && swapped.customVideoCompositor is Swapping && Swapping.made == 1 && Swapping.contexts == 1)
    let filter = try await AVVideoComposition.videoComposition(with: asset, applyingCIFiltersWithHandler: { r in let f = CIFilter(name: "CIColorInvert")!; f.setValue(r.sourceImage, forKey: kCIInputImageKey); r.finish(with: f.outputImage!, context: nil) })
    let inverted = AVAssetImageGenerator(asset: asset); inverted.videoComposition = filter
    let c = color(try await inverted.image(at: time(1)).image, 100, 40); precondition(near(c, (0, 255, 255), 32), "\(c)")  // Core Image turns light around, not numbers: what is almost red leaves a little red

    // Volumes: silent for half a second, then louder until 1.5
    let mix = AVMutableAudioMix(), volume = AVMutableAudioMixInputParameters(track: try await asset.loadTracks(withMediaType: .audio)[0]); volume.setVolume(0, at: .zero); volume.setVolumeRamp(fromStartVolume: 0, toEndVolume: 1, timeRange: CMTimeRange(start: time(0.5), duration: time(1))); mix.inputParameters = [volume]
    let loud = try await loudness(asset, mix); precondition(loud.count >= 19 && loud[2] < 0.01 && abs(loud[9] - 0.25) < 0.04 && abs(loud[17] - 0.5) < 0.04, "\(loud)")

    // An export has the composition's pictures and the mix's sound.
    let session = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetHighestQuality)!, to = folder.appendingPathComponent("made.mp4"); session.videoComposition = own; session.audioMix = mix
    try await session.export(to: to, as: .mp4)
    let made = AVURLAsset(url: to), plain = AVAssetImageGenerator(asset: made), d = color(try await plain.image(at: time(1)).image, 100, 40); let long = try await made.load(.duration).seconds; precondition(near(d, (0, 0, 255), 20) && abs(long - 2) < 0.1, "\(d) \(long)")
    let after = try await loudness(made, nil); precondition(after[2] < 0.02 && abs(after[9] - 0.25) < 0.06 && abs(after[17] - 0.5) < 0.06, "\(after)")

    // A reader gives the composed frames in the format asked for.
    let reader = try AVAssetReader(asset: asset), frames = AVAssetReaderVideoCompositionOutput(videoTracks: [track], videoSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange]); frames.videoComposition = own; reader.add(frames); precondition(reader.startReading())
    var times: [Double] = []; while let s = frames.copyNextSampleBuffer() { times.append(s.presentationTimeStamp.seconds); precondition(CVPixelBufferGetPixelFormatType(s.imageBuffer!) == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange) }
    precondition(times.count == 40 && abs(times[39] - 1.95) < 0.001 && reader.status == .completed, "\(times)")

    // Without a composition it gives the movie as it is, here in another size.
    let bare = try AVAssetReader(asset: asset), half = AVAssetReaderVideoCompositionOutput(videoTracks: [track], videoSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: 64, kCVPixelBufferHeightKey as String: 32])
    bare.add(half); precondition(bare.startReading()); let small = half.copyNextSampleBuffer()!.imageBuffer!; precondition(CVPixelBufferGetWidth(small) == 64 && CVPixelBufferGetHeight(small) == 32 && CVPixelBufferGetPixelFormatType(small) == kCVPixelFormatType_32BGRA); bare.cancelReading()

    return (asset, own)
  }
  static func play(_ asset: AVURLAsset, _ own: AVVideoComposition) async {
    let item = AVPlayerItem(asset: asset), player = AVPlayer(playerItem: item), output = AVPlayerItemVideoOutput(pixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]), listener = Listener()
    output.setDelegate(listener, queue: .main); item.add(output); precondition(item.outputs.count == 1); player.isMuted = true
    while item.status != .readyToPlay { await wait(0.005) }
    output.requestNotificationOfMediaDataChange(withAdvanceInterval: 0.03); for _ in 0..<200 where listener.ready == 0 { await wait(0.01) }
    precondition(listener.ready == 1 && output.hasNewPixelBuffer(forItemTime: .zero)); player.play()
    func follow(until end: Double) async -> [(shown: Double, green: Int, red: Color)] {
      var got: [(Double, Int, Color)] = []
      for _ in 0..<600 where item.currentTime().seconds < end {
        let t = output.itemTime(forHostTime: CACurrentMediaTime()); var shown = CMTime.zero
        if output.hasNewPixelBuffer(forItemTime: t), let b = output.copyPixelBuffer(forItemTime: t, itemTimeForDisplay: &shown) { precondition(!output.hasNewPixelBuffer(forItemTime: shown)); got.append((shown.seconds, color(b, 30, 40).g, color(b, 100, 40))) }
        await wait(0.008)
      }
      return got
    }
    let seen = await follow(until: 1)
    precondition(seen.count > 10 && seen.allSatisfy { abs(Double($0.green) - $0.shown * 120) < 14 && near($0.red, (255, 0, 0)) } && zip(seen, seen.dropFirst()).allSatisfy { $0.shown < $1.shown }, "\(seen)")
    player.pause(); await wait(0.03); let still = output.itemTime(forHostTime: CACurrentMediaTime()); precondition(abs(still.seconds - item.currentTime().seconds) < 1e-6)
    // After a jump, with the app's compositor
    await player.seek(to: time(0.5)); item.videoComposition = own; player.play()
    let more = await follow(until: 1.2); precondition(more.count > 6 && more[0].shown >= 0.49 && more.allSatisfy { near($0.red, (0, 0, 255)) } && listener.flushed >= 1 && item.customVideoCompositor is Swapping, "\(more) \(listener.flushed)")
    player.pause(); item.remove(output); precondition(item.outputs.isEmpty && output.copyPixelBuffer(forItemTime: time(1), itemTimeForDisplay: nil) == nil)
    print("compositions passed: \(seen.count) and \(more.count) frames while playing")
  }
}
