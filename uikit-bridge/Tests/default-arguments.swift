import UIKit

// Swift 6.3 crashes over such a default argument without parentheses, which the rewriter adds.
struct Router {
    typealias Calculate = @Sendable (Int, Bool) async throws -> [Int]
    let calculate: Calculate
    init(calculate: @escaping Calculate = Router.calculate) { self.calculate = calculate }
    @concurrent static func calculate(_ ends: Int, twice: Bool) async throws -> [Int] { [twice ? ends * 2 : ends] }
}
@main struct Test {
    static func main() async throws {
        let passed = try await Router().calculate(4, true) == [8]
        print(passed ? "default-arguments: passed" : "FAILED"); exit(passed ? 0 : 1)
    }
}
