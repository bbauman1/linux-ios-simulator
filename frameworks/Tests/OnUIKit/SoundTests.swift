import AVFoundation
import AudioToolbox
import SceneKit
import SpriteKit
import MediaToolbox
import WebKit

/// Moves the simulator's clock.
let clock = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self)

final class Ends: NSObject, AVAudioPlayerDelegate {
  var ended: [Bool] = []
  func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) { ended.append(flag) }
}

/// Watches the old way, by the names of properties.
final class Watcher: NSObject {
  var seen: [String: [Any]] = [:]
  override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
    if let keyPath, let new = change?[.newKey] { seen[keyPath, default: []].append(new) }
  }
}

@main struct SoundTests {
  @MainActor static func main() {
    let ear = Ear(), a = Ear.file("a.wav", 500, 0.5), b = Ear.file("b.wav", 800, 3), c = Ear.file("c.wav", 1300, 0.4)
    let first = Ear.now; var frames = 0.0
    /// Does something, lets time pass, and gives back what was heard meanwhile.
    func hear(_ seconds: Double, _ what: () -> Void = {}) -> Ear.Heard {
      let start = Ear.now; what()
      // One frame of the simulator's clock for each sixtieth of a second that went by, or films would jump to keep up with it.
      while Ear.now < start + Int64(seconds * 1e9) { while frames / 60 < Double(Ear.now - first) / 1e9 { clock(1.0 / 60); frames += 1 }; RunLoop.main.run(until: Date(timeIntervalSinceNow: 1.0 / 120)) }
      let end = Ear.now; usleep(80_000); return ear.heard(start, end)
    }
    func near(_ a: Double, _ b: Double, _ by: Double, _ what: String, line: Int = #line) { check(abs(a - b) <= by, "\(what): \(a), not \(b)", line: line) }

    // AVAudioPlayer
    let ends = Ends(), player = try! AVAudioPlayer(contentsOf: a); player.delegate = ends; near(player.duration, 0.5, 0.01, "length")
    var heard = hear(0.9) { check(player.prepareToPlay() && player.play(), "plays") }
    near(heard.seconds, 0.5, 0.06, "the whole file"); check(heard.tone(500) > 0.2, "its tone"); same(ends.ended, [true], "end"); check(!player.isPlaying, "stopped")
    player.numberOfLoops = 1; heard = hear(1.3) { player.play() }; near(heard.seconds, 1, 0.06, "twice"); same(ends.ended.count, 2, "one end")
    let long = try! AVAudioPlayer(contentsOf: b); long.volume = 0.5; long.pan = -1; long.isMeteringEnabled = true
    heard = hear(0.5) { long.play() }; near(heard.tone(800, from: 0.2), 0.25, 0.03, "half as loud"); check(heard.tone(800, right: true, from: 0.2) < 0.01, "only on the left")
    long.updateMeters(); near(Double(long.peakPower(forChannel: 0)), -6, 7, "level")
    near(long.currentTime, 0.5, 0.15, "place"); heard = hear(0.3) { long.pause() }; near(heard.seconds, 0, 0.06, "paused")
    long.pan = 0; heard = hear(0.4) { long.play() }; check(long.currentTime > 0.7 && heard.tone(800, right: true, from: 0.1) > 0.1, "goes on"); long.stop()

    // Many players of one sound that is in memory, as games make them
    func files() -> Set<String> { Set(try! FileManager.default.contentsOfDirectory(atPath: NSTemporaryDirectory()).filter { $0.hasPrefix("sound-") }) }
    let before = files(), effect = try! Data(contentsOf: c), began = Date(), pool = (0..<10).map { _ in try! AVAudioPlayer(data: Data(effect)) }, took = -began.timeIntervalSinceNow
    check(took < 0.3, "ten players after \(took) s"); check(pool.allSatisfy { abs($0.duration - 0.4) < 0.01 && $0.data == effect && $0.url == nil }, "all alike")
    heard = hear(0.8) { pool[0].play(); pool[9].play() }; near(heard.seconds, 0.4, 0.06, "from memory"); check(heard.tone(1300) > 0.3, "two at once")
    class Fading: AVAudioPlayer { private var isFading = false; convenience init(named url: URL) throws { try self.init(contentsOf: url, fileTypeHint: nil) } }
    check((try? Fading(named: a))?.duration == player.duration && (try? Fading(data: Data(contentsOf: a))) != nil && (try? Fading(contentsOf: URL(fileURLWithPath: "/nothing"))) == nil, "a subclass has the initializers")
    let other = try! AVAudioPlayer(data: Data(contentsOf: a)); near(other.duration, 0.5, 0.01, "another sound"); heard = hear(0.8) { other.play() }; check(heard.tone(500) > 0.2 && heard.tone(1300) < 0.01, "not the one before")
    check(files().isSubset(of: before), "no files left"); check(ear.played.contains("sound without a name"), "its name in the list")
    for nothing in [Data(), Data("no sound at all".utf8), Data(count: 5000)] { check((try? AVAudioPlayer(data: nothing)) == nil, "not a sound") }
    // Lengths that are read from headers are those that ffprobe finds.
    let folder = c.deletingLastPathComponent()
    func made(_ name: String, _ options: [String]) -> URL {
      let to = folder.appendingPathComponent(name), p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/env"); p.arguments = ["ffmpeg", "-v", "error", "-nostdin", "-y", "-i", b.path] + options + [to.path]; try! p.run(); p.waitUntilExit(); return to
    }
    for (name, channels, rate, options) in [("one.mp3", 1, 44100.0, ["-ac", "1", "-ar", "44100"]), ("tags.mp3", 2, 48000, ["-ac", "2", "-ar", "48000", "-b:a", "96k", "-metadata", "title=Tone"]), ("slow.mp3", 1, 22050, ["-ac", "1", "-ar", "22050"]),
                                      ("bare.mp3", 2, 44100, ["-ac", "2", "-ar", "44100", "-write_xing", "0", "-write_id3v1", "1"]), ("changing.mp3", 1, 44100, ["-ac", "1", "-ar", "44100", "-q:a", "4"]), ("one.m4a", 1, 44100, ["-ac", "1", "-ar", "44100"]),
                                      ("front.m4a", 2, 48000, ["-ac", "2", "-ar", "48000", "-movflags", "+faststart"]), ("slow.m4a", 1, 22050, ["-ac", "1", "-ar", "22050"]), ("pieces.m4a", 1, 44100, ["-ac", "1", "-ar", "44100", "-movflags", "+frag_keyframe+empty_moov"]),
                                      ("lossless.m4a", 2, 44100, ["-ac", "2", "-ar", "44100", "-c:a", "alac"]), ("bare.aac", 1, 44100, ["-ac", "1", "-ar", "44100"])] {
      let file = made(name, options), start = Date(), one = try! AVAudioPlayer(contentsOf: file), time = -start.timeIntervalSinceNow
      print(name, one.duration, "after", time); near(one.duration, 3, 0.09, name); same(one.numberOfChannels, channels, name + " channels"); same(one.format.sampleRate, rate, name + " rate")
    }

    // System sounds
    var id = SystemSoundID(0), done = 0; same(AudioServicesCreateSystemSoundID(c as CFURL, &id), 0, "made")
    heard = hear(0.8) { AudioServicesPlaySystemSoundWithCompletion(id) { DispatchQueue.main.async { done += 1 } } }; near(heard.seconds, 0.4, 0.06, "sound"); check(heard.tone(1300) > 0.15, "tone"); same(done, 1, "told")
    heard = hear(0.5) { AudioServicesPlaySystemSound(1104) }; check(heard.seconds > 0.01, "a key's tick")

    // Speech
    final class Talk: NSObject, AVSpeechSynthesizerDelegate { var words: [NSRange] = [], ends = 0
      func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish u: AVSpeechUtterance) { ends += 1 }
      func speechSynthesizer(_ s: AVSpeechSynthesizer, willSpeakRangeOfSpeechString r: NSRange, utterance: AVSpeechUtterance) { words.append(r) }
    }
    let talk = Talk(), person = AVSpeechSynthesizer(); person.delegate = talk
    heard = hear(2.2) { person.speak(AVSpeechUtterance(string: "Hello from the app")) }; check(heard.seconds > 0.7 && heard.seconds < 2, "speaks: \(heard.seconds)"); same(talk.words.count, 4, "words"); same(talk.ends, 1, "said it")
    heard = hear(1.5) { person.speak(AVSpeechUtterance(string: "你好")) }; same(heard.seconds, 0, "no voice for it"); same(talk.ends, 2, "but goes on")
    heard = hear(1) { let fast = AVSpeechUtterance(string: "One two three four five six seven"); fast.rate = 0.6; fast.pitchMultiplier = 1.3; person.speak(fast) }; check(heard.seconds > 0.3, "faster and higher")
    heard = hear(0.4) { person.pauseSpeaking(at: .immediate) }; check(heard.seconds < 0.05 && person.isPaused, "holds its breath"); heard = hear(0.4) { person.continueSpeaking() }; check(heard.seconds > 0.1, "goes on"); heard = hear(0.3) { person.stopSpeaking(at: .immediate) }; check(heard.seconds < 0.05 && !person.isSpeaking, "stops")
    let marked = AVSpeechUtterance(ssmlRepresentation: "<speak>One <sub alias=\"two\">2</sub> &amp; <break time=\"1s\"/>three</speak>"); check(marked != nil && !marked!.speechString.contains("<"), "speaks marked text"); check(AVSpeechUtterance(ssmlRepresentation: "<speak>open") == nil, "but not broken marks")

    // AVPlayer
    let item = AVPlayerItem(url: b), film = AVPlayer(playerItem: item)
    let watcher = Watcher(), ofItem = [#keyPath(AVPlayerItem.status), #keyPath(AVPlayerItem.isPlaybackLikelyToKeepUp), "playbackBufferEmpty", "duration", "loadedTimeRanges"], ofPlayer = ["rate", "timeControlStatus", "currentItem.status"]
    for name in ofItem { item.addObserver(watcher, forKeyPath: name, options: [.old, .new], context: nil) }
    for name in ofPlayer { film.addObserver(watcher, forKeyPath: name, options: [.new], context: nil) }
    let picture = AVPlayerLayer(player: film); picture.addObserver(watcher, forKeyPath: "readyForDisplay", options: [.initial, .new], context: nil)
    heard = hear(1.2) { film.play() }; check(heard.tone(800, from: 0.7) > 0.4, "AVPlayer")
    same(watcher.seen["status"] as? [Int], [AVPlayerItem.Status.readyToPlay.rawValue], "status by name"); same(watcher.seen["currentItem.status"] as? [Int], [1], "the current item's status")
    same(watcher.seen[ofItem[1]] as? [Bool], [true], "can keep up"); same(watcher.seen["playbackBufferEmpty"] as? [Bool], [false], "a name in Objective-C")
    near((watcher.seen["duration"]?.last as? NSValue)?.timeValue.seconds ?? 0, 3, 0.05, "a time by name"); same((watcher.seen["loadedTimeRanges"]?.last as? [NSValue])?.count, 1, "ranges by name")
    same((watcher.seen["rate"] as? [NSNumber])?.map(\.floatValue) ?? watcher.seen["rate"] as? [Float], [1], "rate by name"); same(watcher.seen["timeControlStatus"]?.last as? Int, AVPlayer.TimeControlStatus.playing.rawValue, "playing, by name")
    for name in ofItem { item.removeObserver(watcher, forKeyPath: name) }; for name in ofPlayer { film.removeObserver(watcher, forKeyPath: name) }; picture.removeObserver(watcher, forKeyPath: "readyForDisplay")
    heard = hear(0.4) { film.isMuted = true }; check(heard.tone(800, from: 0.1) < 0.01, "muted")
    heard = hear(0.4) { film.isMuted = false; film.volume = 0.5 }; near(heard.tone(800, from: 0.1), 0.25, 0.03, "volume")
    heard = hear(0.4) { film.pause() }; check(heard.tone(800, from: 0.1) < 0.01, "paused film")

    // A tap: the app's own code in the way of a film's sound. This one turns the left side down, and the right side off.
    final class Seen: @unchecked Sendable { var calls: [String] = [], frames = 0, starts = 0, loudest: Float = 0, last = 0.0 }
    let seen = Seen(), tapped = AVPlayerItem(url: b), second = AVPlayer(playerItem: tapped)
    do {
      var callbacks = MTAudioProcessingTapCallbacks(version: kMTAudioProcessingTapCallbacksVersion_0, clientInfo: Unmanaged.passUnretained(seen).toOpaque(), init: { _, info, storage in storage.pointee = info; Unmanaged<Seen>.fromOpaque(info!).takeUnretainedValue().calls.append("init") },
        finalize: { Unmanaged<Seen>.fromOpaque(MTAudioProcessingTapGetStorage($0)).takeUnretainedValue().calls.append("finalize") }, prepare: { tap, most, format in let s = Unmanaged<Seen>.fromOpaque(MTAudioProcessingTapGetStorage(tap)).takeUnretainedValue(); s.calls.append("prepare \(most >= 480) \(format.pointee.mChannelsPerFrame) \(format.pointee.mSampleRate)") },
        unprepare: { Unmanaged<Seen>.fromOpaque(MTAudioProcessingTapGetStorage($0)).takeUnretainedValue().calls.append("unprepare") }, process: { tap, frames, _, list, made, out in
          let s = Unmanaged<Seen>.fromOpaque(MTAudioProcessingTapGetStorage(tap)).takeUnretainedValue(); var range = CMTimeRange()
          guard MTAudioProcessingTapGetSourceAudio(tap, frames, list, out, &range, made) == noErr else { return }
          s.frames += made.pointee; s.last = range.end.seconds; if out.pointee & kMTAudioProcessingTapFlag_StartOfStream != 0 { s.starts += 1 }
          for (c, buffer) in UnsafeMutableAudioBufferListPointer(list).enumerated() { let all = buffer.mData!.assumingMemoryBound(to: Float.self); for i in 0..<made.pointee { s.loudest = max(s.loudest, abs(all[i])); all[i] *= c == 0 ? 0.5 : 0 } }
        })
      var tap: MTAudioProcessingTap?; same(MTAudioProcessingTapCreate(kCFAllocatorDefault, &callbacks, kMTAudioProcessingTapCreationFlag_PostEffects, &tap), noErr, "made")
      let parameters = AVMutableAudioMixInputParameters(track: tapped.asset.tracks(withMediaType: .audio).first), mix = AVMutableAudioMix(); parameters.audioTapProcessor = tap; mix.inputParameters = [parameters]; tapped.audioMix = mix
    }
    second.volume = 0.5; heard = hear(1.2) { second.play() }
    near(heard.tone(800, from: 0.7), 0.125, 0.02, "a quarter as loud"); check(heard.tone(800, right: true, from: 0.7) < 0.001, "one side only"); near(Double(seen.loudest), 0.5, 0.02, "before the volume"); check(seen.starts == 1 && seen.frames > 20000, "\(seen.starts) starts, \(seen.frames) frames"); near(seen.last, second.currentTime().seconds, 0.2, "its place")
    second.pause(); tapped.audioMix = nil; heard = hear(0.8) { second.play() }; near(heard.tone(800, right: true, from: 0.4), 0.25, 0.03, "without it"); second.pause(); second.replaceCurrentItem(with: nil); _ = hear(0.1); same(seen.calls, ["init", "prepare true 2 48000.0", "unprepare", "finalize"], "calls")

    // A phone call, and headphones
    let event = unsafeBitCast(dlsym(nil, "tapsim_sound_event"), to: (@convention(c) (UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?).self), session = AVAudioSession.sharedInstance()
    func happen(_ name: String) -> String? { event(name).map { text in defer { free(text) }; return String(cString: text) } }
    var types: [UInt] = [], resume = false, reasons: [UInt] = [], routes: [AVAudioSession.Port] = []; let engine = AVAudioEngine(), tone = AVAudioPlayerNode()
    let tokens = [NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: session, queue: nil) { types.append($0.userInfo![AVAudioSessionInterruptionTypeKey] as! UInt); resume = ($0.userInfo![AVAudioSessionInterruptionOptionKey] as? UInt).map { AVAudioSession.InterruptionOptions(rawValue: $0).contains(.shouldResume) } ?? false; check(Thread.isMainThread, "on the main thread") },
                  NotificationCenter.default.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { reasons.append($0.userInfo![AVAudioSessionRouteChangeReasonKey] as! UInt); routes.append(($0.userInfo![AVAudioSessionRouteChangePreviousRouteKey] as! AVAudioSessionRouteDescription).outputs[0].portType) }]
    engine.attach(tone); engine.connect(tone, to: engine.mainMixerNode, format: nil); try! engine.start(); long.currentTime = 0; long.volume = 1; long.play(); film.seek(to: .zero); film.isMuted = false; film.volume = 1; film.play(); _ = hear(0.3)
    heard = hear(0.5) { same(happen("call_start"), nil, "somebody calls") }; check(heard.tone(800, from: 0.1) < 0.001, "silence")
    check(!long.isPlaying && film.rate == 0 && !engine.isRunning, "all paused"); same(types, [1], "began"); check(!resume, "not yet"); let place = long.currentTime; check(place > 0.2, "where it was")
    check(!long.play() && (try? engine.start()) == nil && (try? session.setActive(true)) == nil, "not during a call"); film.play(); same(film.rate, 0, "nor a film"); check(happen("call_start") != nil, "one call at a time")
    func answer(_ ask: (@escaping @Sendable (Bool, (any Error)?) -> Void) -> Void) -> Bool { let done = DispatchSemaphore(value: 0); nonisolated(unsafe) var worked = false; ask { worked = $0 && $1 == nil; done.signal() }; done.wait(); return worked }
    check(!answer { session.activate(completionHandler: $0) }, "nor with an answer later"); check(answer { session.deactivate(options: .notifyOthersOnDeactivation, completionHandler: $0) }, "off")
    heard = hear(0.4) { same(happen("call_end"), nil, "over") }; same(types, [1, 0], "ended"); check(resume, "may go on"); check(heard.seconds < 0.01, "but the app has to do it")
    check((try? session.setActive(true)) != nil && (try? engine.start()) != nil, "active again"); near(long.currentTime, place, 0.001, "from where it was"); heard = hear(0.4) { long.play() }; check(heard.tone(800, from: 0.1) > 0.4, "heard again"); check(happen("call_end") != nil, "no call")
    film.play(); same(session.currentRoute.outputs[0].portType, .builtInSpeaker, "speaker"); check(happen("headphones_out") != nil, "none in")
    _ = hear(0.2) { same(happen("headphones_in"), nil, "in") }; same(session.currentRoute.outputs[0].portType, .headphones, "headphones"); check(film.rate == 1 && long.isPlaying, "all go on")
    _ = hear(0.2) { same(happen("headphones_out"), nil, "out") }; same(session.currentRoute.outputs[0].portType, .builtInSpeaker, "speaker again"); check(film.rate == 0 && long.isPlaying, "the film stops"); same(reasons, [1, 2], "reasons"); same(routes, [.builtInSpeaker, .headphones], "before")
    check(happen("earthquake") != nil, "no such thing"); tokens.forEach(NotificationCenter.default.removeObserver); engine.stop(); long.stop()

    // SpriteKit
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 200, height: 400)), view = SKView(frame: window.bounds); window.addSubview(view); window.isHidden = false
    let scene = SKScene(size: CGSize(width: 100, height: 200)); view.presentScene(scene); var after = 0
    heard = hear(0.9) { scene.run(.sequence([.playSoundFileNamed(c.path, waitForCompletion: true), .run { after += 1 }])) }
    near(heard.seconds, 0.4, 0.06, "action"); same(after, 1, "waited")
    let music = SKAudioNode(url: a); heard = hear(1.5) { scene.addChild(music) }; check(heard.tone(500, from: 0.3, to: 1.3) > 0.35, "music repeats")
    heard = hear(0.6) { music.run(.changeVolume(to: 0.2, duration: 0)) }; near(heard.tone(500, from: 0.2), 0.1, 0.03, "quieter")
    heard = hear(0.6) { view.isPaused = true }; check(heard.tone(500, from: 0.3) < 0.01, "scene stands still")
    heard = hear(0.6) { view.isPaused = false }; check(heard.tone(500, from: 0.3) > 0.05, "and runs again")
    heard = hear(0.6) { music.run(.stop()) }; check(heard.tone(500, from: 0.3) < 0.01, "stopped"); view.presentScene(nil)

    // SceneKit
    let node = SCNNode(), source = SCNAudioSource(url: c)!; source.volume = 0.5; source.load(); var over = 0
    let voice = SCNAudioPlayer(source: source); voice.didFinishPlayback = { over += 1 }
    heard = hear(0.8) { node.addAudioPlayer(voice); same(node.audioPlayers.count, 1, "one player") }
    near(heard.tone(1300, to: 0.4), 0.25, 0.06, "SceneKit"); same(over, 1, "over"); same(node.audioPlayers.count, 0, "gone")
    source.loops = true; heard = hear(1) { node.addAudioPlayer(SCNAudioPlayer(source: source)) }; check(heard.tone(1300, from: 0.5) > 0.2, "repeats")
    heard = hear(0.3) { node.removeAllAudioPlayers() }; check(heard.tone(1300, from: 0.1) < 0.01, "removed")
    // A web page
    let page = WKWebView(frame: window.bounds); window.addSubview(page); page.loadHTMLString("<p>Tone</p>", baseURL: nil); _ = hear(1.5)
    heard = hear(3) { page.evaluateJavaScript("const c = new AudioContext(), o = c.createOscillator(), g = c.createGain(); g.gain.value = 0.5; o.frequency.value = 600; o.connect(g); g.connect(c.destination); o.start(); 1") { _, _ in } }
    let sounding = heard.left.firstIndex { abs($0) > 0.01 }.map { Double($0) / 48000 } ?? 3; check(sounding < 2, "a page is heard, after \(sounding) s"); near(heard.tone(600, from: sounding + 0.2, to: sounding + 0.7), 0.5, 0.03, "without gaps")
    finish("Sound")
  }
}
