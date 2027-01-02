import CoreFoundation
import Foundation

// MARK: Failures that a test expects

/// Failures that are known. They don't fail the test, and it is a failure when they stop happening.
public enum XCTExpectedFailure {
  open class Options: NSObject, @unchecked Sendable {
    open var issueMatcher: (XCTIssue) -> Bool = { _ in true }
    open var isEnabled = true, isStrict = true
    public override init() { super.init() }
    open class func nonStrict() -> Options { let options = Options(); options.isStrict = false; return options }
  }
}

public func XCTExpectFailure(_ reason: String? = nil, options: XCTExpectedFailure.Options = .init()) { ExpectedFailures.begin(reason, options) }
public func XCTExpectFailure<Result>(_ reason: String? = nil, options: XCTExpectedFailure.Options = .init(), failingBlock: () throws -> Result) rethrows -> Result {
  let this = ExpectedFailures.begin(reason, options)
  defer { ExpectedFailures.end(this) }
  return try failingBlock()
}
public func XCTExpectFailure(_ reason: String? = nil, enabled: Bool? = nil, strict: Bool? = nil, issueMatcher: ((XCTIssue) -> Bool)? = nil) {
  ExpectedFailures.begin(reason, ExpectedFailures.options(enabled, strict, issueMatcher))
}
public func XCTExpectFailure<Result>(_ reason: String? = nil, enabled: Bool? = nil, strict: Bool? = nil, failingBlock: () throws -> Result, issueMatcher: ((XCTIssue) -> Bool)? = nil) rethrows -> Result {
  try XCTExpectFailure(reason, options: ExpectedFailures.options(enabled, strict, issueMatcher), failingBlock: failingBlock)
}

enum ExpectedFailures {
  final class One { let reason: String?, options: XCTExpectedFailure.Options; var isMet = false; init(_ reason: String?, _ options: XCTExpectedFailure.Options) { (self.reason, self.options) = (reason, options) } }
  nonisolated(unsafe) private static var all: [One] = []

  static func options(_ enabled: Bool?, _ strict: Bool?, _ matcher: ((XCTIssue) -> Bool)?) -> XCTExpectedFailure.Options {
    let options = XCTExpectedFailure.Options()
    if let enabled { options.isEnabled = enabled }
    if let strict { options.isStrict = strict }
    if let matcher { options.issueMatcher = matcher }
    return options
  }
  @discardableResult static func begin(_ reason: String?, _ options: XCTExpectedFailure.Options) -> One { let one = One(reason, options); if options.isEnabled { all.append(one) }; return one }
  static func end(_ one: One) {
    guard let place = all.firstIndex(where: { $0 === one }) else { return }
    all.remove(at: place)
    complain(one)
  }
  /// At the end of a test, for the ones without a block.
  static func endAll() { let left = all; all = []; left.forEach(complain) }
  private static func complain(_ one: One) {
    guard one.options.isStrict, !one.isMet else { return }
    XCUITestCase.current?.recordFailure(withDescription: "Expected failure" + (one.reason.map { " '\($0)'" } ?? "") + " but none recorded", inFile: "<unknown>", atLine: 0, expected: true)
  }
  /// Whether a failure was expected.
  static func take(_ words: String, _ file: String, _ line: Int, _ isAssertion: Bool) -> Bool {
    let issue = XCTIssue(type: isAssertion ? .assertionFailure : .thrownError, compactDescription: words, sourceCodeContext: .init(location: .init(filePath: file, lineNumber: line)))
    guard let one = all.last(where: { $0.options.issueMatcher(issue) }) else { return false }
    one.isMet = true
    print("\(file):\(line): Expected failure\(one.reason.map { " (\($0))" } ?? ""): \(words)")
    return true
  }
}

// MARK: Expectations

/// Looks at something again and again, on the run loop of the thread that made it.
private final class Watch: @unchecked Sendable {
  private var timer: Timer?
  init(_ look: @escaping () -> Bool) {
    nonisolated(unsafe) let look = look
    let timer = Timer(fire: Date(timeIntervalSinceNow: 0.01), interval: 0.01, repeats: true) { if look() { $0.invalidate() } }
    RunLoop.current.add(timer, forMode: .default)
    self.timer = timer
  }
  deinit { timer?.invalidate() }
}

private struct Box<Content>: @unchecked Sendable { let content: Content; init(_ content: Content) { self.content = content } }

/// Waits for a property to get a value. There is no Objective-C observing here, so it looks at the property a hundred times a second.
open class XCTKeyPathExpectation<Root: AnyObject, Value>: XCTestExpectation, @unchecked Sendable {
  public typealias SynchronousFilter = (Root, NSKeyValueObservedChange<Value>) -> Bool
  public typealias AsynchronousFilter = @Sendable (Root, NSKeyValueObservedChange<Value>) async -> Bool
  public let keyPath: KeyPath<Root, Value>, observedObject: Root, options: NSKeyValueObservingOptions
  public private(set) var expectedValue: Value?
  private var watch: Watch?

  private init(_ keyPath: KeyPath<Root, Value>, _ object: Root, _ options: NSKeyValueObservingOptions, _ expected: Value?) {
    (self.keyPath, observedObject, self.options, expectedValue) = (keyPath, object, options, expected)
    super.init(description: "Expect value of \(keyPath) of \(object)" + (expected.map { " to be \($0)" } ?? " to change"))
    assertForOverFulfill = false
  }
  public convenience init(keyPath: KeyPath<Root, Value>, observedObject: Root, expectedValue: Value) where Value: Equatable {
    self.init(keyPath, observedObject, [.initial, .new], expectedValue)
    watch = Watch { [weak self] in
      guard let self else { return true }
      guard self.observedObject[keyPath: self.keyPath] == expectedValue else { return false }
      self.fulfill()
      return true
    }
  }
  public convenience init(keyPath: KeyPath<Root, Value>, observedObject: Root, options: NSKeyValueObservingOptions = [], filter: SynchronousFilter? = nil) {
    self.init(keyPath, observedObject, options, nil)
    follow { [weak self] change in
      guard let self, filter?(self.observedObject, change) ?? true else { return }
      self.fulfill()
    }
  }
  public convenience init(keyPath: KeyPath<Root, Value>, observedObject: Root, options: NSKeyValueObservingOptions = [], filter: @escaping AsynchronousFilter) {
    self.init(keyPath, observedObject, options, nil)
    follow { [weak self] in self?.ask(filter, $0) }
  }
  private func ask(_ filter: @escaping AsynchronousFilter, _ change: NSKeyValueObservedChange<Value>) {
    let all = Box((self, filter, change))
    Task { if await all.content.1(all.content.0.observedObject, all.content.2) { all.content.0.fulfill() } }
  }
  private func follow(_ tell: @escaping (NSKeyValueObservedChange<Value>) -> Void) {
    var last = observedObject[keyPath: keyPath], isFirst = options.contains(.initial)
    watch = Watch { [weak self] in
      guard let self else { return true }
      let now = self.observedObject[keyPath: self.keyPath]
      if isFirst || !Same.same(now, last) { tell(NSKeyValueObservedChange(_newValue: now, oldValue: isFirst ? nil : last)) }
      (last, isFirst) = (now, false)
      return false
    }
  }
}

/// The same for a property by name.
open class XCTKVOExpectation: XCTestExpectation, @unchecked Sendable {
  public typealias Handler = (Any, [AnyHashable: Any]) -> Bool
  public let keyPath: String, observedObject: Any, expectedValue: Any?, options: NSKeyValueObservingOptions
  open var handler: Handler?
  private var watch: Watch?

  public init(keyPath: String, object: Any, expectedValue: Any?, options: NSKeyValueObservingOptions) {
    (self.keyPath, observedObject, self.expectedValue, self.options) = (keyPath, object, expectedValue, options)
    super.init(description: "Expect value of '\(keyPath)' of \(object)" + (expectedValue.map { " to be \($0)" } ?? " to change"))
    assertForOverFulfill = false
    var last = now, isFirst = true
    watch = Watch { [weak self] in
      guard let self else { return true }
      let value = self.now, isNew = isFirst && self.options.contains(.initial) || !Same.same(value, last)
      defer { (last, isFirst) = (value, false) }
      if let expected = self.expectedValue {
        guard Same.same(value, expected) else { return false }
      } else {
        guard isNew else { return false }
        if let handler = self.handler, !handler(self.observedObject, ["new": value ?? NSNull(), "old": last ?? NSNull()]) { return false }
      }
      self.fulfill()
      return true
    }
  }
  public convenience init(keyPath: String, object: Any, expectedValue: Any?) { self.init(keyPath: keyPath, object: object, expectedValue: expectedValue, options: [.initial, .new]) }
  public convenience init(keyPath: String, object: Any) { self.init(keyPath: keyPath, object: object, expectedValue: nil, options: []) }
  private var now: Any? { (observedObject as? NSObject)?.value(forKeyPath: keyPath) }
}
private enum Same {
  static func same(_ a: Any?, _ b: Any?) -> Bool {
    guard let a, let b else { return a == nil && b == nil }
    if let a = a as? NSNumber, let b = b as? NSNumber { return a == b }
    if let a = a as? AnyHashable, let b = b as? AnyHashable { return a == b }
    return type(of: a) is AnyClass && type(of: b) is AnyClass && (a as AnyObject) === (b as AnyObject)
  }
}
extension XCTestCase {
  @discardableResult public func keyValueObservingExpectation(for object: Any, keyPath: String, expectedValue: Any?) -> XCTestExpectation { keep(XCTKVOExpectation(keyPath: keyPath, object: object, expectedValue: expectedValue)) }
  @discardableResult public func keyValueObservingExpectation(for object: Any, keyPath: String, handler: XCTKVOExpectation.Handler? = nil) -> XCTestExpectation {
    let one = XCTKVOExpectation(keyPath: keyPath, object: object)
    one.handler = handler
    return keep(one)
  }
  /// waitForExpectations waits only for the test's own expectations, so one of those stands for the other.
  private func keep(_ other: XCTestExpectation) -> XCTestExpectation {
    let own = expectation(description: other.expectationDescription)
    own.assertForOverFulfill = false
    Task { @MainActor in if await XCTWaiter().fulfillment(of: [other], timeout: 3600) == .completed { own.fulfill() } }
    return own
  }

  public func wait(for expectations: [XCTestExpectation], enforceOrder: Bool = false) { wait(for: expectations, timeout: Self.longest, enforceOrder: enforceOrder) }
  fileprivate static var longest: TimeInterval { 600 }
}
extension XCTWaiter {
  public func wait(for expectations: [XCTestExpectation], enforceOrder: Bool = false) -> Result { wait(for: expectations, timeout: XCTestCase.longest, enforceOrder: enforceOrder) }
  public static func wait(for expectations: [XCTestExpectation], enforceOrder: Bool = false) -> Result { wait(for: expectations, timeout: XCTestCase.longest, enforceOrder: enforceOrder) }
}

/// Reaches only notifications of the test's own process, since nothing on Linux passes them on.
open class XCTDarwinNotificationExpectation: XCTestExpectation, @unchecked Sendable {
  public typealias Handler = () -> Bool
  public let notificationName: String
  open var handler: Handler?
  public init(notificationName: String) {
    self.notificationName = notificationName
    super.init(description: "Expect Darwin notification '\(notificationName)'")
    let this = Unmanaged.passUnretained(self).toOpaque()
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), this, { _, observer, _, _, _ in
      guard let observer else { return }
      let one = Unmanaged<XCTDarwinNotificationExpectation>.fromOpaque(observer).takeUnretainedValue()
      if one.handler?() ?? true { one.fulfill() }
    }, notificationName as CFString, nil, .deliverImmediately)
  }
  deinit { CFNotificationCenterRemoveEveryObserver(CFNotificationCenterGetDarwinNotifyCenter(), Unmanaged.passUnretained(self).toOpaque()) }
}

extension XCTSkip: @retroactive CustomNSError {
  public static var errorDomain: String { "com.apple.XCTestErrorDomain" }
  public var errorCode: Int { 106 }
  public var errorUserInfo: [String: Any] { message.map { [NSLocalizedDescriptionKey: $0] } ?? [:] }
}
