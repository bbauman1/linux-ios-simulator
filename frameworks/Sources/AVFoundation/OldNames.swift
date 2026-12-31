import Foundation

// Names from before Swift 4.2, which only targets that still build as Swift 4 can use.
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Category.ambient") public let AVAudioSessionCategoryAmbient = AVAudioSession.Category.ambient
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Category.soloAmbient") public let AVAudioSessionCategorySoloAmbient = AVAudioSession.Category.soloAmbient
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Category.playback") public let AVAudioSessionCategoryPlayback = AVAudioSession.Category.playback
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Category.record") public let AVAudioSessionCategoryRecord = AVAudioSession.Category.record
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Category.playAndRecord") public let AVAudioSessionCategoryPlayAndRecord = AVAudioSession.Category.playAndRecord
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Category.multiRoute") public let AVAudioSessionCategoryMultiRoute = AVAudioSession.Category.multiRoute
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Mode.default") public let AVAudioSessionModeDefault = AVAudioSession.Mode.default
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Mode.voiceChat") public let AVAudioSessionModeVoiceChat = AVAudioSession.Mode.voiceChat
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Mode.videoChat") public let AVAudioSessionModeVideoChat = AVAudioSession.Mode.videoChat
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Mode.gameChat") public let AVAudioSessionModeGameChat = AVAudioSession.Mode.gameChat
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Mode.videoRecording") public let AVAudioSessionModeVideoRecording = AVAudioSession.Mode.videoRecording
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Mode.measurement") public let AVAudioSessionModeMeasurement = AVAudioSession.Mode.measurement
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Mode.moviePlayback") public let AVAudioSessionModeMoviePlayback = AVAudioSession.Mode.moviePlayback
@available(swift, obsoleted: 4.2, renamed: "AVAudioSession.Mode.spokenAudio") public let AVAudioSessionModeSpokenAudio = AVAudioSession.Mode.spokenAudio
extension Notification.Name { @available(swift, obsoleted: 4.2, renamed: "AVAudioSession.interruptionNotification") public static let AVAudioSessionInterruption = AVAudioSession.interruptionNotification }
extension Notification.Name { @available(swift, obsoleted: 4.2, renamed: "AVAudioSession.routeChangeNotification") public static let AVAudioSessionRouteChange = AVAudioSession.routeChangeNotification }
extension Notification.Name { @available(swift, obsoleted: 4.2, renamed: "AVAudioSession.mediaServicesWereResetNotification") public static let AVAudioSessionMediaServicesWereReset = AVAudioSession.mediaServicesWereResetNotification }
