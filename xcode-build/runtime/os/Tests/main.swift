import Foundation
import os.lock
import os.log
import os.signpost
import OSLog

// Logging goes to standard error, which this program reads back.
func logged(_ body: () -> Void) -> [String] {
    let pipe = Pipe(), saved = dup(2)
    dup2(pipe.fileHandleForWriting.fileDescriptor, 2)
    body()
    dup2(saved, 2)
    close(saved)
    try! pipe.fileHandleForWriting.close()
    let lines = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self).split(separator: "\n")
    return lines.map { String($0.drop { $0 != " " }.dropFirst()) }  // without the time
}

nonisolated(unsafe) var failures = 0
func check(_ actual: some Equatable, _ expected: some Equatable, line: Int = #line) {
    if "\(actual)" != "\(expected)" { failures += 1; print("line \(line): got \(actual), expected \(expected)") }
}

struct Problem: Error { var code = 4 }
struct Item: CustomStringConvertible { var description: String { "item" } }

let logger = Logger(subsystem: "com.example", category: "net")
let name = "Ann", count: Int64 = 255, ratio: CGFloat = 0.5, problem = Problem(), untyped: any Error = Problem()
check(logged {
    logger.info("Hi \(name, privacy: .public) \(count) \(true) \(Item()) \(Item.self)")
    logger.debug("\(count, format: .hex(includePrefix: true)) \(2.0 / 3, format: .fixed(precision: 2)) \(ratio) \(Float(1.5))")
    logger.error("\(problem) \(untyped) \(problem.localizedDescription.isEmpty)")
    logger.log("[\(name, align: .right(columns: 5))|\(name, align: .left(columns: 5))]")
    logger.log(level: .fault, "secret \(name, privacy: .sensitive)")
    logger.warning("100% literal \("50%")")
}, [
    "info [com.example:net] Hi Ann 255 true item Item",
    "debug [com.example:net] 0xff 0.67 0.500000 1.500000",
    "error [com.example:net] Problem(code: 4) Problem(code: 4) false",
    "notice [com.example:net] [  Ann|Ann  ]",
    "fault [com.example:net] secret <sensitive>",
    "error [com.example:net] 100% literal 50%",
])

let log = OSLog(subsystem: "com.example", category: "old")
check(logged {
    os_log("plain")
    os_log("value \(count)")
    "c".withCString { os_log("%{public}@ %d %{private}s 100%%", log: log, type: .error, name as NSString, 3, $0) }
    os_log("%d%% %s and %{public}s", 5, name, name as NSString)
    os_log(.debug, log: log, "typed \(name)")
    os_log("%@", log: .disabled, type: .info, name)
}, ["notice plain", "notice value 255", "error [com.example:old] Ann 3 c 100%", "notice 5% Ann and Ann", "debug [com.example:old] typed Ann"])

let counter = OSAllocatedUnfairLock(initialState: 0)
nonisolated(unsafe) var raw = os_unfair_lock()
nonisolated(unsafe) var total = 0
let threads = (0..<8).map { _ in
    let done = DispatchSemaphore(value: 0)
    Thread.detachNewThread {
        for _ in 0..<50_000 {
            counter.withLock { $0 += 1 }
            os_unfair_lock_lock(&raw)
            total += 1
            os_unfair_lock_unlock(&raw)
        }
        done.signal()
    }
    return done
}
threads.forEach { $0.wait() }
check(counter.withLock { $0 }, 400_000)
check(total, 400_000)
check(pthread_mutex_destroy(&raw), 0)
var plain = pthread_mutex_t()
pthread_mutex_init(&plain, nil)
check(pthread_mutex_destroy(&plain), 0)

let empty = OSAllocatedUnfairLock()
empty.lock()
empty.precondition(.owner)
check(empty.lockIfAvailable(), false)
empty.unlock()
empty.precondition(.notOwner)
check(empty.withLock { 7 }, 7)
check(empty.withLockIfAvailable { 7 } ?? 0, 7)

let signposter = OSSignposter(subsystem: "com.example", category: .pointsOfInterest)
let state = signposter.beginInterval("Load", id: signposter.makeSignpostID(), "\(name)")
signposter.endInterval("Load", state)
check(signposter.withIntervalSignpost("Work") { 3 }, 3)
os_signpost(.begin, log: log, name: "Old", signpostID: OSSignpostID(log: log), "%d", 3)

// nil is what an app finds as "_os_activity_current".
let outer = _os_activity_create(UnsafeMutableRawPointer(mutating: #dsohandle), "outer", nil, OS_ACTIVITY_FLAG_DEFAULT)
var outerState = os_activity_scope_state_s(), innerState = os_activity_scope_state_s(), around: os_activity_id_t = 9
check(os_activity_get_identifier(nil, &around), 0); check(around, 0)
os_activity_scope_enter(outer, &outerState)
let inner = _os_activity_create(UnsafeMutableRawPointer(mutating: #dsohandle), "inner", nil, OS_ACTIVITY_FLAG_DEFAULT)
os_activity_scope_enter(inner, &innerState)
check(os_activity_get_identifier(nil, &around) == os_activity_get_identifier(inner, nil), true); check(around == os_activity_get_identifier(outer, nil), true)
os_activity_scope_leave(&innerState); check(os_activity_get_identifier(nil, nil) == os_activity_get_identifier(outer, nil), true)
os_activity_scope_leave(&outerState); check(os_activity_get_identifier(nil, nil), 0)
check(os_proc_available_memory() > 0, true)

if CommandLine.arguments.contains("--misuse") {
    empty.lock()
    empty.lock()
}
print(failures == 0 ? "ok" : "\(failures) failed")
exit(failures == 0 ? 0 : 1)
