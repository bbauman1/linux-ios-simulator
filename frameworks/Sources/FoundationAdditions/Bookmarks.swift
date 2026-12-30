import Foundation

// Bookmarks: files that are found again after they were renamed or moved. They hold the path, and the number that the file
// system gives the file, which stays when the file moves. Apple's bookmarks from a device can't be read.

private struct Bookmark: Codable {
  var path: String, inHome: String?, device: UInt64, file: UInt64
  static let mark = Data("tapsim bookmark 1\n".utf8)
  static func number(_ path: String) -> (UInt64, UInt64)? { var s = stat(); return stat(path, &s) == 0 ? (UInt64(s.st_dev), UInt64(s.st_ino)) : nil }
  init(_ url: URL) throws {
    path = url.standardizedFileURL.path; guard url.isFileURL, let (d, f) = Self.number(path) else { throw CocoaError(.fileReadNoSuchFile, userInfo: [NSFilePathErrorKey: url.path]) }
    let home = NSHomeDirectory(); (device, file) = (d, f); inHome = path.hasPrefix(home + "/") ? String(path.dropFirst(home.count + 1)) : nil
  }
  var data: Data { get throws { try Self.mark + JSONEncoder().encode(self) } }
  static func read(_ d: Data) throws -> Bookmark { guard d.starts(with: mark), let b = try? JSONDecoder().decode(Bookmark.self, from: d.dropFirst(mark.count)) else { throw CocoaError(.fileReadCorruptFile) }; return b }
  /// Where the file is now, and whether that is somewhere else
  func found() throws -> (String, Bool) {
    if FileManager.default.fileExists(atPath: path) { return (path, false) }
    if let inHome { let p = NSHomeDirectory() + "/" + inHome; if FileManager.default.fileExists(atPath: p) { return (p, true) } }
    for (folder, deep) in [((path as NSString).deletingLastPathComponent, false), (NSHomeDirectory(), true)] {
      guard let all = FileManager.default.enumerator(atPath: folder) else { continue }; var seen = 0
      while let name = all.nextObject() as? String, seen < 20_000 {
        seen += 1; if !deep { all.skipDescendants() }
        if let n = Self.number(folder + "/" + name), n == (device, file) { return (folder + "/" + name, true) }
      }
    }
    throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: path])
  }
}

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
  public static func writeBookmarkData(_ data: Data, to url: URL) throws { try data.write(to: url) }
  public static func resourceValues(forKeys keys: Set<URLResourceKey>, fromBookmarkData data: Data) -> URLResourceValues? { (try? Bookmark.read(data).found()).flatMap { try? URL(fileURLWithPath: $0.0).resourceValues(forKeys: keys) } }
}
