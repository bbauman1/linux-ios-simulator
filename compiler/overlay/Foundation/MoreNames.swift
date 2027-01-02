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
}

extension NSURL {
  public func resourceValues(forKeys keys: [URLResourceKey]) throws -> [URLResourceKey: Any] { try (self as URL).resourceValues(forKeys: Set(keys)).allValues }
  public func getResourceValue(_ value: AutoreleasingUnsafeMutablePointer<AnyObject?>, forKey key: URLResourceKey) throws {
    value.pointee = try resourceValues(forKeys: [key])[key].map { $0 as AnyObject }
  }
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
  public var ubiquitousItemIsShared: Bool? { nil }
  public var ubiquitousItemDownloadRequested: Bool? { nil }
  public var ubiquitousItemContainerDisplayName: String? { nil }
  public var ubiquitousItemIsDownloading: Bool? { nil }
  public var ubiquitousItemIsUploaded: Bool? { nil }
  public var ubiquitousItemIsUploading: Bool? { nil }
  public var ubiquitousItemHasUnresolvedConflicts: Bool? { nil }
  public var ubiquitousItemDownloadingError: NSError? { nil }
  public var ubiquitousItemUploadingError: NSError? { nil }
}
public let NSHelpAnchorErrorKey = "NSHelpAnchor"
public let NSURLErrorFailingURLPeerTrustErrorKey = "NSURLErrorFailingURLPeerTrustErrorKey"
extension UserDefaults {
  public class var argumentDomain: String { NSArgumentDomain }
  public class var globalDomain: String { NSGlobalDomain }
  public class var registrationDomain: String { NSRegistrationDomain }
}
// Apple's standard library has these without a promise that they stay, but `set.flatMap(Set<Page>.init)` finds them.
extension Set { public init(_immutableCocoaSet set: __owned AnyObject) { self = set as! Set<Element> } }
extension Dictionary { public init(_immutableCocoaDictionary dictionary: __owned AnyObject) { self = dictionary as! [Key: Value] } }
extension NSDecimalNumber {
  public convenience init(value: Double) { self.init(string: "\(value)") }
  public convenience init(value: Float) { self.init(string: "\(value)") }
  public convenience init(value: Int) { self.init(string: "\(value)") }
  public convenience init(value: Int8) { self.init(string: "\(value)") }
  public convenience init(value: Int16) { self.init(string: "\(value)") }
  public convenience init(value: Int32) { self.init(string: "\(value)") }
  public convenience init(value: Int64) { self.init(string: "\(value)") }
  public convenience init(value: UInt) { self.init(string: "\(value)") }
  public convenience init(value: UInt8) { self.init(string: "\(value)") }
  public convenience init(value: UInt16) { self.init(string: "\(value)") }
  public convenience init(value: UInt32) { self.init(string: "\(value)") }
  public convenience init(value: UInt64) { self.init(string: "\(value)") }
  public convenience init(value: Bool) { self.init(string: value ? "1" : "0") }
}
public func NSDecimalIsNotANumber(_ number: UnsafePointer<Decimal>) -> Bool { number.pointee.isNaN }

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

/// With stock Swift, the default of an optional protocol method says with this that nobody implements it. Objective-C knows that by itself.
@inlinable public func _simMissing(_ name: StaticString = #function) {}

extension ProgressUserInfoKey {
  public static let estimatedTimeRemainingKey = Self(rawValue: "NSProgressEstimatedTimeRemainingKey"), throughputKey = Self(rawValue: "NSProgressThroughputKey")
  public static let fileOperationKindKey = Self(rawValue: "NSProgressFileOperationKindKey"), fileURLKey = Self(rawValue: "NSProgressFileURLKey")
  public static let fileTotalCountKey = Self(rawValue: "NSProgressFileTotalCountKey"), fileCompletedCountKey = Self(rawValue: "NSProgressFileCompletedCountKey")
}

extension Scanner {
  @available(*, deprecated, renamed: "scanUpToString(_:)")
  @discardableResult
  public func scanUpTo(_ string: String, into result: UnsafeMutablePointer<NSString?>?) -> Bool {
    guard let text = scanUpToString(string) else { return false }
    result?.pointee = text as NSString; return true
  }
  // GNUstep names these after C's types.
  @available(*, deprecated) @discardableResult public func scanHexInt32(_ result: UnsafeMutablePointer<UInt32>?) -> Bool { if let result { return scanHexInt(result) }; var ignored: UInt32 = 0; return scanHexInt(&ignored) }
  @available(*, deprecated, renamed: "scanUInt64(representation:)")
  @discardableResult
  public func scanHexInt64(_ result: UnsafeMutablePointer<UInt64>?) -> Bool {
    guard let number = scanUInt64(representation: .hexadecimal) else { return false }
    result?.pointee = number; return true
  }
}
/// Stands for System's FilePath in `URL(filePath: "…")`, which can fail.
public struct _FilePathText: ExpressibleByStringLiteral { let text: String; public init(stringLiteral text: String) { self.text = text } }
extension URL { @_disfavoredOverload public init?(filePath path: _FilePathText, directoryHint: DirectoryHint = .inferFromPath) { self.init(filePath: path.text, directoryHint: directoryHint) } }

extension NSMutableCharacterSet {
  private static func changeable(_ set: CharacterSet) -> NSMutableCharacterSet { (set as NSCharacterSet).mutableCopy() as! NSMutableCharacterSet }
  public class func alphanumeric() -> NSMutableCharacterSet { changeable(CharacterSet.alphanumerics) }
  public class func capitalizedLetter() -> NSMutableCharacterSet { changeable(CharacterSet.capitalizedLetters) }
  public class func control() -> NSMutableCharacterSet { changeable(CharacterSet.controlCharacters) }
  public class func decimalDigit() -> NSMutableCharacterSet { changeable(CharacterSet.decimalDigits) }
  public class func decomposable() -> NSMutableCharacterSet { changeable(CharacterSet.decomposables) }
  public class func illegal() -> NSMutableCharacterSet { changeable(CharacterSet.illegalCharacters) }
  public class func letter() -> NSMutableCharacterSet { changeable(CharacterSet.letters) }
  public class func lowercaseLetter() -> NSMutableCharacterSet { changeable(CharacterSet.lowercaseLetters) }
  public class func newline() -> NSMutableCharacterSet { changeable(CharacterSet.newlines) }
  public class func nonBase() -> NSMutableCharacterSet { changeable(CharacterSet.nonBaseCharacters) }
  public class func punctuation() -> NSMutableCharacterSet { changeable(CharacterSet.punctuationCharacters) }
  public class func symbol() -> NSMutableCharacterSet { changeable(CharacterSet.symbols) }
  public class func uppercaseLetter() -> NSMutableCharacterSet { changeable(CharacterSet.uppercaseLetters) }
  public class func whitespace() -> NSMutableCharacterSet { changeable(CharacterSet.whitespaces) }
  public class func whitespaceAndNewline() -> NSMutableCharacterSet { changeable(CharacterSet.whitespacesAndNewlines) }
}
/// Objective-C headers of apps and packages say NSFileProtectionType, which is a plain string here. With these, `.complete` works for it too.
extension String {
  public static var complete: String { FileProtectionType.complete.rawValue }
  public static var completeUnlessOpen: String { FileProtectionType.completeUnlessOpen.rawValue }
  public static var completeUntilFirstUserAuthentication: String { FileProtectionType.completeUntilFirstUserAuthentication.rawValue }
}
public let kCFURLContentModificationDateKey: CFString = "NSURLContentModificationDateKey", kCFURLCreationDateKey: CFString = "NSURLCreationDateKey"
public let kCFURLFileSizeKey: CFString = "NSURLFileSizeKey", kCFURLIsDirectoryKey: CFString = "NSURLIsDirectoryKey", kCFURLIsExcludedFromBackupKey: CFString = "NSURLIsExcludedFromBackupKey"

extension Progress {
  /// In seconds
  public var estimatedTimeRemaining: TimeInterval? { get { __estimatedTimeRemaining?.doubleValue } set { __estimatedTimeRemaining = newValue.map { NSNumber(value: $0) } } }
  /// In bytes per second
  public var throughput: Int? { get { __throughput?.intValue } set { __throughput = newValue.map { NSNumber(value: $0) } } }
  public func performAsCurrent<Result>(withPendingUnitCount count: Int64, using work: () throws -> Result) rethrows -> Result {
    becomeCurrent(withPendingUnitCount: count); defer { resignCurrent() }
    return try work()
  }
}
extension NSCoder {
  public func decodeData() -> Data? { decodeDataObject() }
}
extension Locale { public static var isoCurrencyCodes: [String] { NSLocale.isoCurrencyCodes } }
public let MAXFLOAT = Float.greatestFiniteMagnitude
/// WidgetKit calls it before widgets look. The same function is in FoundationAdditions for stock Swift.
public func _saveDefaults() { saveAllDefaults() }
@_silgen_name("SIMSaveDefaults") private func saveAllDefaults()
