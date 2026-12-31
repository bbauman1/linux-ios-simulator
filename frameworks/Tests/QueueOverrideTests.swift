import Foundation

// A queue of an app's own that takes over adding blocks. simbuild notices such an override and sets OVERRIDES_ADD_OPERATION, because
// FoundationShadow.swift has the same method in an extension, which can't be overridden.
open class CountingQueue: OperationQueue, @unchecked Sendable {
    private let lock = NSLock(); public private(set) var added = 0
    open override func addOperation(_ block: @escaping @Sendable () -> Void) { lock.withLock { added += 1 }; super.addOperation(block) }
}

@main struct Tests {
    static func main() {
        let queue = CountingQueue(), plain: OperationQueue = queue, done = DispatchSemaphore(value: 0)
        queue.addOperation { done.signal() }; plain.addOperation { done.signal() }
        precondition(done.wait(timeout: .now() + 10) == .success && done.wait(timeout: .now() + 10) == .success && queue.added == 2)
        print("A queue that overrides addOperation: passed")
    }
}
