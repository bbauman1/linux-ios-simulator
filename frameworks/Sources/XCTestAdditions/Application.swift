import Foundation
import CoreGraphics

/// The app that a test starts and uses.
open class XCUIApplication: XCUIElement, @unchecked Sendable {
  public enum State: UInt, Sendable { case unknown = 0, notRunning, runningBackgroundSuspended, runningBackground, runningForeground }
  static let springboard = "com.apple.springboard"
  /// What the simulator runs now. It runs one app at a time.
  nonisolated(unsafe) private static var current: String?
  /// Less once the app was seen to move without end.
  nonisolated(unsafe) private static var patience = 1.0

  let bundleIdentifier: String?
  open var launchArguments: [String] = []
  open var launchEnvironment: [String: String] = [:]

  /// The app that the test target names.
  public convenience init() { self.init(app: TestApps.shared.target) }
  public convenience init(bundleIdentifier: String) { self.init(app: bundleIdentifier) }
  private init(app: String?) { bundleIdentifier = app; super.init(nil, .only) }

  override var app: XCUIApplication { self }
  override func matches(in tree: Snapshot) -> [Snapshot] { [tree] }
  override var words: String { "\(identifierInWords) Application" }
  var identifierInWords: String { bundleIdentifier ?? "of this test" }
  private var isSpringboard: Bool { bundleIdentifier == Self.springboard }

  open func launch() {
    Activities.log("Open \(identifierInWords)")
    let known = TestApps.shared.apps
    guard let app = known.first(where: { $0.bundleIdentifier == bundleIdentifier }) else {
      return XCUITestCase.fail("Failed to launch \(identifierInWords): this project builds no such app." + (known.isEmpty ? "" : " It builds " + known.map(\.bundleIdentifier).joined(separator: ", ")), "<unknown>", 0)
    }
    var environment = app.environment
    environment.merge(launchEnvironment) { $1 }
    environment["SIM_TEST_TREE"] = "1"  // more about each element, see viewer/PROTOCOL.md
    environment["SIM_KEYBOARD"] = "1"
    Self.patience = 1
    do {
      try Driver.shared.ask("launch", ["command": app.command + launchArguments, "environment": environment])
      Self.current = bundleIdentifier
      settle(5)
    } catch { XCUITestCase.fail("Failed to launch \(identifierInWords): \(error)" + lastWords, "<unknown>", 0) }
  }
  open func activate() {
    if isSpringboard || isRunning { return }
    launch()
  }
  open func terminate() {
    guard !isSpringboard, Self.current == bundleIdentifier else { return }
    Activities.log("Terminate \(identifierInWords)")
    _ = try? Driver.shared.ask("terminate")
    Self.current = nil
  }
  open func open(_ url: URL) {
    if !isRunning { launch() }
    Activities.log("Open URL \(url.absoluteString)")
    do { try Driver.shared.ask("openURL", ["url": url.absoluteString]) } catch { XCUITestCase.fail("Failed to open \(url.absoluteString): \(error)", "<unknown>", 0) }
    settle()
  }
  open func resetAuthorizationStatus(for resource: XCUIProtectedResource) { Activities.log("Permissions are not kept between launches, so there is nothing to reset") }

  open var state: State { isSpringboard || isRunning ? .runningForeground : .notRunning }
  @discardableResult open func wait(for state: State, timeout: TimeInterval) -> Bool { Pause.until("Wait for \(identifierInWords) to be in state \(state)", timeout) { self.state == state } }

  private static func status() -> [String: Any] { (try? Driver.shared.ask("state")) as? [String: Any] ?? [:] }
  var isRunning: Bool { isSpringboard || Self.current == bundleIdentifier && Self.status()["status"] as? String == "running" }
  /// What the app printed before it ended.
  var lastWords: String {
    if isRunning { return "" }
    let lines = Self.status()["output"] as? [String] ?? []
    return lines.isEmpty ? "" : "\nThe app's last output:\n" + lines.map { "  " + $0 }.joined(separator: "\n")
  }
  /// To see at once what a test should have asked for.
  func nearby(for type: XCUIElementType) -> String {
    guard type != .application, let tree = look() else { return "" }
    let all = tree.descendants.filter { XCUIElementQuery.ofType(type)($0) && !($0.label.isEmpty && $0.identifier.isEmpty) }
    return all.isEmpty ? "" : "\nThe screen has:\n" + all.prefix(15).map { "  " + $0.line }.joined(separator: "\n") + (all.count > 15 ? "\n  and \(all.count - 15) more" : "")
  }

  /// The screen now, or nothing when the app does not run.
  func look() -> Snapshot? {
    guard isSpringboard || Self.current == bundleIdentifier, let reply = (try? Driver.shared.ask("tree")) as? [String: Any], var root = reply["tree"] as? [String: Any] else { return nil }
    // Questions of the system belong to another process on iOS.
    let all = root["children"] as? [[String: Any]] ?? [], mine = all.filter { ($0["system"] as? Bool == true) == isSpringboard }
    root["role"] = "application"
    root["children"] = isSpringboard ? mine : mine.contains { $0["type"] as? String == "window" } ? mine : [["role": "window", "type": "window", "frame": root["frame"] ?? [0, 0, 0, 0], "children": mine] as [String: Any]]
    return Snapshot(root)
  }
  /// Waits until nothing moves any more, but not for a spinner to end: a test may look for it.
  func settle(_ seconds: Double = 1) {
    guard let still = (try? Driver.shared.ask("settle", ["timeout": min(seconds, 5 * Self.patience) * 1000])) as? Bool else { return }
    Self.patience = still ? 1 : 0.06
  }

  nonisolated(unsafe) private static var isHandling = false
  /// Lets the test's monitors answer an alert that is in the way.
  func handleInterruptions(for element: XCUIElement) {
    guard !Self.isHandling, !isSpringboard else { return }
    let system = XCUIApplication(bundleIdentifier: Self.springboard), monitors = XCUITestCase.current?.monitors ?? []
    var alert = system.alerts.firstMatch, isSystem = true
    if !alert.exists {
      guard !monitors.isEmpty, let tree = look(), tree.descendants.contains(where: { $0.elementType == .alert }) else { return }
      if let found = element.matches(in: tree).first, found.isReachable { return }
      (alert, isSystem) = (alerts.firstMatch, false)
    }
    Self.isHandling = true
    defer { Self.isHandling = false }
    Activities.log("Found an alert that interrupts: \(alert.value(forKey: "label") as? String ?? "")")
    for monitor in monitors.reversed() {
      Activities.log("Ask interruption monitor '\(monitor.words)'")
      if monitor.handler(alert) { return }
    }
    guard isSystem, alert.exists else { return }
    let buttons = alert.buttons.allElementsBoundByIndex
    (buttons.first { ["Don’t Allow", "Don't Allow", "Cancel"].contains($0.label) } ?? buttons.first)?.tap()
  }
}

// MARK: Accessibility audits

public struct XCUIAccessibilityAuditType: OptionSet, Hashable, Sendable {
  public let rawValue: UInt64
  public init(rawValue: UInt64) { self.rawValue = rawValue }
  public static let contrast = Self(rawValue: 1), elementDetection = Self(rawValue: 2), hitRegion = Self(rawValue: 4), sufficientElementDescription = Self(rawValue: 8),
    dynamicType = Self(rawValue: 1 << 16), textClipped = Self(rawValue: 1 << 17), trait = Self(rawValue: 1 << 18), all = Self(rawValue: ~0)
}
open class XCUIAccessibilityAuditIssue: NSObject, @unchecked Sendable {
  public let element: XCUIElement?, compactDescription: String, detailedDescription: String, auditType: XCUIAccessibilityAuditType
  init(_ element: XCUIElement?, _ compact: String, _ detailed: String, _ type: XCUIAccessibilityAuditType) { (self.element, compactDescription, detailedDescription, auditType) = (element, compact, detailed, type); super.init() }
}
extension XCUIApplication {
  /// Finds controls without a description. The other checks look at the picture or at other text sizes, and are not made here.
  public func performAccessibilityAudit(for types: XCUIAccessibilityAuditType = .all, _ handler: ((XCUIAccessibilityAuditIssue) throws -> Bool)? = nil) throws {
    Activities.log("Audit the accessibility of \(identifierInWords): only descriptions of controls are checked")
    guard types.contains(.sufficientElementDescription), let tree = look() else { return }
    let kinds: Set<XCUIElementType> = [.button, .switch, .slider, .image, .link]
    for kind in kinds.sorted(by: { $0.rawValue < $1.rawValue }) {
      let all = tree.descendants.filter { $0.elementType == kind }
      for (number, one) in all.enumerated() where one.label.isEmpty && one.visibleFrame != nil && !one.descendants.contains(where: { !$0.label.isEmpty }) {
        let issue = XCUIAccessibilityAuditIssue(descendants(matching: kind).element(boundBy: number), "Element has no description", "This element has no label for people who use VoiceOver: \(one.line)", .sufficientElementDescription)
        if try handler?(issue) != true { XCUITestCase.fail("\(issue.compactDescription): \(one.line)", "<unknown>", 0) }
      }
    }
  }
}

public let XCUIIdentifierCloseWindow = "_XCUI:CloseWindow", XCUIIdentifierMinimizeWindow = "_XCUI:MinimizeWindow", XCUIIdentifierZoomWindow = "_XCUI:ZoomWindow", XCUIIdentifierFullScreenWindow = "_XCUI:FullScreenWindow"
public let XCT_UI_TESTING_AVAILABLE = 1

public enum XCUIProtectedResource: Int, Sendable {
  case contacts = 1, calendar, reminders, photos, microphone, camera, mediaLibrary, homeKit, bluetooth, keyboardNetwork, location, health, userTracking, focus, localNetwork
}
