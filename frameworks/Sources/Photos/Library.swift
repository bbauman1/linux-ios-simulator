@_exported import AVFoundation  // as on Apple's side: apps that import PhotosUI alone ask for the camera
import CoreLocation
import FoundationAdditions
@_exported import _PhotosCore
import UIKit
// Permission, changes, and who hears about them. The user is asked once; with SIM_PHOTOS_ACCESS=allow|deny|limited that is the answer, without a question.

public enum PHAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, authorized, limited }
public enum PHAccessLevel: Int, Sendable { case addOnly = 1, readWrite }

public let PHPhotosErrorDomain = "PHPhotosErrorDomain"
public struct PHPhotosError: CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable {
    case internalError = -1, userCancelled = 3072, libraryVolumeOffline = 3114, relinquishingLibraryBundleToWriter = 3142, switchingSystemPhotoLibrary = 3143, networkAccessRequired = 3164, networkError = 3169
    case identifierNotFound = 3201, multipleIdentifiersFound = 3202, changeNotSupported = 3300, operationInterrupted = 3301, invalidResource = 3302, missingResource = 3303, notEnoughSpace = 3305, requestNotSupportedForAsset = 3306
    case persistentChangeTokenExpired = 3105, persistentChangeDetailsUnavailable = 3210, accessRestricted = 3310, accessUserDenied = 3311
    public static func ~= (code: Code, error: any Error) -> Bool { (error as? PHPhotosError)?.code == code }
  }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { PHPhotosErrorDomain }
  public var errorCode: Int { code.rawValue }
  public static let internalError = Code.internalError, userCancelled = Code.userCancelled, libraryVolumeOffline = Code.libraryVolumeOffline, relinquishingLibraryBundleToWriter = Code.relinquishingLibraryBundleToWriter
  public static let switchingSystemPhotoLibrary = Code.switchingSystemPhotoLibrary, networkAccessRequired = Code.networkAccessRequired, networkError = Code.networkError, identifierNotFound = Code.identifierNotFound
  public static let multipleIdentifiersFound = Code.multipleIdentifiersFound, changeNotSupported = Code.changeNotSupported, operationInterrupted = Code.operationInterrupted, invalidResource = Code.invalidResource
  public static let missingResource = Code.missingResource, notEnoughSpace = Code.notEnoughSpace, requestNotSupportedForAsset = Code.requestNotSupportedForAsset, persistentChangeTokenExpired = Code.persistentChangeTokenExpired
  public static let persistentChangeDetailsUnavailable = Code.persistentChangeDetailsUnavailable, accessRestricted = Code.accessRestricted, accessUserDenied = Code.accessUserDenied
}

public protocol PHPhotoLibraryChangeObserver: AnyObject { func photoLibraryDidChange(_ changeInstance: PHChange) }
public protocol PHPhotoLibraryAvailabilityObserver: AnyObject { func photoLibraryDidBecomeUnavailable(_ photoLibrary: PHPhotoLibrary) }

private final class State: @unchecked Sendable {
  static let shared = State()
  let lock = NSRecursiveLock(), queue = DispatchQueue(label: "Photos.changes")
  var asked = false, observers: [() -> (any PHPhotoLibraryChangeObserver)?] = []
  /// The work of the change block that runs now
  var steps: [(inout Notes) throws -> Void]?
  private init() {
    NotificationCenter.default.addObserver(forName: _PhotoLibrary.didChange, object: nil, queue: nil) { [weak self] _ in self?.tell() }
  }
  private var isTelling = false
  func tell() {
    lock.lock(); let skip = steps != nil || isTelling; if !skip { isTelling = true }; lock.unlock()
    if skip { return }
    queue.async { [self] in
      lock.lock(); isTelling = false; let all = observers.compactMap { $0() }; lock.unlock()
      let change = PHChange()
      for o in all { o.photoLibraryDidChange(change) }
      PHPhotoLibrary.tellPersistentObservers()
    }
  }
}
extension PHPhotoLibrary {
  private static var setting: String { ProcessInfo.processInfo.environment["SIM_PHOTOS_ACCESS"] ?? "" }
  static var isReadable: Bool { [.authorized, .limited].contains(authorizationStatus(for: .readWrite)) }
  public class func authorizationStatus(for accessLevel: PHAccessLevel) -> PHAuthorizationStatus {
    switch setting { case "deny": .denied; case "limited": accessLevel == .addOnly ? .authorized : .limited; case "allow" where State.shared.asked: .authorized; default: kept(accessLevel) }
  }
  public class func authorizationStatus() -> PHAuthorizationStatus { let s = authorizationStatus(for: .readWrite); return s == .limited ? .authorized : s }
  @preconcurrency public class func requestAuthorization(for accessLevel: PHAccessLevel, handler: @escaping @Sendable (PHAuthorizationStatus) -> Void) {
    let finish: @Sendable () -> Void = { State.shared.asked = true; State.shared.queue.async { handler(authorizationStatus(for: accessLevel)) } }
    guard setting.isEmpty, authorizationStatus(for: accessLevel) == .notDetermined else { return finish() }
    let isAdding = accessLevel == .addOnly
    simulatorAsk(forAccessTo: isAdding ? "photos-adding" : "photos", purposes: isAdding ? ["NSPhotoLibraryAddUsageDescription"] : ["NSPhotoLibraryUsageDescription"],
                 title: "“\(simulatorAppName)” Would Like to \(isAdding ? "Add to your Photos" : "Access Your Photo Library")", allow: isAdding ? "Allow" : "Allow Full Access") { UserDefaults.standard.set($0, forKey: key(accessLevel)); finish() }
  }
  /// Changes ask by themselves when nobody asked before, as on iOS. Without a screen nobody could answer, so they go ahead.
  fileprivate static func beforeAdding(_ then: @escaping @Sendable (Bool) -> Void) {
    guard authorizationStatus(for: .addOnly) == .notDetermined, simulatorCanAsk || !setting.isEmpty else { return then(![.denied, .restricted].contains(authorizationStatus(for: .addOnly))) }
    requestAuthorization(for: .addOnly) { then($0 == .authorized) }
  }
  private class func key(_ level: PHAccessLevel) -> String { "SimulatorPhotosAccess\(level.rawValue)" }
  /// Who may read may also add.
  private class func kept(_ level: PHAccessLevel) -> PHAuthorizationStatus {
    if UserDefaults.standard.bool(forKey: key(.readWrite)) { return .authorized }
    return (UserDefaults.standard.object(forKey: key(level)) as? Bool).map { $0 ? .authorized : .denied } ?? .notDetermined
  }
  public class func requestAuthorization(for accessLevel: PHAccessLevel) async -> PHAuthorizationStatus { await withCheckedContinuation { c in requestAuthorization(for: accessLevel) { c.resume(returning: $0) } } }
  @preconcurrency public class func requestAuthorization(_ handler: @escaping @Sendable (PHAuthorizationStatus) -> Void) { requestAuthorization(for: .readWrite) { _ in handler(authorizationStatus()) } }

  public var unavailabilityReason: (any Error)? { nil }
  public func register(_ observer: any PHPhotoLibraryChangeObserver) { let s = State.shared; s.lock.lock(); s.observers.removeAll { $0() == nil }; s.observers.append { [weak observer] in observer }; s.lock.unlock() }
  public func unregisterChangeObserver(_ observer: any PHPhotoLibraryChangeObserver) { let s = State.shared; s.lock.lock(); s.observers.removeAll { $0() == nil || $0() === observer }; s.lock.unlock() }
  public func register(_ observer: any PHPhotoLibraryAvailabilityObserver) {}
  public func unregisterAvailabilityObserver(_ observer: any PHPhotoLibraryAvailabilityObserver) {}

  public func performChangesAndWait(_ changeBlock: () -> Void) throws {
    guard ![.denied, .restricted].contains(Self.authorizationStatus(for: .addOnly)) else { throw PHPhotosError(.accessUserDenied) }
    let s = State.shared
    s.lock.lock()
    s.steps = []
    changeBlock()
    defer { s.steps = nil; s.lock.unlock(); s.tell() }
    var notes = Notes.read()
    for step in s.steps ?? [] { try step(&notes) }
    try notes.write()
  }
  @preconcurrency public func performChanges(_ changeBlock: @escaping @Sendable () -> Void, completionHandler: (@Sendable (Bool, (any Error)?) -> Void)? = nil) {
    Self.beforeAdding { _ in
      State.shared.queue.async { do { try self.performChangesAndWait(changeBlock); completionHandler?(true, nil) } catch { completionHandler?(false, error) } }
    }
  }
  @preconcurrency public func performChanges(_ changeBlock: @escaping @Sendable () -> Void) async throws {
    try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in performChanges(changeBlock) { _, e in if let e { c.resume(throwing: e) } else { c.resume() } } }
  }
}

/// For UIKit's UIImageWriteToSavedPhotosAlbum, which needs the same permission.
@_cdecl("simAskToAddPhotos") public func _askToAddPhotos(_ context: UnsafeMutableRawPointer, _ answer: @escaping @convention(c) (UnsafeMutableRawPointer, Bool) -> Void) {
  let address = UInt(bitPattern: context)
  PHPhotoLibrary.beforeAdding { answer(UnsafeMutableRawPointer(bitPattern: address)!, $0) }
}

// MARK: Changes

open class PHChangeRequest: NSObject, @unchecked Sendable {
  static func later(_ step: @escaping (inout Notes) throws -> Void) {
    precondition(State.shared.steps != nil, "This method can only be called from inside of -[PHPhotoLibrary performChanges:completionHandler:] or -[PHPhotoLibrary performChangesAndWait:error:]")
    State.shared.steps!.append(step)
  }
}
/// Stands for a picture or album until it is there, and then has its identifier.
open class PHObjectPlaceholder: PHObject, @unchecked Sendable {}

open class PHAssetChangeRequest: PHChangeRequest, @unchecked Sendable {
  fileprivate let id: String
  private let isNew: Bool
  fileprivate init(id: String, isNew: Bool) { self.id = id; self.isNew = isNew }
  public convenience init(for asset: PHAsset) { self.init(id: asset.localIdentifier, isNew: false) }
  open var placeholderForCreatedAsset: PHObjectPlaceholder? { isNew ? PHObjectPlaceholder(id) : nil }
  open var creationDate: Date? { didSet { let d = creationDate, id = id; Self.later { _ in if let d, let a = _PhotoLibrary.shared.asset(id: id) { try FileManager.default.setAttributes([.modificationDate: d], ofItemAtPath: a.url.path) } } } }
  open var isFavorite = false { didSet { let on = isFavorite, id = id; Self.later { if on { $0.favorites.insert(id) } else { $0.favorites.remove(id) } } } }
  /// Accepted, but a folder has no place for them
  open var isHidden = false, location: CLLocation?
  open func revertAssetContentToOriginal() {}
  /// Puts the picture that the app has written in the place of the old one, which isn't kept.
  open var contentEditingOutput: PHContentEditingOutput? {
    didSet {
      guard let url = contentEditingOutput?.renderedContentURL else { return }
      let id = id, film = contentEditingOutput?.film
      Self.later { _ in
        guard let d = try? Data(contentsOf: url), !d.isEmpty else { throw PHPhotosError(.invalidResource) }
        try d.write(to: _PhotoLibrary.shared.folder.appendingPathComponent(id), options: .atomic)
        guard let old = _PhotoLibrary.shared.asset(id: id)?.film else { return }
        // A Live Photo whose film the app didn't change as well becomes a plain picture, as its two parts no longer belong together.
        try FileManager.default.removeItem(at: old)
        if let film, FileManager.default.fileExists(atPath: film.path) { try FileManager.default.copyItem(at: film, to: old) }
      }
    }
  }

  fileprivate static func name(_ type: UTType) -> String { "IMG_\(UUID().uuidString.prefix(8)).\(type.preferredFilenameExtension ?? "png")" }
  fileprivate static func save(_ id: String, _ data: @escaping () throws -> Data?) {
    later { _ in
      guard let d = try data() else { throw PHPhotosError(.invalidResource) }
      try d.write(to: _PhotoLibrary.shared.folder.appendingPathComponent(id), options: .atomic)
    }
  }
  open class func creationRequestForAsset(from image: UIImage) -> Self {
    let r = PHAssetChangeRequest(id: name(.png), isNew: true)
    save(r.id) { image.pngData() }
    return unsafeDowncast(r, to: Self.self)
  }
  private static func file(_ url: URL) -> PHAssetChangeRequest? {
    guard let type = UTType(filenameExtension: url.pathExtension), FileManager.default.isReadableFile(atPath: url.path) else { return nil }
    let r = PHAssetChangeRequest(id: name(type), isNew: true)
    save(r.id) { try Data(contentsOf: url) }
    return r
  }
  open class func creationRequestForAssetFromImage(atFileURL fileURL: URL) -> Self? { file(fileURL).map { unsafeDowncast($0, to: Self.self) } }
  open class func creationRequestForAssetFromVideo(atFileURL fileURL: URL) -> Self? { file(fileURL).map { unsafeDowncast($0, to: Self.self) } }
  open class func deleteAssets(_ assets: any NSFastEnumeration) { delete(assets._items.compactMap { ($0 as? PHAsset)?.localIdentifier }) }
  private static func delete(_ ids: [String]) {
    later { notes in
      for id in ids {
        if let a = _PhotoLibrary.shared.asset(id: id) { try FileManager.default.removeItem(at: a.url); if let film = a.film { try? FileManager.default.removeItem(at: film) } }
        notes.favorites.remove(id)
        for k in notes.albums.keys { notes.albums[k]!.assets.removeAll { $0 == id } }
      }
    }
  }
}

public enum PHAssetResourceType: Int, Sendable { case photo = 1, video, audio, alternatePhoto, fullSizePhoto, fullSizeVideo, adjustmentData, adjustmentBasePhoto, pairedVideo, fullSizePairedVideo, adjustmentBasePairedVideo, adjustmentBaseVideo, photoProxy = 19 }
open class PHAssetResourceCreationOptions: NSObject, @unchecked Sendable {
  open var contentType: UTType? { get { uniformTypeIdentifier.flatMap { UTType($0) } } set { uniformTypeIdentifier = newValue?.identifier } }
  open var originalFilename: String?, uniformTypeIdentifier: String?, shouldMoveFile = false
}
open class PHAssetCreationRequest: PHAssetChangeRequest, @unchecked Sendable {
  private var final: String?
  open class func forAsset() -> Self { unsafeDowncast(PHAssetCreationRequest(id: "IMG_\(UUID().uuidString.prefix(8))", isNew: true), to: Self.self) }
  open override var placeholderForCreatedAsset: PHObjectPlaceholder? { PHObjectPlaceholder(final ?? id) }
  open class func supportsAssetResourceTypes(_ types: [NSNumber]) -> Bool { [[1], [2], [1, 9]].contains(types.map(\.intValue).sorted()) }
  private func add(_ type: PHAssetResourceType, _ options: PHAssetResourceCreationOptions?, _ guess: UTType?, _ data: @escaping () throws -> Data?) {
    if type == .pairedVideo { Self.save(id + ".mov", data); return }  // the film of a Live Photo
    guard final == nil, type == .photo || type == .video else { return }
    let t = options?.uniformTypeIdentifier.flatMap { UTType($0) } ?? guess ?? (type == .video ? .mpeg4Movie : .jpeg)
    final = id + "." + (t.preferredFilenameExtension ?? "jpg")
    Self.save(final!, data)
  }
  open func addResource(with type: PHAssetResourceType, data: Data, options: PHAssetResourceCreationOptions?) {
    let isPNG = data.starts(with: [0x89, 0x50, 0x4E, 0x47]), isGIF = data.starts(with: [0x47, 0x49, 0x46])
    add(type, options, type == .photo ? isPNG ? .png : isGIF ? .gif : .jpeg : nil) { data }
  }
  open func addResource(with type: PHAssetResourceType, fileURL: URL, options: PHAssetResourceCreationOptions?) {
    let moves = options?.shouldMoveFile == true
    add(type, options, UTType(filenameExtension: fileURL.pathExtension)) { let d = try Data(contentsOf: fileURL); if moves { try FileManager.default.removeItem(at: fileURL) }; return d }
  }
}

open class PHAssetCollectionChangeRequest: PHChangeRequest, @unchecked Sendable {
  private let id: String, isNew: Bool
  private init(id: String, isNew: Bool) { self.id = id; self.isNew = isNew }
  public convenience init?(for assetCollection: PHAssetCollection) { guard assetCollection.canPerform(.addContent) else { return nil }; self.init(id: assetCollection.localIdentifier, isNew: false) }
  public convenience init?(for assetCollection: PHAssetCollection, assets: PHFetchResult<PHAsset>) { self.init(for: assetCollection) }
  open var placeholderForCreatedAssetCollection: PHObjectPlaceholder { PHObjectPlaceholder(id) }
  open var title = "" { didSet { let t = title, id = id; Self.later { $0.albums[id]?.title = t } } }
  open class func creationRequestForAssetCollection(withTitle title: String) -> Self {
    let r = PHAssetCollectionChangeRequest(id: UUID().uuidString, isNew: true), id = r.id
    later { $0.albums[id] = .init(title: title, assets: []) }
    return unsafeDowncast(r, to: Self.self)
  }
  open class func deleteAssetCollections(_ collections: any NSFastEnumeration) { let ids = ids(collections); later { n in ids.forEach { n.albums[$0] = nil }; n.leave(ids) } }
  fileprivate static func ids(_ list: any NSFastEnumeration) -> [String] { list._items.compactMap { ($0 as? PHObject)?.localIdentifier } }
  private func add(_ ids: [String], at place: Int? = nil) { let id = id; Self.later { n in guard var a = n.albums[id]?.assets else { return }; a.removeAll(where: ids.contains); a.insert(contentsOf: ids, at: min(place ?? a.count, a.count)); n.albums[id]!.assets = a } }
  private func remove(_ ids: [String]) { let id = id; Self.later { $0.albums[id]?.assets.removeAll(where: ids.contains) } }
  open func addAssets(_ assets: any NSFastEnumeration) { add(Self.ids(assets)) }
  open func insertAssets(_ assets: any NSFastEnumeration, at indexes: IndexSet) { add(Self.ids(assets), at: indexes.first) }
  open func removeAssets(_ assets: any NSFastEnumeration) { remove(Self.ids(assets)) }
}

extension Notes {
  /// Takes albums and folders out of the folders they are in.
  mutating func leave(_ ids: [String]) { for k in (folders ?? [:]).keys { folders![k]!.children.removeAll(where: ids.contains) } }
}
open class PHCollectionListChangeRequest: PHChangeRequest, @unchecked Sendable {
  private let id: String
  /// What the folder holds after the steps so far, for places given as numbers. nil without a fetch result, as then only whole collections are named.
  private var shown: [String]?
  private init(id: String, shown: [String]?) { self.id = id; self.shown = shown }
  public convenience init?(for collectionList: PHCollectionList) { self.init(for: collectionList, childCollections: PHCollection.fetchCollections(in: collectionList, options: nil)) }
  public convenience init?(for collectionList: PHCollectionList, childCollections: PHFetchResult<PHCollection>) {
    guard collectionList.canPerform(.addContent) else { return nil }
    self.init(id: collectionList.localIdentifier, shown: childCollections.list.map(\.localIdentifier))
  }
  open var placeholderForCreatedCollectionList: PHObjectPlaceholder { PHObjectPlaceholder(id) }
  open var title = "" { didSet { let t = title, id = id; Self.later { $0.folders?[id]?.title = t } } }
  open class func creationRequestForCollectionList(withTitle title: String) -> Self {
    let id = UUID().uuidString
    later { if $0.folders == nil { $0.folders = [:] }; $0.folders![id] = .init(title: title, children: []) }
    return unsafeDowncast(PHCollectionListChangeRequest(id: id, shown: []), to: Self.self)
  }
  /// The albums and folders in them stay, one level higher in the list.
  open class func deleteCollectionLists(_ collectionLists: any NSFastEnumeration) { let ids = PHAssetCollectionChangeRequest.ids(collectionLists); later { n in ids.forEach { n.folders?[$0] = nil }; n.leave(ids) } }
  private func change(_ step: (inout [String]) -> Void) {
    var list = shown ?? []; step(&list); shown = list
    let id = id; Self.later { n in guard n.folders?[id] != nil else { return }; n.leave(list); n.folders![id]!.children = list }
  }
  private func add(_ ids: [String], at place: Int?) { change { l in l.removeAll(where: ids.contains); l.insert(contentsOf: ids, at: min(place ?? l.count, l.count)) } }
  open func addChildCollections(_ collections: any NSFastEnumeration) { add(PHAssetCollectionChangeRequest.ids(collections), at: nil) }
  open func insertChildCollections(_ collections: any NSFastEnumeration, at indexes: IndexSet) { let ids = PHAssetCollectionChangeRequest.ids(collections); change { l in l.removeAll(where: ids.contains); for (i, id) in zip(indexes, ids) { l.insert(id, at: min(i, l.count)) } } }
  open func removeChildCollections(_ collections: any NSFastEnumeration) { let ids = PHAssetCollectionChangeRequest.ids(collections); change { $0.removeAll(where: ids.contains) } }
  open func removeChildCollections(at indexes: IndexSet) { change { l in for i in indexes.reversed() where i < l.count { l.remove(at: i) } } }
  open func replaceChildCollections(at indexes: IndexSet, withChildCollections collections: any NSFastEnumeration) { let ids = PHAssetCollectionChangeRequest.ids(collections); change { l in for (i, id) in zip(indexes, ids) where i < l.count { l[i] = id } } }
  open func moveChildCollections(at indexes: IndexSet, to toIndex: Int) { change { l in let moved = indexes.filter { $0 < l.count }.map { l[$0] }; l.removeAll(where: moved.contains); l.insert(contentsOf: moved, at: min(toIndex, l.count)) } }
}

/// Fetches again, and says what is different.
open class PHChange: NSObject, @unchecked Sendable {
  open func changeDetails<T: PHObject>(for object: T) -> PHObjectChangeDetails<T>? {
    guard let old = object as? PHAsset else { return nil }
    let new = PHAsset.fetchAssets(withLocalIdentifiers: [old.localIdentifier], options: nil).firstObject
    let isSame = new?.isFavorite == old.isFavorite && new?.creationDate == old.creationDate
    return isSame ? nil : PHObjectChangeDetails(object, new as? T, new.map { $0.creationDate != old.creationDate } ?? false)
  }
  open func changeDetails<T>(for fetchResult: PHFetchResult<T>) -> PHFetchResultChangeDetails<T>? {
    guard let new = fetchResult.again?() else { return nil }
    let d = PHFetchResultChangeDetails(from: fetchResult, to: new, changedObjects: [])
    return d.isSame ? nil : d
  }
}
open class PHObjectChangeDetails<ObjectType: PHObject>: NSObject, @unchecked Sendable {
  public let objectBeforeChanges: ObjectType, objectAfterChanges: ObjectType?, assetContentChanged: Bool
  init(_ a: ObjectType, _ b: ObjectType?, _ content: Bool) { objectBeforeChanges = a; objectAfterChanges = b; assetContentChanged = content }
  open var objectWasDeleted: Bool { objectAfterChanges == nil }
}
open class PHFetchResultChangeDetails<ObjectType: AnyObject>: NSObject, @unchecked Sendable {
  public let fetchResultBeforeChanges: PHFetchResult<ObjectType>, fetchResultAfterChanges: PHFetchResult<ObjectType>
  public let removedIndexes: IndexSet?, insertedIndexes: IndexSet?, changedIndexes: IndexSet?
  public let hasMoves: Bool
  private let given: [ObjectType]
  public init(from a: PHFetchResult<ObjectType>, to b: PHFetchResult<ObjectType>, changedObjects: [ObjectType]) {
    func id(_ o: ObjectType) -> String { (o as? PHObject)?.localIdentifier ?? "\(ObjectIdentifier(o))" }
    let old = a.list.map(id), new = b.list.map(id), before = Dictionary(zip(old, a.list)) { x, _ in x }, now = Set(new)
    removedIndexes = IndexSet(old.indices.filter { !now.contains(old[$0]) }); insertedIndexes = IndexSet(new.indices.filter { before[new[$0]] == nil })
    changedIndexes = IndexSet(new.indices.filter { i in
      if changedObjects.contains(where: { id($0) == new[i] }) { return true }
      guard let x = before[new[i]] as? PHAsset, let y = b.list[i] as? PHAsset else { return false }
      return x.isFavorite != y.isFavorite || x.creationDate != y.creationDate
    })
    hasMoves = old.filter(now.contains) != new.filter { before[$0] != nil }
    fetchResultBeforeChanges = a; fetchResultAfterChanges = b; given = changedObjects
  }
  var isSame: Bool { removedIndexes!.isEmpty && insertedIndexes!.isEmpty && changedIndexes!.isEmpty && !hasMoves }
  open var hasIncrementalChanges: Bool { true }
  open var removedObjects: [ObjectType] { fetchResultBeforeChanges.objects(at: removedIndexes!) }
  open var insertedObjects: [ObjectType] { fetchResultAfterChanges.objects(at: insertedIndexes!) }
  open var changedObjects: [ObjectType] { fetchResultAfterChanges.objects(at: changedIndexes!) }
  /// One at a time, in the order of the new result, over a list from which the removed are gone and to which the new are added
  open func enumerateMoves(_ handler: (Int, Int) -> Void) {
    let new = fetchResultAfterChanges.list
    func same(_ a: ObjectType, _ b: ObjectType) -> Bool { (a as? NSObject)?.isEqual(b) ?? (a === b) }
    var now = fetchResultBeforeChanges.list.enumerated().filter { !removedIndexes!.contains($0.offset) }.map(\.element)
    for i in insertedIndexes! { now.insert(new[i], at: min(i, now.count)) }
    for i in new.indices where !same(now[i], new[i]) {
      guard let from = now.indices.first(where: { $0 > i && same(now[$0], new[i]) }) else { continue }
      handler(from, i); now.insert(now.remove(at: from), at: i)
    }
  }
}
