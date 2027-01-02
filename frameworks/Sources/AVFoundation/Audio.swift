import Foundation
internal import SimSound

// Sound: sessions, the player, and speech, which has no sound yet.

open class AVAudioSession: NSObject, _SIMWatched, @unchecked Sendable {
  public let _watchers = _SIMWatchers()
  /// For addObserver(_:forKeyPath:).
  open func _watchedValue(_ path: String) -> Any? {
    switch path {
    case "category": category.rawValue
    case "mode": mode.rawValue
    case "categoryOptions": categoryOptions.rawValue
    case "outputVolume": outputVolume
    case "otherAudioPlaying", "isOtherAudioPlaying": isOtherAudioPlaying
    case "secondaryAudioShouldBeSilencedHint": secondaryAudioShouldBeSilencedHint
    case "inputAvailable", "isInputAvailable": isInputAvailable
    case "sampleRate": sampleRate
    case "preferredSampleRate": preferredSampleRate
    case "IOBufferDuration": ioBufferDuration
    case "preferredIOBufferDuration": preferredIOBufferDuration
    case "inputNumberOfChannels": inputNumberOfChannels
    case "outputNumberOfChannels": outputNumberOfChannels
    case "currentRoute": currentRoute
    default: nil
    }
  }
  /// The codes of NSErrors in NSOSStatusErrorDomain, most of them four letters
  public enum ErrorCode: Int, Sendable {
    case cannotInterruptOthers = 560557684, cannotStartPlaying = 561015905, cannotStartRecording = 561145187, expiredSession = 561210739, insufficientPriority = 561017449, isBusy = 560030580, missingEntitlement = 1701737535, none = 0, resourceNotAvailable = 561145203, sessionNotActive = 1768841571, siriIsRecording = 1936290409, unspecified = 2003329396, badParam = -50, incompatibleCategory = 560161140, mediaServicesFailed = 1836282486
  }
  public struct Category: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let ambient = Self(rawValue: "AVAudioSessionCategoryAmbient"), soloAmbient = Self(rawValue: "AVAudioSessionCategorySoloAmbient"), playback = Self(rawValue: "AVAudioSessionCategoryPlayback"), record = Self(rawValue: "AVAudioSessionCategoryRecord"), playAndRecord = Self(rawValue: "AVAudioSessionCategoryPlayAndRecord"), multiRoute = Self(rawValue: "AVAudioSessionCategoryMultiRoute") }
  public struct Mode: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let `default` = Self(rawValue: "AVAudioSessionModeDefault"), voiceChat = Self(rawValue: "AVAudioSessionModeVoiceChat"), videoChat = Self(rawValue: "AVAudioSessionModeVideoChat"), gameChat = Self(rawValue: "AVAudioSessionModeGameChat"), videoRecording = Self(rawValue: "AVAudioSessionModeVideoRecording"), measurement = Self(rawValue: "AVAudioSessionModeMeasurement"), moviePlayback = Self(rawValue: "AVAudioSessionModeMoviePlayback"), spokenAudio = Self(rawValue: "AVAudioSessionModeSpokenAudio"), voicePrompt = Self(rawValue: "AVAudioSessionModeVoicePrompt") }
  public struct CategoryOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let mixWithOthers = Self(rawValue: 1), duckOthers = Self(rawValue: 2), allowBluetooth = Self(rawValue: 4), allowBluetoothHFP = Self(rawValue: 4), bluetoothHighQualityRecording = Self(rawValue: 1 << 19), defaultToSpeaker = Self(rawValue: 8), interruptSpokenAudioAndMixWithOthers = Self(rawValue: 17), allowBluetoothA2DP = Self(rawValue: 32), allowAirPlay = Self(rawValue: 64), overrideMutedMicrophoneInterruption = Self(rawValue: 128) }
  public struct SetActiveOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let notifyOthersOnDeactivation = Self(rawValue: 1) }
  public enum RecordPermission: UInt, Sendable { case undetermined = 0x756e_6474, denied = 0x6465_6e79, granted = 0x6772_6e74 }
  public enum PortOverride: UInt, Sendable { case none, speaker = 0x7370_6b72 }
  public enum InterruptionType: UInt, Sendable { case ended, began }
  public enum InterruptionReason: UInt, Sendable { case `default`, appWasSuspended, builtInMicMuted, sceneWasBackgrounded, routeDisconnected }
  public enum RenderingMode: Int, Sendable { case notApplicable, monoStereo, surround, spatialAudio, dolbyAudio, dolbyAtmos }
  public static let renderingModeChangeNotification = Notification.Name("AVAudioSessionRenderingModeChangeNotification"), outputMuteStateChangeNotification = Notification.Name("AVAudioSessionOutputMuteStateChangeNotification")
  open var renderingMode: RenderingMode { .notApplicable }
  /// The host's volume isn't the app's business, so nothing mutes it here.
  open var isOutputMuted: Bool { false }
  public struct InterruptionOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let shouldResume = Self(rawValue: 1) }
  public enum RouteChangeReason: UInt, Sendable { case unknown, newDeviceAvailable, oldDeviceUnavailable, categoryChange, `override`, wakeFromSleep = 6, noSuitableRouteForCategory, routeConfigurationChange }
  public enum RouteSharingPolicy: UInt, Sendable { case `default`, longFormAudio, independent, longFormVideo }
  public enum SilenceSecondaryAudioHintType: UInt, Sendable { case end, begin }
  public struct Port: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let builtInSpeaker = Self(rawValue: "Speaker"), builtInReceiver = Self(rawValue: "Receiver"), builtInMic = Self(rawValue: "MicrophoneBuiltIn"), headphones = Self(rawValue: "Headphones"), headsetMic = Self(rawValue: "MicrophoneWired"), bluetoothA2DP = Self(rawValue: "BluetoothA2DPOutput"), bluetoothHFP = Self(rawValue: "BluetoothHFP"), bluetoothLE = Self(rawValue: "BluetoothLE"), airPlay = Self(rawValue: "AirPlay"), carAudio = Self(rawValue: "CarAudio"), usbAudio = Self(rawValue: "USBAudio"), HDMI = Self(rawValue: "HDMIOutput")
    public static let lineIn = Self(rawValue: "LineIn"), lineOut = Self(rawValue: "LineOut"), displayPort = Self(rawValue: "DisplayPort"), AVB = Self(rawValue: "AVB"), PCI = Self(rawValue: "PCI"), fireWire = Self(rawValue: "FireWire"), thunderbolt = Self(rawValue: "Thunderbolt"), virtual = Self(rawValue: "Virtual") }
  public static let interruptionNotification = Notification.Name("AVAudioSessionInterruptionNotification"), routeChangeNotification = Notification.Name("AVAudioSessionRouteChangeNotification"), mediaServicesWereLostNotification = Notification.Name("AVAudioSessionMediaServicesWereLostNotification"), mediaServicesWereResetNotification = Notification.Name("AVAudioSessionMediaServicesWereResetNotification"), silenceSecondaryAudioHintNotification = Notification.Name("AVAudioSessionSilenceSecondaryAudioHintNotification")
  private static let shared = AVAudioSession()
  open class func sharedInstance() -> AVAudioSession { shared }
  open private(set) var category = Category.soloAmbient, mode = Mode.default, categoryOptions: CategoryOptions = [], routeSharingPolicy = RouteSharingPolicy.default
  open var availableCategories: [Category] { [.ambient, .soloAmbient, .playback, .record, .playAndRecord, .multiRoute] }
  open var availableModes: [Mode] { [.default, .voiceChat, .videoChat, .videoRecording, .measurement, .moviePlayback, .spokenAudio] }
  open func setCategory(_ c: Category) throws { category = c; mode = .default; categoryOptions = []; _watchers.tell() }
  open func setCategory(_ c: Category, options: CategoryOptions = []) throws { category = c; categoryOptions = options; _watchers.tell() }
  open func setCategory(_ c: Category, mode m: Mode, options: CategoryOptions = []) throws { category = c; mode = m; categoryOptions = options; _watchers.tell() }
  open func setCategory(_ c: Category, mode m: Mode, policy: RouteSharingPolicy, options: CategoryOptions = []) throws { try setCategory(c, mode: m, options: options); routeSharingPolicy = policy }
  open func setMode(_ m: Mode) throws { mode = m; _watchers.tell() }
  open func setActive(_ on: Bool, options: SetActiveOptions = []) throws { if on, SoundEvents.onCall { throw SoundEvents.busy } }
  open func activate(options: SetActiveOptions = []) async throws -> Bool { true }
  @preconcurrency open func activate(options: SetActiveOptions = [], completionHandler: @escaping @Sendable (Bool, (any Error)?) -> Void) { DispatchQueue.global().async { completionHandler(true, nil) } }
  open func deactivate(options: SetActiveOptions = []) async throws -> Bool { true }
  @preconcurrency open func deactivate(options: SetActiveOptions = [], completionHandler: @escaping @Sendable (Bool, (any Error)?) -> Void) { DispatchQueue.global().async { completionHandler(true, nil) } }
  open var isOtherAudioPlaying: Bool { false }
  open var secondaryAudioShouldBeSilencedHint: Bool { false }
  open var outputVolume: Float { 0.5 }
  open var recordPermission: RecordPermission { switch AVCaptureDevice.authorizationStatus(for: .audio) { case .authorized: .granted; case .notDetermined: .undetermined; default: .denied } }
  @preconcurrency open func requestRecordPermission(_ h: @escaping @Sendable (Bool) -> Void) { AVCaptureDevice.requestAccess(for: .audio, completionHandler: h) }
  open private(set) var sampleRate = 48000.0
  open var preferredSampleRate = 0.0, preferredIOBufferDuration = 0.0
  open func setPreferredSampleRate(_ r: Double) throws { preferredSampleRate = r; _watchers.tell() }
  open func setPreferredIOBufferDuration(_ d: TimeInterval) throws { preferredIOBufferDuration = d; _watchers.tell() }
  open func setPreferredInput(_ p: AVAudioSessionPortDescription?) throws {}
  /// The microphone has no parts to choose from, as on Apple's simulator.
  open var inputDataSources: [AVAudioSessionDataSourceDescription]? { nil }
  open var inputDataSource: AVAudioSessionDataSourceDescription? { nil }
  open var outputDataSources: [AVAudioSessionDataSourceDescription]? { nil }
  open var outputDataSource: AVAudioSessionDataSourceDescription? { nil }
  open func setInputDataSource(_ dataSource: AVAudioSessionDataSourceDescription?) throws { if dataSource != nil { throw NSError(domain: NSOSStatusErrorDomain, code: -50) } }
  open func setOutputDataSource(_ dataSource: AVAudioSessionDataSourceDescription?) throws { if dataSource != nil { throw NSError(domain: NSOSStatusErrorDomain, code: -50) } }
  open func setPreferredInputNumberOfChannels(_ n: Int) throws {}
  open func setPreferredOutputNumberOfChannels(_ n: Int) throws {}
  open func setAllowHapticsAndSystemSoundsDuringRecording(_ on: Bool) throws {}
  open func overrideOutputAudioPort(_ p: PortOverride) throws {}
  open var ioBufferDuration: TimeInterval { 0.0106 }
  open var inputLatency: TimeInterval { 0 }
  open var outputLatency: TimeInterval { 0 }
  /// Only some categories listen.
  private var listens: Bool { category == .record || category == .playAndRecord || category == .multiRoute }
  private static let microphone = AVAudioSessionPortDescription(.builtInMic, "iPhone Microphone")
  open var inputNumberOfChannels: Int { listens ? 1 : 0 }
  open var outputNumberOfChannels: Int { 2 }
  open var isInputAvailable: Bool { true }
  open var availableInputs: [AVAudioSessionPortDescription]? { [Self.microphone] }
  open var preferredInput: AVAudioSessionPortDescription? { nil }
  open var currentRoute: AVAudioSessionRouteDescription { AVAudioSessionRouteDescription(listens ? [Self.microphone] : []) }
}
open class AVAudioSessionPortDescription: NSObject, @unchecked Sendable { public let portType: AVAudioSession.Port, portName: String, uid: String; init(_ t: AVAudioSession.Port, _ n: String) { portType = t; portName = n; uid = n }
  open var channels: [AVAudioSessionChannelDescription]? { (0..<(portType == .builtInSpeaker ? 2 : 1)).map { .init(portName, uid, $0) } }
  open var hasHardwareVoiceCallProcessing: Bool { false }
  open var isSpatialAudioEnabled: Bool { false }
  open var dataSources: [AVAudioSessionDataSourceDescription]? { nil }
  open var selectedDataSource: AVAudioSessionDataSourceDescription? { nil }
  open var preferredDataSource: AVAudioSessionDataSourceDescription? { nil }
  open func setPreferredDataSource(_ dataSource: AVAudioSessionDataSourceDescription?) throws { if dataSource != nil { throw NSError(domain: NSOSStatusErrorDomain, code: -50) } }
}
open class AVAudioSessionChannelDescription: NSObject, @unchecked Sendable {
  public let channelName: String, owningPortUID: String, channelNumber: Int, channelLabel: AudioChannelLabel
  init(_ port: String, _ uid: String, _ number: Int) { channelName = "\(port) \(number + 1)"; owningPortUID = uid; channelNumber = number + 1; channelLabel = AudioChannelLabel(number + 1) }
}
/// One of a port's parts, such as the microphone at the bottom. No port here has any.
open class AVAudioSessionDataSourceDescription: NSObject, @unchecked Sendable {
  public let dataSourceID: NSNumber, dataSourceName: String
  init(_ id: Int, _ name: String) { dataSourceID = NSNumber(value: id); dataSourceName = name }
  open var location: AVAudioSession.Location? { nil }
  open var orientation: AVAudioSession.Orientation? { nil }
  open var supportedPolarPatterns: [AVAudioSession.PolarPattern]? { nil }
  open var selectedPolarPattern: AVAudioSession.PolarPattern? { nil }
  open var preferredPolarPattern: AVAudioSession.PolarPattern? { nil }
  open func setPreferredPolarPattern(_ pattern: AVAudioSession.PolarPattern?) throws { if pattern != nil { throw NSError(domain: NSOSStatusErrorDomain, code: -50) } }
}
extension AVAudioSession {
  public struct Location: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let upper = Self(rawValue: "Upper"), lower = Self(rawValue: "Lower") }
  public struct Orientation: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let top = Self(rawValue: "Top"), bottom = Self(rawValue: "Bottom"), front = Self(rawValue: "Front"), back = Self(rawValue: "Back"), left = Self(rawValue: "Left"), right = Self(rawValue: "Right") }
  public struct PolarPattern: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public static let omnidirectional = Self(rawValue: "Omnidirectional"), cardioid = Self(rawValue: "Cardioid"), subcardioid = Self(rawValue: "Subcardioid"), stereo = Self(rawValue: "Stereo") }
}
open class AVAudioSessionRouteDescription: NSObject, @unchecked Sendable { public let inputs: [AVAudioSessionPortDescription], outputs = [SoundEvents.hasHeadphones ? AVAudioSessionPortDescription(.headphones, "Headphones") : AVAudioSessionPortDescription(.builtInSpeaker, "Speaker")]; init(_ inputs: [AVAudioSessionPortDescription]) { self.inputs = inputs }; open override func isEqual(_ o: Any?) -> Bool { (o as? AVAudioSessionRouteDescription).map { $0.inputs == inputs && $0.outputs[0].portType == outputs[0].portType } ?? false } }
public let AVAudioSessionInterruptionTypeKey = "AVAudioSessionInterruptionTypeKey", AVAudioSessionInterruptionOptionKey = "AVAudioSessionInterruptionOptionKey", AVAudioSessionInterruptionReasonKey = "AVAudioSessionInterruptionReasonKey", AVAudioSessionRouteChangeReasonKey = "AVAudioSessionRouteChangeReasonKey", AVAudioSessionRouteChangePreviousRouteKey = "AVAudioSessionRouteChangePreviousRouteKey", AVAudioSessionSilenceSecondaryAudioHintTypeKey = "AVAudioSessionSilenceSecondaryAudioHintTypeKey"
open class AVAudioApplication: NSObject, @unchecked Sendable {
  public enum recordPermission: Int, Sendable { case undetermined = 1970168948, denied = 1684369017, granted = 1735552628 }
  private static let one = AVAudioApplication()
  open class var shared: AVAudioApplication { one }
  open var recordPermission: recordPermission { switch AVCaptureDevice.authorizationStatus(for: .audio) { case .authorized: .granted; case .notDetermined: .undetermined; default: .denied } }
  /// Kept, but the input goes on: apps mute by what their handler does.
  open private(set) var isInputMuted = false
  open func setInputMuted(_ on: Bool) throws { isInputMuted = on; NotificationCenter.default.post(name: Self.inputMuteStateChangeNotification, object: self, userInfo: [Self.muteStateKey: on]) }
  public static let inputMuteStateChangeNotification = Notification.Name("AVAudioApplicationInputMuteStateChangeNotification"), muteStateKey = "AVAudioApplicationMuteStateKey"
  open class func requestRecordPermission() async -> Bool { await AVCaptureDevice.requestAccess(for: .audio) }
  @preconcurrency open class func requestRecordPermission(completionHandler h: @escaping @Sendable (Bool) -> Void) { AVCaptureDevice.requestAccess(for: .audio, completionHandler: h) }
}

public let AVChannelLayoutKey = "AVChannelLayoutKey", AVEncoderBitRateStrategyKey = "AVEncoderBitRateStrategyKey", AVEncoderAudioQualityForVBRKey = "AVEncoderQualityForVBRKey", AVEncoderBitDepthHintKey = "AVEncoderBitDepthHintKey", AVEncoderBitRatePerChannelKey = "AVEncoderBitRatePerChannelKey"
public let AVSampleRateConverterAlgorithmKey = "AVSampleRateConverterAlgorithmKey", AVSampleRateConverterAudioQualityKey = "AVSampleRateConverterQualityKey", AVAudioBitRateStrategy_Constant = "AVAudioBitRateStrategy_Constant", AVAudioBitRateStrategy_LongTermAverage = "AVAudioBitRateStrategy_LongTermAverage"
public let AVAudioBitRateStrategy_VariableConstrained = "AVAudioBitRateStrategy_VariableConstrained", AVAudioBitRateStrategy_Variable = "AVAudioBitRateStrategy_Variable"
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
  public var url: URL? { opened.url }
  public var data: Data? { opened.data }
  public var duration: TimeInterval { opened.duration }
  public var numberOfChannels: Int { opened.numberOfChannels }
  public var settings: [String: Any] { opened.settings }
  public var format: AVAudioFormat { opened.format }
  open weak var delegate: (any AVAudioPlayerDelegate)?
  open var volume: Float = 1 { didSet { mix() } }
  open var pan: Float = 0 { didSet { mix() } }
  open var enableRate = false, isMeteringEnabled = false, currentDevice: String?, channelAssignments: [NSNumber]?
  open var numberOfLoops = 0 { didSet { left = numberOfLoops; if isPlaying { at = currentTime; begin() } } }
  open var rate: Float = 1 { willSet { at = currentTime; since = Date() } didSet { if isPlaying, enableRate { begin() } } }
  /// Where it was at a moment, and how often it starts again after that
  private var at = 0.0, since = Date(), left = 0, run = 0, levels = [Float](repeating: 0, count: 4)
  private let opened: Opened
  private var sound: OpaquePointer { opened.sound }
  private var end: End { opened.end }
  open private(set) var isPlaying = false
  /// The mixer keeps this instead of the player, which may go at any time.
  private final class End: @unchecked Sendable { weak var player: AVAudioPlayer?; var run = 0 }

  /// The file, its facts and its place in the mixer. It is one object, so that each initializer of the player is short enough to be a designated one: an app's
  /// subclass then has them all.
  private final class Opened {
    let url: URL?, data: Data?, duration: TimeInterval, numberOfChannels: Int, settings: [String: Any], format: AVAudioFormat, sound: OpaquePointer, end = End(), copy: SoundInMemory?
    convenience init(_ url: URL) throws {
      guard url.isFileURL else { throw NSError(domain: NSOSStatusErrorDomain, code: -43) }
      try self.init(url, url: url, data: nil, nil)
    }
    convenience init(_ data: Data) throws {
      guard let copy = SoundInMemory.of(data) else { throw NSError(domain: NSOSStatusErrorDomain, code: 1954115647) }  // 'typ?'
      try self.init(copy.url, url: nil, data: data, copy)
    }
    private init(_ file: URL, url: URL?, data: Data?, _ copy: SoundInMemory?) throws {
      guard let info = Media.sound(file), let track = info.tracks.first(where: { $0.kind == .audio }) else { throw NSError(domain: NSOSStatusErrorDomain, code: 1954115647) }  // 'typ?'
      self.url = url; self.data = data; duration = info.duration; numberOfChannels = max(track.channels, 1); self.copy = copy
      settings = [AVSampleRateKey: track.sampleRate, AVNumberOfChannelsKey: max(track.channels, 1)]
      format = AVAudioFormat(plain: track.sampleRate, track.channels)
      sound = simsound_player_open(file.path)
    }
    deinit { simsound_player_close(sound) }
  }
  /// A player without a sound, which apps keep until they have one.
  public override init() {
    func number(_ v: UInt32, _ bytes: Int = 4) -> Data { withUnsafeBytes(of: v.littleEndian) { Data($0.prefix(bytes)) } }
    let form = number(16) + number(1, 2) + number(1, 2) + number(8000) + number(16000) + number(2, 2) + number(16, 2)
    opened = try! Opened(Data("RIFF".utf8) + number(40) + Data("WAVEfmt ".utf8) + form + Data("data".utf8) + number(4) + number(0))
    super.init(); listen()
  }
  public init(contentsOf url: URL) throws { opened = try Opened(url); super.init(); listen() }
  public init(contentsOf url: URL, fileTypeHint: String?) throws { opened = try Opened(url); super.init(); listen() }
  public init(data: Data) throws { opened = try Opened(data); super.init(); listen() }
  public init(data: Data, fileTypeHint: String?) throws { opened = try Opened(data); super.init(); listen() }
  private func listen() {
    end.player = self
    simsound_player_on_end(sound, { context in
      let end = Unmanaged<End>.fromOpaque(context!).takeUnretainedValue(), run = end.run
      DispatchQueue.main.async { end.player?.finished(run) }
    }, Unmanaged.passUnretained(end).toOpaque())
  }

  private var speed: Double { enableRate ? Double(max(rate, 0.01)) : 1 }
  open var currentTime: TimeInterval {
    get { let t = isPlaying ? at - since.timeIntervalSinceNow * speed : at; return numberOfLoops != 0 && duration > 0 ? t.truncatingRemainder(dividingBy: duration) : min(t, duration) }
    set { at = max(0, min(newValue, duration)); since = Date(); if isPlaying { begin() } }
  }
  open var deviceCurrentTime: TimeInterval { ProcessInfo.processInfo.systemUptime }
  @discardableResult open func prepareToPlay() -> Bool { simsound_player_prepare(sound, at); return true }
  @discardableResult open func play() -> Bool { guard !isPlaying else { return true }; if SoundEvents.onCall { return false }; SoundEvents.join(self); if at >= duration { at = 0 }; isPlaying = true; begin(); return true }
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

// MARK: Speech

public let AVSpeechUtteranceMinimumSpeechRate: Float = 0, AVSpeechUtteranceMaximumSpeechRate: Float = 1, AVSpeechUtteranceDefaultSpeechRate: Float = 0.5
public enum AVSpeechBoundary: Int, Sendable { case immediate, word }
public enum AVSpeechSynthesisVoiceQuality: Int, Sendable { case `default` = 1, enhanced, premium }
public enum AVSpeechSynthesisVoiceGender: Int, Sendable { case unspecified, male, female }
open class AVSpeechSynthesisVoice: NSObject, @unchecked Sendable {
  public let language: String
  public init?(language: String?) { self.language = language ?? Self.currentLanguageCode() }
  public init?(identifier: String) { language = String(identifier.split(separator: ".").first { $0.count == 5 && $0.contains("-") } ?? "en-US") }
  open var identifier: String { "com.apple.voice.compact.\(language).Samantha" }
  open var name: String { "Samantha" }
  open var quality: AVSpeechSynthesisVoiceQuality { .default }
  open var gender: AVSpeechSynthesisVoiceGender { .female }
  open class func speechVoices() -> [AVSpeechSynthesisVoice] { ["en-US", "en-GB", "de-DE", "es-ES", "fr-FR", "it-IT", "ja-JP", "zh-CN"].compactMap { AVSpeechSynthesisVoice(language: $0) } }
  open class func currentLanguageCode() -> String { Locale.current.identifier.replacingOccurrences(of: "_", with: "-") }
}
open class AVSpeechUtterance: NSObject, @unchecked Sendable {
  public let speechString: String
  open var attributedSpeechString: NSAttributedString { NSAttributedString(string: speechString) }
  open var voice: AVSpeechSynthesisVoice?, rate = AVSpeechUtteranceDefaultSpeechRate, pitchMultiplier: Float = 1, volume: Float = 1, prefersAssistiveTechnologySettings = false, preUtteranceDelay = 0.0, postUtteranceDelay = 0.0
  public init(string: String) { speechString = string }
  public init(attributedString s: NSAttributedString) { speechString = s.string }
  /// Text with speech markup (SSML), or nil if that isn't well formed. What it says is spoken. Of the markup, the rate and pitch of a
  /// `prosody` around all of the text count, `sub` says its alias, and `break` and the ends of sentences and paragraphs pause.
  public init?(ssmlRepresentation string: String) {
    guard let marked = SpokenMarkup(string) else { return nil }
    speechString = marked.text; super.init()
    rate = AVSpeechUtteranceDefaultSpeechRate * marked.rate; pitchMultiplier = marked.pitch
  }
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
