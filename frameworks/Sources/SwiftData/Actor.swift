import Foundation

public protocol ModelExecutor: Executor { var modelContext: ModelContext { get } }
public protocol SerialModelExecutor: ModelExecutor, SerialExecutor {}
public final class DefaultSerialModelExecutor: SerialModelExecutor, @unchecked Sendable {
  public let modelContext: ModelContext
  private let queue = DispatchQueue(label: "SwiftData.ModelActor")
  public init(modelContext: ModelContext) { self.modelContext = modelContext }
  public func enqueue(_ job: consuming ExecutorJob) { let job = UnownedJob(job); queue.async { job.runSynchronously(on: self.asUnownedSerialExecutor()) } }
  public func asUnownedSerialExecutor() -> UnownedSerialExecutor { UnownedSerialExecutor(ordinary: self) }
}

public protocol ModelActor: Actor {
  nonisolated var modelContainer: ModelContainer { get }
  nonisolated var modelExecutor: any ModelExecutor { get }
}
extension ModelActor {
  public nonisolated var unownedExecutor: UnownedSerialExecutor { (modelExecutor as! any SerialModelExecutor).asUnownedSerialExecutor() }
  public var modelContext: ModelContext { modelExecutor.modelContext }
  public subscript<T: PersistentModel>(id: PersistentIdentifier, as type: T.Type) -> T? { modelContext.existing(id, type) as? T }
}
