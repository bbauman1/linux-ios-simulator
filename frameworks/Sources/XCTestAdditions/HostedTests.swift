import Foundation

/// Unit tests that run inside their app. simbuild's program holds the app and its tests. It starts itself a second time in the
/// simulator, where the app's own main function runs, and the tests follow once the app is on screen.
public enum XCTestHost {
  nonisolated(unsafe) private static var tests: (() -> Never)?
  private static let marker = "SIMBUILD_TESTS_INSIDE"
  private static let didStart = "\u{1}tests start\n"

  /// Whether this process is the app that the tests run in.
  public static var isInside: Bool { ProcessInfo.processInfo.environment[marker] != nil }

  /// Starts the app, which runs the tests and ends the process.
  public static func enter(app main: (Int32, UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>) -> Int32, tests: @escaping () -> Never) -> Never {
    let environment = ProcessInfo.processInfo.environment
    if let path = environment[marker] {
      let file = open(path, O_WRONLY | O_APPEND | O_CREAT, 0o600)
      if file >= 0 { dup2(file, 1); dup2(file, 2); close(file) }
      setvbuf(stdout, nil, Int32(_IOLBF), 0)
    }
    self.tests = tests
    typealias Start = @convention(c) (@convention(c) () -> Void) -> Void
    // UIKit and SwiftUI each have a main loop. The app runs one of them.
    for name in ["SIMWhenStarted", "SIMSwiftUIWhenStarted"] as [String] {
      if let f = dlsym(nil, name) { unsafeBitCast(f, to: Start.self)({ XCTestHost.begin() }) }
    }
    exit(main(CommandLine.argc, CommandLine.unsafeArgv))
  }

  private static func begin() {
    guard let tests else { return }
    self.tests = nil
    typealias Pump = @convention(c) () -> Bool
    let pumps = (["SIMPump", "SIMSwiftUIPump"] as [String]).compactMap { dlsym(nil, $0).map { unsafeBitCast($0, to: Pump.self) } }
    // The app goes on while a test waits.
    let timer = Timer(fire: Date(timeIntervalSinceNow: 1 / 60), interval: 1 / 60, repeats: true) { _ in for pump in pumps where pump() { break } }
    RunLoop.main.add(timer, forMode: .common)
    print(didStart, terminator: "")
    fflush(stdout)
    tests()
  }

  /// Runs this program in the simulator with these arguments, and shows what it prints. Nil if the app ended before its tests began.
  public static func run(_ arguments: [String]) -> Int32? {
    let output = FileManager.default.temporaryDirectory.appendingPathComponent("tests-\(getpid())-\(UInt32.random(in: 0 ... .max))")
    defer { try? FileManager.default.removeItem(at: output) }
    guard FileManager.default.createFile(atPath: output.path, contents: nil), let file = try? FileHandle(forReadingFrom: output),
          let program = try? FileManager.default.destinationOfSymbolicLink(atPath: "/proc/self/exe") else { return nil }
    var environment = ProcessInfo.processInfo.environment.filter { !$0.key.hasPrefix("SIMVIEW_") }
    environment[marker] = output.path
    environment["SWIFT_BACKTRACE"] = environment["SWIFT_BACKTRACE"] ?? "threads=crashed,registers=none,images=none"
    var problem: String?, before = Data(), hasStarted = false
    do { try Driver.shared.ask("launch", ["command": [program] + arguments, "environment": environment]) } catch {
      // Quick tests can be done before "launch" is answered, and that is an error for it. How the app ended is read below.
      let state = try? Driver.shared.ask("state", ["lines": 1]) as? [String: Any]
      if state?["status"] as? String != "exited" { problem = "\(error)" }
    }
    func show() {
      var new = file.availableData
      if !hasStarted {
        before += new
        guard let mark = before.range(of: Data(didStart.utf8)) else { return }
        hasStarted = true
        new = before[..<mark.lowerBound] + before[mark.upperBound...]
      }
      if !new.isEmpty { fflush(stdout); FileHandle.standardOutput.write(new) }
    }
    var end: String?
    let limit = Date() + 60
    while problem == nil, end == nil {
      show()
      usleep(20_000)
      do {
        let state = try Driver.shared.ask("state", ["lines": 1]) as? [String: Any]
        if let status = state?["status"] as? String, ["exited", "stopped"].contains(status) { end = state?["exit"] as? String ?? status }
      } catch { problem = "\(error)" }
      if !hasStarted, Date() > limit {
        problem = "Its main loop did not run within a minute."
        _ = try? Driver.shared.ask("terminate")
      }
    }
    show()
    guard hasStarted else {
      let words = String(decoding: before, as: UTF8.self).split(separator: "\n").prefix(20).map { "  \($0)\n" }.joined()
      print("The app did not start, so its tests run without it. \(end.map { "It \($0)." } ?? problem ?? "")\n\(words)")
      fflush(stdout)
      return nil
    }
    if let code = end?.split(separator: " ").last.flatMap({ Int32($0) }) { return code }
    print("error: The app \(end ?? "was lost: \(problem ?? "")") while its tests ran")
    fflush(stdout)
    return 1
  }
}
