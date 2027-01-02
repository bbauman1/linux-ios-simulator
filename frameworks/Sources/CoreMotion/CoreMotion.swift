@_exported import Foundation
import FoundationAdditions

// As in Apple's simulator, there are no motion sensors: everything says that it is not available, and nothing is ever delivered. SIM_MOTION
// gives an app an accelerometer, a gyroscope and device motion: see Held.swift. Steps, activities, height and the compass stay missing.

public let CMErrorDomain = "CMErrorDomain"
public struct CMError: RawRepresentable, Error, Hashable, Sendable { public let rawValue: UInt32; public init(_ value: UInt32) { rawValue = value }; public init(rawValue: UInt32) { self.rawValue = rawValue } }
public let CMErrorUnknown = CMError(103), CMErrorDeviceRequiresMovement = CMError(101), CMErrorNotAvailable = CMError(109), CMErrorNotAuthorized = CMError(105), CMErrorMotionActivityNotAvailable = CMError(104), CMErrorMotionActivityNotAuthorized = CMError(105)
private func missing() -> NSError { NSError(domain: CMErrorDomain, code: Int(CMErrorNotAvailable.rawValue)) }

public struct CMAcceleration: Sendable { public var x, y, z: Double; public init() { x = 0; y = 0; z = 0 }; public init(x: Double, y: Double, z: Double) { self.x = x; self.y = y; self.z = z } }
public struct CMRotationRate: Sendable { public var x, y, z: Double; public init() { x = 0; y = 0; z = 0 }; public init(x: Double, y: Double, z: Double) { self.x = x; self.y = y; self.z = z } }
public struct CMMagneticField: Sendable { public var x, y, z: Double; public init() { x = 0; y = 0; z = 0 }; public init(x: Double, y: Double, z: Double) { self.x = x; self.y = y; self.z = z } }
// Without values they are all zero, as structures of C are.
public struct CMQuaternion: Sendable { public var x, y, z, w: Double; public init() { x = 0; y = 0; z = 0; w = 0 }; public init(x: Double, y: Double, z: Double, w: Double) { self.x = x; self.y = y; self.z = z; self.w = w } }
public struct CMRotationMatrix: Sendable {
  public var m11, m12, m13, m21, m22, m23, m31, m32, m33: Double
  public init() { self.init(m11: 0, m12: 0, m13: 0, m21: 0, m22: 0, m23: 0, m31: 0, m32: 0, m33: 0) }
  public init(m11: Double, m12: Double, m13: Double, m21: Double, m22: Double, m23: Double, m31: Double, m32: Double, m33: Double) { self.m11 = m11; self.m12 = m12; self.m13 = m13; self.m21 = m21; self.m22 = m22; self.m23 = m23; self.m31 = m31; self.m32 = m32; self.m33 = m33 }
}
public enum CMMagneticFieldCalibrationAccuracy: Int32, Sendable { case uncalibrated = -1, low, medium, high }
public struct CMCalibratedMagneticField: Sendable {
  public var field: CMMagneticField, accuracy: CMMagneticFieldCalibrationAccuracy
  public init() { self.init(field: .init(), accuracy: .low) }
  public init(field: CMMagneticField, accuracy: CMMagneticFieldCalibrationAccuracy) { self.field = field; self.accuracy = accuracy }
}
public struct CMAttitudeReferenceFrame: OptionSet, Sendable {
  public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let xArbitraryZVertical = Self(rawValue: 1), xArbitraryCorrectedZVertical = Self(rawValue: 2), xMagneticNorthZVertical = Self(rawValue: 4), xTrueNorthZVertical = Self(rawValue: 8)
}
public enum CMAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, authorized }

open class CMLogItem: NSObject { var time = 0.0; open var timestamp: TimeInterval { time } }
open class CMAccelerometerData: CMLogItem { var value = CMAcceleration(); open var acceleration: CMAcceleration { value } }
open class CMGyroData: CMLogItem { var value = CMRotationRate(); open var rotationRate: CMRotationRate { value } }
open class CMMagnetometerData: CMLogItem { open var magneticField: CMMagneticField { .init() } }
/// How the phone stands against a frame whose z axis points up. The quaternion takes the phone's axes to the frame's; the matrix goes the other way.
open class CMAttitude: NSObject, NSCopying {
  var q = CMQuaternion(x: 0, y: 0, z: 0, w: 1)
  private var turned: CMRotationMatrix { rotationMatrix }
  open var roll: Double { let m = turned; return atan2(-m.m13, m.m33) }
  open var pitch: Double { asin(max(-1, min(1, turned.m23))) }
  open var yaw: Double { let m = turned; return atan2(-m.m21, m.m22) }
  open var rotationMatrix: CMRotationMatrix {
    let (x, y, z, w) = (q.x, q.y, q.z, q.w)
    var m = CMRotationMatrix()
    m.m11 = 1 - 2 * (y * y + z * z); m.m21 = 2 * (x * y - z * w); m.m31 = 2 * (x * z + y * w)
    m.m12 = 2 * (x * y + z * w); m.m22 = 1 - 2 * (x * x + z * z); m.m32 = 2 * (y * z - x * w)
    m.m13 = 2 * (x * z - y * w); m.m23 = 2 * (y * z + x * w); m.m33 = 1 - 2 * (x * x + y * y)
    return m
  }
  open var quaternion: CMQuaternion { q }
  open func multiply(byInverseOf attitude: CMAttitude) {
    let a = attitude.quaternion, b = q, (x, y, z, w) = (-a.x, -a.y, -a.z, a.w)
    q = CMQuaternion(x: w * b.x + x * b.w + y * b.z - z * b.y, y: w * b.y - x * b.z + y * b.w + z * b.x, z: w * b.z + x * b.y - y * b.x + z * b.w, w: w * b.w - x * b.x - y * b.y - z * b.z)
  }
  open func copy(with zone: NSZone? = nil) -> Any { let c = CMAttitude(); c.q = q; return c }
  /// The phone's pitch and roll follow from where down is. Nothing tells its yaw, which stays 0.
  static func of(_ g: SIMD3<Double>) -> CMAttitude {
    let pitch = asin(max(-1, min(1, -g.y))) / 2, roll = (g.x * g.x + g.z * g.z < 1e-12 ? 0 : atan2(g.x, -g.z)) / 2, a = CMAttitude()
    a.q = CMQuaternion(x: sin(pitch) * cos(roll), y: cos(pitch) * sin(roll), z: sin(pitch) * sin(roll), w: cos(pitch) * cos(roll))
    return a
  }
}
open class CMDeviceMotion: CMLogItem {
  public enum SensorLocation: Int, Sendable { case `default`, headphoneLeft, headphoneRight }
  var down = SIMD3<Double>(0, 0, -1), rate = CMRotationRate(); private lazy var stands = CMAttitude.of(down)
  open var attitude: CMAttitude { stands }; open var rotationRate: CMRotationRate { rate }; open var gravity: CMAcceleration { .init(x: down.x, y: down.y, z: down.z) }
  open var userAcceleration: CMAcceleration { .init() }; open var magneticField: CMCalibratedMagneticField { .init(field: .init(), accuracy: .uncalibrated) }; open var heading: Double { -1 }; open var sensorLocation: SensorLocation { .default }
}
public typealias CMAccelerometerHandler = (CMAccelerometerData?, (any Error)?) -> Void
public typealias CMGyroHandler = (CMGyroData?, (any Error)?) -> Void
public typealias CMDeviceMotionHandler = (CMDeviceMotion?, (any Error)?) -> Void
public typealias CMMagnetometerHandler = (CMMagnetometerData?, (any Error)?) -> Void

open class CMMotionManager: NSObject, @unchecked Sendable {
  open var accelerometerUpdateInterval = 0.01, gyroUpdateInterval = 0.01, magnetometerUpdateInterval = 0.01, deviceMotionUpdateInterval = 0.01, showsDeviceMovementDisplay = false
  private let shake = Beat(), spin = Beat(), motion = Beat()
  open var isAccelerometerAvailable: Bool { Held.shared != nil }; open var isGyroAvailable: Bool { Held.shared != nil }; open var isMagnetometerAvailable: Bool { false }; open var isDeviceMotionAvailable: Bool { Held.shared != nil }
  open var isAccelerometerActive: Bool { shake.active }; open var isGyroActive: Bool { spin.active }; open var isMagnetometerActive: Bool { false }; open var isDeviceMotionActive: Bool { motion.active }
  open var accelerometerData: CMAccelerometerData? {
    guard shake.active, let now = Held.shared?.now() else { return nil }
    let d = CMAccelerometerData(); d.time = now.time; d.value = .init(x: now.gravity.x, y: now.gravity.y, z: now.gravity.z); return d
  }
  open var gyroData: CMGyroData? {
    guard spin.active, let now = Held.shared?.now() else { return nil }
    let d = CMGyroData(); d.time = now.time; d.value = .init(x: now.turn.x, y: now.turn.y, z: now.turn.z); return d
  }
  open var magnetometerData: CMMagnetometerData? { nil }
  open var deviceMotion: CMDeviceMotion? {
    guard motion.active, let now = Held.shared?.now() else { return nil }
    let d = CMDeviceMotion(); d.time = now.time; d.down = now.gravity; d.rate = .init(x: now.turn.x, y: now.turn.y, z: now.turn.z); return d
  }
  open var attitudeReferenceFrame: CMAttitudeReferenceFrame { .xArbitraryZVertical }
  open class func availableAttitudeReferenceFrames() -> CMAttitudeReferenceFrame { Held.shared == nil ? [] : [.xArbitraryZVertical, .xArbitraryCorrectedZVertical] }
  public override init() { super.init() }
  open func startAccelerometerUpdates() { shake.start(nil, every: 1) {} }; open func stopAccelerometerUpdates() { shake.stop() }
  @preconcurrency open func startAccelerometerUpdates(to queue: OperationQueue, withHandler handler: @escaping CMAccelerometerHandler) { shake.start(queue, every: accelerometerUpdateInterval) { [weak self] in if let d = self?.accelerometerData { handler(d, nil) } } }
  open func startGyroUpdates() { spin.start(nil, every: 1) {} }; open func stopGyroUpdates() { spin.stop() }
  @preconcurrency open func startGyroUpdates(to queue: OperationQueue, withHandler handler: @escaping CMGyroHandler) { spin.start(queue, every: gyroUpdateInterval) { [weak self] in if let d = self?.gyroData { handler(d, nil) } } }
  open func startMagnetometerUpdates() {}; @preconcurrency open func startMagnetometerUpdates(to queue: OperationQueue, withHandler handler: @escaping CMMagnetometerHandler) {}; open func stopMagnetometerUpdates() {}
  open func startDeviceMotionUpdates() { motion.start(nil, every: 1) {} }; open func stopDeviceMotionUpdates() { motion.stop() }
  @preconcurrency open func startDeviceMotionUpdates(to queue: OperationQueue, withHandler handler: @escaping CMDeviceMotionHandler) { motion.start(queue, every: deviceMotionUpdateInterval) { [weak self] in if let d = self?.deviceMotion { handler(d, nil) } } }
  open func startDeviceMotionUpdates(using frame: CMAttitudeReferenceFrame) { startDeviceMotionUpdates() }
  @preconcurrency open func startDeviceMotionUpdates(using frame: CMAttitudeReferenceFrame, to queue: OperationQueue, withHandler handler: @escaping CMDeviceMotionHandler) { startDeviceMotionUpdates(to: queue, withHandler: handler) }
}

/// Motion & Fitness: one permission for steps, activities and heights, asked for when an app first looks for one of them. There is nothing to
/// find here, but an app that waits for the user's answer gets it. iOS keeps the answer until the app is removed.
enum MotionAccess {
  private static let key = "simulator.MotionAllowed"
  static var status: CMAuthorizationStatus { (UserDefaults.standard.object(forKey: key) as? Bool).map { $0 ? .authorized : .denied } ?? .notDetermined }
  static func ask(_ done: @escaping @Sendable () -> Void) {
    guard status == .notDetermined else { return done() }
    simulatorAsk(forAccessTo: "motion", purposes: ["NSMotionUsageDescription"], title: "“\(simulatorAppName)” Would Like to Access Your Motion & Fitness Activity") { UserDefaults.standard.set($0, forKey: key); done() }
  }
  static var problem: NSError { status == .denied ? NSError(domain: CMErrorDomain, code: Int(CMErrorMotionActivityNotAuthorized.rawValue)) : missing() }
}

open class CMPedometerData: NSObject, @unchecked Sendable {
  open var startDate: Date { .distantPast }; open var endDate: Date { .distantPast }; open var numberOfSteps: NSNumber { 0 }
  open var distance: NSNumber? { nil }; open var floorsAscended: NSNumber? { nil }; open var floorsDescended: NSNumber? { nil }; open var currentPace: NSNumber? { nil }; open var currentCadence: NSNumber? { nil }; open var averageActivePace: NSNumber? { nil }
}
open class CMPedometer: NSObject, @unchecked Sendable {
  open class func isStepCountingAvailable() -> Bool { false }; open class func isDistanceAvailable() -> Bool { false }; open class func isFloorCountingAvailable() -> Bool { false }
  open class func isPaceAvailable() -> Bool { false }; open class func isCadenceAvailable() -> Bool { false }; open class func isPedometerEventTrackingAvailable() -> Bool { false }
  open class func authorizationStatus() -> CMAuthorizationStatus { MotionAccess.status }
  @preconcurrency open func queryPedometerData(from start: Date, to end: Date, withHandler handler: @escaping @Sendable (CMPedometerData?, (any Error)?) -> Void) { MotionAccess.ask { DispatchQueue.global().async { handler(nil, MotionAccess.problem) } } }
  @preconcurrency open func startUpdates(from start: Date, withHandler handler: @escaping @Sendable (CMPedometerData?, (any Error)?) -> Void) { MotionAccess.ask { DispatchQueue.global().async { handler(nil, MotionAccess.problem) } } }
  open func stopUpdates() {}
}
public enum CMMotionActivityConfidence: Int, Sendable { case low, medium, high }
open class CMMotionActivity: CMLogItem {
  open var confidence: CMMotionActivityConfidence { .low }; open var startDate: Date { .distantPast }
  open var unknown: Bool { true }; open var stationary: Bool { false }; open var walking: Bool { false }; open var running: Bool { false }; open var automotive: Bool { false }; open var cycling: Bool { false }
}
open class CMMotionActivityManager: NSObject {
  open class func isActivityAvailable() -> Bool { false }; open class func authorizationStatus() -> CMAuthorizationStatus { MotionAccess.status }
  @preconcurrency open func startActivityUpdates(to queue: OperationQueue, withHandler handler: @escaping (CMMotionActivity?) -> Void) { MotionAccess.ask {} }; open func stopActivityUpdates() {}
  @preconcurrency open func queryActivityStarting(from start: Date, to end: Date, to queue: OperationQueue, withHandler handler: @escaping ([CMMotionActivity]?, (any Error)?) -> Void) { nonisolated(unsafe) let handler = handler; MotionAccess.ask { queue.addOperation { handler(nil, MotionAccess.problem) } } }
}
open class CMAltitudeData: CMLogItem { open var relativeAltitude: NSNumber { 0 }; open var pressure: NSNumber { 0 } }
/// Height above the sea
open class CMAbsoluteAltitudeData: CMLogItem { open var altitude: Double { 0 }; open var accuracy: Double { 0 }; open var precision: Double { 0 } }
open class CMAltimeter: NSObject {
  open func startAbsoluteAltitudeUpdates(to queue: OperationQueue, withHandler handler: @escaping (CMAbsoluteAltitudeData?, (any Error)?) -> Void) {}; open func stopAbsoluteAltitudeUpdates() {}
  open class func isRelativeAltitudeAvailable() -> Bool { false }; open class func isAbsoluteAltitudeAvailable() -> Bool { false }; open class func authorizationStatus() -> CMAuthorizationStatus { MotionAccess.status }
  @preconcurrency open func startRelativeAltitudeUpdates(to queue: OperationQueue, withHandler handler: @escaping (CMAltitudeData?, (any Error)?) -> Void) {}; open func stopRelativeAltitudeUpdates() {}
}

public enum CMPedometerEventType: Int, Sendable { case pause, resume }
open class CMPedometerEvent: NSObject, @unchecked Sendable {
  public let date: Date, type: CMPedometerEventType
  init(date: Date, type: CMPedometerEventType) { self.date = date; self.type = type }
}
/// Only on Apple Watch. Packages name it all the same.
@available(iOS, unavailable) open class CMFallDetectionEvent: NSObject, @unchecked Sendable {
  public enum UserResolution: Int, Sendable { case confirmed, dismissed, rejected, unresponsive }
}
