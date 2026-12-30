@_exported import Foundation

// As in Apple's simulator, there are no motion sensors: everything says that it is not available, and nothing is ever delivered.

public let CMErrorDomain = "CMErrorDomain"
public struct CMError: RawRepresentable, Error, Hashable, Sendable { public let rawValue: UInt32; public init(_ value: UInt32) { rawValue = value }; public init(rawValue: UInt32) { self.rawValue = rawValue } }
public let CMErrorUnknown = CMError(103), CMErrorDeviceRequiresMovement = CMError(101), CMErrorNotAvailable = CMError(109), CMErrorNotAuthorized = CMError(105), CMErrorMotionActivityNotAvailable = CMError(104), CMErrorMotionActivityNotAuthorized = CMError(105)
private func missing() -> NSError { NSError(domain: CMErrorDomain, code: Int(CMErrorNotAvailable.rawValue)) }

public struct CMAcceleration: Sendable { public var x, y, z: Double; public init() { x = 0; y = 0; z = 0 }; public init(x: Double, y: Double, z: Double) { self.x = x; self.y = y; self.z = z } }
public struct CMRotationRate: Sendable { public var x, y, z: Double; public init() { x = 0; y = 0; z = 0 }; public init(x: Double, y: Double, z: Double) { self.x = x; self.y = y; self.z = z } }
public struct CMMagneticField: Sendable { public var x, y, z: Double; public init() { x = 0; y = 0; z = 0 }; public init(x: Double, y: Double, z: Double) { self.x = x; self.y = y; self.z = z } }
public struct CMQuaternion: Sendable { public var x, y, z, w: Double; public init() { x = 0; y = 0; z = 0; w = 1 }; public init(x: Double, y: Double, z: Double, w: Double) { self.x = x; self.y = y; self.z = z; self.w = w } }
public struct CMRotationMatrix: Sendable { public var m11 = 1.0, m12 = 0.0, m13 = 0.0, m21 = 0.0, m22 = 1.0, m23 = 0.0, m31 = 0.0, m32 = 0.0, m33 = 1.0; public init() {} }
public enum CMMagneticFieldCalibrationAccuracy: Int32, Sendable { case uncalibrated = -1, low, medium, high }
public struct CMCalibratedMagneticField: Sendable { public var field = CMMagneticField(), accuracy = CMMagneticFieldCalibrationAccuracy.uncalibrated; public init() {} }
public struct CMAttitudeReferenceFrame: OptionSet, Sendable {
  public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let xArbitraryZVertical = Self(rawValue: 1), xArbitraryCorrectedZVertical = Self(rawValue: 2), xMagneticNorthZVertical = Self(rawValue: 4), xTrueNorthZVertical = Self(rawValue: 8)
}
public enum CMAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, authorized }

open class CMLogItem: NSObject { open var timestamp: TimeInterval { 0 } }
open class CMAccelerometerData: CMLogItem { open var acceleration: CMAcceleration { .init() } }
open class CMGyroData: CMLogItem { open var rotationRate: CMRotationRate { .init() } }
open class CMMagnetometerData: CMLogItem { open var magneticField: CMMagneticField { .init() } }
open class CMAttitude: NSObject, NSCopying {
  open var roll: Double { 0 }; open var pitch: Double { 0 }; open var yaw: Double { 0 }
  open var rotationMatrix: CMRotationMatrix { .init() }; open var quaternion: CMQuaternion { .init() }
  open func multiply(byInverseOf attitude: CMAttitude) {}
  open func copy(with zone: NSZone? = nil) -> Any { CMAttitude() }
}
open class CMDeviceMotion: CMLogItem {
  public enum SensorLocation: Int, Sendable { case `default`, headphoneLeft, headphoneRight }
  open var attitude: CMAttitude { CMAttitude() }; open var rotationRate: CMRotationRate { .init() }; open var gravity: CMAcceleration { .init(x: 0, y: 0, z: -1) }
  open var userAcceleration: CMAcceleration { .init() }; open var magneticField: CMCalibratedMagneticField { .init() }; open var heading: Double { -1 }; open var sensorLocation: SensorLocation { .default }
}
public typealias CMAccelerometerHandler = (CMAccelerometerData?, (any Error)?) -> Void
public typealias CMGyroHandler = (CMGyroData?, (any Error)?) -> Void
public typealias CMDeviceMotionHandler = (CMDeviceMotion?, (any Error)?) -> Void
public typealias CMMagnetometerHandler = (CMMagnetometerData?, (any Error)?) -> Void

open class CMMotionManager: NSObject, @unchecked Sendable {
  open var accelerometerUpdateInterval = 0.01, gyroUpdateInterval = 0.01, magnetometerUpdateInterval = 0.01, deviceMotionUpdateInterval = 0.01, showsDeviceMovementDisplay = false
  open var isAccelerometerAvailable: Bool { false }; open var isGyroAvailable: Bool { false }; open var isMagnetometerAvailable: Bool { false }; open var isDeviceMotionAvailable: Bool { false }
  open var isAccelerometerActive: Bool { false }; open var isGyroActive: Bool { false }; open var isMagnetometerActive: Bool { false }; open var isDeviceMotionActive: Bool { false }
  open var accelerometerData: CMAccelerometerData? { nil }; open var gyroData: CMGyroData? { nil }; open var magnetometerData: CMMagnetometerData? { nil }; open var deviceMotion: CMDeviceMotion? { nil }
  open var attitudeReferenceFrame: CMAttitudeReferenceFrame { .xArbitraryZVertical }
  open class func availableAttitudeReferenceFrames() -> CMAttitudeReferenceFrame { [] }
  public override init() { super.init() }
  open func startAccelerometerUpdates() {}; open func startAccelerometerUpdates(to queue: OperationQueue, withHandler handler: @escaping CMAccelerometerHandler) {}; open func stopAccelerometerUpdates() {}
  open func startGyroUpdates() {}; open func startGyroUpdates(to queue: OperationQueue, withHandler handler: @escaping CMGyroHandler) {}; open func stopGyroUpdates() {}
  open func startMagnetometerUpdates() {}; open func startMagnetometerUpdates(to queue: OperationQueue, withHandler handler: @escaping CMMagnetometerHandler) {}; open func stopMagnetometerUpdates() {}
  open func startDeviceMotionUpdates() {}; open func startDeviceMotionUpdates(to queue: OperationQueue, withHandler handler: @escaping CMDeviceMotionHandler) {}
  open func startDeviceMotionUpdates(using frame: CMAttitudeReferenceFrame) {}; open func startDeviceMotionUpdates(using frame: CMAttitudeReferenceFrame, to queue: OperationQueue, withHandler handler: @escaping CMDeviceMotionHandler) {}; open func stopDeviceMotionUpdates() {}
}

open class CMPedometerData: NSObject, @unchecked Sendable {
  open var startDate: Date { .distantPast }; open var endDate: Date { .distantPast }; open var numberOfSteps: NSNumber { 0 }
  open var distance: NSNumber? { nil }; open var floorsAscended: NSNumber? { nil }; open var floorsDescended: NSNumber? { nil }; open var currentPace: NSNumber? { nil }; open var currentCadence: NSNumber? { nil }; open var averageActivePace: NSNumber? { nil }
}
open class CMPedometer: NSObject, @unchecked Sendable {
  open class func isStepCountingAvailable() -> Bool { false }; open class func isDistanceAvailable() -> Bool { false }; open class func isFloorCountingAvailable() -> Bool { false }
  open class func isPaceAvailable() -> Bool { false }; open class func isCadenceAvailable() -> Bool { false }; open class func isPedometerEventTrackingAvailable() -> Bool { false }
  open class func authorizationStatus() -> CMAuthorizationStatus { .notDetermined }
  open func queryPedometerData(from start: Date, to end: Date, withHandler handler: @escaping @Sendable (CMPedometerData?, (any Error)?) -> Void) { DispatchQueue.global().async { handler(nil, missing()) } }
  open func startUpdates(from start: Date, withHandler handler: @escaping @Sendable (CMPedometerData?, (any Error)?) -> Void) { DispatchQueue.global().async { handler(nil, missing()) } }
  open func stopUpdates() {}
  open func startEventUpdates(handler: @escaping @Sendable (CMPedometerEvent?, (any Error)?) -> Void) { DispatchQueue.global().async { handler(nil, missing()) } }
  open func stopEventUpdates() {}
}
public enum CMPedometerEventType: Int, Sendable { case pause, resume }
open class CMPedometerEvent: NSObject, @unchecked Sendable { open var date: Date { .distantPast }; open var type: CMPedometerEventType { .pause } }
/// Only for watches, but packages name it in extensions that are unavailable elsewhere.
open class CMFallDetectionEvent: NSObject, @unchecked Sendable {
  public enum UserResolution: Int, Sendable { case confirmed, dismissed, rejected, unresponsive }
  open var date: Date { .distantPast }; open var resolution: UserResolution { .unresponsive }
}
public enum CMMotionActivityConfidence: Int, Sendable { case low, medium, high }
open class CMMotionActivity: CMLogItem {
  open var confidence: CMMotionActivityConfidence { .low }; open var startDate: Date { .distantPast }
  open var unknown: Bool { true }; open var stationary: Bool { false }; open var walking: Bool { false }; open var running: Bool { false }; open var automotive: Bool { false }; open var cycling: Bool { false }
}
open class CMMotionActivityManager: NSObject {
  open class func isActivityAvailable() -> Bool { false }; open class func authorizationStatus() -> CMAuthorizationStatus { .notDetermined }
  open func startActivityUpdates(to queue: OperationQueue, withHandler handler: @escaping (CMMotionActivity?) -> Void) {}; open func stopActivityUpdates() {}
  open func queryActivityStarting(from start: Date, to end: Date, to queue: OperationQueue, withHandler handler: @escaping ([CMMotionActivity]?, (any Error)?) -> Void) { nonisolated(unsafe) let handler = handler; queue.addOperation { handler(nil, missing()) } }
}
open class CMAltitudeData: CMLogItem { open var relativeAltitude: NSNumber { 0 }; open var pressure: NSNumber { 0 } }
open class CMAltimeter: NSObject {
  open class func isRelativeAltitudeAvailable() -> Bool { false }; open class func isAbsoluteAltitudeAvailable() -> Bool { false }; open class func authorizationStatus() -> CMAuthorizationStatus { .notDetermined }
  open func startRelativeAltitudeUpdates(to queue: OperationQueue, withHandler handler: @escaping (CMAltitudeData?, (any Error)?) -> Void) {}; open func stopRelativeAltitudeUpdates() {}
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
