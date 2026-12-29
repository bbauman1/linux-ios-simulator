// Prints what Apple's Foundation gives for many formatter and undo cases, as JSON. Reads nothing, writes only to stdout.
// Run on a Mac: swift foundation-probe.swift > foundation-probe.json
import Foundation

var out: [String: [String: String]] = [:]
func put(_ group: String, _ name: String, _ value: Any?) { out[group, default: [:]][name] = value.map { "\($0)" } ?? "<nil>" }
let locales = ["en_US", "de_DE", "fr_FR", "ja_JP", "ar_EG"]

// DateComponentsFormatter
let styles: [(String, DateComponentsFormatter.UnitsStyle)] = [("positional", .positional), ("abbreviated", .abbreviated), ("short", .short), ("full", .full), ("spellOut", .spellOut), ("brief", .brief)]
let units: [(String, NSCalendar.Unit?)] = [("default", nil), ("ms", [.minute, .second]), ("hms", [.hour, .minute, .second]), ("hm", [.hour, .minute]), ("dhms", [.day, .hour, .minute, .second]), ("ywd", [.year, .weekOfMonth, .day]), ("yMd", [.year, .month, .day])]
let zero: [(String, DateComponentsFormatter.ZeroFormattingBehavior)] = [("default", .default), ("dropLeading", .dropLeading), ("dropMiddle", .dropMiddle), ("dropTrailing", .dropTrailing), ("dropAll", .dropAll), ("pad", .pad), ("none", [])]
func calendar(_ locale: String) -> Calendar { var c = Calendar(identifier: .gregorian); c.locale = Locale(identifier: locale); c.timeZone = TimeZone(identifier: "UTC")!; return c }
for (s, style) in styles { for (u, unit) in units {
  if s == "positional" && ["ywd", "yMd"].contains(u) { continue }  // Apple raises an exception: "Specifying positional units with gaps is ambiguous"
  for (z, behavior) in zero { for seconds in [0.0, 5, 65, 600, 3600, 3605, 7384, 90061, 950400, 40000000] {
  let f = DateComponentsFormatter(); f.calendar = calendar("en_US"); f.unitsStyle = style; if let unit { f.allowedUnits = unit }; f.zeroFormattingBehavior = behavior
  put("components", "\(s)|\(u)|\(z)|\(Int(seconds))", f.string(from: seconds))
} } } }
for (s, style) in styles { for locale in locales { for seconds in [0.0, 65, 7384, 90061] {
  let f = DateComponentsFormatter(); f.calendar = calendar(locale); f.unitsStyle = style; f.allowedUnits = [.day, .hour, .minute, .second]
  put("componentsLocale", "\(s)|\(locale)|\(Int(seconds))", f.string(from: seconds))
} } }
for (s, style) in styles { for count in [1, 2] { for seconds in [59.0, 89, 91, 3599, 5400, 7384, 90061, 129600, -65, 65.7] {
  let f = DateComponentsFormatter(); f.calendar = calendar("en_US"); f.unitsStyle = style; f.allowedUnits = [.day, .hour, .minute, .second]; f.maximumUnitCount = count
  put("componentsCount", "\(s)|\(count)|\(seconds)", f.string(from: seconds))
  f.includesApproximationPhrase = true; put("componentsCount", "\(s)|\(count)|\(seconds)|about", f.string(from: seconds))
  f.includesTimeRemainingPhrase = true; put("componentsCount", "\(s)|\(count)|\(seconds)|about+remaining", f.string(from: seconds))
  f.includesApproximationPhrase = false; put("componentsCount", "\(s)|\(count)|\(seconds)|remaining", f.string(from: seconds))
  f.includesTimeRemainingPhrase = false; f.allowsFractionalUnits = true; f.allowedUnits = [.hour]; put("componentsCount", "\(s)|\(count)|\(seconds)|fractional", f.string(from: seconds))
  f.allowsFractionalUnits = false; f.collapsesLargestUnit = true; f.allowedUnits = [.hour, .minute]; put("componentsCount", "\(s)|\(count)|\(seconds)|collapse", f.string(from: seconds))
} } }
for (s, style) in styles { let f = DateComponentsFormatter(); f.calendar = calendar("en_US"); f.unitsStyle = style; if s == "positional" { continue }; put("componentsFromComponents", s, f.string(from: DateComponents(year: 1, month: 2, day: 3, hour: 4, minute: 5, second: 6))) }

// RelativeDateTimeFormatter
let relative: [(String, RelativeDateTimeFormatter.UnitsStyle)] = [("full", .full), ("spellOut", .spellOut), ("short", .short), ("abbreviated", .abbreviated)]
for (s, style) in relative { for named in [false, true] { for locale in locales { for seconds in [0.0, 1, -1, 30, -59, -60, -90, -3599, 3600, -5400, -86399, 86400, -86400, -172800, 604800, -604800, -1209600, -2592000, -31536000, 63072000] {
  let f = RelativeDateTimeFormatter(); f.locale = Locale(identifier: locale); f.calendar = calendar(locale); f.unitsStyle = style; f.dateTimeStyle = named ? .named : .numeric
  put("relative", "\(s)|\(named ? "named" : "numeric")|\(locale)|\(Int(seconds))", f.localizedString(fromTimeInterval: seconds))
} } } }
let base = Date(timeIntervalSince1970: 1_700_000_000), rf = RelativeDateTimeFormatter(); rf.locale = Locale(identifier: "en_US"); rf.calendar = calendar("en_US")
for (n, c) in [("d-1", DateComponents(day: -1)), ("d-1h-2", DateComponents(day: -1, hour: -2)), ("h0", DateComponents(hour: 0)), ("m3", DateComponents(month: 3)), ("y-1m6", DateComponents(year: -1, month: 6)), ("w2", DateComponents(weekOfMonth: 2)), ("q", DateComponents(quarter: 1))] { put("relativeComponents", n, rf.localizedString(from: c)) }
for hours in [-1, -13, -23, -25, -47, -49, -200, -800, -9000] { put("relativeDates", "\(hours)", rf.localizedString(for: base.addingTimeInterval(Double(hours) * 3600), relativeTo: base)) }

// ListFormatter, MeasurementFormatter, PersonNameComponentsFormatter
for locale in locales { for n in 0...4 { let f = ListFormatter(); f.locale = Locale(identifier: locale); put("list", "\(locale)|\(n)", f.string(from: Array(["a", "b", "c", "d"].prefix(n)))) } }
let amounts: [(String, Measurement<Unit>)] = [("80m", Measurement(value: 80, unit: UnitLength.meters)), ("1500m", Measurement(value: 1500, unit: UnitLength.meters)), ("2.345km", Measurement(value: 2.345, unit: UnitLength.kilometers)), ("1mi", Measurement(value: 1, unit: UnitLength.miles)), ("20C", Measurement(value: 20, unit: UnitTemperature.celsius)), ("3kg", Measurement(value: 3, unit: UnitMass.kilograms)), ("90s", Measurement(value: 90, unit: UnitDuration.seconds)), ("2h", Measurement(value: 2, unit: UnitDuration.hours)), ("100kph", Measurement(value: 100, unit: UnitSpeed.kilometersPerHour)), ("1.5L", Measurement(value: 1.5, unit: UnitVolume.liters)), ("5MB", Measurement(value: 5, unit: UnitInformationStorage.megabytes)), ("90deg", Measurement(value: 90, unit: UnitAngle.degrees)), ("200kcal", Measurement(value: 200, unit: UnitEnergy.kilocalories)), ("8.8mps", Measurement(value: 8.8, unit: UnitSpeed.metersPerSecond))]
for (n, m) in amounts { for locale in locales { for (s, style) in [("short", Formatter.UnitStyle.short), ("medium", .medium), ("long", .long)] { for (o, options) in [("none", MeasurementFormatter.UnitOptions()), ("provided", .providedUnit), ("natural", .naturalScale), ("noTemp", .temperatureWithoutUnit)] {
  let f = MeasurementFormatter(); f.locale = Locale(identifier: locale); f.unitStyle = style; f.unitOptions = options; put("measurement", "\(n)|\(locale)|\(s)|\(o)", f.string(from: m))
} } } }
for locale in ["en_US", "ja_JP", "hu_HU"] { for (s, style) in [("default", PersonNameComponentsFormatter.Style.default), ("short", .short), ("medium", .medium), ("long", .long), ("abbreviated", .abbreviated)] {
  let f = PersonNameComponentsFormatter(); f.locale = Locale(identifier: locale); f.style = style
  func name(_ g: String?, _ m: String?, _ fa: String?, _ p: String?, _ su: String?, _ ni: String?) -> PersonNameComponents { var c = PersonNameComponents(); c.givenName = g; c.middleName = m; c.familyName = fa; c.namePrefix = p; c.nameSuffix = su; c.nickname = ni; return c }
  put("name", "\(locale)|\(s)|full", f.string(from: name("Anna", "Maria", "Smith", "Dr.", "Jr.", "Annie"))); put("name", "\(locale)|\(s)|two", f.string(from: name("Anna", nil, "Smith", nil, nil, nil)))
  put("name", "\(locale)|\(s)|given", f.string(from: name("Anna", nil, nil, nil, nil, nil))); put("name", "\(locale)|\(s)|cjk", f.string(from: name("太郎", nil, "山田", nil, nil, nil)))
} }

// NSDataDetector
let detector = try! NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue | NSTextCheckingResult.CheckingType.phoneNumber.rawValue)
for text in ["see https://example.com/a?b=c.", "www.example.com, ok", "example.com", "foo.bar", "mail bob@example.com now", "(http://a.co/x_(y))", "call 555-123-4567 or (555) 123-4567", "+1 555 123 4567", "+49 30 1234567", "1.2.3.4", "http://localhost:80/", "ftp://a.example/", "HTTP://EXAMPLE.COM", "“https://example.com/ü”", "a.b.co.uk/path#x!", "file.txt", "myapp://open", "https://例え.jp", "tel:123", "mailto:a@b.co", "12345", "1234567890", "example.com:8080/x", "http://a.com/a,b;c", "x@y", "2024-01-02", "hello.world.photography", "https://"] {
  let found = detector.matches(in: text, range: NSRange(text.startIndex..., in: text)).map { "\($0.range.location),\($0.range.length) \($0.url?.absoluteString ?? $0.phoneNumber ?? "?")" }
  put("detector", text, found.joined(separator: " ; "))
}

// UndoManager
final class Box: NSObject { var v = 0; let u: UndoManager; init(_ u: UndoManager) { self.u = u }; func set(_ n: Int) { let old = v; u.registerUndo(withTarget: self) { $0.set(old) }; v = n } }
func undoState(_ name: String, _ steps: (UndoManager, Box) -> Void) { let u = UndoManager(); u.groupsByEvent = false; let b = Box(u); steps(u, b); put("undo", name, "v=\(b.v) canUndo=\(u.canUndo) canRedo=\(u.canRedo) level=\(u.groupingLevel) title=\(u.undoMenuItemTitle) redo=\(u.redoMenuItemTitle) name=[\(u.undoActionName)] redoName=[\(u.redoActionName)]") }
undoState("fresh") { _, _ in }
undoState("set") { u, b in u.beginUndoGrouping(); b.set(1); u.setActionName("Edit"); u.endUndoGrouping() }
undoState("undo") { u, b in u.beginUndoGrouping(); b.set(1); u.setActionName("Edit"); u.endUndoGrouping(); u.undo() }
undoState("redo") { u, b in u.beginUndoGrouping(); b.set(1); u.setActionName("Edit"); u.endUndoGrouping(); u.undo(); u.redo() }
undoState("nested") { u, b in u.beginUndoGrouping(); b.set(1); u.beginUndoGrouping(); b.set(2); u.endUndoGrouping(); u.endUndoGrouping(); u.undo() }
undoState("undoNested") { u, b in u.beginUndoGrouping(); b.set(1); u.beginUndoGrouping(); b.set(2); u.endUndoGrouping(); u.undoNestedGroup(); u.endUndoGrouping() }
undoState("emptyGroup") { u, _ in u.beginUndoGrouping(); u.endUndoGrouping() }
undoState("newClearsRedo") { u, b in u.beginUndoGrouping(); b.set(1); u.endUndoGrouping(); u.undo(); u.beginUndoGrouping(); b.set(5); u.endUndoGrouping() }
undoState("disabled") { u, b in u.disableUndoRegistration(); b.set(1); u.enableUndoRegistration() }
undoState("levels") { u, b in u.levelsOfUndo = 2; for i in 1...4 { u.beginUndoGrouping(); b.set(i); u.endUndoGrouping() }; u.undo(); u.undo() }
undoState("removeTarget") { u, b in u.beginUndoGrouping(); b.set(1); u.endUndoGrouping(); u.removeAllActions(withTarget: b) }

// Localized strings and Markdown
let table = Bundle(for: Box.self)
let who = "Ann", n = 3, d = 1.5
put("localized", "string", String(localized: "Hi \(who)", bundle: table)); put("localized", "int", String(localized: "\(n) items", bundle: table)); put("localized", "double", String(localized: "\(d) km", bundle: table))
put("localized", "percent", String(localized: "100% of \(n)", bundle: table)); put("localized", "big", String(localized: "\(1234567) items", bundle: table, locale: Locale(identifier: "de_DE"))); put("localized", "bigDouble", String(localized: "\(1234567.891)", bundle: table, locale: Locale(identifier: "de_DE")))
put("localized", "key", LocalizedStringResource("Hi \(who), \(n) of \(d) \(Int32(4)) \(UInt(5)) \(Float(1))").key); put("localized", "keyPercent", LocalizedStringResource("100% \(n)").key); put("localized", "keyPercentPlain", LocalizedStringResource("100%").key)
for text in ["**bold** and *it* `code` [link](https://a.co)", "a\n\nb", "# head\ntext", "- one\n- two", "~~gone~~ a_b_c __strong__", "1 \\* 2", "a  \nb", "<b>x</b>", "***both***", "https://a.co", "line\nbreak", "**open"] { for (o, syntax) in [("inlineWS", AttributedString.MarkdownParsingOptions.InterpretedSyntax.inlineOnlyPreservingWhitespace), ("inline", .inlineOnly), ("full", .full)] {
  let r = try? AttributedString(markdown: text, options: .init(interpretedSyntax: syntax))
  put("markdown", "\(o)|\(text)", r.map { r in r.runs.map { run in "[\(String(r[run.range].characters))|\(run.inlinePresentationIntent?.rawValue ?? 0)|\(run.link?.absoluteString ?? "")|\(run.presentationIntent.map { "\($0)" } ?? "")]" }.joined() })
} }
let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes]
print(String(decoding: try! encoder.encode(out), as: UTF8.self))
