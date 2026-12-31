import Foundation

/// Hears what this program plays, as the viewer does (viewer/PROTOCOL.md, "Sound").
nonisolated final class Ear: @unchecked Sendable {
  private var parts: [(time: Int64, samples: [Int16])] = [], names: [String] = []
  private let lock = NSLock()
  /// Make it before anything plays.
  init() {
    let path = NSTemporaryDirectory() + "/ear-\(getpid())"; unlink(path); setenv("SIMLINK_SOUND", path, 1)
    var address = sockaddr_un(); address.sun_family = sa_family_t(AF_UNIX)
    withUnsafeMutableBytes(of: &address.sun_path) { $0.copyBytes(from: Array(path.utf8).prefix($0.count - 1)) }
    let server = socket(AF_UNIX, Int32(SOCK_STREAM.rawValue), 0)
    let size = socklen_t(MemoryLayout<sockaddr_un>.size)
    _ = withUnsafePointer(to: &address) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { bind(server, $0, size) } }; listen(server, 4)
    Thread.detachNewThread { [self] in while case let app = accept(server, nil, nil), app >= 0 { Thread.detachNewThread { self.hear(app) } } }
  }
  private func hear(_ app: Int32) {
    func take(_ count: Int) -> [UInt8]? {
      var bytes = [UInt8](repeating: 0, count: count), have = 0
      while have < count { let n = bytes.withUnsafeMutableBytes { read(app, $0.baseAddress! + have, count - have) }; if n <= 0 { return nil }; have += n }
      return bytes
    }
    while let head = take(16) {
      let (time, size, kind) = head.withUnsafeBytes { ($0.load(as: Int64.self), Int($0.load(fromByteOffset: 8, as: UInt32.self)), $0.load(fromByteOffset: 12, as: UInt32.self)) }
      guard let body = take(size) else { return }
      lock.withLock { if kind == 1 { names.append(String(decoding: body, as: UTF8.self)) } else { parts.append((time, body.withUnsafeBytes { Array($0.bindMemory(to: Int16.self)) })) } }
    }
  }
  static var now: Int64 { var t = timespec(); clock_gettime(CLOCK_MONOTONIC, &t); return Int64(t.tv_sec) * 1_000_000_000 + Int64(t.tv_nsec) }
  var played: [String] { lock.withLock { names } }

  struct Heard {
    var left: [Float], right: [Float]
    /// How loud a tone is: 1 for the loudest sine wave.
    func tone(_ hertz: Double, right side: Bool = false, from: Double = 0, to: Double? = nil) -> Double {
      let all = side ? right : left, some = all[min(all.count, Int(from * 48000))..<min(all.count, to.map { Int($0 * 48000) } ?? all.count)]
      var a = 0.0, b = 0.0
      for (i, s) in some.enumerated() { let p = 2 * .pi * hertz * Double(i) / 48000; a += Double(s) * cos(p); b += Double(s) * sin(p) }
      return some.isEmpty ? 0 : 2 * (a * a + b * b).squareRoot() / Double(some.count)
    }
    /// For how many seconds there is any sound.
    var seconds: Double { Double(stride(from: 0, to: left.count, by: 480).count { i in left[i..<min(i + 480, left.count)].contains { abs($0) > 0.001 } || right[i..<min(i + 480, right.count)].contains { abs($0) > 0.001 } }) / 100 }
  }
  /// What was heard between two times.
  func heard(_ from: Int64, _ to: Int64) -> Heard {
    let count = Int((to - from) * 48 / 1_000_000); var heard = Heard(left: .init(repeating: 0, count: count), right: .init(repeating: 0, count: count))
    for part in lock.withLock({ parts }) {
      let first = Int(((part.time - from) * 48 + 500_000) / 1_000_000)
      for i in 0..<part.samples.count / 2 where (0..<count).contains(first + i) { heard.left[first + i] = Float(part.samples[2 * i]) / 32768; heard.right[first + i] = Float(part.samples[2 * i + 1]) / 32768 }
    }
    return heard
  }
  /// A sound file with one tone.
  static func file(_ name: String, _ hertz: Double, _ seconds: Double, rate: Int = 44100) -> URL {
    let count = Int(seconds * Double(rate)); var data = Data()
    func add<T: FixedWidthInteger>(_ n: T) { withUnsafeBytes(of: n.littleEndian) { data.append(contentsOf: $0) } }
    data += Data("RIFF".utf8); add(UInt32(36 + count * 2)); data += Data("WAVEfmt ".utf8); add(UInt32(16)); add(UInt16(1)); add(UInt16(1)); add(UInt32(rate)); add(UInt32(rate * 2)); add(UInt16(2)); add(UInt16(16)); data += Data("data".utf8); add(UInt32(count * 2))
    for i in 0..<count { add(Int16(16384 * sin(2 * .pi * hertz * Double(i) / Double(rate)))) }
    // Tests run side by side, so each has its own folder.
    let folder = NSTemporaryDirectory() + "/sounds-\(getpid())"; try! FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
    let url = URL(fileURLWithPath: folder + "/" + name); try! data.write(to: url); return url
  }
}
