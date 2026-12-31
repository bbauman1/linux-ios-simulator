import Foundation
import Glibc
internal import SimSound

/// What stops when somebody calls
protocol _Interruptible: AnyObject {
  /// `unplugged` when it's the headphones that went away, which stops only some.
  func interrupt(unplugged: Bool)
}

/// Phone calls and headphones, which the viewer's `audio_event` brings about. All of it is on the main thread but `join`.
enum SoundEvents {
  private struct Weak { weak var one: (any _Interruptible)? }
  private static let lock = NSLock()
  nonisolated(unsafe) private static var playing: [Weak] = [], calls = false, plugged = false
  static var onCall: Bool { lock.withLock { calls } }
  static var hasHeadphones: Bool { lock.withLock { plugged } }
  /// 'int!', as iOS says when an app wants to be heard during a call.
  static var busy: NSError { NSError(domain: NSOSStatusErrorDomain, code: 0x2169_6E74) }

  /// For players that start.
  static func join(_ one: any _Interruptible) { lock.withLock { playing.removeAll { $0.one == nil || $0.one === one }; playing.append(Weak(one: one)) } }
  private static func stopAll(unplugged: Bool) { for one in lock.withLock({ playing.compactMap(\.one) }) { one.interrupt(unplugged: unplugged) } }

  /// Nil, or why it can't be.
  static func happen(_ event: String) -> String? {
    let session = AVAudioSession.sharedInstance()
    switch event {
    case "call_start":
      guard !onCall else { return "there is a call already" }
      lock.withLock { calls = true }; stopAll(unplugged: false); simsound_hush(1); tell([AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue, AVAudioSessionInterruptionReasonKey: UInt(0)])
    case "call_end":
      guard onCall else { return "there is no call" }
      lock.withLock { calls = false }; simsound_hush(0); tell([AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.ended.rawValue, AVAudioSessionInterruptionOptionKey: AVAudioSession.InterruptionOptions.shouldResume.rawValue])
    case "headphones_in", "headphones_out":
      let isIn = event == "headphones_in", old = session.currentRoute
      guard isIn != hasHeadphones else { return isIn ? "the headphones are in already" : "no headphones are in. Use headphones_in first" }
      lock.withLock { plugged = isIn }; if !isIn { stopAll(unplugged: true) }; session._watchers.tell()
      let info: [AnyHashable: Any] = [AVAudioSessionRouteChangeReasonKey: (isIn ? AVAudioSession.RouteChangeReason.newDeviceAvailable : .oldDeviceUnavailable).rawValue, AVAudioSessionRouteChangePreviousRouteKey: old]
      // iOS tells this one on another thread.
      let note = Notification(name: AVAudioSession.routeChangeNotification, object: session, userInfo: info); nonisolated(unsafe) let sent = note
      DispatchQueue.global().async { NotificationCenter.default.post(sent) }
    default: return "unknown event \(event)"
    }
    return nil
  }
  private static func tell(_ info: [AnyHashable: Any]) { NotificationCenter.default.post(name: AVAudioSession.interruptionNotification, object: AVAudioSession.sharedInstance(), userInfo: info) }
}
/// Called by viewer/link/simlink.c. The caller frees the answer, which is nil if all went well.
@_cdecl("tapsim_sound_event") public func _soundEvent(_ event: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>? { SoundEvents.happen(String(cString: event)).map { strdup($0) } }

// Players and recorders pause. So does a film when the headphones go away, but other players then go on through the speaker until the app stops them.
extension AVAudioPlayer: _Interruptible { func interrupt(unplugged: Bool) { if !unplugged { pause() } } }
extension AVAudioRecorder: _Interruptible { func interrupt(unplugged: Bool) { if !unplugged { pause() } } }
extension AVAudioEngine: _Interruptible { func interrupt(unplugged: Bool) { if !unplugged { stop() } } }
extension AVPlayer: _Interruptible { func interrupt(unplugged: Bool) { pause() } }
