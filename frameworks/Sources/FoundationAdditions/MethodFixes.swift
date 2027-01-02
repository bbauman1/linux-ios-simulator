import Foundation

// Methods of Linux Foundation's classes that behave differently from Apple's in ways that apps notice. An extension cannot
// override them, so they are replaced in the classes' method tables when this library is loaded. Subclasses that an app
// defines keep the original.

// Reading streamError stops the program when there is no error.
extension InputStream {
  @_silgen_name("$s10Foundation11InputStreamC11streamErrors0E0_pSgvg") private func foundationsError() -> (any Error)?
  @_silgen_name("tapsim_input_stream_error") public func _safeError() -> (any Error)? { streamStatus == .error ? foundationsError() : nil }
}
extension OutputStream {
  @_silgen_name("$s10Foundation12OutputStreamC11streamErrors0E0_pSgvg") private func foundationsError() -> (any Error)?
  @_silgen_name("tapsim_output_stream_error") public func _safeError() -> (any Error)? { streamStatus == .error ? foundationsError() : nil }
}

// The version of iOS that the app sees, where Foundation told that of Linux. Found before Foundation's own, like the one above.
private let version: OperatingSystemVersion = {
  let environment = ProcessInfo.processInfo.environment
  if let parts = environment["SIMULATOR_RUNTIME_VERSION"]?.split(separator: ".").map({ Int($0) ?? 0 }), let major = parts.first {
    return OperatingSystemVersion(majorVersion: major, minorVersion: parts.count > 1 ? parts[1] : 0, patchVersion: parts.count > 2 ? parts[2] : 0)
  }
  var major = environment["SIM_IOS"].flatMap { Int($0.prefix { $0.isNumber }) } ?? 18
  if let chosen = dlsym(nil, "SIMSystemVersion") { major = Int(unsafeBitCast(chosen, to: (@convention(c) () -> Int32).self)()) }
  return OperatingSystemVersion(majorVersion: major, minorVersion: major >= 27 ? 2 : 0, patchVersion: 0)
}()
extension ProcessInfo {
  @_silgen_name("$s20FoundationEssentials11ProcessInfoC22operatingSystemVersionAA09OperatingfG0Vvg") public func _iOSVersion() -> OperatingSystemVersion { version }
  @_silgen_name("$s20FoundationEssentials11ProcessInfoC28operatingSystemVersionStringSSvg") public func _iOSVersionText() -> String {
    "Version \(version.majorVersion).\(version.minorVersion)" + (version.patchVersion > 0 ? ".\(version.patchVersion)" : "")
  }
  @_silgen_name("$s20FoundationEssentials11ProcessInfoC24isOperatingSystemAtLeastySbAA0fG7VersionVF") public func _isAtLeast(_ v: OperatingSystemVersion) -> Bool {
    (version.majorVersion, version.minorVersion, version.patchVersion) >= (v.majorVersion, v.minorVersion, v.patchVersion)
  }
}

// A Double without a fraction is written as "1.0". Apple writes "1".
extension NSNumber {
  @_silgen_name("$s10Foundation8NSNumberC11descriptionSSvg") private func foundationsDescription() -> String
  @_silgen_name("$s10Foundation8NSNumberC11stringValueSSvg") private func foundationsStringValue() -> String
  @_silgen_name("tapsim_number_description") public func _wholeDescription() -> String { Self.whole(foundationsDescription()) }
  @_silgen_name("tapsim_number_string") public func _wholeStringValue() -> String { Self.whole(foundationsStringValue()) }
  /// Foundation's numbers have no getValue, so asking for a number's bytes stopped the program.
  @_silgen_name("tapsim_number_bytes") public func _copyBytes(_ place: UnsafeMutableRawPointer) {
    func copy<T>(_ value: T) { withUnsafeBytes(of: value) { place.copyMemory(from: $0.baseAddress!, byteCount: $0.count) } }
    switch UInt8(bitPattern: objCType.pointee) {
    case UInt8(ascii: "c"), UInt8(ascii: "B"): copy(int8Value)
    case UInt8(ascii: "C"): copy(uint8Value)
    case UInt8(ascii: "s"): copy(int16Value)
    case UInt8(ascii: "S"): copy(uint16Value)
    case UInt8(ascii: "i"): copy(int32Value)
    case UInt8(ascii: "I"): copy(uint32Value)
    case UInt8(ascii: "Q"), UInt8(ascii: "L"): copy(uint64Value)
    case UInt8(ascii: "f"): copy(floatValue)
    case UInt8(ascii: "d"): copy(doubleValue)
    default: copy(int64Value)
    }
  }
  private static func whole(_ text: String) -> String { text.hasSuffix(".0") ? String(text.dropLast(2)) : text }
}

// Setting totalUnitCount back to 0 divides by zero, which stopped every request that Alamofire tried again. Foundation skips
// that step for a total that is not positive.
extension Progress {
  @_silgen_name("$s10Foundation8ProgressC14totalUnitCounts5Int64Vvs") private func foundationsSetTotal(_ value: Int64)
  @_silgen_name("tapsim_progress_total") public func _setTotal(_ value: Int64) {
    if value == 0, totalUnitCount > 0 { foundationsSetTotal(-1) }
    foundationsSetTotal(value)
  }
}

// With an InfoPlist.strings for the current language, Foundation looks only there, and every value that isn't translated is nil.
extension Bundle {
  @_silgen_name("tapsim_bundle_info") public func _infoValue(_ key: String) -> Any? { _localizedInfo?[key] ?? infoDictionary?[key] }
  public var _localizedInfo: [String: Any]? { @_silgen_name("tapsim_bundle_localized_info") get { Translations.info(self) } }
}

// Linux has no Library folder, so apps that take the first of these found an empty list. The app's home has one, as on iOS.
extension FileManager {
  @_silgen_name("$s20FoundationEssentials11FileManagerC4urls3for2inSayAA3URLVGAC19SearchPathDirectoryO_AC0iJ10DomainMaskVtF")
  private func foundationsFolders(_ kind: SearchPathDirectory, _ domains: SearchPathDomainMask) -> [URL]
  @_silgen_name("tapsim_file_folders") public func _folders(_ kind: SearchPathDirectory, _ domains: SearchPathDomainMask) -> [URL] {
    if kind == .libraryDirectory, domains.contains(.userDomainMask) { return [URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true).appendingPathComponent("Library", isDirectory: true)] }
    return foundationsFolders(kind, domains)
  }
}

// These compare their contents, but had the hash of their address. So equal ones weren't found in sets and dictionaries, and
// a dictionary could stop the app for having the same key twice.
extension NSAttributedString { @_silgen_name("tapsim_attributed_hash") public func _contentHash() -> Int { string.hashValue } }
extension NSOrderedSet { @_silgen_name("tapsim_ordered_hash") public func _contentHash() -> Int { count } }
extension NSRegularExpression { @_silgen_name("tapsim_expression_hash") public func _contentHash() -> Int { pattern.hashValue } }
extension NSURLQueryItem { @_silgen_name("tapsim_query_hash") public func _contentHash() -> Int { name.hashValue } }
extension NSPersonNameComponents { @_silgen_name("tapsim_person_hash") public func _contentHash() -> Int { (familyName ?? "").hashValue ^ (givenName ?? "").count } }

// An archived text holds fonts, colors and styles. Apple allows them with the text, and Foundation here stopped the program.
extension NSKeyedUnarchiver {
  @_silgen_name("$s10Foundation17NSKeyedUnarchiverC14allowedClassesSayyXlXpGSgvg") private func foundationsAllowed() -> [AnyClass]?
  @_silgen_name("tapsim_unarchiver_allowed") public func _allowedWithAttributes() -> [AnyClass]? {
    guard let allowed = foundationsAllowed(), allowed.contains(where: { $0 == NSAttributedString.self || $0 == NSMutableAttributedString.self }) else { return foundationsAllowed() }
    return allowed + Self.attributes
  }
  private static let attributes: [AnyClass] = [NSURL.self, NSData.self, NSNull.self] + ["UIFont", "UIColor", "NSParagraphStyle", "NSShadow", "NSTextAttachment"].compactMap { _typeByName("UIKit.\($0)") as? AnyClass }
}

// Foundation's timers have no way to take a userInfo, so it is always nil.
extension Timer {
  private final class Kept: @unchecked Sendable { weak var timer: Timer?; let value: Any; init(_ t: Timer, _ v: Any) { timer = t; value = v } }
  nonisolated(unsafe) private static var kept: [ObjectIdentifier: Kept] = [:]
  private static let lock = NSLock()
  /// For the timers that UIKit makes with a target.
  public func _keep(userInfo: Any?) {
    Self.lock.withLock { Self.kept = Self.kept.filter { $0.value.timer != nil }; Self.kept[ObjectIdentifier(self)] = userInfo.map { Kept(self, $0) } }
  }
  @_silgen_name("tapsim_timer_info") public func _keptInfo() -> Any? { Self.lock.withLock { Self.kept[ObjectIdentifier(self)].flatMap { $0.timer === self ? $0.value : nil } } }
}

@_cdecl("tapsim_fix_methods") func fixMethods() {
  let methods: [(type: AnyClass, old: String, new: String)] = [
    (InputStream.self, "$s10Foundation11InputStreamC11streamErrors0E0_pSgvg", "tapsim_input_stream_error"),
    (OutputStream.self, "$s10Foundation12OutputStreamC11streamErrors0E0_pSgvg", "tapsim_output_stream_error"),
    (NSNumber.self, "$s10Foundation8NSNumberC11descriptionSSvg", "tapsim_number_description"),
    (NSNumber.self, "$s10Foundation8NSNumberC11stringValueSSvg", "tapsim_number_string"),
    (NSNumber.self, "$s10Foundation7NSValueC8getValueyySvF", "tapsim_number_bytes"),
    (type(of: NSNumber(value: true)), "$s10Foundation7NSValueC8getValueyySvF", "tapsim_number_bytes"),  // true and false have a class of their own
    (Progress.self, "$s10Foundation8ProgressC14totalUnitCounts5Int64Vvs", "tapsim_progress_total"),
    (Progress.self, "$s10Foundation8ProgressC20localizedDescriptionSSSgvg", "tapsim_progress_text"),
    (Progress.self, "$s10Foundation8ProgressC30localizedAdditionalDescriptionSSSgvg", "tapsim_progress_more_text"),
    (Bundle.self, "$s10Foundation6BundleC6object20forInfoDictionaryKeyypSgSS_tF", "tapsim_bundle_info"),
    (Bundle.self, "$s10Foundation6BundleC23localizedInfoDictionarySDySSypGSgvg", "tapsim_bundle_localized_info"),
    (FileManager.self, "$s20FoundationEssentials11FileManagerC4urls3for2inSayAA3URLVGAC19SearchPathDirectoryO_AC0iJ10DomainMaskVtF", "tapsim_file_folders"),
    (NSKeyedUnarchiver.self, "$s10Foundation17NSKeyedUnarchiverC14allowedClassesSayyXlXpGSgvg", "tapsim_unarchiver_allowed"),
    (Timer.self, "$s10Foundation5TimerC8userInfoypSgvg", "tapsim_timer_info"),
    (NSError.self, "$s10Foundation7NSErrorC8userInfoSDySSypGvg", "tapsim_error_info"),
    (NSError.self, "$s10Foundation7NSErrorC20localizedDescriptionSSvg", "tapsim_error_text"),
    (NSError.self, "$s10Foundation7NSErrorC11descriptionSSvg", "tapsim_error_description"),
    (NSError.self, "$s10Foundation7NSErrorC22localizedFailureReasonSSSgvg", "tapsim_error_reason"),
    (NSError.self, "$s10Foundation7NSErrorC27localizedRecoverySuggestionSSSgvg", "tapsim_error_suggestion"),
  ]
  let objectHash = "$s10Foundation8NSObjectC4hashSivg"
  let hashes: [(type: AnyClass, old: String, new: String)] = [
    (NSAttributedString.self, objectHash, "tapsim_attributed_hash"), (NSMutableAttributedString.self, objectHash, "tapsim_attributed_hash"),
    (NSOrderedSet.self, objectHash, "tapsim_ordered_hash"), (NSMutableOrderedSet.self, objectHash, "tapsim_ordered_hash"),
    (NSRegularExpression.self, objectHash, "tapsim_expression_hash"), (NSURLQueryItem.self, objectHash, "tapsim_query_hash"),
    (NSPersonNameComponents.self, objectHash, "tapsim_person_hash"),
  ]
  func replace(_ place: UnsafeMutableRawPointer, _ new: UnsafeMutableRawPointer) {
    let page = UnsafeMutableRawPointer(bitPattern: Int(bitPattern: place) & ~(Int(getpagesize()) - 1))!
    guard mprotect(page, Int(getpagesize()), PROT_READ | PROT_WRITE) == 0 else { return }
    place.storeBytes(of: new, as: UnsafeMutableRawPointer.self)
  }
  for (type, old, new) in methods + hashes + socketMethods + protocolMethods {
    guard let old = dlsym(nil, old), let new = dlsym(nil, new) else { continue }
    let metadata = unsafeBitCast(type, to: UnsafeMutableRawPointer.self)
    let size = Int(metadata.load(fromByteOffset: 32, as: UInt32.self)) - Int(metadata.load(fromByteOffset: 36, as: UInt32.self))
    guard size > 0, size < 1 << 16 else { continue }
    for offset in stride(from: 40, to: size, by: 8) where metadata.load(fromByteOffset: offset, as: UnsafeMutableRawPointer?.self) == old {
      replace(metadata + offset, new)
    }
  }
  #if !SIM_OBJC_RUNTIME
  fixCharacterMethods(replace)
  #endif
}
#if !SIM_OBJC_RUNTIME
extension NSValue {
  /// The return addresses of a call stack are numbers that apps read as pointers.
  public var pointerValue: UnsafeMutableRawPointer? { (self as? NSNumber).flatMap { UnsafeMutableRawPointer(bitPattern: $0.uintValue) } }
}
#endif

// Apple's block doesn't outlive the call, so it can use what doesn't either. simbuild calls this one in its place, since an overload never wins.
extension NSRegularExpression {
  public func _simEnumerateMatches(in string: String, options: MatchingOptions = [], range: NSRange, using block: (NSTextCheckingResult?, MatchingFlags, UnsafeMutablePointer<ObjCBool>) -> Void) {
    withoutActuallyEscaping(block) { block in
      nonisolated(unsafe) let block = block
      enumerateMatches(in: string, options: options, range: range) { block($0, $1, $2) }
    }
  }
}

#if !SIM_OBJC_RUNTIME
public let NSMultipleUnderlyingErrorsKey = "NSMultipleUnderlyingErrorsKey"
extension NSError {
  /// The one error behind this one, then the others
  public var underlyingErrors: [any Error] {
    ((userInfo[NSUnderlyingErrorKey] as? any Error).map { [$0] } ?? []) + (userInfo[NSMultipleUnderlyingErrorsKey] as? [any Error] ?? [])
  }
}
#endif
