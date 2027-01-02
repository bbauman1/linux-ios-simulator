import AVFoundation
import CoreVideo
import Foundation

// A film with notes at some times, written and read back, and looked at by ffprobe
@main struct Main {
  static func main() async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("notes-" + UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
    let still = "mdta/com.apple.quicktime.still-image-time", word = "mdta/com.example.word"
    for (type, name, front) in [(AVFileType.mov, "a.mov", false), (.mov, "b.mov", true), (.mp4, "c.mp4", false)] {
      let url = folder.appendingPathComponent(name), writer = try AVAssetWriter(outputURL: url, fileType: type); writer.shouldOptimizeForNetworkUse = front
      let id = AVMutableMetadataItem(); id.keySpace = .quickTimeMetadata; id.key = "com.apple.quicktime.content.identifier" as NSString; id.value = "ABC-1" as NSString; writer.metadata = [id]
      let video = AVAssetWriterInput(mediaType: .video, outputSettings: nil), pixels = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: video, sourcePixelBufferAttributes: nil)
      var format: CMFormatDescription?
      let specs: [[String: Any]] = [[kCMMetadataFormatDescriptionMetadataSpecificationKey_Identifier as String: still, kCMMetadataFormatDescriptionMetadataSpecificationKey_DataType as String: "com.apple.metadata.datatype.int8"]]
      same(CMMetadataFormatDescriptionCreateWithMetadataSpecifications(allocator: kCFAllocatorDefault, metadataType: kCMMetadataFormatType_Boxed, metadataSpecifications: specs as NSArray as CFArray, formatDescriptionOut: &format), noErr, "format")
      same(format.flatMap { CMMetadataFormatDescriptionGetIdentifiers($0) as? [String] }, [still], "its names")
      let input = AVAssetWriterInput(mediaType: .metadata, outputSettings: nil, sourceFormatHint: format), notes = AVAssetWriterInputMetadataAdaptor(assetWriterInput: input)
      check(writer.canAdd(input), "room for notes"); writer.add(video); writer.add(input)
      check(writer.startWriting(), "starts"); writer.startSession(atSourceTime: CMTime(value: 10, timescale: 1))
      let a = AVMutableMetadataItem(); a.keySpace = .quickTimeMetadata; a.key = "com.apple.quicktime.still-image-time" as NSString; a.value = NSNumber(value: -1); a.dataType = "com.apple.metadata.datatype.int8"
      let b = AVMutableMetadataItem(); b.identifier = AVMetadataIdentifier(rawValue: word); b.value = "grün" as NSString; b.dataType = "com.apple.metadata.datatype.UTF-8"
      let c = AVMutableMetadataItem(); c.identifier = AVMetadataIdentifier(rawValue: word); c.value = NSNumber(value: 2.5); c.dataType = "com.apple.metadata.datatype.float64"
      check(notes.append(AVTimedMetadataGroup(items: [a], timeRange: CMTimeRange(start: CMTime(seconds: 10.4, preferredTimescale: 600), duration: CMTime(value: 1, timescale: 100)))), "first note")
      check(notes.append(AVTimedMetadataGroup(items: [b, c], timeRange: CMTimeRange(start: CMTime(seconds: 10.7, preferredTimescale: 600), duration: CMTime(value: 1, timescale: 10)))), "second note")
      input.markAsFinished()
      for i in 0..<10 { var p: CVPixelBuffer?; CVPixelBufferCreate(nil, 64, 48, kCVPixelFormatType_32BGRA, nil, &p); check(pixels.append(p!, withPresentationTime: CMTime(value: CMTimeValue(100 + i), timescale: 10)), "frame") }
      video.markAsFinished(); await writer.finishWriting(); same(writer.status, .completed, "written: \(String(describing: writer.error))")

      let asset = AVURLAsset(url: url); same(asset.tracks(withMediaType: .video).count, 1, "its pictures are still there")
      same(asset.metadata.first { $0.identifier?.rawValue == "mdta/com.apple.quicktime.content.identifier" }?.stringValue, "ABC-1", "the film's own name")
      guard let track = asset.tracks(withMediaType: .metadata).first else { check(false, "no track of notes in \(name)"); continue }
      let reader = try AVAssetReader(asset: asset), output = AVAssetReaderTrackOutput(track: track, outputSettings: nil), adaptor = AVAssetReaderOutputMetadataAdaptor(assetReaderTrackOutput: output)
      reader.add(output); check(reader.startReading(), "reads")
      let first = adaptor.nextTimedMetadataGroup(), second = adaptor.nextTimedMetadataGroup()
      check(first.map { abs($0.timeRange.start.seconds - 0.4) < 0.001 && abs($0.timeRange.duration.seconds - 0.01) < 0.001 } == true, "its time: \(String(describing: first?.timeRange))")
      same(first?.items.first?.identifier?.rawValue, still, "its name"); same(first?.items.first?.numberValue, -1, "its value"); same(first?.items.first?.dataType, "com.apple.metadata.datatype.int8", "its kind")
      same(second?.items.map(\.stringValue), ["grün", nil], "a word"); same(second?.items.last?.numberValue, 2.5, "a number"); check(abs((second?.timeRange.start.seconds ?? 0) - 0.7) < 0.001, "later")
      check(adaptor.nextTimedMetadataGroup() == nil, "no more"); same(reader.status, .completed, "read to the end")
      check((try? AVAssetImageGenerator(asset: asset).copyCGImage(at: CMTime(value: 1, timescale: 2), actualTime: nil)) != nil, "a frame")
      // Another program reads the same
      let probe = Process(), pipe = Pipe(); probe.executableURL = URL(fileURLWithPath: "/usr/bin/env"); probe.standardOutput = pipe
      probe.arguments = ["ffprobe", "-v", "error", "-select_streams", "d", "-show_entries", "packet=pts_time,size", "-of", "csv=p=0", url.path]; try probe.run()
      let text = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self); probe.waitUntilExit()
      let lines = text.split(separator: "\n").map { $0.split(separator: ",").compactMap { Double($0) } }.filter { ($0.last ?? 0) > 0 }
      check(lines.count == 2 && abs(lines[0][0] - 0.4) < 0.001 && abs(lines[1][0] - 0.7) < 0.001, "ffprobe: \(text)")
    }
    finish("Timed notes")
  }
}
