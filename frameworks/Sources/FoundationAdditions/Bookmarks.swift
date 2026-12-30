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
  private struct Bookmark: Codable { var path: String, isFolder: Bool, number: UInt64 }
  private static func number(_ path: String) -> UInt64? { (try? FileManager.default.attributesOfItem(atPath: path))?[.systemFileNumber].flatMap { ($0 as? NSNumber)?.uint64Value } }

  public func bookmarkData(options: BookmarkCreationOptions = [], includingResourceValuesForKeys keys: Set<URLResourceKey>? = nil, relativeTo url: URL? = nil) throws -> Data {
    let path = standardizedFileURL.path
    guard isFileURL, let number = Self.number(path) else { throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: path]) }
    var isFolder: ObjCBool = false
    _ = FileManager.default.fileExists(atPath: path, isDirectory: &isFolder)
    return try PropertyListEncoder().encode(Bookmark(path: path, isFolder: isFolder.boolValue, number: number))
  }
  public init(resolvingBookmarkData data: Data, options: BookmarkResolutionOptions = [], relativeTo url: URL? = nil, bookmarkDataIsStale isStale: inout Bool) throws {
    guard let mark = try? PropertyListDecoder().decode(Bookmark.self, from: data) else { throw CocoaError(.fileReadCorruptFile) }
    isStale = false
    if FileManager.default.fileExists(atPath: mark.path) { self.init(fileURLWithPath: mark.path, isDirectory: mark.isFolder); return }
    let folder = (mark.path as NSString).deletingLastPathComponent
    guard let name = (try? FileManager.default.contentsOfDirectory(atPath: folder))?.first(where: { Self.number(folder + "/" + $0) == mark.number })
    else { throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: mark.path]) }
    isStale = true
    self.init(fileURLWithPath: folder + "/" + name, isDirectory: mark.isFolder)
  }
}
