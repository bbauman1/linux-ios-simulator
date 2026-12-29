import Foundation

// What OpenCombine gets from C++: locks that are allocated and freed by hand, counters and a debugger stop.

struct UnfairLock: @unchecked Sendable {
    private let mutex: UnsafeMutablePointer<pthread_mutex_t>
    static func allocate() -> UnfairLock { .init(mutex: .makeMutex(PTHREAD_MUTEX_ERRORCHECK)) }
    /// Stops the program when the thread already holds the lock, where waiting would last forever.
    func lock() { precondition(pthread_mutex_lock(mutex) == 0, "Combine: a publisher was called again from inside its own callback") }
    func unlock() { pthread_mutex_unlock(mutex) }
    func assertOwner() {}
    func deallocate() { mutex.freeMutex() }
}
struct UnfairRecursiveLock: @unchecked Sendable {
    private let mutex: UnsafeMutablePointer<pthread_mutex_t>
    static func allocate() -> UnfairRecursiveLock { .init(mutex: .makeMutex(PTHREAD_MUTEX_RECURSIVE)) }
    func lock() { pthread_mutex_lock(mutex) }
    func unlock() { pthread_mutex_unlock(mutex) }
    func deallocate() { mutex.freeMutex() }
}
extension UnsafeMutablePointer<pthread_mutex_t> {
    fileprivate static func makeMutex(_ kind: some BinaryInteger) -> Self {
        let mutex = Self.allocate(capacity: 1)
        var attributes = pthread_mutexattr_t()
        pthread_mutexattr_init(&attributes)
        pthread_mutexattr_settype(&attributes, Int32(kind))
        pthread_mutex_init(mutex, &attributes)
        pthread_mutexattr_destroy(&attributes)
        return mutex
    }
    fileprivate func freeMutex() { pthread_mutex_destroy(self); deallocate() }
}
private let identifierLock = NSLock()
nonisolated(unsafe) private var lastIdentifier: UInt64 = 0
func __nextCombineIdentifier() -> UInt64 { identifierLock.withLock { lastIdentifier += 1; return lastIdentifier } }
func __stopInDebugger() { raise(SIGTRAP) }
