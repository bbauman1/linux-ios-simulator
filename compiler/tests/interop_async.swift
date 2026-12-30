// async/await, actors and tasks together with Objective-C classes.
import Foundation
import Observation

nonisolated(unsafe) var failures = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "ok  " : "FAIL", what); if !ok { failures += 1 } }

actor Counter { var n = 0; func add(_ k: Int) -> Int { n += k; return n } }
@Observable final class Model { var n = 1 }
struct Oops: Error {}

@MainActor final class Screen: NSObject {
  var title = "a"
  @objc func reload() { title += "!" }
  func load() async -> String {
    await Task.yield()
    perform(#selector(Screen.reload))
    return title
  }
}
final class Loader: NSObject, @unchecked Sendable {
  // An @objc async method becomes one with a completion handler.
  @objc func fetch(_ n: Int) async -> Int { await Task.yield(); return n * 2 }
  @objc func fail() async throws { throw Oops() }
}

@_silgen_name("_dispatch_main_queue_callback_4CF") func mainQueueCallback(_: UnsafeMutableRawPointer?)

@main struct Main {
  // Runs the main queue on the main thread, as UIApplicationMain does. (An async main() on Linux gives
  // the main thread away, and GNUstep's own run loop doesn't look at the main queue.)
  static func main() {
    _ = Thread.current
    Task { @MainActor in await run() }
    for _ in 0..<1500 { mainQueueCallback(nil); Thread.sleep(forTimeInterval: 0.01) }
    print("FAIL timed out"); exit(1)
  }
  @MainActor static func run() async {
    let c = Counter()
    await withTaskGroup(of: Void.self) { g in for i in 1...100 { g.addTask { _ = await c.add(i) } } }
    check(await c.n == 5050, "actor and task group")
    let m = Model(); m.n += 1
    check(m.n == 2, "@Observable macro")
    let s = Screen()
    check(await s.load() == "a!", "main actor NSObject subclass across an await")
    let l = Loader()
    check(await l.fetch(21) == 42, "async method on an NSObject subclass")
    check(l.responds(to: NSSelectorFromString("fetch:completionHandler:")), "ObjC sees a completion handler")
    do { try await l.fail(); check(false, "async throws") } catch { check(error is Oops, "async throws") }
    let t = Task.detached { () -> String in try? await Task.sleep(nanoseconds: 20_000_000); return Thread.isMainThread ? "main" : "other" }
    check(await t.value == "other", "detached task leaves the main thread, after a sleep")
    check(Thread.isMainThread, "back on the main thread")
    let v: Int = await withCheckedContinuation { k in DispatchQueueStandIn.run { k.resume(returning: 7) } }
    check(v == 7, "continuation resumed from another thread")
    var sum = 0
    for await x in AsyncStream(Int.self, { k in (1...4).forEach { k.yield($0) }; k.finish() }) { sum += x }
    check(sum == 10, "AsyncStream")
    let never = Task { try await Task.sleep(nanoseconds: 60_000_000_000) }
    never.cancel()
    do { try await never.value; check(false, "cancellation") } catch { check(error is CancellationError, "cancellation") }
    do { _ = Holder(3) }
    try? await Task.sleep(nanoseconds: 5_000_000); check(Holder<Int>.left == 1, "isolated deinit in a generic class")
    print(failures, "failures"); exit(failures == 0 ? 0 : 1)
  }
}
enum DispatchQueueStandIn {
  static func run(_ f: @escaping @Sendable () -> Void) { let t = Thread(block: f); t.start() }
}
nonisolated(unsafe) var holdersLeft = 0
@MainActor final class Holder<T> {
  var value: T; static var left: Int { holdersLeft }
  init(_ value: T) { self.value = value }
  isolated deinit { MainActor.assertIsolated(); holdersLeft += 1 }
}
