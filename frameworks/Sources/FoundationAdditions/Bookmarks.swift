import Foundation

// Bookmarks: files that are found again after they were renamed or moved. They hold the path, and the number that the file
// system gives the file, which stays when the file moves. Apple's bookmarks from a device can't be read.

private struct Bookmark: Codable {
  var path: String, inHome: String?, device: UInt64, file: UInt64, created: Int64?
  static let mark = Data("tapsim bookmark 1\n".utf8)
  static func number(_ path: String) -> (UInt64, UInt64)? { var s = stat(); return stat(path, &s) == 0 ? (UInt64(s.st_dev), UInt64(s.st_ino)) : nil }
  /// When the file was made, in nanoseconds. Foundation's creationDate changes with each write on Linux, so this asks statx, which Swift's Glibc doesn't show.
  static func created(_ path: String) -> Int64? {
    typealias Statx = @convention(c) (CInt, UnsafePointer<CChar>, CInt, CUnsignedInt, UnsafeMutableRawPointer) -> CInt
    guard let symbol = dlsym(nil, "statx") else { return nil }
    let birth: CUnsignedInt = 0x800
    return withUnsafeTemporaryAllocation(byteCount: 256, alignment: 8) { answer in
      guard unsafeBitCast(symbol, to: Statx.self)(AT_FDCWD, path, 0, birth, answer.baseAddress!) == 0, answer.load(as: CUnsignedInt.self) & birth != 0 else { return nil }
      return answer.load(fromByteOffset: 80, as: Int64.self) * 1_000_000_000 + Int64(answer.load(fromByteOffset: 88, as: UInt32.self))
    }
  }
  /// Whether the marked file itself is at a path. A disk gives the number of a deleted file to a new one, so the time it was made counts too.
  func isAt(_ p: String) -> Bool { Self.number(p).map { $0 == (device, file) } ?? false && (created == nil || Self.created(p) == created) }
  init(_ url: URL) throws {
    path = url.standardizedFileURL.path; guard url.isFileURL, let (d, f) = Self.number(path) else { throw CocoaError(.fileReadNoSuchFile, userInfo: [NSFilePathErrorKey: url.path]) }
    let home = NSHomeDirectory(); (device, file) = (d, f); created = Self.created(path); inHome = path.hasPrefix(home + "/") ? String(path.dropFirst(home.count + 1)) : nil
  }
  var data: Data { get throws { try Self.mark + JSONEncoder().encode(self) } }
  static func read(_ d: Data) throws -> Bookmark { guard d.starts(with: mark), let b = try? JSONDecoder().decode(Bookmark.self, from: d.dropFirst(mark.count)) else { throw CocoaError(.fileReadCorruptFile) }; return b }
  /// Where the file is now, and whether that is somewhere else
  func found() throws -> (String, Bool) {
    if isAt(path) { return (path, false) }
    if FileManager.default.fileExists(atPath: path) {  // Saving often replaces a file by a new one of the same name.
      let folder = (path as NSString).deletingLastPathComponent
      return (((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []).map { folder + "/" + $0 }.first(where: isAt) ?? path, true)
    }
    if let inHome { let p = NSHomeDirectory() + "/" + inHome; if FileManager.default.fileExists(atPath: p) { return (p, true) } }
    for (folder, deep) in [((path as NSString).deletingLastPathComponent, false), (NSHomeDirectory(), true)] {
      guard let all = FileManager.default.enumerator(atPath: folder) else { continue }; var seen = 0
      while let name = all.nextObject() as? String, seen < 20_000 {
        seen += 1; if !deep { all.skipDescendants() }
        if isAt(folder + "/" + name) { return (folder + "/" + name, true) }
      }
    }
    throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: path])
  }
}

#if !SIM_OBJC_RUNTIME
extension NSURL {
  public class func fileURL(withPath path: String) -> URL { URL(fileURLWithPath: path) }
  public class func fileURL(withPath path: String, isDirectory: Bool) -> URL { URL(fileURLWithPath: path, isDirectory: isDirectory) }
  public class func fileURL(withPath path: String, relativeTo base: URL?) -> URL { URL(fileURLWithPath: path, relativeTo: base) }
}
#endif
extension NSURL {
  public struct BookmarkCreationOptions: OptionSet, Sendable {
    public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let preferFileIDResolution = Self(rawValue: 1 << 8), minimalBookmark = Self(rawValue: 1 << 9), suitableForBookmarkFile = Self(rawValue: 1 << 10), withSecurityScope = Self(rawValue: 1 << 11), securityScopeAllowOnlyReadAccess = Self(rawValue: 1 << 12), withoutImplicitSecurityScope = Self(rawValue: 1 << 29)
  }
  public struct BookmarkResolutionOptions: OptionSet, Sendable {
    public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let withoutUI = Self(rawValue: 1 << 8), withoutMounting = Self(rawValue: 1 << 9), withSecurityScope = Self(rawValue: 1 << 10), withoutImplicitStartAccessing = Self(rawValue: 1 << 15)
  }
}
extension URL {
  public typealias BookmarkCreationOptions = NSURL.BookmarkCreationOptions
  public typealias BookmarkResolutionOptions = NSURL.BookmarkResolutionOptions
  public func bookmarkData(options: BookmarkCreationOptions = [], includingResourceValuesForKeys keys: Set<URLResourceKey>? = nil, relativeTo url: URL? = nil) throws -> Data { try Bookmark(self).data }
  public init(resolvingBookmarkData data: Data, options: BookmarkResolutionOptions = [], relativeTo url: URL? = nil, bookmarkDataIsStale: inout Bool) throws {
    let (path, stale) = try Bookmark.read(data).found(); bookmarkDataIsStale = stale; self.init(fileURLWithPath: path)
  }
  public static func bookmarkData(withContentsOf url: URL) throws -> Data { try Data(contentsOf: url) }
  /// An alias file holds a bookmark. Any other file is its own destination, once links are followed.
  public init(resolvingAliasFileAt url: URL, options: BookmarkResolutionOptions = []) throws {
    if let data = try? Data(contentsOf: url), let (path, _) = try? Bookmark.read(data).found() { self.init(fileURLWithPath: path); return }
    guard try url.checkResourceIsReachable() else { throw CocoaError(.fileNoSuchFile) }
    self = url.resolvingSymlinksInPath()
  }
  public static func writeBookmarkData(_ data: Data, to url: URL) throws { try data.write(to: url) }
  public static func resourceValues(forKeys keys: Set<URLResourceKey>, fromBookmarkData data: Data) -> URLResourceValues? { (try? Bookmark.read(data).found()).flatMap { try? URL(fileURLWithPath: $0.0).resourceValues(forKeys: keys) } }
}
extension NSURL {
  public class func resourceValues(forKeys keys: [URLResourceKey], fromBookmarkData data: Data) -> [URLResourceKey: Any]? { URL.resourceValues(forKeys: Set(keys), fromBookmarkData: data)?.allValues }
}
