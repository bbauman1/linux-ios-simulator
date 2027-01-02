import CoreFoundation
import Glibc

// Core Foundation's bundles, preferences and formatters, on Foundation's.

// MARK: Bundles

public final class CFBundle: _CFOwn, @unchecked Sendable {
  public override class var _cfTypeID: CFTypeID { 67 }
  fileprivate let bundle: Bundle
  private init(_ bundle: Bundle) { self.bundle = bundle }
  /// One for each bundle, because functions that get one don't hand over a reference.
  nonisolated(unsafe) private static var made: [ObjectIdentifier: CFBundle] = [:]
  private static let lock = NSLock()
  fileprivate static func of(_ bundle: Bundle?) -> CFBundle? {
    guard let bundle else { return nil }
    lock.lock(); defer { lock.unlock() }
    if let one = made[ObjectIdentifier(bundle)] { return one }
    let one = CFBundle(bundle); made[ObjectIdentifier(bundle)] = one; return one
  }
}
private func text(_ s: CFString?) -> String? { s.map { $0 as String } }
private func list(_ urls: [URL]?) -> CFArray? { urls.map { NSArray(array: $0.map { $0 as NSURL }) } }
/// The same code for properties that can be nil and those that can't.
private func ns(_ s: String?) -> NSString? { s.map { $0 as NSString } }
private func ns(_ s: [String]?) -> NSArray? { s.map(strings) }
private func strings(_ all: [String]) -> CFArray { NSArray(array: all.map { $0 as NSString }) }
private func bundle(_ url: CFURL!) -> Bundle? { Bundle(url: url as URL) }
/// Core Foundation adds the type as it is, and nil or an empty name means any file of the type.
private func resource(_ b: Bundle, _ name: CFString?, _ type: CFString?, _ folder: CFString?, _ language: CFString? = nil) -> CFURL? {
  guard let name = text(name), !name.isEmpty else { return b.urls(forResourcesWithExtension: text(type), subdirectory: text(folder))?.first.map { $0 as NSURL } }
  let path = language == nil ? b.path(forResource: name, ofType: text(type), inDirectory: text(folder)) : b.path(forResource: name, ofType: text(type), inDirectory: text(folder), forLocalization: text(language))
  return path.map { URL(fileURLWithPath: $0) as NSURL }
}
public func CFBundleGetTypeID() -> CFTypeID { CFBundle._cfTypeID }
public func CFBundleGetMainBundle() -> CFBundle! { .of(.main) }
public func CFBundleCreate(_ allocator: CFAllocator!, _ url: CFURL!) -> CFBundle! { .of(bundle(url)) }
public func CFBundleGetBundleWithIdentifier(_ identifier: CFString!) -> CFBundle! { .of(Bundle(identifier: identifier as String)) }
public func CFBundleGetAllBundles() -> CFArray! { NSArray(array: Bundle.allBundles.compactMap { CFBundle.of($0) }) }
public func CFBundleCreateBundlesFromDirectory(_ allocator: CFAllocator!, _ url: CFURL!, _ type: CFString!) -> CFArray! {
  let all = (try? FileManager.default.contentsOfDirectory(at: url as URL, includingPropertiesForKeys: nil)) ?? []
  return NSArray(array: all.filter { type == nil || $0.pathExtension == type as String }.compactMap { CFBundle.of(Bundle(url: $0)) })
}
public func CFBundleGetIdentifier(_ b: CFBundle!) -> CFString! { b.bundle.bundleIdentifier.map { $0 as NSString } }
public func CFBundleGetInfoDictionary(_ b: CFBundle!) -> CFDictionary! { (b.bundle.infoDictionary ?? [:]) as NSDictionary }
public func CFBundleGetLocalInfoDictionary(_ b: CFBundle!) -> CFDictionary! { b.bundle.localizedInfoDictionary.map { $0 as NSDictionary } }
public func CFBundleGetValueForInfoDictionaryKey(_ b: CFBundle!, _ key: CFString!) -> CFTypeRef! { b.bundle.object(forInfoDictionaryKey: key as String).map { $0 as AnyObject } }
public func CFBundleGetDevelopmentRegion(_ b: CFBundle!) -> CFString! { b.bundle.developmentLocalization.map { $0 as NSString } }
/// 1.2.3 is 0x01238000, which is how Apple packs a released version.
public func CFBundleGetVersionNumber(_ b: CFBundle!) -> UInt32 {
  let value = b.bundle.object(forInfoDictionaryKey: "CFBundleVersion").map { "\($0)" } ?? "", parts = value.split(separator: ".").map { UInt32($0) ?? 0 }
  if parts.count == 1, parts[0] > 99 { return parts[0] }
  func part(_ i: Int, _ most: UInt32) -> UInt32 { i < parts.count ? min(parts[i], most) : 0 }
  return parts.isEmpty ? 0 : (part(0, 99) / 10) << 28 | (part(0, 99) % 10) << 24 | part(1, 9) << 20 | part(2, 9) << 16 | 0x8000
}
public func CFBundleCopyBundleURL(_ b: CFBundle!) -> CFURL! { b.bundle.bundleURL as NSURL }
public func CFBundleCopyResourcesDirectoryURL(_ b: CFBundle!) -> CFURL! { b.bundle.resourceURL.map { $0 as NSURL } }
public func CFBundleCopyExecutableURL(_ b: CFBundle!) -> CFURL! { b.bundle.executableURL.map { $0 as NSURL } }
public func CFBundleCopyAuxiliaryExecutableURL(_ b: CFBundle!, _ name: CFString!) -> CFURL! { b.bundle.url(forAuxiliaryExecutable: name as String).map { $0 as NSURL } }
public func CFBundleCopyBuiltInPlugInsURL(_ b: CFBundle!) -> CFURL! { b.bundle.builtInPlugInsURL.map { $0 as NSURL } }
public func CFBundleCopyPrivateFrameworksURL(_ b: CFBundle!) -> CFURL! { b.bundle.privateFrameworksURL.map { $0 as NSURL } }
public func CFBundleCopySharedFrameworksURL(_ b: CFBundle!) -> CFURL! { b.bundle.bundleURL.appendingPathComponent("SharedFrameworks") as NSURL }
public func CFBundleCopySharedSupportURL(_ b: CFBundle!) -> CFURL! { b.bundle.bundleURL.appendingPathComponent("SharedSupport") as NSURL }
public func CFBundleCopySupportFilesDirectoryURL(_ b: CFBundle!) -> CFURL! { b.bundle.bundleURL as NSURL }
public func CFBundleCopyResourceURL(_ b: CFBundle!, _ name: CFString!, _ type: CFString!, _ folder: CFString!) -> CFURL! { resource(b.bundle, name, type, folder) }
public func CFBundleCopyResourceURLForLocalization(_ b: CFBundle!, _ name: CFString!, _ type: CFString!, _ folder: CFString!, _ language: CFString!) -> CFURL! { resource(b.bundle, name, type, folder, language) }
public func CFBundleCopyResourceURLInDirectory(_ url: CFURL!, _ name: CFString!, _ type: CFString!, _ folder: CFString!) -> CFURL! { bundle(url).flatMap { resource($0, name, type, folder) } }
public func CFBundleCopyResourceURLsOfType(_ b: CFBundle!, _ type: CFString!, _ folder: CFString!) -> CFArray! { list(b.bundle.urls(forResourcesWithExtension: text(type), subdirectory: text(folder))) }
public func CFBundleCopyResourceURLsOfTypeForLocalization(_ b: CFBundle!, _ type: CFString!, _ folder: CFString!, _ language: CFString!) -> CFArray! { list(b.bundle.paths(forResourcesOfType: text(type), inDirectory: text(folder)).filter { $0.contains("/\(language ?? "").lproj/") }.map { URL(fileURLWithPath: $0) }) }
public func CFBundleCopyResourceURLsOfTypeInDirectory(_ url: CFURL!, _ type: CFString!, _ folder: CFString!) -> CFArray! { list(bundle(url)?.urls(forResourcesWithExtension: text(type), subdirectory: text(folder))) }
public func CFBundleCopyLocalizedString(_ b: CFBundle!, _ key: CFString!, _ value: CFString!, _ table: CFString!) -> CFString! { b.bundle.localizedString(forKey: key as String, value: text(value), table: text(table)) as NSString }
public func CFBundleCopyBundleLocalizations(_ b: CFBundle!) -> CFArray! { strings(b.bundle.localizations) }
public func CFBundleCopyLocalizationsForURL(_ url: CFURL!) -> CFArray! { bundle(url).map { strings($0.localizations) } }
public func CFBundleCopyPreferredLocalizationsFromArray(_ all: CFArray!) -> CFArray! { strings(Bundle.preferredLocalizations(from: all.compactMap { $0 as? String })) }
public func CFBundleCopyLocalizationsForPreferences(_ all: CFArray!, _ wanted: CFArray!) -> CFArray! { strings(Bundle.preferredLocalizations(from: all.compactMap { $0 as? String }, forPreferences: wanted.map { $0.compactMap { $0 as? String } } ?? Locale.preferredLanguages)) }
public func CFBundleCopyInfoDictionaryInDirectory(_ url: CFURL!) -> CFDictionary! { bundle(url)?.infoDictionary.map { $0 as NSDictionary } }
public func CFBundleCopyInfoDictionaryForURL(_ url: CFURL!) -> CFDictionary! { CFBundleCopyInfoDictionaryInDirectory(url) }
public func CFBundleIsExecutableLoaded(_ b: CFBundle!) -> Bool { b.bundle.isLoaded }
@discardableResult public func CFBundleLoadExecutable(_ b: CFBundle!) -> Bool { b.bundle.load() }
public func CFBundleUnloadExecutable(_ b: CFBundle!) { _ = b.bundle.unload() }
/// Looks in the whole program: a framework here is a library that is already loaded.
public func CFBundleGetFunctionPointerForName(_ b: CFBundle!, _ name: CFString!) -> UnsafeMutableRawPointer! { dlsym(nil, name as String) }
public func CFBundleGetDataPointerForName(_ b: CFBundle!, _ name: CFString!) -> UnsafeMutableRawPointer! { dlsym(nil, name as String) }

// MARK: Preferences

public let kCFPreferencesAnyApplication: CFString = "kCFPreferencesAnyApplication", kCFPreferencesCurrentApplication: CFString = "kCFPreferencesCurrentApplication"
public let kCFPreferencesAnyHost: CFString = "kCFPreferencesAnyHost", kCFPreferencesCurrentHost: CFString = "kCFPreferencesCurrentHost"
public let kCFPreferencesAnyUser: CFString = "kCFPreferencesAnyUser", kCFPreferencesCurrentUser: CFString = "kCFPreferencesCurrentUser"
private func defaults(_ app: CFString) -> UserDefaults {
  let name = app as String
  if name == "kCFPreferencesCurrentApplication" || name == Bundle.main.bundleIdentifier { return .standard }
  return UserDefaults(suiteName: name == "kCFPreferencesAnyApplication" ? "NSGlobalDomain" : name) ?? .standard
}
/// Only what is stored for the app itself, without the values that other domains add.
private func stored(_ app: CFString) -> [String: Any] {
  let name = app as String
  return UserDefaults.standard.persistentDomain(forName: name == "kCFPreferencesCurrentApplication" ? Bundle.main.bundleIdentifier ?? ProcessInfo.processInfo.processName : name == "kCFPreferencesAnyApplication" ? "NSGlobalDomain" : name) ?? [:]
}
public func CFPreferencesCopyAppValue(_ key: CFString, _ app: CFString) -> CFPropertyList? { defaults(app).object(forKey: key as String).map { $0 as AnyObject } }
public func CFPreferencesSetAppValue(_ key: CFString, _ value: CFPropertyList?, _ app: CFString) { if let value { defaults(app).set(value, forKey: key as String) } else { defaults(app).removeObject(forKey: key as String) } }
/// Writes what changed in the app's defaults and its suites to the disk, before its widgets read them.
@_silgen_name("sim_save_defaults") public func _saveDefaults()
@discardableResult public func CFPreferencesAppSynchronize(_ app: CFString) -> Bool { defaults(app).synchronize() }
public func CFPreferencesGetAppBooleanValue(_ key: CFString, _ app: CFString, _ valid: UnsafeMutablePointer<DarwinBoolean>?) -> Bool {
  let value = defaults(app).object(forKey: key as String), word = (value as? String)?.lowercased()
  let answer: Bool? = (value as? NSNumber)?.boolValue ?? (["yes", "true", "1"].contains(word ?? "") ? true : ["no", "false", "0"].contains(word ?? "") ? false : nil)
  valid?.pointee = DarwinBoolean(answer != nil); return answer ?? false
}
public func CFPreferencesGetAppIntegerValue(_ key: CFString, _ app: CFString, _ valid: UnsafeMutablePointer<DarwinBoolean>?) -> CFIndex {
  let value = defaults(app).object(forKey: key as String), answer = (value as? NSNumber)?.intValue ?? (value as? String).flatMap { Int($0) }
  valid?.pointee = DarwinBoolean(answer != nil); return answer ?? 0
}
public func CFPreferencesAddSuitePreferencesToApp(_ app: CFString, _ suite: CFString) { defaults(app).addSuiteNamed(suite as String) }
public func CFPreferencesRemoveSuitePreferencesFromApp(_ app: CFString, _ suite: CFString) { defaults(app).removeSuiteNamed(suite as String) }
// There is one user and one host here.
public func CFPreferencesCopyValue(_ key: CFString, _ app: CFString, _ user: CFString, _ host: CFString) -> CFPropertyList? { stored(app)[key as String].map { $0 as AnyObject } }
public func CFPreferencesSetValue(_ key: CFString, _ value: CFPropertyList?, _ app: CFString, _ user: CFString, _ host: CFString) { CFPreferencesSetAppValue(key, value, app) }
@discardableResult public func CFPreferencesSynchronize(_ app: CFString, _ user: CFString, _ host: CFString) -> Bool { CFPreferencesAppSynchronize(app) }
public func CFPreferencesCopyKeyList(_ app: CFString, _ user: CFString, _ host: CFString) -> CFArray? { let all = stored(app); return all.isEmpty ? nil : strings(all.keys.sorted()) }
public func CFPreferencesCopyMultiple(_ keys: CFArray?, _ app: CFString, _ user: CFString, _ host: CFString) -> CFDictionary {
  let all = stored(app); return (keys.map { keys in let wanted = Set(keys.compactMap { $0 as? String }); return all.filter { wanted.contains($0.key) } } ?? all) as NSDictionary
}
public func CFPreferencesSetMultiple(_ values: CFDictionary?, _ gone: CFArray?, _ app: CFString, _ user: CFString, _ host: CFString) {
  for key in gone ?? [] { if let key = key as? NSString { CFPreferencesSetAppValue(key, nil, app) } }
  values?.enumerateKeysAndObjects(options: []) { key, value, _ in if let key = key as? NSString { CFPreferencesSetAppValue(key, value as AnyObject, app) } }
}

// MARK: Formatters

private func set(_ range: UnsafeMutablePointer<CFRange>?, _ length: Int) { range?.pointee.length = length }
private func cut(_ s: CFString, _ range: UnsafeMutablePointer<CFRange>?) -> String { range.map { s.substring(with: NSRange(location: $0.pointee.location, length: $0.pointee.length)) } ?? s as String }

public final class CFDateFormatter: _CFOwn, @unchecked Sendable {
  public override class var _cfTypeID: CFTypeID { 68 }
  fileprivate let own = DateFormatter(), dates: CFDateFormatterStyle, times: CFDateFormatterStyle
  fileprivate var extra: [String: AnyObject] = [:]
  fileprivate init(_ locale: CFLocale?, _ dates: CFDateFormatterStyle, _ times: CFDateFormatterStyle) {
    self.dates = dates; self.times = times
    own.locale = locale.map { $0 as Locale } ?? .current
    own.dateStyle = DateFormatter.Style(rawValue: numericCast(dates.rawValue))!; own.timeStyle = DateFormatter.Style(rawValue: numericCast(times.rawValue))!
  }
}
public func CFDateFormatterGetTypeID() -> CFTypeID { CFDateFormatter._cfTypeID }
public func CFDateFormatterCreate(_ allocator: CFAllocator!, _ locale: CFLocale!, _ dates: CFDateFormatterStyle, _ times: CFDateFormatterStyle) -> CFDateFormatter! { CFDateFormatter(locale, dates, times) }
public func CFDateFormatterCreateISO8601Formatter(_ allocator: CFAllocator!, _ options: CFISO8601DateFormatOptions) -> CFDateFormatter! {
  let made = CFDateFormatter(NSLocale(localeIdentifier: "en_US_POSIX"), .noStyle, .noStyle), o = options.rawValue
  func has(_ bit: Int) -> Bool { o & (1 << UInt(bit)) != 0 }
  // The bits are those of ISO8601DateFormatter.Options.
  let week = has(2), dash = has(8) ? "-" : "", colon = has(9) ? ":" : "", zoneColon = has(10)
  var day: [String] = []; if has(0) { day.append(week ? "YYYY" : "yyyy") }; if has(1) { day.append("MM") }; if week { day.append("'W'ww") }; if has(4) { day.append(week ? "ee" : has(1) ? "dd" : "DDD") }
  var all = day.joined(separator: dash)
  if has(5) { all += (all.isEmpty ? "" : has(7) ? " " : "'T'") + "HH\(colon)mm\(colon)ss" + (has(11) ? ".SSS" : "") }
  if has(6) { all += zoneColon ? "XXX" : "XX" }
  made.own.timeZone = TimeZone(secondsFromGMT: 0); made.own.dateFormat = all; return made
}
public func CFDateFormatterCreateDateFormatFromTemplate(_ allocator: CFAllocator!, _ template: CFString!, _ options: CFOptionFlags, _ locale: CFLocale!) -> CFString! { DateFormatter.dateFormat(fromTemplate: template as String, options: 0, locale: locale.map { $0 as Locale }) as NSString? }
public func CFDateFormatterGetLocale(_ f: CFDateFormatter!) -> CFLocale! { f.own.locale.map { $0 as NSLocale } }
public func CFDateFormatterGetDateStyle(_ f: CFDateFormatter!) -> CFDateFormatterStyle { f.dates }
public func CFDateFormatterGetTimeStyle(_ f: CFDateFormatter!) -> CFDateFormatterStyle { f.times }
public func CFDateFormatterGetFormat(_ f: CFDateFormatter!) -> CFString! { ns(f.own.dateFormat) }
public func CFDateFormatterSetFormat(_ f: CFDateFormatter!, _ format: CFString!) { f.own.dateFormat = format as String }
public func CFDateFormatterCreateStringWithDate(_ allocator: CFAllocator!, _ f: CFDateFormatter!, _ date: CFDate!) -> CFString! { f.own.string(from: date as Date) as NSString }
public func CFDateFormatterCreateStringWithAbsoluteTime(_ allocator: CFAllocator!, _ f: CFDateFormatter!, _ at: CFAbsoluteTime) -> CFString! { f.own.string(from: Date(timeIntervalSinceReferenceDate: at)) as NSString }
public func CFDateFormatterCreateDateFromString(_ allocator: CFAllocator!, _ f: CFDateFormatter!, _ s: CFString!, _ range: UnsafeMutablePointer<CFRange>!) -> CFDate! { f.own.date(from: cut(s, range)).map { $0 as NSDate } }
public func CFDateFormatterGetAbsoluteTimeFromString(_ f: CFDateFormatter!, _ s: CFString!, _ range: UnsafeMutablePointer<CFRange>!, _ at: UnsafeMutablePointer<CFAbsoluteTime>!) -> Bool {
  guard let date = f.own.date(from: cut(s, range)) else { return false }
  at?.pointee = date.timeIntervalSinceReferenceDate; return true
}
extension CFDateFormatterKey {
  private static func k(_ s: String) -> CFDateFormatterKey { CFDateFormatterKey(rawValue: "kCFDateFormatter\(s)" as NSString) }
  public static var isLenient: CFDateFormatterKey { k("IsLenient") }
  public static var timeZone: CFDateFormatterKey { k("TimeZone") }
  public static var calendarName: CFDateFormatterKey { k("CalendarName") }
  public static var defaultFormat: CFDateFormatterKey { k("DefaultFormat") }
  public static var twoDigitStartDate: CFDateFormatterKey { k("TwoDigitStartDate") }
  public static var defaultDate: CFDateFormatterKey { k("DefaultDate") }
  public static var calendar: CFDateFormatterKey { k("Calendar") }
  public static var eraSymbols: CFDateFormatterKey { k("EraSymbols") }
  public static var monthSymbols: CFDateFormatterKey { k("MonthSymbols") }
  public static var shortMonthSymbols: CFDateFormatterKey { k("ShortMonthSymbols") }
  public static var weekdaySymbols: CFDateFormatterKey { k("WeekdaySymbols") }
  public static var shortWeekdaySymbols: CFDateFormatterKey { k("ShortWeekdaySymbols") }
  public static var amSymbol: CFDateFormatterKey { k("AMSymbol") }
  public static var pmSymbol: CFDateFormatterKey { k("PMSymbol") }
  public static var doesRelativeDateFormatting: CFDateFormatterKey { k("DoesRelativeDateFormattingKey") }
}
private func names(_ x: AnyObject?) -> [String]? { (x as? NSArray)?.compactMap { $0 as? String } }
public func CFDateFormatterSetProperty(_ f: CFDateFormatter!, _ key: CFString!, _ value: CFTypeRef!) {
  let own = f.own
  switch (key as String).dropFirst("kCFDateFormatter".count) {
  case "IsLenient": own.isLenient = (value as? NSNumber)?.boolValue ?? false
  case "TimeZone": own.timeZone = (value as? NSTimeZone).map { $0 as TimeZone }
  case "Calendar": own.calendar = (value as? NSCalendar).map { $0 as Calendar }
  case "TwoDigitStartDate": own.twoDigitStartDate = (value as? NSDate).map { $0 as Date }
  case "DefaultDate": own.defaultDate = (value as? NSDate).map { $0 as Date }
  case "EraSymbols": own.eraSymbols = names(value) ?? []
  case "MonthSymbols": own.monthSymbols = names(value) ?? []
  case "ShortMonthSymbols": own.shortMonthSymbols = names(value) ?? []
  case "WeekdaySymbols": own.weekdaySymbols = names(value) ?? []
  case "ShortWeekdaySymbols": own.shortWeekdaySymbols = names(value) ?? []
  case "AMSymbol": own.amSymbol = value as? String ?? ""
  case "PMSymbol": own.pmSymbol = value as? String ?? ""
  case "DoesRelativeDateFormattingKey": own.doesRelativeDateFormatting = (value as? NSNumber)?.boolValue ?? false
  default: f.extra[key as String] = value
  }
}
public func CFDateFormatterCopyProperty(_ f: CFDateFormatter!, _ key: CFDateFormatterKey!) -> CFTypeRef! {
  let own = f.own
  switch (key.rawValue as String).dropFirst("kCFDateFormatter".count) {
  case "IsLenient": return NSNumber(value: own.isLenient)
  case "TimeZone": return own.timeZone.map { $0 as NSTimeZone }
  case "Calendar": return own.calendar.map { $0 as NSCalendar }
  case "TwoDigitStartDate": return own.twoDigitStartDate.map { $0 as NSDate }
  case "DefaultDate": return own.defaultDate.map { $0 as NSDate }
  case "EraSymbols": return ns(own.eraSymbols)
  case "MonthSymbols": return ns(own.monthSymbols)
  case "ShortMonthSymbols": return ns(own.shortMonthSymbols)
  case "WeekdaySymbols": return ns(own.weekdaySymbols)
  case "ShortWeekdaySymbols": return ns(own.shortWeekdaySymbols)
  case "AMSymbol": return ns(own.amSymbol)
  case "PMSymbol": return ns(own.pmSymbol)
  case "DoesRelativeDateFormattingKey": return NSNumber(value: own.doesRelativeDateFormatting)
  default: return f.extra[key.rawValue as String]
  }
}

public final class CFNumberFormatter: _CFOwn, @unchecked Sendable {
  public override class var _cfTypeID: CFTypeID { 69 }
  fileprivate let own = NumberFormatter(), style: CFNumberFormatterStyle
  fileprivate var extra: [String: AnyObject] = [:]
  fileprivate init(_ locale: CFLocale?, _ style: CFNumberFormatterStyle) { self.style = style; own.locale = locale.map { $0 as Locale } ?? .current; own.numberStyle = NumberFormatter.Style(rawValue: numericCast(style.rawValue)) ?? .none }
}
public func CFNumberFormatterGetTypeID() -> CFTypeID { CFNumberFormatter._cfTypeID }
public func CFNumberFormatterCreate(_ allocator: CFAllocator!, _ locale: CFLocale!, _ style: CFNumberFormatterStyle) -> CFNumberFormatter! { CFNumberFormatter(locale, style) }
public func CFNumberFormatterGetLocale(_ f: CFNumberFormatter!) -> CFLocale! { f.own.locale.map { $0 as NSLocale } }
public func CFNumberFormatterGetStyle(_ f: CFNumberFormatter!) -> CFNumberFormatterStyle { f.style }
public func CFNumberFormatterGetFormat(_ f: CFNumberFormatter!) -> CFString! { ns(f.own.positiveFormat) }
public func CFNumberFormatterSetFormat(_ f: CFNumberFormatter!, _ format: CFString!) {
  let parts = (format as String).split(separator: ";", maxSplits: 1).map(String.init)
  f.own.positiveFormat = parts.first ?? ""; if parts.count > 1 { f.own.negativeFormat = parts[1] }
}
public func CFNumberFormatterCreateStringWithNumber(_ allocator: CFAllocator!, _ f: CFNumberFormatter!, _ number: CFNumber!) -> CFString! { f.own.string(from: number).map { $0 as NSString } }
public func CFNumberFormatterCreateStringWithValue(_ allocator: CFAllocator!, _ f: CFNumberFormatter!, _ type: CFNumberType, _ value: UnsafeRawPointer!) -> CFString! { CFNumberFormatterCreateStringWithNumber(allocator, f, CFNumberCreate(nil, type, value)) }
/// Option 1 is kCFNumberFormatterParseIntegersOnly.
public func CFNumberFormatterCreateNumberFromString(_ allocator: CFAllocator!, _ f: CFNumberFormatter!, _ s: CFString!, _ range: UnsafeMutablePointer<CFRange>!, _ options: CFOptionFlags) -> CFNumber! {
  let number = f.own.number(from: cut(s, range)); return options & 1 == 0 ? number : number.map { NSNumber(value: Int64(truncating: $0)) }
}
public func CFNumberFormatterGetValueFromString(_ f: CFNumberFormatter!, _ s: CFString!, _ range: UnsafeMutablePointer<CFRange>!, _ type: CFNumberType, _ value: UnsafeMutableRawPointer!) -> Bool { f.own.number(from: cut(s, range)).map { CFNumberGetValue($0, type, value) } ?? false }
extension CFNumberFormatterKey {
  private static func k(_ s: String) -> CFNumberFormatterKey { CFNumberFormatterKey(rawValue: "kCFNumberFormatter\(s)" as NSString) }
  public static var alwaysShowDecimalSeparator: CFNumberFormatterKey { k("AlwaysShowDecimalSeparator") }
  public static var currencyCode: CFNumberFormatterKey { k("CurrencyCode") }
  public static var currencyDecimalSeparator: CFNumberFormatterKey { k("CurrencyDecimalSeparator") }
  public static var currencyGroupingSeparator: CFNumberFormatterKey { k("CurrencyGroupingSeparator") }
  public static var currencySymbol: CFNumberFormatterKey { k("CurrencySymbol") }
  public static var decimalSeparator: CFNumberFormatterKey { k("DecimalSeparator") }
  public static var defaultFormat: CFNumberFormatterKey { k("DefaultFormat") }
  public static var exponentSymbol: CFNumberFormatterKey { k("ExponentSymbol") }
  public static var formatWidth: CFNumberFormatterKey { k("FormatWidth") }
  public static var formattingContext: CFNumberFormatterKey { k("FormattingContextKey") }
  public static var groupingSeparator: CFNumberFormatterKey { k("GroupingSeparator") }
  public static var groupingSize: CFNumberFormatterKey { k("GroupingSize") }
  public static var infinitySymbol: CFNumberFormatterKey { k("InfinitySymbol") }
  public static var internationalCurrencySymbol: CFNumberFormatterKey { k("InternationalCurrencySymbol") }
  public static var isLenient: CFNumberFormatterKey { k("IsLenient") }
  public static var maxFractionDigits: CFNumberFormatterKey { k("MaxFractionDigits") }
  public static var maxIntegerDigits: CFNumberFormatterKey { k("MaxIntegerDigits") }
  public static var maxSignificantDigits: CFNumberFormatterKey { k("MaxSignificantDigits") }
  public static var minFractionDigits: CFNumberFormatterKey { k("MinFractionDigits") }
  public static var minIntegerDigits: CFNumberFormatterKey { k("MinIntegerDigits") }
  public static var minSignificantDigits: CFNumberFormatterKey { k("MinSignificantDigits") }
  public static var minusSign: CFNumberFormatterKey { k("MinusSign") }
  public static var multiplier: CFNumberFormatterKey { k("Multiplier") }
  public static var naNSymbol: CFNumberFormatterKey { k("NaNSymbol") }
  public static var negativePrefix: CFNumberFormatterKey { k("NegativePrefix") }
  public static var negativeSuffix: CFNumberFormatterKey { k("NegativeSuffix") }
  public static var paddingCharacter: CFNumberFormatterKey { k("PaddingCharacter") }
  public static var paddingPosition: CFNumberFormatterKey { k("PaddingPosition") }
  public static var perMillSymbol: CFNumberFormatterKey { k("PerMillSymbol") }
  public static var percentSymbol: CFNumberFormatterKey { k("PercentSymbol") }
  public static var plusSign: CFNumberFormatterKey { k("PlusSign") }
  public static var positivePrefix: CFNumberFormatterKey { k("PositivePrefix") }
  public static var positiveSuffix: CFNumberFormatterKey { k("PositiveSuffix") }
  public static var roundingIncrement: CFNumberFormatterKey { k("RoundingIncrement") }
  public static var roundingMode: CFNumberFormatterKey { k("RoundingMode") }
  public static var secondaryGroupingSize: CFNumberFormatterKey { k("SecondaryGroupingSize") }
  public static var useGroupingSeparator: CFNumberFormatterKey { k("UseGroupingSeparator") }
  public static var useSignificantDigits: CFNumberFormatterKey { k("UseSignificantDigits") }
  public static var usesCharacterDirection: CFNumberFormatterKey { k("UsesCharacterDirection") }
  public static var zeroSymbol: CFNumberFormatterKey { k("ZeroSymbol") }
}
/// NumberFormatter's properties have the names of the keys, but for the first letter.
private let wholeNumbers: [String: ReferenceWritableKeyPath<NumberFormatter, Int>] = ["GroupingSize": \.groupingSize, "SecondaryGroupingSize": \.secondaryGroupingSize, "MinIntegerDigits": \.minimumIntegerDigits, "MaxIntegerDigits": \.maximumIntegerDigits, "MinFractionDigits": \.minimumFractionDigits, "MaxFractionDigits": \.maximumFractionDigits, "MinSignificantDigits": \.minimumSignificantDigits, "MaxSignificantDigits": \.maximumSignificantDigits, "FormatWidth": \.formatWidth]
private let switches: [String: ReferenceWritableKeyPath<NumberFormatter, Bool>] = ["UseGroupingSeparator": \.usesGroupingSeparator, "UseSignificantDigits": \.usesSignificantDigits, "AlwaysShowDecimalSeparator": \.alwaysShowsDecimalSeparator, "IsLenient": \.isLenient]
private let texts: [String: (get: (NumberFormatter) -> String?, set: (NumberFormatter, String?) -> Void)] = [
  "CurrencyCode": ({ $0.currencyCode }, { $0.currencyCode = $1 ?? "" }),
  "CurrencySymbol": ({ $0.currencySymbol }, { $0.currencySymbol = $1 ?? "" }),
  "DecimalSeparator": ({ $0.decimalSeparator }, { $0.decimalSeparator = $1 ?? "" }),
  "GroupingSeparator": ({ $0.groupingSeparator }, { $0.groupingSeparator = $1 ?? "" }),
  "PositivePrefix": ({ $0.positivePrefix }, { $0.positivePrefix = $1 ?? "" }),
  "PositiveSuffix": ({ $0.positiveSuffix }, { $0.positiveSuffix = $1 ?? "" }),
  "NegativePrefix": ({ $0.negativePrefix }, { $0.negativePrefix = $1 ?? "" }),
  "NegativeSuffix": ({ $0.negativeSuffix }, { $0.negativeSuffix = $1 ?? "" }),
  "PercentSymbol": ({ $0.percentSymbol }, { $0.percentSymbol = $1 ?? "" }),
  "MinusSign": ({ $0.minusSign }, { $0.minusSign = $1 ?? "" }),
  "PlusSign": ({ $0.plusSign }, { $0.plusSign = $1 ?? "" }),
  "ZeroSymbol": ({ $0.zeroSymbol }, { $0.zeroSymbol = $1 ?? "" }),
  "NaNSymbol": ({ $0.notANumberSymbol }, { $0.notANumberSymbol = $1 ?? "" }),
  "PaddingCharacter": ({ $0.paddingCharacter }, { $0.paddingCharacter = $1 ?? "" }),
]
public func CFNumberFormatterSetProperty(_ f: CFNumberFormatter!, _ key: CFNumberFormatterKey!, _ value: CFTypeRef!) {
  let name = String((key.rawValue as String).dropFirst("kCFNumberFormatter".count)), number = value as? NSNumber
  if let path = wholeNumbers[name] { f.own[keyPath: path] = number?.intValue ?? 0 } else if let path = switches[name] { f.own[keyPath: path] = number?.boolValue ?? false }
  else if let path = texts[name] { path.set(f.own, value as? String) }
  else if name == "Multiplier" { f.own.multiplier = number }
  else if name == "RoundingMode" { f.own.roundingMode = NumberFormatter.RoundingMode(rawValue: numericCast(number?.intValue ?? 0)) ?? .halfEven }
  else { f.extra[name] = value }
}
public func CFNumberFormatterCopyProperty(_ f: CFNumberFormatter!, _ key: CFNumberFormatterKey!) -> CFTypeRef! {
  let name = String((key.rawValue as String).dropFirst("kCFNumberFormatter".count))
  if let path = wholeNumbers[name] { return NSNumber(value: f.own[keyPath: path]) }
  if let path = switches[name] { return NSNumber(value: f.own[keyPath: path]) }
  if let path = texts[name] { return ns(path.get(f.own)) }
  if name == "Multiplier" { return f.own.multiplier }
  if name == "RoundingMode" { return NSNumber(value: Int(f.own.roundingMode.rawValue)) }
  return f.extra[name]
}

// MARK: Text in another script


public let kCFStringTransformToLatin: CFString! = "Any-Latin", kCFStringTransformLatinKatakana: CFString! = "Latin-Katakana", kCFStringTransformLatinHiragana: CFString! = "Latin-Hiragana"
public let kCFStringTransformLatinHangul: CFString! = "Latin-Hangul", kCFStringTransformLatinArabic: CFString! = "Latin-Arabic", kCFStringTransformLatinHebrew: CFString! = "Latin-Hebrew"
public let kCFStringTransformLatinThai: CFString! = "Latin-Thai", kCFStringTransformLatinCyrillic: CFString! = "Latin-Cyrillic", kCFStringTransformLatinGreek: CFString! = "Latin-Greek"
public let kCFStringTransformHiraganaKatakana: CFString! = "Hiragana-Katakana", kCFStringTransformFullwidthHalfwidth: CFString! = "Fullwidth-Halfwidth", kCFStringTransformMandarinLatin: CFString! = "Han-Latin"
public let kCFStringTransformToXMLHex: CFString! = "Any-Hex/XML", kCFStringTransformToUnicodeName: CFString! = "Any-Name"
public let kCFStringTransformStripCombiningMarks: CFString! = "NFD; [:nonspacing mark:]Remove; NFC", kCFStringTransformStripDiacritics: CFString! = "NFD; [:Diacritic:]Remove; NFC"
@discardableResult public func CFStringTransform(_ string: CFMutableString!, _ range: UnsafeMutablePointer<CFRange>!, _ name: CFString!, _ reverse: Bool) -> Bool {
  let part = range.map { NSRange(location: $0.pointee.location, length: $0.pointee.length) } ?? NSRange(location: 0, length: string.length); var new = part
  guard string.applyTransform(StringTransform(name as String), reverse: reverse, range: part, updatedRange: &new) else { return false }
  range?.pointee = CFRange(location: new.location, length: new.length); return true
}
