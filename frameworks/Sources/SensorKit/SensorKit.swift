// The names of Apple's SensorKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import CoreMedia
import CoreLocation
import CoreFoundation
import Speech
import SoundAnalysis
import ARKit

func _missing<T>(_ what: String = #function) -> T { fatalError("SensorKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class SRSensorReader: NSObject, @unchecked Sendable {
  open var authorizationStatus: SRAuthorizationStatus = .notDetermined
  private var _sensor: SRSensor?; open var sensor: SRSensor { get { _sensor ?? _missing() } set { _sensor = newValue } }
  open weak var delegate: (any SRSensorReaderDelegate)? = nil
  public convenience init(sensor: SRSensor) { self.init(); self.sensor = sensor }
  public static func requestAuthorization(sensors: Set<SRSensor>, completion: @escaping ((any Error)?) -> Void) { completion(_unavailable()) }
  open func startRecording() {  }
  open func stopRecording() {  }
  open func fetch(_ a: SRFetchRequest) {  }
  open func fetchDevices() {  }
  public static func requestAuthorization(sensors: Set<SRSensor>) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in requestAuthorization(sensors: sensors, completion: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public enum SRAuthorizationStatus: Int, Sendable {
  case authorized = 1
  case denied = 2
  case notDetermined = 0
  public static func requestAuthorization(for a: [any SRDataSensor]) async throws { throw _unavailable() }
}
public struct SRSensor: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let deviceUsageReport = SRSensor(rawValue: "com.apple.SensorKit.deviceUsageReport")
  public static let keyboardMetrics = SRSensor(rawValue: "com.apple.SensorKit.keyboardMetrics")
  public static let onWristState = SRSensor(rawValue: "com.apple.SensorKit.onWristState")
  public static let messagesUsageReport = SRSensor(rawValue: "com.apple.SensorKit.messagesUsageReport")
  public static let phoneUsageReport = SRSensor(rawValue: "com.apple.SensorKit.phoneUsageReport")
  public static let accelerometer = SRSensor(rawValue: "com.apple.SensorKit.motion.accelerometer")
  public static let faceMetrics = SRSensor(rawValue: "com.apple.SensorKit.faceMetrics")
  public static let heartRate = SRSensor(rawValue: "com.apple.SensorKit.heart.rate")
  public static let mediaEvents = SRSensor(rawValue: "com.apple.SensorKit.mediaEvents")
  public static let odometer = SRSensor(rawValue: "com.apple.SensorKit.odometer")
  public static let pedometerData = SRSensor(rawValue: "com.apple.SensorKit.pedometer.data")
  public static let rotationRate = SRSensor(rawValue: "com.apple.SensorKit.motion.gyroscope")
  public static let siriSpeechMetrics = SRSensor(rawValue: "com.apple.SensorKit.speechMetrics.siri")
  public static let telephonySpeechMetrics = SRSensor(rawValue: "com.apple.SensorKit.speechMetrics.telephony")
  public static let visits = SRSensor(rawValue: "com.apple.SensorKit.visits")
  public static let wristTemperature = SRSensor(rawValue: "com.apple.SensorKit.wristTemperature")
  public static let photoplethysmogram = SRSensor(rawValue: "com.apple.SensorKit.PPG")
  public static let electrocardiogram = SRSensor(rawValue: "com.apple.SensorKit.ECG")
  public static let ambientLightSensor = SRSensor(rawValue: "com.apple.SensorKit.als")
  public static let ambientPressure = SRSensor(rawValue: "com.apple.SensorKit.ambientPressure")
  public static let acousticSettings = SRSensor(rawValue: "com.apple.SensorKit.hearing.acousticSettings")
  public static let headphoneMotion = SRSensor(rawValue: "com.apple.SensorKit.motion.headphone")
  public static let headphoneSettings = SRSensor(rawValue: "com.apple.SensorKit.hearing.headphoneSettings")
  public static let sleepSessions = SRSensor(rawValue: "com.apple.SensorKit.sleep.sessions")
}
open class SRDevice: NSObject, @unchecked Sendable {
  open var model: String = ""
  open var name: String = ""
  open var systemName: String = ""
  open var systemVersion: String = ""
  open var productType: String = ""
  public static let current: SRDevice = SRDevice()
}
public protocol SRSensorReaderDelegate: NSObjectProtocol {
  func sensorReader(_ a: SRSensorReader, didChange: SRAuthorizationStatus)
  func sensorReader(_ a: SRSensorReader, didFetch: [SRDevice])
  func sensorReader(_ a: SRSensorReader, fetchDevicesDidFailWithError: any Error)
  func sensorReaderWillStartRecording(_ a: SRSensorReader)
  func sensorReader(_ a: SRSensorReader, startRecordingFailedWithError: any Error)
  func sensorReaderDidStopRecording(_ a: SRSensorReader)
  func sensorReader(_ a: SRSensorReader, stopRecordingFailedWithError: any Error)
  func sensorReader(_ a: SRSensorReader, fetching: SRFetchRequest, didFetchResult: SRFetchResult<AnyObject>) -> Bool
  func sensorReader(_ a: SRSensorReader, didCompleteFetch: SRFetchRequest)
  func sensorReader(_ a: SRSensorReader, fetching: SRFetchRequest, failedWithError: any Error)
}
extension SRSensorReaderDelegate {
  public func sensorReader(_ a: SRSensorReader, didChange: SRAuthorizationStatus) {  }
  public func sensorReader(_ a: SRSensorReader, didFetch: [SRDevice]) {  }
  public func sensorReader(_ a: SRSensorReader, fetchDevicesDidFailWithError: any Error) {  }
  public func sensorReaderWillStartRecording(_ a: SRSensorReader) {  }
  public func sensorReader(_ a: SRSensorReader, startRecordingFailedWithError: any Error) {  }
  public func sensorReaderDidStopRecording(_ a: SRSensorReader) {  }
  public func sensorReader(_ a: SRSensorReader, stopRecordingFailedWithError: any Error) {  }
  public func sensorReader(_ a: SRSensorReader, fetching: SRFetchRequest, didFetchResult: SRFetchResult<AnyObject>) -> Bool { false }
  public func sensorReader(_ a: SRSensorReader, didCompleteFetch: SRFetchRequest) {  }
  public func sensorReader(_ a: SRSensorReader, fetching: SRFetchRequest, failedWithError: any Error) {  }
}
public struct SRError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "SRErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var promptDeclined: SRError.Code { .promptDeclined }
  public static var dataInaccessible: SRError.Code { .dataInaccessible }
  public static var fetchRequestInvalid: SRError.Code { .fetchRequestInvalid }
  public static var invalidEntitlement: SRError.Code { .invalidEntitlement }
  public static var noAuthorization: SRError.Code { .noAuthorization }
}
extension SRError { public enum Code: Int, Sendable {
  /// `catch SRError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? SRError)?.code == code }
  case promptDeclined
  case dataInaccessible
  case fetchRequestInvalid
  case invalidEntitlement
  case noAuthorization
} }
open class SRFetchRequest: NSObject, @unchecked Sendable {
  private var _device: SRDevice?; open var device: SRDevice { get { if let it = _device { return it }; let it: SRDevice = SRDevice(); _device = it; return it } set { _device = newValue } }
  private var _from: SRAbsoluteTime?; open var from: SRAbsoluteTime { get { _from ?? _missing() } set { _from = newValue } }
  private var _to: SRAbsoluteTime?; open var to: SRAbsoluteTime { get { _to ?? _missing() } set { _to = newValue } }
}
public struct SRAbsoluteTime: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: CFTimeInterval
  public init(rawValue: CFTimeInterval) { self.rawValue = rawValue }
  public init(_ rawValue: CFTimeInterval) { self.rawValue = rawValue }
  public static func current() -> SRAbsoluteTime { _missing("current") }
  public func toCFAbsoluteTime() -> CFAbsoluteTime { _missing("toCFAbsoluteTime") }
}
open class SRFetchResult<SampleType: AnyObject>: NSObject, @unchecked Sendable {
  private var _sample: SampleType?; open var sample: SampleType { get { _sample ?? _missing() } set { _sample = newValue } }
  private var _timestamp: SRAbsoluteTime?; open var timestamp: SRAbsoluteTime { get { _timestamp ?? _missing() } set { _timestamp = newValue } }
  open var sourceDevice: SRSourceDevice? = nil
}
open class SRAmbientLightSample: NSObject, @unchecked Sendable {
  private var _chromaticity: SRAmbientLightSample.Chromaticity?; open var chromaticity: SRAmbientLightSample.Chromaticity { get { if let it = _chromaticity { return it }; let it: SRAmbientLightSample.Chromaticity = SRAmbientLightSample.Chromaticity(); _chromaticity = it; return it } set { _chromaticity = newValue } }
  private var _lux: Measurement<UnitIlluminance>?; open var lux: Measurement<UnitIlluminance> { get { if let it = _lux { return it }; let it: Measurement<UnitIlluminance> = Measurement(value: 0, unit: .baseUnit()); _lux = it; return it } set { _lux = newValue } }
  open var placement: SRAmbientLightSample.SensorPlacement = .unknown
}
extension SRAmbientLightSample { public struct Chromaticity: @unchecked Sendable {
  private var _x: Float32?; public var x: Float32 { get { _x ?? _missing() } set { _x = newValue } }
  private var _y: Float32?; public var y: Float32 { get { _y ?? _missing() } set { _y = newValue } }
  public init() {  }
  public init(x: Float32, y: Float32) { self.x = x; self.y = y }
} }
extension SRAmbientLightSample { public enum SensorPlacement: Int, Sendable {
  case frontBottom
  case frontBottomLeft
  case frontBottomRight
  case frontLeft
  case frontRight
  case frontTop
  case frontTopLeft
  case frontTopRight
  case unknown
} }
open class SRDeviceUsageReport: NSObject, @unchecked Sendable {
  open var duration: TimeInterval = 0
  open var totalScreenWakes: Int = 0
  open var totalUnlocks: Int = 0
  open var totalUnlockDuration: TimeInterval = 0
  open var applicationUsageByCategory: [SRDeviceUsageReport.CategoryKey : [SRDeviceUsageReport.ApplicationUsage]] = [:]
  open var notificationUsageByCategory: [SRDeviceUsageReport.CategoryKey : [SRDeviceUsageReport.NotificationUsage]] = [:]
  open var webUsageByCategory: [SRDeviceUsageReport.CategoryKey : [SRDeviceUsageReport.WebUsage]] = [:]
  open var version: String = ""
}
extension SRDeviceUsageReport { open class ApplicationUsage: NSObject, @unchecked Sendable {
  open var bundleIdentifier: String? = nil
  open var reportApplicationIdentifier: String = ""
  open var supplementalCategories: [SRSupplementalCategory] = []
  open var usageTime: TimeInterval = 0
  open var relativeStartTime: TimeInterval = 0
  open var textInputSessions: [SRTextInputSession] = []
} }
open class SRSupplementalCategory: NSObject, @unchecked Sendable {
  open var identifier: String = ""
}
open class SRTextInputSession: NSObject, @unchecked Sendable {
  open var sessionIdentifier: String = ""
  open var duration: TimeInterval = 0
  open var sessionType: SRTextInputSession.SessionType = .dictation
}
extension SRTextInputSession { public enum SessionType: Int, Sendable {
  case dictation
  case keyboard
  case pencil
  case thirdPartyKeyboard
} }
extension SRDeviceUsageReport { public struct CategoryKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let books = CategoryKey(rawValue: "books")
  public static let business = CategoryKey(rawValue: "business")
  public static let catalogs = CategoryKey(rawValue: "catalogs")
  public static let developerTools = CategoryKey(rawValue: "developerTools")
  public static let education = CategoryKey(rawValue: "education")
  public static let entertainment = CategoryKey(rawValue: "entertainment")
  public static let finance = CategoryKey(rawValue: "finance")
  public static let foodAndDrink = CategoryKey(rawValue: "foodAndDrink")
  public static let games = CategoryKey(rawValue: "games")
  public static let graphicsAndDesign = CategoryKey(rawValue: "graphicsAndDesign")
  public static let healthAndFitness = CategoryKey(rawValue: "healthAndFitness")
  public static let kids = CategoryKey(rawValue: "kids")
  public static let lifestyle = CategoryKey(rawValue: "lifestyle")
  public static let medical = CategoryKey(rawValue: "medical")
  public static let miscellaneous = CategoryKey(rawValue: "miscellaneous")
  public static let music = CategoryKey(rawValue: "music")
  public static let navigation = CategoryKey(rawValue: "navigation")
  public static let news = CategoryKey(rawValue: "news")
  public static let newsstand = CategoryKey(rawValue: "newsstand")
  public static let photoAndVideo = CategoryKey(rawValue: "photoAndVideo")
  public static let productivity = CategoryKey(rawValue: "productivity")
  public static let reference = CategoryKey(rawValue: "reference")
  public static let shopping = CategoryKey(rawValue: "shopping")
  public static let socialNetworking = CategoryKey(rawValue: "socialNetworking")
  public static let sports = CategoryKey(rawValue: "sports")
  public static let stickers = CategoryKey(rawValue: "stickers")
  public static let travel = CategoryKey(rawValue: "travel")
  public static let utilities = CategoryKey(rawValue: "utilities")
  public static let weather = CategoryKey(rawValue: "weather")
} }
extension SRDeviceUsageReport { open class NotificationUsage: NSObject, @unchecked Sendable {
  open var bundleIdentifier: String? = nil
  open var event: SRDeviceUsageReport.NotificationUsage.Event = .unknown
} }
extension SRDeviceUsageReport.NotificationUsage { public enum Event: Int, Sendable {
  case appLaunch
  case bannerPulldown
  case clear
  case deduped
  case defaultAction
  case deviceActivated
  case deviceUnlocked
  case expired
  case hide
  case longLook
  case notificationCenterClearAll
  case received
  case removed
  case silence
  case supplementaryAction
  case tapCoalesce
  case unknown
} }
extension SRDeviceUsageReport { open class WebUsage: NSObject, @unchecked Sendable {
  open var totalUsageTime: TimeInterval = 0
} }
open class SRKeyboardMetrics: NSObject, @unchecked Sendable {
  open var duration: TimeInterval = 0
  open var keyboardIdentifier: String = ""
  open var version: String = ""
  private var _width: Measurement<UnitLength>?; open var width: Measurement<UnitLength> { get { if let it = _width { return it }; let it: Measurement<UnitLength> = Measurement(value: 0, unit: .baseUnit()); _width = it; return it } set { _width = newValue } }
  private var _height: Measurement<UnitLength>?; open var height: Measurement<UnitLength> { get { if let it = _height { return it }; let it: Measurement<UnitLength> = Measurement(value: 0, unit: .baseUnit()); _height = it; return it } set { _height = newValue } }
  open var inputModes: [String] = []
  open var sessionIdentifiers: [String] = []
  open var totalWords: Int = 0
  open var totalAlteredWords: Int = 0
  open var totalTaps: Int = 0
  open var totalDrags: Int = 0
  open var totalDeletes: Int = 0
  open var totalEmojis: Int = 0
  open var totalPaths: Int = 0
  open var totalPathTime: TimeInterval = 0
  private var _totalPathLength: Measurement<UnitLength>?; open var totalPathLength: Measurement<UnitLength> { get { if let it = _totalPathLength { return it }; let it: Measurement<UnitLength> = Measurement(value: 0, unit: .baseUnit()); _totalPathLength = it; return it } set { _totalPathLength = newValue } }
  open var totalAutoCorrections: Int = 0
  open var totalSpaceCorrections: Int = 0
  open var totalRetroCorrections: Int = 0
  open var totalTranspositionCorrections: Int = 0
  open var totalInsertKeyCorrections: Int = 0
  open var totalSkipTouchCorrections: Int = 0
  open var totalNearKeyCorrections: Int = 0
  open var totalSubstitutionCorrections: Int = 0
  open var totalHitTestCorrections: Int = 0
  open var totalTypingDuration: TimeInterval = 0
  open var totalPathPauses: Int = 0
  open var totalPauses: Int = 0
  open var totalTypingEpisodes: Int = 0
  private var _touchDownUp: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var touchDownUp: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _touchDownUp ?? _missing() } set { _touchDownUp = newValue } }
  private var _touchUpDown: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var touchUpDown: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _touchUpDown ?? _missing() } set { _touchUpDown = newValue } }
  private var _spaceTouchDownUp: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var spaceTouchDownUp: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _spaceTouchDownUp ?? _missing() } set { _spaceTouchDownUp = newValue } }
  private var _deleteTouchDownUp: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var deleteTouchDownUp: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _deleteTouchDownUp ?? _missing() } set { _deleteTouchDownUp = newValue } }
  private var _shortWordCharKeyTouchDownUp: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var shortWordCharKeyTouchDownUp: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _shortWordCharKeyTouchDownUp ?? _missing() } set { _shortWordCharKeyTouchDownUp = newValue } }
  private var _touchDownDown: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var touchDownDown: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _touchDownDown ?? _missing() } set { _touchDownDown = newValue } }
  private var _charKeyToPrediction: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var charKeyToPrediction: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _charKeyToPrediction ?? _missing() } set { _charKeyToPrediction = newValue } }
  private var _shortWordCharKeyToCharKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var shortWordCharKeyToCharKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _shortWordCharKeyToCharKey ?? _missing() } set { _shortWordCharKeyToCharKey = newValue } }
  private var _charKeyToAnyTapKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var charKeyToAnyTapKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _charKeyToAnyTapKey ?? _missing() } set { _charKeyToAnyTapKey = newValue } }
  private var _anyTapToCharKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var anyTapToCharKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _anyTapToCharKey ?? _missing() } set { _anyTapToCharKey = newValue } }
  private var _spaceToCharKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var spaceToCharKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _spaceToCharKey ?? _missing() } set { _spaceToCharKey = newValue } }
  private var _charKeyToSpaceKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var charKeyToSpaceKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _charKeyToSpaceKey ?? _missing() } set { _charKeyToSpaceKey = newValue } }
  private var _spaceToDeleteKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var spaceToDeleteKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _spaceToDeleteKey ?? _missing() } set { _spaceToDeleteKey = newValue } }
  private var _deleteToSpaceKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var deleteToSpaceKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _deleteToSpaceKey ?? _missing() } set { _deleteToSpaceKey = newValue } }
  private var _spaceToSpaceKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var spaceToSpaceKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _spaceToSpaceKey ?? _missing() } set { _spaceToSpaceKey = newValue } }
  private var _spaceToShiftKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var spaceToShiftKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _spaceToShiftKey ?? _missing() } set { _spaceToShiftKey = newValue } }
  private var _spaceToPlaneChangeKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var spaceToPlaneChangeKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _spaceToPlaneChangeKey ?? _missing() } set { _spaceToPlaneChangeKey = newValue } }
  private var _spaceToPredictionKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var spaceToPredictionKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _spaceToPredictionKey ?? _missing() } set { _spaceToPredictionKey = newValue } }
  private var _deleteToCharKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var deleteToCharKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _deleteToCharKey ?? _missing() } set { _deleteToCharKey = newValue } }
  private var _charKeyToDelete: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var charKeyToDelete: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _charKeyToDelete ?? _missing() } set { _charKeyToDelete = newValue } }
  private var _deleteToDelete: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var deleteToDelete: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _deleteToDelete ?? _missing() } set { _deleteToDelete = newValue } }
  open var deleteToDeletes: [SRKeyboardMetrics.ProbabilityMetric<UnitDuration>] = []
  private var _deleteToShiftKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var deleteToShiftKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _deleteToShiftKey ?? _missing() } set { _deleteToShiftKey = newValue } }
  private var _deleteToPlaneChangeKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var deleteToPlaneChangeKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _deleteToPlaneChangeKey ?? _missing() } set { _deleteToPlaneChangeKey = newValue } }
  private var _anyTapToPlaneChangeKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var anyTapToPlaneChangeKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _anyTapToPlaneChangeKey ?? _missing() } set { _anyTapToPlaneChangeKey = newValue } }
  private var _planeChangeToAnyTap: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var planeChangeToAnyTap: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _planeChangeToAnyTap ?? _missing() } set { _planeChangeToAnyTap = newValue } }
  private var _charKeyToPlaneChangeKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var charKeyToPlaneChangeKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _charKeyToPlaneChangeKey ?? _missing() } set { _charKeyToPlaneChangeKey = newValue } }
  private var _planeChangeKeyToCharKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var planeChangeKeyToCharKey: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _planeChangeKeyToCharKey ?? _missing() } set { _planeChangeKeyToCharKey = newValue } }
  private var _deleteToPath: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var deleteToPath: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _deleteToPath ?? _missing() } set { _deleteToPath = newValue } }
  private var _pathToDelete: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var pathToDelete: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _pathToDelete ?? _missing() } set { _pathToDelete = newValue } }
  private var _spaceToPath: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var spaceToPath: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _spaceToPath ?? _missing() } set { _spaceToPath = newValue } }
  private var _pathToSpace: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var pathToSpace: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _pathToSpace ?? _missing() } set { _pathToSpace = newValue } }
  private var _pathToPath: SRKeyboardMetrics.ProbabilityMetric<UnitDuration>?; open var pathToPath: SRKeyboardMetrics.ProbabilityMetric<UnitDuration> { get { _pathToPath ?? _missing() } set { _pathToPath = newValue } }
  open var longWordTouchDownUp: [SRKeyboardMetrics.ProbabilityMetric<UnitDuration>] = []
  open var longWordTouchDownDown: [SRKeyboardMetrics.ProbabilityMetric<UnitDuration>] = []
  open var longWordTouchUpDown: [SRKeyboardMetrics.ProbabilityMetric<UnitDuration>] = []
  open var pathTypingSpeed: Double = 0
  open var typingSpeed: Double = 0
  open var longWordUpErrorDistance: [SRKeyboardMetrics.ProbabilityMetric<UnitLength>] = []
  open var longWordDownErrorDistance: [SRKeyboardMetrics.ProbabilityMetric<UnitLength>] = []
  private var _upErrorDistance: SRKeyboardMetrics.ProbabilityMetric<UnitLength>?; open var upErrorDistance: SRKeyboardMetrics.ProbabilityMetric<UnitLength> { get { _upErrorDistance ?? _missing() } set { _upErrorDistance = newValue } }
  private var _downErrorDistance: SRKeyboardMetrics.ProbabilityMetric<UnitLength>?; open var downErrorDistance: SRKeyboardMetrics.ProbabilityMetric<UnitLength> { get { _downErrorDistance ?? _missing() } set { _downErrorDistance = newValue } }
  private var _spaceUpErrorDistance: SRKeyboardMetrics.ProbabilityMetric<UnitLength>?; open var spaceUpErrorDistance: SRKeyboardMetrics.ProbabilityMetric<UnitLength> { get { _spaceUpErrorDistance ?? _missing() } set { _spaceUpErrorDistance = newValue } }
  private var _spaceDownErrorDistance: SRKeyboardMetrics.ProbabilityMetric<UnitLength>?; open var spaceDownErrorDistance: SRKeyboardMetrics.ProbabilityMetric<UnitLength> { get { _spaceDownErrorDistance ?? _missing() } set { _spaceDownErrorDistance = newValue } }
  private var _deleteUpErrorDistance: SRKeyboardMetrics.ProbabilityMetric<UnitLength>?; open var deleteUpErrorDistance: SRKeyboardMetrics.ProbabilityMetric<UnitLength> { get { _deleteUpErrorDistance ?? _missing() } set { _deleteUpErrorDistance = newValue } }
  private var _deleteDownErrorDistance: SRKeyboardMetrics.ProbabilityMetric<UnitLength>?; open var deleteDownErrorDistance: SRKeyboardMetrics.ProbabilityMetric<UnitLength> { get { _deleteDownErrorDistance ?? _missing() } set { _deleteDownErrorDistance = newValue } }
  private var _shortWordCharKeyUpErrorDistance: SRKeyboardMetrics.ProbabilityMetric<UnitLength>?; open var shortWordCharKeyUpErrorDistance: SRKeyboardMetrics.ProbabilityMetric<UnitLength> { get { _shortWordCharKeyUpErrorDistance ?? _missing() } set { _shortWordCharKeyUpErrorDistance = newValue } }
  private var _shortWordCharKeyDownErrorDistance: SRKeyboardMetrics.ProbabilityMetric<UnitLength>?; open var shortWordCharKeyDownErrorDistance: SRKeyboardMetrics.ProbabilityMetric<UnitLength> { get { _shortWordCharKeyDownErrorDistance ?? _missing() } set { _shortWordCharKeyDownErrorDistance = newValue } }
  open var pathErrorDistanceRatio: [NSNumber] = []
  open func wordCount(for a: SRKeyboardMetrics.SentimentCategory) -> Int { 0 }
  open func emojiCount(for a: SRKeyboardMetrics.SentimentCategory) -> Int { 0 }
}
extension SRKeyboardMetrics { open class ProbabilityMetric<UnitType: Unit>: NSObject, @unchecked Sendable {
  open var distributionSampleValues: [Measurement<UnitType>] = []
} }
extension SRKeyboardMetrics { public enum SentimentCategory: Int, Sendable {
  case absolutist
  case anger
  case anxiety
  case confused
  case death
  case down
  case health
  case lowEnergy
  case positive
  case sad
} }
open class SRMediaEvent: NSObject, @unchecked Sendable {
  open var mediaIdentifier: String = ""
  open var eventType: SRMediaEventType = .onScreen
}
public enum SRMediaEventType: Int, Sendable {
  case onScreen = 1
  case offScreen = 2
}
open class SRMessagesUsageReport: NSObject, @unchecked Sendable {
  open var duration: TimeInterval = 0
  open var totalIncomingMessages: Int = 0
  open var totalOutgoingMessages: Int = 0
  open var totalUniqueContacts: Int = 0
}
open class SRPhoneUsageReport: NSObject, @unchecked Sendable {
  open var duration: TimeInterval = 0
  open var totalIncomingCalls: Int = 0
  open var totalOutgoingCalls: Int = 0
  open var totalPhoneCallDuration: TimeInterval = 0
  open var totalUniqueContacts: Int = 0
}
open class SRVisit: NSObject, @unchecked Sendable {
  open var identifier: UUID = UUID()
  private var _arrivalDateInterval: DateInterval?; open var arrivalDateInterval: DateInterval { get { if let it = _arrivalDateInterval { return it }; let it: DateInterval = DateInterval(); _arrivalDateInterval = it; return it } set { _arrivalDateInterval = newValue } }
  private var _departureDateInterval: DateInterval?; open var departureDateInterval: DateInterval { get { if let it = _departureDateInterval { return it }; let it: DateInterval = DateInterval(); _departureDateInterval = it; return it } set { _departureDateInterval = newValue } }
  private var _distanceFromHome: CLLocationDistance?; open var distanceFromHome: CLLocationDistance { get { _distanceFromHome ?? _missing() } set { _distanceFromHome = newValue } }
  open var locationCategory: SRVisit.LocationCategory = .unknown
}
extension SRVisit { public enum LocationCategory: Int, Sendable {
  case gym
  case home
  case school
  case unknown
  case work
} }
open class SRWristDetection: NSObject, @unchecked Sendable {
  open var crownOrientation: SRWristDetection.CrownOrientation = .left
  open var onWrist: Bool = false
  open var onWristDate: Date? = nil
  open var offWristDate: Date? = nil
  open var wristLocation: SRWristDetection.WristLocation = .left
}
extension SRWristDetection { public enum CrownOrientation: Int, Sendable {
  case left
  case right
} }
extension SRWristDetection { public enum WristLocation: Int, Sendable {
  case left
  case right
} }
open class SRDeletionRecord: NSObject, @unchecked Sendable {
  open var reason: SRDeletionReason = .ageLimit
  private var _startTime: SRAbsoluteTime?; open var startTime: SRAbsoluteTime { get { _startTime ?? _missing() } set { _startTime = newValue } }
  private var _endTime: SRAbsoluteTime?; open var endTime: SRAbsoluteTime { get { _endTime ?? _missing() } set { _endTime = newValue } }
}
public enum SRDeletionReason: Int, Sendable {
  case ageLimit = 2
  case lowDiskSpace = 1
  case noInterestedClients = 3
  case systemInitiated = 4
  case userInitiated = 0
}
open class SRSpeechMetrics: NSObject, @unchecked Sendable {
  open var sessionIdentifier: String = ""
  open var sessionFlags: SRSpeechMetrics.SessionFlags = []
  open var timeSinceAudioStart: TimeInterval = 0
  open var timestamp: Date = Date(timeIntervalSince1970: 0)
  open var audioLevel: SRAudioLevel? = nil
  open var speechRecognition: SFSpeechRecognitionResult? = nil
  open var soundClassification: SNClassificationResult? = nil
  open var speechExpression: SRSpeechExpression? = nil
}
extension SRSpeechMetrics { public struct SessionFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let bypassVoiceProcessing = SessionFlags(rawValue: 1 << 0)
} }
open class SRAudioLevel: NSObject, @unchecked Sendable {
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  open var loudness: Double = 0
}
open class SRSpeechExpression: NSObject, @unchecked Sendable {
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  open var version: String = ""
  open var confidence: Double = 0
  open var mood: Double = 0
  open var valence: Double = 0
  open var activation: Double = 0
  open var dominance: Double = 0
}
open class SRFaceMetrics: NSObject, @unchecked Sendable {
  open var sessionIdentifier: String = ""
  open var context: SRFaceMetrics.Context = []
  open var version: String = ""
  private var _faceAnchor: ARFaceAnchor?; open var faceAnchor: ARFaceAnchor { get { _faceAnchor ?? _missing() } set { _faceAnchor = newValue } }
  open var partialFaceExpressions: [SRFaceMetricsExpression] = []
  open var wholeFaceExpressions: [SRFaceMetricsExpression] = []
}
extension SRFaceMetrics { public struct Context: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let deviceUnlock = Context(rawValue: 1 << 0)
  public static let messagingAppUsage = Context(rawValue: 1 << 1)
} }
open class SRFaceMetricsExpression: NSObject, @unchecked Sendable {
  open var value: Double = 0
  open var identifier: String = ""
}
open class SRWristTemperatureSession: NSObject, @unchecked Sendable {
  open var startDate: Date = Date(timeIntervalSince1970: 0)
  open var duration: TimeInterval = 0
  open var version: String = ""
}
open class SRWristTemperature: NSObject, @unchecked Sendable {
  open var timestamp: Date = Date(timeIntervalSince1970: 0)
  private var _value: Measurement<UnitTemperature>?; open var value: Measurement<UnitTemperature> { get { if let it = _value { return it }; let it: Measurement<UnitTemperature> = Measurement(value: 0, unit: .baseUnit()); _value = it; return it } set { _value = newValue } }
  private var _errorEstimate: Measurement<UnitTemperature>?; open var errorEstimate: Measurement<UnitTemperature> { get { if let it = _errorEstimate { return it }; let it: Measurement<UnitTemperature> = Measurement(value: 0, unit: .baseUnit()); _errorEstimate = it; return it } set { _errorEstimate = newValue } }
  open var condition: SRWristTemperature.Condition = []
}
extension SRWristTemperature { public struct Condition: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let offWrist = Condition(rawValue: 1 << 0)
  public static let onCharger = Condition(rawValue: 1 << 1)
  public static let inMotion = Condition(rawValue: 1 << 2)
} }
open class SRElectrocardiogramSample: NSObject, @unchecked Sendable {
  open var date: Date = Date(timeIntervalSince1970: 0)
  private var _frequency: Measurement<UnitFrequency>?; open var frequency: Measurement<UnitFrequency> { get { if let it = _frequency { return it }; let it: Measurement<UnitFrequency> = Measurement(value: 0, unit: .baseUnit()); _frequency = it; return it } set { _frequency = newValue } }
  open var lead: SRElectrocardiogramSample.Lead = .leftArmMinusRightArm
  private var _session: SRElectrocardiogramSession?; open var session: SRElectrocardiogramSession { get { if let it = _session { return it }; let it: SRElectrocardiogramSession = SRElectrocardiogramSession(); _session = it; return it } set { _session = newValue } }
  open var data: [SRElectrocardiogramData] = []
}
extension SRElectrocardiogramSample { public enum Lead: Int, Sendable {
  case leftArmMinusRightArm
  case rightArmMinusLeftArm
} }
open class SRElectrocardiogramSession: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var sessionGuidance: SRElectrocardiogramSession.SessionGuidance = .guided
  open var state: SRElectrocardiogramSession.State = .begin
}
extension SRElectrocardiogramSession { public enum SessionGuidance: Int, Sendable {
  case guided
  case unguided
} }
extension SRElectrocardiogramSession { public enum State: Int, Sendable {
  case begin
  case active
  case end
} }
open class SRElectrocardiogramData: NSObject, @unchecked Sendable {
  open var flags: SRElectrocardiogramData.Flags = []
  private var _value: Measurement<UnitElectricPotentialDifference>?; open var value: Measurement<UnitElectricPotentialDifference> { get { if let it = _value { return it }; let it: Measurement<UnitElectricPotentialDifference> = Measurement(value: 0, unit: .baseUnit()); _value = it; return it } set { _value = newValue } }
}
extension SRElectrocardiogramData { public struct Flags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let crownTouched = Flags(rawValue: 1 << 0)
  public static let signalInvalid = Flags(rawValue: 1 << 1)
} }
open class SRPhotoplethysmogramSample: NSObject, @unchecked Sendable {
  open var startDate: Date = Date(timeIntervalSince1970: 0)
  open var nanosecondsSinceStart: Int64 = 0
  open var usage: [SRPhotoplethysmogramSample.Usage] = []
  open var opticalSamples: [SRPhotoplethysmogramOpticalSample] = []
  open var accelerometerSamples: [SRPhotoplethysmogramAccelerometerSample] = []
  open var temperature: Measurement<UnitTemperature>? = nil
}
extension SRPhotoplethysmogramSample { public struct Usage: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let foregroundHeartRate = Usage(rawValue: "foregroundHeartRate")
  public static let deepBreathing = Usage(rawValue: "deepBreathing")
  public static let foregroundBloodOxygen = Usage(rawValue: "foregroundBloodOxygen")
  public static let backgroundSystem = Usage(rawValue: "backgroundSystem")
} }
open class SRPhotoplethysmogramOpticalSample: NSObject, @unchecked Sendable {
  open var emitter: Int = 0
  open var activePhotodiodeIndexes: IndexSet = IndexSet()
  open var signalIdentifier: Int = 0
  private var _nominalWavelength: Measurement<UnitLength>?; open var nominalWavelength: Measurement<UnitLength> { get { if let it = _nominalWavelength { return it }; let it: Measurement<UnitLength> = Measurement(value: 0, unit: .baseUnit()); _nominalWavelength = it; return it } set { _nominalWavelength = newValue } }
  private var _effectiveWavelength: Measurement<UnitLength>?; open var effectiveWavelength: Measurement<UnitLength> { get { if let it = _effectiveWavelength { return it }; let it: Measurement<UnitLength> = Measurement(value: 0, unit: .baseUnit()); _effectiveWavelength = it; return it } set { _effectiveWavelength = newValue } }
  private var _samplingFrequency: Measurement<UnitFrequency>?; open var samplingFrequency: Measurement<UnitFrequency> { get { if let it = _samplingFrequency { return it }; let it: Measurement<UnitFrequency> = Measurement(value: 0, unit: .baseUnit()); _samplingFrequency = it; return it } set { _samplingFrequency = newValue } }
  open var nanosecondsSinceStart: Int64 = 0
  open var conditions: [SRPhotoplethysmogramOpticalSample.Condition] = []
  open var noiseTerms: SRPhotoplethysmogramOpticalSample.NoiseTerms? = nil
  open var normalizedReflectance: Double? = nil
}
extension SRPhotoplethysmogramOpticalSample { public struct Condition: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let signalSaturation = Condition(rawValue: "signalSaturation")
  public static let unreliableNoise = Condition(rawValue: "unreliableNoise")
} }
extension SRPhotoplethysmogramOpticalSample { public struct NoiseTerms: @unchecked Sendable {
  public var whiteNoise: Double = 0
  public var pinkNoise: Double = 0
  public var backgroundNoise: Double = 0
  public var backgroundNoiseOffset: Double = 0
  init() {}
} }
open class SRPhotoplethysmogramAccelerometerSample: NSObject, @unchecked Sendable {
  open var nanosecondsSinceStart: Int64 = 0
  private var _samplingFrequency: Measurement<UnitFrequency>?; open var samplingFrequency: Measurement<UnitFrequency> { get { if let it = _samplingFrequency { return it }; let it: Measurement<UnitFrequency> = Measurement(value: 0, unit: .baseUnit()); _samplingFrequency = it; return it } set { _samplingFrequency = newValue } }
  private var _x: Measurement<UnitAcceleration>?; open var x: Measurement<UnitAcceleration> { get { if let it = _x { return it }; let it: Measurement<UnitAcceleration> = Measurement(value: 0, unit: .baseUnit()); _x = it; return it } set { _x = newValue } }
  private var _y: Measurement<UnitAcceleration>?; open var y: Measurement<UnitAcceleration> { get { if let it = _y { return it }; let it: Measurement<UnitAcceleration> = Measurement(value: 0, unit: .baseUnit()); _y = it; return it } set { _y = newValue } }
  private var _z: Measurement<UnitAcceleration>?; open var z: Measurement<UnitAcceleration> { get { if let it = _z { return it }; let it: Measurement<UnitAcceleration> = Measurement(value: 0, unit: .baseUnit()); _z = it; return it } set { _z = newValue } }
}
open class SRAcousticSettings: NSObject, @unchecked Sendable {
  private var _accessibilitySettings: SRAcousticSettings.Accessibility?; open var accessibilitySettings: SRAcousticSettings.Accessibility { get { if let it = _accessibilitySettings { return it }; let it: SRAcousticSettings.Accessibility = SRAcousticSettings.Accessibility(); _accessibilitySettings = it; return it } set { _accessibilitySettings = newValue } }
  open var audioExposureSampleLifetime: SRAcousticSettings.SampleLifetime = .eightDays
  open var headphoneSafetyAudioLevel: Double? = nil
  open var isEnvironmentalSoundMeasurementsEnabled: Bool = false
  private var _musicEQSettings: SRAcousticSettings.MusicEQ?; open var musicEQSettings: SRAcousticSettings.MusicEQ { get { if let it = _musicEQSettings { return it }; let it: SRAcousticSettings.MusicEQ = SRAcousticSettings.MusicEQ(); _musicEQSettings = it; return it } set { _musicEQSettings = newValue } }
}
extension SRAcousticSettings { open class Accessibility: NSObject, @unchecked Sendable {
  private var _backgroundSounds: SRAcousticSettings.Accessibility.BackgroundSounds?; open var backgroundSounds: SRAcousticSettings.Accessibility.BackgroundSounds { get { if let it = _backgroundSounds { return it }; let it: SRAcousticSettings.Accessibility.BackgroundSounds = SRAcousticSettings.Accessibility.BackgroundSounds(); _backgroundSounds = it; return it } set { _backgroundSounds = newValue } }
  private var _headphoneAccommodations: SRAcousticSettings.Accessibility.HeadphoneAccommodations?; open var headphoneAccommodations: SRAcousticSettings.Accessibility.HeadphoneAccommodations { get { if let it = _headphoneAccommodations { return it }; let it: SRAcousticSettings.Accessibility.HeadphoneAccommodations = SRAcousticSettings.Accessibility.HeadphoneAccommodations(); _headphoneAccommodations = it; return it } set { _headphoneAccommodations = newValue } }
  open var isMonoAudioEnabled: Bool = false
  open var leftRightBalance: Double = 0
} }
extension SRAcousticSettings.Accessibility { open class BackgroundSounds: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = false
  open var isPlayWithMediaEnabled: Bool = false
  open var isStopOnLockEnabled: Bool = false
  open var relativeVolume: Double = 0
  open var relativeVolumeWithMedia: Double = 0
  open var soundName: SRAcousticSettings.Accessibility.BackgroundSounds.Name = .airplane
} }
extension SRAcousticSettings.Accessibility.BackgroundSounds { public enum Name: Int, Sendable {
  case airplane
  case babble
  case balancedNoise
  case boat
  case brightNoise
  case bus
  case darkNoise
  case fire
  case night
  case ocean
  case quietNight
  case rain
  case rainOnRoof
  case steam
  case stream
  case train
} }
extension SRAcousticSettings.Accessibility { open class HeadphoneAccommodations: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = false
  open var mediaEnhanceApplication: SRAcousticSettings.Accessibility.HeadphoneAccommodations.MediaEnhanceApplication = .none
  open var mediaEnhanceBoosting: SRAcousticSettings.Accessibility.HeadphoneAccommodations.MediaEnhanceBoosting = .none
  open var mediaEnhanceTuning: SRAcousticSettings.Accessibility.HeadphoneAccommodations.MediaEnhanceTuning = .none
} }
extension SRAcousticSettings.Accessibility.HeadphoneAccommodations { public enum MediaEnhanceApplication: Int, Sendable {
  case media
  case none
  case phone
  case phoneAndMedia
} }
extension SRAcousticSettings.Accessibility.HeadphoneAccommodations { public enum MediaEnhanceBoosting: Int, Sendable {
  case moderate
  case none
  case slight
  case strong
} }
extension SRAcousticSettings.Accessibility.HeadphoneAccommodations { public enum MediaEnhanceTuning: Int, Sendable {
  case balancedTone
  case brightness
  case none
  case vocalRange
} }
extension SRAcousticSettings { open class MusicEQ: NSObject, @unchecked Sendable {
  open var isLateNightModeEnabled: Bool = false
  open var isSoundCheckEnabled: Bool = false
} }
extension SRAcousticSettings { public enum SampleLifetime: Int, Sendable {
  case eightDays
  case untilUserDeletes
} }
open class SRHeadphoneSettings: NSObject, @unchecked Sendable {
  open var adaptiveAudioStrength: SRHeadphoneSettings.AdaptiveAudioStrength = .high
  open var conversationAwarenessEnabled: SRHeadphoneSettings.SettingEnablement = .unsupported
  open var hearingAssistance: SRHeadphoneSettings.HearingAssistance? = nil
  open var listeningMode: SRHeadphoneSettings.ListeningMode = .activeNoiseCancelling
  open var personalizedSpatialAudioEnabled: SRHeadphoneSettings.SettingEnablement = .unsupported
  open var personalizedVolumeEnabled: SRHeadphoneSettings.SettingEnablement = .unsupported
  open var spatialAudioEnabled: SRHeadphoneSettings.SettingEnablement = .unsupported
}
extension SRHeadphoneSettings { open class HearingAssistance: NSObject, @unchecked Sendable {
  open var adjustMediaEnabled: SRHeadphoneSettings.SettingEnablement = .unsupported
  open var adjustVoiceEnabled: SRHeadphoneSettings.SettingEnablement = .unsupported
  open var ambientNoiseReduction: Double = 0
  open var conversationBoostEnabled: SRHeadphoneSettings.SettingEnablement = .unsupported
  open var hearingAidAmplification: Double = 0
  open var hearingAidBalance: Double = 0
  open var hearingAidEnabled: SRHeadphoneSettings.SettingEnablement = .unsupported
  open var hearingAidTone: Double = 0
  open var hearingProtectionEnabled: SRHeadphoneSettings.SettingEnablement = .unsupported
  open var mediaAssistEnabled: SRHeadphoneSettings.SettingEnablement = .unsupported
} }
extension SRHeadphoneSettings { public enum AdaptiveAudioStrength: UInt32, Sendable {
  case high
  case low
  case medium
} }
extension SRHeadphoneSettings { public enum ListeningMode: Int, Sendable {
  case activeNoiseCancelling
  case autoActiveNoiseCancelling
  case normal
  case transparency
} }
extension SRHeadphoneSettings { public enum SettingEnablement: Int, Sendable {
  case disabled
  case enabled
  case unsupported
} }
open class SRReader: NSObject, @unchecked Sendable {
  open var authorizationStatus: SRAuthorizationStatus = .notDetermined
  open var devices: [SRDevice] = []
  open func startRecording() async throws { throw _unavailable() }
  open func stopRecording() async throws { throw _unavailable() }
}
open class SRSleepSession: NSObject, @unchecked Sendable {
  open var duration: TimeInterval = 0
  open var identifier: String = ""
  open var startDate: Date = Date(timeIntervalSince1970: 0)
}
open class SRSourceDevice: NSObject, @unchecked Sendable {
  open var firmwareVersion: String? = nil
  open var hardwareVersion: String? = nil
  open var localIdentifier: String = ""
  open var manufacturer: String? = nil
  open var model: String? = nil
}
public protocol SRDataSensor {
  associatedtype Sample
  static var accelerometer: SRAccelerometerSensor { get }
  static var acousticSettings: SRAcousticSettingsSensor { get }
  static var ambientLight: SRAmbientLightSensor { get }
  static var ambientPressure: SRAmbientPressureSensor { get }
  static var deviceUsage: SRDeviceUsageSensor { get }
  static var electrocardiogram: SRElectrocardiogramSensor { get }
  static var faceMetrics: SRFaceMetricsSensor { get }
  static var headphoneMotion: SRHeadphoneMotionSensor { get }
  static var headphoneSettings: SRHeadphoneSettingsSensor { get }
  static var heartRate: SRHeartRateSensor { get }
  static var keyboardMetrics: SRKeyboardMetricsSensor { get }
  static var mediaEvents: SRMediaEventsSensor { get }
  static var messagesUsage: SRMessagesUsageSensor { get }
  static var odometer: SROdometerSensor { get }
  static var onWristState: SROnWristStateSensor { get }
  static var pedometerData: SRPedometerDataSensor { get }
  static var phoneUsage: SRPhoneUsageSensor { get }
  static var photoplethysmogram: SRPhotoplethysmogramSensor { get }
  static var rotationRate: SRRotationRateSensor { get }
  static var siriSpeechMetrics: SRSiriSpeechMetricsSensor { get }
  static var sleepSessions: SRSleepSessionsSensor { get }
  static var telephonySpeechMetrics: SRTelephonySpeechMetricsSensor { get }
  static var visits: SRVisitsSensor { get }
  static var wristTemperature: SRWristTemperatureSensor { get }
}
public struct SRAccelerometerSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRAcousticSettingsSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRAmbientLightSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRAmbientPressureSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRDeviceUsageSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRElectrocardiogramSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRFaceMetricsSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRFetchResponse: @unchecked Sendable {
  public var sourceDevice: SRSourceDevice? = nil
  private var _timestamp: SRAbsoluteTime?; public var timestamp: SRAbsoluteTime { get { _timestamp ?? _missing() } set { _timestamp = newValue } }
  init() {}
}
public struct SRHeadphoneMotionSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRHeadphoneSettingsSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRHeartRateSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRKeyboardMetricsSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRMediaEventsSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRMessagesUsageSensor: @unchecked Sendable {
  public init() {  }
}
public struct SROdometerSensor: @unchecked Sendable {
  public init() {  }
}
public struct SROnWristStateSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRPedometerDataSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRPhoneUsageSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRPhotoplethysmogramSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRRotationRateSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRSiriSpeechMetricsSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRSleepSessionsSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRTelephonySpeechMetricsSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRVisitsSensor: @unchecked Sendable {
  public init() {  }
}
public struct SRWristTemperatureSensor: @unchecked Sendable {
  public init() {  }
}
public let SRErrorDomain: String = "SRErrorDomain"
public let SR_ARKIT_SUPPORTED: Int32 = 0
