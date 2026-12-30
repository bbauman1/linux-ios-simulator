import AVFoundation
import AudioToolbox
import SceneKit
import SpriteKit
import WebKit

/// Moves the simulator's clock.
let clock = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self)

final class Ends: NSObject, AVAudioPlayerDelegate {
  var ended: [Bool] = []
  func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) { ended.append(flag) }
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

    // AVPlayer
    let item = AVPlayerItem(url: b), film = AVPlayer(playerItem: item)
    heard = hear(1.2) { film.play() }; check(heard.tone(800, from: 0.7) > 0.4, "AVPlayer")
    heard = hear(0.4) { film.isMuted = true }; check(heard.tone(800, from: 0.1) < 0.01, "muted")
    heard = hear(0.4) { film.isMuted = false; film.volume = 0.5 }; near(heard.tone(800, from: 0.1), 0.25, 0.03, "volume")
    heard = hear(0.4) { film.pause() }; check(heard.tone(800, from: 0.1) < 0.01, "paused film")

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
