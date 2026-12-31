import Observation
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
@main struct Test {
    static func main() async throws {
        let passed = try await Router().calculate(4, true) == [8]
        let counter = await Counter()
        Task { @MainActor in counter.count = 2 }
        var seen: [Int] = []
        for await n in observed({ counter.count }) { seen.append(n); if n == 2 { break } }
        for await text in observed({ "\(counter.count)!" }) { if text != "2!" { seen = [] }; break }
        print(passed && seen.last == 2 ? "default-arguments: passed" : "FAILED"); exit(passed && seen.last == 2 ? 0 : 1)
    }
}
