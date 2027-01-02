import AVFoundation
import CoreVideo
import Foundation
import UniformTypeIdentifiers

// Samples of a track, writing through receivers, export estimates and the names of tags.
@main struct Main {
  static func main() async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("details-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
    let url = folder.appendingPathComponent("made.mp4")

    // Thirty pictures through a receiver, with buffers from its own pool
    let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 160, AVVideoHeightKey: 120])
    let (receiver, passes) = writer.inputPixelBufferReceiverRequestingMultiPass(for: input, pixelBufferAttributes: .init(pixelFormatType: .init(rawValue: kCVPixelFormatType_32BGRA), size: .init(width: 160, height: 120)))
    check(writer.inputs.count == 1, "the receiver adds its input"); check(passes.passDescriptions == nil, "one pass")
    check(receiver.pixelBufferPool == nil, "no pool before writing")
    check(writer.startWriting(), "starts"); writer.startSession(atSourceTime: .zero)
    let pool = receiver.pixelBufferPool!
    for i in 0..<30 { try await receiver.append(CVReadOnlyPixelBuffer(pool.makeMutablePixelBuffer()), with: CMTime(value: CMTimeValue(i), timescale: 30)) }
    receiver.finish(); await writer.finishWriting()
    check(writer.status == .completed, "written \(String(describing: writer.error))")
    do { _ = try receiver.appendImmediately(CVReadOnlyPixelBuffer(pool.makeMutablePixelBuffer()), with: .zero); check(false, "no error after the end") } catch { check(true, "error after the end") }

    // The same through samples
    let second = try AVAssetWriter(outputURL: folder.appendingPathComponent("samples.mp4"), fileType: .mp4)
    let samples = second.inputReceiver(for: AVAssetWriterInput(mediaType: .video, outputSettings: nil))
    check(second.startWriting(), "starts"); second.startSession(atSourceTime: .zero)
    for i in 0..<10 { try await samples.append(CMReadySampleBuffer(try CMReadySampleBuffer(pixelBuffer: CVReadOnlyPixelBuffer(pool.makeMutablePixelBuffer()), presentationTimeStamp: CMTime(value: CMTimeValue(i), timescale: 30)))) }
    samples.finish(); await second.finishWriting(); check(second.status == .completed, "written \(String(describing: second.error))")

    let asset = AVURLAsset(url: url), track = try await asset.loadTracks(withMediaType: .video)[0]
    check(track.canProvideSampleCursors, "cursors")
    let c = track.makeSampleCursorAtFirstSampleInDecodeOrder()!
    same(c.presentationTimeStamp.seconds, 0, "first"); check(c.currentSampleSyncInfo.sampleIsFullSync.boolValue, "the first is a sync sample")
    let start = c.copy() as! AVSampleCursor
    same(c.stepInDecodeOrder(byCount: 100), 29, "stops at the end"); same(start.comparePositionInDecodeOrder(withPositionOf: c), .orderedAscending, "order"); same(c.samplesRequiredForDecoderRefresh > 0, true, "needs earlier ones")
    same(c.stepInPresentationOrder(byCount: -100) < 0, true, "back"); same(c.presentationTimeStamp.seconds, 0, "back at the start")
    var pinned = ObjCBool(false)
    let moved = c.step(byPresentationTime: CMTime(seconds: 0.51, preferredTimescale: 600), wasPinned: &pinned)
    check(abs(moved.seconds - 0.5) < 0.001, "moved \(moved.seconds)"); check(!pinned.boolValue, "inside")
    _ = c.step(byPresentationTime: CMTime(seconds: 9, preferredTimescale: 600), wasPinned: &pinned); check(pinned.boolValue, "pinned"); check(abs(c.presentationTimeStamp.seconds - 29 / 30.0) < 0.001, "the last one")
    same(abs(track.samplePresentationTime(forTrackTime: CMTime(value: 11, timescale: 100)).seconds - 0.1) < 0.001, true, "time of the sample")
    let segment = try await track.loadSegment(forTrackTime: CMTime(value: 50, timescale: 1)); check(segment != nil, "closest segment")

    // The bytes are those of the file.
    let request = AVSampleBufferRequest(start: start); request.direction = .forward; request.maxSampleCount = 3
    let sample = try AVSampleBufferGenerator(asset: asset).makeSampleBuffer(for: request), whole = try Data(contentsOf: url)
    same(sample.numSamples, 3, "three samples")
    let place = start.currentSampleStorageRange, first = whole[Int(place.offset)..<Int(place.offset + place.length)]
    var bytes = Data(count: Int(place.length)); bytes.withUnsafeMutableBytes { _ = CMBlockBufferCopyDataBytes(sample.dataBuffer!, atOffset: 0, dataLength: Int(place.length), destination: $0.baseAddress!) }
    check(bytes == Data(first), "the bytes of the file")
    same(start.currentChunkInfo.chunkSampleCount, 30, "one chunk")

    // Exports
    let session = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetPassthrough)!
    let length = try await session.estimatedOutputFileLengthInBytes; check(abs(Double(length) / Double(whole.count) - 1) < 0.6, "about \(whole.count) bytes: \(length)")
    let whole1 = try await session.estimatedMaximumDuration.seconds; same(whole1, 1, "all of it"); session.fileLengthLimit = length / 2
    let half = try await session.estimatedMaximumDuration.seconds; check(abs(half - 0.5) < 0.02, "half of it \(half)")
    session.fileLengthLimit = 0
    let small = AVAssetExportSession(asset: asset, presetName: AVAssetExportPreset640x480)!
    let seen = Task { var all: [String] = []; for await s in small.states(updateInterval: 0.01) { switch s { case .pending: all.append("pending"); case .exporting: all.append("exporting"); case .waiting: all.append("waiting") } }; return all }
    try await Task.sleep(for: .milliseconds(80)); try await small.export(to: folder.appendingPathComponent("small.mp4"), as: .mp4)
    let states = await seen.value; same(states.first, "pending", "waits first"); check(states.contains("exporting"), "then exports")

    let composition = AVMutableComposition(), into = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
    try into.insertTimeRange(CMTimeRange(start: .zero, duration: CMTime(value: 1, timescale: 2)), of: track, at: .zero)
    let fits = try await asset.findCompatibleTrack(for: into); check(fits != nil, "fits")

    // Tags
    same(AVMetadataItem.identifier(forKey: "©nam", keySpace: .iTunes)?.rawValue, "itsk/%A9nam", "written"); same(AVMetadataItem.key(forIdentifier: .iTunesMetadataTrackSubTitle) as? String, "©st3", "read")
    same(AVMetadataItem.keySpace(forIdentifier: .commonIdentifierTitle), .common, "space"); same(AVMetadataItem.identifier(forKey: AVMetadataKey.commonKeyTitle, keySpace: .common), .commonIdentifierTitle, "common")
    func tag(_ id: AVMetadataIdentifier, _ language: String?) -> AVMetadataItem { let m = AVMutableMetadataItem(); m.identifier = id; m.extendedLanguageTag = language; m.value = (language ?? "x") as NSString; return m }
    let items = [tag(.commonIdentifierTitle, "en"), tag(.commonIdentifierTitle, "de"), tag(.commonIdentifierTitle, "fr"), tag(.quickTimeMetadataLocationISO6709, nil)]
    same(AVMetadataItem.metadataItems(from: items, filteredAndSortedAccordingToPreferredLanguages: ["fr-CA", "en"]).map(\.stringValue), ["fr", "en"], "languages")
    same(AVMetadataItem.metadataItems(from: items, filteredBy: .forSharing()).count, 3, "no place in what is shared"); same(AVMetadataItem.metadataItems(from: items, with: Locale(identifier: "de")).count, 1, "one language")
    check(AVURLAsset.audiovisualMIMETypes().contains("video/mp4"), "types"); check(AVURLAsset.audiovisualContentTypes.contains(.mpeg4Movie), "content types")
    finish("Asset details")
  }
}
