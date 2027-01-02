import CoreGraphics
@_exported import CoreLocation
@_exported import _PhotosCore
import FoundationAdditions
import UIKit
// The photo library as PHAsset and its relatives show it. What is in it comes from one folder, see _PhotosCore.
// Folders in that folder are albums. Favorites and albums that the app makes are noted in a hidden file next to the pictures.

public enum PHAssetMediaType: Int, Sendable { case unknown, image, video, audio }
public struct PHAssetMediaSubtype: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let photoPanorama = Self(rawValue: 1), photoHDR = Self(rawValue: 2), photoScreenshot = Self(rawValue: 4), photoLive = Self(rawValue: 8), photoDepthEffect = Self(rawValue: 16), spatialMedia = Self(rawValue: 1 << 10)
  public static let videoStreamed = Self(rawValue: 1 << 16), videoHighFrameRate = Self(rawValue: 1 << 17), videoTimelapse = Self(rawValue: 1 << 18), videoScreenRecording = Self(rawValue: 1 << 19), videoCinematic = Self(rawValue: 1 << 21)
}
public struct PHAssetSourceType: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let typeUserLibrary = Self(rawValue: 1), typeCloudShared = Self(rawValue: 2), typeiTunesSynced = Self(rawValue: 4)
}
public struct PHAssetBurstSelectionType: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let autoPick = Self(rawValue: 1), userPick = Self(rawValue: 2)
}
public enum PHAssetEditOperation: Int, Sendable { case delete = 1, content, properties }
public enum PHAssetPlaybackStyle: Int, Sendable { case unsupported, image, imageAnimated, livePhoto, video, videoLooping }

open class PHObject: NSObject, NSCopying, _KeyValueReadable, @unchecked Sendable {
  public let localIdentifier: String
  init(_ id: String) { localIdentifier = id }
  open func copy(with zone: NSZone? = nil) -> Any { self }
  open override func isEqual(_ object: Any?) -> Bool { (object as? PHObject).map { $0.localIdentifier == localIdentifier && type(of: $0) == type(of: self) } ?? false }
  open override var hash: Int { localIdentifier.hashValue }
  /// What predicates and sort descriptors ask for
  /*override*/ public func value(forKey key: String) -> Any? { key == "localIdentifier" ? localIdentifier : nil }
}

open class PHAsset: PHObject, @unchecked Sendable {
  let asset: _PhotoAsset
  public let isFavorite: Bool
  private let size: CGSize
  init(_ a: _PhotoAsset, _ notes: Notes) {
    asset = a; isFavorite = notes.favorites.contains(a.id)
    size = a.isVideo ? Movie.facts(a).size : a.pixelSize ?? .zero
    super.init(a.id)
  }
  open var mediaType: PHAssetMediaType { asset.isVideo ? .video : .image }
  open var mediaSubtypes: PHAssetMediaSubtype { asset.film == nil ? [] : .photoLive }
  open var playbackStyle: PHAssetPlaybackStyle { asset.film != nil ? .livePhoto : asset.isVideo ? .video : asset.type == .gif ? .imageAnimated : .image }
  open var pixelWidth: Int { Int(size.width) }
  open var pixelHeight: Int { Int(size.height) }
  open var creationDate: Date? { asset.date }
  open var modificationDate: Date? { asset.date }
  open var addedDate: Date? { asset.date }
  open var location: CLLocation? { asset.place }
  /// Read from the picture each time it is asked for
  open var extendedMetadata: PHAssetExtendedMetadata { PHAssetExtendedMetadata(asset) }
  open var duration: TimeInterval { asset.isVideo ? Movie.facts(asset).duration : 0 }
  open var isHidden: Bool { false }
  open var hasAdjustments: Bool { false }
  open var adjustmentFormatIdentifier: String? { nil }
  open var contentType: UTType? { asset.type }
  open var sourceType: PHAssetSourceType { .typeUserLibrary }
  open var burstIdentifier: String? { nil }
  open var burstSelectionTypes: PHAssetBurstSelectionType { [] }
  open var representsBurst: Bool { false }
  open func canPerform(_ operation: PHAssetEditOperation) -> Bool { operation != .content || mediaType == .image }
  public override func value(forKey key: String) -> Any? {
    switch key {
    case "mediaType": mediaType.rawValue
    case "mediaSubtype", "mediaSubtypes": Int(mediaSubtypes.rawValue)
    case "pixelWidth": pixelWidth
    case "pixelHeight": pixelHeight
    case "creationDate", "modificationDate", "addedDate": asset.date
    case "duration": duration
    case "favorite", "isFavorite": isFavorite
    case "hidden", "isHidden": false
    case "burstIdentifier": nil
    default: super.value(forKey: key)
    }
  }

  /// The order without descriptors: the oldest first, as on a device.
  private static func fetch(_ options: PHFetchOptions?, _ include: (PHAsset) -> Bool) -> PHFetchResult<PHAsset> {
    guard PHPhotoLibrary.isReadable else { return PHFetchResult([]) }
    let notes = Notes.read()
    return PHFetchResult(PHFetchOptions.apply(options, to: _PhotoLibrary.shared.assets().reversed().map { PHAsset($0, notes) }.filter(include)))
  }
  open class func fetchAssets(with options: PHFetchOptions?) -> PHFetchResult<PHAsset> { remembering(options) { fetch(options) { _ in true } } }
  open class func fetchAssets(with mediaType: PHAssetMediaType, options: PHFetchOptions?) -> PHFetchResult<PHAsset> { remembering(options) { fetch(options) { $0.mediaType == mediaType } } }
  open class func fetchAssets(withLocalIdentifiers identifiers: [String], options: PHFetchOptions?) -> PHFetchResult<PHAsset> { let ids = Set(identifiers); return remembering(options) { fetch(options) { ids.contains($0.localIdentifier) } } }
  /// Addresses of the older AssetsLibrary, which name the picture in their query
  open class func fetchAssets(withALAssetURLs assetURLs: [URL], options: PHFetchOptions?) -> PHFetchResult<PHAsset> {
    fetchAssets(withLocalIdentifiers: assetURLs.compactMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "id" }?.value }, options: options)
  }
  open class func fetchAssets(in collection: PHAssetCollection, options: PHFetchOptions?) -> PHFetchResult<PHAsset> { remembering(options) { fetch(options) { collection.contains($0) } } }
  open class func fetchKeyAssets(in collection: PHAssetCollection, options: PHFetchOptions?) -> PHFetchResult<PHAsset>? {
    let one = PHFetchOptions(); one.fetchLimit = 1; one.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
    return fetchAssets(in: collection, options: one)
  }
  open class func fetchAssets(withBurstIdentifier burstIdentifier: String, options: PHFetchOptions?) -> PHFetchResult<PHAsset> { PHFetchResult([]) }
  private static func remembering(_ options: PHFetchOptions?, _ fetch: @escaping () -> PHFetchResult<PHAsset>) -> PHFetchResult<PHAsset> { let r = fetch(); r.again = fetch; return r }
}

open class PHFetchOptions: NSObject, NSCopying, @unchecked Sendable {
  open var predicate: NSPredicate?, sortDescriptors: [NSSortDescriptor]?, fetchLimit = 0
  open var includeHiddenAssets = false, includeAllBurstAssets = false, includeAssetSourceTypes: PHAssetSourceType = [], wantsIncrementalChangeDetails = true, prefetchAssetExtendedMetadata = false
  open func copy(with zone: NSZone? = nil) -> Any { let o = PHFetchOptions(); o.predicate = predicate; o.sortDescriptors = sortDescriptors; o.fetchLimit = fetchLimit; return o }
  static func apply<T: PHObject>(_ o: PHFetchOptions?, to list: [T]) -> [T] {
    guard let o else { return list }
    var r = list
    if let p = o.predicate { r = r.filter { p.evaluate(with: $0) } }
    if let order = o.sortDescriptors, !order.isEmpty {
      r = r.enumerated().sorted { a, b in
        for d in order { switch d._order(a.element, b.element) { case .orderedAscending: return true; case .orderedDescending: return false; case .orderedSame: continue } }
        return a.offset < b.offset
      }.map(\.element)
    }
    return o.fetchLimit > 0 ? Array(r.prefix(o.fetchLimit)) : r
  }
}
open class PHFetchResult<ObjectType: AnyObject>: NSObject, NSCopying, NSFastEnumeration, @unchecked Sendable {
  let list: [ObjectType]
  #if SIM_OBJC_RUNTIME
  private lazy var looped = list as NSArray
  open func countByEnumerating(with state: UnsafeMutablePointer<NSFastEnumerationState>, objects: AutoreleasingUnsafeMutablePointer<AnyObject>, count: Int) -> Int {
    looped.countByEnumerating(with: state, objects: objects, count: count)
  }
  #else
  public var _items: [Any] { list }
  #endif
  var again: (() -> PHFetchResult<ObjectType>)?
  init(_ l: [ObjectType]) { list = l }
  public override init() { list = [] }
  open func copy(with zone: NSZone? = nil) -> Any { self }
  open var count: Int { list.count }
  open var firstObject: ObjectType? { list.first }
  open var lastObject: ObjectType? { list.last }
  open func object(at index: Int) -> ObjectType { list[index] }
  open subscript(index: Int) -> ObjectType { list[index] }
  open func contains(_ object: ObjectType) -> Bool { index(of: object) != NSNotFound }
  open func index(of object: ObjectType) -> Int { list.firstIndex { ($0 as? NSObject)?.isEqual(object) ?? ($0 === object) } ?? NSNotFound }
  open func objects(at indexes: IndexSet) -> [ObjectType] { indexes.map { list[$0] } }
  open func enumerateObjects(_ block: (ObjectType, Int, UnsafeMutablePointer<ObjCBool>) -> Void) { enumerateObjects(options: [], using: block) }
  open func enumerateObjects(options: NSEnumerationOptions = [], using block: (ObjectType, Int, UnsafeMutablePointer<ObjCBool>) -> Void) { enumerateObjects(at: IndexSet(list.indices), options: options, using: block) }
  open func enumerateObjects(at indexes: IndexSet, options: NSEnumerationOptions = [], using block: (ObjectType, Int, UnsafeMutablePointer<ObjCBool>) -> Void) {
    var stop = ObjCBool(false)
    for i in options.contains(.reverse) ? Array(indexes.reversed()) : Array(indexes) { block(list[i], i, &stop); if stop.boolValue { return } }
  }
  open func countOfAssets(with mediaType: PHAssetMediaType) -> Int { list.count { ($0 as? PHAsset)?.mediaType == mediaType } }
}

// MARK: Albums

public enum PHAssetCollectionType: Int, Sendable { case album = 1, smartAlbum, moment }
public enum PHAssetCollectionSubtype: Int, Sendable {
  case albumRegular = 2, albumSyncedEvent, albumSyncedFaces, albumSyncedAlbum, albumImported
  case albumMyPhotoStream = 100, albumCloudShared
  case smartAlbumGeneric = 200, smartAlbumPanoramas, smartAlbumVideos, smartAlbumFavorites, smartAlbumTimelapses, smartAlbumAllHidden, smartAlbumRecentlyAdded, smartAlbumBursts, smartAlbumSlomoVideos, smartAlbumUserLibrary
  case smartAlbumSelfPortraits, smartAlbumScreenshots, smartAlbumDepthEffect, smartAlbumLivePhotos, smartAlbumAnimated, smartAlbumLongExposures, smartAlbumUnableToUpload, smartAlbumRAW, smartAlbumCinematic, smartAlbumSpatial, smartAlbumScreenRecordings
  case any = 9_223_372_036_854_775_807
}
public enum PHCollectionListType: Int, Sendable { case momentList = 1, folder, smartFolder }
public enum PHCollectionListSubtype: Int, Sendable { case momentListCluster = 1, momentListYear, regularFolder = 100, smartFolderEvents = 200, smartFolderFaces, any = 9_223_372_036_854_775_807 }
public enum PHCollectionEditOperation: Int, Sendable { case deleteContent = 1, removeContent, addContent, createContent, rearrangeContent, delete, rename }

open class PHCollection: PHObject, @unchecked Sendable {
  public let localizedTitle: String?
  init(_ id: String, _ title: String?) { localizedTitle = title; super.init(id) }
  open var canContainAssets: Bool { true }
  open var canContainCollections: Bool { false }
  open func canPerform(_ anOperation: PHCollectionEditOperation) -> Bool { false }
  public override func value(forKey key: String) -> Any? { key == "localizedTitle" || key == "title" ? localizedTitle : super.value(forKey: key) }
  open class func fetchTopLevelUserCollections(with options: PHFetchOptions?) -> PHFetchResult<PHCollection> {
    let fetch = { () -> PHFetchResult<PHCollection> in
      let inside = Set((Notes.read().folders ?? [:]).values.flatMap(\.children))
      let all: [PHCollection] = PHAssetCollection.albums(nil) + PHCollectionList.all()
      return PHFetchResult(PHFetchOptions.apply(options, to: all.filter { !inside.contains($0.localIdentifier) }))
    }
    let r = fetch(); r.again = fetch; return r
  }
  /// The albums and folders in a folder, in the order the app gave them
  open class func fetchCollections(in collectionList: PHCollectionList, options: PHFetchOptions?) -> PHFetchResult<PHCollection> {
    let id = collectionList.localIdentifier
    let fetch = { () -> PHFetchResult<PHCollection> in
      let all: [PHCollection] = PHAssetCollection.albums(nil) + PHCollectionList.all(), named = Dictionary(all.map { ($0.localIdentifier, $0) }) { a, _ in a }
      return PHFetchResult(PHFetchOptions.apply(options, to: (Notes.read().folders?[id]?.children ?? []).compactMap { named[$0] }))
    }
    let r = fetch(); r.again = fetch; return r
  }
}
/// Folders that hold albums and other folders. Apps make them, and they are noted like albums.
open class PHCollectionList: PHCollection, @unchecked Sendable {
  public let collectionListType: PHCollectionListType, collectionListSubtype: PHCollectionListSubtype
  override init(_ id: String, _ title: String?) { collectionListType = .folder; collectionListSubtype = .regularFolder; super.init(id, title) }
  open var startDate: Date? { nil }
  open var endDate: Date? { nil }
  open var localizedLocationNames: [String] { [] }
  open override var canContainAssets: Bool { false }
  open override var canContainCollections: Bool { true }
  open override func canPerform(_ o: PHCollectionEditOperation) -> Bool { Notes.read().folders?[localIdentifier] != nil }
  static func all() -> [PHCollectionList] {
    guard PHPhotoLibrary.isReadable else { return [] }
    return (Notes.read().folders ?? [:]).sorted { $0.value.title < $1.value.title }.map { PHCollectionList($0.key, $0.value.title) }
  }
  private static func some(_ options: PHFetchOptions?, _ fits: @escaping (PHCollectionList) -> Bool) -> PHFetchResult<PHCollectionList> {
    let fetch = { PHFetchResult(PHFetchOptions.apply(options, to: all().filter(fits))) }
    let r = fetch(); r.again = fetch; return r
  }
  open class func fetchCollectionLists(with collectionListType: PHCollectionListType, subtype: PHCollectionListSubtype, options: PHFetchOptions?) -> PHFetchResult<PHCollectionList> { some(options) { $0.collectionListType == collectionListType && (subtype == .any || $0.collectionListSubtype == subtype) } }
  open class func fetchCollectionLists(withLocalIdentifiers identifiers: [String], options: PHFetchOptions?) -> PHFetchResult<PHCollectionList> { some(options) { identifiers.contains($0.localIdentifier) } }
  open class func fetchCollectionListsContaining(_ collection: PHCollection, options: PHFetchOptions?) -> PHFetchResult<PHCollectionList> {
    let id = collection.localIdentifier
    return some(options) { Notes.read().folders?[$0.localIdentifier]?.children.contains(id) == true }
  }
}
open class PHAssetCollection: PHCollection, @unchecked Sendable {
  /// One without anything in it, for apps that need a placeholder
  public convenience init() { self.init("", "", .album, .albumRegular) { _ in false } }
  public let assetCollectionType: PHAssetCollectionType, assetCollectionSubtype: PHAssetCollectionSubtype
  private let has: (PHAsset) -> Bool
  init(_ id: String, _ title: String, _ type: PHAssetCollectionType, _ subtype: PHAssetCollectionSubtype, _ has: @escaping (PHAsset) -> Bool) { assetCollectionType = type; assetCollectionSubtype = subtype; self.has = has; super.init(id, title) }
  func contains(_ a: PHAsset) -> Bool { has(a) }
  private var all: PHFetchResult<PHAsset> { PHAsset.fetchAssets(in: self, options: nil) }
  /// Counted at once, though a device may say NSNotFound here
  open var estimatedAssetCount: Int { all.count }
  open var startDate: Date? { all.firstObject?.creationDate }
  open var endDate: Date? { all.lastObject?.creationDate }
  open var approximateLocation: CLLocation? { nil }
  open var localizedLocationNames: [String] { [] }
  open override func canPerform(_ o: PHCollectionEditOperation) -> Bool { assetCollectionType == .album && Notes.read().albums[localIdentifier] != nil }

  static let smart: [PHAssetCollection] = [
    PHAssetCollection("recents", "Recents", .smartAlbum, .smartAlbumUserLibrary) { _ in true },
    PHAssetCollection("favorites", "Favorites", .smartAlbum, .smartAlbumFavorites) { $0.isFavorite },
    PHAssetCollection("videos", "Videos", .smartAlbum, .smartAlbumVideos) { $0.mediaType == .video },
    PHAssetCollection("added", "Recently Added", .smartAlbum, .smartAlbumRecentlyAdded) { ($0.creationDate ?? .distantPast) > Date(timeIntervalSinceNow: -30 * 86_400) },
    PHAssetCollection("animated", "Animated", .smartAlbum, .smartAlbumAnimated) { $0.playbackStyle == .imageAnimated },
    PHAssetCollection("screenshots", "Screenshots", .smartAlbum, .smartAlbumScreenshots) { _ in false },
    PHAssetCollection("selfies", "Selfies", .smartAlbum, .smartAlbumSelfPortraits) { _ in false },
    PHAssetCollection("panoramas", "Panoramas", .smartAlbum, .smartAlbumPanoramas) { _ in false },
    PHAssetCollection("live", "Live Photos", .smartAlbum, .smartAlbumLivePhotos) { $0.asset.film != nil },
  ]
  static func albums(_ options: PHFetchOptions?) -> [PHAssetCollection] {
    guard PHPhotoLibrary.isReadable else { return [] }
    let folders = Set(_PhotoLibrary.shared.assets().compactMap { $0.id.contains("/") ? String($0.id[..<$0.id.lastIndex(of: "/")!]) : nil }).sorted()
    var r = folders.map { f in PHAssetCollection("folder:" + f, f.split(separator: "/").last.map(String.init) ?? f, .album, .albumRegular) { $0.localIdentifier.hasPrefix(f + "/") && !$0.localIdentifier.dropFirst(f.count + 1).contains("/") } }
    for (id, album) in Notes.read().albums.sorted(by: { $0.value.title < $1.value.title }) { let ids = Set(album.assets); r.append(PHAssetCollection(id, album.title, .album, .albumRegular) { ids.contains($0.localIdentifier) }) }
    return PHFetchOptions.apply(options, to: r)
  }
  open class func fetchAssetCollections(with type: PHAssetCollectionType, subtype: PHAssetCollectionSubtype, options: PHFetchOptions?) -> PHFetchResult<PHAssetCollection> {
    let fetch = { () -> PHFetchResult<PHAssetCollection> in
      let list = type == .album ? albums(options) : type == .smartAlbum && PHPhotoLibrary.isReadable ? PHFetchOptions.apply(options, to: smart) : []
      return PHFetchResult(list.filter { subtype == .any || $0.assetCollectionSubtype == subtype })
    }
    let r = fetch(); r.again = fetch; return r
  }
  open class func fetchAssetCollections(withLocalIdentifiers identifiers: [String], options: PHFetchOptions?) -> PHFetchResult<PHAssetCollection> { PHFetchResult((albums(options) + smart).filter { identifiers.contains($0.localIdentifier) }) }
  open class func fetchAssetCollectionsContaining(_ asset: PHAsset, with type: PHAssetCollectionType, options: PHFetchOptions?) -> PHFetchResult<PHAssetCollection> { PHFetchResult((type == .smartAlbum ? smart : albums(options)).filter { $0.contains(asset) }) }
}

/// What a folder of pictures cannot say by itself.
struct Notes: Codable {
  struct Album: Codable { var title: String, assets: [String] }
  struct Folder: Codable { var title: String, children: [String] }
  var favorites: Set<String> = [], albums: [String: Album] = [:]
  /// nil in files from before there were folders
  var folders: [String: Folder]?
  private static var file: URL { _PhotoLibrary.shared.folder.appendingPathComponent(".tapsim-photos.json") }
  static func read() -> Notes { (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(Notes.self, from: $0) } ?? Notes() }
  func write() throws { try JSONEncoder().encode(self).write(to: Self.file, options: .atomic) }
}
