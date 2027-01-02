// The lock screen sessions of iOS 27: what an observable model says reaches the lock screen, and its buttons reach the model.
import Foundation
import MediaPlayer
import NowPlaying
import Observation
import UIKit

@Observable @MainActor final class Radio: MediaSessionRepresentable {
  let id = "radio"
  var title = "Morning"
  var isPlaying = false
  var canSkip = true
  @ObservationIgnored var log: [String] = []
  var content: (any MediaContentRepresentable)? {
    var content = MusicContent(id: title, songTitle: title, artistName: "The Trees", albumName: "Leaves", type: .audio, duration: .finite(200),
      artwork: Artwork(id: title) { size in
        let plain = UIGraphicsImageRendererFormat(); plain.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8), format: plain).image { $0.fill(CGRect(x: 0, y: 0, width: 8, height: 8)) }
        return try ArtworkRepresentation(data: image.pngData()!)
      })
    content.genre = "Folk"
    return content
  }
  var playbackSnapshot: MediaPlaybackSnapshot? { MediaPlaybackSnapshot(state: isPlaying ? .playing(rate: 2) : .paused, elapsedTime: 10, timestamp: isPlaying ? Date(timeIntervalSinceNow: -5) : nil) }
  var commands: [MediaCommand] {
    [.play { self.isPlaying = true }, .pause { self.isPlaying = false }, .next { self.log.append("next") }.enabled(canSkip), .seekToPosition { self.log.append("to \($0)") },
     .skipForward(preferredIntervals: [30]) { self.log.append("skip \($0)") }, .feedback(status: .positive) { self.log.append("feedback \($0)") }]
  }
}
@MainActor @Observable final class Live: MediaSessionRepresentable {
  let id = "live"
  var content: (any MediaContentRepresentable)? = RadioContent(id: "1", stationName: "Wave", programName: "News", artwork: nil)
  var playbackSnapshot: MediaPlaybackSnapshot? = MediaPlaybackSnapshot(state: .playing())
  var commands: [MediaCommand] = []
}
@main @MainActor struct NowPlayingTests {
  static var info: [String: Any] { MPNowPlayingInfoCenter.default().nowPlayingInfo ?? [:] }
  static func wait(_ done: @MainActor () -> Bool = { false }) async { for _ in 0..<40 where !done() { try? await Task.sleep(for: .milliseconds(10)) } }
  static func main() async throws {
    let buttons = MPRemoteCommandCenter.shared(), model = Radio()
    var session: MediaSession<Radio>? = MediaSession(model)
    same(info[MPMediaItemPropertyTitle] as? String, "Morning", "title"); same(info[MPMediaItemPropertyArtist] as? String, "The Trees", "artist")
    same(info[MPMediaItemPropertyAlbumTitle] as? String, "Leaves", "album"); same(info[MPMediaItemPropertyPlaybackDuration] as? Double, 200, "duration"); same(info[MPMediaItemPropertyGenre] as? String, "Folk", "genre")
    same(MPNowPlayingInfoCenter.default().playbackState, .paused, "paused"); same(info[MPNowPlayingInfoPropertyElapsedPlaybackTime] as? Double, 10, "elapsed")
    same(session!.isApplicationPrimary, false, "not asked"); try await session!.requestToBecomeApplicationPrimary()
    same(session!.isApplicationPrimary, true, "asked"); same(session!.isSystemPrimary, false, "not the system's")
    await wait { info[MPMediaItemPropertyArtwork] != nil }
    same((info[MPMediaItemPropertyArtwork] as? MPMediaItemArtwork)?.bounds.width, 8, "picture")
    same(buttons.playCommand._simPress(), .success, "press"); await wait { MPNowPlayingInfoCenter.default().playbackState == .playing }
    same(MPNowPlayingInfoCenter.default().playbackState, .playing, "the model follows the button, and the lock screen the model")
    let elapsed = info[MPNowPlayingInfoPropertyElapsedPlaybackTime] as? Double ?? 0; same(elapsed >= 20 && elapsed < 25, true, "counted on since the timestamp, at double speed: \(elapsed)")
    _ = buttons.nextTrackCommand._simPress(); await wait { model.log.count == 1 }
    _ = buttons.changePlaybackPositionCommand._simPress(42); await wait { model.log.count == 2 }
    _ = buttons.skipForwardCommand._simPress(); await wait { model.log.count == 3 }
    _ = buttons.likeCommand._simPress(); await wait { model.log.count == 4 }
    same(model.log, ["next", "to 42.0", "skip 30.0", "feedback neutral"], "buttons")
    model.canSkip = false; await wait { !buttons.nextTrackCommand.isEnabled }; same(buttons.nextTrackCommand._simPress(), .commandFailed, "disabled")
    same(buttons.stopCommand._simPress(), .noActionableNowPlayingItem, "not offered")
    model.title = "Evening"; await wait { info[MPMediaItemPropertyTitle] as? String == "Evening" }; same(info[MPMediaItemPropertyTitle] as? String, "Evening", "follows the model")
    var radio: MediaSession<Live>? = MediaSession(Live()); same(info[MPMediaItemPropertyTitle] as? String, "Evening", "the first stays")
    try await radio!.requestToBecomeSystemPrimary()
    same(info[MPMediaItemPropertyTitle] as? String, "Wave", "station"); same(info[MPMediaItemPropertyArtist] as? String, "News", "program"); same(info[MPNowPlayingInfoPropertyIsLiveStream] as? Bool, true, "live")
    same(radio!.isSystemPrimary && !session!.isApplicationPrimary, true, "one is the first"); same(buttons.playCommand._simPress(), .noActionableNowPlayingItem, "the other's buttons are gone")
    radio = nil; await wait { info[MPMediaItemPropertyTitle] as? String == "Evening" }; same(info[MPMediaItemPropertyTitle] as? String, "Evening", "back")
    session = nil; await wait { info.isEmpty }; same(info.isEmpty, true, "gone with the session")
    finish("Now Playing")
  }
}
