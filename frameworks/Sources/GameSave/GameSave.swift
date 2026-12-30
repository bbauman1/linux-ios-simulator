// The names of Apple's GameSave, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("GameSave: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class GameSaveSyncedDirectory: NSObject, @unchecked Sendable {
  open var state: GameSaveSyncedDirectory.State = .closed
  public static func openDirectory(containerIdentifier: String? = nil) -> GameSaveSyncedDirectory { GameSaveSyncedDirectory() }
  open func finishSyncing() async {  }
  open func finishSyncing(statusDisplay: UIWindow) async {  }
  open func resolveConflicts(with: GameSaveSyncedDirectory.Version) {  }
  open func triggerPendingUpload() async -> Bool { false }
  open func close() {  }
}
extension GameSaveSyncedDirectory { public enum State: Sendable {
  case closed
  case conflicted(versions: [GameSaveSyncedDirectory.Version])
  case error(any Error)
  case local(URL)
  case offline(URL)
  case ready(URL)
  case syncing
} }
extension GameSaveSyncedDirectory { open class Version: NSObject, @unchecked Sendable {
  open var url: URL = URL(fileURLWithPath: "/")
  open var isLocal: Bool = false
  open var localizedNameOfSavingComputer: String = ""
  open var modifiedDate: Date = Date(timeIntervalSince1970: 0)
} }
open class GSSyncedDirectory: NSObject, @unchecked Sendable {
  private var _directoryState: GSSyncedDirectoryState?; open var directoryState: GSSyncedDirectoryState { get { if let it = _directoryState { return it }; let it: GSSyncedDirectoryState = GSSyncedDirectoryState(); _directoryState = it; return it } set { _directoryState = newValue } }
  public static func open(forContainerIdentifier: String? = nil) -> GSSyncedDirectory { GSSyncedDirectory() }
  open func finishSyncing(_ a: UIWindow, completionHandler: @escaping () -> Void) { completionHandler() }
  open func finishSyncing(completionHandler: @escaping () -> Void) { completionHandler() }
  open func resolveConflicts(with: GSSyncedDirectoryVersion) {  }
  open func triggerPendingUpload(completionHandler: @escaping (Bool) -> Void) { completionHandler(false) }
  open func close() {  }
  open func finishSyncing(_ a: UIWindow) async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in finishSyncing(a, completionHandler: { done.resume(returning: ()) }) } }
  open func finishSyncing() async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in finishSyncing(completionHandler: { done.resume(returning: ()) }) } }
  @discardableResult open func triggerPendingUpload() async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in triggerPendingUpload(completionHandler: { x in done.resume(returning: x) }) } }
}
open class GSSyncedDirectoryState: NSObject, @unchecked Sendable {
  open var state: GSSyncState = .closed
  open var conflictedVersions: [GSSyncedDirectoryVersion]? = nil
  open var error: (any Error)? = nil
  open var url: URL? = nil
}
public enum GSSyncState: Int, Sendable {
  case closed = 6
  case conflicted = 4
  case error = 5
  case local = 2
  case offline = 1
  case ready = 0
  case syncing = 3
}
open class GSSyncedDirectoryVersion: NSObject, @unchecked Sendable {
  open var isLocal: Bool = false
  open var localizedNameOfSavingComputer: String = ""
  open var modifiedDate: Date = Date(timeIntervalSince1970: 0)
  open var url: URL = URL(fileURLWithPath: "/")
}
public let GameSaveErrorDomain: String = "GameSaveErrorDomain"
