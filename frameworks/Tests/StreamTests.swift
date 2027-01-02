import Dispatch
import Foundation
import FoundationAdditions

final class Receiver: NSObject, StreamDelegate, @unchecked Sendable {
  let lock = NSLock(); var received = [UInt8](), ended = false, events: [String] = []
  func stream(_ stream: Stream, handle event: Stream.Event) {
    switch event {
    case .openCompleted: events.append(stream is InputStream ? "in open" : "out open")
    case .hasBytesAvailable:
      var bytes = [UInt8](repeating: 0, count: 100); let n = (stream as! InputStream).read(&bytes, maxLength: 100); if n > 0 { received += bytes[..<n] }
    case .hasSpaceAvailable: events.append("space")
    case .endEncountered: events.append("end"); ended = true
    default: events.append("other")
    }
  }
}

@main struct Main {
  static func pair(_ size: Int) -> (InputStream, OutputStream) {
    var input: InputStream?, output: OutputStream?
    Stream.getBoundStreams(withBufferSize: size, inputStream: &input, outputStream: &output)
    return (input!, output!)
  }
  static func main() {
    let data = (0..<1_000_000).map { UInt8(truncatingIfNeeded: $0 &* 7 >> 2) }
    let (input, output) = pair(4096)
    same(input.streamStatus, .notOpen, "not open"); input.open(); output.open(); same(output.streamStatus, .open, "open"); check(output.hasSpaceAvailable && !input.hasBytesAvailable, "empty")
    nonisolated(unsafe) let writer = output
    Thread.detachNewThread {
      var sent = 0
      while sent < data.count { let n = data[sent...].withUnsafeBufferPointer { writer.write($0.baseAddress!, maxLength: min($0.count, 10_000)) }; if n <= 0 || n > 4096 { break }; sent += n }
      writer.close()
    }
    var got = [UInt8](), chunk = [UInt8](repeating: 0, count: 3000)
    while case let n = input.read(&chunk, maxLength: 3000), n > 0 { got += chunk[..<n] }
    check(got == data, "everything arrived in order"); same(input.streamStatus, .atEnd, "at the end"); same(input.read(&chunk, maxLength: 1), 0, "still at the end")

    let (first, second) = pair(10); first.open(); second.open(); first.close()
    same(second.write([1, 2], maxLength: 2), -1, "nobody reads"); same(second.streamStatus, .error, "error")

    // Through a run loop, on another thread
    let done = DispatchSemaphore(value: 0), receiver = Receiver()
    Thread.detachNewThread {
      let (input, output) = pair(64)
      input.delegate = receiver; output.delegate = receiver
      input.schedule(in: .current, forMode: .default); output.schedule(in: .current, forMode: .default)
      input.open(); output.open()
      // Before anybody writes: a quick writer can leave no space whenever the loop looks
      let first = Date() + 5; while !receiver.events.contains("space"), Date() < first { RunLoop.current.run(mode: .default, before: Date() + 0.05) }
      nonisolated(unsafe) let writer = output
      Thread.detachNewThread { for i in 0..<50 { let line = Array("line \(i)\n".utf8); var sent = 0; while sent < line.count { sent += writer.write(Array(line[sent...]), maxLength: line.count - sent) } }; writer.close() }

      let limit = Date() + 5; while !receiver.ended, Date() < limit { RunLoop.current.run(mode: .default, before: Date() + 0.05) }
      done.signal()
    }
    done.wait()
    same(String(decoding: receiver.received, as: UTF8.self), (0..<50).map { "line \($0)\n" }.joined(), "events")
    check(receiver.events.contains("in open") && receiver.events.contains("out open") && receiver.events.contains("space") && receiver.events.last == "end", "kinds of events: \(receiver.events)")

    // Values of Info.plist that a translation doesn't mention
    let app = FileManager.default.temporaryDirectory.appendingPathComponent("T.app"), words = app.appendingPathComponent("en.lproj")
    try! FileManager.default.createDirectory(at: words, withIntermediateDirectories: true); try! Data("NSCameraUsageDescription = \"Photos\";".utf8).write(to: words.appendingPathComponent("InfoPlist.strings"))
    try! PropertyListSerialization.data(fromPropertyList: ["CFBundleIdentifier": "a.b", "NSCameraUsageDescription": "x", "CFBundleDevelopmentRegion": "en"], format: .xml, options: 0).write(to: app.appendingPathComponent("Info.plist"))
    let bundle = Bundle(url: app)!; same(bundle.object(forInfoDictionaryKey: "CFBundleIdentifier") as? String, "a.b", "not translated"); same(bundle.object(forInfoDictionaryKey: "NSCameraUsageDescription") as? String, "Photos", "translated"); check(bundle.object(forInfoDictionaryKey: "none") == nil, "neither")
    // The app runs in English, although it was made in Chinese
    let other = FileManager.default.temporaryDirectory.appendingPathComponent("U.app")
    for (language, name) in [("zh-Hans", "漫迹"), ("en", "Trace")] {
      let folder = other.appendingPathComponent(language + ".lproj"); try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      try! Data("CFBundleDisplayName = \"\(name)\";".utf8).write(to: folder.appendingPathComponent("InfoPlist.strings"))
    }
    try! PropertyListSerialization.data(fromPropertyList: ["CFBundleIdentifier": "a.c", "CFBundleDisplayName": "漫迹", "CFBundleDevelopmentRegion": "zh-Hans"], format: .xml, options: 0).write(to: other.appendingPathComponent("Info.plist"))
    let traced = Bundle(url: other)!; same(traced.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String, "Trace", "the app's language"); same(traced.localizedInfoDictionary?["CFBundleDisplayName"] as? String, "Trace", "localizedInfoDictionary")

    let memory = InputStream(data: Data([1])); memory.open(); check(memory.streamError == nil && (memory as Stream).streamError == nil, "no error")
    let missing = InputStream(fileAtPath: "/missing")!; missing.open(); same((missing.streamError as NSError?)?.code, 2, "an input stream's error")
    let nowhere = OutputStream(toFileAtPath: "/missing/file", append: false)!; check(nowhere.streamError == nil, "none before opening"); nowhere.open(); same((nowhere.streamError as NSError?)?.code, 2, "an output stream's error")
    // Numbers, which are fixed the same way
    let whole: Any = 1.0; same("\(whole as! NSNumber) \(NSNumber(value: 1.5)) \(NSNumber(value: 7)) \(NSNumber(value: true)) \(NSNumber(value: -20.0).stringValue)", "1 1.5 7 1 -20", "numbers")
    var bytes = (0, 0.0, Int32(0), false)
    NSNumber(value: 7).getValue(&bytes.0); NSNumber(value: 2.5).getValue(&bytes.1); NSNumber(value: Int32(-3)).getValue(&bytes.2); NSNumber(value: true).getValue(&bytes.3)
    same("\(bytes)", "(7, 2.5, -3, true)", "bytes of numbers")
    same("\(NSDecimalNumber(string: "3.10")) \(1.0)", "3.1 1.0", "decimal numbers, and Swift's own")
    same((try? JSONSerialization.data(withJSONObject: [2.0, 2.5])).map { String(decoding: $0, as: UTF8.self) }, "[2,2.5]", "JSON")

    let progress = Progress(totalUnitCount: 10), parent = Progress(totalUnitCount: 2); parent.addChild(progress, withPendingUnitCount: 1)
    progress.completedUnitCount = 5; same(parent.fractionCompleted, 0.25, "half of a half")
    progress.totalUnitCount = 0; progress.completedUnitCount = 0; same(progress.totalUnitCount, 0, "started again"); same(progress.fractionCompleted, 0, "nothing done")
    progress.totalUnitCount = 4; progress.completedUnitCount = 1; same(progress.fractionCompleted, 0.25, "a new total"); same(parent.fractionCompleted, 0.125, "the parent follows")
    progress.completedUnitCount = 4; check(progress.isFinished, "finished")
    finish("Streams, and changed methods")
  }
}
