import Foundation

/// A bookmark finds a file again, also after it was renamed inside its folder. It holds the path and the file's number on its disk.
extension URL {
  public struct BookmarkCreationOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let minimalBookmark = Self(rawValue: 1 << 9), suitableForBookmarkFile = Self(rawValue: 1 << 10), withoutImplicitSecurityScope = Self(rawValue: 1 << 29)
  }
  public struct BookmarkResolutionOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let withoutUI = Self(rawValue: 1 << 8), withoutMounting = Self(rawValue: 1 << 9), withoutImplicitStartAccessing = Self(rawValue: 1 << 15)
  }
  private struct Bookmark: Codable { var path: String, isFolder: Bool, number: UInt64, created: Int64? }
  private static func number(_ path: String) -> UInt64? { (try? FileManager.default.attributesOfItem(atPath: path))?[.systemFileNumber].flatMap { ($0 as? NSNumber)?.uint64Value } }

  /// When the file was made, in nanoseconds. Foundation's creationDate changes with each write on Linux, so this asks statx, which Swift's Glibc doesn't show.
  private static func created(_ path: String) -> Int64? {
    typealias Statx = @convention(c) (CInt, UnsafePointer<CChar>, CInt, CUnsignedInt, UnsafeMutableRawPointer) -> CInt
    guard let symbol = dlsym(nil, "statx") else { return nil }
    let birth: CUnsignedInt = 0x800
    return withUnsafeTemporaryAllocation(byteCount: 256, alignment: 8) { answer in
      guard unsafeBitCast(symbol, to: Statx.self)(AT_FDCWD, path, 0, birth, answer.baseAddress!) == 0, answer.load(as: CUnsignedInt.self) & birth != 0 else { return nil }
      return answer.load(fromByteOffset: 80, as: Int64.self) * 1_000_000_000 + Int64(answer.load(fromByteOffset: 88, as: UInt32.self))
    }
  }
  /// Whether the marked file itself is at a path. A disk gives the number of a deleted file to a new one, so the time it was made counts too.
  private static func holds(_ mark: Bookmark, _ path: String) -> Bool { number(path) == mark.number && (mark.created == nil || created(path) == mark.created) }

  public func bookmarkData(options: BookmarkCreationOptions = [], includingResourceValuesForKeys keys: Set<URLResourceKey>? = nil, relativeTo url: URL? = nil) throws -> Data {
    let path = standardizedFileURL.path
    guard isFileURL, let number = Self.number(path) else { throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: path]) }
    var isFolder: ObjCBool = false
    _ = FileManager.default.fileExists(atPath: path, isDirectory: &isFolder)
    return try PropertyListEncoder().encode(Bookmark(path: path, isFolder: isFolder.boolValue, number: number, created: Self.created(path)))
  }
  public init(resolvingBookmarkData data: Data, options: BookmarkResolutionOptions = [], relativeTo url: URL? = nil, bookmarkDataIsStale isStale: inout Bool) throws {
    guard let mark = try? PropertyListDecoder().decode(Bookmark.self, from: data) else { throw CocoaError(.fileReadCorruptFile) }
    isStale = false
    if Self.holds(mark, mark.path) { self.init(fileURLWithPath: mark.path, isDirectory: mark.isFolder); return }
    let folder = (mark.path as NSString).deletingLastPathComponent
    guard let name = (try? FileManager.default.contentsOfDirectory(atPath: folder))?.first(where: { Self.holds(mark, folder + "/" + $0) }) else {
      // Saving often replaces a file by a new one of the same name.
      guard FileManager.default.fileExists(atPath: mark.path) else { throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: mark.path]) }
      isStale = true
      self.init(fileURLWithPath: mark.path, isDirectory: mark.isFolder); return
    }
    isStale = true
    self.init(fileURLWithPath: folder + "/" + name, isDirectory: mark.isFolder)
  }
}
