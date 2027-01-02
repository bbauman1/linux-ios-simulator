import Foundation
import FoundationAdditions

/// One change of one object, which can be taken back.
enum UndoStep {
  /// The property held this.
  case value(String, ModelBacking.Entry?)
  /// The object belonged to the context, or did not.
  case belongs(Bool)
}

extension ModelContext {
  /// Registers how to take a change back. Call it before the change.
  func willChange(_ model: any PersistentModel, _ step: UndoStep) {
    if case .value(let name, _) = step { model.persistentBackingData.changedNames.insert(name) }
    guard let undoManager else { return }
    nonisolated(unsafe) let model = model, step = step, context = self
    // A context with an undo manager belongs to the main actor in practice. Others must not stop the app.
    withoutChecks {
      guard undoManager.isUndoRegistrationEnabled else { return }
      undoManager.registerUndo(withTarget: context) { $0.takeBack(model, step) }
    }
  }
  /// Undoing goes through here too, so every step registers its opposite, for redo.
  private func takeBack(_ model: any PersistentModel, _ step: UndoStep) {
    let backing = model.persistentBackingData
    switch step {
    case .value(let name, let old):
      willChange(model, .value(name, backing.values[name]))
      backing.values[name] = old
      if backing.context === self, !backing.isDeleted { noteChange(model) }
      model.notifyChange(of: name)
    case .belongs(let belongs):
      guard belongs != (backing.context === self && !backing.isDeleted) else { return }
      willChange(model, .belongs(!belongs)); setBelongs(model, belongs)
    }
  }
  func forgetUndo() { guard let undoManager else { return }; nonisolated(unsafe) let context = self; withoutChecks { undoManager.removeAllActions(withTarget: context) } }
}
private func withoutChecks(_ body: @MainActor () -> Void) { withoutActuallyEscaping(body) { unsafeBitCast($0, to: (() -> Void).self)() } }
