import Dispatch
import Foundation

/// Tasks can prefer a queue, as on Apple's platforms.
extension DispatchQueue: @retroactive TaskExecutor {
  public func enqueue(_ job: consuming ExecutorJob) {
    let job = UnownedJob(job), executor = asUnownedTaskExecutor()
    async { job.runSynchronously(on: executor) }
  }
}

/// A sequence of any type. The source rewriter writes this where a function returns another type for each version of iOS.
public struct _SimSequence<Element, Failure: Error>: AsyncSequence, @unchecked Sendable {
  public struct AsyncIterator: AsyncIteratorProtocol {
    var base: any AsyncIteratorProtocol<Element, Failure>
    public mutating func next() async throws(Failure) -> Element? { try await next(isolation: nil) }
    public mutating func next(isolation actor: isolated (any Actor)?) async throws(Failure) -> Element? { try await base.next(isolation: actor) }
  }
  let make: () -> any AsyncIteratorProtocol<Element, Failure>
  public init<S: AsyncSequence>(_ base: S) where S.Element == Element, S.Failure == Failure { make = { base.makeAsyncIterator() } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(base: make()) }
}

extension NSError {
  /// What this error came from.
  public var underlyingErrors: [any Error] {
    (userInfo["NSMultipleUnderlyingErrorsKey"] as? [any Error] ?? []) + ((userInfo[NSUnderlyingErrorKey] as? any Error).map { [$0] } ?? [])
  }
}
