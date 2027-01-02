// Files and folders with Apple's types: file attributes, URL resource values, and what NSFileManager lacks.
@_exported import Foundation
import SimDarwin

// These arrive from Objective-C as strings, and turn into the Swift types with `as?`.
extension FileAttributeKey: @retroactive _SwiftNewtypeWrapper, @retroactive _ObjectiveCBridgeable {}
extension FileAttributeType: @retroactive _SwiftNewtypeWrapper, @retroactive _ObjectiveCBridgeable {}
extension FileProtectionType: @retroactive _SwiftNewtypeWrapper, @retroactive _ObjectiveCBridgeable, @retroactive Hashable {}

/// FoundationEssentials has an empty type with this name.
public struct URLResourceKey: Hashable, RawRepresentable, Sendable, _SwiftNewtypeWrapper, _ObjectiveCBridgeable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
  private init(key: String) { rawValue = "NSURL\(key)Key" }
  public static let nameKey = Self(key: "Name"), localizedNameKey = Self(key: "LocalizedName"), pathKey = Self(rawValue: "_NSURLPathKey")
  public static let isRegularFileKey = Self(key: "IsRegularFile"), isDirectoryKey = Self(key: "IsDirectory"), isSymbolicLinkKey = Self(key: "IsSymbolicLink")
  public static let isVolumeKey = Self(key: "IsVolume"), isPackageKey = Self(key: "IsPackage"), isApplicationKey = Self(key: "IsApplication"), isAliasFileKey = Self(key: "IsAliasFile")
  public static let isSystemImmutableKey = Self(key: "IsSystemImmutable"), isUserImmutableKey = Self(key: "IsUserImmutable")
  public static let isHiddenKey = Self(key: "IsHidden"), hasHiddenExtensionKey = Self(key: "HasHiddenExtension")
  public static let creationDateKey = Self(key: "CreationDate"), contentAccessDateKey = Self(key: "ContentAccessDate"), addedToDirectoryDateKey = Self(key: "AddedToDirectoryDate")
  public static let contentModificationDateKey = Self(key: "ContentModificationDate"), attributeModificationDateKey = Self(key: "AttributeModificationDate")
  public static let linkCountKey = Self(key: "LinkCount"), parentDirectoryURLKey = Self(key: "ParentDirectoryURL"), volumeURLKey = Self(key: "Volume")
  public static let typeIdentifierKey = Self(key: "TypeIdentifier"), contentTypeKey = Self(key: "ContentType"), localizedTypeDescriptionKey = Self(key: "LocalizedTypeDescription")
  public static let fileSizeKey = Self(key: "FileSize"), fileAllocatedSizeKey = Self(key: "FileAllocatedSize"), totalFileSizeKey = Self(key: "TotalFileSize")
  public static let totalFileAllocatedSizeKey = Self(key: "TotalFileAllocatedSize"), preferredIOBlockSizeKey = Self(key: "PreferredIOBlockSize")
  public static let fileResourceIdentifierKey = Self(key: "FileResourceIdentifier"), volumeIdentifierKey = Self(key: "VolumeIdentifier"), fileResourceTypeKey = Self(key: "FileResourceType")
  public static let isReadableKey = Self(key: "IsReadable"), isWritableKey = Self(key: "IsWritable"), isExecutableKey = Self(key: "IsExecutable")
  public static let isExcludedFromBackupKey = Self(key: "IsExcludedFromBackup"), fileProtectionKey = Self(key: "FileProtection"), canonicalPathKey = Self(key: "CanonicalPath")
  public static let documentIdentifierKey = Self(key: "DocumentIdentifier"), generationIdentifierKey = Self(key: "GenerationIdentifier"), tagNamesKey = Self(key: "TagNames")
  public static let isUbiquitousItemKey = Self(key: "IsUbiquitousItem"), ubiquitousItemDownloadingStatusKey = Self(key: "UbiquitousItemDownloadingStatus")
  public static let ubiquitousItemHasUnresolvedConflictsKey = Self(key: "UbiquitousItemHasUnresolvedConflicts"), ubiquitousItemIsDownloadingKey = Self(key: "UbiquitousItemIsDownloading"), ubiquitousItemIsUploadedKey = Self(key: "UbiquitousItemIsUploaded")
  public static let ubiquitousItemIsUploadingKey = Self(key: "UbiquitousItemIsUploading"), ubiquitousItemDownloadingErrorKey = Self(key: "UbiquitousItemDownloadingError"), ubiquitousItemUploadingErrorKey = Self(key: "UbiquitousItemUploadingError")
  public static let ubiquitousItemDownloadRequestedKey = Self(key: "UbiquitousItemDownloadRequested"), ubiquitousItemContainerDisplayNameKey = Self(key: "UbiquitousItemContainerDisplayName"), ubiquitousItemIsSharedKey = Self(key: "UbiquitousItemIsShared")
  public static let ubiquitousItemIsExcludedFromSyncKey = Self(key: "UbiquitousItemIsExcludedFromSync")
  public static let volumeTotalCapacityKey = Self(key: "VolumeTotalCapacity"), volumeAvailableCapacityKey = Self(key: "VolumeAvailableCapacity"), volumeNameKey = Self(key: "VolumeName")
  public static let volumeSupportsCaseSensitiveNamesKey = Self(key: "VolumeSupportsCaseSensitiveNames"), volumeSupportsCasePreservedNamesKey = Self(key: "VolumeSupportsCasePreservedNames")
  public static let volumeIsReadOnlyKey = Self(key: "VolumeIsReadOnly"), volumeIsLocalKey = Self(key: "VolumeIsLocal"), volumeSupportsFileCloningKey = Self(key: "VolumeSupportsFileCloning")
  public static let volumeAvailableCapacityForImportantUsageKey = Self(key: "VolumeAvailableCapacityForImportantUsage")
  public static let volumeAvailableCapacityForOpportunisticUsageKey = Self(key: "VolumeAvailableCapacityForOpportunisticUsage")
}
public struct URLFileResourceType: Hashable, RawRepresentable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let namedPipe = Self(rawValue: "NSURLFileResourceTypeNamedPipe"), characterSpecial = Self(rawValue: "NSURLFileResourceTypeCharacterSpecial")
  public static let directory = Self(rawValue: "NSURLFileResourceTypeDirectory"), blockSpecial = Self(rawValue: "NSURLFileResourceTypeBlockSpecial")
  public static let regular = Self(rawValue: "NSURLFileResourceTypeRegular"), symbolicLink = Self(rawValue: "NSURLFileResourceTypeSymbolicLink")
  public static let socket = Self(rawValue: "NSURLFileResourceTypeSocket"), unknown = Self(rawValue: "NSURLFileResourceTypeUnknown")
}

/// Values for the keys that were asked for. The others are nil, and so are those that Linux has no answer to.
public struct URLResourceValues {
  public internal(set) var allValues: [URLResourceKey: Any] = [:]
  var changed: Set<URLResourceKey> = []
  public init() {}
  private func look<T>(_ key: URLResourceKey) -> T? { allValues[key] as? T }
  private mutating func set(_ key: URLResourceKey, _ value: Any?) { allValues[key] = value; changed.insert(key) }
  public var name: String? { get { look(.nameKey) } set { set(.nameKey, newValue) } }
  public var localizedName: String? { look(.localizedNameKey) }
  public var isRegularFile: Bool? { look(.isRegularFileKey) }
  public var isDirectory: Bool? { look(.isDirectoryKey) }
  public var isSymbolicLink: Bool? { look(.isSymbolicLinkKey) }
  public var isVolume: Bool? { look(.isVolumeKey) }
  public var isPackage: Bool? { look(.isPackageKey) }
  public var isApplication: Bool? { look(.isApplicationKey) }
  public var isAliasFile: Bool? { look(.isAliasFileKey) }
  public var isHidden: Bool? { look(.isHiddenKey) }
  public var isReadable: Bool? { look(.isReadableKey) }
  public var isWritable: Bool? { look(.isWritableKey) }
  public var isExecutable: Bool? { look(.isExecutableKey) }
  public var isUbiquitousItem: Bool? { look(.isUbiquitousItemKey) }
  public var isExcludedFromBackup: Bool? { get { look(.isExcludedFromBackupKey) } set { set(.isExcludedFromBackupKey, newValue) } }
  public var creationDate: Date? { get { look(.creationDateKey) } set { set(.creationDateKey, newValue) } }
  public var contentAccessDate: Date? { get { look(.contentAccessDateKey) } set { set(.contentAccessDateKey, newValue) } }
  public var contentModificationDate: Date? { get { look(.contentModificationDateKey) } set { set(.contentModificationDateKey, newValue) } }
  public var attributeModificationDate: Date? { look(.attributeModificationDateKey) }
  public var addedToDirectoryDate: Date? { look(.addedToDirectoryDateKey) }
  public var linkCount: Int? { look(.linkCountKey) }
  public var parentDirectory: URL? { look(.parentDirectoryURLKey) }
  public var fileSize: Int? { look(.fileSizeKey) }
  public var fileAllocatedSize: Int? { look(.fileAllocatedSizeKey) }
  public var totalFileSize: Int? { look(.totalFileSizeKey) }
  public var totalFileAllocatedSize: Int? { look(.totalFileAllocatedSizeKey) }
  public var preferredIOBlockSize: Int? { look(.preferredIOBlockSizeKey) }
  public var fileResourceIdentifier: (any NSCopying & NSSecureCoding & NSObjectProtocol)? { (look(.fileResourceIdentifierKey) as Data?).map { $0 as NSData } }
  public var fileResourceType: URLFileResourceType? { look(.fileResourceTypeKey) }
  public var contentType: UTType? { look(.contentTypeKey) }
  public var typeIdentifier: String? { look(.typeIdentifierKey) }
  public var canonicalPath: String? { look(.canonicalPathKey) }
  public var volumeSupportsCaseSensitiveNames: Bool? { look(.volumeSupportsCaseSensitiveNamesKey) }
  public var volumeSupportsCasePreservedNames: Bool? { look(.volumeSupportsCasePreservedNamesKey) }
  public var volumeIsReadOnly: Bool? { look(.volumeIsReadOnlyKey) }
  public var volumeIsLocal: Bool? { look(.volumeIsLocalKey) }
  public var volumeSupportsFileCloning: Bool? { look(.volumeSupportsFileCloningKey) }
  public var volumeTotalCapacity: Int? { look(.volumeTotalCapacityKey) }
  public var volumeAvailableCapacity: Int? { look(.volumeAvailableCapacityKey) }
  public var volumeAvailableCapacityForImportantUsage: Int64? { look(.volumeAvailableCapacityForImportantUsageKey) }
  public var volumeAvailableCapacityForOpportunisticUsage: Int64? { look(.volumeAvailableCapacityForOpportunisticUsageKey) }
}

private let backupMark = "com.apple.metadata:com_apple_backup_excludeItem"
private func failure(_ url: URL) -> CocoaError { CocoaError(errno == ENOENT ? .fileReadNoSuchFile : errno == EACCES ? .fileReadNoPermission : .fileReadUnknown, userInfo: [NSURLErrorKey: url, NSFilePathErrorKey: url.path]) }

extension URL {
  public func resourceValues(forKeys keys: Set<URLResourceKey>) throws -> URLResourceValues {
    var result = URLResourceValues(), s = stat(), volume = statfs()
    let path = self.path
    guard lstat(path, &s) == 0 else { throw failure(self) }
    let kind = s._mode & UInt32(S_IFMT), isFolder = kind == UInt32(S_IFDIR), isFile = kind == UInt32(S_IFREG)
    let date = { (t: timespec) in Date(timeIntervalSince1970: Double(t.tv_sec) + Double(t.tv_nsec) / 1e9) }
    if keys.contains(where: { $0.rawValue.hasPrefix("NSURLVolume") }), statfs(path, &volume) != 0 { throw failure(self) }
    let free = Int(volume.f_bavail) * Int(volume.f_bsize)
    for key in keys {
      let value: Any?
      switch key {
      case .nameKey, .localizedNameKey: value = lastPathComponent
      case .pathKey: value = path
      case .canonicalPathKey: value = realpath(path, nil).map { p in defer { free_(p) }; return String(cString: p) }
      case .isRegularFileKey: value = isFile
      case .isDirectoryKey: value = isFolder
      case .isSymbolicLinkKey, .isAliasFileKey: value = kind == UInt32(S_IFLNK)
      case .isPackageKey: value = isFolder && ["app", "bundle", "framework", "xcodeproj", "rtfd"].contains(pathExtension)
      case .isApplicationKey: value = isFolder && pathExtension == "app"
      case .isVolumeKey: value = path == "/"
      case .isHiddenKey: value = lastPathComponent.hasPrefix(".")
      case .isSystemImmutableKey, .isUserImmutableKey, .hasHiddenExtensionKey, .isUbiquitousItemKey: value = false
      case .isReadableKey: value = access(path, R_OK) == 0
      case .isWritableKey: value = access(path, W_OK) == 0
      case .isExecutableKey: value = access(path, X_OK) == 0
      case .isExcludedFromBackupKey: value = getxattr(path, backupMark, nil, 0, 0, 0) >= 0
      case .creationDateKey, .addedToDirectoryDateKey: value = date(s.st_birthtimespec)
      case .contentAccessDateKey: value = date(s.st_atimespec)
      case .contentModificationDateKey: value = date(s.st_mtimespec)
      case .attributeModificationDateKey: value = date(s.st_ctimespec)
      case .linkCountKey: value = Int(s.st_nlink)
      case .parentDirectoryURLKey: value = deletingLastPathComponent()
      case .fileSizeKey, .totalFileSizeKey: value = isFolder ? nil : Int(s.st_size as Int64)
      case .fileAllocatedSizeKey, .totalFileAllocatedSizeKey: value = isFolder ? nil : Int(s.st_blocks as Int64) * 512
      case .preferredIOBlockSizeKey: value = Int(s.st_blksize)
      case .fileResourceIdentifierKey: value = withUnsafeBytes(of: (UInt64(truncatingIfNeeded: s.st_dev as Int32), s.st_ino as UInt64)) { Data($0) }
      case .fileResourceTypeKey:
        let types: [UInt32: URLFileResourceType] = [UInt32(S_IFDIR): .directory, UInt32(S_IFREG): .regular, UInt32(S_IFLNK): .symbolicLink, UInt32(S_IFSOCK): .socket,
          UInt32(S_IFIFO): .namedPipe, UInt32(S_IFCHR): .characterSpecial, UInt32(S_IFBLK): .blockSpecial]
        value = types[kind] ?? .unknown
      case .contentTypeKey: value = UTType.ofFile(lastPathComponent, isFolder: isFolder)
      case .typeIdentifierKey: value = UTType.ofFile(lastPathComponent, isFolder: isFolder).identifier
      case .volumeSupportsCaseSensitiveNamesKey, .volumeSupportsCasePreservedNamesKey, .volumeIsLocalKey: value = true  // as Linux's are
      case .volumeIsReadOnlyKey: value = Int32(volume.f_flags) & 1 != 0  // ST_RDONLY
      case .volumeSupportsFileCloningKey: value = false
      case .volumeTotalCapacityKey: value = Int(volume.f_blocks) * Int(volume.f_bsize)
      case .volumeAvailableCapacityKey: value = free
      case .volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityForOpportunisticUsageKey: value = Int64(free)
      default: value = nil
      }
      if let value { result.allValues[key] = value }
    }
    return result
  }
  /// Dates, the name, and whether a backup leaves the file out. Other keys can't change here.
  public mutating func setResourceValues(_ values: URLResourceValues) throws {
    if values.changed.contains(.isExcludedFromBackupKey) {
      let done = values.isExcludedFromBackup == true ? setxattr(path, backupMark, "1", 1, 0, 0) : removexattr(path, backupMark, 0)
      if done != 0, values.isExcludedFromBackup == true || errno != ENOATTR { throw failure(self) }
    }
    if values.changed.contains(.contentModificationDateKey) || values.changed.contains(.contentAccessDateKey) {
      let time = { (d: Date?) in d.map { timespec(tv_sec: Int($0.timeIntervalSince1970.rounded(.down)), tv_nsec: Int(($0.timeIntervalSince1970 - $0.timeIntervalSince1970.rounded(.down)) * 1e9)) } ?? timespec(tv_sec: 0, tv_nsec: 1_073_741_822) }
      if utimensat(AT_FDCWD, path, [time(values.contentAccessDate), time(values.contentModificationDate)], 0) != 0 { throw failure(self) }
    }
    if values.changed.contains(.nameKey), let name = values.name {
      let to = deletingLastPathComponent().appendingPathComponent(name)
      try FileManager.default.moveItem(at: self, to: to); self = to
    }
  }
  public mutating func removeCachedResourceValue(forKey key: URLResourceKey) {}
  public mutating func removeAllCachedResourceValues() {}
  public func checkResourceIsReachable() throws -> Bool { if access(path, F_OK) == 0 { return true }; throw failure(self) }
}
extension NSURL {
  /// What `setResourceValues` can change. Files aren't encrypted or locked here, so those keys change nothing.
  public func setResourceValue(_ value: Any?, forKey key: URLResourceKey) throws { try setResourceValues([key: value as Any]) }
  public func setResourceValues(_ values: [URLResourceKey: Any]) throws {
    var url = self as URL, new = URLResourceValues()
    if let it = values[.isExcludedFromBackupKey] { new.isExcludedFromBackup = it as? Bool }
    if let it = values[.contentModificationDateKey] as? Date { new.contentModificationDate = it }
    if let it = values[.contentAccessDateKey] as? Date { new.contentAccessDate = it }
    if let it = values[.nameKey] as? String { new.name = it }
    try url.setResourceValues(new)
  }
}
private func free_(_ p: UnsafeMutableRawPointer) { Glibc.free(p) }

private func strings(_ a: [FileAttributeKey: Any]) -> [String: Any] {
  Dictionary(uniqueKeysWithValues: a.map { ($0.key.rawValue, ($0.value as? FileAttributeType)?.rawValue ?? ($0.value as? FileProtectionType)?.rawValue ?? $0.value) })
}
// FoundationEssentials calls the reference count NSFileCount.
private func keys(_ a: [AnyHashable: Any]) -> [FileAttributeKey: Any] { Dictionary(uniqueKeysWithValues: a.map { ($0.key as! String == "NSFileReferenceCount" ? .referenceCount : FileAttributeKey(rawValue: $0.key as! String), $0.value) }) }

extension NSFileManager {
  public func attributesOfItem(atPath path: String) throws -> [FileAttributeKey: Any] { keys(try __attributesOfItem(atPath: path)) }
  public func attributesOfFileSystem(forPath path: String) throws -> [FileAttributeKey: Any] { keys(try __attributesOfFileSystem(forPath: path)) }
  public func setAttributes(_ attributes: [FileAttributeKey: Any], ofItemAtPath path: String) throws { try __setAttributes(strings(attributes), ofItemAtPath: path) }
  public func createDirectory(atPath path: String, withIntermediateDirectories parents: Bool, attributes: [FileAttributeKey: Any]? = nil) throws {
    try __createDirectory(atPath: path, withIntermediateDirectories: parents, attributes: attributes.map(strings))
  }
  public func createDirectory(at url: URL, withIntermediateDirectories parents: Bool, attributes: [FileAttributeKey: Any]? = nil) throws {
    try __createDirectory(at: url, withIntermediateDirectories: parents, attributes: attributes.map(strings))
  }
  @discardableResult public func createFile(atPath path: String, contents: Data?, attributes: [FileAttributeKey: Any]? = nil) -> Bool {
    __createFile(atPath: path, contents: contents, attributes: attributes.map(strings))
  }
  public func contentsOfDirectory(at url: URL, includingPropertiesForKeys keys: [URLResourceKey]?, options: DirectoryEnumerationOptions = []) throws -> [URL] {
    try __contentsOfDirectory(at: url, includingPropertiesForKeys: keys?.map(\.rawValue), options: options)
  }
  public func enumerator(at url: URL, includingPropertiesForKeys keys: [URLResourceKey]?, options: DirectoryEnumerationOptions = [],
                         errorHandler: ((URL, any Error) -> Bool)? = nil) -> DirectoryEnumerator? {
    guard fileExists(atPath: url.path) else { return nil }
    return __enumerator(at: url, includingPropertiesForKeys: keys?.map(\.rawValue) ?? [], options: options, errorHandler: errorHandler ?? { _, _ in true })
  }
  public func enumerator(atPath path: String) -> DirectoryEnumerator? { __enumerator(atPath: path) }
  public func subpaths(atPath path: String) -> [String]? { __subpaths(atPath: path) }
  public func subpathsOfDirectory(atPath path: String) throws -> [String] {
    guard fileExists(atPath: path) else { throw CocoaError(.fileReadNoSuchFile, userInfo: [NSFilePathErrorKey: path]) }
    return __subpaths(atPath: path)
  }
  public func destinationOfSymbolicLink(atPath path: String) throws -> String {
    var name = [CChar](repeating: 0, count: 4097)
    guard readlink(path, &name, 4096) >= 0 else { throw failure(URL(fileURLWithPath: path)) }
    return String(cString: name)
  }
  public func createSymbolicLink(at url: URL, withDestinationURL to: URL) throws { try createSymbolicLink(atPath: url.path, withDestinationPath: to.path) }
  /// A folder gets a new folder with links to its files.
  public func linkItem(atPath from: String, toPath to: String) throws {
    var isFolder = false as ObjCBool
    if fileExists(atPath: from, isDirectory: &isFolder), isFolder.boolValue {
      try createDirectory(atPath: to, withIntermediateDirectories: false)
      for name in try contentsOfDirectory(atPath: from) { try linkItem(atPath: "\(from)/\(name)", toPath: "\(to)/\(name)") }
    } else if link(from, to) != 0 {
      throw errno == EEXIST ? CocoaError(.fileWriteFileExists, userInfo: [NSFilePathErrorKey: to]) : failure(URL(fileURLWithPath: from))
    }
  }
  public func linkItem(at from: URL, to: URL) throws { try linkItem(atPath: from.path, toPath: to.path) }
  @discardableResult public func replaceItemAt(_ original: URL, withItemAt new: URL, backupItemName: String? = nil, options: ItemReplacementOptions = []) throws -> URL? {
    let backup = original.deletingLastPathComponent().appendingPathComponent(backupItemName ?? ".\(UUID().uuidString)")
    let exists = fileExists(atPath: original.path)
    if exists { try moveItem(at: original, to: backup) }
    do { try moveItem(at: new, to: original) } catch { if exists { try? moveItem(at: backup, to: original) }; throw error }
    if exists, backupItemName == nil || !options.contains(.withoutDeletingBackupItem) { try? removeItem(at: backup) }
    return original
  }
  public struct ItemReplacementOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let usingNewMetadataOnly = Self(rawValue: 1), withoutDeletingBackupItem = Self(rawValue: 2)
  }
  public func url(for folder: SearchPathDirectory, in domain: SearchPathDomainMask, appropriateFor url: URL?, create: Bool) throws -> URL {
    if folder == .itemReplacementDirectory {
      let new = temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
      try createDirectory(at: new, withIntermediateDirectories: true); return new
    }
    guard let found = urls(for: folder, in: domain).first else { throw CocoaError(.fileNoSuchFile) }
    if create { try createDirectory(at: found, withIntermediateDirectories: true) }
    return found
  }
}
extension NSFileManager.DirectoryEnumerator: Sequence {
  public struct Iterator: IteratorProtocol {
    let files: NSFileManager.DirectoryEnumerator
    public mutating func next() -> Any? { files.nextObject() }
  }
  public func makeIterator() -> Iterator { Iterator(files: self) }
  public var fileAttributes: [FileAttributeKey: Any]? { keys(__fileAttributes()) }
  public var directoryAttributes: [FileAttributeKey: Any]? { keys(__directoryAttributes) }
  public func skipDescendants() { skipDescendents() }
}
