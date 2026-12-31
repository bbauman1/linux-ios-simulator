import Foundation
import _PhotosCore

// What changed since a token that the app kept, also since an earlier run. A token holds what the library looked like, so all changes since
// then come as one, and a picture that came and went in between is left out.

public enum PHObjectType: Int, Sendable { case asset = 1, assetCollection, collectionList }

public final class PHPersistentChangeToken: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
  struct Look: Codable, Equatable {
    /// The state of each picture and album, by identifier
    var assets: [String: String] = [:], albums: [String: String] = [:]
    static func now() -> Look {
      let notes = Notes.read()
      var look = Look()
      for a in _PhotoLibrary.shared.assets() { look.assets[a.id] = "\(a.date.timeIntervalSince1970) \(notes.favorites.contains(a.id))" }
      for (id, album) in notes.albums { look.albums[id] = ([album.title] + album.assets).joined(separator: "\n") }
      return look
    }
  }
  let look: Look
  init(_ look: Look) { self.look = look }
  public static var supportsSecureCoding: Bool { true }
  public func encode(with coder: NSCoder) { if let d = try? JSONEncoder().encode(look) { coder.encode(d as NSData, forKey: "library") } }
  public init?(coder: NSCoder) {
    guard let d = coder.decodeObject(of: NSData.self, forKey: "library"), let look = try? JSONDecoder().decode(Look.self, from: d as Data) else { return nil }
    self.look = look
  }
  public func copy(with zone: NSZone? = nil) -> Any { self }
  public override func isEqual(_ object: Any?) -> Bool { (object as? PHPersistentChangeToken)?.look == look }
  public override var hash: Int { look.assets.count &* 31 &+ look.albums.count }
}

open class PHPersistentObjectChangeDetails: NSObject, @unchecked Sendable {
  public let objectType: PHObjectType
  public let insertedLocalIdentifiers: Set<String>, updatedLocalIdentifiers: Set<String>, deletedLocalIdentifiers: Set<String>
  init(_ type: PHObjectType, _ old: [String: String], _ new: [String: String]) {
    objectType = type
    insertedLocalIdentifiers = Set(new.keys).subtracting(old.keys); deletedLocalIdentifiers = Set(old.keys).subtracting(new.keys)
    updatedLocalIdentifiers = Set(new.keys.filter { old[$0] != nil && old[$0] != new[$0] })
  }
}

open class PHPersistentChange: NSObject, @unchecked Sendable {
  public let changeToken: PHPersistentChangeToken
  private let old: PHPersistentChangeToken.Look
  init(from old: PHPersistentChangeToken.Look, to new: PHPersistentChangeToken) { self.old = old; changeToken = new }
  open func changeDetails(for objectType: PHObjectType) throws -> PHPersistentObjectChangeDetails {
    switch objectType {
    case .asset: .init(objectType, old.assets, changeToken.look.assets)
    case .assetCollection: .init(objectType, old.albums, changeToken.look.albums)
    case .collectionList: .init(objectType, [:], [:])
    }
  }
}

open class PHPersistentChangeFetchResult: NSObject, Sequence, @unchecked Sendable {
  private let changes: [PHPersistentChange]
  init(_ changes: [PHPersistentChange]) { self.changes = changes }
  open func enumerateChanges(_ block: (PHPersistentChange, UnsafeMutablePointer<ObjCBool>) -> Void) {
    var stop = ObjCBool(false)
    for c in changes { block(c, &stop); if stop.boolValue { return } }
  }
  public func makeIterator() -> IndexingIterator<[PHPersistentChange]> { changes.makeIterator() }
}

public protocol PHPhotoLibraryPersistentChangesObserver: AnyObject { func photoLibraryPersistentChangesDidUpdate(_ photoLibrary: PHPhotoLibrary) }

private final class Watchers: @unchecked Sendable {
  static let shared = Watchers()
  let lock = NSLock()
  var list: [() -> (any PHPhotoLibraryPersistentChangesObserver)?] = []
}
extension PHPhotoLibrary {
  public var currentChangeToken: PHPersistentChangeToken { PHPersistentChangeToken(.now()) }
  public func fetchPersistentChanges(since token: PHPersistentChangeToken) throws -> PHPersistentChangeFetchResult {
    guard Self.isReadable else { throw PHPhotosError(.accessUserDenied) }
    let now = currentChangeToken
    return PHPersistentChangeFetchResult(now == token ? [] : [PHPersistentChange(from: token.look, to: now)])
  }
  public func register(_ observer: any PHPhotoLibraryPersistentChangesObserver) {
    let w = Watchers.shared
    w.lock.withLock { w.list.removeAll { $0() == nil }; w.list.append { [weak observer] in observer } }
  }
  public func unregisterPersistentChangesObserver(_ observer: any PHPhotoLibraryPersistentChangesObserver) {
    let w = Watchers.shared
    w.lock.withLock { w.list.removeAll { $0() == nil || $0() === observer } }
  }
  static func tellPersistentObservers() {
    let all = Watchers.shared.lock.withLock { Watchers.shared.list.compactMap { $0() } }
    for o in all { o.photoLibraryPersistentChangesDidUpdate(.shared()) }
  }
}
