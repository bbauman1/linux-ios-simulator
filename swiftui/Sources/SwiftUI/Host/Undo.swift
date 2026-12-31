#if canImport(FoundationAdditions) || _runtime(_ObjC)
import Foundation
#if canImport(FoundationAdditions)
import FoundationAdditions
#endif

extension ViewHost {
    /// What the window's views undo. A host inside a UIKit window is given that window's.
    @_spi(Host) public var undoManager: UndoManager? {
        if let outer = outerUndoManager?() as? UndoManager { return outer }
        if let own = ownUndoManager as? UndoManager { return own }
        let made = UndoManager()
        ownUndoManager = made
        return made
    }
    /// Command Z and Shift Command Z, when the app has no shortcut of its own for them.
    func undo(for press: KeyPress) -> Bool {
        guard press.key == "z", press.modifiers == .command || press.modifiers == [.command, .shift], let undoManager else { return false }
        if press.modifiers.contains(.shift) { guard undoManager.canRedo else { return false }; undoManager.redo() }
        else { guard undoManager.canUndo else { return false }; undoManager.undo() }
        update()
        return true
    }
}
extension EnvironmentValues {
    /// The undo manager of the window. It is `nil` outside one.
    public var undoManager: UndoManager? { MainActor.assumeIsolated { editing?.host.undoManager } }
}
#else
extension ViewHost { func undo(for press: KeyPress) -> Bool { false } }
#endif
