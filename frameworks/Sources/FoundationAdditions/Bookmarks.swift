import Foundation
import Glibc

// Bookmarks: data that finds a file again.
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
  private struct Bookmark: Codable { var path: String, device: UInt64, file: UInt64 }
  private static func identity(_ path: String) -> (device: UInt64, file: UInt64)? {
    var s = stat()
    return lstat(path, &s) == 0 ? (UInt64(s.st_dev), UInt64(s.st_ino)) : nil
  }
  /// The path, and which file it was. Unlike Apple's, a bookmark doesn't find a file that has moved.
  public func bookmarkData(options: BookmarkCreationOptions = [], includingResourceValuesForKeys keys: Set<URLResourceKey>? = nil, relativeTo url: URL? = nil) throws -> Data {
    guard isFileURL, let id = Self.identity(path) else { throw CocoaError(.fileNoSuchFile, userInfo: [NSURLErrorKey: self]) }
    return try JSONEncoder().encode(Bookmark(path: path, device: id.device, file: id.file))
  }
  public init(resolvingBookmarkData data: Data, options: BookmarkResolutionOptions = [], relativeTo url: URL? = nil, bookmarkDataIsStale: inout Bool) throws {
    guard let mark = try? JSONDecoder().decode(Bookmark.self, from: data) else { throw CocoaError(.fileReadCorruptFile) }
    guard let id = Self.identity(mark.path) else { throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: mark.path]) }
    bookmarkDataIsStale = id != (mark.device, mark.file)
    self.init(fileURLWithPath: mark.path)
  }
}
