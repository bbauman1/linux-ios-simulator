import Foundation

/// The line to the viewer, which starts apps for UI tests and passes touches on. See viewer/src/uitest.ts.
final class Driver: @unchecked Sendable {
  static let shared = Driver()
  struct Refusal: Error, CustomStringConvertible { let description: String }

  private let lock = NSRecursiveLock()
  private var socketNumber: Int32 = -1, rest = [UInt8]()

  private func connect() throws {
    if socketNumber >= 0 { return }
    guard let path = ProcessInfo.processInfo.environment["SIMVIEW_DRIVER"], !path.isEmpty else {
      throw Refusal(description: "UI tests need a simulator to run in. Start them with: tapsim test <app folder>")
    }
    let number = socket(AF_UNIX, Int32(SOCK_STREAM.rawValue), 0)
    var address = sockaddr_un()
    address.sun_family = sa_family_t(AF_UNIX)
    let fits = withUnsafeMutableBytes(of: &address.sun_path) { room in
      let bytes = Array(path.utf8)
      if bytes.count < room.count { room.copyBytes(from: bytes) }
      return bytes.count < room.count
    }
    let result = withUnsafePointer(to: &address) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { Glibc.connect(number, $0, socklen_t(MemoryLayout<sockaddr_un>.size)) } }
    guard fits, result == 0 else { close(number); throw Refusal(description: "The simulator does not answer at \(path)") }
    socketNumber = number
  }

  /// Asks for one thing and waits for the answer.
  @discardableResult func ask(_ name: String, _ fields: [String: Any] = [:]) throws -> Any? {
    try lock.withLock {
      try connect()
      var message = fields
      message["do"] = name
      var data = Array(try JSONSerialization.data(withJSONObject: message))
      data.append(10)
      var sent = 0
      while sent < data.count {
        let n = data[sent...].withUnsafeBytes { send(socketNumber, $0.baseAddress, $0.count, Int32(MSG_NOSIGNAL)) }
        if n < 0, errno == EINTR { continue }
        guard n > 0 else { throw Refusal(description: "The simulator has ended") }
        sent += n
      }
      let line = try readLine()
      guard let reply = try JSONSerialization.jsonObject(with: Data(line)) as? [String: Any] else { throw Refusal(description: "The simulator gave no answer") }
      if let error = reply["error"] as? String { throw Refusal(description: error) }
      let ok = reply["ok"]
      return ok is NSNull ? nil : ok
    }
  }
  private func readLine() throws -> [UInt8] {
    var line = rest, searched = 0
    var buffer = [UInt8](repeating: 0, count: 1 << 16)
    while true {
      if let end = line[searched...].firstIndex(of: 10) { rest = Array(line[(end + 1)...]); return Array(line[..<end]) }
      searched = line.count
      let n = recv(socketNumber, &buffer, buffer.count, 0)
      if n < 0, errno == EINTR { continue }
      guard n > 0 else { throw Refusal(description: "The simulator has ended") }
      line += buffer[..<n]
    }
  }
}

/// What simbuild says about the apps that tests may start. SIMBUILD_TEST_APPS names the file.
struct TestApps: Decodable {
  struct App: Decodable { var name: String, bundleIdentifier: String, command: [String], environment: [String: String] }
  /// The bundle identifier of the app that the tests are for.
  var target: String?
  var apps: [App]
  static let shared: TestApps = {
    guard let path = ProcessInfo.processInfo.environment["SIMBUILD_TEST_APPS"], let data = FileManager.default.contents(atPath: path) else { return TestApps(apps: []) }
    return (try? JSONDecoder().decode(TestApps.self, from: data)) ?? TestApps(apps: [])
  }()
}

/// Prints what a test does, as Xcode does.
enum Activities {
  nonisolated(unsafe) static var start = Date(), depth = 0
  static func log(_ text: String) {
    let time = String(format: "%.2f", Date().timeIntervalSince(start))
    print("    t = \(String(repeating: " ", count: max(0, 8 - time.count)))\(time)s \(String(repeating: "    ", count: depth))\(text)")
    fflush(stdout)
  }
}
