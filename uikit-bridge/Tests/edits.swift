import AVFoundation
import UIKit

// Movies put together from clips, as a video editor does it: cuts, gaps, speed, two tracks that fade into each other, and mixed sound
@main final class App: UIResponder, UIApplicationDelegate {
  var window: UIWindow?
  func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    window = UIWindow(frame: UIScreen.main.bounds); window!.rootViewController = UIViewController(); window!.makeKeyAndVisible()
    Task { @MainActor in
      let folder = FileManager.default.temporaryDirectory.appendingPathComponent("edits-" + UUID().uuidString)
      do { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); try await Test.run(folder) } catch { fatalError("\(error)") }
      try? FileManager.default.removeItem(at: folder); print("edits: all passed"); exit(0)
    }
    return true
  }
}
@MainActor enum Test {
  typealias Color = (r: Int, g: Int, b: Int)
  static func near(_ a: Color, _ b: Color, _ by: Int = 14) -> Bool { abs(a.r - b.r) <= by && abs(a.g - b.g) <= by && abs(a.b - b.b) <= by }
  static func time(_ s: Double) -> CMTime { CMTime(seconds: s, preferredTimescale: 600) }
  static func range(_ a: Double, _ b: Double) -> CMTimeRange { CMTimeRange(start: time(a), end: time(b)) }
  /// The color in the middle of the frame at a time
  static func color(_ a: AVAsset, _ s: Double, _ c: AVVideoComposition? = nil, x: Double = 0.5) async throws -> Color {
    let g = AVAssetImageGenerator(asset: a); g.videoComposition = c; g.appliesPreferredTrackTransform = true; let i = try await g.image(at: time(s)).image; var p = [UInt8](repeating: 0, count: i.width * i.height * 4)
    CGContext(data: &p, width: i.width, height: i.height, bitsPerComponent: 8, bytesPerRow: i.width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height))
    let q = (i.height / 2 * i.width + Int(Double(i.width) * x)) * 4; return (Int(p[q]), Int(p[q + 1]), Int(p[q + 2]))
  }
  static func clip(_ folder: URL, _ name: String, _ color: String, _ pitch: Int, _ size: String) throws -> AVURLAsset {
    let to = folder.appendingPathComponent(name + ".mp4"), p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    p.arguments = ["ffmpeg", "-v", "error", "-f", "lavfi", "-i", "color=\(color):size=\(size):rate=30:duration=2", "-f", "lavfi", "-i", "aevalsrc=0.25*sin(2*PI*\(pitch)*t):s=44100:d=2", "-vf", "scale=out_color_matrix=bt709", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-c:a", "aac", to.path]
    try p.run(); p.waitUntilExit(); return AVURLAsset(url: to)
  }
  static func loudness(_ asset: AVAsset, _ mix: AVAudioMix? = nil) async throws -> [Float] {
    let reader = try AVAssetReader(asset: asset), out = AVAssetReaderAudioMixOutput(audioTracks: try await asset.loadTracks(withMediaType: .audio), audioSettings: [AVFormatIDKey: kAudioFormatLinearPCM, AVLinearPCMIsFloatKey: true, AVLinearPCMBitDepthKey: 32, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 1])
    out.audioMix = mix; reader.add(out); precondition(reader.startReading()); var all: [Float] = []
    while let s = out.copyNextSampleBuffer() { let b = s.dataBuffer!; var v = [Float](repeating: 0, count: b.dataLength / 4); _ = v.withUnsafeMutableBytes { CMBlockBufferCopyDataBytes(b, atOffset: 0, dataLength: b.dataLength, destination: $0.baseAddress!) }; all += v }
    return stride(from: 0, to: all.count - 4409, by: 4410).map { all[$0..<$0 + 4410].map(abs).max()! }
  }

  static func run(_ folder: URL) async throws {
    let red = try clip(folder, "red", "red", 440, "160x90"), blue = try clip(folder, "blue", "blue", 660, "160x90"), whole = range(0, 2)
    let ranges = [NSValue(timeRange: range(0.5, 1)), NSValue(timeRange: CMTimeRange(start: .invalid, duration: .positiveInfinity))]
    precondition(ranges[0].timeRangeValue == range(0.5, 1) && !ranges[1].timeRangeValue.start.isValid && ranges[1].timeRangeValue.duration == .positiveInfinity)

    // One after the other, then cut, with a gap, and at another speed
    let movie = AVMutableComposition(), track = movie.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!, reds = try await red.loadTracks(withMediaType: .video)[0], blues = try await blue.loadTracks(withMediaType: .video)[0]
    precondition(track.trackID == 1 && movie.duration == .zero && track.segments.isEmpty)
    try track.insertTimeRange(range(0, 1), of: reds, at: .zero); try track.insertTimeRange(range(0, 1), of: blues, at: .invalid)
    let mine: [AVMutableCompositionTrack] = movie.tracks, loaded = try await movie.load(.tracks); precondition(mine[0] === track && loaded.count == 1 && track.segments.count == 2 && movie.duration == time(2) && movie.naturalSize == CGSize(width: 160, height: 90))
    var a = try await color(movie, 0.5), b = try await color(movie, 1.5); precondition(near(a, (255, 0, 0)) && near(b, (0, 0, 255)), "\(a) \(b)")
    let before = movie.copy() as! AVComposition
    track.removeTimeRange(range(0.5, 1)); track.insertEmptyTimeRange(range(0.25, 0.75))
    precondition(track.segments.map(\.isEmpty) == [false, true, false, false] && movie.duration == time(2) && track.segment(forTrackTime: time(0.9))!.timeMapping.source == range(0.25, 0.5), "\(track.segments.map(\.timeMapping))")
    a = try await color(movie, 0.5); b = try await color(movie, 1.1); precondition(near(a, (0, 0, 0)) && near(b, (0, 0, 255)), "\(a) \(b)")
    b = try await color(before, 0.9); precondition(near(b, (255, 0, 0)) && before.tracks[0].segments.count == 2, "a copy stays as it was: \(b)")
    track.scaleTimeRange(range(0, 0.25), toDuration: time(1)); precondition(movie.duration == time(2.75) && track.segments[1].timeMapping.target == range(1, 1.5)); a = try await color(movie, 0.9); precondition(near(a, (255, 0, 0)), "\(a)")
    do { try track.insertTimeRange(whole, of: red.tracks(withMediaType: .audio)[0], at: .zero); preconditionFailure("sound on a video track") } catch {}

    // Whole assets, with sound; the second goes into the middle of the first.
    let mixed = AVMutableComposition(); try await mixed.insertTimeRange(whole, of: red, at: .zero); try await mixed.insertTimeRange(range(0, 1), of: blue, at: time(1))
    precondition(mixed.tracks.map(\.mediaType) == [.video, .audio] && mixed.duration == time(3) && mixed.tracks.allSatisfy { $0.segments.count == 3 }, "\(mixed.duration.seconds)")
    a = try await color(mixed, 1.5); b = try await color(mixed, 2.5); precondition(near(a, (0, 0, 255)) && near(b, (255, 0, 0)), "\(a) \(b)")
    mixed.insertEmptyTimeRange(range(0, 1)); var loud = try await loudness(mixed); precondition(loud.count >= 39 && loud[4] < 0.01 && abs(loud[15] - 0.25) < 0.03, "\(loud)")

    // Two tracks that fade into each other from 1 to 2, one of them turned and smaller, and three sounds
    let turned = try clip(folder, "green", "lime", 880, "90x160"), scene = AVMutableComposition()
    let first = scene.addMutableTrack(withMediaType: .video, preferredTrackID: 10)!, second = scene.addMutableTrack(withMediaType: .video, preferredTrackID: 20)!
    try first.insertTimeRange(whole, of: reds, at: .zero); try second.insertTimeRange(whole, of: try await turned.loadTracks(withMediaType: .video)[0], at: time(1))
    let one = AVMutableVideoCompositionLayerInstruction(assetTrack: first), two = AVMutableVideoCompositionLayerInstruction(assetTrack: second); one.setOpacityRamp(fromStartOpacity: 1, toEndOpacity: 0, timeRange: range(1, 2))
    two.setTransform(CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: 160, ty: 0), at: .zero)
    let parts = [AVMutableVideoCompositionInstruction(), AVMutableVideoCompositionInstruction(), AVMutableVideoCompositionInstruction()]
    parts[0].timeRange = range(0, 1); parts[0].layerInstructions = [one]; parts[1].timeRange = range(1, 2); parts[1].layerInstructions = [one, two]; parts[2].timeRange = range(2, 3); parts[2].layerInstructions = [two]
    let look = AVMutableVideoComposition(); look.renderSize = CGSize(width: 160, height: 90); look.frameDuration = CMTime(value: 1, timescale: 30); look.instructions = parts
    precondition(look.isValid(for: scene, timeRange: range(0, 3), validationDelegate: nil))
    a = try await color(scene, 0.5, look); b = try await color(scene, 1.5, look, x: 0.1); let c = try await color(scene, 2.5, look, x: 0.9); precondition(near(a, (255, 0, 0)) && near(b, (128, 128, 0)) && near(c, (0, 255, 0)), "\(a) \(b) \(c)")
    var volumes: [AVMutableAudioMixInputParameters] = []
    for (n, asset) in [red, blue, turned].enumerated() { let t = scene.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!; try t.insertTimeRange(whole, of: try await asset.loadTracks(withMediaType: .audio)[0], at: time(Double(n) / 2)); let v = AVMutableAudioMixInputParameters(track: t); v.setVolume(n == 1 ? 0 : 1, at: .zero); volumes.append(v) }
    loud = try await loudness(scene); precondition(loud[2] < 0.28 && loud[7] > 0.45 && loud[12] > 0.65, "\(loud)")
    let mix = AVMutableAudioMix(); mix.inputParameters = volumes; loud = try await loudness(scene, mix); precondition(loud[7] < 0.28 && loud[12] > 0.42 && loud[12] < 0.47, "\(loud)")

    // Exported, with all of it
    let to = folder.appendingPathComponent("made.mp4"), session = AVAssetExportSession(asset: scene, presetName: AVAssetExportPresetHighestQuality)!; session.videoComposition = look; session.audioMix = mix; try await session.export(to: to, as: .mp4)
    let made = AVURLAsset(url: to), long = try await made.load(.duration).seconds; b = try await color(made, 1.5, x: 0.1); loud = try await loudness(made); precondition(abs(long - 3) < 0.1 && near(b, (128, 128, 0), 20) && loud[7] < 0.3 && loud[12] > 0.4, "\(long) \(b) \(loud)")
    let simple = folder.appendingPathComponent("simple.mp4"), plain = AVAssetExportSession(asset: mixed, presetName: AVAssetExportPresetPassthrough)!; try await plain.export(to: simple, as: .mp4); let kinds = try await AVURLAsset(url: simple).load(.tracks).map(\.mediaType); precondition(kinds == [.video, .audio])

    // Played, with the frames taken out
    let item = AVPlayerItem(asset: scene); item.videoComposition = look; item.audioMix = mix
    let player = AVPlayer(playerItem: item), output = AVPlayerItemVideoOutput(pixelBufferAttributes: nil); item.add(output); player.isMuted = true; player.play()
    var seen: [(Double, Int, Int)] = []
    for _ in 0..<1200 where player.currentTime().seconds < 2.95 {
      let t = output.itemTime(forHostTime: CACurrentMediaTime()); var at = CMTime.zero
      if output.hasNewPixelBuffer(forItemTime: t), let b = output.copyPixelBuffer(forItemTime: t, itemTimeForDisplay: &at) {
        CVPixelBufferLockBaseAddress(b, .readOnly); let p = CVPixelBufferGetBaseAddress(b)!.assumingMemoryBound(to: UInt8.self) + 45 * CVPixelBufferGetBytesPerRow(b) + 40; seen.append((at.seconds, Int(p[2]), Int(p[1]))); CVPixelBufferUnlockBaseAddress(b, .readOnly) }
      try await Task.sleep(nanoseconds: 8_000_000)
    }
    let ok = seen.allSatisfy { t, r, g in let k = min(1, max(0, t - 1)); return abs(Double(r) - 255 * (1 - k)) < 20 && abs(Double(g) - 255 * k) < 20 }
    precondition(seen.count > 45 && ok, "\(seen)"); player.pause()

    // A track without parts counts for the app, but it isn't in the file that the others are read from.
    let sparse = AVMutableComposition(); _ = sparse.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)
    let shown = sparse.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!; try shown.insertTimeRange(range(0, 1), of: reds, at: .zero)
    let beside = try AVAssetReader(asset: sparse), frames = AVAssetReaderTrackOutput(track: shown, outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]); beside.add(frames); precondition(beside.startReading())
    var many = 0; while frames.copyNextSampleBuffer() != nil { many += 1 }
    precondition(many == 30 && beside.status == .completed, "\(many) frames beside an empty track")
    // A range that reaches past the last clip grows by the same share all over.
    shown.scaleTimeRange(range(0, 2), toDuration: time(4)); precondition(shown.segments.last { !$0.isEmpty }!.timeMapping.target == range(0, 2), "\(shown.segments.map(\.timeMapping.target))")

    // Sound that begins after the picture keeps its time.
    let late = folder.appendingPathComponent("late.mp4"), p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    p.arguments = ["ffmpeg", "-v", "error", "-i", red.url.path, "-itsoffset", "0.5", "-i", blue.url.path, "-map", "0:v", "-map", "1:a", "-c", "copy", late.path]; try p.run(); p.waitUntilExit()
    let lateAsset = AVURLAsset(url: late), listen = try AVAssetReader(asset: lateAsset), ears = AVAssetReaderTrackOutput(track: try await lateAsset.loadTracks(withMediaType: .audio)[0], outputSettings: [AVFormatIDKey: kAudioFormatLinearPCM])
    listen.add(ears); precondition(listen.startReading()); let begin = ears.copyNextSampleBuffer()!.presentationTimeStamp.seconds; precondition(abs(begin - 0.5) < 0.05, "late sound begins at \(begin)"); listen.cancelReading()

    // A file that can't be read any more is a failure, not an end.
    let gone = AVURLAsset(url: late), lost = try AVAssetReader(asset: gone), none = AVAssetReaderTrackOutput(track: try await gone.loadTracks(withMediaType: .video)[0], outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]); lost.add(none)
    try FileManager.default.removeItem(at: late)
    if lost.startReading() { precondition(none.copyNextSampleBuffer() == nil) }
    precondition(lost.status == .failed && lost.error != nil, "a lost file: \(lost.status.rawValue)")
  }
}
