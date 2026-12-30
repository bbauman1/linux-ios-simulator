import Foundation

nonisolated(unsafe) private var failures = 0
nonisolated(unsafe) private var checks = 0

func check(_ condition: @autoclosure () throws -> Bool, _ what: String, line: Int = #line) {
    checks += 1; fflush(nil)
    do { if try condition() { return }; print("  line \(line): \(what)") } catch { print("  line \(line): \(what): \(error)") }
    failures += 1
}
func same<T: Equatable>(_ got: T, _ expected: T, _ what: String = "", line: Int = #line) {
    check(got == expected, "\(what): got \(got), expected \(expected)", line: line)
}
func finish(_ name: String) -> Never {
    print("\(name): \(checks - failures) of \(checks) checks passed")
    exit(failures == 0 ? 0 : 1)
}
extension Data {
    init(hex: String) {
        let digits = hex.compactMap(\.hexDigitValue)
        self.init(stride(from: 0, to: digits.count, by: 2).map { UInt8(digits[$0] << 4 | digits[$0 + 1]) })
    }
    var hex: String { map { String(format: "%02x", $0) }.joined() }
}
