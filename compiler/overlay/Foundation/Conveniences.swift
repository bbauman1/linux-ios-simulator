// Functions and methods that Apple's Foundation adds for Swift.

public func NSLocalizedString(_ key: String, tableName: String? = nil, bundle: Bundle = .main, value: String = "", comment: String) -> String {
  Translations.plain(key, tableName, bundle, value)
}
extension NSLocking {
  public func withLock<R>(_ body: () throws -> R) rethrows -> R {
    lock()
    defer { unlock() }
    return try body()
  }
}
extension NSPredicate {
  public convenience init(format: String, _ arguments: any CVarArg...) { self.init(format: format, argumentArray: arguments.map { $0 as Any }) }
}

extension ProcessInfo {
  /// Seconds since the machine started.
  public var systemUptime: TimeInterval {
    var t = timespec()
    clock_gettime(CLOCK_MONOTONIC, &t)
    return TimeInterval(t.tv_sec) + TimeInterval(t.tv_nsec) / 1e9
  }
}

extension RunLoop {
  /// Runs a block on the loop's next pass.
  public func perform(_ block: @escaping @Sendable () -> Void) { perform(inModes: [.common], block: block) }
  public func perform(inModes modes: [RunLoop.Mode], block: @escaping @Sendable () -> Void) {
    // Handing it to the main thread wakes that thread up, which adding a timer doesn't.
    if self === RunLoop.main { return _perform(on: .main, inModes: modes, block) }
    // One timer in several modes still fires once.
    let timer = Timer(timeInterval: 0, repeats: false) { _ in block() }
    for mode in modes { add(timer, forMode: mode) }
  }
}
extension NSObject {
  public func perform(_ selector: Selector, with argument: Any?, afterDelay delay: TimeInterval, inModes modes: [RunLoop.Mode]) {
    perform(selector, with: argument, afterDelay: delay, inModes: modes.map(\.rawValue) as [Any])
  }
}
private final class BlockCall: NSObject {
  let block: () -> Void
  init(_ block: @escaping () -> Void) { self.block = block }
  @objc func run() { block() }
}
/// Runs a block on the next pass of another thread's run loop, and wakes it.
func _perform(on thread: Thread, inModes modes: [RunLoop.Mode], _ block: @escaping () -> Void) {
  let names = modes.flatMap { $0 == .common ? [RunLoop.Mode.default.rawValue, RunLoop.Mode.common.rawValue, "UITrackingRunLoopMode"] : [$0.rawValue] }
  BlockCall(block).perform(#selector(BlockCall.run), on: thread, with: nil, waitUntilDone: false, modes: names)
}
extension Timer {
  private static let toleranceKey = UnsafeRawPointer(UnsafeMutableRawPointer.allocate(byteCount: 1, alignment: 1))
  /// How late the timer may fire. GNUstep's timers always aim for the exact time, which is allowed, so this only remembers the value.
  public var tolerance: TimeInterval {
    get { (objc_getAssociatedObject(self, Self.toleranceKey) as? NSNumber)?.doubleValue ?? 0 }
    set { objc_setAssociatedObject(self, Self.toleranceKey, NSNumber(value: newValue), .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
  }
}

extension NumberFormatter.Behavior { public static var `default`: Self { Self(rawValue: 0)! } }
extension DateFormatter {
  @objc(setLocalizedDateFormatFromTemplate:) public func setLocalizedDateFormatFromTemplate(_ template: String) {
    dateFormat = DateFormatter.dateFormat(fromTemplate: template, options: 0, locale: locale) ?? template
  }
}

extension FileWrapper {
  public func write(to url: URL, options: WritingOptions = []) throws { try write(to: url, options: options, originalContentsURL: nil) }
}

private nonisolated(unsafe) let sortKeyPath = malloc(1)!
extension NSSortDescriptor {
  /// Only properties that Objective-C sees have the name that sorting needs.
  public convenience init<Root, Value>(keyPath: KeyPath<Root, Value>, ascending: Bool) {
    self.init(key: name(of: keyPath), ascending: ascending)
    objc_setAssociatedObject(self, sortKeyPath, keyPath, .OBJC_ASSOCIATION_RETAIN)
  }
  public convenience init<Root, Value>(keyPath: KeyPath<Root, Value>, ascending: Bool, comparator: @escaping (Any, Any) -> ComparisonResult) {
    self.init(key: name(of: keyPath), ascending: ascending, comparator: comparator)
    objc_setAssociatedObject(self, sortKeyPath, keyPath, .OBJC_ASSOCIATION_RETAIN)
  }
  /// The values are compared as the typed descriptor does, direction included.
  public convenience init<Compared>(_ sortDescriptor: SortDescriptor<Compared>) {
    self.init(key: "self", ascending: true) { a, b in
      guard let a = a as? Compared, let b = b as? Compared else { return .orderedSame }
      return sortDescriptor.compare(a, b)
    }
  }
  public var keyPath: AnyKeyPath? { objc_getAssociatedObject(self, sortKeyPath) as? AnyKeyPath }
}
extension NSExpression {
  public convenience init<Root, Value>(forKeyPath path: KeyPath<Root, Value>) { self.init(forKeyPath: name(of: path)) }
}
private func name(of path: AnyKeyPath) -> String {
  guard let name = path._kvcKeyPathString else { fatalError("\(path) has no name, because it goes through properties that aren't @objc") }
  return name
}

extension Process { // macOS only, and what tools for it use
  public var executableURL: URL? { get { launchPath.map { URL(fileURLWithPath: $0) } } set { launchPath = newValue?.path } }
  public func run() throws {
    guard let path = launchPath, FileManager.default.isExecutableFile(atPath: path) else { throw CocoaError(.fileNoSuchFile) }
    launch()
  }
}

extension OperationQueue { public class var defaultMaxConcurrentOperationCount: Int { -1 } }

extension NSURL {
  @nonobjc public func startAccessingSecurityScopedResource() -> Bool { true }
  @nonobjc public func stopAccessingSecurityScopedResource() {}
}

// These are in Apple's enums. FoundationEssentials has no DateFormatter, so it leaves them out.
extension JSONDecoder.DateDecodingStrategy {
  public static func formatted(_ formatter: DateFormatter) -> Self {
    nonisolated(unsafe) let formatter = formatter
    return .custom { decoder in
      let container = try decoder.singleValueContainer(), text = try container.decode(String.self)
      guard let date = formatter.date(from: text) else {
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Date string does not match format expected by formatter.")
      }
      return date
    }
  }
}
extension JSONEncoder.DateEncodingStrategy {
  public static func formatted(_ formatter: DateFormatter) -> Self {
    nonisolated(unsafe) let formatter = formatter
    return .custom { date, encoder in
      var container = encoder.singleValueContainer()
      try container.encode(formatter.string(from: date))
    }
  }
}

// Swift adds `error: ()` to these, because the old ones without an error have the same labels.
extension NSDictionary {
  public convenience init(contentsOf url: URL, error: ()) throws {
    guard let all = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [AnyHashable: Any] else { throw CocoaError(.propertyListReadCorrupt) }
    self.init(dictionary: all)
  }
}
extension NSArray {
  public convenience init(contentsOf url: URL, error: ()) throws {
    guard let all = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [Any] else { throw CocoaError(.propertyListReadCorrupt) }
    self.init(array: all)
  }
}
extension NSOrderedSet {
  public func sortedArray(using descriptors: [NSSortDescriptor]) -> [Any] { sortedArray(usingDescriptors: descriptors) }
}
extension NSURL {
  public var hasDirectoryPath: Bool { (self as URL).hasDirectoryPath }
  /// The pointer lives as long as an autoreleased object, as on iOS.
  public var fileSystemRepresentation: UnsafePointer<CChar> { ((path ?? "") as NSString).fileSystemRepresentation }
}

extension NSRegularExpression {
  /// A text that a template takes as it is: $1 and \ mean something there.
  public class func escapedTemplate(for string: String) -> String { string.replacing("\\", with: "\\\\").replacing("$", with: "\\$") }
}

/// Sets to add to, which Apple's Foundation makes with functions
extension NSMutableCharacterSet {
  private static func copy(_ set: CharacterSet) -> NSMutableCharacterSet { let made = NSMutableCharacterSet(); made.formUnion(with: set); return made }
  public class func control() -> NSMutableCharacterSet { copy(.controlCharacters) }
  public class func whitespace() -> NSMutableCharacterSet { copy(.whitespaces) }
  public class func whitespaceAndNewline() -> NSMutableCharacterSet { copy(.whitespacesAndNewlines) }
  public class func decimalDigit() -> NSMutableCharacterSet { copy(.decimalDigits) }
  public class func letter() -> NSMutableCharacterSet { copy(.letters) }
  public class func lowercaseLetter() -> NSMutableCharacterSet { copy(.lowercaseLetters) }
  public class func uppercaseLetter() -> NSMutableCharacterSet { copy(.uppercaseLetters) }
  public class func nonBase() -> NSMutableCharacterSet { copy(.nonBaseCharacters) }
  public class func alphanumeric() -> NSMutableCharacterSet { copy(.alphanumerics) }
  public class func decomposable() -> NSMutableCharacterSet { copy(.decomposables) }
  public class func illegal() -> NSMutableCharacterSet { copy(.illegalCharacters) }
  public class func punctuation() -> NSMutableCharacterSet { copy(.punctuationCharacters) }
  public class func capitalizedLetter() -> NSMutableCharacterSet { copy(.capitalizedLetters) }
  public class func symbol() -> NSMutableCharacterSet { copy(.symbols) }
  public class func newline() -> NSMutableCharacterSet { copy(.newlines) }
}
