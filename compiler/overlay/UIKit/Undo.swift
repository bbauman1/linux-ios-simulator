import Foundation

/// Stands in for a target that isn't an NSObject, which the manager can't call.
private final class Relay: NSObject {}

extension UndoManager {
  /// The target isn't kept alive. `removeAllActions(withTarget:)` finds these steps only if it is an NSObject.
  public func registerUndo<T: AnyObject>(withTarget target: T, handler: @escaping (T) -> Void) {
    let run = Selector(("simRunUndo:"))
    if target is NSObject {
      let block: @convention(block) (AnyObject) -> Void = { handler($0 as! T) }
      return registerUndo(withTarget: target, selector: run, object: block)
    }
    let relay = Relay()
    let block: @convention(block) (AnyObject) -> Void = { [weak target] _ in withExtendedLifetime(relay) { if let target { handler(target) } } }
    registerUndo(withTarget: relay, selector: run, object: block)
  }
}
