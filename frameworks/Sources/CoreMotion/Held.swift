import Dispatch
import Foundation
#if canImport(Glibc)
import Glibc
#endif

// How the phone is held, for the sensors. Apple's simulator has none, and neither does this one unless it is asked for:
//   SIM_MOTION=0.5,-0.8,-0.3   which way is down, seen from the phone: x to its right, y to its top, z out of the screen
//   SIM_MOTION=/path/to/file   the same three numbers in a file, which is read again when it changes, so an app can be tilted while it runs
// With a camera from SIM_CAMERA there are sensors too, since camera apps ask them which way is up. The phone is then held upright, or sideways
// after `tapsim rotate`.
final class Held: @unchecked Sendable {
  static let shared: Held? = {
    let env = ProcessInfo.processInfo.environment, how = env["SIM_MOTION"] ?? ""
    if ["none", "off"].contains(how) { return nil }
    if !how.isEmpty { return Held(how) }
    guard let film = env["SIM_CAMERA"], !["", "allow", "deny"].contains(film) else { return nil }
    return Held("")
  }()
  typealias V = SIMD3<Double>
  private let how: String, lock = NSLock(), fixed: V?
  private var changed: timespec?, read = V(0, -1, 0), from = V(0, -1, 0), to = V(0, -1, 0), began = -1.0
  private let sideways = dlsym(nil, "SIMHeldSideways").map { unsafeBitCast($0, to: (@convention(c) () -> Int8).self) }
  private let turning = 0.25  // seconds that a hand takes for a new position

  init(_ how: String) { self.how = how; fixed = Self.parse(how); from = target(); to = from }

  static func parse(_ s: String) -> V? {
    let n = s.split { ", \t\n".contains($0) }.compactMap { Double($0) }
    guard n.count == 3 else { return nil }
    let v = V(n[0], n[1], n[2]), l = (v * v).sum().squareRoot()
    return l > 0 && l.isFinite ? v / l : nil
  }
  private func target() -> V {
    if let fixed { return fixed }
    if how.isEmpty { return sideways?() ?? 0 != 0 ? V(-1, 0, 0) : V(0, -1, 0) }
    var s = stat()
    if stat(how, &s) == 0, changed.map({ $0.tv_sec != s.st_mtim.tv_sec || $0.tv_nsec != s.st_mtim.tv_nsec }) ?? true, let text = try? String(contentsOfFile: how, encoding: .utf8), let v = Self.parse(text) { changed = s.st_mtim; read = v }
    return read
  }
  /// Which way is down now, and how fast the phone turns, in radians a second around its own axes.
  func now() -> (time: Double, gravity: V, turn: V) {
    lock.lock(); defer { lock.unlock() }
    let time = ProcessInfo.processInfo.systemUptime, new = target()
    if new != to { from = at(time).0; to = new; began = time }
    let (g, turn) = at(time)
    return (time, g, turn)
  }
  private func at(_ time: Double) -> (V, V) {
    let t = (time - began) / turning
    guard began >= 0, t < 1 else { return (to, V()) }
    var axis = V(from.y * to.z - from.z * to.y, from.z * to.x - from.x * to.z, from.x * to.y - from.y * to.x)
    let sine = (axis * axis).sum().squareRoot(), cosine = (from * to).sum(), angle = atan2(sine, cosine)
    if angle < 1e-9 { return (to, V()) }
    if sine < 1e-9 { axis = abs(from.z) < 0.9 ? V(from.y, -from.x, 0) : V(0, from.z, -from.y); axis /= (axis * axis).sum().squareRoot() } else { axis /= sine }
    let a = angle * t, cross = V(axis.y * from.z - axis.z * from.y, axis.z * from.x - axis.x * from.z, axis.x * from.y - axis.y * from.x)
    // Down moves the other way than the phone turns.
    return (from * cos(a) + cross * sin(a), -axis * (angle / turning))
  }
}

/// One kind of update: hands out values at an interval until it is stopped, and never more than the queue can take.
final class Beat: @unchecked Sendable {
  private var timer: (any DispatchSourceTimer)?
  private let lock = NSLock()
  private var waiting = false, run = 0  // which start this is, so that what an earlier one left in the queue is dropped
  var active: Bool { lock.lock(); defer { lock.unlock() }; return timer != nil }
  func start(_ queue: OperationQueue?, every interval: Double, _ body: @escaping () -> Void) {
    guard Held.shared != nil else { return }
    stop()
    let t = DispatchSource.makeTimerSource(queue: .global(qos: .userInteractive)), step = max(0.01, interval)
    nonisolated(unsafe) let body = body
    lock.lock(); timer = t; waiting = false; let mine = run; lock.unlock()
    if let queue {
      t.setEventHandler { [weak self] in
        guard let self, self.pass(mine, from: false) else { return }
        queue.addOperation { if self.pass(mine, from: true) { body() } }
      }
      t.schedule(deadline: .now() + min(step, 0.02),  // the first one comes at once, however long the interval
                  repeating: step, leeway: .milliseconds(1))
    }
    t.resume()
  }
  /// Whether this start still counts and is where it is thought to be: waiting in the queue, or not.
  private func pass(_ mine: Int, from: Bool) -> Bool { lock.lock(); defer { lock.unlock() }; guard run == mine, waiting == from else { return false }; waiting = !from; return true }
  func stop() { lock.lock(); let old = timer; timer = nil; run += 1; lock.unlock(); old?.cancel() }
  deinit { timer?.cancel() }
}
