import Foundation
import Observation

// Foundation's way to tell how far some work is, new in iOS 27. Only the readers and writers of documents use it here.

/// How far some work is, together with the parts of it that others do.
public final class ProgressManager: Observable, Hashable, @unchecked Sendable, CustomStringConvertible {
    private let lock = NSRecursiveLock(), registrar = ObservationRegistrar()
    private var total: Int?, own = 0
    private var parts: [(count: Int, manager: ProgressManager)] = []
    private var parent: ProgressManager?
    public init(totalCount: Int?) { total = totalCount }
    private func read<T>(_ value: () -> T) -> T {
        registrar.access(self, keyPath: \.fractionCompleted)
        return lock.withLock(value)
    }
    private func change(_ work: () -> Void) {
        registrar.withMutation(of: self, keyPath: \.fractionCompleted) { lock.withLock(work) }
        parent?.change {}
    }
    public var totalCount: Int? { read { total } }
    /// What is done here, with every part that has finished.
    public var completedCount: Int { read { own + parts.reduce(0) { $0 + ($1.manager.isFinished ? $1.count : 0) } } }
    public var fractionCompleted: Double {
        read {
            guard let total else { return 0 }
            guard total > 0 else { return 1 }
            return (Double(own) + parts.reduce(0) { $0 + Double($1.count) * $1.manager.fractionCompleted }) / Double(total)
        }
    }
    public var isIndeterminate: Bool { read { total == nil } }
    public var isFinished: Bool { read { total.map { completedCount >= $0 } ?? false } }
    public func complete(count: Int) { change { own += count } }
    public func setCounts(_ counts: (_ completed: inout Int, _ total: inout Int?) -> Void) { change { counts(&own, &total) } }
    /// A part of the work, for whoever does it.
    public func subprogress(assigningCount count: Int) -> Subprogress { Subprogress(parent: self, count: count) }
    fileprivate func add(_ count: Int, _ total: Int?) -> ProgressManager {
        let part = ProgressManager(totalCount: total)
        part.parent = self
        change { parts.append((count, part)) }
        return part
    }
    public static func == (a: ProgressManager, b: ProgressManager) -> Bool { a === b }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
    public var description: String { "ProgressManager(\(completedCount) of \(totalCount.map(String.init) ?? "an unknown count"))" }
}
/// A part of some work that can be started once.
public struct Subprogress: ~Copyable, Sendable {
    let parent: ProgressManager, count: Int
    public consuming func start(totalCount: Int?) -> ProgressManager { parent.add(count, totalCount) }
}
