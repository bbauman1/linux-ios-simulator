import MediaPlayer
import UIKit

final class Remote: NSObject {
  var log: [String] = []
  @objc func next(_ event: MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus { log.append("next \(event.command === MPRemoteCommandCenter.shared().nextTrackCommand)"); return .success }
  @objc func previous() { log.append("previous") }
}

@main struct NowPlayingTests {
  static func main() {
    let ask = unsafeBitCast(dlsym(nil, "tapsim_now_playing"), to: (@convention(c) (UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?).self)
    func screen(_ request: String = "{}") -> [String: Any] { let text = ask(request)!; defer { free(text) }; return try! JSONSerialization.jsonObject(with: Data(String(cString: text).utf8)) as! [String: Any] }
    func press(_ command: String, _ value: Double? = nil) -> String? { screen("{\"command\": \"\(command)\"\(value.map { ", \"value\": \($0)" } ?? "")}")["error"] as? String }
    same(screen()["commands"] as? [String], [], "nothing yet"); check(screen()["title"] == nil && press("play")?.hasSuffix("none") == true, "nor buttons")
    let center = MPRemoteCommandCenter.shared(), info = MPNowPlayingInfoCenter.default(), remote = Remote(); var heard: [String] = []
    info.nowPlayingInfo = [MPMediaItemPropertyTitle: "Song", MPMediaItemPropertyArtist: "Singer", MPMediaItemPropertyPlaybackDuration: 90.0, MPNowPlayingInfoPropertyElapsedPlaybackTime: 10, MPNowPlayingInfoPropertyPlaybackRate: 1.0]
    usleep(200_000); var now = screen(); same(now["title"] as? String, "Song", "title"); same(now["duration"] as? Double, 90, "length"); same(now["playing"] as? Bool, true, "plays")
    let at = now["elapsed"] as! Double; check(at > 10.19 && at < 11, "goes on by itself: \(at)")
    info.nowPlayingInfo?[MPNowPlayingInfoPropertyPlaybackRate] = 0.0; same(screen()["elapsed"] as? Double, 10, "stands still"); same(screen()["playing"] as? Bool, false, "paused")
    // Blocks and methods
    let play = center.playCommand.addTarget { _ in heard.append("play"); return .success }
    center.pauseCommand.addTarget { _ in .commandFailed }; center.nextTrackCommand.addTarget(remote, action: #selector(Remote.next(_:))); center.previousTrackCommand.addTarget(remote, action: #selector(Remote.previous))
    center.skipForwardCommand.preferredIntervals = [30]; center.skipForwardCommand.addTarget { heard.append("skip \(($0 as! MPSkipIntervalCommandEvent).interval)"); return .success }
    center.changePlaybackPositionCommand.addTarget { heard.append("to \(($0 as! MPChangePlaybackPositionCommandEvent).positionTime)"); return .success }
    center.changePlaybackRateCommand.addTarget { heard.append("speed \(($0 as! MPChangePlaybackRateCommandEvent).playbackRate)"); return .success }
    center.changeRepeatModeCommand.addTarget { heard.append("repeat \(($0 as! MPChangeRepeatModeCommandEvent).repeatType == .all)"); return .success }
    now = screen(); same(now["commands"] as? [String], ["play", "pause", "next", "previous", "skip_forward", "position", "rate", "repeat"], "buttons")
    for (command, value) in [("play", nil), ("toggle", nil), ("skip_forward", nil), ("skip_forward", 5), ("position", 42.5), ("rate", 1.5), ("repeat", 2), ("next", nil), ("previous", nil)] as [(String, Double?)] { same(press(command, value), nil, command) }
    same(heard, ["play", "play", "skip 30.0", "skip 5.0", "to 42.5", "speed 1.5", "repeat true"], "blocks"); same(remote.log, ["next true", "previous"], "methods")
    check(press("pause")?.contains("commandFailed") == true, "the app says no"); info.playbackState = .playing; check(press("toggle")?.contains("pause") == true, "one button for both"); check(press("sing") != nil, "no such button")
    center.playCommand.removeTarget(play); check(press("play") != nil, "removed"); center.nextTrackCommand.isEnabled = false; check(press("next") != nil, "disabled")
    finish("Now playing")
  }
}
