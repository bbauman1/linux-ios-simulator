import Foundation
import Glibc

/// What the lock screen would show about the app's sound, and its buttons. `tapsim now_playing` asks for it.
enum LockScreen {
  static func commands(_ c: MPRemoteCommandCenter) -> [(String, MPRemoteCommand)] {
    [("play", c.playCommand), ("pause", c.pauseCommand), ("toggle", c.togglePlayPauseCommand), ("stop", c.stopCommand), ("next", c.nextTrackCommand), ("previous", c.previousTrackCommand),
     ("skip_forward", c.skipForwardCommand), ("skip_backward", c.skipBackwardCommand), ("position", c.changePlaybackPositionCommand), ("rate", c.changePlaybackRateCommand),
     ("repeat", c.changeRepeatModeCommand), ("shuffle", c.changeShuffleModeCommand), ("rating", c.ratingCommand), ("like", c.likeCommand), ("dislike", c.dislikeCommand), ("bookmark", c.bookmarkCommand)]
  }
  static var isPlaying: Bool {
    let center = MPNowPlayingInfoCenter.default()
    switch center.playbackState {
    case .playing: return true
    case .paused, .stopped, .interrupted: return false
    default: return ((center.nowPlayingInfo?[MPNowPlayingInfoPropertyPlaybackRate] as? NSNumber)?.doubleValue ?? 0) > 0
    }
  }
  static func answer(_ request: [String: Any]) -> [String: Any] {
    let center = MPRemoteCommandCenter.shared(), all = commands(center), heard = all.filter { $0.1.isHeard }.map(\.0)
    if let name = request["command"] as? String {
      // Buttons with both signs on them send what fits if the app doesn't listen to the one for both.
      let real = name == "toggle" && !heard.contains("toggle") ? isPlaying ? "pause" : "play" : name
      guard let command = all.first(where: { $0.0 == real })?.1 else { return ["error": "there is no command \(name)"] }
      guard command.isHeard else { return ["error": "the app doesn't listen to \(real)." + (heard.isEmpty ? " It listens to none" : " It listens to " + heard.joined(separator: ", "))] }
      let status = command._simPress((request["value"] as? NSNumber)?.doubleValue)
      if status != .success { return ["error": "the app answered \(real) with \(spelled(status))"] }
    }
    let info = MPNowPlayingInfoCenter.default(), now = info.nowPlayingInfo ?? [:]
    var out: [String: Any] = ["commands": heard, "playing": isPlaying]
    for (name, key) in [("title", MPMediaItemPropertyTitle), ("artist", MPMediaItemPropertyArtist), ("album", MPMediaItemPropertyAlbumTitle)] { if let text = now[key] as? String { out[name] = text } }
    if let duration = (now[MPMediaItemPropertyPlaybackDuration] as? NSNumber)?.doubleValue, duration.isFinite { out["duration"] = duration }
    if let elapsed = (now[MPNowPlayingInfoPropertyElapsedPlaybackTime] as? NSNumber)?.doubleValue, elapsed.isFinite {
      // iOS counts on from what the app said last, at the speed it said.
      let rate = (now[MPNowPlayingInfoPropertyPlaybackRate] as? NSNumber)?.doubleValue ?? 1
      out["elapsed"] = min(elapsed + (isPlaying ? Date().timeIntervalSince(info.told) * rate : 0), out["duration"] as? Double ?? .infinity)
    }
    if (now[MPNowPlayingInfoPropertyIsLiveStream] as? NSNumber)?.boolValue == true { out["live"] = true }
    out["artwork"] = now[MPMediaItemPropertyArtwork] != nil
    return out
  }
}
/// Called by viewer/link/simlink.c with JSON, on the main thread. The caller frees the answer, which is JSON too.
@_cdecl("tapsim_now_playing") public func _nowPlaying(_ request: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>? {
  let asked = (try? JSONSerialization.jsonObject(with: Data(String(cString: request).utf8))) as? [String: Any] ?? [:]
  return (try? JSONSerialization.data(withJSONObject: LockScreen.answer(asked))).flatMap { strdup(String(decoding: $0, as: UTF8.self)) }
}
// An enum for Objective-C doesn't print its cases' names.
private func spelled(_ status: MPRemoteCommandHandlerStatus) -> String {
  switch status {
  case .success: "success"
  case .noSuchContent: "noSuchContent"
  case .noActionableNowPlayingItem: "noActionableNowPlayingItem"
  case .deviceNotFound: "deviceNotFound"
  case .commandFailed: "commandFailed"
  @unknown default: "\(status.rawValue)"
  }
}
