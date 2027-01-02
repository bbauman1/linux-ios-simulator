// The names of Apple's ExposureNotification, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("ExposureNotification: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class ENManager: NSObject, @unchecked Sendable {
  open var activityHandler: ENActivityHandler? = nil
  open var exposureNotificationStatus: ENStatus = .unknown
  open var exposureNotificationEnabled: Bool = false
  public static var authorizationStatus: ENAuthorizationStatus { .unknown }
  open var dispatchQueue: DispatchQueue = .main
  open var diagnosisKeysAvailableHandler: ENDiagnosisKeysAvailableHandler? = nil
  open var invalidationHandler: (() -> Void)? = nil
  open func activate(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func setExposureNotificationEnabled(_ a: Bool, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func detectExposures(configuration: ENExposureConfiguration, diagnosisKeyURLs: [URL], completionHandler: @escaping ENDetectExposuresHandler) -> Progress { Progress(totalUnitCount: 0) }
  open func detectExposures(configuration: ENExposureConfiguration, completionHandler: @escaping ENDetectExposuresHandler) -> Progress { Progress(totalUnitCount: 0) }
  open func getExposureWindows(summary: ENExposureDetectionSummary, completionHandler: @escaping ENGetExposureWindowsHandler) -> Progress { Progress(totalUnitCount: 0) }
  open func getUserTraveled(completionHandler: @escaping (Bool, (any Error)?) -> Void) { completionHandler(false, _unavailable()) }
  open func getExposureInfo(summary: ENExposureDetectionSummary, userExplanation: String, completionHandler: @escaping ENGetExposureInfoHandler) -> Progress { Progress(totalUnitCount: 0) }
  open func getDiagnosisKeys(completionHandler: @escaping ([ENTemporaryExposureKey]?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func getTestDiagnosisKeys(completionHandler: @escaping ([ENTemporaryExposureKey]?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func requestPreAuthorizedDiagnosisKeys(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func preAuthorizeDiagnosisKeys(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func invalidate() {  }
  open func activate() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in activate(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func setExposureNotificationEnabled(_ a: Bool) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in setExposureNotificationEnabled(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  @discardableResult open func getUserTraveled() async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in getUserTraveled(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
  open func getDiagnosisKeys() async throws -> [ENTemporaryExposureKey] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[ENTemporaryExposureKey], any Error>) in getDiagnosisKeys(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func getTestDiagnosisKeys() async throws -> [ENTemporaryExposureKey] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[ENTemporaryExposureKey], any Error>) in getTestDiagnosisKeys(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func requestPreAuthorizedDiagnosisKeys() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in requestPreAuthorizedDiagnosisKeys(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func preAuthorizeDiagnosisKeys() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in preAuthorizeDiagnosisKeys(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public typealias ENActivityHandler = (ENActivityFlags) -> Void
public struct ENActivityFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let periodicRun = ENActivityFlags(rawValue: 4)
  public static let preAuthorizedKeyReleaseNotificationTapped = ENActivityFlags(rawValue: 8)
  public static let reserved1 = ENActivityFlags(rawValue: 1)
  public static let reserved2 = ENActivityFlags(rawValue: 2)
}
public typealias ENDetectExposuresHandler = (ENExposureDetectionSummary?, (any Error)?) -> Void
public typealias ENGetExposureWindowsHandler = ([ENExposureWindow]?, (any Error)?) -> Void
public typealias ENGetUserTraveledHandler = (Bool, (any Error)?) -> Void
public typealias ENGetExposureInfoHandler = ([ENExposureInfo]?, (any Error)?) -> Void
public typealias ENGetDiagnosisKeysHandler = ([ENTemporaryExposureKey]?, (any Error)?) -> Void
open class ENTemporaryExposureKey: NSObject, @unchecked Sendable {
  open var transmissionRiskLevel: ENRiskLevel = 0
  open var rollingPeriod: ENIntervalNumber = 0
  open var keyData: Data = Data()
  open var rollingStartNumber: ENIntervalNumber = 0
}
public typealias ENIntervalNumber = UInt32
public typealias ENDiagnosisKeysAvailableHandler = ([ENTemporaryExposureKey]) -> Void
open class ENExposureConfiguration: NSObject, @unchecked Sendable {
  open var attenuationDurationThresholds: [NSNumber] = []
  open var immediateDurationWeight: Double = 0
  open var mediumDurationWeight: Double = 0
  open var nearDurationWeight: Double = 0
  open var otherDurationWeight: Double = 0
  open var daysSinceLastExposureThreshold: Int = 0
  open var infectiousnessForDaysSinceOnsetOfSymptoms: [NSNumber : NSNumber]? = nil
  open var infectiousnessHighWeight: Double = 0
  open var infectiousnessStandardWeight: Double = 0
  open var reportTypeConfirmedClinicalDiagnosisWeight: Double = 0
  open var reportTypeConfirmedTestWeight: Double = 0
  open var reportTypeRecursiveWeight: Double = 0
  open var reportTypeSelfReportedWeight: Double = 0
  open var reportTypeNoneMap: ENDiagnosisReportType = .unknown
  open var attenuationLevelValues: [NSNumber] = []
  open var daysSinceLastExposureLevelValues: [NSNumber] = []
  open var durationLevelValues: [NSNumber] = []
  open var transmissionRiskLevelValues: [NSNumber] = []
  open var metadata: [AnyHashable : Any]? = nil
  open var minimumRiskScore: ENRiskScore = 0
  open var minimumRiskScoreFullRange: Double = 0
  open var attenuationWeight: Double = 0
  open var daysSinceLastExposureWeight: Double = 0
  open var durationWeight: Double = 0
  open var transmissionRiskWeight: Double = 0
}
open class ENExposureInfo: NSObject, @unchecked Sendable {
  open var attenuationDurations: [NSNumber] = []
  open var attenuationValue: ENAttenuation = 0
  open var date: Date = Date(timeIntervalSince1970: 0)
  open var duration: TimeInterval = 0
  open var totalRiskScore: ENRiskScore = 0
  open var totalRiskScoreFullRange: Double = 0
  open var transmissionRiskLevel: ENRiskLevel = 0
  open var metadata: [AnyHashable : Any]? = nil
  open var daysSinceOnsetOfSymptoms: Int = 0
  open var diagnosisReportType: ENDiagnosisReportType = .unknown
}
public typealias ENAttenuation = UInt8
public typealias ENRiskScore = UInt8
public typealias ENRiskLevel = UInt8
public typealias ENRiskLevelValue = Double
open class ENExposureWindow: NSObject, @unchecked Sendable {
  open var calibrationConfidence: ENCalibrationConfidence = .high
  open var date: Date = Date(timeIntervalSince1970: 0)
  open var diagnosisReportType: ENDiagnosisReportType = .unknown
  open var infectiousness: ENInfectiousness = .none
  open var scanInstances: [ENScanInstance] = []
  open var variantOfConcernType: ENVariantOfConcernType = .type1
}
public enum ENVariantOfConcernType: UInt32, Sendable {
  case type1 = 1
  case type2 = 2
  case type3 = 3
  case type4 = 4
  case typeUnknown = 0
}
open class ENScanInstance: NSObject, @unchecked Sendable {
  open var minimumAttenuation: ENAttenuation = 0
  open var secondsSinceLastScan: Int = 0
  open var typicalAttenuation: ENAttenuation = 0
}
public enum ENCalibrationConfidence: UInt8, Sendable {
  case high = 3
  case medium = 2
  case low = 1
  case lowest = 0
}
public enum ENDiagnosisReportType: UInt32, Sendable {
  case confirmedClinicalDiagnosis = 2
  case confirmedTest = 1
  case recursive = 4
  case revoked = 5
  case selfReported = 3
  case unknown = 0
}
public enum ENInfectiousness: UInt32, Sendable {
  case high = 2
  case none = 0
  case standard = 1
}
open class ENExposureDetectionSummary: NSObject, @unchecked Sendable {
  open var attenuationDurations: [NSNumber] = []
  open var daysSinceLastExposure: Int = 0
  open var matchedKeyCount: UInt64 = 0
  open var maximumRiskScore: ENRiskScore = 0
  open var maximumRiskScoreFullRange: Double = 0
  open var riskScoreSumFullRange: Double = 0
  open var metadata: [AnyHashable : Any]? = nil
  open var daySummaries: [ENExposureDaySummary] = []
}
open class ENExposureDaySummary: NSObject, @unchecked Sendable {
  open var date: Date = Date(timeIntervalSince1970: 0)
  open var confirmedClinicalDiagnosisSummary: ENExposureSummaryItem? = nil
  open var confirmedTestSummary: ENExposureSummaryItem? = nil
  open var recursiveSummary: ENExposureSummaryItem? = nil
  open var selfReportedSummary: ENExposureSummaryItem? = nil
  private var _daySummary: ENExposureSummaryItem?; open var daySummary: ENExposureSummaryItem { get { if let it = _daySummary { return it }; let it: ENExposureSummaryItem = ENExposureSummaryItem(); _daySummary = it; return it } set { _daySummary = newValue } }
}
open class ENExposureSummaryItem: NSObject, @unchecked Sendable {
  open var maximumScore: Double = 0
  open var scoreSum: Double = 0
  open var weightedDurationSum: TimeInterval = 0
}
public enum ENAuthorizationStatus: Int, Sendable {
  case authorized = 3
  case notAuthorized = 2
  case restricted = 1
  case unknown = 0
}
public enum ENStatus: Int, Sendable {
  case active = 1
  case bluetoothOff = 3
  case disabled = 2
  case restricted = 4
  case unknown = 0
  case paused = 5
  case unauthorized = 6
}
public struct ENError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "ENErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var apiMisuse: ENError.Code { .apiMisuse }
  public static var badFormat: ENError.Code { .badFormat }
  public static var badParameter: ENError.Code { .badParameter }
  public static var bluetoothOff: ENError.Code { .bluetoothOff }
  public static var insufficientMemory: ENError.Code { .insufficientMemory }
  public static var insufficientStorage: ENError.Code { .insufficientStorage }
  public static var `internal`: ENError.Code { .`internal` }
  public static var invalidated: ENError.Code { .invalidated }
  public static var notAuthorized: ENError.Code { .notAuthorized }
  public static var notEnabled: ENError.Code { .notEnabled }
  public static var notEntitled: ENError.Code { .notEntitled }
  public static var rateLimited: ENError.Code { .rateLimited }
  public static var restricted: ENError.Code { .restricted }
  public static var unknown: ENError.Code { .unknown }
  public static var unsupported: ENError.Code { .unsupported }
  public static var dataInaccessible: ENError.Code { .dataInaccessible }
  public static var travelStatusNotAvailable: ENError.Code { .travelStatusNotAvailable }
}
extension ENError { public enum Code: Int, Sendable {
  /// `catch ENError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? ENError)?.code == code }
  case apiMisuse
  case badFormat
  case badParameter
  case restricted
  case bluetoothOff
  case insufficientMemory
  case insufficientStorage
  case `internal`
  case invalidated
  case notAuthorized
  case notEnabled
  case notEntitled
  case rateLimited
  case unknown
  case unsupported
  case dataInaccessible
  case travelStatusNotAvailable
} }
public typealias ENErrorHandler = ((any Error)?) -> Void
public typealias ENErrorOutType = UnsafeMutablePointer<NSError?>
public let ENDaysSinceOnsetOfSymptomsUnknown: Int = 9223372036854775807
public let ENAttenuationMax: Int = 255
public let ENAttenuationMin: Int = 0
public let ENRiskLevelMin: Int = 0
public let ENRiskLevelMax: Int = 7
public let ENRiskLevelValueMin: Int = 0
public let ENRiskLevelValueMax: Int = 8
public let ENRiskScoreMin: Int = 0
public let ENRiskScoreMax: Int = 255
public let ENRiskWeightMin: Int = 0
public let ENRiskWeightMax: Int = 100
public let ENRiskWeightDefault: Int = 1
public let ENErrorDomain: String = "ENErrorDomain"
public let ENRiskWeightDefaultV2: Int = 100
public let ENRiskWeightMaxV2: Int = 250
public let EN_FEATURE_GENERAL: Int32 = 1
