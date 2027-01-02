import CoreMotion
import Foundation

// Sensors that SIM_MOTION stands in for: a fixed position, a file that changes, attitude and turning.
@main struct MotionTests {
  static func main() {
    let file = NSTemporaryDirectory() + "motion-\(getpid()).txt"
    try! "0 0 -1".write(toFile: file, atomically: true, encoding: .utf8)
    setenv("SIM_MOTION", file, 1)
    defer { try? FileManager.default.removeItem(atPath: file) }
    let m = CMMotionManager(), queue = OperationQueue(); queue.maxConcurrentOperationCount = 1
    func near(_ a: Double, _ b: Double) -> Bool { abs(a - b) < 1e-6 }
    check(m.isAccelerometerAvailable && m.isGyroAvailable && m.isDeviceMotionAvailable && !m.isMagnetometerAvailable, "sensors")
    check(m.accelerometerData == nil && !m.isAccelerometerActive, "nothing before it is started")
    m.startDeviceMotionUpdates(); m.startAccelerometerUpdates()
    let flat = m.deviceMotion!
    check(m.isDeviceMotionActive && near(m.accelerometerData!.acceleration.z, -1), "flat on a table")
    check(near(flat.attitude.pitch, 0) && near(flat.attitude.roll, 0) && near(flat.attitude.yaw, 0) && near(flat.attitude.quaternion.w, 1), "attitude of a flat phone")
    check(near(flat.attitude.rotationMatrix.m11, 1) && CMRotationMatrix().m11 == 0 && CMQuaternion().w == 0 && flat.magneticField.accuracy == .uncalibrated, "structures without values are zero")

    nonisolated(unsafe) var seen: [CMDeviceMotion] = []
    let lock = NSLock()
    m.stopDeviceMotionUpdates(); check(m.deviceMotion == nil, "stopped")
    m.deviceMotionUpdateInterval = 0.02
    m.startDeviceMotionUpdates(to: queue) { d, e in lock.withLock { if let d, e == nil { seen.append(d) } } }
    Thread.sleep(forTimeInterval: 0.1)
    try! "0, -1, 0".write(toFile: file, atomically: true, encoding: .utf8)
    Thread.sleep(forTimeInterval: 0.6)
    m.stopDeviceMotionUpdates()
    queue.waitUntilAllOperationsAreFinished()
    let all = lock.withLock { seen }, last = all.last!, turning = all.filter { $0.rotationRate.x != 0 }
    check(all.count > 10, "updates: \(all.count)")
    check(near(last.gravity.y, -1) && near(last.attitude.pitch, .pi / 2), "raised upright: \(last.gravity)")
    // The top edge comes up: around the axis to the right, that is a positive turn.
    check(!turning.isEmpty && turning.allSatisfy { $0.rotationRate.x > 0 && near($0.rotationRate.y, 0) }, "turning: \(turning.count)")
    check(all.allSatisfy { let g = $0.gravity, r = $0.attitude.rotationMatrix; return near(g.x, -r.m13) && near(g.y, -r.m23) && near(g.z, -r.m33) }, "down is the frame's -z")
    check(zip(all, all.dropFirst()).allSatisfy { $0.timestamp < $1.timestamp }, "times go up")
    let count = all.count; Thread.sleep(forTimeInterval: 0.1); check(lock.withLock { seen.count } == count, "nothing after stopping")

    try! "0.5 -0.5 -0.7071067811865476".write(toFile: file, atomically: true, encoding: .utf8)
    m.startDeviceMotionUpdates(); _ = m.deviceMotion; Thread.sleep(forTimeInterval: 0.4)
    let a = m.deviceMotion!.attitude, copy = a.copy() as! CMAttitude
    check(near(a.pitch, .pi / 6) && near(a.roll, atan2(0.5, 0.7071067811865476)) && near(a.yaw, 0), "pitch and roll: \(a.pitch) \(a.roll)")
    copy.multiply(byInverseOf: a); check(near(copy.pitch, 0) && near(copy.roll, 0) && near(copy.quaternion.w, 1) && !near(a.pitch, 0), "against itself")
    let b = a.copy() as! CMAttitude; b.multiply(byInverseOf: flat.attitude); check(near(b.pitch, a.pitch) && near(b.roll, a.roll), "against flat")

    // Motion & Fitness: with no screen that could ask, the answer is yes. Nothing is found all the same.
    check(CMMotionActivityManager.authorizationStatus() == .notDetermined && CMPedometer.authorizationStatus() == .notDetermined, "not asked yet")
    let answer = DispatchSemaphore(value: 0); nonisolated(unsafe) var code = 0
    CMMotionActivityManager().queryActivityStarting(from: Date(), to: Date(), to: queue) { _, error in code = (error as NSError?)?.code ?? 0; answer.signal() }
    check(answer.wait(timeout: .now() + 5) == .success && code == Int(CMErrorNotAvailable.rawValue), "no activities, and not refused")
    check(CMMotionActivityManager.authorizationStatus() == .authorized && CMPedometer.authorizationStatus() == .authorized, "allowed for all of them")
    finish("motion")
  }
}
