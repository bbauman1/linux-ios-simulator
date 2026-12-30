// Names of HealthKit that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("HealthKit: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("HealthKit: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension HKHealthStore {
  public func requestPerObjectReadAuthorization(for a: HKObjectType, predicate: NSPredicate? = nil, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func handleAuthorizationForExtension(completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func getEarliestAuthorizedSampleDate(for a: Set<HKObjectType>, completion: @escaping ([HKObjectType : Date]?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  public func preferredWorkoutZoneConfiguration(for a: HKQuantityType) async throws -> HKWorkoutZoneConfiguration? { throw _unavailable() }
  public func recoverActiveWorkoutSession(completion: @escaping (HKWorkoutSession?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  public func startWatchApp(with: HKWorkoutConfiguration, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func pause(_ a: HKWorkoutSession) { _idle() }
  public func resumeWorkoutSession(_ a: HKWorkoutSession) { _idle() }
  public func recalibrateEstimates(sampleType: HKSampleType, date: Date, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func add(_ a: [HKSample], to: HKWorkout, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func start(_ a: HKWorkoutSession) { _idle() }
  public func end(_ a: HKWorkoutSession) { _idle() }
  public func relateWorkoutEffortSample(_ a: HKSample, with: HKWorkout, activity: HKWorkoutActivity? = nil, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func unrelateWorkoutEffortSample(_ a: HKSample, from: HKWorkout, activity: HKWorkoutActivity? = nil, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func getRequestStatusForAuthorization(toShare: Set<HKSampleType>, read: Set<HKObjectType>) async throws -> HKAuthorizationRequestStatus { try await withCheckedThrowingContinuation { (done: CheckedContinuation<HKAuthorizationRequestStatus, any Error>) in getRequestStatusForAuthorization(toShare: toShare, read: read, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func requestPerObjectReadAuthorization(for a: HKObjectType, predicate: NSPredicate? = nil) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in requestPerObjectReadAuthorization(for: a, predicate: predicate, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func handleAuthorizationForExtension() async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in handleAuthorizationForExtension(completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  public func getEarliestAuthorizedSampleDate(for a: Set<HKObjectType>) async throws -> [HKObjectType : Date] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[HKObjectType : Date], any Error>) in getEarliestAuthorizedSampleDate(for: a, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  @discardableResult public func disableBackgroundDelivery(for a: HKObjectType) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in disableBackgroundDelivery(for: a, withCompletion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func disableAllBackgroundDelivery() async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in disableAllBackgroundDelivery(completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  public func recoverActiveWorkoutSession() async throws -> HKWorkoutSession { try await withCheckedThrowingContinuation { (done: CheckedContinuation<HKWorkoutSession, any Error>) in recoverActiveWorkoutSession(completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  @discardableResult public func startWatchApp(with: HKWorkoutConfiguration) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in startWatchApp(with: with, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func recalibrateEstimates(sampleType: HKSampleType, date: Date) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in recalibrateEstimates(sampleType: sampleType, date: date, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func add(_ a: [HKSample], to: HKWorkout) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in add(a, to: to, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func relateWorkoutEffortSample(_ a: HKSample, with: HKWorkout, activity: HKWorkoutActivity? = nil) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in relateWorkoutEffortSample(a, with: with, activity: activity, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func unrelateWorkoutEffortSample(_ a: HKSample, from: HKWorkout, activity: HKWorkoutActivity? = nil) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in unrelateWorkoutEffortSample(a, from: from, activity: activity, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
extension HKHealthStore { public struct HKUserPreferencesDidChangeMessage: @unchecked Sendable {
  init() {}
} }
public enum HKVO2MaxTestType: Int, Sendable {
  case maxExercise = 1
  case predictionSubMaxExercise = 2
  case predictionNonExercise = 3
  case predictionStepTest = 4
}
public enum HKHeartRateSensorLocation: Int, Sendable {
  case other
  case chest
  case wrist
  case finger
  case hand
  case earLobe
  case foot
}
public enum HKHeartRateMotionContext: Int, Sendable {
  case active = 2
  case notSet = 0
  case sedentary = 1
}
public enum HKBodyTemperatureSensorLocation: Int, Sendable {
  case other
  case armpit
  case body
  case ear
  case finger
  case gastroIntestinal
  case mouth
  case rectum
  case toe
  case earDrum
  case temporalArtery
  case forehead
}
public enum HKBloodGlucoseMealTime: Int, Sendable {
  case postprandial = 2
  case preprandial = 1
}
public enum HKInsulinDeliveryReason: Int, Sendable {
  case basal = 1
  case bolus = 2
}
public enum HKCategoryValueEnvironmentalAudioExposureEvent: Int, Sendable {
  case momentaryLimit = 1
}
public enum HKCategoryValueHeadphoneAudioExposureEvent: Int, Sendable {
  case sevenDayLimit = 1
}
public struct HKDocumentTypeIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let CDA = HKDocumentTypeIdentifier(rawValue: "HKDocumentTypeIdentifierCDA")
}
open class HKAttachment: NSObject, @unchecked Sendable {
  open var name: String = ""
  open var identifier: UUID = UUID()
  open var size: Int = 0
  open var creationDate: Date = Date(timeIntervalSince1970: 0)
  open var metadata: [String : Any]? = nil
}
extension HKAttachment { public struct AsyncBytes: @unchecked Sendable {
  init() {}
} }
open class HKAttachmentStore: NSObject, @unchecked Sendable {
  public convenience init(healthStore: HKHealthStore) { self.init() }
  open func getAttachments(for a: HKObject, completion: @escaping ([HKAttachment]?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  open func dataReader(for a: HKAttachment) -> HKAttachmentDataReader { _idle(); return HKAttachmentDataReader() }
  open func removeAttachment(_ a: HKAttachment, from: HKObject, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  open func getAttachments(for a: HKObject) async throws -> [HKAttachment] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[HKAttachment], any Error>) in getAttachments(for: a, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  @discardableResult open func removeAttachment(_ a: HKAttachment, from: HKObject) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in removeAttachment(a, from: from, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
open class HKAttachmentDataReader: NSObject, @unchecked Sendable {
  open var data: Data = Data()
  private var _bytes: HKAttachment.AsyncBytes?; open var bytes: HKAttachment.AsyncBytes { get { if let it = _bytes { return it }; let it: HKAttachment.AsyncBytes = HKAttachment.AsyncBytes(); _bytes = it; return it } set { _bytes = newValue } }
  private var _progress: Progress?; open var progress: Progress { get { if let it = _progress { return it }; let it: Progress = Progress(totalUnitCount: 0); _progress = it; return it } set { _progress = newValue } }
  private var _attachment: HKAttachment?; open var attachment: HKAttachment { get { if let it = _attachment { return it }; let it: HKAttachment = HKAttachment(); _attachment = it; return it } set { _attachment = newValue } }
}
public enum HKCategoryValueVaginalBleeding: Int, Sendable {
  case unspecified = 1
  case light = 2
  case medium = 3
  case heavy = 4
  case none = 5
}
public enum HKCategoryValueMenopausalState: Int, Sendable {
  case menopause = 1
  case perimenopause = 2
  case none = 3
}
public enum HKAppleSleepingBreathingDisturbancesClassification: Int, Sendable, CaseIterable {
  case elevated = 1
  case notElevated = 0
  public var minimum: HKQuantity { _missing() }
}
public struct HKClinicalTypeIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let allergyRecord = HKClinicalTypeIdentifier(rawValue: "HKClinicalTypeIdentifierAllergyRecord")
  public static let clinicalNoteRecord = HKClinicalTypeIdentifier(rawValue: "HKClinicalTypeIdentifierClinicalNoteRecord")
  public static let conditionRecord = HKClinicalTypeIdentifier(rawValue: "HKClinicalTypeIdentifierConditionRecord")
  public static let immunizationRecord = HKClinicalTypeIdentifier(rawValue: "HKClinicalTypeIdentifierImmunizationRecord")
  public static let labResultRecord = HKClinicalTypeIdentifier(rawValue: "HKClinicalTypeIdentifierLabResultRecord")
  public static let medicationRecord = HKClinicalTypeIdentifier(rawValue: "HKClinicalTypeIdentifierMedicationRecord")
  public static let procedureRecord = HKClinicalTypeIdentifier(rawValue: "HKClinicalTypeIdentifierProcedureRecord")
  public static let vitalSignRecord = HKClinicalTypeIdentifier(rawValue: "HKClinicalTypeIdentifierVitalSignRecord")
  public static let coverageRecord = HKClinicalTypeIdentifier(rawValue: "HKClinicalTypeIdentifierCoverageRecord")
}
public struct BufferedAsyncByteIterator: @unchecked Sendable {
  init() {}
}
public enum HKCategoryValueCervicalMucusQuality: Int, Sendable {
  case dry = 1
  case sticky = 2
  case creamy = 3
  case watery = 4
  case eggWhite = 5
}
public enum HKCategoryValueMenstrualFlow: Int, Sendable {
  case unspecified = 1
  case none = 5
  case light = 2
  case medium = 3
  case heavy = 4
}
public enum HKCategoryValueOvulationTestResult: Int, Sendable {
  case negative = 1
  case luteinizingHormoneSurge = 2
  case indeterminate = 3
  case estrogenSurge = 4
  public static var positive: HKCategoryValueOvulationTestResult { .negative }
}
public enum HKCategoryValueContraceptive: Int, Sendable {
  case unspecified = 1
  case implant = 2
  case injection = 3
  case intrauterineDevice = 4
  case intravaginalRing = 5
  case oral = 6
  case patch = 7
}
public enum HKCategoryValueAppetiteChanges: Int, Sendable {
  case decreased = 2
  case increased = 3
  case noChange = 1
  case unspecified = 0
}
public enum HKCategoryValueLowCardioFitnessEvent: Int, Sendable {
  case lowFitness = 1
}
public enum HKAppleWalkingSteadinessClassification: Int, Sendable, CaseIterable {
  case ok = 1
  case low = 2
  case veryLow = 3
  public var minimum: HKQuantity { _missing() }
  public var maximum: HKQuantity { _missing() }
}
public enum HKCategoryValueAppleWalkingSteadinessEvent: Int, Sendable {
  case initialLow = 1
  case initialVeryLow = 2
  case repeatLow = 3
  case repeatVeryLow = 4
}
public enum HKCategoryValuePregnancyTestResult: Int, Sendable {
  case positive = 2
  case negative = 1
  case indeterminate = 3
}
public enum HKCategoryValueProgesteroneTestResult: Int, Sendable {
  case positive = 2
  case negative = 1
  case indeterminate = 3
}
public enum HKCategoryValueAudioExposureEvent: Int, Sendable {
  case loudEnvironment = 1
}
public enum HKDevicePlacementSide: Int, Sendable {
  case central = 3
  case left = 1
  case right = 2
  case unknown = 0
}
public enum HKWeatherCondition: Int, Sendable {
  case none
  case clear
  case fair
  case partlyCloudy
  case mostlyCloudy
  case cloudy
  case foggy
  case haze
  case windy
  case blustery
  case smoky
  case dust
  case snow
  case hail
  case sleet
  case freezingDrizzle
  case freezingRain
  case mixedRainAndHail
  case mixedRainAndSnow
  case mixedRainAndSleet
  case mixedSnowAndSleet
  case drizzle
  case scatteredShowers
  case showers
  case thunderstorms
  case tropicalStorm
  case hurricane
  case tornado
}
public enum HKCyclingFunctionalThresholdPowerTestType: Int, Sendable {
  case maxExercise20Minute = 2
  case maxExercise60Minute = 1
  case predictionExercise = 4
  case rampTest = 3
}
public enum HKPhysicalEffortEstimationType: Int, Sendable {
  case activityLookup = 1
  case deviceSensed = 2
}
public enum HKWorkoutSwimmingLocationType: Int, Sendable {
  case openWater = 2
  case pool = 1
  case unknown = 0
}
public enum HKSwimmingStrokeStyle: Int, Sendable {
  case backstroke = 3
  case breaststroke = 4
  case butterfly = 5
  case freestyle = 2
  case mixed = 1
  case kickboard = 6
  case unknown = 0
}
public enum HKWaterSalinity: Int, Sendable {
  case freshWater = 1
  case saltWater = 2
}
public enum HKUserMotionContext: Int, Sendable {
  case notSet = 0
  case active = 2
  case stationary = 1
}
public enum HKHeartRateRecoveryTestType: Int, Sendable {
  case maxExercise = 1
  case predictionNonExercise = 3
  case predictionSubMaxExercise = 2
  case stepTest = 4
}
public enum HKAppleECGAlgorithmVersion: Int, Sendable {
  case version1 = 1
  case version2 = 2
}
extension HKElectrocardiogram { public enum Classification: Int, Sendable {
  case sinusRhythm = 1
  case atrialFibrillation = 2
  case inconclusiveHighHeartRate = 4
  case inconclusiveLowHeartRate = 3
  case inconclusivePoorReading = 5
  case inconclusiveOther = 6
  case unrecognized = 100
  case notSet = 0
} }
extension HKElectrocardiogram { public enum SymptomsStatus: Int, Sendable {
  case none = 1
  case present = 2
  case notSet = 0
} }
extension HKElectrocardiogram { open class VoltageMeasurement: NSObject, @unchecked Sendable {
  open var timeSinceSampleStart: TimeInterval = 0
  open func quantity(for a: HKElectrocardiogram.Lead) -> HKQuantity? { _idle(); return nil }
} }
extension HKElectrocardiogram { public enum Lead: Int, Sendable {
  case appleWatchSimilarToLeadI = 1
} }
open class HKFHIRResource: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  private var _fhirVersion: HKFHIRVersion?; open var fhirVersion: HKFHIRVersion { get { if let it = _fhirVersion { return it }; let it: HKFHIRVersion = HKFHIRVersion(); _fhirVersion = it; return it } set { _fhirVersion = newValue } }
  private var _resourceType: HKFHIRResourceType?; open var resourceType: HKFHIRResourceType { get { _resourceType ?? _missing() } set { _resourceType = newValue } }
  open var sourceURL: URL? = nil
  open var data: Data = Data()
}
open class HKFHIRVersion: NSObject, @unchecked Sendable {
  open var majorVersion: Int = 0
  open var minorVersion: Int = 0
  open var patchVersion: Int = 0
  open var stringRepresentation: String = ""
  private var _fhirRelease: HKFHIRRelease?; open var fhirRelease: HKFHIRRelease { get { _fhirRelease ?? _missing() } set { _fhirRelease = newValue } }
  public convenience init(fromVersionString: String) throws { self.init() }
  public static func primaryDSTU2() -> Self { _missing("primaryDSTU2") }
  public static func primaryR4() -> Self { _missing("primaryR4") }
}
public struct HKFHIRRelease: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let dstu2 = HKFHIRRelease(rawValue: "DSTU2")
  public static let r4 = HKFHIRRelease(rawValue: "R4")
  public static let unknown = HKFHIRRelease(rawValue: "unknown")
}
public struct HKFHIRResourceType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let allergyIntolerance = HKFHIRResourceType(rawValue: "AllergyIntolerance")
  public static let condition = HKFHIRResourceType(rawValue: "Condition")
  public static let diagnosticReport = HKFHIRResourceType(rawValue: "DiagnosticReport")
  public static let documentReference = HKFHIRResourceType(rawValue: "DocumentReference")
  public static let immunization = HKFHIRResourceType(rawValue: "Immunization")
  public static let medicationOrder = HKFHIRResourceType(rawValue: "MedicationOrder")
  public static let medicationDispense = HKFHIRResourceType(rawValue: "MedicationDispense")
  public static let medicationStatement = HKFHIRResourceType(rawValue: "MedicationStatement")
  public static let medicationRequest = HKFHIRResourceType(rawValue: "MedicationRequest")
  public static let observation = HKFHIRResourceType(rawValue: "Observation")
  public static let procedure = HKFHIRResourceType(rawValue: "Procedure")
  public static let coverage = HKFHIRResourceType(rawValue: "Coverage")
}
public struct HKVerifiableClinicalRecordSourceType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let euDigitalCOVIDCertificate = HKVerifiableClinicalRecordSourceType(rawValue: "EUDigitalCOVIDCertificate")
  public static let smartHealthCard = HKVerifiableClinicalRecordSourceType(rawValue: "SMARTHealthCard")
}
open class HKVerifiableClinicalRecordSubject: NSObject, @unchecked Sendable {
  open var fullName: String = ""
  open var dateOfBirthComponents: DateComponents? = nil
}
public enum HKVisionPrescriptionType: UInt, Sendable {
  case glasses = 1
  case contacts = 2
}
public enum HKVisionEye: Int, Sendable {
  case left = 1
  case right = 2
}
public enum HKPrismBase: Int, Sendable {
  case none
  case up
  case down
  case `in`
  case out
}
public protocol HKAsyncQuery {
  associatedtype Output
  func result(for a: HKHealthStore) async throws -> Self.Output
}
extension HKAsyncQuery {
  public func result(for a: HKHealthStore) async throws -> Self.Output { throw _unavailable() }
}
public protocol HKAsyncSequenceQuery {
  associatedtype Sequence
  func results(for a: HKHealthStore) -> Self.Sequence
}
extension HKQuery {
  public static func predicateForClinicalRecords(from: HKSource, fhirResourceType: HKFHIRResourceType, identifier: String) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForClinicalRecords(withFHIRResourceType: HKFHIRResourceType) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForVerifiableClinicalRecords(withRelevantDateWithin: DateInterval) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForObjectsAssociated(electrocardiogram: HKElectrocardiogram) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForMedicationDoseEvent(medicationConceptIdentifier: HKHealthConceptIdentifier) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForMedicationDoseEvent(medicationConceptIdentifiers: Set<HKHealthConceptIdentifier>) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForMedicationDoseEvent(scheduledDate: Date) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForMedicationDoseEvent(scheduledDates: Set<Date>) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForMedicationDoseEvent(scheduledStart: Date? = nil, end: Date? = nil) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForMedicationDoseEvent(status: HKMedicationDoseEvent.LogStatus) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForMedicationDoseEvent(statuses: Set<NSNumber>) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForUserAnnotatedMedications(hasSchedule: Bool) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForUserAnnotatedMedications(isArchived: Bool) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForWorkoutEffortSamplesRelated(workout: HKWorkout, activity: HKWorkoutActivity? = nil) -> NSPredicate { _idle(); return NSPredicate(value: true) }
}
public protocol HKCategoryValuePredicateProviding: Hashable, RawRepresentable {
}
public struct HKQuantitySeriesSampleQueryDescriptor: @unchecked Sendable {
  private var _options: HKQuantitySeriesSampleQueryDescriptor.Options?; public var options: HKQuantitySeriesSampleQueryDescriptor.Options { get { _options ?? HKQuantitySeriesSampleQueryDescriptor.Options() } set { _options = newValue } }
  init() {}
  public func results(for a: HKHealthStore) -> HKQuantitySeriesSampleQueryDescriptor.Results { _idle(); return HKQuantitySeriesSampleQueryDescriptor.Results() }
}
extension HKQuantitySeriesSampleQueryDescriptor { public struct Options: @unchecked Sendable {
  private var _which = ""
  public static var includeSample: HKQuantitySeriesSampleQueryDescriptor.Options { var it = Options(); it._which = "includeSample"; return it }
  public static var orderByQuantitySampleStartDate: HKQuantitySeriesSampleQueryDescriptor.Options { var it = Options(); it._which = "orderByQuantitySampleStartDate"; return it }
  init() {}
} }
extension HKQuantitySeriesSampleQueryDescriptor { public struct Results: @unchecked Sendable {
  init() {}
} }
extension HKQuantitySeriesSampleQueryDescriptor.Results { public struct Iterator: @unchecked Sendable {
  init() {}
} }
extension HKQuantitySeriesSampleQueryDescriptor { public struct Result: @unchecked Sendable {
  public var sample: HKQuantitySample? = nil
  private var _quantity: HKQuantity?; public var quantity: HKQuantity { get { _quantity ?? HKQuantity(unit: .count(), doubleValue: 0) } set { _quantity = newValue } }
  private var _dateInterval: DateInterval?; public var dateInterval: DateInterval { get { _dateInterval ?? DateInterval() } set { _dateInterval = newValue } }
  init() {}
} }
extension HKElectrocardiogramQueryDescriptor { public struct Results: @unchecked Sendable {
  init() {}
} }
extension HKElectrocardiogramQueryDescriptor.Results { public struct Iterator: @unchecked Sendable {
  init() {}
} }
extension HKElectrocardiogramQuery { public enum Result: Sendable {
  case measurement(HKElectrocardiogram.VoltageMeasurement)
  case done
  case error(any Error)
} }
extension HKAnchoredObjectQueryDescriptor { public struct Results: @unchecked Sendable {
  init() {}
} }
extension HKAnchoredObjectQueryDescriptor.Results { public struct Iterator: @unchecked Sendable {
  init() {}
} }
public struct HKSourceQueryDescriptor: @unchecked Sendable {
  init() {}
  public func result(for a: HKHealthStore) async throws -> [HKSource] { throw _unavailable() }
}
extension HKStatisticsCollectionQueryDescriptor { public struct Results: @unchecked Sendable {
  init() {}
} }
extension HKStatisticsCollectionQueryDescriptor.Results { public struct Iterator: @unchecked Sendable {
  init() {}
} }
extension HKStatistics {
  public func duration(for a: HKSource) -> HKQuantity? { _idle(); return nil }
  public func mostRecentQuantity(for a: HKSource) -> HKQuantity? { _idle(); return nil }
  public func mostRecentQuantityDateInterval(for a: HKSource) -> DateInterval? { _idle(); return nil }
}
public struct HKVerifiableClinicalRecordQueryDescriptor: @unchecked Sendable {
  public var recordTypes: [HKVerifiableClinicalRecordCredentialType] = []
  public var sourceTypes: [HKVerifiableClinicalRecordSourceType] = []
  public var predicate: NSPredicate? = nil
  public init(recordTypes: [HKVerifiableClinicalRecordCredentialType], sourceTypes: [HKVerifiableClinicalRecordSourceType], predicate: NSPredicate? = nil) { self.recordTypes = recordTypes; self.sourceTypes = sourceTypes; self.predicate = predicate }
  init() {}
  public func result(for a: HKHealthStore) async throws -> [HKVerifiableClinicalRecord] { throw _unavailable() }
}
public struct HKVerifiableClinicalRecordCredentialType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let covid19 = HKVerifiableClinicalRecordCredentialType(rawValue: "https://smarthealth.cards#covid19")
  public static let immunization = HKVerifiableClinicalRecordCredentialType(rawValue: "https://smarthealth.cards#immunization")
  public static let laboratory = HKVerifiableClinicalRecordCredentialType(rawValue: "https://smarthealth.cards#laboratory")
  public static let recovery = HKVerifiableClinicalRecordCredentialType(rawValue: "https://smarthealth.cards#recovery")
}
open class HKClinicalCoding: NSObject, @unchecked Sendable {
  open var code: String = ""
  open var system: String = ""
  open var version: String? = nil
  public convenience init(system: String, version: String? = nil, code: String) { self.init(); self.system = system; self.version = version; self.code = code }
}
open class HKHealthConceptIdentifier: NSObject, @unchecked Sendable {
  private var _domain: HKHealthConceptDomain?; open var domain: HKHealthConceptDomain { get { _domain ?? _missing() } set { _domain = newValue } }
}
open class HKMedicationConcept: NSObject, @unchecked Sendable {
  open var displayText: String = ""
  private var _generalForm: HKMedicationGeneralForm?; open var generalForm: HKMedicationGeneralForm { get { _generalForm ?? _missing() } set { _generalForm = newValue } }
  private var _identifier: HKHealthConceptIdentifier?; open var identifier: HKHealthConceptIdentifier { get { if let it = _identifier { return it }; let it: HKHealthConceptIdentifier = HKHealthConceptIdentifier(); _identifier = it; return it } set { _identifier = newValue } }
  open var relatedCodings: Set<HKClinicalCoding> = []
}
extension HKMedicationDoseEvent { public enum LogStatus: Int, Sendable {
  case notInteracted = 1
  case notLogged = 6
  case notificationNotSent = 2
  case skipped = 5
  case snoozed = 3
  case taken = 4
} }
extension HKMedicationDoseEvent { public enum ScheduleType: Int, Sendable {
  case asNeeded = 1
  case schedule = 2
} }
open class HKUserAnnotatedMedication: NSObject, @unchecked Sendable {
  open var hasSchedule: Bool = false
  open var isArchived: Bool = false
  private var _medication: HKMedicationConcept?; open var medication: HKMedicationConcept { get { if let it = _medication { return it }; let it: HKMedicationConcept = HKMedicationConcept(); _medication = it; return it } set { _medication = newValue } }
  open var nickname: String? = nil
}
public struct HKHealthConceptDomain: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let medication = HKHealthConceptDomain(rawValue: "HKHealthConceptDomainMedication")
}
public struct HKMedicationGeneralForm: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let capsule = HKMedicationGeneralForm(rawValue: "capsule")
  public static let cream = HKMedicationGeneralForm(rawValue: "cream")
  public static let device = HKMedicationGeneralForm(rawValue: "device")
  public static let drops = HKMedicationGeneralForm(rawValue: "drops")
  public static let foam = HKMedicationGeneralForm(rawValue: "foam")
  public static let gel = HKMedicationGeneralForm(rawValue: "gel")
  public static let inhaler = HKMedicationGeneralForm(rawValue: "inhaler")
  public static let injection = HKMedicationGeneralForm(rawValue: "injection")
  public static let liquid = HKMedicationGeneralForm(rawValue: "liquid")
  public static let lotion = HKMedicationGeneralForm(rawValue: "lotion")
  public static let ointment = HKMedicationGeneralForm(rawValue: "ointment")
  public static let patch = HKMedicationGeneralForm(rawValue: "patch")
  public static let powder = HKMedicationGeneralForm(rawValue: "powder")
  public static let spray = HKMedicationGeneralForm(rawValue: "spray")
  public static let suppository = HKMedicationGeneralForm(rawValue: "suppository")
  public static let tablet = HKMedicationGeneralForm(rawValue: "tablet")
  public static let topical = HKMedicationGeneralForm(rawValue: "topical")
  public static let unknown = HKMedicationGeneralForm(rawValue: "unknown")
}
public struct HKUserAnnotatedMedicationQueryDescriptor: @unchecked Sendable {
  public var limit: Int? = nil
  public var predicate: NSPredicate? = nil
  public init(predicate: NSPredicate? = nil, limit: Int? = nil) { self.predicate = predicate; self.limit = limit }
  init() {}
  public func result(for a: HKHealthStore) async throws -> [HKUserAnnotatedMedication] { throw _unavailable() }
}
extension HKWorkout {
  public func zoneGroup(for a: HKQuantityType) -> HKWorkoutZoneGroup? { _idle(); return nil }
}
public enum HKWorkoutSessionType: Int, Sendable {
  case mirrored = 1
  case primary = 0
}
public protocol HKWorkoutSessionDelegate: NSObjectProtocol {
  func workoutSession(_ a: HKWorkoutSession, didChangeTo: HKWorkoutSessionState, from: HKWorkoutSessionState, date: Date)
  func workoutSession(_ a: HKWorkoutSession, didFailWithError: any Error)
  func workoutSession(_ a: HKWorkoutSession, didGenerate: HKWorkoutEvent)
  func workoutSession(_ a: HKWorkoutSession, didBeginActivityWith: HKWorkoutConfiguration, date: Date)
  func workoutSession(_ a: HKWorkoutSession, didEndActivityWith: HKWorkoutConfiguration, date: Date)
  func workoutSession(_ a: HKWorkoutSession, didDisconnectFromRemoteDeviceWithError: (any Error)?)
  func workoutSession(_ a: HKWorkoutSession, didReceiveDataFromRemoteWorkoutSession: [Data])
}
extension HKWorkoutSessionDelegate {
  public func workoutSession(_ a: HKWorkoutSession, didChangeTo: HKWorkoutSessionState, from: HKWorkoutSessionState, date: Date) {  }
  public func workoutSession(_ a: HKWorkoutSession, didFailWithError: any Error) {  }
  public func workoutSession(_ a: HKWorkoutSession, didGenerate: HKWorkoutEvent) {  }
  public func workoutSession(_ a: HKWorkoutSession, didBeginActivityWith: HKWorkoutConfiguration, date: Date) {  }
  public func workoutSession(_ a: HKWorkoutSession, didEndActivityWith: HKWorkoutConfiguration, date: Date) {  }
  public func workoutSession(_ a: HKWorkoutSession, didDisconnectFromRemoteDeviceWithError: (any Error)?) {  }
  public func workoutSession(_ a: HKWorkoutSession, didReceiveDataFromRemoteWorkoutSession: [Data]) {  }
}
public enum HKWorkoutSessionState: Int, Sendable {
  case notStarted = 1
  case prepared = 5
  case running = 2
  case paused = 4
  case stopped = 6
  case ended = 3
}
open class HKLiveWorkoutZoneUpdate: NSObject, @unchecked Sendable {
  open var lastSampleProcessedDate: Date? = nil
  open var currentZoneDuration: HKWorkoutZoneDuration? = nil
  open var previousZoneDuration: HKWorkoutZoneDuration? = nil
  open var zoneGroup: HKWorkoutZoneGroup? = nil
}
public protocol HKLiveWorkoutBuilderDelegate: NSObjectProtocol {
  func workoutBuilder(_ a: HKLiveWorkoutBuilder, didCollectDataOf: Set<HKSampleType>)
  func workoutBuilderDidCollectEvent(_ a: HKLiveWorkoutBuilder)
  func workoutBuilder(_ a: HKLiveWorkoutBuilder, didBegin: HKWorkoutActivity)
  func workoutBuilder(_ a: HKLiveWorkoutBuilder, didEnd: HKWorkoutActivity)
  func workoutBuilder(_ a: HKLiveWorkoutBuilder, didUpdateWorkoutZone: HKLiveWorkoutZoneUpdate)
}
extension HKLiveWorkoutBuilderDelegate {
  public func workoutBuilder(_ a: HKLiveWorkoutBuilder, didCollectDataOf: Set<HKSampleType>) {  }
  public func workoutBuilderDidCollectEvent(_ a: HKLiveWorkoutBuilder) {  }
  public func workoutBuilder(_ a: HKLiveWorkoutBuilder, didBegin: HKWorkoutActivity) {  }
  public func workoutBuilder(_ a: HKLiveWorkoutBuilder, didEnd: HKWorkoutActivity) {  }
  public func workoutBuilder(_ a: HKLiveWorkoutBuilder, didUpdateWorkoutZone: HKLiveWorkoutZoneUpdate) {  }
}
public struct HKWorkoutZone: @unchecked Sendable {
  public var index: Int = 0
  public var minimum: HKQuantity? = nil
  public var maximum: HKQuantity? = nil
  init() {}
}
public struct HKWorkoutZoneConfiguration: Equatable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { _idle(); return String(describing: a) == String(describing: b) }
  public var zones: [HKWorkoutZone] = []
  public var source: HKWorkoutZoneConfiguration.Source = .system
  init() {}
}
extension HKWorkoutZoneConfiguration { public enum Source: Sendable {
  case system
  case user
  case app
} }
public struct HKWorkoutZoneDuration: @unchecked Sendable {
  private var _zone: HKWorkoutZone?; public var zone: HKWorkoutZone { get { _zone ?? HKWorkoutZone() } set { _zone = newValue } }
  public var duration: TimeInterval = 0
  init() {}
}
public struct HKWorkoutZoneGroup: @unchecked Sendable {
  private var _configuration: HKWorkoutZoneConfiguration?; public var configuration: HKWorkoutZoneConfiguration { get { _configuration ?? HKWorkoutZoneConfiguration() } set { _configuration = newValue } }
  public var zoneDurations: [HKWorkoutZoneDuration] = []
  init() {}
}
extension HKError {
  public static var errorHealthDataRestricted: HKError.Code { .errorHealthDataRestricted }
  public static var errorRequiredAuthorizationDenied: HKError.Code { .errorRequiredAuthorizationDenied }
  public static var errorUserCanceled: HKError.Code { .errorUserCanceled }
  public static var errorAnotherWorkoutSessionStarted: HKError.Code { .errorAnotherWorkoutSessionStarted }
  public static var errorUserExitedWorkoutSession: HKError.Code { .errorUserExitedWorkoutSession }
  public static var unknownError: HKError.Code { .unknownError }
}
public enum HKAudiogramConductionType: Int, Sendable {
  case air
}
public enum HKAudiogramSensitivityTestSide: Int, Sendable {
  case left
  case right
}
extension HKGAD7Assessment { public enum Answer: Int, Sendable {
  case moreThanHalfTheDays = 2
  case nearlyEveryDay = 3
  case notAtAll = 0
  case severalDays = 1
} }
extension HKGAD7Assessment { public enum Risk: Int, Sendable {
  case mild = 2
  case moderate = 3
  case noneToMinimal = 1
  case severe = 4
} }
extension HKPHQ9Assessment { public enum Answer: Int, Sendable {
  case moreThanHalfTheDays = 2
  case nearlyEveryDay = 3
  case notAtAll = 0
  case preferNotToAnswer = 4
  case severalDays = 1
} }
extension HKPHQ9Assessment { public enum Risk: Int, Sendable {
  case mild = 2
  case moderate = 3
  case moderatelySevere = 4
  case noneToMinimal = 1
  case severe = 5
} }
extension HKStateOfMind { public enum Association: Int, Sendable {
  case community = 1
  case currentEvents = 2
  case dating = 3
  case education = 4
  case family = 5
  case fitness = 6
  case friends = 7
  case health = 8
  case hobbies = 9
  case identity = 10
  case money = 11
  case partner = 12
  case selfCare = 13
  case spirituality = 14
  case tasks = 15
  case travel = 16
  case weather = 18
  case work = 17
} }
extension HKStateOfMind { public enum Kind: Int, Sendable {
  case dailyMood = 2
  case momentaryEmotion = 1
} }
extension HKStateOfMind { public enum Label: Int, Sendable {
  case amazed = 1
  case amused = 2
  case angry = 3
  case annoyed = 32
  case anxious = 4
  case ashamed = 5
  case brave = 6
  case calm = 7
  case confident = 33
  case content = 8
  case disappointed = 9
  case discouraged = 10
  case disgusted = 11
  case drained = 34
  case embarrassed = 12
  case excited = 13
  case frustrated = 14
  case grateful = 15
  case guilty = 16
  case happy = 17
  case hopeful = 35
  case hopeless = 18
  case indifferent = 36
  case irritated = 19
  case jealous = 20
  case joyful = 21
  case lonely = 22
  case overwhelmed = 37
  case passionate = 23
  case peaceful = 24
  case proud = 25
  case relieved = 26
  case sad = 27
  case satisfied = 38
  case scared = 28
  case stressed = 29
  case surprised = 30
  case worried = 31
} }
extension HKStateOfMind { public enum ValenceClassification: Int, Sendable {
  case neutral = 4
  case pleasant = 6
  case slightlyPleasant = 5
  case slightlyUnpleasant = 3
  case unpleasant = 2
  case veryPleasant = 7
  case veryUnpleasant = 1
} }
public enum HKWorkoutEffortRelationshipQueryOptions: Int, Sendable {
  case `default`
  case mostRelevant
}
public struct HKScoredAssessmentTypeIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let GAD7 = HKScoredAssessmentTypeIdentifier(rawValue: "HKScoredAssessmentTypeIdentifierGAD7")
  public static let PHQ9 = HKScoredAssessmentTypeIdentifier(rawValue: "HKScoredAssessmentTypeIdentifierPHQ9")
}
public struct HKWorkoutEffortRelationshipQueryDescriptor: @unchecked Sendable {
  public var anchor: HKQueryAnchor? = nil
  public var option: HKWorkoutEffortRelationshipQueryOptions = .`default`
  public var predicate: NSPredicate? = nil
  public init(predicate: NSPredicate? = nil, anchor: HKQueryAnchor? = nil, option: HKWorkoutEffortRelationshipQueryOptions) { self.predicate = predicate; self.anchor = anchor; self.option = option }
  init() {}
  public func result(for a: HKHealthStore) async throws -> HKWorkoutEffortRelationshipQueryDescriptor.Result { throw _unavailable() }
}
extension HKWorkoutEffortRelationshipQueryDescriptor { public struct Result: @unchecked Sendable {
  public var relationships: [HKWorkoutEffortRelationship] = []
  init() {}
} }
extension HKWorkoutEffortRelationshipQueryDescriptor { public struct Results: @unchecked Sendable {
  init() {}
} }
extension HKWorkoutEffortRelationshipQueryDescriptor.Results { public struct Iterator: @unchecked Sendable {
  init() {}
} }
public enum HKReferenceSex: Int, Sendable {
  case female
  case male
  case notSet
}
public let HKMetadataKeyVO2MaxTestType: String = "HKVO2MaxTestType"
public let HKMetadataKeyHeartRateSensorLocation: String = "HKHeartRateSensorLocation"
public let HKMetadataKeyAlgorithmVersion: String = "HKAlgorithmVersion"
public let HKMetadataKeyBodyTemperatureSensorLocation: String = "HKBodyTemperatureSensorLocation"
public let HKMetadataKeyBloodGlucoseMealTime: String = "HKBloodGlucoseMealTime"
public let HKMetadataKeyDateOfEarliestDataUsedForEstimate: String = "HKDateOfEarliestDataUsedForEstimate"
public let HKMetadataKeySexualActivityProtectionUsed: String = "HKSexualActivityProtectionUsed"
public let HKMetadataKeyAudioExposureLevel: String = "HKMetadataKeyAudioExposureLevel"
public let HKMetadataKeyAudioExposureDuration: String = "HKMetadataKeyAudioExposureDuration"
public let HKMetadataKeyHeartRateEventThreshold: String = "HKHeartRateEventThreshold"
public let HKDataTypeIdentifierHeartbeatSeries: String = "HKDataTypeIdentifierHeartbeatSeries"
public let HKWorkoutRouteTypeIdentifier: String = "HKWorkoutRouteTypeIdentifier"
public let HKVisionPrescriptionTypeIdentifier: String = "HKVisionPrescriptionTypeIdentifier"
public let HKPredicateKeyPathMin: String = "min"
public let HKPredicateKeyPathAverage: String = "quantity"
public let HKPredicateKeyPathMax: String = "max"
public let HKPredicateKeyPathMostRecent: String = "most_recent"
public let HKPredicateKeyPathMostRecentStartDate: String = "most_recent_start_date"
public let HKPredicateKeyPathMostRecentEndDate: String = "most_recent_end_date"
public let HKPredicateKeyPathMostRecentDuration: String = "most_recent_duration"
public let HKPredicateKeyPathCount: String = "count"
public let HKPredicateKeyPathCategoryValue: String = "value"
public let HKPredicateKeyPathCorrelation: String = "correlation"
public let HKMetadataKeyQuantityClampedToLowerBound: String = "HKMetadataKeyQuantityClampedToLowerBound"
public let HKMetadataKeyQuantityClampedToUpperBound: String = "HKMetadataKeyQuantityClampedToUpperBound"
public let HKMetadataKeySessionEstimate: String = "HKMetadataKeySessionEstimate"
public let HKMetadataKeyDeviceSerialNumber: String = "HKDeviceSerialNumber"
public let HKMetadataKeyUDIDeviceIdentifier: String = "HKUDIDeviceIdentifier"
public let HKMetadataKeyUDIProductionIdentifier: String = "HKUDIProductionIdentifier"
public let HKMetadataKeyDigitalSignature: String = "HKDigitalSignature"
public let HKMetadataKeyDeviceManufacturerName: String = "HKDeviceManufacturerName"
public let HKMetadataKeyDevicePlacementSide: String = "HKMetadataKeyDevicePlacementSide"
public let HKMetadataKeyAppleDeviceCalibrated: String = "HKMetadataKeyAppleDeviceCalibrated"
public let HKMetadataKeyWasTakenInLab: String = "HKWasTakenInLab"
public let HKMetadataKeyReferenceRangeLowerLimit: String = "HKReferenceRangeLowerLimit"
public let HKMetadataKeyReferenceRangeUpperLimit: String = "HKReferenceRangeUpperLimit"
public let HKMetadataKeyBarometricPressure: String = "HKMetadataKeyBarometricPressure"
public let HKMetadataKeyWeatherCondition: String = "HKWeatherCondition"
public let HKMetadataKeyWeatherHumidity: String = "HKWeatherHumidity"
public let HKMetadataKeyWeatherTemperature: String = "HKWeatherTemperature"
public let HKMetadataKeyActivityType: String = "HKActivityType"
public let HKMetadataKeyAppleFitnessPlusSession: String = "HKMetadataKeyAppleFitnessPlusSession"
public let HKMetadataKeyCoachedWorkout: String = "HKCoachedWorkout"
public let HKMetadataKeyGroupFitness: String = "HKGroupFitness"
public let HKMetadataKeyCyclingFunctionalThresholdPowerTestType: String = "HKCyclingCyclingFunctionalThresholdPowerTestType"
public let HKMetadataKeyFitnessMachineDuration: String = "HKFitnessMachineDuration"
public let HKMetadataKeyCrossTrainerDistance: String = "HKCrossTrainerDistance"
public let HKMetadataKeyIndoorBikeDistance: String = "HKIndoorBikeDistance"
public let HKMetadataKeyAverageMETs: String = "HKAverageMETs"
public let HKMetadataKeyPhysicalEffortEstimationType: String = "HKPhysicalEffortEstimationType"
public let HKMetadataKeyAlpineSlopeGrade: String = "HKAlpineSlopeGrade"
public let HKMetadataKeyElevationAscended: String = "HKElevationAscended"
public let HKMetadataKeyElevationDescended: String = "HKElevationDescended"
public let HKMetadataKeyAverageSpeed: String = "HKAverageSpeed"
public let HKMetadataKeyMaximumSpeed: String = "HKMaximumSpeed"
public let HKMetadataKeySwimmingLocationType: String = "HKSwimmingLocationType"
public let HKMetadataKeySwimmingStrokeStyle: String = "HKSwimmingStrokeStyle"
public let HKMetadataKeyLapLength: String = "HKLapLength"
public let HKMetadataKeySWOLFScore: String = "HKSWOLFScore"
public let HKMetadataKeyWaterSalinity: String = "HKMetadataKeyWaterSalinity"
public let HKMetadataKeyVO2MaxValue: String = "HKVO2MaxValue"
public let HKMetadataKeyLowCardioFitnessEventThreshold: String = "HKLowCardioFitnessEventThreshold"
public let HKMetadataKeyUserMotionContext: String = "HKMetadataKeyUserMotionContext"
public let HKPredicateKeyPathAverageHeartRate: String = "ecg_average_heart_rate"
public let HKMetadataKeyHeartRateRecoveryActivityDuration: String = "HKMetadataKeyHeartRateRecoveryActivityDuration"
public let HKMetadataKeyHeartRateRecoveryActivityType: String = "HKMetadataKeyHeartRateRecoveryActivityType"
public let HKMetadataKeyHeartRateRecoveryMaxObservedRecoveryHeartRate: String = "HKMetadataKeyHeartRateRecoveryMaxObservedRecoveryHeartRate"
public let HKMetadataKeyHeartRateRecoveryTestType: String = "HKMetadataKeyHeartRateRecoveryTestType"
public let HKMetadataKeyHeadphoneGain: String = "HKMetadataKeyHeadphoneGain"
public let HKMetadataKeyAppleECGAlgorithmVersion: String = "HKMetadataKeyAppleECGAlgorithmVersion"
public let HKPredicateKeyPathECGClassification: String = "ecg_public_classification"
public let HKPredicateKeyPathECGSymptomsStatus: String = "ecg_symptoms_status"
public let HKDetailedCDAValidationErrorKey: String = "HKDetailedCDAValidationErrorKey"
public let HKPredicateKeyPathCDAAuthorName: String = "author_name"
public let HKPredicateKeyPathCDACustodianName: String = "custodian_name"
public let HKPredicateKeyPathCDAPatientName: String = "patient_name"
public let HKPredicateKeyPathCDATitle: String = "title"
public let HKMetadataKeyGlassesPrescriptionDescription: String = "HKMetadataKeyGlassesPrescriptionDescription"
public let HKPredicateKeyPathMetadata: String = "metadata"
public let HKPredicateKeyPathSum: String = "quantity"
public let HKWorkoutSortIdentifierDuration: String = "duration"
public let HKWorkoutSortIdentifierTotalDistance: String = "totalDistance"
public let HKWorkoutSortIdentifierTotalFlightsClimbed: String = "totalFlightsClimbed"
public let HKWorkoutSortIdentifierTotalEnergyBurned: String = "totalEnergyBurned"
public let HKWorkoutSortIdentifierTotalSwimmingStrokeCount: String = "totalSwimmingStrokeCount"
public let HKDevicePropertyKeyName: String = "HKDevicePropertyName"
public let HKDevicePropertyKeyManufacturer: String = "HKDevicePropertyManufacturer"
public let HKDevicePropertyKeyModel: String = "HKDevicePropertyModel"
public let HKDevicePropertyKeyHardwareVersion: String = "HKDevicePropertyHardwareVersion"
public let HKDevicePropertyKeyFirmwareVersion: String = "HKDevicePropertyFirmwareVersion"
public let HKDevicePropertyKeySoftwareVersion: String = "HKDevicePropertySoftwareVersion"
public let HKDevicePropertyKeyLocalIdentifier: String = "HKDevicePropertyLocalIdentifier"
public let HKDevicePropertyKeyUDIDeviceIdentifier: String = "HKDevicePropertyUDIDeviceIdentifier"
public let HKPredicateKeyPathDevice: String = "device"
public let HKPredicateKeyPathSource: String = "source"
public let HKPredicateKeyPathSourceRevision: String = "sourceRevision"
public let HKPredicateKeyPathDateComponents: String = "dateComponents"
public let HKPredicateKeyPathClinicalRecordFHIRResourceIdentifier: String = "FHIRResource.identifier"
public let HKPredicateKeyPathClinicalRecordFHIRResourceType: String = "FHIRResource.resourceType"
public let HKPredicateKeyPathWorkout: String = "workout"
public let HKPredicateKeyPathWorkoutType: String = "workoutType"
public let HKPredicateKeyPathWorkoutDuration: String = "duration"
public let HKPredicateKeyPathWorkoutAverageQuantity: String = "averageQuantity"
public let HKPredicateKeyPathWorkoutMaximumQuantity: String = "maximumQuantity"
public let HKPredicateKeyPathWorkoutMinimumQuantity: String = "minimumQuantity"
public let HKPredicateKeyPathWorkoutSumQuantity: String = "sumQuantity"
public let HKPredicateKeyPathWorkoutTotalDistance: String = "totalDistance"
public let HKPredicateKeyPathWorkoutTotalEnergyBurned: String = "totalEnergyBurned"
public let HKPredicateKeyPathWorkoutTotalFlightsClimbed: String = "totalFlightsClimbed"
public let HKPredicateKeyPathWorkoutTotalSwimmingStrokeCount: String = "totalSwimmingStrokeCount"
public let HKPredicateKeyPathWorkoutActivity: String = "workoutActivity"
public let HKPredicateKeyPathWorkoutActivityType: String = "activityType"
public let HKPredicateKeyPathWorkoutActivityStartDate: String = "activityStartDate"
public let HKPredicateKeyPathWorkoutActivityEndDate: String = "activityEndDate"
public let HKPredicateKeyPathWorkoutActivityDuration: String = "activityDuration"
public let HKPredicateKeyPathWorkoutActivityAverageQuantity: String = "activityAverageQuantity"
public let HKPredicateKeyPathWorkoutActivityMaximumQuantity: String = "activityMaximumQuantity"
public let HKPredicateKeyPathWorkoutActivityMinimumQuantity: String = "activityMinimumQuantity"
public let HKPredicateKeyPathWorkoutActivitySumQuantity: String = "activitySumQuantity"
public let HKAnchoredObjectQueryNoAnchor: Int32 = 0
public let HKSourceRevisionAnyVersion: String = "HKSourceRevisionAnyVersion"
// let HKSourceRevisionAnyOperatingSystem: OperatingSystemVersion
public let HKSourceRevisionAnyProductType: String = "HKSourceRevisionAnyProductType"
public let HKDataTypeIdentifierStateOfMind: String = "HKDataTypeStateOfMind"
public let HKMetadataKeyAppleFitnessPlusCatalogIdentifier: String = "HKMetadataKeyAppleFitnessPlusCatalogIdentifier"
public let HKMetadataKeyMaximumLightIntensity: String = "HKMetadataKeyMaximumLightIntensity"
public let HKPredicateKeyPathWorkoutEffortRelationship: String = "ratingOfExertionAssociation"
public let HKDataTypeIdentifierUserAnnotatedMedicationConcept: String = "HKDataTypeUserAnnotatedMedicationConcept"
public let HKMedicationDoseEventTypeIdentifierMedicationDoseEvent: String = "HKMedicationDoseEventTypeIdentifierMedicationDoseEvent"
public let HKPredicateKeyPathLogOrigin: String = "logOrigin"
public let HKPredicateKeyPathMedicationConceptIdentifier: String = "medicationConceptIdentifier"
public let HKPredicateKeyPathScheduledDate: String = "scheduledDate"
public let HKPredicateKeyPathStatus: String = "status"
public let HKUserAnnotatedMedicationPredicateKeyPathHasSchedule: String = "hasSchedule"
public let HKUserAnnotatedMedicationPredicateKeyPathIsArchived: String = "isArchived"
