import AVFoundation
import UIKit

// AVAssetWriter makes a movie with sound, and AVAssetReader takes it apart again.
@main struct Test {
  static func buffer(_ pool: CVPixelBufferPool, _ shade: UInt8) -> CVPixelBuffer {
    var b: CVPixelBuffer?; precondition(CVPixelBufferPoolCreatePixelBuffer(nil, pool, &b) == kCVReturnSuccess)
    CVPixelBufferLockBaseAddress(b!, []); defer { CVPixelBufferUnlockBaseAddress(b!, []) }
    let p = CVPixelBufferGetBaseAddress(b!)!.assumingMemoryBound(to: UInt8.self), row = CVPixelBufferGetBytesPerRow(b!)
    // The left half in a shade of green, the right half red
    for y in 0..<CVPixelBufferGetHeight(b!) { for x in 0..<CVPixelBufferGetWidth(b!) { let q = p + y * row + x * 4, left = x < 64; q[0] = 0; q[1] = left ? shade : 0; q[2] = left ? 0 : 255; q[3] = 255 } }
    return b!
  }
  static func tone(_ at: Int, _ count: Int) -> CMSampleBuffer {
    var d = AudioStreamBasicDescription(mSampleRate: 44100, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked, mBytesPerPacket: 4, mFramesPerPacket: 1, mBytesPerFrame: 4, mChannelsPerFrame: 1, mBitsPerChannel: 32, mReserved: 0)
    d.mReserved = 0
    let wave = (at..<at + count).map { Float(sin(Double($0) * 440 * 2 * .pi / 44100) * 0.5) }; var block: CMBlockBuffer?
    precondition(CMBlockBufferCreateWithMemoryBlock(allocator: nil, memoryBlock: nil, blockLength: count * 4, blockAllocator: nil, customBlockSource: nil, offsetToData: 0, dataLength: count * 4, flags: kCMBlockBufferAssureMemoryNowFlag, blockBufferOut: &block) == 0)
    precondition(wave.withUnsafeBytes { CMBlockBufferReplaceDataBytes(with: $0.baseAddress!, blockBuffer: block!, offsetIntoDestination: 0, dataLength: count * 4) } == 0)
    return try! CMSampleBuffer(dataBuffer: block, formatDescription: CMFormatDescription(audioStreamBasicDescription: d), numSamples: count,
      sampleTimings: [CMSampleTimingInfo(duration: CMTime(value: 1, timescale: 44100), presentationTimeStamp: CMTime(value: 441000 + Int64(at), timescale: 44100), decodeTimeStamp: .invalid)], sampleSizes: [4])
  }
  static func main() async throws {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("made-\(UUID().uuidString).mov"); defer { try? FileManager.default.removeItem(at: url) }
    let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
    let video = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 128, AVVideoHeightKey: 96, AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 2_000_000]])
    let sound = AVAssetWriterInput(mediaType: .audio, outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 1])
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: video, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
    video.transform = CGAffineTransform(rotationAngle: .pi / 2)
    precondition(adaptor.pixelBufferPool == nil && writer.canAdd(video)); writer.add(video); writer.add(sound); precondition(!writer.canAdd(video))
    precondition(writer.startWriting() && writer.status == .writing); writer.startSession(atSourceTime: CMTime(value: 10, timescale: 1))
    // Frames don't come evenly: the last one is late.
    let times = (0..<20).map { Double($0) / 20 } + [1.25]
    for (i, t) in times.enumerated() { while !video.isReadyForMoreMediaData { try await Task.sleep(nanoseconds: 1_000_000) }; precondition(adaptor.append(buffer(adaptor.pixelBufferPool!, UInt8(i * 12)), withPresentationTime: CMTime(seconds: 10 + t, preferredTimescale: 600))) }
    video.markAsFinished()
    let done = DispatchSemaphore(value: 0); nonisolated(unsafe) var at = 0
    sound.requestMediaDataWhenReady(on: DispatchQueue(label: "sound")) { while sound.isReadyForMoreMediaData { if at >= 44100 { sound.markAsFinished(); done.signal(); return }; precondition(sound.append(tone(at, 4410))); at += 4410 } }
    await withCheckedContinuation { c in DispatchQueue.global().async { done.wait(); c.resume() } }
    await writer.finishWriting(); precondition(writer.status == .completed, "\(writer.status) \(String(describing: writer.error))")

    let asset = AVURLAsset(url: url), tracks = try await asset.load(.tracks); precondition(tracks.map(\.mediaType) == [.video, .audio])
    let turn = tracks[0].preferredTransform; precondition(tracks[0].naturalSize == CGSize(width: 128, height: 96) && abs(turn.b - 1) < 1e-6 && abs(turn.a) < 1e-6, "\(turn)")
    let reader = try AVAssetReader(asset: asset), frames = AVAssetReaderTrackOutput(track: tracks[0], outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]), samples = AVAssetReaderTrackOutput(track: tracks[1], outputSettings: [AVFormatIDKey: kAudioFormatLinearPCM])
    reader.add(frames); reader.add(samples); precondition(reader.startReading())
    var found: [Double] = [], shades: [Int] = []
    while let s = frames.copyNextSampleBuffer() {
      found.append(s.presentationTimeStamp.seconds); let b = s.imageBuffer!; CVPixelBufferLockBaseAddress(b, .readOnly); defer { CVPixelBufferUnlockBaseAddress(b, .readOnly) }
      let p = CVPixelBufferGetBaseAddress(b)!.assumingMemoryBound(to: UInt8.self) + 48 * CVPixelBufferGetBytesPerRow(b); shades.append(Int(p[30 * 4 + 1])); precondition(p[100 * 4 + 2] > 240 && p[100 * 4 + 1] < 15, "red")
    }
    precondition(found.count == times.count && zip(found, times).allSatisfy { abs($0 - $1) < 0.002 }, "\(found)")
    precondition(shades.enumerated().allSatisfy { abs($1 - $0 * 12) < 10 }, "\(shades)")
    precondition(reader.status == .reading)
    var count = 0, loud = 0.0
    while let s = samples.copyNextSampleBuffer() { let b = s.dataBuffer!; var v = [Int16](repeating: 0, count: b.dataLength / 2); _ = CMBlockBufferCopyDataBytes(b, atOffset: 0, dataLength: b.dataLength, destination: &v); count += s.numSamples; loud = max(loud, Double(v.map { abs(Int($0)) }.max()!) / 32768) }
    precondition(abs(count - 44100) < 3000 && abs(loud - 0.5) < 0.1, "\(count) \(loud)"); precondition(reader.status == .completed)
    // A part, in the default format
    let part = try AVAssetReader(asset: asset), some = AVAssetReaderTrackOutput(track: tracks[0], outputSettings: nil); part.timeRange = CMTimeRange(start: CMTime(seconds: 0.5, preferredTimescale: 600), duration: CMTime(seconds: 0.25, preferredTimescale: 600)); part.add(some); precondition(part.startReading())
    let first = some.copyNextSampleBuffer()!; var n = 1; while some.copyNextSampleBuffer() != nil { n += 1 }
    precondition(n == 5 && abs(first.presentationTimeStamp.seconds - 0.5) < 0.002 && CVPixelBufferGetPixelFormatType(first.imageBuffer!) == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, "\(n) \(first.presentationTimeStamp.seconds)")
    // Errors
    let again = try AVAssetWriter(outputURL: url, fileType: .mov); precondition(!again.startWriting() && again.status == .failed && (again.error as? AVError)?.code == .fileAlreadyExists)
    let stopped = FileManager.default.temporaryDirectory.appendingPathComponent("stopped.mp4"), third = try AVAssetWriter(url: stopped, fileType: .mp4), input = AVAssetWriterInput(mediaType: .video, outputSettings: nil); third.add(input); _ = third.startWriting(); third.startSession(atSourceTime: .zero); third.cancelWriting()
    precondition(third.status == .cancelled && !FileManager.default.fileExists(atPath: stopped.path))
    print("movies: all passed")
  }
}
