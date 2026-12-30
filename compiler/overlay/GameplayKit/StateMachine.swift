@_exported import UIKit  // on iOS it comes along through SpriteKit
extension GKStateMachine {
  public func state<T: GKState>(forClass stateClass: T.Type) -> T? { __state(for: stateClass) as? T }
}
