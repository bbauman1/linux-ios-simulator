// An async main function: the main queue, the run loop and its timers all work on the main thread.
import Foundation
nonisolated(unsafe) var failed = 0
func check(_ ok: Bool, _ what: String) { if ok { print("ok \(what)") } else { failed += 1; print("FAIL \(what)") } }
@main struct Main {
  @MainActor static func main() async throws {
    try await Task.sleep(nanoseconds: 1_000_000)
    check(Thread.isMainThread, "on the main thread after waiting")
    let fired = await withCheckedContinuation { c in Timer.scheduledTimer(withTimeInterval: 0.01, repeats: false) { _ in c.resume(returning: Thread.isMainThread) } }
    check(fired, "a timer")
    let queued = await withCheckedContinuation { c in DispatchQueue.main.async { c.resume(returning: Thread.isMainThread) } }
    check(queued, "the main queue")
    var late = false; Timer.scheduledTimer(withTimeInterval: 0.02, repeats: false) { _ in late = true }
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1)); check(late, "a run loop inside")
    var heard: [String] = []
    let token = NotificationCenter.default.addObserver(forName: .init("n"), object: nil, queue: .main) { _ in heard.append("n") }
    CFNotificationCenterPostNotification(CFNotificationCenterGetLocalCenter(), CFNotificationName("n" as NSString), nil, nil, true)
    try await Task.sleep(nanoseconds: 20_000_000); check(heard == ["n"], "a Core Foundation notification"); NotificationCenter.default.removeObserver(token)
    let start = clock(); try await Task.sleep(nanoseconds: 300_000_000); check(Double(clock() - start) / Double(CLOCKS_PER_SEC) < 0.05, "waiting costs nothing")
    exit(failed == 0 ? 0 : 1)
  }
}
