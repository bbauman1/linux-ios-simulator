import Foundation

/// The versions of a file. Other versions come from iCloud, which isn't here, so a file only has its current one.
open class NSFileVersion: NSObject, @unchecked Sendable {
  public struct AddingOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let byMoving = Self(rawValue: 1) }
  public struct ReplacingOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let byMoving = Self(rawValue: 1) }

  public let url: URL
  private let made: Date?
  private init?(file url: URL) {
    guard let values = try? FileManager.default.attributesOfItem(atPath: url.path) else { return nil }
    self.url = url; made = values[.modificationDate] as? Date
  }
  open var localizedName: String? { url.lastPathComponent }
  open var localizedNameOfSavingComputer: String? { nil }
  open var modificationDate: Date? { made }
  open var persistentIdentifier: any NSCoding { url.path as NSString }
  open var isConflict: Bool { false }
  open var isResolved = true
  open var isDiscardable = false
  open var hasLocalContents: Bool { true }
  open var hasThumbnail: Bool { false }

  open class func currentVersionOfItem(at url: URL) -> NSFileVersion? { NSFileVersion(file: url) }
  open class func otherVersionsOfItem(at url: URL) -> [NSFileVersion]? { FileManager.default.fileExists(atPath: url.path) ? [] : nil }
  open class func unresolvedConflictVersionsOfItem(at url: URL) -> [NSFileVersion]? { otherVersionsOfItem(at: url) }
  open class func version(itemAt url: URL, forPersistentIdentifier identifier: Any) -> NSFileVersion? { (identifier as? NSString).map { $0 as String } == url.path ? NSFileVersion(file: url) : nil }
  open class func removeOtherVersionsOfItem(at url: URL) throws {}
  @discardableResult open func replaceItem(at url: URL, options: ReplacingOptions = []) throws -> URL {
    if url.standardizedFileURL == self.url.standardizedFileURL { return url }
    let data = try Data(contentsOf: self.url)
    try data.write(to: url, options: .atomic)
    if options.contains(.byMoving) { try remove() }
    return url
  }
  open func remove() throws { try FileManager.default.removeItem(at: url) }
}
