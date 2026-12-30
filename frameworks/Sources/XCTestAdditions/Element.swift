import Foundation
import CoreGraphics

/// An element that a query names. It looks for the element again each time it is asked.
open class XCUIElement: NSObject, XCUIElementAttributes, XCUIElementTypeQueryProvider, XCUIScreenshotProviding, _KeyValueReadable, @unchecked Sendable {
  public typealias ElementType = XCUIElementType
  public typealias SizeClass = XCUIUserInterfaceSizeClass
  public struct AttributeName: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let elementType = Self(rawValue: "elementType"), label = Self(rawValue: "label"), identifier = Self(rawValue: "identifier"), title = Self(rawValue: "title"), value = Self(rawValue: "value"),
      placeholderValue = Self(rawValue: "placeholderValue"), enabled = Self(rawValue: "enabled"), selected = Self(rawValue: "selected"), hasFocus = Self(rawValue: "hasFocus"), frame = Self(rawValue: "frame"),
      horizontalSizeClass = Self(rawValue: "horizontalSizeClass"), verticalSizeClass = Self(rawValue: "verticalSizeClass"), children = Self(rawValue: "children")
  }
  enum Choice: Sendable { case only, first, at(Int) }

  let query: XCUIElementQuery?, choice: Choice
  init(_ query: XCUIElementQuery?, _ choice: Choice) { self.query = query; self.choice = choice; super.init() }
  var app: XCUIApplication { query!.app }

  /// All that it could mean now. An application finds itself.
  func matches(in tree: Snapshot) -> [Snapshot] {
    let found = query!.find(tree)
    switch choice {
    case .only: return found
    case .first: return Array(found.prefix(1))
    case .at(let index): return found.indices.contains(index) ? [found[index]] : found.indices.contains(found.count + index) && index < 0 ? [found[found.count + index]] : []
    }
  }
  /// As Xcode names it in messages: "Add" Button
  var words: String {
    let type = query!.type == .any ? "Element" : query!.type.title
    let name = query!.words.components(separatedBy: "with identifier '").dropFirst().last ?? query!.words.components(separatedBy: "matching identifier '").dropFirst().last
    switch choice {
    case .only: return (name.map { "\"\($0.prefix { $0 != "'" })\" " } ?? "") + type
    case .first: return "First match of " + (name.map { "\"\($0.prefix { $0 != "'" })\" " } ?? "") + type
    case .at(let index): return "\(type) (Element at index \(index))"
    }
  }

  /// The one element. Waits for it for a few seconds, and fails the test if there is none, or more than one.
  func resolve(for purpose: String, _ file: StaticString, _ line: UInt, waiting seconds: Double = 5) -> Snapshot? {
    let end = Date() + seconds
    var found: [Snapshot] = []
    repeat {
      guard let tree = app.look() else {
        if app.isRunning { continue }
        XCUITestCase.fail("Failed to \(purpose): Application \(app.identifierInWords) is not running" + app.lastWords, file, line)
        return nil
      }
      found = matches(in: tree)
      if found.count == 1 { return found[0] }
      Pause.short()
    } while Date() < end
    if found.isEmpty {
      XCUITestCase.fail("Failed to \(purpose): No matches found for \(query?.words ?? words)\(app.nearby(for: query?.type ?? .any))", file, line)
    } else {
      XCUITestCase.fail("Failed to \(purpose): Multiple matching elements found for \(query?.words ?? words).\nMatching elements:\n" + found.map { "  " + $0.line }.joined(separator: "\n"), file, line)
    }
    return nil
  }
  private func read<Value>(_ name: String, _ other: Value, _ value: (Snapshot) -> Value) -> Value { resolve(for: "get \(name) of \(words)", "<unknown>", 0).map(value) ?? other }

  // MARK: What it is like

  open var exists: Bool { app.look().map { !matches(in: $0).isEmpty } ?? false }
  open var isHittable: Bool { app.look().map { matches(in: $0).first?.isHittable ?? false } ?? false }
  open var identifier: String { read("identifier", "", \.identifier) }
  open var label: String { read("label", "", \.label) }
  open var title: String { read("title", "", \.title) }
  open var value: Any? { read("value", nil, \.value) }
  open var placeholderValue: String? { read("placeholderValue", nil, \.placeholderValue) }
  open var frame: CGRect { read("frame", .zero, \.frame) }
  open var elementType: ElementType { read("elementType", .any, \.elementType) }
  open var isEnabled: Bool { read("isEnabled", false, \.isEnabled) }
  open var isSelected: Bool { read("isSelected", false, \.isSelected) }
  open var hasFocus: Bool { read("hasFocus", false, \.hasFocus) }
  open var horizontalSizeClass: SizeClass { read("horizontalSizeClass", .unspecified, \.horizontalSizeClass) }
  open var verticalSizeClass: SizeClass { read("verticalSizeClass", .unspecified, \.verticalSizeClass) }
  open func snapshot() throws -> any XCUIElementSnapshot {
    guard let tree = app.look(), let found = matches(in: tree).first else { throw Driver.Refusal(description: "No matches found for \(query?.words ?? words)") }
    return found
  }
  /// For predicates. None of these fail a test when the element is not there.
  open func value(forKey key: String) -> Any? {
    let found = app.look().flatMap { matches(in: $0).first }
    return key == "exists" ? found != nil : found?.value(forKey: key) ?? (["isHittable", "hittable"].contains(key) ? false : nil)
  }
  open override var debugDescription: String {
    guard let tree = app.look() else { return "Application \(app.identifierInWords) is not running" }
    let found = matches(in: tree)
    return found.isEmpty ? "No matches found for \(query?.words ?? words)" : "Element subtree:\n" + found.map { $0.outline(1) }.joined(separator: "\n") + "\nQuery chain: \(query?.words ?? "Application")\n"
  }
  open override var description: String { words }

  // MARK: Waiting

  @discardableResult open func waitForExistence(timeout: TimeInterval) -> Bool { Pause.until("Waiting \(timeout)s for \(words) to exist", timeout) { self.exists } }
  @discardableResult open func waitForNonExistence(timeout: TimeInterval) -> Bool { Pause.until("Waiting \(timeout)s for \(words) to not exist", timeout) { !self.exists } }
  @discardableResult open func waitForNonExistence(withTimeout timeout: TimeInterval) -> Bool { waitForNonExistence(timeout: timeout) }
  @discardableResult public func wait<V: Equatable>(for keyPath: KeyPath<XCUIElement, V>, toEqual expected: V, timeout: TimeInterval) -> Bool {
    Pause.until("Waiting \(timeout)s for \(words)", timeout) { self.exists && self[keyPath: keyPath] == expected }
  }

  // MARK: Inside

  private var asQuery: XCUIElementQuery {
    nonisolated(unsafe) let this = self
    return XCUIElementQuery(app, query.map { $0.words + (choiceInWords.isEmpty ? "" : " -> " + choiceInWords) } ?? "Application \(app.identifierInWords)", query?.type ?? .application) { this.matches(in: $0) }
  }
  private var choiceInWords: String { switch choice { case .only: ""; case .first: "First match"; case .at(let index): "Element at index \(index)" } }
  open var firstMatch: XCUIElement { XCUIElement(asQuery, .first) }
  open func descendants(matching type: ElementType) -> XCUIElementQuery { asQuery.descendants(matching: type) }
  open func children(matching type: ElementType) -> XCUIElementQuery { asQuery.children(matching: type) }

  open func screenshot() -> XCUIScreenshot { XCUIScreenshot.take(resolve(for: "take a screenshot of \(words)", "<unknown>", 0)?.visibleFrame) }
  open func coordinate(withNormalizedOffset offset: CGVector) -> XCUICoordinate { XCUICoordinate(self, offset, .zero) }

  // MARK: Gestures

  /// Finds the element, scrolls to it if it is out of view, and hands over what it is like then.
  func act(_ what: String, _ file: StaticString, _ line: UInt, _ body: (Snapshot) throws -> Void) {
    Activities.log(what)
    Activities.depth += 1
    defer { Activities.depth -= 1 }
    app.settle()
    app.handleInterruptions(for: self)
    let purpose = what.prefix(1).lowercased() + what.dropFirst()
    guard var found = resolve(for: purpose, file, line) else { return }
    if found.visibleFrame == nil {
      guard let shown = scrollIntoView(found) else {
        XCUITestCase.fail("Failed to \(purpose): \(words) is not on the screen: \(found.line)", file, line)
        return
      }
      found = shown
    } else if !found.isReachable {
      // Another element may be on its way out.
      let end = Date() + 1
      while Date() < end, let tree = app.look(), let again = matches(in: tree).first { found = again; if again.isReachable { break }; Pause.short() }
      if !found.isReachable { Activities.log("Something covers \(words), going on") }
    }
    do { try body(found) } catch { XCUITestCase.fail("Failed to \(purpose): \(error)" + (app.isRunning ? "" : app.lastWords), file, line) }
    app.settle()
  }
  private func scrollIntoView(_ start: Snapshot) -> Snapshot? {
    Activities.log("Scroll \(words) into view")
    var found = start, last = CGRect.null
    for _ in 0..<40 {
      if found.visibleFrame.map({ $0.height >= min(found.frame.height, 20) && $0.width >= min(found.frame.width, 20) }) == true { return found }
      guard let view = found.ancestors.first(where: { [.scrollView, .table, .collectionView, .textView, .webView].contains($0.elementType) && $0.visibleFrame != nil }), let area = view.visibleFrame, found.frame != last else { return nil }
      last = found.frame
      let middle = CGPoint(x: area.midX, y: area.midY)
      func limited(_ distance: CGFloat, _ room: CGFloat) -> CGFloat { min(max(distance, -room * 0.7), room * 0.7) }
      var way = CGVector(dx: limited(middle.x - found.frame.midX, area.width), dy: limited(middle.y - found.frame.midY, area.height))
      if found.frame.maxY > area.minY + 1, found.frame.minY < area.maxY - 1 { way.dy = 0 } else { way.dx = 0 }
      let from = CGPoint(x: middle.x - way.dx / 2, y: middle.y - way.dy / 2)
      // A drag that rests at its end does not go on by itself.
      try? Touches.drag(from: from, to: CGPoint(x: from.x + way.dx, y: from.y + way.dy), speed: 1500, before: 0, after: 0.12)
      app.settle()
      guard let tree = app.look(), let again = matches(in: tree).first else { return nil }
      found = again
    }
    return nil
  }

  open func tap(file: StaticString = #filePath, line: UInt = #line) { act("Tap \(words)", file, line) { try Touches.tap($0.tapPoint) } }
  open func doubleTap(file: StaticString = #filePath, line: UInt = #line) { act("Double tap \(words)", file, line) { try Touches.tap($0.tapPoint, taps: 2) } }
  open func twoFingerTap(file: StaticString = #filePath, line: UInt = #line) { act("Two-finger tap \(words)", file, line) { try Touches.tap($0.tapPoint, fingers: 2) } }
  open func tap(withNumberOfTaps taps: Int, numberOfTouches fingers: Int, file: StaticString = #filePath, line: UInt = #line) { act("Tap \(words) \(taps) times with \(fingers) fingers", file, line) { try Touches.tap($0.tapPoint, taps: taps, fingers: fingers) } }
  open func press(forDuration duration: TimeInterval, file: StaticString = #filePath, line: UInt = #line) { act("Press \(words) for \(duration)s", file, line) { try Touches.tap($0.tapPoint, holding: duration) } }
  open func press(forDuration duration: TimeInterval, thenDragTo other: XCUIElement, file: StaticString = #filePath, line: UInt = #line) { press(forDuration: duration, thenDragTo: other, withVelocity: .default, thenHoldForDuration: 0, file: file, line: line) }
  open func press(forDuration duration: TimeInterval, thenDragTo other: XCUIElement, withVelocity velocity: XCUIGestureVelocity, thenHoldForDuration hold: TimeInterval, file: StaticString = #filePath, line: UInt = #line) {
    act("Press \(words) for \(duration)s and then drag to \(other.words)", file, line) { found in
      guard let end = other.resolve(for: "drag to \(other.words)", file, line) else { return }
      try Touches.drag(from: found.tapPoint, to: end.tapPoint, speed: velocity.rawValue, before: duration, after: hold)
    }
  }
  private func swipe(_ name: String, _ way: CGVector, _ velocity: XCUIGestureVelocity, _ file: StaticString, _ line: UInt) {
    act("Swipe \(name) \(words)", file, line) { found in
      let area = found.visibleFrame ?? found.frame
      // From the middle to near the edge, and far enough to be a swipe on a small element.
      let from = CGPoint(x: area.midX, y: area.midY), far = CGSize(width: max(area.width * 0.45, 80), height: max(area.height * 0.45, 80))
      let screen = found.root.frame.insetBy(dx: 2, dy: 2)
      let to = CGPoint(x: min(max(from.x + way.dx * far.width, screen.minX), screen.maxX), y: min(max(from.y + way.dy * far.height, screen.minY), screen.maxY))
      try Touches.drag(from: from, to: to, speed: velocity.rawValue, before: 0, after: 0)
    }
  }
  open func swipeUp(file: StaticString = #filePath, line: UInt = #line) { swipe("up", CGVector(dx: 0, dy: -1), .default, file, line) }
  open func swipeDown(file: StaticString = #filePath, line: UInt = #line) { swipe("down", CGVector(dx: 0, dy: 1), .default, file, line) }
  open func swipeLeft(file: StaticString = #filePath, line: UInt = #line) { swipe("left", CGVector(dx: -1, dy: 0), .default, file, line) }
  open func swipeRight(file: StaticString = #filePath, line: UInt = #line) { swipe("right", CGVector(dx: 1, dy: 0), .default, file, line) }
  open func swipeUp(velocity: XCUIGestureVelocity, file: StaticString = #filePath, line: UInt = #line) { swipe("up", CGVector(dx: 0, dy: -1), velocity, file, line) }
  open func swipeDown(velocity: XCUIGestureVelocity, file: StaticString = #filePath, line: UInt = #line) { swipe("down", CGVector(dx: 0, dy: 1), velocity, file, line) }
  open func swipeLeft(velocity: XCUIGestureVelocity, file: StaticString = #filePath, line: UInt = #line) { swipe("left", CGVector(dx: -1, dy: 0), velocity, file, line) }
  open func swipeRight(velocity: XCUIGestureVelocity, file: StaticString = #filePath, line: UInt = #line) { swipe("right", CGVector(dx: 1, dy: 0), velocity, file, line) }
  open func pinch(withScale scale: CGFloat, velocity: CGFloat, file: StaticString = #filePath, line: UInt = #line) {
    act("Pinch \(words) with scale \(scale)", file, line) { try Touches.pinch(in: $0.visibleFrame ?? $0.frame, scale: scale, turn: 0, seconds: abs(scale - 1) / max(abs(velocity), 0.1)) }
  }
  open func rotate(_ rotation: CGFloat, withVelocity velocity: CGFloat, file: StaticString = #filePath, line: UInt = #line) {
    act("Rotate \(words) by \(rotation)", file, line) { try Touches.pinch(in: $0.visibleFrame ?? $0.frame, scale: 1, turn: rotation, seconds: abs(rotation) / max(abs(velocity), 0.1)) }
  }

  // MARK: Typing

  open func typeText(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
    act("Type '\(text)' into \(words)", file, line) { found in
      var focused = found.hasFocus || found.descendants.contains(where: \.hasFocus)
      let end = Date() + 2
      while !focused, Date() < end, let tree = app.look(), let again = matches(in: tree).first { focused = again.hasFocus || again.descendants.contains(where: \.hasFocus); if !focused { Pause.short() } }
      guard focused else {
        XCUITestCase.fail("Failed to synthesize event: Neither element nor any descendant has keyboard focus. Element: \(found.line)", file, line)
        return
      }
      try Typing.type(text)
    }
  }
  open func typeKey(_ key: XCUIKeyboardKey, modifierFlags: KeyModifierFlags, file: StaticString = #filePath, line: UInt = #line) { typeKey(key.rawValue, modifierFlags: modifierFlags, file: file, line: line) }
  open func typeKey(_ key: String, modifierFlags: KeyModifierFlags, file: StaticString = #filePath, line: UInt = #line) {
    act("Type key '\(key)'", file, line) { _ in
      guard modifierFlags.subtracting(.shift).isEmpty else { throw Driver.Refusal(description: "keys with Command, Control or Option can't be typed yet") }
      try Typing.type(modifierFlags.contains(.shift) ? key.uppercased() : key)
    }
  }
  public struct KeyModifierFlags: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let capsLock = Self(rawValue: 1), shift = Self(rawValue: 2), control = Self(rawValue: 4), option = Self(rawValue: 8), alternate = option, command = Self(rawValue: 16), function = Self(rawValue: 64)
  }

  /// Taps and typing in the block get the keys. Shift is all that the keyboard has so far.
  open class func perform(withKeyModifiers flags: KeyModifierFlags, block: () throws -> Void) rethrows { try block() }

  // MARK: A pointer, which an iPhone doesn't have: its clicks are taps

  open func hover(file: StaticString = #filePath, line: UInt = #line) { act("Hover over \(words)", file, line) { _ in } }
  open func click(file: StaticString = #filePath, line: UInt = #line) { tap(file: file, line: line) }
  open func doubleClick(file: StaticString = #filePath, line: UInt = #line) { doubleTap(file: file, line: line) }
  open func rightClick(file: StaticString = #filePath, line: UInt = #line) { press(forDuration: 1, file: file, line: line) }
  open func click(forDuration duration: TimeInterval, thenDragTo other: XCUIElement, file: StaticString = #filePath, line: UInt = #line) { press(forDuration: duration, thenDragTo: other, file: file, line: line) }
  open func scroll(byDeltaX x: CGFloat, deltaY y: CGFloat, file: StaticString = #filePath, line: UInt = #line) { coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).scroll(byDeltaX: x, deltaY: y, file: file, line: line) }

  // MARK: Sliders and wheels

  open var normalizedSliderPosition: CGFloat { read("normalizedSliderPosition", 0) { Self.position($0) ?? 0 } }
  static func position(_ slider: Snapshot) -> CGFloat? {
    guard let text = slider.text else { return nil }
    if text.hasSuffix("%") { return Double(text.dropLast()).map { $0 / 100 } }
    return Double(text).flatMap { (0...1).contains($0) ? CGFloat($0) : nil }
  }
  open func adjust(toNormalizedSliderPosition target: CGFloat, file: StaticString = #filePath, line: UInt = #line) {
    act("Adjust \(words) to \(target)", file, line) { found in
      let frame = found.visibleFrame ?? found.frame, knob: CGFloat = min(28, frame.width / 3), length = frame.width - knob
      func place(_ part: CGFloat) -> CGPoint { CGPoint(x: frame.minX + knob / 2 + length * min(max(part, 0), 1), y: frame.midY) }
      try Touches.drag(from: place(Self.position(found) ?? 0.5), to: place(target), speed: 600, before: 0.05, after: 0.1)
    }
  }
  open func adjust(toPickerWheelValue value: String, file: StaticString = #filePath, line: UInt = #line) {
    act("Adjust \(words) to '\(value)'", file, line) { start in
      // Steps down through the rows, and then up.
      for way in [1.0, -1.0] {
        var found = start, last: String?, same = 0
        for _ in 0..<200 {
          if found.text == value || found.text?.hasPrefix(value + ",") == true { return }
          same = found.text == last ? same + 1 : 0
          if same > 2 { break }
          last = found.text
          let middle = CGPoint(x: found.frame.midX, y: found.frame.midY + 32 * way)
          try Touches.tap(middle)
          app.settle()
          guard let tree = app.look(), let again = matches(in: tree).first else { break }
          found = again
        }
      }
      throw Driver.Refusal(description: "the wheel has no '\(value)'")
    }
  }
}

public struct XCUIGestureVelocity: RawRepresentable, Hashable, Sendable, ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral {
  public let rawValue: CGFloat
  public init(rawValue: CGFloat) { self.rawValue = rawValue }
  public init(_ rawValue: CGFloat) { self.rawValue = rawValue }
  public init(floatLiteral value: Double) { rawValue = CGFloat(value) }
  public init(integerLiteral value: Int) { rawValue = CGFloat(value) }
  public static let `default` = Self(1200), slow = Self(400), fast = Self(3000)
}

/// A place on the screen, given by an element.
open class XCUICoordinate: NSObject, NSCopying, @unchecked Sendable {
  public let referencedElement: XCUIElement
  private let part: CGVector, offset: CGVector
  init(_ element: XCUIElement, _ part: CGVector, _ offset: CGVector) { referencedElement = element; self.part = part; self.offset = offset; super.init() }
  private func place(_ frame: CGRect) -> CGPoint { CGPoint(x: frame.minX + frame.width * part.dx + offset.dx, y: frame.minY + frame.height * part.dy + offset.dy) }
  open var screenPoint: CGPoint { place(referencedElement.frame) }
  open func withOffset(_ more: CGVector) -> XCUICoordinate { XCUICoordinate(referencedElement, part, CGVector(dx: offset.dx + more.dx, dy: offset.dy + more.dy)) }
  open func copy(with zone: NSZone? = nil) -> Any { XCUICoordinate(referencedElement, part, offset) }
  private func act(_ what: String, _ file: StaticString, _ line: UInt, _ body: (CGPoint) throws -> Void) {
    referencedElement.act("\(what) {\(part.dx), \(part.dy)} of \(referencedElement.words)", file, line) { try body(place($0.frame)) }
  }
  open func tap(file: StaticString = #filePath, line: UInt = #line) { act("Tap", file, line) { try Touches.tap($0) } }
  open func doubleTap(file: StaticString = #filePath, line: UInt = #line) { act("Double tap", file, line) { try Touches.tap($0, taps: 2) } }
  open func press(forDuration duration: TimeInterval, file: StaticString = #filePath, line: UInt = #line) { act("Press", file, line) { try Touches.tap($0, holding: duration) } }
  open func press(forDuration duration: TimeInterval, thenDragTo other: XCUICoordinate, file: StaticString = #filePath, line: UInt = #line) { press(forDuration: duration, thenDragTo: other, withVelocity: .default, thenHoldForDuration: 0, file: file, line: line) }
  open func press(forDuration duration: TimeInterval, thenDragTo other: XCUICoordinate, withVelocity velocity: XCUIGestureVelocity, thenHoldForDuration hold: TimeInterval, file: StaticString = #filePath, line: UInt = #line) {
    act("Press and drag from", file, line) { from in
      guard let end = other.referencedElement.resolve(for: "drag to \(other.referencedElement.words)", file, line) else { return }
      try Touches.drag(from: from, to: other.place(end.frame), speed: velocity.rawValue, before: duration, after: hold)
    }
  }
  open func hover(file: StaticString = #filePath, line: UInt = #line) { act("Hover over", file, line) { _ in } }
  open func click(file: StaticString = #filePath, line: UInt = #line) { tap(file: file, line: line) }
  open func doubleClick(file: StaticString = #filePath, line: UInt = #line) { doubleTap(file: file, line: line) }
  open func rightClick(file: StaticString = #filePath, line: UInt = #line) { press(forDuration: 1, file: file, line: line) }
  open func click(forDuration duration: TimeInterval, thenDragTo other: XCUICoordinate, file: StaticString = #filePath, line: UInt = #line) { press(forDuration: duration, thenDragTo: other, file: file, line: line) }
  open func click(forDuration duration: TimeInterval, thenDragTo other: XCUICoordinate, withVelocity velocity: XCUIGestureVelocity, thenHoldForDuration hold: TimeInterval, file: StaticString = #filePath, line: UInt = #line) {
    press(forDuration: duration, thenDragTo: other, withVelocity: velocity, thenHoldForDuration: hold, file: file, line: line)
  }
  open func scroll(byDeltaX x: CGFloat, deltaY y: CGFloat, file: StaticString = #filePath, line: UInt = #line) {
    act("Scroll at", file, line) { try Touches.drag(from: $0, to: CGPoint(x: $0.x + x, y: $0.y + y), speed: 600, before: 0, after: 0.1) }
  }
  private func swipe(_ way: CGVector, _ velocity: XCUIGestureVelocity, _ file: StaticString, _ line: UInt) { act("Swipe from", file, line) { try Touches.drag(from: $0, to: CGPoint(x: $0.x + way.dx * 200, y: $0.y + way.dy * 200), speed: velocity.rawValue, before: 0, after: 0) } }
  open func swipeUp(velocity: XCUIGestureVelocity = .default, file: StaticString = #filePath, line: UInt = #line) { swipe(CGVector(dx: 0, dy: -1), velocity, file, line) }
  open func swipeDown(velocity: XCUIGestureVelocity = .default, file: StaticString = #filePath, line: UInt = #line) { swipe(CGVector(dx: 0, dy: 1), velocity, file, line) }
  open func swipeLeft(velocity: XCUIGestureVelocity = .default, file: StaticString = #filePath, line: UInt = #line) { swipe(CGVector(dx: -1, dy: 0), velocity, file, line) }
  open func swipeRight(velocity: XCUIGestureVelocity = .default, file: StaticString = #filePath, line: UInt = #line) { swipe(CGVector(dx: 1, dy: 0), velocity, file, line) }
}

/// Fingers. Times are in seconds.
enum Touches {
  private struct Finger { var id: Int, places: [(at: Double, point: CGPoint)] }
  private static func play(_ fingers: [Finger]) throws {
    var all: [(Double, [String: Any])] = []
    for finger in fingers {
      for (number, place) in finger.places.enumerated() {
        let phase = number == 0 ? "began" : number == finger.places.count - 1 ? "ended" : "moved"
        all.append((place.at, ["id": finger.id, "phase": phase, "x": Double(place.point.x), "y": Double(place.point.y), "at": place.at * 1000]))
      }
    }
    try Driver.shared.ask("touches", ["touches": all.enumerated().sorted { ($0.element.0, $0.offset) < ($1.element.0, $1.offset) }.map(\.element.1)])
  }
  private static func path(_ from: CGPoint, _ to: CGPoint, start: Double, seconds: Double) -> [(at: Double, point: CGPoint)] {
    let steps = max(2, Int((seconds * 60).rounded()))
    return (1...steps).map { let t = Double($0) / Double(steps); return (start + seconds * t, CGPoint(x: from.x + (to.x - from.x) * t, y: from.y + (to.y - from.y) * t)) }
  }
  static func tap(_ point: CGPoint, taps: Int = 1, fingers: Int = 1, holding: Double = 0.05) throws {
    for tap in 0..<max(1, taps) {
      if tap > 0 { Thread.sleep(forTimeInterval: 0.06) }
      try play((0..<max(1, fingers)).map { let p = CGPoint(x: point.x + CGFloat($0) * 30, y: point.y); return Finger(id: $0 + 1, places: [(0, p), (max(holding, 0.02), p)]) })
    }
  }
  static func drag(from: CGPoint, to: CGPoint, speed: CGFloat, before: Double, after: Double) throws {
    let seconds = max(0.05, hypot(to.x - from.x, to.y - from.y) / max(speed, 1))
    var places: [(at: Double, point: CGPoint)] = [(0, from)]
    places += path(from, to, start: before, seconds: seconds)
    let end = before + seconds
    if after > 0 { places += path(to, to, start: end, seconds: after) }
    places.append((end + max(after, 0.001), to))
    try play([Finger(id: 1, places: places)])
  }
  static func pinch(in area: CGRect, scale: CGFloat, turn: CGFloat, seconds: Double) throws {
    let middle = CGPoint(x: area.midX, y: area.midY), far = min(area.width, area.height) * 0.4, small: CGFloat = 12
    let (from, to) = scale >= 1 ? (max(far / scale, small), far) : (far, max(far * scale, small)), time = min(max(seconds, 0.2), 2), steps = Int(time * 60)
    func finger(_ id: Int, _ side: CGFloat) -> Finger {
      var places = (0...steps).map { step -> (at: Double, point: CGPoint) in
        let t = Double(step) / Double(steps), reach = scale == 1 ? far : from + (to - from) * t, angle = turn * t
        return (time * t, CGPoint(x: middle.x + side * reach * cos(angle), y: middle.y + side * reach * sin(angle)))
      }
      places.append((time + 0.02, places.last!.point))
      return Finger(id: id, places: places)
    }
    try play([finger(1, -1), finger(2, 1)])
  }
}

public struct XCUIKeyboardKey: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  private init(_ rawValue: String) { self.rawValue = rawValue }
  public static let delete = Self("\u{8}"), `return` = Self("\r"), enter = Self("\u{3}"), tab = Self("\t"), space = Self(" "), escape = Self("\u{1B}"), forwardDelete = Self("\u{F728}"), upArrow = Self("\u{F700}"), downArrow = Self("\u{F701}"),
    leftArrow = Self("\u{F702}"), rightArrow = Self("\u{F703}"), home = Self("\u{F729}"), end = Self("\u{F72B}"), pageUp = Self("\u{F72C}"), pageDown = Self("\u{F72D}"), clear = Self("\u{F739}"), help = Self("\u{F746}")
}

enum Typing {
  private static let keys: [Character: String] = ["\u{8}": "delete", "\u{7F}": "delete", "\r": "return", "\n": "return", "\r\n": "return", "\u{3}": "return", "\t": "tab", "\u{1B}": "escape", "\u{F700}": "up", "\u{F701}": "down", "\u{F702}": "left", "\u{F703}": "right"]
  /// One character at a time, as from a keyboard.
  static func type(_ text: String) throws {
    for character in text {
      if let key = keys[character] { try Driver.shared.ask("key", ["key": key]) } else { try Driver.shared.ask("text", ["text": String(character)]) }
    }
  }
}

enum Pause {
  /// Lets timers and callbacks of the test itself run too.
  static func short(_ seconds: Double = 0.05) {
    if Thread.isMainThread { _ = RunLoop.current.run(mode: .default, before: Date() + 0.001) }
    Thread.sleep(forTimeInterval: seconds)
  }
  static func until(_ what: String, _ timeout: Double, _ test: () -> Bool) -> Bool {
    Activities.log(what)
    let end = Date() + timeout
    while true {
      if test() { return true }
      if Date() >= end { return false }
      short()
    }
  }
}
