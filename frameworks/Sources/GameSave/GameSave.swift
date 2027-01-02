@_exported import Foundation
@_exported import UIKit

// Saved games in a folder that iCloud keeps the same on all devices.

public let GameSaveErrorDomain: String = "GameSaveErrorDomain"

private func thisComputer() -> String { Thread.isMainThread ? MainActor.assumeIsolated { UIDevice.current.name } : DispatchQueue.main.sync { MainActor.assumeIsolated { UIDevice.current.name } } }

open class GameSaveSyncedDirectory: NSObject, @unchecked Sendable, Identifiable {
  let folder: Folder
  init(_ folder: Folder) { self.folder = folder }
  /// Returns at once, and syncs meanwhile. nil means the first container in the app's entitlements.
  public class func openDirectory(containerIdentifier: String? = nil) -> GameSaveSyncedDirectory { GameSaveSyncedDirectory(Folder(containerIdentifier, computer: thisComputer())) }

  public enum State: Sendable {
    case ready(URL), offline(URL), local(URL), syncing, conflicted(versions: [Version]), error(any Error), closed
  }
  open class Version: NSObject, @unchecked Sendable, Identifiable {
    public let url: URL, isLocal: Bool, localizedNameOfSavingComputer: String
    public var modifiedDate: Date
    init(_ found: Folder.Found) { url = found.url; isLocal = found.isLocal; localizedNameOfSavingComputer = found.computer; modifiedDate = found.date }
  }
  open var state: State {
    switch folder.state {
    case .syncing: .syncing
    case .closed: .closed
    case .local(let url): .local(url)
    case .ready(let url): .ready(url)
    case .failed(let error): .error(error)
    case .conflicted(let all): .conflicted(versions: all.map(Version.init))
    }
  }
  open func finishSyncing() async { await withCheckedContinuation { c in folder.finished { c.resume() } } }
  /// Asks in the window which version to take when two devices disagree, and tells when nobody is signed in.
  @MainActor open func finishSyncing(statusDisplay window: UIWindow) async { await folder.finish(in: window) }
  open func resolveConflicts(with version: Version) { folder.resolve(with: version.url) }
  @discardableResult open func triggerPendingUpload() async -> Bool { await withCheckedContinuation { c in folder.pending { c.resume(returning: $0) } } }
  open func close() { folder.close() }
}

/// The words of the questions, for SwiftUI's too
public enum _GameSaveTexts {
  public static let conflict = "Choose a Saved Game", conflictText = "The game saved on this device and the one in iCloud are different. The other one will be replaced."
  public static let local = "iCloud Is Not Available", localText = "Saved games stay on this device until you sign in to iCloud in Settings."
  public static func name(_ computer: String, _ date: Date) -> String {
    let format = DateFormatter(); format.dateStyle = .medium; format.timeStyle = .short
    return "\(computer), \(format.string(from: date))"
  }
}
extension Folder {
  @MainActor func finish(in window: UIWindow) async {
    await withCheckedContinuation { c in finished { c.resume() } }
    func ask(_ title: String, _ text: String, _ choices: [String]) async -> Int {
      guard var top = window.rootViewController else { return 0 }
      while let next = top.presentedViewController { top = next }
      return await withCheckedContinuation { c in
        let alert = UIAlertController(title: title, message: text, preferredStyle: .alert)
        for (i, choice) in choices.enumerated() { alert.addAction(UIAlertAction(title: choice, style: .default) { _ in c.resume(returning: i) }) }
        top.present(alert, animated: true)
      }
    }
    switch state {
    case .conflicted(let all):
      let chosen = await ask(_GameSaveTexts.conflict, _GameSaveTexts.conflictText, all.map { _GameSaveTexts.name($0.computer, $0.date) })
      resolve(with: all[chosen].url)
      await withCheckedContinuation { c in finished { c.resume() } }
    case .local: _ = await ask(_GameSaveTexts.local, _GameSaveTexts.localText, ["Continue"])
    default: break
    }
  }
}

// MARK: The same for Objective-C

public enum GSSyncState: Int, Sendable { case ready, offline, local, syncing, conflicted, error, closed }
open class GSSyncedDirectoryVersion: NSObject, @unchecked Sendable {
  public let url: URL, isLocal: Bool, localizedNameOfSavingComputer: String
  public var modifiedDate: Date
  init(_ found: Folder.Found) { url = found.url; isLocal = found.isLocal; localizedNameOfSavingComputer = found.computer; modifiedDate = found.date }
}
open class GSSyncedDirectoryState: NSObject, @unchecked Sendable {
  public let state: GSSyncState, url: URL?, conflictedVersions: [GSSyncedDirectoryVersion]?, error: (any Error)?
  init(_ now: Folder.State) {
    var (state, url, versions, error) = (GSSyncState.syncing, URL?.none, [GSSyncedDirectoryVersion]?.none, (any Error)?.none)
    switch now {
    case .syncing: break
    case .closed: state = .closed
    case .local(let at): state = .local; url = at
    case .ready(let at): state = .ready; url = at
    case .failed(let e): state = .error; error = e
    case .conflicted(let all): state = .conflicted; versions = all.map(GSSyncedDirectoryVersion.init)
    }
    self.state = state; self.url = url; conflictedVersions = versions; self.error = error
  }
}
open class GSSyncedDirectory: NSObject, @unchecked Sendable {
  let folder: Folder
  init(_ folder: Folder) { self.folder = folder }
  public class func open(forContainerIdentifier containerIdentifier: String? = nil) -> GSSyncedDirectory { GSSyncedDirectory(Folder(containerIdentifier, computer: thisComputer())) }
  open var directoryState: GSSyncedDirectoryState { GSSyncedDirectoryState(folder.state) }
  @preconcurrency open func finishSyncing(completionHandler: @escaping @Sendable () -> Void) { folder.finished { DispatchQueue.main.async(execute: completionHandler) } }
  @preconcurrency @MainActor open func finishSyncing(_ window: UIWindow, completionHandler: @escaping @Sendable () -> Void) { let folder = folder; Task { @MainActor in await folder.finish(in: window); completionHandler() } }
  open func finishSyncing() async { await withCheckedContinuation { c in folder.finished { c.resume() } } }
  @MainActor open func finishSyncing(_ window: UIWindow) async { await folder.finish(in: window) }
  open func resolveConflicts(with version: GSSyncedDirectoryVersion) { folder.resolve(with: version.url) }
  @preconcurrency open func triggerPendingUpload(completionHandler: @escaping @Sendable (Bool) -> Void) { folder.pending(completionHandler) }
  @discardableResult open func triggerPendingUpload() async -> Bool { await withCheckedContinuation { c in folder.pending { c.resume(returning: $0) } } }
  open func close() { folder.close() }
}
