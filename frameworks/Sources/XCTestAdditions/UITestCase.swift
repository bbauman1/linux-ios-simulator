import Foundation

/// What `XCTestCase` means in a target of unit tests that uses `XCTExpectFailure`.
open class XCExpectingTestCase: XCTestCase, @unchecked Sendable {
  nonisolated(unsafe) static weak var running: XCTestCase?

  open override func perform(_ run: XCTestRun) {
    Self.running = self
    super.perform(run)
    Self.running = nil
  }
  open override func invokeTest() {
    super.invokeTest()
    didInvoke()
    ExpectedFailures.endAll()
  }
  func didInvoke() {}
  open override func recordFailure(withDescription words: String, inFile file: String, atLine line: Int, expected: Bool) {
    if !ExpectedFailures.take(words, file, line, expected) { keepFailure(words, file, line, expected) }
  }
  func keepFailure(_ words: String, _ file: String, _ line: Int, _ expected: Bool) {
    super.recordFailure(withDescription: words, inFile: file, atLine: line, expected: expected)
  }
}

/// What `XCTestCase` means in a target of UI tests: simbuild adds `typealias XCTestCase = XCUITestCase` to it.
open class XCUITestCase: XCExpectingTestCase, @unchecked Sendable {
  struct Monitor { let words: String, handler: (XCUIElement) -> Bool, token: NSObject }
  nonisolated(unsafe) static weak var current: XCUITestCase?
  private(set) var monitors: [Monitor] = []
  private var blocks: [() -> Void] = [], isEnding = false

  open class var runsForEachTargetApplicationUIConfiguration: Bool { false }
  /// XCTest on Linux can't stop a test, and ignores this.
  open override var continueAfterFailure: Bool { get { goesOn } set { goesOn = newValue } }
  private var goesOn = true
  open var executionTimeAllowance: TimeInterval = 600

  open func addUIInterruptionMonitor(withDescription words: String, handler: @escaping (XCUIElement) -> Bool) -> any NSObjectProtocol {
    let token = NSObject()
    monitors.append(Monitor(words: words, handler: handler, token: token))
    return token
  }
  open func removeUIInterruptionMonitor(_ monitor: any NSObjectProtocol) { monitors.removeAll { $0.token === monitor } }

  open override func perform(_ run: XCTestRun) {
    Self.current = self
    Activities.start = Date()
    Activities.depth = 0
    super.perform(run)
    Self.current = nil
  }
  open override func addTeardownBlock(_ block: @escaping () -> Void) {
    blocks.append(block)
    super.addTeardownBlock { [weak self] in if let self { _ = blocks.popLast() }; block() }
  }

  static func fail(_ words: String, _ file: StaticString, _ line: UInt) {
    guard let current else {
      print("\(file):\(line): error: \(words)")  // in a class's own setUp
      return
    }
    current.recordFailure(withDescription: words, inFile: "\(file)", atLine: Int(line), expected: true)
  }
  /// The test and what cleans up after it are over, so nothing is left to stop.
  override func didInvoke() { isEnding = true }
  override func keepFailure(_ words: String, _ file: String, _ line: Int, _ expected: Bool) {
    let goesOn = goesOn
    self.goesOn = true  // XCTest would end the program with a crash
    super.keepFailure(words, file, line, expected)
    self.goesOn = goesOn
    if !isEnding { keepScreen() }
    guard !goesOn, !isEnding else { return }
    isEnding = true
    end()
  }
  private func keepScreen() {
    guard ProcessInfo.processInfo.environment["SIM_TEST_ATTACHMENTS"]?.isEmpty == false else { return }
    if let reply = (try? Driver.shared.ask("screenshot")) as? [String: Any], let text = reply["png"] as? String, let data = Data(base64Encoded: text) {
      let picture = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
      picture.name = "Failure of \(name)"
      picture.keep()
    }
    if let tree = XCUIApplication().look() {
      let elements = XCTAttachment(string: tree.outline())
      elements.name = "Elements at the failure of \(name)"
      elements.keep()
    }
    if let state = (try? Driver.shared.ask("state", ["lines": 500])) as? [String: Any], let lines = state["output"] as? [String], !lines.isEmpty {
      let output = XCTAttachment(string: lines.joined(separator: "\n"))
      output.name = "Output of the app at the failure of \(name)"
      output.keep()
    }
  }
  /// Leaves the test in the middle. Swift can't unwind it, so this process ends, and the next one runs the remaining tests.
  private func end() -> Never {
    while let block = blocks.popLast() { block() }
    let done = DispatchSemaphore(value: 0)
    nonisolated(unsafe) let this = self
    Task { try? await this.tearDown(); done.signal() }
    let limit = Date() + 10
    while done.wait(timeout: .now()) == .timedOut, Date() < limit { Pause.short(0.005) }
    tearDown()
    try? tearDownWithError()
    testRun?.stop()
    fflush(nil)
    _exit(XCUITestRunner.leftEarly)
  }
}

/// Runs UI tests, each in a process that may end with it. simbuild's program for a target of UI tests calls it.
public enum XCUITestRunner {
  static let leftEarly: Int32 = 75
  private struct Result: Codable {
    var name: String
    var failures: [String]? = nil
    var skipped: Bool? = nil
    var seconds: Double? = nil
  }

  public static func run(_ tests: [XCTestCaseEntry]) -> Int32 {
    let environment = ProcessInfo.processInfo.environment
    if let list = environment["SIMBUILD_UITEST_ONLY"], let results = environment["SIMBUILD_UITEST_RESULTS"] { return runSome(tests, list, results) }
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("uitests-\(getpid())")
    defer { try? FileManager.default.removeItem(at: folder) }
    var left = tests.flatMap { entry in entry.allTests.map { "\(entry.testCaseClass).\($0.0)" } }, all: [Result] = []
    let start = Date()
    do {
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      let list = folder.appendingPathComponent("tests"), results = folder.appendingPathComponent("results")
      while !left.isEmpty {
        try left.joined(separator: "\n").write(to: list, atomically: true, encoding: .utf8)
        try Data().write(to: results)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: try FileManager.default.destinationOfSymbolicLink(atPath: "/proc/self/exe"))
        process.arguments = Array(CommandLine.arguments.dropFirst())
        process.environment = environment.merging(["SIMBUILD_UITEST_ONLY": list.path, "SIMBUILD_UITEST_RESULTS": results.path]) { $1 }
        if environment["SWIFT_BACKTRACE"] == nil { process.environment?["SWIFT_BACKTRACE"] = "threads=crashed,registers=none,images=none" }
        try process.run()
        process.waitUntilExit()
        let lines = try String(contentsOf: results, encoding: .utf8).split(separator: "\n").compactMap { try? JSONDecoder().decode(Result.self, from: Data($0.utf8)) }
        var ended = lines.filter { $0.failures != nil }
        let names = Set(ended.map(\.name)), started = lines.last { $0.failures == nil && !names.contains($0.name) }?.name
        let isCrash = process.terminationReason == .uncaughtSignal || ![0, 1, leftEarly].contains(process.terminationStatus)
        if let broken = started ?? (ended.isEmpty || isCrash && names.count < left.count ? left.first { !names.contains($0) } : nil) {
          let words = "The test program ended with \(process.terminationReason == .uncaughtSignal ? "signal" : "code") \(process.terminationStatus)"
          print("error: \(broken) : \(words)\nTest Case '\(broken)' failed")
          ended.append(Result(name: broken, failures: [words]))
        }
        all += ended
        let gone = Set(ended.map(\.name))
        left.removeAll { gone.contains($0) }
      }
    } catch {
      print("error: \(error)")
      return 1
    }
    let failed = all.filter { $0.failures?.isEmpty == false }, skipped = all.filter { $0.skipped == true }.count
    print("\nExecuted \(all.count) UI test\(all.count == 1 ? "" : "s"), with \(failed.count) failed" + (skipped > 0 ? " and \(skipped) skipped" : "") + String(format: ", in %.1f seconds", Date().timeIntervalSince(start)))
    for test in failed { print("  Failed: \(test.name): \(test.failures![0].split(separator: "\n").first ?? "")") }
    fflush(stdout)
    return failed.isEmpty ? 0 : 1
  }

  private static func runSome(_ tests: [XCTestCaseEntry], _ list: String, _ results: String) -> Int32 {
    let names = Set(((try? String(contentsOfFile: list, encoding: .utf8)) ?? "").split(separator: "\n").map(String.init))
    let chosen: [XCTestCaseEntry] = tests.compactMap { entry in
      let some = entry.allTests.filter { names.contains("\(entry.testCaseClass).\($0.0)") }
      return some.isEmpty ? nil : (testCaseClass: entry.testCaseClass, allTests: some)
    }
    return XCTMain(chosen, arguments: [CommandLine.arguments[0]], observers: [Reporter(results)]) as Int32
  }

  private final class Reporter: NSObject, XCTestObservation {
    private let file: FileHandle?
    private var failures: [String] = [], isSkipped = false
    init(_ path: String) { file = FileHandle(forWritingAtPath: path); super.init() }
    private func write(_ result: Result) { if let data = try? JSONEncoder().encode(result) { file?.write(data + [10]) } }
    private func say(_ text: String) { print(text); fflush(stdout) }

    func testCaseWillStart(_ test: XCTestCase) { (failures, isSkipped) = ([], false); write(Result(name: test.name)); say("Test Case '\(test.name)' started") }
    func testCase(_ test: XCTestCase, didFailWithDescription words: String, inFile file: String?, atLine line: Int) {
      failures.append(words)
      say((file.map { $0.hasPrefix("<") ? "" : "\($0):\(line): " } ?? "") + "error: \(test.name) : \(words)")
    }
    func testCaseDidFinish(_ test: XCTestCase) {
      let seconds = test.testRun?.totalDuration ?? 0, skipped = test.testRun?.hasBeenSkipped ?? false
      write(Result(name: test.name, failures: failures, skipped: skipped, seconds: seconds))
      say("Test Case '\(test.name)' \(skipped ? "skipped" : failures.isEmpty ? "passed" : "failed") (\(String(format: "%.3f", seconds)) seconds)")
    }
  }
}
