import Foundation
internal import SimSound

// Sound: sessions, the player, and speech, which has no sound yet.

open class AVAudioSession: NSObject, @unchecked Sendable {
  public struct Category: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let ambient = Self(rawValue: "AVAudioSessionCategoryAmbient"), soloAmbient = Self(rawValue: "AVAudioSessionCategorySoloAmbient"), playback = Self(rawValue: "AVAudioSessionCategoryPlayback"), record = Self(rawValue: "AVAudioSessionCategoryRecord"), playAndRecord = Self(rawValue: "AVAudioSessionCategoryPlayAndRecord"), multiRoute = Self(rawValue: "AVAudioSessionCategoryMultiRoute") }
  public struct Mode: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let `default` = Self(rawValue: "AVAudioSessionModeDefault"), voiceChat = Self(rawValue: "AVAudioSessionModeVoiceChat"), videoChat = Self(rawValue: "AVAudioSessionModeVideoChat"), gameChat = Self(rawValue: "AVAudioSessionModeGameChat"), videoRecording = Self(rawValue: "AVAudioSessionModeVideoRecording"), measurement = Self(rawValue: "AVAudioSessionModeMeasurement"), moviePlayback = Self(rawValue: "AVAudioSessionModeMoviePlayback"), spokenAudio = Self(rawValue: "AVAudioSessionModeSpokenAudio"), voicePrompt = Self(rawValue: "AVAudioSessionModeVoicePrompt") }
  public struct CategoryOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let mixWithOthers = Self(rawValue: 1), duckOthers = Self(rawValue: 2), allowBluetooth = Self(rawValue: 4), allowBluetoothHFP = Self(rawValue: 4), defaultToSpeaker = Self(rawValue: 8), interruptSpokenAudioAndMixWithOthers = Self(rawValue: 17), allowBluetoothA2DP = Self(rawValue: 32), allowAirPlay = Self(rawValue: 64), overrideMutedMicrophoneInterruption = Self(rawValue: 128) }
  public struct SetActiveOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let notifyOthersOnDeactivation = Self(rawValue: 1) }
  public enum RecordPermission: UInt, Sendable { case undetermined = 0x756e_6474, denied = 0x6465_6e79, granted = 0x6772_6e74 }
  public enum PortOverride: UInt, Sendable { case none, speaker = 0x7370_6b72 }
  public enum InterruptionType: UInt, Sendable { case ended, began }
  public struct InterruptionOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let shouldResume = Self(rawValue: 1) }
  public enum RouteChangeReason: UInt, Sendable { case unknown, newDeviceAvailable, oldDeviceUnavailable, categoryChange, `override`, wakeFromSleep = 6, noSuitableRouteForCategory, routeConfigurationChange }
  public enum RouteSharingPolicy: UInt, Sendable { case `default`, longFormAudio, independent, longFormVideo }
  public enum SilenceSecondaryAudioHintType: UInt, Sendable { case end, begin }
  public struct Port: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let builtInSpeaker = Self(rawValue: "Speaker"), builtInReceiver = Self(rawValue: "Receiver"), builtInMic = Self(rawValue: "MicrophoneBuiltIn"), headphones = Self(rawValue: "Headphones"), headsetMic = Self(rawValue: "MicrophoneWired"), bluetoothA2DP = Self(rawValue: "BluetoothA2DPOutput"), bluetoothHFP = Self(rawValue: "BluetoothHFP"), bluetoothLE = Self(rawValue: "BluetoothLE"), airPlay = Self(rawValue: "AirPlay"), carAudio = Self(rawValue: "CarAudio"), usbAudio = Self(rawValue: "USBAudio"), HDMI = Self(rawValue: "HDMIOutput") }
  public static let interruptionNotification = Notification.Name("AVAudioSessionInterruptionNotification"), routeChangeNotification = Notification.Name("AVAudioSessionRouteChangeNotification"), mediaServicesWereLostNotification = Notification.Name("AVAudioSessionMediaServicesWereLostNotification"), mediaServicesWereResetNotification = Notification.Name("AVAudioSessionMediaServicesWereResetNotification"), silenceSecondaryAudioHintNotification = Notification.Name("AVAudioSessionSilenceSecondaryAudioHintNotification")
  private static let shared = AVAudioSession()
  open class func sharedInstance() -> AVAudioSession { shared }
  open private(set) var category = Category.soloAmbient, mode = Mode.default, categoryOptions: CategoryOptions = [], routeSharingPolicy = RouteSharingPolicy.default
  open var availableCategories: [Category] { [.ambient, .soloAmbient, .playback, .record, .playAndRecord, .multiRoute] }
  open var availableModes: [Mode] { [.default, .voiceChat, .videoChat, .videoRecording, .measurement, .moviePlayback, .spokenAudio] }
  open func setCategory(_ c: Category) throws { category = c; mode = .default; categoryOptions = [] }
  open func setCategory(_ c: Category, options: CategoryOptions = []) throws { category = c; categoryOptions = options }
  open func setCategory(_ c: Category, mode m: Mode, options: CategoryOptions = []) throws { category = c; mode = m; categoryOptions = options }
  open func setCategory(_ c: Category, mode m: Mode, policy: RouteSharingPolicy, options: CategoryOptions = []) throws { try setCategory(c, mode: m, options: options); routeSharingPolicy = policy }
  open func setMode(_ m: Mode) throws { mode = m }
  open func setActive(_ on: Bool, options: SetActiveOptions = []) throws {}
  open func activate(options: SetActiveOptions = []) async throws -> Bool { true }
  open var isOtherAudioPlaying: Bool { false }
  open var secondaryAudioShouldBeSilencedHint: Bool { false }
  open var outputVolume: Float { 0.5 }
  open var recordPermission: RecordPermission { AVCaptureDevice.authorizationStatus(for: .audio) == .denied ? .denied : .undetermined }
  open func requestRecordPermission(_ h: @escaping @Sendable (Bool) -> Void) { AVCaptureDevice.requestAccess(for: .audio, completionHandler: h) }
  open private(set) var sampleRate = 48000.0
  open var preferredSampleRate = 0.0, preferredIOBufferDuration = 0.0
  open func setPreferredSampleRate(_ r: Double) throws { preferredSampleRate = r }
  open func setPreferredIOBufferDuration(_ d: TimeInterval) throws { preferredIOBufferDuration = d }
  open func setPreferredInput(_ p: AVAudioSessionPortDescription?) throws {}
  open func setPreferredInputNumberOfChannels(_ n: Int) throws {}
  open func setPreferredOutputNumberOfChannels(_ n: Int) throws {}
  open func setAllowHapticsAndSystemSoundsDuringRecording(_ on: Bool) throws {}
  open func overrideOutputAudioPort(_ p: PortOverride) throws {}
  open var ioBufferDuration: TimeInterval { 0.0106 }
  open var inputLatency: TimeInterval { 0 }
  open var outputLatency: TimeInterval { 0 }
  open var inputNumberOfChannels: Int { 0 }
  open var outputNumberOfChannels: Int { 2 }
  open var isInputAvailable: Bool { false }
  open var availableInputs: [AVAudioSessionPortDescription]? { [] }
  open var currentRoute: AVAudioSessionRouteDescription { AVAudioSessionRouteDescription() }
}
open class AVAudioSessionPortDescription: NSObject, @unchecked Sendable { public let portType: AVAudioSession.Port, portName: String, uid: String; init(_ t: AVAudioSession.Port, _ n: String) { portType = t; portName = n; uid = n } }
open class AVAudioSessionRouteDescription: NSObject, @unchecked Sendable { public let inputs: [AVAudioSessionPortDescription] = [], outputs = [AVAudioSessionPortDescription(.builtInSpeaker, "Speaker")] }
public let AVAudioSessionInterruptionTypeKey = "AVAudioSessionInterruptionTypeKey", AVAudioSessionInterruptionOptionKey = "AVAudioSessionInterruptionOptionKey", AVAudioSessionInterruptionReasonKey = "AVAudioSessionInterruptionReasonKey", AVAudioSessionRouteChangeReasonKey = "AVAudioSessionRouteChangeReasonKey", AVAudioSessionRouteChangePreviousRouteKey = "AVAudioSessionRouteChangePreviousRouteKey", AVAudioSessionSilenceSecondaryAudioHintTypeKey = "AVAudioSessionSilenceSecondaryAudioHintTypeKey"
open class AVAudioApplication: NSObject, @unchecked Sendable {
  public enum recordPermission: Int, Sendable { case undetermined, denied, granted }
  private static let one = AVAudioApplication()
  open class var shared: AVAudioApplication { one }
  open var recordPermission: recordPermission { AVCaptureDevice.authorizationStatus(for: .audio) == .denied ? .denied : .undetermined }
  open class func requestRecordPermission() async -> Bool { await AVCaptureDevice.requestAccess(for: .audio) }
  open class func requestRecordPermission(completionHandler h: @escaping @Sendable (Bool) -> Void) { AVCaptureDevice.requestAccess(for: .audio, completionHandler: h) }
}

public let AVFormatIDKey = "AVFormatIDKey", AVSampleRateKey = "AVSampleRateKey", AVNumberOfChannelsKey = "AVNumberOfChannelsKey", AVEncoderAudioQualityKey = "AVEncoderQualityKey", AVEncoderBitRateKey = "AVEncoderBitRateKey", AVLinearPCMBitDepthKey = "AVLinearPCMBitDepthKey", AVLinearPCMIsFloatKey = "AVLinearPCMIsFloatKey", AVLinearPCMIsBigEndianKey = "AVLinearPCMIsBigEndianKey"
public enum AVAudioQuality: Int, Sendable { case min = 0, low = 0x20, medium = 0x40, high = 0x60, max = 0x7f }

public protocol AVAudioPlayerDelegate: NSObjectProtocol {
  func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool)
  func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: (any Error)?)
}
extension AVAudioPlayerDelegate {
  public func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {}
  public func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: (any Error)?) {}
}
open class AVAudioPlayer: NSObject, @unchecked Sendable {
  public let url: URL?, data: Data?, duration: TimeInterval, numberOfChannels: Int, settings: [String: Any], format: AVAudioFormat
  open weak var delegate: (any AVAudioPlayerDelegate)?
  open var volume: Float = 1 { didSet { mix() } }
  open var pan: Float = 0 { didSet { mix() } }
  open var enableRate = false, isMeteringEnabled = false, currentDevice: String?, channelAssignments: [NSNumber]?
  open var numberOfLoops = 0 { didSet { left = numberOfLoops; if isPlaying { at = currentTime; begin() } } }
  open var rate: Float = 1 { willSet { at = currentTime; since = Date() } didSet { if isPlaying, enableRate { begin() } } }
  /// Where it was at a moment, and how often it starts again after that
  private var at = 0.0, since = Date(), left = 0, run = 0, levels = [Float](repeating: 0, count: 4)
  private let sound: OpaquePointer, end: End, copy: URL?
  open private(set) var isPlaying = false
  /// The mixer keeps this instead of the player, which may go at any time.
  private final class End: @unchecked Sendable { weak var player: AVAudioPlayer?; var run = 0 }

  public convenience init(contentsOf url: URL) throws { try self.init(contentsOf: url, fileTypeHint: nil) }
  public convenience init(contentsOf url: URL, fileTypeHint: String?) throws {
    guard url.isFileURL else { throw NSError(domain: NSOSStatusErrorDomain, code: -43) }
    try self.init(url, url: url, data: nil)
  }
  public convenience init(data: Data) throws { try self.init(data: data, fileTypeHint: nil) }
  public convenience init(data: Data, fileTypeHint: String?) throws {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("sound-" + UUID().uuidString)
    try data.write(to: file)
    do { try self.init(file, url: nil, data: data) } catch { try? FileManager.default.removeItem(at: file); throw error }
  }
  private init(_ file: URL, url: URL?, data: Data?) throws {
    guard let info = Media.probe(file), let track = info.tracks.first(where: { $0.kind == .audio }) else { throw NSError(domain: NSOSStatusErrorDomain, code: 1954115647) }  // 'typ?'
    self.url = url; self.data = data; duration = info.duration; numberOfChannels = max(track.channels, 1); copy = url == nil ? file : nil
    settings = [AVSampleRateKey: track.sampleRate, AVNumberOfChannelsKey: max(track.channels, 1)]
    format = AVAudioFormat(standardFormatWithSampleRate: track.sampleRate, channels: UInt32(max(track.channels, 1)))!
    sound = simsound_player_open(file.path); end = End()
    super.init(); end.player = self
    simsound_player_on_end(sound, { context in
      let end = Unmanaged<End>.fromOpaque(context!).takeUnretainedValue(), run = end.run
      DispatchQueue.main.async { end.player?.finished(run) }
    }, Unmanaged.passUnretained(end).toOpaque())
  }
  deinit { simsound_player_close(sound); if let copy { try? FileManager.default.removeItem(at: copy) } }

  private var speed: Double { enableRate ? Double(max(rate, 0.01)) : 1 }
  open var currentTime: TimeInterval {
    get { let t = isPlaying ? at - since.timeIntervalSinceNow * speed : at; return numberOfLoops != 0 && duration > 0 ? t.truncatingRemainder(dividingBy: duration) : min(t, duration) }
    set { at = max(0, min(newValue, duration)); since = Date(); if isPlaying { begin() } }
  }
  open var deviceCurrentTime: TimeInterval { ProcessInfo.processInfo.systemUptime }
  @discardableResult open func prepareToPlay() -> Bool { simsound_player_prepare(sound, at); return true }
  @discardableResult open func play() -> Bool { guard !isPlaying else { return true }; if at >= duration { at = 0 }; isPlaying = true; begin(); return true }
  @discardableResult open func play(atTime t: TimeInterval) -> Bool {
    prepareToPlay(); run += 1; let mine = run
    DispatchQueue.main.asyncAfter(deadline: .now() + max(0, t - deviceCurrentTime)) { [weak self] in if let self, run == mine { play() } }; return true
  }
  open func pause() {
    run += 1; guard isPlaying else { return }
    if left > 0, duration > 0 { left -= min(left, Int((at - since.timeIntervalSinceNow * speed) / duration)) }
    at = currentTime; isPlaying = false; simsound_player_pause(sound)
  }
  open func stop() { pause() }
  open func setVolume(_ v: Float, fadeDuration: TimeInterval) { fade = fadeDuration; volume = v; fade = 0 }
  private var fade = 0.0
  private func mix() { simsound_player_set_volume(sound, volume, pan, fade) }
  private func begin() {
    run += 1; end.run = run; since = Date()
    simsound_player_play(sound, at, speed, Int32(clamping: left))
  }
  private func finished(_ which: Int) {
    guard which == run, isPlaying else { return }
    isPlaying = false; at = 0; left = numberOfLoops
    delegate?.audioPlayerDidFinishPlaying(self, successfully: true)
  }
  /// Average and peak of the left and the right channel, as they were at the last call
  open func updateMeters() {
    var average = [Float](repeating: 0, count: 2), peak = average; simsound_player_levels(sound, &average, &peak); levels = average + peak
  }
  private func power(_ channel: Int, _ first: Int) -> Float { guard isMeteringEnabled, (0..<numberOfChannels).contains(channel), levels[first + min(channel, 1)] > 0 else { return -160 }; return max(-160, 20 * log10f(levels[first + min(channel, 1)])) }
  open func averagePower(forChannel c: Int) -> Float { power(c, 0) }
  open func peakPower(forChannel c: Int) -> Float { power(c, 2) }
}
public protocol AVAudioRecorderDelegate: NSObjectProtocol {
  func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool)
  func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: (any Error)?)
}
extension AVAudioRecorderDelegate {
  public func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {}
  public func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: (any Error)?) {}
}
/// There is no microphone, so recording never starts.
open class AVAudioRecorder: NSObject, @unchecked Sendable {
  public let url: URL, settings: [String: Any]
  open weak var delegate: (any AVAudioRecorderDelegate)?
  open var isMeteringEnabled = false
  public init(url: URL, settings: [String: Any]) throws { self.url = url; self.settings = settings }
  open var isRecording: Bool { false }
  open var currentTime: TimeInterval { 0 }
  @discardableResult open func prepareToRecord() -> Bool { false }
  @discardableResult open func record() -> Bool { false }
  @discardableResult open func record(forDuration d: TimeInterval) -> Bool { false }
  open func pause() {}
  open func stop() {}
  @discardableResult open func deleteRecording() -> Bool { false }
  open func updateMeters() {}
  open func averagePower(forChannel c: Int) -> Float { -160 }
  open func peakPower(forChannel c: Int) -> Float { -160 }
}

// MARK: Speech

public let AVSpeechUtteranceMinimumSpeechRate: Float = 0, AVSpeechUtteranceMaximumSpeechRate: Float = 1, AVSpeechUtteranceDefaultSpeechRate: Float = 0.5
public enum AVSpeechBoundary: Int, Sendable { case immediate, word }
public enum AVSpeechSynthesisVoiceQuality: Int, Sendable { case `default` = 1, enhanced, premium }
open class AVSpeechSynthesisVoice: NSObject, @unchecked Sendable {
  public let language: String
  public init?(language: String?) { self.language = language ?? Self.currentLanguageCode() }
  public init?(identifier: String) { language = String(identifier.split(separator: ".").first { $0.count == 5 && $0.contains("-") } ?? "en-US") }
  open var identifier: String { "com.apple.voice.compact.\(language).Samantha" }
  open var name: String { "Samantha" }
  open var quality: AVSpeechSynthesisVoiceQuality { .default }
  open class func speechVoices() -> [AVSpeechSynthesisVoice] { ["en-US", "en-GB", "de-DE", "es-ES", "fr-FR", "it-IT", "ja-JP", "zh-CN"].compactMap { AVSpeechSynthesisVoice(language: $0) } }
  open class func currentLanguageCode() -> String { Locale.current.identifier.replacingOccurrences(of: "_", with: "-") }
}
open class AVSpeechUtterance: NSObject, @unchecked Sendable {
  public let speechString: String
  open var attributedSpeechString: NSAttributedString { NSAttributedString(string: speechString) }
  open var voice: AVSpeechSynthesisVoice?, rate = AVSpeechUtteranceDefaultSpeechRate, pitchMultiplier: Float = 1, volume: Float = 1, prefersAssistiveTechnologySettings = false, preUtteranceDelay = 0.0, postUtteranceDelay = 0.0
  public init(string: String) { speechString = string }
  public init(attributedString s: NSAttributedString) { speechString = s.string }
}
public protocol AVSpeechSynthesizerDelegate: NSObjectProtocol {
  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance)
  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance)
  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didPause utterance: AVSpeechUtterance)
  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didContinue utterance: AVSpeechUtterance)
  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance)
  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString characterRange: NSRange, utterance: AVSpeechUtterance)
}
extension AVSpeechSynthesizerDelegate {
  public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {}
  public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {}
  public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didPause utterance: AVSpeechUtterance) {}
  public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didContinue utterance: AVSpeechUtterance) {}
  public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {}
  public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString characterRange: NSRange, utterance: AVSpeechUtterance) {}
}
/// Goes through the words at about the speed of speech, silently.
open class AVSpeechSynthesizer: NSObject, @unchecked Sendable {
  open weak var delegate: (any AVSpeechSynthesizerDelegate)?
  open var usesApplicationAudioSession = true, mixToTelephonyUplink = false
  private var queue: [AVSpeechUtterance] = [], words: [NSRange] = [], run = 0
  open private(set) var isSpeaking = false
  open private(set) var isPaused = false
  open func speak(_ u: AVSpeechUtterance) { queue.append(u); if !isSpeaking { isSpeaking = true; begin() } }
  public typealias BufferCallback = @Sendable (AVAudioBuffer) -> Void
  /// There is no voice here, so the sound is silence that lasts as long as the words would. An empty buffer comes last.
  open func write(_ u: AVSpeechUtterance, toBufferCallback callback: @escaping BufferCallback) {
    let format = AVAudioFormat(standardFormatWithSampleRate: 22050, channels: 1)!, rate = Double(max(u.rate, 0.1))
    let words = u.speechString.split(whereSeparator: \.isWhitespace).reduce(0.0) { $0 + (0.1 + 0.05 * Double($1.utf16.count)) * 0.5 / rate }
    var left = Int((u.preUtteranceDelay + words + u.postUtteranceDelay) * format.sampleRate), all: [AVAudioPCMBuffer] = []
    repeat {
      let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096)!, count = min(left, 4096)
      buffer.frameLength = UInt32(count); left -= count; all.append(buffer)
      if count == 0 { break }
    } while true
    nonisolated(unsafe) let made = all
    DispatchQueue.global().async { for one in made { callback(one) } }
  }
  private func begin() {
    guard let u = queue.first else { isSpeaking = false; return }
    let s = u.speechString
    words = s.split(whereSeparator: \.isWhitespace).map { NSRange($0.startIndex..<$0.endIndex, in: s) }
    run += 1; let mine = run
    DispatchQueue.main.asyncAfter(deadline: .now() + u.preUtteranceDelay) { guard self.run == mine else { return }; self.delegate?.speechSynthesizer(self, didStart: u); self.word(mine) }
  }
  private func word(_ mine: Int) {
    guard run == mine, !isPaused, let u = queue.first else { return }
    guard !words.isEmpty else { queue.removeFirst(); if queue.isEmpty { isSpeaking = false }; delegate?.speechSynthesizer(self, didFinish: u); if run == mine, isSpeaking { begin() }; return }
    let r = words.removeFirst()
    delegate?.speechSynthesizer(self, willSpeakRangeOfSpeechString: r, utterance: u)
    DispatchQueue.main.asyncAfter(deadline: .now() + (0.1 + 0.05 * Double(r.length)) * 0.5 / Double(max(u.rate, 0.1))) { self.word(mine) }
  }
  @discardableResult open func stopSpeaking(at b: AVSpeechBoundary) -> Bool {
    guard isSpeaking else { return false }
    let u = queue; queue = []; run += 1; isSpeaking = false; isPaused = false
    for x in u { delegate?.speechSynthesizer(self, didCancel: x) }
    return true
  }
  @discardableResult open func pauseSpeaking(at b: AVSpeechBoundary) -> Bool { guard isSpeaking, !isPaused, let u = queue.first else { return false }; isPaused = true; delegate?.speechSynthesizer(self, didPause: u); return true }
  @discardableResult open func continueSpeaking() -> Bool { guard isPaused, let u = queue.first else { return false }; isPaused = false; delegate?.speechSynthesizer(self, didContinue: u); word(run); return true }
}
