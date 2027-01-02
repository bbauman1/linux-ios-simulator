import AVFoundation
import RealityKit
import UIKit

@main struct RealitySoundTests {
  // Not async: the main queue stands still inside an async main, and sounds follow their entities on it.
  @MainActor static func main() throws {
    let ear = Ear(), short = Ear.file("short.wav", 500, 0.4), long = Ear.file("long.wav", 800, 3)
    func hear(_ seconds: Double, _ what: () -> Void = {}) -> Ear.Heard {
      let start = Ear.now; what(); while Ear.now < start + Int64(seconds * 1e9) { RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.01)) }
      let end = Ear.now; usleep(80_000); return ear.heard(start, end)
    }
    func near(_ a: Double, _ b: Double, _ by: Double, _ what: String, line: Int = #line) { check(abs(a - b) <= by, "\(what): \(a), not \(b)", line: line) }
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100)), view = ARView(frame: window.bounds, cameraMode: .nonAR); window.addSubview(view); window.isHidden = false
    let anchor = AnchorEntity(world: .zero), bird = Entity(), eye = PerspectiveCamera(); anchor.addChild(bird); anchor.addChild(eye); view.scene.addAnchor(anchor)

    // Once, to its end
    var loaded: AudioFileResource?; Task { @MainActor in loaded = try await AudioFileResource(contentsOf: long, configuration: .init(shouldLoop: true, mixGroupName: "music")) }; _ = hear(0.3)
    let chirp = try AudioFileResource.load(contentsOf: short, withName: "chirp"), song = loaded!
    near(chirp.duration / .seconds(1), 0.4, 0.01, "length"); same(chirp.name, "chirp", "name"); same(song.shouldLoop, true, "loops")
    check((try? AudioFileResource.load(named: "none")) == nil, "no such file")
    var over = 0, events = 0; let wait = view.scene.subscribe(to: AudioEvents.PlaybackCompleted.self, on: bird) { _ in events += 1 }
    var heard = hear(0.8) { bird.playAudio(chirp).completionHandler = { over += 1 } }
    let full = 0.5  // how loud the files are
    check(heard.tone(500, to: 0.35) > 0.2, "heard"); near(heard.seconds, 0.4, 0.07, "once"); same([over, events], [1, 1], "over"); wait.cancel()

    // Distance and side
    bird.position = [0, 0, -3]; let voice = bird.prepareAudio(song); same(voice.isPlaying, false, "only ready")
    heard = hear(0.5) { voice.play() }; let far = heard.tone(800, from: 0.2); near(far / full, 1.0 / 3, 0.06, "a third at 3 m"); near(heard.tone(800, right: true, from: 0.2), far, 0.02, "in the middle")
    heard = hear(0.5) { bird.position = [-1, 0, 0] }; check(heard.tone(800, from: 0.25) > 3 * heard.tone(800, right: true, from: 0.25), "on the left")
    heard = hear(0.5) { eye.orientation = simd_quatf(angle: .pi, axis: [0, 1, 0]) }; check(heard.tone(800, right: true, from: 0.25) > 3 * heard.tone(800, from: 0.25), "on the right of who turned round")
    eye.orientation = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1); bird.position = [0, 0, -3]
    heard = hear(0.5) { bird.components.set(AmbientAudioComponent()) }; near(heard.tone(800, from: 0.25), full, 0.05, "ambient is as loud far away")
    heard = hear(0.5) { bird.components.remove(AmbientAudioComponent.self); bird.components.set(SpatialAudioComponent(gain: -6, distanceAttenuation: .rolloff(factor: 0))) }; near(heard.tone(800, from: 0.25), full / 2, 0.04, "6 dB less")
    heard = hear(0.5) { bird.components.set(SpatialAudioComponent(directivity: .beam(focus: 1), distanceAttenuation: .rolloff(factor: 0))) }; check(heard.tone(800, from: 0.25) < 0.02, "sounds away from the camera")
    bird.components.set(ChannelAudioComponent())

    // Gain, pause, places and groups
    heard = hear(0.5) { voice.gain = -20 }; near(heard.tone(800, from: 0.2), full / 10, 0.02, "gain")
    heard = hear(0.8) { voice.fade(to: 0, duration: 0.4) }; near(heard.tone(800, from: 0.55), full, 0.05, "faded in"); check(heard.tone(800, to: 0.15) < full / 2, "slowly")
    heard = hear(0.4) { voice.pause() }; check(heard.tone(800, from: 0.15) < 0.01 && !voice.isPlaying, "paused")
    voice.seek(to: .seconds(1)); near(voice._place, 1, 0.001, "place"); heard = hear(0.5) { voice.play() }; near(voice._place, 1.55, 0.12, "goes on from there")
    var group = AudioMixGroup(name: "music"); group.gain = -20; heard = hear(0.5) { anchor.components.set(AudioMixGroupsComponent(mixGroups: [group])) }; near(heard.tone(800, from: 0.2), full / 10, 0.02, "its group is quiet")
    heard = hear(0.4) { anchor.components.remove(AudioMixGroupsComponent.self) }; near(heard.tone(800, from: 0.2), full, 0.05, "loud again")
    heard = hear(0.4) { bird.removeFromParent() }; check(heard.tone(800, from: 0.2) < 0.01 && !voice.isPlaying, "left the scene"); anchor.addChild(bird)
    heard = hear(0.4) { voice.play() }; check(heard.tone(800, from: 0.2) > 0.2, "after the stop"); heard = hear(0.4) { anchor.stopAllAudio() }; check(heard.tone(800, from: 0.2) < 0.01, "all quiet")

    // Buffers, several files and sound that the app computes
    let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!, buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 22050)!; buffer.frameLength = 22050
    for i in 0..<22050 { buffer.floatChannelData![0][i] = 0.5 * sinf(Float(i) * 2 * .pi * 1300 / 44100) }
    let made = try AudioBufferResource(buffer: buffer); near(made.duration / .seconds(1), 0.5, 0.01, "a buffer's length"); heard = hear(0.4) { bird.playAudio(made) }; check(heard.tone(1300, from: 0.1, to: 0.35) > 0.2, "a buffer")
    let both = try AudioFileGroupResource([chirp, AudioFileResource.load(contentsOf: long)]); check(both._pick() !== both._pick(), "never the same twice")
    _ = hear(0.3); let choir = try Audio.prepareAudio([(chirp, bird), (made, bird)]); heard = hear(0.35) { choir.play() }; check(heard.tone(500, from: 0.1) > 0.2 && heard.tone(1300, from: 0.1) > 0.2 && choir.isPlaying, "two together"); _ = hear(0.4); same(choir.isPlaying, false, "both over")
    var at = 0; let synth = try bird.playAudio { _, _, frames, list in
      let out = UnsafeMutableAudioBufferListPointer(list)[0].mData!.assumingMemoryBound(to: Float.self)
      for i in 0..<Int(frames) { out[i] = 0.5 * sinf(Float((at + i) % 48000) * 2 * .pi * 300 / 48000) }; at += Int(frames); return 0
    }
    heard = hear(0.6); check(heard.tone(300, from: 0.3) > 0.2 && synth.isPlaying, "computed"); heard = hear(0.4) { synth.stop() }; check(heard.tone(300, from: 0.2) < 0.01, "stopped")
    finish("Sound in RealityKit")
  }
}
