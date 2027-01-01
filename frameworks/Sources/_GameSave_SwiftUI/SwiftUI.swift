@_exported import GameSave
@_exported import SwiftUI

extension View {
  /// Nothing is synced with iCloud here, so there is nothing to wait for and the alert never shows.
  public func gameSaveSyncingAlert(directory: Binding<GameSaveSyncedDirectory?>, finishedLoading: @escaping @MainActor @Sendable () -> Void) -> some View {
    onChange(of: directory.wrappedValue.map(ObjectIdentifier.init), initial: true) { _, now in if now != nil { finishedLoading() } }
  }
}
