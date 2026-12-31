import Foundation
import FoundationAdditions

/// Timers and what their blocks hold have to go once they are over. Linux Foundation keeps them (timers.c).
@main struct TimerTests {
    final class Held { nonisolated(unsafe) static var count = 0; init() { Held.count += 1 }; deinit { Held.count -= 1 } }
    static func run(_ seconds: Double) { RunLoop.main.run(until: Date() + seconds) }
    @MainActor static func main() {
        for _ in 0..<50 { let held = Held(); Timer.scheduledTimer(withTimeInterval: 0.01, repeats: false) { _ in _ = held } }
        same(Held.count, 50, "timers that wait keep their blocks")
        run(0.1, "timers that wait keep their blocks")
        same(Held.count, 0, "fired once and gone")
        nonisolated(unsafe) var fired = 0
        do {
            let held = Held(), timer = Timer(timeInterval: 0.01, repeats: true) { timer in
                _ = held
                fired += 1
                if fired == 3 { timer.invalidate(); timer.invalidate() }
            }
            RunLoop.main.add(timer, forMode: .common)
        }
        run(0.02)
        same(Held.count, 1, "a repeating one stays without anyone else")
        run(0.2, "a repeating one stays without anyone else")
        same([fired, Held.count], [3, 0], "until its block ends it")
        let kept = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in fired += 1 }
        kept.fire()
        kept.invalidate()
        same([fired, kept.isValid ? 1 : 0, Int(kept.timeInterval)], [4, 0, 5], "one that is over still answers")
        finish(, "one that is over still answers")
    }
}
