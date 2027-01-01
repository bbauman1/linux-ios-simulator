@_exported import GameController
@_exported import SwiftUI

extension View {
  /// On an iPhone this keeps a controller's buttons from also moving through the interface. Controllers never do that here.
  nonisolated public func handlesGameControllerEvents(matching types: GCUIEventTypes) -> some View { self }
  nonisolated public func handlesGameControllerEvents(matching types: GCUIEventTypes, withOptions options: GameControllerEventHandlingOptions?) -> some View { self }
}
