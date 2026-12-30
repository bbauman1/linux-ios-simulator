import FileProvider

final class Listener: NSObject, NSFileProviderEnumerationObserver { var ended = false; func finishEnumerating(upTo page: NSFileProviderPage?) { ended = page == nil } }
final class Note: NSObject, NSFileProviderItemProtocol {
  let itemIdentifier = NSFileProviderItemIdentifier("note"), parentItemIdentifier = NSFileProviderItemIdentifier.rootContainer, filename = "Note.txt", documentSize: NSNumber? = 12
}
@main struct Main {
  static func main() async throws {
    let files = FileManager.default; try await NSFileProviderManager.removeAllDomains(); same(try await NSFileProviderManager.domains().count, 0, "none at first")
    let work = NSFileProviderDomain(identifier: NSFileProviderDomainIdentifier("work"), displayName: "Work"), home = NSFileProviderDomain(identifier: NSFileProviderDomainIdentifier("../home"), displayName: "Home")
    check(NSFileProviderManager(for: work) == nil, "not added yet"); try await NSFileProviderManager.add(work); try await NSFileProviderManager.add(home); try await NSFileProviderManager.add(work)
    same(try await NSFileProviderManager.domains().map(\.displayName), ["Work", "Home"], "both, once")
    let manager = NSFileProviderManager(for: work)!, root = try await manager.getUserVisibleURL(for: .rootContainer); var isFolder: ObjCBool = false
    check(files.fileExists(atPath: root.path, isDirectory: &isFolder) && isFolder.boolValue, "its folder"); let found = try await NSFileProviderManager.getIdentifierForUserVisibleFile(at: root); same(found.0, .rootContainer, "back again"); same(found.1.rawValue, "work", "in its domain")
    let other = try await NSFileProviderManager(for: home)!.getUserVisibleURL(for: .rootContainer); same(other.deletingLastPathComponent().path, root.deletingLastPathComponent().path, "a name with a path stays inside")
    try await manager.signalEnumerator(for: .workingSet); try await manager.waitForStabilization()
    do { _ = try await manager.getUserVisibleURL(for: NSFileProviderItemIdentifier("x")); check(false, "no such item") } catch { same((error as? NSFileProviderError)?.code, .noSuchItem, "no such item"); same((error as NSError).code, -1005, "its number") }
    try await manager.disconnect(reason: "Signed out"); same(try await NSFileProviderManager.domains().map(\.isDisconnected), [true, false], "disconnected"); try await manager.reconnect(); same(try await NSFileProviderManager.domains()[0].isDisconnected, false, "and back")
    let ear = Listener(); manager.enumeratorForMaterializedItems().enumerateItems(for: ear, startingAt: NSFileProviderPage(NSFileProviderPage.initialPageSortedByName as Data)); check(ear.ended, "nothing downloaded")
    let place = NSFileProviderManager.placeholderURL(for: root.appendingPathComponent("Note.txt")); same(place.lastPathComponent, ".Note.txt.icloud", "a placeholder"); try NSFileProviderManager.writePlaceholder(at: place, withMetadata: Note())
    let kept: URL? = await withCheckedContinuation { done in NSFileProviderManager.remove(work, mode: .preserveDownloadedUserData) { url, _ in done.resume(returning: url) } }
    check(kept.map { files.fileExists(atPath: $0.appendingPathComponent(".Note.txt.icloud").path) } == true, "what was there is kept"); check(!files.fileExists(atPath: root.path), "the folder is gone")
    same(try await NSFileProviderManager.domains().map(\.identifier.rawValue), ["../home"], "one is left")
    do { try await manager.signalEnumerator(for: .workingSet); check(false, "a domain that was removed") } catch { same((error as? NSFileProviderError)?.code, .providerDomainNotFound, "a domain that was removed") }
    try await NSFileProviderManager.removeAllDomains(); same(try await NSFileProviderManager.domains().count, 0, "none at the end"); finish("File Provider")
  }
}
