import Observation
import SwiftUI
import UIKit

// Swift 6.3 crashes over such a default argument without parentheses, which the rewriter adds.
struct Router {
    typealias Calculate = @Sendable (Int, Bool) async throws -> [Int]
    let calculate: Calculate
    init(calculate: @escaping Calculate = Router.calculate) { self.calculate = calculate }
    @concurrent static func calculate(_ ends: Int, twice: Bool) async throws -> [Int] { [twice ? ends * 2 : ends] }
}
// Swift 6.3 crashes over this function on the main actor, unless the rewriter makes the closure there.
func observed<T: Sendable>(_ read: @escaping @MainActor @Sendable () -> T) -> some AsyncSequence<T, Never> & Sendable {
    if #available(iOS 26.0, *) { return Observations(read) } else { return AsyncStream { $0.finish() } }
}
@MainActor @Observable final class Counter { var count = 1 }
// Swift 6.3 gives up on this condition, unless the rewriter makes it a statement of its own.
func isGrey(_ pixels: [UInt8]) -> [Bool] {
    stride(from: 0, to: pixels.count, by: 4).map { i in
        [(43, 45, 47), (81, 81, 81)].contains { abs(Int(pixels[i]) - $0) < 4 && abs(Int(pixels[i + 1]) - $1) < 4 && abs(Int(pixels[i + 2]) - $2) < 4 }
    }
}
// The initializer that the rewriter writes for this one stands in an extension, which doesn't see Pulse by its short name.
enum Haptics {
    struct Pulse { static let usual = 0.5; var interval = Pulse.usual, pause: Double = Pulse.usual; private var last: Double? }
}
// Swift 6.3 gives up on this choice in a view, unless the rewriter writes .none for nil.
struct Opener: View {
    let counter: Counter, isOn: Bool
    var open: (@MainActor (String) throws -> Int)? { isOn ? counter.open(path:) : nil }
    var body: some View { Text("") }
}
extension Counter { func open(path: String) throws -> Int { path.count } }
@main struct Test {
    static func main() async throws {
        var passed = try await Router().calculate(4, true) == [8] && isGrey([44, 46, 47, 0, 81, 90, 81, 0]) == [true, false] && Haptics.Pulse(interval: 2).pause == 0.5
        let counter = await Counter()
        let opened = try await Opener(counter: counter, isOn: true).open?("abc"), none = await Opener(counter: counter, isOn: false).open == nil
        Task { @MainActor in counter.count = 2 }
        passed = passed && opened == 3 && none
        var seen: [Int] = []
        for await n in observed({ counter.count }) { seen.append(n); if n == 2 { break } }
        for await text in observed({ "\(counter.count)!" }) { if text != "2!" { seen = [] }; break }
        print(passed && seen.last == 2 ? "default-arguments: passed" : "FAILED"); exit(passed && seen.last == 2 ? 0 : 1)
    }
}
