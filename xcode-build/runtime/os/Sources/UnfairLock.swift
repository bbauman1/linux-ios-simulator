/// A lock that owns the state it protects. Copies share the same lock.
public struct OSAllocatedUnfairLock<State>: @unchecked Sendable {
    public enum Ownership: Hashable, Sendable { case owner, notOwner }

    private final class Storage {
        let lock = UnsafeMutablePointer<os_unfair_lock>.allocate(capacity: 1)
        var state: State
        init(_ state: State) {
            self.state = state
            lock.initialize(to: os_unfair_lock())
        }
        deinit { lock.deallocate() }
    }

    private let storage: Storage

    public init(uncheckedState initialState: State) { storage = Storage(initialState) }
    public init(initialState: State) where State: Sendable { storage = Storage(initialState) }

    public func withLockUnchecked<R>(_ body: (inout State) throws -> R) rethrows -> R {
        os_unfair_lock_lock(storage.lock)
        defer { os_unfair_lock_unlock(storage.lock) }
        return try body(&storage.state)
    }

    public func withLock<R: Sendable>(_ body: @Sendable (inout State) throws -> R) rethrows -> R {
        try withLockUnchecked(body)
    }

    /// Returns nil without calling `body` if the lock is taken.
    public func withLockIfAvailableUnchecked<R>(_ body: (inout State) throws -> R) rethrows -> R? {
        guard os_unfair_lock_trylock(storage.lock) else { return nil }
        defer { os_unfair_lock_unlock(storage.lock) }
        return try body(&storage.state)
    }

    public func withLockIfAvailable<R: Sendable>(_ body: @Sendable (inout State) throws -> R) rethrows -> R? {
        try withLockIfAvailableUnchecked(body)
    }

    public func precondition(_ condition: Ownership) {
        switch condition {
        case .owner: os_unfair_lock_assert_owner(storage.lock)
        case .notOwner: os_unfair_lock_assert_not_owner(storage.lock)
        }
    }
}

extension OSAllocatedUnfairLock where State == Void {
    public init() { self.init(uncheckedState: ()) }

    @available(*, noasync, message: "Use withLock instead")
    public func lock() { os_unfair_lock_lock(storage.lock) }

    @available(*, noasync, message: "Use withLock instead")
    public func unlock() { os_unfair_lock_unlock(storage.lock) }

    @available(*, noasync, message: "Use withLockIfAvailable instead")
    public func lockIfAvailable() -> Bool { os_unfair_lock_trylock(storage.lock) }

    public func withLockUnchecked<R>(_ body: () throws -> R) rethrows -> R { try withLockUnchecked { _ in try body() } }
    public func withLock<R: Sendable>(_ body: @Sendable () throws -> R) rethrows -> R { try withLockUnchecked { _ in try body() } }
    public func withLockIfAvailableUnchecked<R>(_ body: () throws -> R) rethrows -> R? { try withLockIfAvailableUnchecked { _ in try body() } }
    public func withLockIfAvailable<R: Sendable>(_ body: @Sendable () throws -> R) rethrows -> R? {
        try withLockIfAvailableUnchecked { _ in try body() }
    }
}

/// swift-argument-parser and others take `os_unfair_lock` where there is an `os`, and then ask about Glibc on its own to destroy the
/// lock. Here both are there. Such a lock holds nothing that has to be given back.
@discardableResult
public func pthread_mutex_destroy(_ lock: UnsafeMutablePointer<os_unfair_lock>) -> Int32 { 0 }
