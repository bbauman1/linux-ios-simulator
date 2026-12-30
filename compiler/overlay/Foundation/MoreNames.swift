// Names that apps use and GNUstep doesn't have, or has in another form.
import CoreFoundation

extension NSString.EnumerationOptions { // 0, which the compiler leaves out.
  public static var byLines: Self { [] }
}

extension NSCalendar {
  public struct Identifier: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let gregorian = Self(NSCalendarIdentifierGregorian), buddhist = Self(NSCalendarIdentifierBuddhist), chinese = Self(NSCalendarIdentifierChinese)
    public static let coptic = Self(NSCalendarIdentifierCoptic), hebrew = Self(NSCalendarIdentifierHebrew), ISO8601 = Self(NSCalendarIdentifierISO8601)
    public static let ethiopicAmeteMihret = Self(NSCalendarIdentifierEthiopicAmeteMihret), ethiopicAmeteAlem = Self(NSCalendarIdentifierEthiopicAmeteAlem)
    public static let indian = Self(NSCalendarIdentifierIndian), islamic = Self(NSCalendarIdentifierIslamic), islamicCivil = Self(NSCalendarIdentifierIslamicCivil)
    public static let japanese = Self(NSCalendarIdentifierJapanese), persian = Self(NSCalendarIdentifierPersian), republicOfChina = Self(NSCalendarIdentifierRepublicOfChina)
    public static let islamicTabular = Self(NSCalendarIdentifierIslamicTabular), islamicUmmAlQura = Self(NSCalendarIdentifierIslamicUmmAlQura)
  }
  public convenience init?(identifier: Identifier) { self.init(calendarIdentifier: identifier.rawValue) }
  public convenience init?(calendarIdentifier identifier: Identifier) { self.init(calendarIdentifier: identifier.rawValue) }
  public var calendarIdentifier: Identifier { Identifier(__calendarIdentifier) }
  public class var current: Calendar { .current }
  public class var autoupdatingCurrent: Calendar { .autoupdatingCurrent }
}

extension NSProcessInfo {
  public struct ActivityOptions: OptionSet, Sendable {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
    public static let idleDisplaySleepDisabled = Self(rawValue: 1 << 40), idleSystemSleepDisabled = Self(rawValue: 1 << 20)
    public static let suddenTerminationDisabled = Self(rawValue: 1 << 14), automaticTerminationDisabled = Self(rawValue: 1 << 15)
    public static let userInitiated = Self(rawValue: 0x00FF_FFFF | 1 << 20), userInitiatedAllowingIdleSystemSleep = Self(rawValue: 0x00FF_FFFF & ~(1 << 20))
    public static let background = Self(rawValue: 0xFF), latencyCritical = Self(rawValue: 0xFF_0000_0000), userInteractive: Self = [.userInitiated, .latencyCritical]
  }
  public var isiOSAppOnMac: Bool { false }
  public var isMacCatalystApp: Bool { false }
  /// Nothing sleeps here, so an activity only has to be an object.
  public func beginActivity(options: ActivityOptions = [], reason: String) -> any NSObjectProtocol { NSObject() }
  public func performActivity(options: ActivityOptions = [], reason: String, using block: () -> Void) { block() }
}

extension URL {
  /// Apps reach every file that the system lets them, so there is nothing to ask for.
  public func startAccessingSecurityScopedResource() -> Bool { true }
  public func stopAccessingSecurityScopedResource() {}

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
    return lstat(path, &s) == 0 ? (UInt64(truncatingIfNeeded: s.st_dev as Int32), s.st_ino as UInt64) : nil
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

extension NSURL {
  public func resourceValues(forKeys keys: [URLResourceKey]) throws -> [URLResourceKey: Any] { try (self as URL).resourceValues(forKeys: Set(keys)).allValues }
}

/// Files that a cloud keeps. No file here is one.
public struct URLUbiquitousItemDownloadingStatus: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let current = Self(rawValue: "NSURLUbiquitousItemDownloadingStatusCurrent"), downloaded = Self(rawValue: "NSURLUbiquitousItemDownloadingStatusDownloaded")
  public static let notDownloaded = Self(rawValue: "NSURLUbiquitousItemDownloadingStatusNotDownloaded")
}
extension URLResourceValues {
  public var ubiquitousItemDownloadingStatus: URLUbiquitousItemDownloadingStatus? { nil }
  public var ubiquitousItemIsDownloading: Bool? { nil }
  public var ubiquitousItemIsUploaded: Bool? { nil }
  public var ubiquitousItemIsUploading: Bool? { nil }
  public var ubiquitousItemHasUnresolvedConflicts: Bool? { nil }
  public var ubiquitousItemDownloadingError: NSError? { nil }
  public var ubiquitousItemUploadingError: NSError? { nil }
}
extension NSDecimalNumber {
  public convenience init(value: Double) { self.init(string: "\(value)") }
  public convenience init(value: Float) { self.init(string: "\(value)") }
  public convenience init(value: Int) { self.init(string: "\(value)") }
}

// MARK: Numbers out of NSNumber
extension Int {
  public init(truncating number: NSNumber) { self.init(truncatingIfNeeded: number.int64Value) }
  /// Nil if the number doesn't fit without a change.
  public init?(exactly number: NSNumber) { self.init(truncating: number); if !NSNumber(value: self).isEqual(number) { return nil } }
}
extension Int8 {
  public init(truncating number: NSNumber) { self.init(truncatingIfNeeded: number.int64Value) }
  /// Nil if the number doesn't fit without a change.
  public init?(exactly number: NSNumber) { self.init(truncating: number); if !NSNumber(value: self).isEqual(number) { return nil } }
}
extension Int16 {
  public init(truncating number: NSNumber) { self.init(truncatingIfNeeded: number.int64Value) }
  /// Nil if the number doesn't fit without a change.
  public init?(exactly number: NSNumber) { self.init(truncating: number); if !NSNumber(value: self).isEqual(number) { return nil } }
}
extension Int32 {
  public init(truncating number: NSNumber) { self.init(truncatingIfNeeded: number.int64Value) }
  /// Nil if the number doesn't fit without a change.
  public init?(exactly number: NSNumber) { self.init(truncating: number); if !NSNumber(value: self).isEqual(number) { return nil } }
}
extension Int64 {
  public init(truncating number: NSNumber) { self.init(truncatingIfNeeded: number.int64Value) }
  /// Nil if the number doesn't fit without a change.
  public init?(exactly number: NSNumber) { self.init(truncating: number); if !NSNumber(value: self).isEqual(number) { return nil } }
}
extension UInt {
  public init(truncating number: NSNumber) { self.init(truncatingIfNeeded: number.uint64Value) }
  /// Nil if the number doesn't fit without a change.
  public init?(exactly number: NSNumber) { self.init(truncating: number); if !NSNumber(value: self).isEqual(number) { return nil } }
}
extension UInt8 {
  public init(truncating number: NSNumber) { self.init(truncatingIfNeeded: number.uint64Value) }
  /// Nil if the number doesn't fit without a change.
  public init?(exactly number: NSNumber) { self.init(truncating: number); if !NSNumber(value: self).isEqual(number) { return nil } }
}
extension UInt16 {
  public init(truncating number: NSNumber) { self.init(truncatingIfNeeded: number.uint64Value) }
  /// Nil if the number doesn't fit without a change.
  public init?(exactly number: NSNumber) { self.init(truncating: number); if !NSNumber(value: self).isEqual(number) { return nil } }
}
extension UInt32 {
  public init(truncating number: NSNumber) { self.init(truncatingIfNeeded: number.uint64Value) }
  /// Nil if the number doesn't fit without a change.
  public init?(exactly number: NSNumber) { self.init(truncating: number); if !NSNumber(value: self).isEqual(number) { return nil } }
}
extension UInt64 {
  public init(truncating number: NSNumber) { self.init(truncatingIfNeeded: number.uint64Value) }
  /// Nil if the number doesn't fit without a change.
  public init?(exactly number: NSNumber) { self.init(truncating: number); if !NSNumber(value: self).isEqual(number) { return nil } }
}
extension Double {
  public init(truncating number: NSNumber) { self = number.doubleValue }
  public init?(exactly number: NSNumber) { self = number.doubleValue; if !isNaN, !NSNumber(value: self).isEqual(number) { return nil } }
}
extension Float {
  public init(truncating number: NSNumber) { self = number.floatValue }
  public init?(exactly number: NSNumber) { self = number.floatValue; if !isNaN, !NSNumber(value: self).isEqual(number) { return nil } }
}
extension Bool {
  public init(truncating number: NSNumber) { self = number.boolValue }
  public init?(exactly number: NSNumber) {
    guard number.doubleValue == 0 || number.doubleValue == 1 else { return nil }
    self = number.boolValue
  }
}

// MARK: Texts and addresses in drag and drop, and on the pasteboard
extension NSString: NSItemProviderReading, NSItemProviderWriting {
  public static var readableTypeIdentifiersForItemProvider: [String] { String.readableTypeIdentifiersForItemProvider }
  public static var writableTypeIdentifiersForItemProvider: [String] { String.writableTypeIdentifiersForItemProvider }
  public static func object(withItemProviderData data: Data, typeIdentifier: String) throws -> Self {
    self.init(string: try String.object(withItemProviderData: data, typeIdentifier: typeIdentifier))
  }
  public func loadData(withTypeIdentifier type: String, forItemProviderCompletionHandler handler: @escaping @Sendable (Data?, Error?) -> Void) -> Progress? {
    (self as String).loadData(withTypeIdentifier: type, forItemProviderCompletionHandler: handler)
  }
}
extension NSURL: NSItemProviderReading, NSItemProviderWriting {
  public static var readableTypeIdentifiersForItemProvider: [String] { URL.readableTypeIdentifiersForItemProvider }
  public static var writableTypeIdentifiersForItemProvider: [String] { URL.writableTypeIdentifiersForItemProvider }
  public static func object(withItemProviderData data: Data, typeIdentifier: String) throws -> Self {
    let url = try URL.object(withItemProviderData: data, typeIdentifier: typeIdentifier)
    guard let made = self.init(string: url.absoluteString) else { throw NSItemProvider.problem(.unexpectedValueClassError) }
    return made
  }
  public func loadData(withTypeIdentifier type: String, forItemProviderCompletionHandler handler: @escaping @Sendable (Data?, Error?) -> Void) -> Progress? {
    (self as URL).loadData(withTypeIdentifier: type, forItemProviderCompletionHandler: handler)
  }
}

extension PropertyListSerialization { public typealias ReadOptions = MutabilityOptions; public typealias WriteOptions = Int }

/// See main-loop.c. The program ends itself when its main function returns.
@_cdecl("sim_run_main_loop") public func _runMainLoop() {
  while true { autoreleasepool { if !RunLoop.main.run(mode: .default, before: .distantFuture) { usleep(1000) } } }
}

/// Shared sources call it in the defaults of optional methods, for the source rewriter of the other compiler. Nobody asks here.
public func _simMissing(_ name: StaticString = #function) {}
