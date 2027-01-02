// Names from before Swift 4.2. The compiler offers them only to targets that still build as Swift 4, as Apple's do.
import Foundation
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Category.ambient") public var AVAudioSessionCategoryAmbient: AVAudioSession.Category { .ambient }
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Category.soloAmbient") public var AVAudioSessionCategorySoloAmbient: AVAudioSession.Category { .soloAmbient }
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Category.playback") public var AVAudioSessionCategoryPlayback: AVAudioSession.Category { .playback }
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Category.record") public var AVAudioSessionCategoryRecord: AVAudioSession.Category { .record }
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Category.playAndRecord") public var AVAudioSessionCategoryPlayAndRecord: AVAudioSession.Category { .playAndRecord }
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Category.multiRoute") public var AVAudioSessionCategoryMultiRoute: AVAudioSession.Category { .multiRoute }
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Mode.default") public var AVAudioSessionModeDefault: AVAudioSession.Mode { .default }
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Mode.voiceChat") public var AVAudioSessionModeVoiceChat: AVAudioSession.Mode { .voiceChat }
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Mode.videoRecording") public var AVAudioSessionModeVideoRecording: AVAudioSession.Mode { .videoRecording }
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Mode.measurement") public var AVAudioSessionModeMeasurement: AVAudioSession.Mode { .measurement }
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Mode.moviePlayback") public var AVAudioSessionModeMoviePlayback: AVAudioSession.Mode { .moviePlayback }
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Mode.videoChat") public var AVAudioSessionModeVideoChat: AVAudioSession.Mode { .videoChat }
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Mode.spokenAudio") public var AVAudioSessionModeSpokenAudio: AVAudioSession.Mode { .spokenAudio }
// In Objective-C they are the names of today.
#if !canImport(_AVFoundationObjC)
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.CategoryOptions") public typealias AVAudioSessionCategoryOptions = AVAudioSession.CategoryOptions
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.InterruptionType") public typealias AVAudioSessionInterruptionType = AVAudioSession.InterruptionType
#endif
extension NSNotification.Name {
    @available(swift, obsoleted: 4.2, renamed: "AVAudioSession.interruptionNotification") public static var AVAudioSessionInterruption: NSNotification.Name { AVAudioSession.interruptionNotification }
    @available(swift, obsoleted: 4.2, renamed: "AVAudioSession.routeChangeNotification") public static var AVAudioSessionRouteChange: NSNotification.Name { AVAudioSession.routeChangeNotification }
    @available(swift, obsoleted: 4.2, renamed: "AVAudioSession.mediaServicesWereResetNotification") public static var AVAudioSessionMediaServicesWereReset: NSNotification.Name { AVAudioSession.mediaServicesWereResetNotification }
}
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Mode.gameChat") public var AVAudioSessionModeGameChat: AVAudioSession.Mode { .gameChat }
extension AVAudioSession {
    @available(swift, obsoleted: 4.2, renamed: "setCategory(_:mode:options:)") public func setCategory(_ category: Category, with options: CategoryOptions) throws { try setCategory(category, options: options) }
    @available(swift, obsoleted: 4.2, renamed: "setActive(_:options:)") public func setActive(_ active: Bool, with options: SetActiveOptions) throws { try setActive(active, options: options) }
}
