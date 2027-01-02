@_exported import GameSave
@_exported import SwiftUI

extension View {
  /// Waits for the folder to sync, asks which version to take when two devices disagree, and tells when nobody is signed in.
  public func gameSaveSyncingAlert(directory: Binding<GameSaveSyncedDirectory?>, finishedLoading: @escaping @MainActor @Sendable () -> Void) -> some View { modifier(SyncingAlert(directory: directory.wrappedValue, finished: finishedLoading)) }
}
private struct SyncingAlert: ViewModifier {
  let directory: GameSaveSyncedDirectory?, finished: @MainActor @Sendable () -> Void
  @State private var versions: [GameSaveSyncedDirectory.Version] = []
  @State private var isAsking = false
  @State private var isTelling = false
  func body(content: Content) -> some View {
    content
      .task(id: directory.map(ObjectIdentifier.init)) { await look() }
      .alert(_GameSaveTexts.conflict, isPresented: $isAsking) {
        ForEach(versions, id: \.url) { version in
          Button(_GameSaveTexts.name(version.localizedNameOfSavingComputer, version.modifiedDate)) { directory?.resolveConflicts(with: version); Task { await look() } }
        }
      } message: { Text(_GameSaveTexts.conflictText) }
      .alert(_GameSaveTexts.local, isPresented: $isTelling) { Button("Continue") { finished() } } message: { Text(_GameSaveTexts.localText) }
  }
  private func look() async {
    guard let directory else { return }
    await directory.finishSyncing()
    switch directory.state {
    case .conflicted(let all): versions = all; isAsking = true
    case .local: isTelling = true
    default: finished()
    }
  }
}
