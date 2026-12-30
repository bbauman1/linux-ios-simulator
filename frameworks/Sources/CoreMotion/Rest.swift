// Names of CoreMotion that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreMotion: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CoreMotion: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension CMMotionManager {
  public static var authorizationStatus: CMAuthorizationStatus { .notDetermined }
}
public protocol CMBodyIdentifiable {
}
extension CMError {
}
extension CMCalibratedMagneticField {
  public init(field: CMMagneticField, accuracy: CMMagneticFieldCalibrationAccuracy) { self.field = field; self.accuracy = accuracy }
}
extension CMAttitude {
}
extension CMRotationMatrix {
  public init(m11: Double, m12: Double, m13: Double, m21: Double, m22: Double, m23: Double, m31: Double, m32: Double, m33: Double) { self.m11 = m11; self.m12 = m12; self.m13 = m13; self.m21 = m21; self.m22 = m22; self.m23 = m23; self.m31 = m31; self.m32 = m32; self.m33 = m33 }
}
extension CMQuaternion {
}
extension CMAttitudeReferenceFrame {
}
open class CMHeadphoneMotionManager: NSObject, @unchecked Sendable {
  open var isDeviceMotionAvailable: Bool = false
  open var isDeviceMotionActive: Bool = false
  open var isConnectionStatusActive: Bool = false
  open weak var delegate: (any CMHeadphoneMotionManagerDelegate)? = nil
  open var deviceMotion: CMDeviceMotion? = nil
  public static func authorizationStatus() -> CMAuthorizationStatus { _idle(); return .notDetermined }
  open func startDeviceMotionUpdates() { _idle() }
  open func startConnectionStatusUpdates() { _idle() }
  open func stopDeviceMotionUpdates() { _idle() }
  open func stopConnectionStatusUpdates() { _idle() }
}
public protocol CMHeadphoneMotionManagerDelegate: NSObjectProtocol {
  func headphoneMotionManagerDidConnect(_ a: CMHeadphoneMotionManager)
  func headphoneMotionManagerDidDisconnect(_ a: CMHeadphoneMotionManager)
}
extension CMHeadphoneMotionManagerDelegate {
  public func headphoneMotionManagerDidConnect(_ a: CMHeadphoneMotionManager) {  }
  public func headphoneMotionManagerDidDisconnect(_ a: CMHeadphoneMotionManager) {  }
}
extension CMAcceleration {
}
open class CMRecordedAccelerometerData: NSObject, @unchecked Sendable {
  open var startDate: Date = Date(timeIntervalSince1970: 0)
  open var identifier: UInt64 = 0
}
open class CMSensorRecorder: NSObject, @unchecked Sendable {
  public static func isAccelerometerRecordingAvailable() -> Bool { _idle(); return false }
  public static func authorizationStatus() -> CMAuthorizationStatus { _idle(); return .notDetermined }
  public static func isAuthorizedForRecording() -> Bool { _idle(); return false }
  open func recordAccelerometer(forDuration: TimeInterval) { _idle() }
  open func accelerometerData(from: Date, to: Date) -> CMSensorDataList? { _idle(); return nil }
}
open class CMSensorDataList: NSObject, @unchecked Sendable {
}
extension CMRotationRate {
}
open class CMRotationRateData: NSObject, @unchecked Sendable {
  private var _rotationRate: CMRotationRate?; open var rotationRate: CMRotationRate { get { if let it = _rotationRate { return it }; let it: CMRotationRate = CMRotationRate(); _rotationRate = it; return it } set { _rotationRate = newValue } }
}
open class CMRecordedRotationRateData: NSObject, @unchecked Sendable {
  open var startDate: Date = Date(timeIntervalSince1970: 0)
}
extension CMMagneticField {
}
extension CMAltimeter {
  public func stopAbsoluteAltitudeUpdates() { _idle() }
}
open class CMAbsoluteAltitudeData: NSObject, @unchecked Sendable {
  open var altitude: Double = 0
  open var accuracy: Double = 0
  open var precision: Double = 0
}
open class CMRecordedPressureData: NSObject, @unchecked Sendable {
  open var identifier: UInt64 = 0
  open var startDate: Date = Date(timeIntervalSince1970: 0)
}
open class CMAmbientPressureData: NSObject, @unchecked Sendable {
  private var _pressure: Measurement<UnitPressure>?; open var pressure: Measurement<UnitPressure> { get { if let it = _pressure { return it }; let it: Measurement<UnitPressure> = Measurement(value: 0, unit: .baseUnit()); _pressure = it; return it } set { _pressure = newValue } }
  private var _temperature: Measurement<UnitTemperature>?; open var temperature: Measurement<UnitTemperature> { get { if let it = _temperature { return it }; let it: Measurement<UnitTemperature> = Measurement(value: 0, unit: .baseUnit()); _temperature = it; return it } set { _temperature = newValue } }
}
open class CMWaterSubmersionManager: NSObject, @unchecked Sendable {
  open weak var delegate: (any CMWaterSubmersionManagerDelegate)? = nil
  public static var waterSubmersionAvailable: Bool { false }
  public static var authorizationStatus: CMAuthorizationStatus { .notDetermined }
  open var maximumDepth: Measurement<UnitLength>? = nil
}
public protocol CMWaterSubmersionManagerDelegate: NSObjectProtocol {
  func manager(_ a: CMWaterSubmersionManager, didUpdate: CMWaterSubmersionEvent)
  func manager(_ a: CMWaterSubmersionManager, didUpdate: CMWaterSubmersionMeasurement)
  func manager(_ a: CMWaterSubmersionManager, didUpdate: CMWaterTemperature)
  func manager(_ a: CMWaterSubmersionManager, errorOccurred: any Error)
}
extension CMWaterSubmersionManagerDelegate {
  public func manager(_ a: CMWaterSubmersionManager, didUpdate: CMWaterSubmersionEvent) {  }
  public func manager(_ a: CMWaterSubmersionManager, didUpdate: CMWaterSubmersionMeasurement) {  }
  public func manager(_ a: CMWaterSubmersionManager, didUpdate: CMWaterTemperature) {  }
  public func manager(_ a: CMWaterSubmersionManager, errorOccurred: any Error) {  }
}
open class CMWaterSubmersionEvent: NSObject, @unchecked Sendable {
  open var date: Date = Date(timeIntervalSince1970: 0)
  open var state: CMWaterSubmersionEvent.State = .unknown
}
extension CMWaterSubmersionEvent { public enum State: Int, Sendable {
  case notSubmerged
  case submerged
  case unknown
} }
open class CMWaterSubmersionMeasurement: NSObject, @unchecked Sendable {
  open var date: Date = Date(timeIntervalSince1970: 0)
  open var depth: Measurement<UnitLength>? = nil
  open var pressure: Measurement<UnitPressure>? = nil
  private var _surfacePressure: Measurement<UnitPressure>?; open var surfacePressure: Measurement<UnitPressure> { get { if let it = _surfacePressure { return it }; let it: Measurement<UnitPressure> = Measurement(value: 0, unit: .baseUnit()); _surfacePressure = it; return it } set { _surfacePressure = newValue } }
  open var submersionState: CMWaterSubmersionMeasurement.DepthState = .unknown
}
extension CMWaterSubmersionMeasurement { public enum DepthState: Int, Sendable {
  case notSubmerged
  case submergedShallow
  case submergedDeep
  case approachingMaxDepth
  case pastMaxDepth
  case sensorDepthError
  case unknown
} }
open class CMWaterTemperature: NSObject, @unchecked Sendable {
  open var date: Date = Date(timeIntervalSince1970: 0)
  private var _temperature: Measurement<UnitTemperature>?; open var temperature: Measurement<UnitTemperature> { get { if let it = _temperature { return it }; let it: Measurement<UnitTemperature> = Measurement(value: 0, unit: .baseUnit()); _temperature = it; return it } set { _temperature = newValue } }
  private var _temperatureUncertainty: Measurement<UnitTemperature>?; open var temperatureUncertainty: Measurement<UnitTemperature> { get { if let it = _temperatureUncertainty { return it }; let it: Measurement<UnitTemperature> = Measurement(value: 0, unit: .baseUnit()); _temperatureUncertainty = it; return it } set { _temperatureUncertainty = newValue } }
}
extension CMMotionActivityManager {
}
open class CMHeadphoneActivityManager: NSObject, @unchecked Sendable {
  open var isActivityAvailable: Bool = false
  open var isActivityActive: Bool = false
  open var isStatusAvailable: Bool = false
  open var isStatusActive: Bool = false
  public static func authorizationStatus() -> CMAuthorizationStatus { _idle(); return .notDetermined }
  open func stopActivityUpdates() { _idle() }
  open func stopStatusUpdates() { _idle() }
}
extension CMHeadphoneActivityManager { public enum Status: Int, Sendable {
  case connected
  case disconnected
} }
extension CMPedometer {
  public func stopEventUpdates() { _idle() }
}
open class CMPedometerEvent: NSObject, @unchecked Sendable {
  open var date: Date = Date(timeIntervalSince1970: 0)
  open var type: CMPedometerEventType = .pause
}
public enum CMPedometerEventType: Int, Sendable {
  case pause
  case resume
}
open class CMStepCounter: NSObject, @unchecked Sendable {
  public static func isStepCountingAvailable() -> Bool { _idle(); return false }
  open func stopStepCountingUpdates() { _idle() }
}
open class CMOdometerData: NSObject, @unchecked Sendable {
  open var slope: Double? = nil
  open var maxAbsSlope: Double? = nil
  open var startDate: Date = Date(timeIntervalSince1970: 0)
  open var endDate: Date = Date(timeIntervalSince1970: 0)
  open var gpsDate: Date = Date(timeIntervalSince1970: 0)
  open var originDevice: CMOdometerOriginDevice = .unknown
}
public enum CMOdometerOriginDevice: Int, Sendable {
  case unknown
  case local
  case remote
}
open class CMHighFrequencyHeartRateData: NSObject, @unchecked Sendable {
  open var heartRate: Double = 0
  open var confidence: CMHighFrequencyHeartRateDataConfidence = .low
  open var date: Date? = nil
}
public enum CMHighFrequencyHeartRateDataConfidence: Int, Sendable {
  case low
  case medium
  case high
  case highest
}
open class CMMovementDisorderManager: NSObject, @unchecked Sendable {
  public static func isAvailable() -> Bool { _idle(); return false }
  public static func authorizationStatus() -> CMAuthorizationStatus { _idle(); return .notDetermined }
  public static func version() -> String? { _idle(); return nil }
  open func monitorKinesias(forDuration: TimeInterval) { _idle() }
  open func monitorKinesiasExpirationDate() -> Date? { _idle(); return nil }
  open func lastProcessedDate() -> Date? { _idle(); return nil }
}
open class CMTremorResult: NSObject, @unchecked Sendable {
  open var startDate: Date = Date(timeIntervalSince1970: 0)
  open var endDate: Date = Date(timeIntervalSince1970: 0)
  open var percentUnknown: Float = 0
  open var percentNone: Float = 0
  open var percentSlight: Float = 0
  open var percentMild: Float = 0
  open var percentModerate: Float = 0
  open var percentStrong: Float = 0
}
open class CMDyskineticSymptomResult: NSObject, @unchecked Sendable {
  open var startDate: Date = Date(timeIntervalSince1970: 0)
  open var endDate: Date = Date(timeIntervalSince1970: 0)
  open var percentUnlikely: Float = 0
  open var percentLikely: Float = 0
}
open class CMFallDetectionManager: NSObject, @unchecked Sendable {
  public static var isAvailable: Bool { false }
  open var authorizationStatus: CMAuthorizationStatus = .notDetermined
  open weak var delegate: (any CMFallDetectionDelegate)? = nil
  open func requestAuthorization(handler: @escaping (CMAuthorizationStatus) -> Void) { _idle(); return handler(.notDetermined) }
}
public protocol CMFallDetectionDelegate: NSObjectProtocol {
  func fallDetectionManager(_ a: CMFallDetectionManager, didDetect: CMFallDetectionEvent, completionHandler: @escaping () -> Void)
  func fallDetectionManagerDidChangeAuthorization(_ a: CMFallDetectionManager)
}
extension CMFallDetectionDelegate {
  public func fallDetectionManager(_ a: CMFallDetectionManager, didDetect: CMFallDetectionEvent, completionHandler: @escaping () -> Void) { completionHandler() }
  public func fallDetectionManagerDidChangeAuthorization(_ a: CMFallDetectionManager) {  }
}
open class CMFallDetectionEvent: NSObject, @unchecked Sendable {
  open var resolution: CMFallDetectionEvent.UserResolution = .confirmed
  open var date: Date = Date(timeIntervalSince1970: 0)
}
extension CMFallDetectionEvent { public enum UserResolution: Int, Sendable {
  case confirmed
  case dismissed
  case rejected
  case unresponsive
} }
open class CMBatchedSensorManager: NSObject, @unchecked Sendable {
  public static var authorizationStatus: CMAuthorizationStatus { .notDetermined }
  public static var isAccelerometerSupported: Bool { false }
  public static var isDeviceMotionSupported: Bool { false }
  open var deviceMotionDataFrequency: Int = 0
  open var accelerometerDataFrequency: Int = 0
  open var deviceMotionBatch: [CMDeviceMotion]? = nil
  open var isDeviceMotionActive: Bool = false
  open var accelerometerBatch: [CMAccelerometerData]? = nil
  open var isAccelerometerActive: Bool = false
  open func startDeviceMotionUpdates() { _idle() }
  open func startDeviceMotionUpdates(handler: @escaping ([CMDeviceMotion]?, (any Error)?) -> Void) { _idle(); return handler(nil, _unavailable()) }
  open func stopDeviceMotionUpdates() { _idle() }
  open func deviceMotionUpdates() -> CMBatchedSensorManager.DeviceMotionUpdates { _idle(); return CMBatchedSensorManager.DeviceMotionUpdates() }
  open func startAccelerometerUpdates() { _idle() }
  open func startAccelerometerUpdates(handler: @escaping ([CMAccelerometerData]?, (any Error)?) -> Void) { _idle(); return handler(nil, _unavailable()) }
  open func stopAccelerometerUpdates() { _idle() }
  open func accelerometerUpdates() -> CMBatchedSensorManager.AccelerometerUpdates { _idle(); return CMBatchedSensorManager.AccelerometerUpdates() }
}
extension CMBatchedSensorManager { public struct DeviceMotionUpdates: @unchecked Sendable {
  init() {}
} }
extension CMBatchedSensorManager.DeviceMotionUpdates { public struct Iterator: @unchecked Sendable {
  init() {}
} }
extension CMBatchedSensorManager { public struct AccelerometerUpdates: @unchecked Sendable {
  init() {}
} }
extension CMBatchedSensorManager.AccelerometerUpdates { public struct Iterator: @unchecked Sendable {
  init() {}
} }
open class CMRecordedDeviceMotion: NSObject, @unchecked Sendable {
  open var identifier: UInt64 = 0
  open var startDate: Date = Date(timeIntervalSince1970: 0)
}
// let CMErrorDeviceRequiresMovement: CMError
// let CMErrorInvalidAction: CMError
// let CMErrorInvalidParameter: CMError
// let CMErrorMotionActivityNotAuthorized: CMError
// let CMErrorMotionActivityNotAvailable: CMError
// let CMErrorMotionActivityNotEntitled: CMError
// let CMErrorNilData: CMError
// let CMErrorNULL: CMError
// let CMErrorNotAuthorized: CMError
// let CMErrorNotAvailable: CMError
// let CMErrorNotEntitled: CMError
// let CMErrorSize: CMError
// let CMErrorTrueNorthNotAvailable: CMError
// let CMErrorUnknown: CMError
