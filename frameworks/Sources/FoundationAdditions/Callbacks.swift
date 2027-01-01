import Foundation

// For FoundationShadow.swift, whose versions of these methods would only call themselves.
public func simulatorObserver(_ center: NotificationCenter, _ name: Notification.Name?, _ object: Any?, _ queue: OperationQueue?, _ block: @escaping @Sendable (Notification) -> Void) -> any NSObjectProtocol {
  center.addObserver(forName: name, object: object, queue: queue, using: block)
}
public func simulatorPerform(_ loop: RunLoop, _ block: @escaping @Sendable () -> Void) { loop.perform(block) }
