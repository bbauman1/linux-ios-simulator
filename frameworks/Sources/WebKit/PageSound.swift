import Foundation
internal import SimSound

/// What the pages play. Chromium writes it to a pipe that stands in for its sound card, and from there it joins the app's other sounds.
/// The pipe is small and is read as fast as the sound is heard, so Chromium waits as it would for a real card.
final class PageSound: @unchecked Sendable {
  /// nil if nobody listens.
  static let shared: PageSound? = (getenv("SIMLINK_SOUND").map { $0.pointee } ?? 0) == 0 ? nil : PageSound()
  /// A file with ALSA's settings.
  let settings: String
  private let pipe: Int32, quiet = DispatchSemaphore(value: 0)
  private var rest: [UInt8] = [], bytes = [UInt8](repeating: 0, count: 1 << 14), empty = 0

  private init?() {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("web-sound-\(getpid())").path, path = folder + "/pipe"
    settings = folder + "/asound.conf"; try? FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true); unlink(path)
    guard !folder.contains("\""), mkfifo(path, 0o600) == 0 else { return nil }
    let text = "pcm.!default { type plug; slave { pcm { type file; slave.pcm { type null }; file \"\(path)\"; format raw }; format S16_LE; rate 48000; channels 2 } }\n"
    guard (try? text.write(toFile: settings, atomically: true, encoding: .utf8)) != nil else { return nil }
    // Open in both directions, it never ends, whoever comes and goes.
    pipe = open(path, O_RDWR | O_NONBLOCK | O_CLOEXEC); guard pipe >= 0 else { return nil }
    _ = fcntl(pipe, 1031 /* F_SETPIPE_SZ */, Int32(8192))
    let thread = Thread { [self] in listen() }; thread.name = "WebKit.sound"; thread.stackSize = 1 << 18; thread.start()
  }
  private func listen() {
    while true {
      var wait = pollfd(fd: pipe, events: Int16(POLLIN), revents: 0); guard poll(&wait, 1, -1) > 0 else { continue }
      usleep(15000); empty = 0
      let voice = simsound_voice_start({ context, samples, frames, _ in Unmanaged<PageSound>.fromOpaque(context!).takeUnretainedValue().fill(samples!, Int(frames)) }, Unmanaged.passUnretained(self).toOpaque())
      quiet.wait(); simsound_voice_stop(voice)
    }
  }
  private func fill(_ samples: UnsafeMutablePointer<Float>, _ frames: Int) {
    let wanted = frames * 4 - rest.count, got = max(0, read(pipe, &bytes, min(wanted, bytes.count)))
    empty = got == 0 ? empty + 1 : 0; if empty == 100 { quiet.signal() }
    rest += bytes[..<got]; let whole = rest.count / 4
    rest.withUnsafeBytes { all in for i in 0..<whole * 2 { samples[i] = Float(all.loadUnaligned(fromByteOffset: i * 2, as: Int16.self)) / 32768 } }
    rest.removeFirst(whole * 4)
  }
}
