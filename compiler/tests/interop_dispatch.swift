// DispatchQueue and friends, called with Objective-C objects.
import Dispatch
import Foundation

nonisolated(unsafe) var failures = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "ok  " : "FAIL", what); if !ok { failures += 1 } }

final class Box: NSObject, @unchecked Sendable {
  nonisolated(unsafe) static var live = 0
  var n = 0
  override init() { super.init(); Box.live += 1 }
  deinit { Box.live -= 1 }
}

@_silgen_name("_dispatch_main_queue_callback_4CF") func mainQueueCallback(_: UnsafeMutableRawPointer?)

@main struct Main {
  static func main() {
    let q = DispatchQueue(label: "test.serial"), key = DispatchSpecificKey<Int>()
    q.setSpecific(key: key, value: 7)
    check(q.sync { DispatchQueue.getSpecific(key: key) } == 7, "sync returns a value, on the queue")
    autoreleasepool {
      let b = Box(), g = DispatchGroup()
      for _ in 0..<1000 { q.async(group: g) { b.n += 1 } }
      check(g.wait(timeout: .now() + 5) == .success && b.n == 1000, "async work in a group")
    }
    q.sync {}
    check(Box.live == 0, "captured objects are released")
    let s = DispatchSemaphore(value: 0)
    DispatchQueue.global(qos: .userInitiated).async { s.signal() }
    check(s.wait(timeout: .now() + 5) == .success, "semaphore from a global queue")
    nonisolated(unsafe) var hits = [Int](repeating: 0, count: 64)
    let lock = NSLock()
    DispatchQueue.concurrentPerform(iterations: 64) { i in lock.lock(); hits[i] += 1; lock.unlock() }
    check(hits.allSatisfy { $0 == 1 }, "concurrentPerform")
    nonisolated(unsafe) var log: [String] = []
    let cancelled = DispatchWorkItem { log.append("cancelled") }
    DispatchQueue.main.async(execute: cancelled); cancelled.cancel()
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { log.append("after") }
    DispatchQueue.main.async { log.append(Thread.isMainThread ? "main" : "wrong thread") }
    let timer = DispatchSource.makeTimerSource(queue: .main)
    nonisolated(unsafe) var ticks = 0
    timer.schedule(deadline: .now(), repeating: .milliseconds(10)); timer.setEventHandler { ticks += 1 }; timer.resume()
    for _ in 0..<30 { mainQueueCallback(nil); Thread.sleep(forTimeInterval: 0.01) }
    timer.cancel()
    check(log == ["main", "after"], "main queue: async, asyncAfter and a cancelled item")
    check(ticks > 5, "timer source")
    let c = DispatchQueue(label: "test.concurrent", attributes: .concurrent)
    nonisolated(unsafe) var value = 0
    for _ in 0..<100 { c.async(flags: .barrier) { value += 1 } }
    check(c.sync { value } == 100, "barrier")
    // Queues are Objective-C objects.
    let any: Any = q
    check(any is DispatchQueue && any is NSObject && !(any is DispatchGroup), "a queue's class")
    check(NSArray(array: [q, c]).contains(c) && Set([q, q, c]).count == 2, "queues in collections")
    var owner: DispatchQueue? = DispatchQueue(label: "test.weak")
    weak var seen = owner
    let alive = seen === owner; owner = nil
    check(alive && seen == nil, "weak reference to a queue")
    nonisolated(unsafe) var racing = 0
    DispatchQueue.concurrentPerform(iterations: 8) { _ in
      for _ in 0..<2000 { let short = DispatchQueue(label: "short"); weak let w = short; if w != nil { q.async { racing += 1 } }; short.async {} }
    }
    check(q.sync { racing } == 16000, "weak references while queues come and go on several threads")
    print(failures, "failures"); exit(failures == 0 ? 0 : 1)
  }
}
// A source known only by its protocol may go to other threads.
func elsewhere(_ timer: any DispatchSourceTimer) -> some Sendable { timer }
