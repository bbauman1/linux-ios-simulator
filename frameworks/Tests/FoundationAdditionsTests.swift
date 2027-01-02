import Dispatch
import Foundation
@_spi(Simulator) import FoundationAdditions
import _SubBundles
import FoundationNetworking
import UniformTypeIdentifiers

final class Thing: NSObject { static nonisolated(unsafe) var gone = 0; deinit { Thing.gone += 1 } }
final class Presenter: NSObject, NSFilePresenter, @unchecked Sendable {
  let presentedItemURL: URL?, presentedItemOperationQueue = OperationQueue(); let changed = DispatchSemaphore(value: 0)
  init(_ url: URL) { presentedItemURL = url }
  func presentedItemDidChange() { changed.signal() }
}

@main struct Main {
  static func wait<T: Sendable>(_ start: (@escaping @Sendable (T) -> Void) -> Void) -> T? {
    let done = DispatchSemaphore(value: 0); nonisolated(unsafe) var result: T?
    start { result = $0; done.signal() }
    return done.wait(timeout: .now() + 5) == .success ? result : nil
  }

  @MainActor static func formatters() {
    let us = Locale(identifier: "en_US")
    var calendar = Calendar(identifier: .gregorian); calendar.locale = us; calendar.timeZone = TimeZone(identifier: "UTC")!
    // Apple declares a date formatter's words with a `!`, so both ways of use compile.
    let words = DateFormatter(); words.locale = us
    same("\(words.monthSymbols?[0] ?? "") \(words.monthSymbols[11]) \(words.monthSymbols.count)", "January December 12", "names of the months")
    let days: [String]? = words.weekdaySymbols; same(days?.first ?? "", "Sunday", "names of the days")
    words.monthSymbols = ["first"]; words.amSymbol = "am"; same("\(words.monthSymbols.first ?? "") \(words.amSymbol?.count ?? 0)", "first 2", "own words")
    words.monthSymbols = nil; same(words.monthSymbols.first ?? "", "January", "nil gives back the language's")
    // The rewriter gives apps this under Apple's name, Date.ComponentsFormatStyle
    let begin = Date(timeIntervalSinceReferenceDate: 0), later = begin ..< begin + 7800
    same(Date._ComponentsFormatStyle(style: .narrow, locale: us, fields: [.minute]).format(begin ..< begin + 480), "8m", "minutes")
    same(Date._ComponentsFormatStyle(style: .wide, locale: us).format(later), "2 hours, 10 minutes", "wide"); same(Date._ComponentsFormatStyle(style: .abbreviated, locale: us).format(later), "2 hr, 10 min", "abbreviated")
    same(UnitTemperature(forLocale: us).symbol + UnitTemperature(forLocale: Locale(identifier: "de_DE")).symbol, "°F°C", "a place's unit")
    func duration(_ seconds: TimeInterval, _ style: DateComponentsFormatter.UnitsStyle, _ units: NSCalendar.Unit = [.hour, .minute, .second], _ change: (DateComponentsFormatter) -> Void = { _ in }) -> String? {
      let formatter = DateComponentsFormatter(); formatter.calendar = calendar; formatter.unitsStyle = style; formatter.allowedUnits = units; change(formatter)
      return formatter.string(from: seconds)
    }
    let inDays = DateComponentsFormatter(); inDays.calendar = calendar; inDays.unitsStyle = .full
    same(inDays.string(from: DateComponents(day: 7)), "7 days", "days don't become weeks"); same(inDays.string(from: DateComponents(weekOfMonth: 1)), "1 week", "a week stays one")
    same(duration(3725, .positional), "1:02:05", "positional"); same(duration(65, .positional), "1:05", "positional without hours")
    same(duration(3725, .full), "1 hour, 2 minutes, 5 seconds", "full"); same(duration(3725, .abbreviated), "1h 2m 5s", "abbreviated")
    same(duration(3725, .short), "1 hr, 2 min, 5 sec", "short"); same(duration(3725, .spellOut), "one hour, two minutes, five seconds", "spelled out")
    same(duration(3725, .full) { $0.maximumUnitCount = 1 }, "1 hour", "one unit"); same(duration(0, .full), "0 seconds", "nothing")
    same(duration(300, .full) { $0.includesApproximationPhrase = true; $0.includesTimeRemainingPhrase = true }, "About 5 minutes remaining", "Apple's documented example")

    var start: NSDate?, length: TimeInterval = 0
    let found = (calendar as NSCalendar).range(of: .day, start: &start, interval: &length, for: Date(timeIntervalSince1970: 100_000))
    check(found && start?.timeIntervalSince1970 == 86_400 && length == 86_400, "the day around a moment")

    let relative = RelativeDateTimeFormatter(); relative.locale = us; relative.calendar = calendar
    same(relative.localizedString(fromTimeInterval: -7200), "2 hours ago", "2 hours ago"); same(relative.localizedString(from: DateComponents(day: -1)), "1 day ago", "1 day ago")
    relative.dateTimeStyle = .named; same(relative.localizedString(from: DateComponents(day: -1)), "yesterday", "yesterday")
    relative.locale = Locale(identifier: "de_DE"); same(relative.localizedString(from: DateComponents(day: 2)), "übermorgen", "German")
    let list = ListFormatter(); list.locale = us
    same(list.string(from: ["a", "b", "c"]), "a, b, and c", "list"); same(list.string(from: ["a"]), "a", "list of one"); same(list.string(from: []), "", "empty list")

    let measure = MeasurementFormatter(); measure.locale = us; measure.unitOptions = .providedUnit
    same(measure.string(from: Measurement(value: 1.5, unit: UnitLength.kilometers)), "1.5 km", "km")
    measure.unitStyle = .long; same(measure.string(from: Measurement(value: 2, unit: UnitSpeed.kilometersPerHour)), "2 kilometers per hour", "long")
    measure.numberFormatter.maximumFractionDigits = 0; measure.unitStyle = .medium
    same(measure.string(from: Measurement(value: 1.6, unit: UnitMass.kilograms)), "2 kg", "digits")
    var name = PersonNameComponents(); name.givenName = "Anna"; name.familyName = "Smith"
    same(name.formatted(), "Anna Smith", "name"); same(name.formatted(.name(style: .abbreviated)), "AS", "initials")
  }

  /// Names that Foundation has too. If a module declares them again, code that uses them doesn't compile.
  static func names() {
    same([NSNotification.Name.NSCalendarDayChanged, .NSSystemClockDidChange].map(\.rawValue), ["NSCalendarDayChangedNotification", "NSSystemClockDidChangeNotification"], "names of notifications")
    var number = Decimal(string: "-12.34")!
    same([Int(number._exponent), Int(number._length), Int(number._isNegative), Int(number._mantissa.0)], [-2, 1, 1, 1234], "parts of a decimal number")
    number._isNegative = 0; number._exponent = -1
    same(number, Decimal(string: "123.4")!, "a decimal number with other parts")
    same(Decimal(_exponent: 1, _length: 1, _isNegative: 1, _isCompact: 1, _reserved: 0, _mantissa: (7, 0, 0, 0, 0, 0, 0, 0)), -70, "a decimal number made of parts")
    same(NSExceptionName.decimalNumberExactnessException.rawValue, "NSDecimalNumberExactnessException", "name of an exception"); same(NSString.EnumerationOptions.localized.rawValue, 1 << 10, "an option")
  }
  static func progress() {
    let p = Progress(totalUnitCount: 10); p.completedUnitCount = 3
    func words() -> [String] { [p.localizedDescription ?? "", p.localizedAdditionalDescription ?? ""] }
    same(words(), ["30% completed", "3 of 10"], "how far it is")
    p.kind = .file; p.fileOperationKind = .downloading; p.totalUnitCount = 3_000_000; p.completedUnitCount = 1_000_000
    same(words(), ["Downloading files…", "1.0 MB of 3.0 MB"], "a download")
    p.estimatedTimeRemaining = 75; p.throughput = 250_000; same(words()[1], "1.0 MB of 3.0 MB (250 KB/s) — About 1 minute, 15 seconds remaining", "its speed and time")
    p.fileURL = URL(fileURLWithPath: "/a/Notes.txt"); same(words()[0], "Downloading “Notes.txt”…", "one file"); p.fileTotalCount = 12; same(words()[0], "Downloading 12 files…", "many files")
    same([p.throughput, p.fileTotalCount, p.fileCompletedCount], [250_000, 12, nil], "numbers of files"); simulatorSetProgressText(p, "Almost", more: false); same(words()[0], "Almost", "an app's own words")
  }
  static func localization() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("l10n-\(getpid()).bundle"), en = folder.appendingPathComponent("en.lproj")
    try FileManager.default.createDirectory(at: en, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
    try Data(#""Hi %@" = "Hello, %@!"; "swap %@ %@" = "%2$@ before %1$@"; "bold" = "**Bold** move";"#.utf8).write(to: en.appendingPathComponent("Localizable.strings"))
    let one: [String: Any] = ["NSStringFormatSpecTypeKey": "NSStringPluralRuleType", "NSStringFormatValueTypeKey": "lld", "zero": "nothing", "one": "%lld item", "other": "%lld items"]
    try PropertyListSerialization.data(fromPropertyList: [
      "%lld items": ["NSStringLocalizedFormatKey": "%#@n@", "n": one],
      "%lld in %lld": ["NSStringLocalizedFormatKey": "%#@n@ in %#@boxes@", "n": one, "boxes": ["one": "%lld box", "other": "%lld boxes"]],
      "%@ has %lld": ["NSStringLocalizedFormatKey": "%1$@ has %2$#@n@, 100%%", "n": one],
    ] as [String: Any], format: .xml, options: 0).write(to: en.appendingPathComponent("Localizable.stringsdict"))
    let bundle = Bundle(url: folder)!
    func text(_ value: String.LocalizationValue) -> String { String(localized: value, bundle: bundle, locale: Locale(identifier: "en_US")) }
    same(text("Hi \("Ann")"), "Hello, Ann!", "one value"); same(text("swap \("a") \("b")"), "b before a", "positions"); same(text("not there \(3)"), "not there 3", "no translation")
    same(text("\(1) items"), "1 item", "one"); same(text("\(5) items"), "5 items", "other"); same(text("\(0) items"), "nothing", "zero")
    same(text("\(1) in \(2)"), "1 item in 2 boxes", "two plurals"); same(text("\("Ann") has \(1)"), "Ann has 1 item, 100%", "positions in a plural")
    same(text("100% sure"), "100% sure", "percent alone"); same(text("100% of \(4)"), "100% of 4", "percent with a value")
    same(LocalizedStringResource("Hi \("Ann")").key, "Hi %@", "key of a resource")
    for language in ["ja", "de", "zh-Hant", "pt-BR"] {
      let other = folder.appendingPathComponent("\(language).lproj"); try FileManager.default.createDirectory(at: other, withIntermediateDirectories: true)
      try Data("\"Hi\" = \"Hi in \(language)\";".utf8).write(to: other.appendingPathComponent("Localizable.strings"))
    }
    try Data("\"Hi\" = \"Hi in English\";".utf8).write(to: en.appendingPathComponent("Words.strings"))
    func chosen(_ wanted: String...) -> String? { simulatorLanguages(from: ["Base", "ja", "de", "zh-Hant", "pt-BR", "en"], for: wanted).first }
    same(chosen("en-US"), "en", "the phone's language, not the first one"); same(chosen("fr-CA", "de-AT"), "de", "the second language that is wanted")
    same(chosen("zh-TW"), "zh-Hant", "Chinese by region"); same(chosen("pt-PT"), "pt-BR", "another region"); same(chosen("zh-Hans-CN", "en"), "en", "not the other script")
    // An app with Base.lproj and one translation: what it was written in is in Base.lproj.
    let small = folder.appendingPathComponent("small")
    for name in ["Base", "he"] { try FileManager.default.createDirectory(at: small.appendingPathComponent("\(name).lproj"), withIntermediateDirectories: true) }
    try PropertyListSerialization.data(fromPropertyList: ["CFBundleDevelopmentRegion": "en", "CFBundleIdentifier": "org.example.small"], format: .xml, options: 0).write(to: small.appendingPathComponent("Info.plist"))
    same(simulatorLanguages(of: Bundle(path: small.path)!), ["en"], "Base.lproj counts as the language that the app was written in")
    // The folder of one language as a bundle: its own rules for plurals, whatever the phone speaks
    let ar = folder.appendingPathComponent("ar.lproj"); try FileManager.default.createDirectory(at: ar, withIntermediateDirectories: true)
    try PropertyListSerialization.data(fromPropertyList: ["in %lld years": ["NSStringLocalizedFormatKey": "%#@n@", "n": ["zero": "z", "one": "o", "two": "t", "few": "f", "many": "m", "other": "x"]]], format: .xml, options: 0).write(to: ar.appendingPathComponent("Localizable.plurals"))
    let arabic = Bundle(path: ar.path)!
    same([0, 1, 2, 3, 11, 100].map { String(localized: "in \($0) years", bundle: arabic, locale: Locale(identifier: "ar")) }, ["z", "o", "t", "f", "m", "x"], "six forms in Arabic")
    same([1, 2, 11].map { simulatorFormat(simulatorLocalizedString("in %lld years", nil, arabic, ""), nil, [$0]) }, ["o", "t", "m"], "the same through a format")
    // The app itself in another language, as with -AppleLanguages "(ar)"
    UserDefaults.standard.set("(ar)", forKey: "AppleLanguages"); same(simulatorLanguages(from: ["en", "ar"], for: nil), ["ar"], "asked for at the start"); UserDefaults.standard.removeObject(forKey: "AppleLanguages")
    let mixed = Bundle(path: folder.path)!
    same(simulatorLocalizedString("Hi", "Words", mixed, ""), "Hi in English", "a table in the phone's language"); same(simulatorLocalizedString("Ho", "Words", mixed, ""), "Ho", "the key when there is no text")
    let elsewhere: Bundle? = nil
    same(LocalizedStringResource(.init("Hi"), table: nil, bundle: elsewhere ?? .main, comment: nil).key, "Hi", "resource in a bundle")
    same(String(localized: "\(UInt64(7), specifier: "%03llu") \(Float(1.5), specifier: "%.2f")"), "007 1.50", "numbers with a format of their own")
    same(URLError(URLError.Code(rawValue: NSURLErrorTimedOut)).code, .timedOut, "code from a number")
    #if !SIM_OBJC_RUNTIME  // Swift for Linux has a list of codes. Apple's keep any number.
    same(URLError.Code(rawValue: 7), .unknown, "unknown code")
    #endif
    var before: NSString?
    check(Scanner(string: "ab<c").scanUpTo("<", into: &before), "scan up to"); same(before, "ab", "text before")
    let loose = Data("\u{FEFF}// a\n{name: 'it\\'s \"so\"', /* b */ $n: [+.5, 5., 0x1F, -2e3, true, null,], \"url\": 'https://a/b',}".utf8)
    #if SIM_OBJC_RUNTIME
    let read = try! JSONSerialization.jsonObject(with: loose, options: .json5Allowed) as! NSDictionary
    same(read, ["name": "it's \"so\"", "$n": [0.5, 5, 31, -2000, true, NSNull()] as [Any], "url": "https://a/b"] as NSDictionary, "loose JSON")
    same(try! JSONSerialization.jsonObject(with: Data("a: 1".utf8), options: [.json5Allowed, .topLevelDictionaryAssumed]) as! NSDictionary, ["a": 1], "without braces")
    check((try? JSONSerialization.jsonObject(with: Data("[oops]".utf8), options: .json5Allowed)) == nil, "what isn't JSON in any way")
    #else
    check((try? JSONSerialization.jsonObject(with: loose, options: .json5Allowed)) == nil, "loose JSON needs the Objective-C route")
    #endif
    check((try? JSONSerialization.jsonObject(with: loose)) == nil, "loose JSON only if asked")
    let long = Scanner(string: " 18446744073709551615 x"); var number: UInt64 = 0; check(long.scanUnsignedLongLong(&number) && number == .max, "a long number"); check(!long.scanUnsignedLongLong(&number), "no number")
    check(NSBundleResourceRequest(tags: ["level"]).tags == ["level"], "on-demand resources")
    let scanned = Scanner(string: "12ab"); var digits: NSString?; check(scanned.scanCharacters(from: .decimalDigits, into: &digits), "scan characters"); same(digits, "12", "the digits"); check(!scanned.scanUpToCharacters(from: .letters, into: &digits), "nothing before the letters")
    let object: NSObject = NSString(string: "text"); same(String(format: "%@ %@", object, NSNumber(value: 3)), "text 3", "objects in a format")
    let bold = AttributedString(localized: "bold", bundle: bundle)
    same(String(bold.characters), "Bold move", "Markdown in a translation"); same(bold.runs.first?.inlinePresentationIntent, .stronglyEmphasized, "bold")
  }

  /// Apps that let people choose a language change the class of the main bundle.
  static func ownBundles() throws {
    let bundle = Bundle.main, place = bundle.bundlePath
    same(object_setClass(bundle, AnswersItself.self) == Bundle.self, true, "the class that a bundle had")
    same(bundle is AnswersItself && bundle.bundlePath == place, true, "a bundle with a class of the app's own")
    same(NSLocalizedString("hello", comment: ""), "own hello", "its texts")
    _ = object_setClass(bundle, Bundle.self)
    same(NSLocalizedString("hello", comment: ""), "hello", "the usual texts again")
    let source = "One\n**two** three", read = try AttributedString(markdown: source, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace, appliesSourcePositionAttributes: true))
    let position = read.runs.first { $0.inlinePresentationIntent?.contains(.stronglyEmphasized) == true }?.markdownSourcePosition
    same(position, .init(startLine: 2, startColumn: 3, endLine: 2, endColumn: 5), "where Markdown comes from")
    same(position.flatMap { Range($0, in: source) }.map { String(source[$0]) }, "two", "and the text there")
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("plain.txt"); try Data("a".utf8).write(to: file)
    same(try URL(resolvingAliasFileAt: file).lastPathComponent, "plain.txt", "a file that is no alias")
  }
  static func markdown() throws {
    func runs(_ text: String, _ syntax: AttributedString.MarkdownParsingOptions.InterpretedSyntax = .inlineOnly) throws -> String {
      let result = try AttributedString(markdown: text, options: .init(interpretedSyntax: syntax))
      return result.runs.map { "\(String(result[$0.range].characters)):\($0.inlinePresentationIntent?.rawValue ?? 0)\($0.link.map { "→\($0.absoluteString)" } ?? "")" }.joined(separator: "|")
    }
    same(try runs("**b** *i* `c*` ~~s~~"), "b:2| :0|i:1| :0|c*:4| :0|s:32", "kinds"); same(try runs("***x***"), "x:3", "both"); same(try runs("a_b_c 2 * 3 **open"), "a_b_c 2 * 3 **open:0", "not marks")
    same(try runs("see [the **site**](https://a.co/x_(y) \"T\")!"), "see :0|the :0→https://a.co/x_(y)|site:2→https://a.co/x_(y)|!:0", "link"); same(try runs("1 \\* 2"), "1 * 2:0", "escape")
    same(try runs("<https://a.co> [x"), "https://a.co:0→https://a.co| [x:0", "autolink"); same(try runs("# Head\n\n- one\n- two", .full), "Head:0|one:0|two:0", "blocks")
    same(try runs("*a **b** c*"), "a :1|b:3| c:1", "nested"); same(try runs("a\n b", .full), "a:0| :64|b:0", "soft break"); same(try runs("a\n b", .inlineOnlyPreservingWhitespace), "a\n b:0", "white space kept")
    let picture = try AttributedString(markdown: "see ![a *cat*](cat.png \"T\")", baseURL: URL(string: "https://a.co/")!)
    same(String(picture.characters), "see a cat", "a picture's words"); same(picture.runs.last?.imageURL?.absoluteString, "https://a.co/cat.png", "its address"); same(picture.runs.last?.link, nil, "no link")
    func blocks(_ text: String) throws -> String {
      let result = try AttributedString(markdown: text)
      return result.runs[AttributeScopes.FoundationAttributes.PresentationIntentAttribute.self].map { "\(String(result[$0.1].characters))<\(($0.0?.components ?? []).map { $0.kind.debugDescription }.joined(separator: " "))" }.joined(separator: "|")
    }
    same(try blocks("1. a\n   - b\n   - c\n2. d\n\ne"), "a<paragraph listItem 1 orderedList|b<paragraph listItem 1 unorderedList listItem 1 orderedList|c<paragraph listItem 2 unorderedList listItem 1 orderedList|d<paragraph listItem 2 orderedList|e<paragraph", "a list in a list")
    same(try blocks("> a\nb\n>\n> - c\n\nd"), "a b<paragraph blockQuote|c<paragraph listItem 1 unorderedList blockQuote|d<paragraph", "a list in a quote")
    same(try blocks("|a|b|\n|:-:|--:|\n|1|`x|y`|\n\nz"), "a<tableCell 0 tableHeaderRow table 2|b<tableCell 1 tableHeaderRow table 2|1<tableCell 0 tableRow 1 table 2|x|y<tableCell 1 tableRow 1 table 2|z<paragraph", "a table")
    same(try blocks("- a\n\n  ```swift\n  x\n    y\n  ```\n- b\n\nT\n==\n\n    code"), "a<paragraph listItem 1 unorderedList|x\n  y\n<codeBlock 'swift' listItem 1 unorderedList|b<paragraph listItem 2 unorderedList|T<header 1|code\n<codeBlock ''", "code in a list and a heading by its line")
    same(try blocks("- a\n- <p>b</p>\n- c"), "a<paragraph listItem 1 unorderedList|<p>b</p>\n<listItem 2 unorderedList|c<paragraph listItem 3 unorderedList", "HTML in a list")
    same(try blocks("<div>\n*x*\n\ny <b>z</b>\n\n<!-- a\n\nb -->\n\n<my-tag a=\"1\">\nw"), "<div>\n*x*\n<|y <b>z</b><paragraph|<!-- a\n\nb -->\n<my-tag a=\"1\">\nw\n<", "HTML blocks")
  }

  static func markdownInOtherForms() throws {
    let text = try AttributedString(markdown: "# A\n\nb **c** [d](https://a.co)"), old = try NSAttributedString(markdown: "# A\n\nb **c** [d](https://a.co)")
    same(old.string, "Ab c d", "its text"); same(old.attribute(.inlinePresentationIntent, at: 3, effectiveRange: nil) as? Int, 2, "bold as a number")
    same(AttributedString(old), text, "there and back")
    same(try JSONDecoder().decode(AttributedString.self, from: JSONEncoder().encode(text)), text, "written and read")
  }

  /// As if it were Saturday, 2 January 2027, 10:30 in New York
  static func textDates() throws {
    var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(identifier: "America/New_York")!; let now = calendar.date(from: DateComponents(year: 2027, month: 1, day: 2, hour: 10, minute: 30))!
    let show = DateFormatter(); show.locale = Locale(identifier: "en_US_POSIX"); show.timeZone = calendar.timeZone; show.dateFormat = "yyyy-MM-dd HH:mm"
    func found(_ text: String, _ locale: String = "en_US") -> String { TextDates(now: now, calendar: calendar, locale: Locale(identifier: locale)).matches(text, NSRange(text.startIndex..., in: text)).map { "\((text as NSString).substring(with: $0.range))=\(show.string(from: $0.date))" + ($0.duration > 0 ? "+\(Int($0.duration / 60))" : "") + ($0.zone.map { " \($0.secondsFromGMT() / 3600)" } ?? "") }.joined(separator: " | ") }
    for (text, want) in [
      ("book the cab tomorrow at 9", "tomorrow at 9=2027-01-03 09:00"), ("Dinner tomorrow at 7:30 pm!", "tomorrow at 7:30 pm=2027-01-03 19:30"), ("call Ann today", "today=2027-01-02 12:00"), ("tomorrow at 5", "tomorrow at 5=2027-01-03 17:00"), ("at 6pm", "6pm=2027-01-02 18:00"),
      ("Friday", "Friday=2027-01-08 12:00"), ("next Friday 8am", "next Friday 8am=2027-01-08 08:00"), ("last Monday", "last Monday=2026-12-28 12:00"), ("noon on Sunday", "noon on Sunday=2027-01-03 12:00"), ("tonight", "tonight=2027-01-02 20:00"), ("tonight at 9", "tonight at 9=2027-01-02 21:00"), ("9pm tonight", "9pm tonight=2027-01-02 21:00"), ("tomorrow morning", "tomorrow morning=2027-01-03 09:00"),
      ("January 5th, 2028 at 3 PM", "January 5th, 2028 at 3 PM=2028-01-05 15:00"), ("Dec 30", "Dec 30=2026-12-30 12:00"), ("5 March", "5 March=2027-03-05 12:00"), ("Tue, Mar 9, 10:15", "Tue, Mar 9, 10:15=2027-03-09 10:15"), ("the 4th of July", "4th of July=2027-07-04 12:00"), ("2/3/2027", "2/3/2027=2027-02-03 12:00"), ("25/12/26", "25/12/26=2026-12-25 12:00"),
      ("Mar 9, 3-5pm", "Mar 9, 3-5pm=2027-03-09 15:00+120"), ("10 am to 1 pm tomorrow", "10 am to 1 pm tomorrow=2027-01-03 10:00+180"), ("10:00–11:30", "10:00–11:30=2027-01-02 10:00+90"), ("11-1pm", "11-1pm=2027-01-02 11:00+120"), ("3pm PST", "3pm PST=2027-01-02 18:00 -8"), ("2027-01-05T10:00:00Z", "2027-01-05T10:00:00Z=2027-01-05 05:00 0"), ("2027-02-28", "2027-02-28=2027-02-28 12:00"),
      ("in 2 hours", "in 2 hours=2027-01-02 12:30"), ("in three days at 8 am", "in three days at 8 am=2027-01-05 08:00"), ("today, then Monday", "today=2027-01-02 12:00 | Monday=2027-01-04 12:00"), ("Wed 4pm", "Wed 4pm=2027-01-06 16:00"),
      ("I sat in the sun and may go at 3 or 1/2 or February 30 or v1.2.3 or 25:00 or march on", ""), ("a dozen eggs, 12 apples, 3 a day", ""),
    ] { same(found(text), want, text) }
    same(found("2/3/2027", "de_DE"), "2/3/2027=2027-03-02 12:00", "day first"); same(found("morgen um 9 Uhr", "de_DE"), "morgen um 9 Uhr=2027-01-03 09:00", "German"); same(found("5. März 2027 um 15:30", "de_DE"), "5. März 2027 um 15:30=2027-03-05 15:30", "German"); same(found("vendredi à 14:00", "fr_FR"), "vendredi à 14:00=2027-01-08 14:00", "French"); same(found("3 de marzo", "es_ES"), "3 de marzo=2027-03-03 12:00", "Spanish")
    typealias Kind = NSTextCheckingResult.CheckingType
    let all = try NSDataDetector(types: Kind.date.rawValue | Kind.address.rawValue | Kind.transitInformation.rawValue | Kind.phoneNumber.rawValue), text = "UA 123 lands tomorrow at 9, then to 1 Infinite Loop, Cupertino, CA 95014 or call (555) 123-4567 by 2027-01-05", got = all.matches(in: text, range: NSRange(text.startIndex..., in: text))
    same(got.map(\.resultType), [.transitInformation, .date, .address, .phoneNumber, .date], "kinds"); same(got.first?.components?[.airline], "United Airlines", "airline"); same(got.first?.components?[.flight], "123", "flight"); check(got.count > 2 && got[1].date != nil && got[1].duration == 0, "a date")
    same(got.count > 2 ? got[2].addressComponents : nil, [.street: "1 Infinite Loop", .city: "Cupertino", .state: "CA", .zip: "95014"], "address"); same(NSTextCheckingResult.dateCheckingResult(range: NSRange(location: 1, length: 2), date: now).date, now, "made by hand")
  }

  static func detector() throws {
    let detector = try NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue | NSTextCheckingResult.CheckingType.phoneNumber.rawValue)
    func found(_ text: String) -> String {
      detector.matches(in: text, options: [], range: NSRange(text.startIndex..., in: text)).map { "\((text as NSString).substring(with: $0.range))=\($0.url?.absoluteString ?? $0.phoneNumber ?? "")" }.joined(separator: " ")
    }
    same(found("See https://example.com/a?b=c."), "https://example.com/a?b=c=https://example.com/a?b=c", "address"); same(found("(www.example.com/x_(y))"), "www.example.com/x_(y)=https://www.example.com/x_(y)", "brackets")
    same(found("mail bob@example.com now"), "bob@example.com=mailto:bob@example.com", "mail"); same(found("👍 example.org"), "example.org=https://example.org", "after an emoji")
    same(found("file.txt a.b 1.2.3 x@y https://"), "", "not links"); same(found("call (555) 123-4567 on 2024-01-02"), "(555) 123-4567=(555) 123-4567", "phone")
    check((try? NSDataDetector(types: 0)) == nil, "no types")
    try textDates()
  }

  static func systemVersion() {
    let info = ProcessInfo.processInfo, now = info.operatingSystemVersion
    check(now.majorVersion >= 18 && now.minorVersion <= 2 && info.operatingSystemVersionString.hasPrefix("Version \(now.majorVersion)."), "the version of iOS, not of Linux: \(now) \(info.operatingSystemVersionString)")
    check(info.isOperatingSystemAtLeast(now) && !info.isOperatingSystemAtLeast(OperatingSystemVersion(majorVersion: now.majorVersion + 1, minorVersion: 0, patchVersion: 0)), "compared")
  }

  @MainActor static func undo() {
    final class Box { var value = 0; let undo: UndoManager; init(_ undo: UndoManager) { self.undo = undo }
      @MainActor func set(_ new: Int) { let old = value; undo.registerUndo(withTarget: self) { $0.set(old) }; value = new } }
    do {
      let u = UndoManager(), b = Box(u); u.groupsByEvent = false
      u.beginUndoGrouping(); u.registerUndo(withTarget: b) { _ in }; u.setActionIsDiscardable(true); u.endUndoGrouping()
      check(u.undoActionIsDiscardable, "a change that may be lost")
      u.beginUndoGrouping(); u.registerUndo(withTarget: b) { _ in }; u.endUndoGrouping()
      check(!u.undoActionIsDiscardable, "the next one may not")
    }
    let undo = UndoManager(), box = Box(undo)
    box.set(1); undo.setActionName("Change"); check(undo.canUndo && undo.groupingLevel == 1, "a group opens by itself"); same(undo.undoMenuItemTitle, "Undo Change", "title")
    undo.undo(); same(box.value, 0, "undone"); check(!undo.canUndo && undo.canRedo, "can redo"); same(undo.redoActionName, "Change", "redo name")
    undo.redo(); same(box.value, 1, "redone"); undo.undo(); box.set(7); check(!undo.canRedo, "a new change ends redo")
    nonisolated(unsafe) var asks = 0; let button = NotificationCenter.default.addObserver(forName: .NSUndoManagerCheckpoint, object: undo, queue: nil) { note in asks += 1; _ = (note.object as! UndoManager).canRedo }
    _ = undo.canRedo; same(asks, 1, "an observer that asks again is told once"); NotificationCenter.default.removeObserver(button)
    RunLoop.main.run(until: Date().addingTimeInterval(0.02)); same(undo.groupingLevel, 0, "closed at the end of the event")
    box.set(8); RunLoop.main.run(until: Date().addingTimeInterval(0.02)); undo.undo(); same(box.value, 7, "one event at a time"); undo.undo(); same(box.value, 0, "then the one before")
    undo.groupsByEvent = false; undo.removeAllActions()
    undo.beginUndoGrouping(); box.set(1); undo.beginUndoGrouping(); box.set(2); undo.endUndoGrouping(); undo.endUndoGrouping(); undo.undo(); same(box.value, 0, "nested groups go together")
    undo.levelsOfUndo = 2; for i in 1...4 { undo.beginUndoGrouping(); box.set(i); undo.endUndoGrouping() }
    undo.undo(); undo.undo(); check(box.value == 2 && !undo.canUndo, "two levels")
    undo.disableUndoRegistration(); box.set(9); undo.enableUndoRegistration(); check(!undo.canUndo, "registration off")
    undo.beginUndoGrouping(); box.set(3); undo.endUndoGrouping(); undo.removeAllActions(withTarget: box); check(!undo.canUndo, "target removed")
  }

  static func collections() {
    let list = NSPointerArray.weakObjects(), stays = Thing()
    func raw(_ t: Thing) -> UnsafeMutableRawPointer { Unmanaged.passUnretained(t).toOpaque() }
    autoreleasepool { let short = Thing(); list.addPointer(raw(short)); list.addPointer(nil); list.insertPointer(raw(stays), at: 1); withExtendedLifetime(short) {} }
    same(list.count, 3, "three pointers"); check(list.pointer(at: 0) == nil && list.pointer(at: 1) == raw(stays), "the weak pointer is empty")
    list.compact(); same(list.count, 1, "one is left"); check(list.allObjects.first as? Thing === stays, "the right one")
    let weak = NSHashTable<Thing>.weakObjects(), kept = Thing()
    autoreleasepool { let short = Thing(); weak.add(short); weak.add(kept); weak.add(kept); same(weak.count, 2, "two objects"); withExtendedLifetime(short) {} }
    same(weak.count, 1, "the weak one is gone"); check(weak.contains(kept), "the other is not")
    let map = NSMapTable<Thing, NSString>.weakToStrongObjects(); map.setObject("a", forKey: kept); autoreleasepool { let key = Thing(); map.setObject("b", forKey: key); withExtendedLifetime(key) {} }
    same(map.object(forKey: kept), "a", "map"); same(map.count, 1, "key gone")
    nonisolated(unsafe) var key: UInt8 = 0
    objc_setAssociatedObject(kept, &key, "hello", .OBJC_ASSOCIATION_RETAIN); same(objc_getAssociatedObject(kept, &key) as? String, "hello", "associated")
    let before = Thing.gone; for _ in 0..<300 { objc_setAssociatedObject(Thing(), &key, Thing(), .OBJC_ASSOCIATION_RETAIN) }
    check(Thing.gone - before > 400, "values of gone owners are let go: \(Thing.gone - before) of 600"); check(objc_getAssociatedObject(Thing(), &key) == nil, "a new object has none")
    objc_setAssociatedObject(kept, &key, nil, .OBJC_ASSOCIATION_RETAIN); check(objc_getAssociatedObject(kept, &key) == nil, "removed"); same(autoreleasepool { 5 }, 5, "autoreleasepool")
  }

  static func files() throws {
    check(URL.documentsDirectory.path.hasPrefix(NSHomeDirectory()) && URL.documentsDirectory.lastPathComponent == "Documents", "Documents: \(URL.documentsDirectory.path)")
    same(FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).map(\.path), [NSHomeDirectory() + "/Library"], "the library"); same(NSSearchPathForDirectoriesInDomains(.libraryDirectory, .userDomainMask, true), [NSHomeDirectory() + "/Library"], "its path")
    let place = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), one = place.appendingPathComponent("a"), two = place.appendingPathComponent("b"); var isStale = true
    try! FileManager.default.createDirectory(at: place, withIntermediateDirectories: true); try! Data([1]).write(to: one); let bookmark = try! one.bookmarkData()
    check(NSURL.fileURL(withPath: "/tmp/a", isDirectory: true).hasDirectoryPath && NSURL.fileURL(withPath: "/tmp/a").path == "/tmp/a", "NSURL's file addresses")
    check(try! URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &isStale).path == one.path && !isStale, "a bookmark"); try! FileManager.default.moveItem(at: one, to: two)
    check(try! URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &isStale).path == two.path && isStale, "after a new name")
    func found() -> String? { try? URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &isStale).path }
    try! Data([2]).write(to: one); same(found(), two.path, "another file has the old name"); check(isStale, "and the bookmark is stale")
    let handle = FileHandle(forWritingAtPath: two.path)!; handle.write(Data([3, 4])); try! handle.close(); same(found(), two.path, "after writing to it")
    try! FileManager.default.removeItem(at: two); try! Data([5]).write(to: place.appendingPathComponent("c")); same(found(), one.path, "replaced by a new file"); check(isStale, "which is stale too")
    try! FileManager.default.removeItem(at: place)
    check((try? URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &isStale)) == nil, "a file that is gone")
    let group = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "group.a")!
    check(group.path().hasSuffix(group.path) || group.path() == group.path + "/", "the shared folder has no characters that a URL writes differently")
    check(FileManager.default.fileExists(atPath: group.path) && FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: "../x") == nil, "shared folder")
    let file = group.appendingPathComponent("f"), other = Presenter(file), own = Presenter(file)
    NSFileCoordinator.addFilePresenter(other); NSFileCoordinator.addFilePresenter(own)
    var error: NSError?; NSFileCoordinator(filePresenter: own).coordinate(writingItemAt: file, options: .forReplacing, error: &error) { try? Data("x".utf8).write(to: $0) }
    check(error == nil && other.changed.wait(timeout: .now() + 2) == .success, "the other presenter is told"); check(own.changed.wait(timeout: .now() + 0.05) == .timedOut, "the writer is not")
    let stopped = NSFileCoordinator(); stopped.cancel(); stopped.coordinate(readingItemAt: file, error: &error) { _ in check(false, "cancelled") }; same(error?.code, CocoaError.userCancelled.rawValue, "cancelled")
    NSFileCoordinator.removeFilePresenter(other); NSFileCoordinator.removeFilePresenter(own)
  }

  static func sharing() async throws {
    let provider = NSItemProvider(object: "hello"); check(provider.hasItemConformingToTypeIdentifier("public.text") && !provider.hasItemConformingToTypeIdentifier("public.image"), "types")
    same(wait { done in provider.loadObject(ofClass: String.self) { text, _ in done(text) } } ?? nil, "hello", "text"); check(!provider.canLoadObject(ofClass: URL.self), "not a URL")
    let picture = NSItemProvider(); picture.suggestedName = "cat"
    picture.registerDataRepresentation(forTypeIdentifier: "public.png", visibility: .all) { $0(Data([1, 2]), nil); return nil }
    same(wait { done in picture.loadDataRepresentation(forTypeIdentifier: "public.image") { data, _ in done(data) } } ?? nil, Data([1, 2]), "data by a wider type")
    same(wait { done in picture.loadFileRepresentation(forTypeIdentifier: "public.png") { url, _ in done("\(url!.lastPathComponent) \((try? Data(contentsOf: url!))?.count ?? 0)") } }, "cat.png 2", "file")
    let link = NSItemProvider(item: URL(string: "https://a.co"), typeIdentifier: UTType.url.identifier)
    same((try await link.loadItem(forTypeIdentifier: "public.url") as? NSURL)?.absoluteString, "https://a.co", "link")
    same(wait { done in link.loadItem(forTypeIdentifier: "public.url") { (item: NSSecureCoding?, _) in done(item as? URL) } } ?? nil, URL(string: "https://a.co"), "a link for a handler")
    same(wait { done in NSItemProvider(item: "hello" as NSString, typeIdentifier: "public.plain-text").loadItem(forTypeIdentifier: "public.plain-text") { item, _ in done(item as? String) } } ?? nil, "hello", "a text for a handler")
    same(wait { done in picture.loadItem(forTypeIdentifier: "public.png") { item, _ in done(item as? Data) } } ?? nil, Data([1, 2]), "data for a handler")
    same(try? URL(fileURLWithPath: "/tmp").resourceValues(forKeys: [.isDirectoryKey, .fileProtectionKey]).fileProtection, URLFileProtection.none, "protection of a file")
    func passedOn(_ provider: NSItemProvider) async -> (any NSSecureCoding)? { await withCheckedContinuation { next in provider.loadItem(forTypeIdentifier: "public.url") { item, _ in nonisolated(unsafe) let item = item; next.resume(returning: item) } } }
    same((await passedOn(link) as? URL)?.absoluteString, "https://a.co", "link with Apple's type")
    var addresses: [String] = []
    try! NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)._simEnumerateMatches(in: "See https://a.co.", range: NSRange(location: 0, length: 17)) { match, _, _ in addresses.append(match?.url?.absoluteString ?? "") }
    same(addresses, ["https://a.co"], "links one by one")
    check(wait { done in link.loadDataRepresentation(forTypeIdentifier: "public.png") { data, error in done(data == nil && error != nil) } } == true, "missing form")
    struct Place: Codable, Equatable { var id = "a", floor: Int? = 2 }
    let plan = NSUserActivity(activityType: "plan"), carrier = NSItemProvider(); plan.title = "Trip"; plan.userInfo = ["days": 3]; carrier.registerObject(plan, visibility: .all)
    let brought = try await withCheckedThrowingContinuation { (c: CheckedContinuation<[String], any Error>) in _ = carrier.loadObject(ofClass: NSUserActivity.self) { one, error in
      let it = one as? NSUserActivity; c.resume(returning: [it?.activityType ?? "\(error as Any)", it?.title ?? "", "\(it?.userInfo?["days"] ?? 0)"]) } }
    same(brought, ["plan", "Trip", "3"], "an activity is dragged along")
    final class Kept {}; weak var watched: Kept?; do { let one = Kept(); watched = one; _ = Unmanaged.passRetained(one).autorelease() }; check(watched != nil, "autoreleased later")
    try await Task.sleep(for: .milliseconds(20)); check(watched == nil, "and then freed")
    let visit = NSUserActivity(activityType: "visit"); try? visit.setTypedPayload(Place())
    check((try? visit.typedPayload(Place.self)) == Place() && visit.userInfo?["id"] as? String == "a" && (try? visit.setTypedPayload([1])) == nil, "a payload with a type")
    let address = URL(string: "https://me@www.a.co:8080/b?c=d#e")!
    same(address.formatted(), "https://www.a.co:8080/b", "an address as text"); same(URL(string: "https://a.co:443/b")!.formatted(), "https://a.co/b", "the usual port")
    same(address.formatted(.url.scheme(.never).host(.omitSpecificSubdomains(["www"])).port(.never).query()), "a.co/b?c=d", "parts of an address")
    let activity = NSUserActivity(activityType: NSUserActivityTypeBrowsingWeb); activity.webpageURL = URL(string: "https://a.co"); activity.addUserInfoEntries(from: ["a": 1]); same(activity.userInfo?["a"] as? Int, 1, "activity")
  }

  static func threads() {
    var attributes = pthread_mutexattr_t(), mutex = pthread_mutex_t(); pthread_mutexattr_init(&attributes)
    same(pthread_mutexattr_settype(&attributes, PTHREAD_MUTEX_RECURSIVE), 0, "as on Apple's systems"); same(pthread_mutexattr_settype(&attributes, Int32(PTHREAD_MUTEX_RECURSIVE)), 0, "as on Linux")
    same(pthread_mutexattr_setpolicy_np(&attributes, PTHREAD_MUTEX_POLICY_FIRSTFIT_NP), 0, "policy"); pthread_mutex_init(&mutex, &attributes)
    check(pthread_mutex_lock(&mutex) == 0 && pthread_mutex_trylock(&mutex) == 0, "recursive")
  }

  static func serialQueues() async {
    let store = QueueStore()
    await withTaskGroup(of: Void.self) { group in for _ in 0..<100 { group.addTask { await store.add() } } }
    same(await store.count, 100, "an actor on a serial queue"); same(store.countOnQueue(), 100, "an actor from its queue")
    let set: NSSet? = ["a", "b", "a"], growing: NSMutableSet = [1, 2]; growing.add(3)
    same([set!.count, growing.count], [2, 3], "sets from a list")
  }
  static func process() async {
    same(ProcessInfo.processInfo.thermalState, .nominal, "thermal state"); check(!ProcessInfo.processInfo.isLowPowerModeEnabled, "low power")
    same(wait { ProcessInfo.processInfo.performExpiringActivity(withReason: "test", using: $0) }, false, "expiring activity")
    let source = DispatchSource.makeMemoryPressureSource(eventMask: [.warning, .critical], queue: .global())
    let event = wait { (done: @escaping @Sendable (UInt) -> Void) in
      source.setEventHandler { done((source.data as DispatchSource.MemoryPressureEvent).rawValue) }; source.resume()
      NotificationCenter.default.post(name: .init("SimulatorMemoryPressure"), object: nil, userInfo: ["event": 1]); NotificationCenter.default.post(name: .init("SimulatorMemoryPressure"), object: nil, userInfo: ["event": 4])
    }
    same(event, 4, "memory pressure"); source.cancel()
    var notes = NotificationCenter.default.notifications(named: .init("n")).makeAsyncIterator()
    NotificationCenter.default.post(name: .init("n"), object: nil, userInfo: ["i": 1]); let note = await notes.next(); same(note?.userInfo?["i"] as? Int, 1, "notifications as a sequence")
  }

  @MainActor static func main() async throws {
    formatters(); names(); progress(); try ownBundles(); try localization(); try markdown(); try markdownInOtherForms(); try detector(); systemVersion(); undo(); collections(); threads(); try files(); try await sharing(); await process(); await serialQueues()
    var size = 0; check(sysctlbyname("hw.machine", nil, &size, nil, 0) == 0 && size > 1, "sysctlbyname without Darwin")
    let plain = Data(String(repeating: "compress me ", count: 5000).utf8) as NSData
    check((try plain.compressed(using: .zlib)).length < 1000, "compressed"); check(try plain.compressed(using: .zlib).decompressed(using: .zlib) == plain, "decompressed"); check((try? plain.decompressed(using: .zlib)) == nil, "not compressed data")
    same(NSError().code, 0, "NSError()"); same(NSError(domain: "a", code: 3).code, 3, "NSError with a domain")
    let missing = NSError(domain: NSCocoaErrorDomain, code: 260, userInfo: [NSFilePathErrorKey: "/a/b.txt"]), refused = NSError(domain: NSURLErrorDomain, code: -1004, userInfo: [NSLocalizedDescriptionKey: "curl", "NSErrorFailingURLStringKey": "http://a.b"])
    same([missing.localizedDescription, refused.localizedDescription, NSError(domain: "a.b", code: 3).localizedDescription, URLError(.timedOut).localizedDescription],
         ["The file “b.txt” couldn’t be opened because there is no such file.", "Could not connect to the server.", "The operation couldn’t be completed. (a.b error 3.)", "The operation couldn’t be completed. (NSURLErrorDomain error -1001.)"], "texts of errors")
    same("\(NSError(domain: "a.b", code: 3, userInfo: [NSLocalizedDescriptionKey: "Own"]))", "Error Domain=a.b Code=3 \"Own\" UserInfo={NSLocalizedDescription=Own}", "an error's description")
    let copied = NSError(domain: NSCocoaErrorDomain, code: 516, userInfo: [NSFilePathErrorKey: "/a/b.txt", "NSDestinationFilePath": "/c/d.txt", "NSUserStringVariant": ["Copy"]])
    same([copied.localizedDescription, copied.localizedFailureReason, copied.localizedRecoverySuggestion], ["“b.txt” couldn’t be copied to “c” because an item with the same name already exists.", "A file with the name “b.txt” already exists.",
         "To save the file, either provide a different name, or move aside or delete the existing file, and try again."], "an error of a copy")
    let progress = Progress(totalUnitCount: 10), seen = Seen()
    var observation: NSKeyValueObservation? = progress.observe(\.fractionCompleted, options: [.initial, .new]) { _, change in seen.add(change.newValue ?? -1) }
    progress.completedUnitCount = 5; try await Task.sleep(nanoseconds: 400_000_000)
    same(seen.all, [0, 0.5], "observe a Progress")
    observation?.invalidate(); observation = nil
    progress.completedUnitCount = 10; try await Task.sleep(nanoseconds: 300_000_000)
    same(seen.all, [0, 0.5], "invalidated")
    let queue = OperationQueue(), counts = Seen(), gate = DispatchSemaphore(value: 0); queue.addOperation { gate.wait() }
    let all = queue.observe(\.operations, options: [.new]) { queue, _ in counts.add(Double(queue.operationCount)) }
    try await Task.sleep(nanoseconds: 200_000_000); gate.signal(); try await Task.sleep(nanoseconds: 300_000_000); same(counts.all, [0], "observe a queue's operations"); all.invalidate()
    let settings = URLSessionConfiguration.default; settings.waitsForConnectivity = true; same(settings.waitsForConnectivity, false, "waitsForConnectivity can be set")
    final class Four { var a = 1, b = 2 }; same(class_getInstanceSize(Four.self), 32, "size of an instance")
    let key: NSError.UserInfoKey = NSLocalizedDescriptionKey as NSString; same(NSError(domain: "a", code: 1, userInfo: [key as String: "x"]).localizedDescription, "x", "UserInfoKey")
    // A small server that sends its answer in two halves
    let server = try Slow(); let (bytes, response) = try await URLSession.shared.bytes(for: URLRequest(url: URL(string: "http://127.0.0.1:\(server.port)/")!))
    same((response as? HTTPURLResponse)?.statusCode, 200, "headers first"); same(server.sentAll, false, "before the end")
    var lines: [String] = []; for try await line in bytes.lines { lines.append(line); if lines.count == 1 { same(server.sentAll, false, "first line before the end"); server.finish() } }
    same(lines, ["one", "två", "three"], "lines")
    do { _ = try await URLSession.shared.bytes(from: URL(string: "http://127.0.0.1:1/")!); check(false, "no server") } catch { check(error is URLError, "no server: \(error)") }
    // Nothing that was cut off can go on. iOS says "unsupported URL" when it gets data that it can't use.
    do { _ = try await URLSession.shared.download(resumeFrom: Data([1]), delegate: nil); check(false, "no data to resume from") } catch { check((error as? URLError)?.code == .unsupportedURL, "resumed download: \(error)") }
    let resumed: (any Error)? = await withCheckedContinuation { done in URLSession.shared.uploadTask(withResumeData: Data()) { done.resume(returning: $2) }.resume() }
    check((resumed as? URLError)?.code == .unsupportedURL, "resumed upload: \(String(describing: resumed))")
    let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString); try Data("a\r\nb\n\nc".utf8).write(to: file)
    var read: [String] = []; for try await line in file.lines { read.append(line) }; same(read, ["a", "b", "c"], "lines of a file")
    let defaults = UserDefaults(suiteName: "sim.changes")!, changes = Changes()
    let token = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: defaults, queue: nil) { _ in changes.count += 1 }
    func told(_ what: String, _ work: () -> Void) { let before = changes.count; work(); same(changes.count - before, 1, "defaults tell about \(what)") }
    told("text") { defaults.set("a", forKey: "k") }; told("the same text") { defaults.set("a", forKey: "k") }; told("a number") { defaults.set(1, forKey: "n") }; told("yes") { defaults.set(true, forKey: "b") }
    told("a link") { defaults.set(URL(string: "https://example.com"), forKey: "u") }; told("removing") { defaults.removeObject(forKey: "k") }; told("setting a domain") { defaults.setPersistentDomain(["x": 1, "y": 2], forName: "sim.changes") }; told("removing a domain") { defaults.removePersistentDomain(forName: "sim.changes") }
    check(defaults.object(forKey: "n") == nil && defaults.object(forKey: "k") == nil, "removed"); NotificationCenter.default.removeObserver(token)
    // Apps don't call synchronize(), so what they set has to reach the disk without it.
    let kept = UserDefaults(suiteName: "sim.kept")!, home = ProcessInfo.processInfo.environment["CFFIXED_USER_HOME"] ?? NSHomeDirectory()
    func onDisk() -> String { (FileManager.default.enumerator(atPath: home)?.compactMap { $0 as? String } ?? []).filter { $0.contains("sim.kept") }.compactMap { FileManager.default.contents(atPath: home + "/" + $0) }.map { String(decoding: $0, as: UTF8.self) }.joined() }
    kept.set("first-value", forKey: "k"); kept.set(2, forKey: "n"); for _ in 0..<40 where !onDisk().contains("first-value") { try await Task.sleep(nanoseconds: 50_000_000) }
    check(onDisk().contains("first-value"), "defaults are saved by themselves"); kept.set("second-value", forKey: "k"); _saveDefaults(); check(onDisk().contains("second-value") && !onDisk().contains("first-value"), "and at once before the end")
    let search = "CAFE", equal = ComparisonResult.orderedSame
    let finds = #Predicate<String> { $0.localizedStandardContains(search) }, equals = #Predicate<String> { $0.caseInsensitiveCompare(search) == equal }
    same(["Café au lait", "cafe", "tea"].map { (try? finds.evaluate($0)) ?? false }, [true, true, false], "text search in a predicate"); same(["Café", "cafe"].map { (try? equals.evaluate($0)) ?? false }, [false, true], "comparing in a predicate")
    let sizes: NSDictionary = ["a": CGFloat(3), "b": 4]
same(sizes["a"] as? NSNumber, 3, "CGFloat to NSNumber"); same(sizes["b"] as? CGFloat, 4, "NSNumber to CGFloat"); same(sizes["b"] as? Int, 4, "still an Int")
let linked = AttributedString("né😀 see https://x.y ok"), place = NSRange(location: 9, length: 11), part = Range(place, in: linked)
same(part.map { String(linked[$0].characters) }, "https://x.y", "a range of an attributed string"); same(part.map { NSRange($0, in: linked) }, place, "and back"); check(Range(NSRange(location: 90, length: 1), in: linked) == nil, "outside it")
let session = URLSessionConfiguration.default; session.multipathServiceType = .handover; session.tlsMinimumSupportedProtocolVersion = .TLSv13
same(session.multipathServiceType, .handover, "several paths"); same((session.copy() as! URLSessionConfiguration).tlsMinimumSupportedProtocolVersion, .TLSv13, "copied too"); same(URLSessionConfiguration.default.tlsMinimumSupportedProtocolVersion, .TLSv12, "the usual one")
let later = URLSession(configuration: .background(withIdentifier: "x")); let slowly = try Slow(); let asked = later.dataTask(with: URL(string: "http://127.0.0.1:\(slowly.port)/")!); asked.resume(); let waiting = await later.allTasks
same(waiting, [asked], "the tasks of a session"); later.invalidateAndCancel()  // the server doesn't answer at the same moment, which can end the app in Linux's Foundation
same(URL(filePath: "/tmp/x")!.path, "/tmp/x", "a path that System reads")
#if !SIM_OBJC_RUNTIME
check(try URL(fileURLWithPath: "/tmp").resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]).volumeAvailableCapacityForImportantUsage ?? 0 > 0, "free space")
#endif
final class Tally: @unchecked Sendable { var count = 0, spin = OS_SPINLOCK_INIT, spun = 0 }
let tally = Tally(); DispatchQueue.concurrentPerform(iterations: 8) { _ in for _ in 0..<2000 { objc_sync_enter(tally); objc_sync_enter(tally); tally.count += 1; objc_sync_exit(tally); objc_sync_exit(tally); OSSpinLockLock(&tally.spin); tally.spun += 1; OSSpinLockUnlock(&tally.spin) } }
same(HTTPURLResponse().statusCode, 200, "an empty answer"); check(URLResponse().mimeType == nil, "an empty response"); same(tally.count, 16000, "synchronized"); same(tally.spun, 16000, "spinning"); same(objc_sync_exit(tally), -1, "not held")
#if SIM_OBJC_RUNTIME // Apple's rules: only properties that Objective-C knows, and an exception for others
@objcMembers final class Named: NSObject { let title = "T" }
#else
final class Named: NSObject { let title = "T" }; check(Named().value(forKey: "nothing") == nil, "no such name")
#endif
same(Named().value(forKey: "title") as? String, "T", "by name")
    // NSData to Data: as a whole, and nobody keeps it
    do {
      let bytes = (0..<3_000_000).map { UInt8(truncatingIfNeeded: $0) }, big = NSData(bytes: bytes, length: bytes.count), start = Date(), whole = [big as Data, Data(referencing: big), (big as Any) as? Data ?? Data()], took = Date().timeIntervalSince(start)
      check(whole.allSatisfy { $0 == Data(bytes) }, "the same bytes"); check(took < 0.1, "in one go: \(took)")
      same((NSData() as Data).count, 0, "nothing"); same((NSMutableData(length: 5)! as NSData as Data).count, 5, "mutable")
      func use() -> () -> Bool { let d = NSMutableData(length: 9)!; _ = d as Data; _ = Data(referencing: d); weak let seen = d; return { seen == nil } }
      let gone = autoreleasepool { use() }; check(gone(), "let go of")
    }
    var anchor = AttributedString("a link"); anchor.link = URL(string: "https://example.com")
    same(try AttributedString(markdown: "*a*", including: \.foundation), try AttributedString(markdown: "*a*"), "Markdown with a scope")
    let empty = NSMutableAttributedString()
    empty.append(NSAttributedString(string: "a"))
    same([empty.length, NSAttributedString().length], [1, 0], "attributed strings start empty")
    let objc = NSAttributedString(anchor)
    check(objc.string == "a link" && AttributedString(objc).runs.first?.link == anchor.link, "attributed strings both ways, without UIKit")
    let exception = NSException(name: .rangeException, reason: "too far", userInfo: ["at": 3])
    check(exception.name.rawValue == "NSRangeException" && exception.description == "too far" && exception.userInfo?["at"] as? Int == 3, "exceptions")
    check(CGRectGetMaxX(CGRectMake(1, 2, 3, 4)) == 4, "geometry functions")
    let listFile = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).plist"); defer { try? FileManager.default.removeItem(at: listFile) }
    try! NSDictionary(dictionary: ["a": 1, "l": ["x"]]).write(to: listFile)
    let list = try! NSMutableDictionary(contentsOf: listFile, error: ()); list["b"] = "c"; try! list.write(to: listFile)
    check((try? NSDictionary(contentsOf: listFile, error: ()))?.count == 3 && (try? NSDictionary(contentsOf: listFile.appendingPathExtension("no"), error: ())) == nil, "property lists in files")
    check(NSString.classForCoder() == NSString.self, "the class that a coder saves")
    let record = NetService.data(fromTXTRecord: ["path": Data("/a=b".utf8), "v": Data("1".utf8)])
    check(record.first == 9 && NetService.dictionary(fromTXTRecord: record) == ["path": Data("/a=b".utf8), "v": Data("1".utf8)], "text record of a service")
    let watcher = ServiceWatcher(), service = NetService(domain: "local.", type: "_a._tcp.", name: "a", port: 80), browser = NetServiceBrowser()
    service.delegate = watcher; browser.delegate = watcher
    service.publish(); browser.searchForServices(ofType: "_a._tcp.", inDomain: ""); browser.stop()
    waitAMoment()
    check(watcher.log == ["published", "searching", "stopped"], "services are announced within the app")
// Measurement.FormatStyle. The units per region are ICU's.
let english = Locale(identifier: "en_US"), german = Locale(identifier: "de_DE"), warm = Measurement(value: 20, unit: UnitTemperature.celsius)
same(warm.formatted(.measurement(width: .abbreviated).locale(english)), "68°F", "degrees in the US"); same(warm.formatted(.measurement(width: .wide).locale(german)), "20 Grad Celsius", "in words"); same(warm.formatted(.measurement(width: .abbreviated, usage: .asProvided).locale(english)), "20°C", "as it is"); same(warm.formatted(.measurement(width: .abbreviated, usage: .weather, hidesScaleName: true).locale(english)), "68°", "no scale")
same(Measurement(value: 1500, unit: UnitLength.meters).formatted(.measurement(width: .abbreviated, usage: .road).locale(english)), "0.93 mi", "a road"); same(Measurement(value: 1.5, unit: UnitLength.kilometers).formatted(.measurement(width: .wide, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(2))).locale(german)), "1,50 Kilometer", "own digits")
// Names in the order that people expect. With letters outside ASCII it needs the library of build-foundation.sh.
same(["b10", "b2", "a"].sorted(using: String.StandardComparator.localizedStandard), ["a", "b2", "b10"], "numbers by value")
struct Bird { var name: String }
same([Bird(name: "é"), Bird(name: "f"), Bird(name: "e")].sorted(using: SortDescriptor(\Bird.name, comparator: .localizedStandard, order: .reverse)).count, 3, "accents don't stop the app")
    let byName = [NSSortDescriptor(key: "n", ascending: false)]
    same((NSSet(array: [["n": 1], ["n": 3], ["n": 2]] as [NSDictionary]).sortedArray(using: byName) as? [NSDictionary])?.compactMap { $0["n"] as? Int }, [3, 2, 1], "a set sorted by name"); same((NSArray(array: [["n": 1], ["n": 3]] as [NSDictionary]).sortedArray(using: byName).first as? NSDictionary)?["n"] as? Int, 3, "an array sorted by name")

    // Bookmarks: found where they were, and after they were renamed
    let shelf = FileManager.default.temporaryDirectory.appendingPathComponent("bookmarks-\(UUID().uuidString)"); try FileManager.default.createDirectory(at: shelf, withIntermediateDirectories: true)
    let book = shelf.appendingPathComponent("a.txt"), renamed = shelf.appendingPathComponent("b.txt"); try Data("x".utf8).write(to: book); let mark = try book.bookmarkData(options: .minimalBookmark)
    var moved = true; check(try URL(resolvingBookmarkData: mark, options: .withoutUI, relativeTo: nil, bookmarkDataIsStale: &moved).lastPathComponent == "a.txt" && !moved, "bookmark")
    try FileManager.default.moveItem(at: book, to: renamed); check(try URL(resolvingBookmarkData: mark, bookmarkDataIsStale: &moved).lastPathComponent == "b.txt" && moved, "bookmark of a renamed file")
    try FileManager.default.removeItem(at: shelf); check((try? URL(resolvingBookmarkData: mark, bookmarkDataIsStale: &moved)) == nil, "bookmark of nothing")
do {
  var opposite = CharacterSet.alphanumerics.inverted; opposite.remove("_"); opposite.insert(charactersIn: "xy")
  check(opposite.contains("x") && opposite.contains("#") && !opposite.contains("_") && !opposite.contains("a"), "the opposite of a built-in set can be changed")
  check(!CharacterSet.alphanumerics.inverted.contains("x"), "and the built-in one stays as it was")
  same(try URL("https://a.b/c", strategy: .url).path, "/c", "an address by strategy"); check((try? URL("/only/a/path", strategy: .url)) == nil, "an address without a host")
  same(try URL("http://q.r", strategy: .url.port(.defaultValue(80))).port, 80, "a part with a value for when it is missing")
  let file = FileManager.default.temporaryDirectory.appendingPathComponent("named-\(UUID().uuidString)"); try Data("x".utf8).write(to: file)
  same(NSURL.resourceValues(forKeys: [.nameKey], fromBookmarkData: try file.bookmarkData())?[.nameKey] as? String, file.lastPathComponent, "a bookmark's name"); try FileManager.default.removeItem(at: file)
}
do {
  var text = try AttributedString(markdown: "Read **this** [page](https://a.b/c)"); let data = try JSONEncoder().encode(text)
  same(try JSONDecoder().decode(AttributedString.self, from: data), text, "a text with attributes comes back")
  text = AttributedString("plain"); same(String(decoding: try JSONEncoder().encode([text]), as: UTF8.self), "[\"plain\"]", "a plain text is a string")
  let table = #"{"runs":["a",1,"b",0],"attributeTable":[{},{"NSLanguage":"de"}]}"#
  text = try JSONDecoder().decode(AttributedString.self, from: Data(table.utf8)); check(String(text.characters) == "ab" && text.runs.first?.languageIdentifier == "de", "attributes in a table")
}
let reader = NumberFormatter(); reader.numberStyle = .decimal; reader.locale = Locale(identifier: "en_US")
for (text, value, length) in [("1,234.5", 1234.5, 7), ("12abc", 12, 2), ("1.2.3", 1.2, 3)] {
  var object: AnyObject?, range = NSRange(location: 0, length: text.utf16.count)
  check((try? reader.getObjectValue(&object, for: text, range: &range)) != nil && (object as? NSNumber)?.doubleValue == value && range.length == length, "a number is read from \(text)")
}
var nothing: AnyObject?, whole = NSRange(location: 0, length: 3)
check((try? reader.getObjectValue(&nothing, for: "abc", range: &whole)) == nil, "no number in a word")
let early = NSDate(timeIntervalSince1970: 0), old: NSDate = early.addingTimeInterval(60), either = early.addingTimeInterval(60)
check(old.timeIntervalSince1970 == 60 && type(of: either) == Date.self, "a later date of the old kind")
same(Notification.Name.NSCalendarDayChanged.rawValue, "NSCalendarDayChangedNotification", "one name for the next day")
do { var room = [UInt8](repeating: 1, count: 4); room.withUnsafeMutableBytes { let start: UnsafeMutableRawPointer? = $0.baseAddress; memset(start, 7, 3) }; same(room, [7, 7, 7, 1], "memset with an optional pointer") }
finish("FoundationAdditions")
  }
}

final class Seen: @unchecked Sendable {
  private let lock = NSLock()
  private var values: [Double] = []
  func add(_ value: Double) { lock.withLock { values.append(value) } }
  var all: [Double] { lock.withLock { values } }
}

final class Slow: @unchecked Sendable {
  let port: UInt16
  private let gate = DispatchSemaphore(value: 0), lock = NSLock()
  private var done = false
  var sentAll: Bool { lock.withLock { done } }
  func finish() { lock.withLock { done = true }; gate.signal() }
  init() throws {
    let listener = socket(AF_INET, Int32(SOCK_STREAM.rawValue), 0)
    var address = sockaddr_in(); address.sin_family = sa_family_t(AF_INET); address.sin_addr.s_addr = inet_addr("127.0.0.1")
    var size = socklen_t(MemoryLayout<sockaddr_in>.size)
    withUnsafeMutablePointer(to: &address) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { _ = bind(listener, $0, size); _ = listen(listener, 1); _ = getsockname(listener, $0, &size) } }
    port = UInt16(bigEndian: address.sin_port)
    Thread.detachNewThread { [gate] in
      let client = accept(listener, nil, nil); var request = [UInt8](repeating: 0, count: 4096); _ = read(client, &request, 4096)
      func say(_ text: String) { let bytes = Array(text.utf8); _ = send(client, bytes, bytes.count, Int32(MSG_NOSIGNAL)) }  // the other side may be gone
      say("HTTP/1.1 200 OK\r\nConnection: close\r\n\r\none\ntv"); gate.wait(); say("å\nthree"); close(client); close(listener)
    }
  }
}

private final class AnswersItself: _SubBundle, @unchecked Sendable { override func localizedString(forKey key: String, value: String?, table tableName: String?) -> String { "own " + super.localizedString(forKey: key, value: value, table: tableName) } }
private final class Changes: @unchecked Sendable { var count = 0 }
private final class ServiceWatcher: NSObject, NetServiceDelegate, NetServiceBrowserDelegate, @unchecked Sendable {
  var log: [String] = []
  func netServiceDidPublish(_ sender: NetService) { log.append("published") }
  func netService(_ sender: NetService, didNotPublish errorDict: [String: NSNumber]) { log.append("not published") }
  func netServiceBrowserWillSearch(_ browser: NetServiceBrowser) { log.append("searching") }
  func netServiceBrowserDidStopSearch(_ browser: NetServiceBrowser) { log.append("stopped") }
}
private func waitAMoment() { RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1)) }

private actor QueueStore {
  private let queue = DispatchSerialQueue(label: "store", qos: .utility)
  nonisolated var unownedExecutor: UnownedSerialExecutor { queue.asUnownedSerialExecutor() }
  private(set) var count = 0
  func add() { dispatchPrecondition(condition: .onQueue(queue)); count += 1 }
  nonisolated func countOnQueue() -> Int { queue.sync { assumeIsolated { $0.count } } }
}
