// Objective-C and Swift share AVFoundation's classes: what one makes the other plays, and it is heard.
import AVFoundation
import Foundation
import Players
let clock = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self), began = Ear.now
var frames = 0.0
/// The simulator's clock goes one frame on for each sixtieth of a second. Films follow it.
func wait(_ seconds: Double, _ done: () -> Bool) {
  let end = Date() + seconds
  while !done(), Date() < end { while frames / 60 < Double(Ear.now - began) / 1e9 { clock(1.0 / 60); frames += 1 }; RunLoop.main.run(until: Date() + 1.0 / 120) }
}
var failed = 0
func check(_ name: String, _ good: Bool, _ about: Any = "") { print(good ? "ok   \(name)" : "FAIL \(name) \(about)"); if !good { failed += 1 } }
let ear = Ear(), box = Jukebox(song: Ear.file("song", 440, 1), film: Ear.file("film", 880, 1)), start = Ear.now
let song: AVAudioPlayer? = box.song, film: AVPlayer = box.film
box.playSong(); wait(6) { box.finished == 1 }
let first = ear.heard(start, Ear.now)
check("a song that Objective-C plays is heard", first.tone(440) * Double(first.left.count) / 48000 > 0.3, first.tone(440)); check("its delegate hears of the end", box.finished == 1); check("Swift sees the same player", song?.duration == 1, song?.duration as Any)
let second = Ear.now; box.playFilm(); wait(8) { box.seen.contains("ended") }
let heard = ear.heard(second, Ear.now)
check("a film in the app's own kind of player is heard", heard.tone(880) * Double(heard.left.count) / 48000 > 0.3, heard.tone(880))
check("status, time and end reach Objective-C", Set(box.seen.compactMap { $0 as? String }) == ["ready", "time", "ended"], box.seen)
film.play(); check("Swift calls the app's own play", box.film.plays == 2, box.film.plays)
let level = box.renderEngine(); check("an engine with an equalizer", abs(level - 0.5) < 0.02, level)
exit(failed == 0 ? 0 : 1)
