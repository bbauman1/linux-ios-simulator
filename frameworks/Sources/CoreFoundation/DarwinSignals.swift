import Dispatch
import Foundation
import Glibc

/// Takes the Darwin center's notifications to other programs with the same home folder, as an app and its widgets have.
/// Each program that listens has a socket in a folder there, named after its process.
final class DarwinSignals: @unchecked Sendable {
  static let shared = DarwinSignals()
  private let folder: Int32  // -1 outside of tapsim, where the home folder is the user's own
  private let own = String(getpid())
  /// SOCK_DGRAM | SOCK_CLOEXEC | SOCK_NONBLOCK. The names have another type with the compiler for Objective-C.
  private static let kind: Int32 = 2 | 0o2000000 | 0o4000
  private let lock = NSLock()
  private var source: (any DispatchSourceRead)?, listeners: [String: @Sendable (String) -> Void] = [:]

  private init() {
    let home = getenv("CFFIXED_USER_HOME").map { String(cString: $0) } ?? NSHomeDirectory()
    guard access(home + "/.simbuild-container", F_OK) == 0 else { folder = -1; return }
    mkdir(home + "/.simbuild-signals", 0o700)
    folder = open(home + "/.simbuild-signals", O_RDONLY | O_DIRECTORY | O_CLOEXEC)
  }
  /// A socket's address holds 107 characters, and home folders can be longer. This way leads there with a few.
  private func address(_ name: String) -> sockaddr_un {
    var it = sockaddr_un(); it.sun_family = sa_family_t(AF_UNIX)
    withUnsafeMutableBytes(of: &it.sun_path) { $0.copyBytes(from: "/proc/self/fd/\(folder)/\(name)".utf8.prefix($0.count - 1)) }
    return it
  }
  private func with<R>(_ name: String, _ body: (UnsafePointer<sockaddr>, socklen_t) -> R) -> R {
    withUnsafePointer(to: address(name)) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { body($0, socklen_t(MemoryLayout<sockaddr_un>.size)) } }
  }
  /// Each part of the system that wants to hear them listens once, under a name of its own.
  func listen(_ part: String, _ heard: @escaping @Sendable (String) -> Void) {
    lock.lock(); defer { lock.unlock() }
    guard folder >= 0 else { return }
    if listeners[part] == nil { listeners[part] = heard }
    guard source == nil else { return }
    let it = socket(AF_UNIX, Self.kind, 0)
    guard it >= 0 else { return }
    unlinkat(folder, own, 0)
    guard with(own, { bind(it, $0, $1) }) == 0 else { close(it); return }
    let new = DispatchSource.makeReadSource(fileDescriptor: it, queue: DispatchQueue(label: "sim.signals"))
    new.setEventHandler {
      var bytes = [UInt8](repeating: 0, count: 4096)
      while case let n = recv(it, &bytes, bytes.count, 0), n > 0 { DarwinSignals.shared.tell(String(decoding: bytes[..<n], as: UTF8.self)) }
    }
    new.resume(); source = new
    atexit { DarwinSignals.shared.leave() }
  }
  private func tell(_ name: String) { for heard in lock.withLock({ Array(listeners.values) }) { heard(name) } }
  private func leave() { unlinkat(folder, own, 0) }
  func send(_ name: String) {
    guard folder >= 0, let list = fdopendir(openat(folder, ".", O_RDONLY | O_DIRECTORY | O_CLOEXEC)) else { return }
    var others: [String] = []
    while let entry = readdir(list) {
      let file = withUnsafePointer(to: &entry.pointee.d_name) { $0.withMemoryRebound(to: CChar.self, capacity: 256) { String(cString: $0) } }
      if !file.hasPrefix("."), file != own { others.append(file) }
    }
    closedir(list)
    guard !others.isEmpty else { return }
    let it = socket(AF_UNIX, Self.kind, 0)
    guard it >= 0 else { return }
    defer { close(it) }
    let bytes = Array(name.utf8)
    // A program that was killed leaves its socket behind.
    for other in others where with(other, { sendto(it, bytes, bytes.count, Int32(MSG_NOSIGNAL), $0, $1) }) < 0 && errno == ECONNREFUSED { unlinkat(folder, other, 0) }
  }
}
#if SIM_OBJC_RUNTIME
// notify.h, for Objective-C and Swift alike, calls these two to reach Core Foundation's observers and other programs.
@_cdecl("sim_notify_send") public func _simNotifySend(_ name: UnsafePointer<CChar>) {
  CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), CFNotificationName(rawValue: String(cString: name) as NSString), nil, nil, true)
}
@_cdecl("sim_notify_listen") public func _simNotifyListen(_ heard: @escaping @convention(c) (UnsafePointer<CChar>) -> Void) {
  DarwinSignals.shared.listen("notify") { $0.withCString { heard($0) } }
}
#endif
