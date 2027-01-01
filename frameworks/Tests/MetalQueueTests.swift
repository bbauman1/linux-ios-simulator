import Foundation
import Metal

// A thread that commits gets on with its own work, however much others commit to the same queue.
@main struct Test {
  static func main() {
    let device = MTLCreateSystemDefaultDevice()!
    nonisolated(unsafe) let queue = device.makeCommandQueue()!, memory = device.makeBuffer(length: 64 << 20)!
    nonisolated(unsafe) var busy = true, done = 0, between = 0
    let lock = NSLock(), others = DispatchGroup(), started = DispatchSemaphore(value: 0), over = DispatchSemaphore(value: 0)
    @Sendable nonisolated func fill(_ times: Int = 1) -> any MTLCommandBuffer {
      let b = queue.makeCommandBuffer()!, e = b.makeBlitCommandEncoder()!
      for _ in 0..<times { e.fill(buffer: memory, range: 0..<memory.length, value: 7) }
      e.endEncoding(); return b
    }
    // The queue is idle, so this thread does its work itself. The others commit meanwhile, and always keep some waiting.
    Thread.detachNewThread { let b = fill(50); started.signal(); b.commit(); lock.withLock { between = done }; over.signal() }
    started.wait()
    for _ in 0..<2 {
      others.enter()
      Thread.detachNewThread {
        let ahead = DispatchSemaphore(value: 16)
        while lock.withLock({ busy }) { ahead.wait(); let b = fill(); b.addCompletedHandler { _ in lock.withLock { done += 1 }; ahead.signal() }; b.commit() }
        for _ in 0..<16 { ahead.wait() }
        for _ in 0..<16 { ahead.signal() }
        others.leave()
      }
    }
    check(over.wait(timeout: .now() + 20) == .success && lock.withLock { between } < 300, "a thread isn't kept by what others commit")
    lock.withLock { busy = false }
    check(others.wait(timeout: .now() + 20) == .success, "the others come to their end")
    // What is committed behind a buffer that waits for an event runs when the event comes.
    let event = device.makeSharedEvent()!, first = queue.makeCommandBuffer()!, second = fill()
    first.encodeWaitForEvent(event, value: 1); first.commit(); second.commit()
    check(second.status != .completed, "waits for the one before")
    event.signaledValue = 1; second.waitUntilCompleted()
    check(first.status == .completed && second.status == .completed, "both run after the event")
    finish("Metal queues")
  }
}
