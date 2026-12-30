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
  public func authorizationStatus(for a: HKObjectType) -> HKAuthorizationStatus { _idle(); return .notDetermined }
  public func getRequestStatusForAuthorization(toShare: Set<HKSampleType>, read: Set<HKObjectType>, completion: @escaping (HKAuthorizationRequestStatus, (any Error)?) -> Void) { _idle(); return completion(.unknown, _unavailable()) }
  public static func isHealthDataAvailable() -> Bool { _idle(); return false }
  public func supportsHealthRecords() -> Bool { _idle(); return false }
  public func requestAuthorization(toShare: Set<HKSampleType>? = nil, read: Set<HKObjectType>? = nil, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func requestAuthorization(toShare: Set<HKSampleType>, read: Set<HKObjectType>) async throws { throw _unavailable() }
  public func requestPerObjectReadAuthorization(for a: HKObjectType, predicate: NSPredicate? = nil, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func handleAuthorizationForExtension(completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func getEarliestAuthorizedSampleDate(for a: Set<HKObjectType>, completion: @escaping ([HKObjectType : Date]?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  public func earliestPermittedSampleDate() -> Date { _idle(); return Date(timeIntervalSince1970: 0) }
  public func execute(_ a: HKQuery) { _idle() }
  public func biologicalSex() throws -> HKBiologicalSexObject { throw _unavailable() }
  public func bloodType() throws -> HKBloodTypeObject { throw _unavailable() }
  public func dateOfBirth() throws -> Date { throw _unavailable() }
  public func dateOfBirthComponents() throws -> DateComponents { throw _unavailable() }
  public func fitzpatrickSkinType() throws -> HKFitzpatrickSkinTypeObject { throw _unavailable() }
  public func wheelchairUse() throws -> HKWheelchairUseObject { throw _unavailable() }
  public func delete(_ a: HKObject, withCompletion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return withCompletion(false, _unavailable()) }
  public func delete(_ a: [HKObject], withCompletion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return withCompletion(false, _unavailable()) }
  public func deleteObjects(of: HKObjectType, predicate: NSPredicate, withCompletion: @escaping (Bool, Int, (any Error)?) -> Void) { _idle(); return withCompletion(false, 0, _unavailable()) }
  public func save(_ a: HKObject, withCompletion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return withCompletion(false, _unavailable()) }
  public func save(_ a: [HKObject], withCompletion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return withCompletion(false, _unavailable()) }
  public func preferredUnits(for a: Set<HKQuantityType>, completion: @escaping ([HKQuantityType : HKUnit], (any Error)?) -> Void) { _idle(); return completion([:], _unavailable()) }
  public func preferredWorkoutZoneConfiguration(for a: HKQuantityType) async throws -> HKWorkoutZoneConfiguration? { throw _unavailable() }
  public func enableBackgroundDelivery(for a: HKObjectType, frequency: HKUpdateFrequency, withCompletion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return withCompletion(false, _unavailable()) }
  public func disableBackgroundDelivery(for a: HKObjectType, withCompletion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return withCompletion(false, _unavailable()) }
  public func disableAllBackgroundDelivery(completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func splitTotalEnergy(_ a: HKQuantity, start: Date, end: Date, resultsHandler: @escaping (HKQuantity?, HKQuantity?, (any Error)?) -> Void) { _idle(); return resultsHandler(nil, nil, _unavailable()) }
  public func recoverActiveWorkoutSession(completion: @escaping (HKWorkoutSession?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  public func startWatchApp(with: HKWorkoutConfiguration, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func pause(_ a: HKWorkoutSession) { _idle() }
  public func resumeWorkoutSession(_ a: HKWorkoutSession) { _idle() }
  public func recalibrateEstimates(sampleType: HKSampleType, date: Date, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func activityMoveMode() throws -> HKActivityMoveModeObject { throw _unavailable() }
  public func add(_ a: [HKSample], to: HKWorkout, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func start(_ a: HKWorkoutSession) { _idle() }
  public func end(_ a: HKWorkoutSession) { _idle() }
  public func relateWorkoutEffortSample(_ a: HKSample, with: HKWorkout, activity: HKWorkoutActivity? = nil, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func unrelateWorkoutEffortSample(_ a: HKSample, from: HKWorkout, activity: HKWorkoutActivity? = nil, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func getRequestStatusForAuthorization(toShare: Set<HKSampleType>, read: Set<HKObjectType>) async throws -> HKAuthorizationRequestStatus { try await withCheckedThrowingContinuation { (done: CheckedContinuation<HKAuthorizationRequestStatus, any Error>) in getRequestStatusForAuthorization(toShare: toShare, read: read, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func requestAuthorization(toShare: Set<HKSampleType>? = nil, read: Set<HKObjectType>? = nil) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in requestAuthorization(toShare: toShare, read: read, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func requestPerObjectReadAuthorization(for a: HKObjectType, predicate: NSPredicate? = nil) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in requestPerObjectReadAuthorization(for: a, predicate: predicate, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func handleAuthorizationForExtension() async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in handleAuthorizationForExtension(completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  public func getEarliestAuthorizedSampleDate(for a: Set<HKObjectType>) async throws -> [HKObjectType : Date] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[HKObjectType : Date], any Error>) in getEarliestAuthorizedSampleDate(for: a, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  @discardableResult public func delete(_ a: HKObject) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in delete(a, withCompletion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func delete(_ a: [HKObject]) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in delete(a, withCompletion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  public func deleteObjects(of: HKObjectType, predicate: NSPredicate) async throws -> (Bool, Int) { try await withCheckedThrowingContinuation { (done: CheckedContinuation<(Bool, Int), any Error>) in deleteObjects(of: of, predicate: predicate, withCompletion: { x, y, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: (x, y)) } }) } }
  @discardableResult public func save(_ a: HKObject) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in save(a, withCompletion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func save(_ a: [HKObject]) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in save(a, withCompletion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  public func preferredUnits(for a: Set<HKQuantityType>) async throws -> [HKQuantityType : HKUnit] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[HKQuantityType : HKUnit], any Error>) in preferredUnits(for: a, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func enableBackgroundDelivery(for a: HKObjectType, frequency: HKUpdateFrequency) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in enableBackgroundDelivery(for: a, frequency: frequency, withCompletion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func disableBackgroundDelivery(for a: HKObjectType) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in disableBackgroundDelivery(for: a, withCompletion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func disableAllBackgroundDelivery() async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in disableAllBackgroundDelivery(completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  public func splitTotalEnergy(_ a: HKQuantity, start: Date, end: Date) async throws -> (HKQuantity, HKQuantity) { try await withCheckedThrowingContinuation { (done: CheckedContinuation<(HKQuantity, HKQuantity), any Error>) in splitTotalEnergy(a, start: start, end: end, resultsHandler: { x, y, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: (x!, y!)) } }) } }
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
extension HKCharacteristicType {
  public convenience init(_ a: HKCharacteristicTypeIdentifier) { self.init() }
}
extension HKQuantityType {
  public convenience init(_ a: HKQuantityTypeIdentifier) { self.init() }
  public func `is`(compatibleWith: HKUnit) -> Bool { _idle(); return false }
}
extension HKCategoryType {
  public convenience init(_ a: HKCategoryTypeIdentifier) { self.init() }
}
extension HKCorrelationType {
  public convenience init(_ a: HKCorrelationTypeIdentifier) { self.init() }
}
open class HKAudiogramSampleType: NSObject, @unchecked Sendable {
}
open class HKElectrocardiogramType: NSObject, @unchecked Sendable {
}
open class HKSeriesType: NSObject, @unchecked Sendable {
  public static func workoutRoute() -> Self { _missing("workoutRoute") }
  public static func heartbeat() -> Self { _missing("heartbeat") }
}
open class HKClinicalType: NSObject, @unchecked Sendable {
  public convenience init(_ a: HKClinicalTypeIdentifier) { self.init() }
}
extension HKObjectType {
  public static func quantityType(forIdentifier: HKQuantityTypeIdentifier) -> HKQuantityType? { _idle(); return nil }
  public static func categoryType(forIdentifier: HKCategoryTypeIdentifier) -> HKCategoryType? { _idle(); return nil }
  public static func characteristicType(forIdentifier: HKCharacteristicTypeIdentifier) -> HKCharacteristicType? { _idle(); return nil }
  public static func correlationType(forIdentifier: HKCorrelationTypeIdentifier) -> HKCorrelationType? { _idle(); return nil }
  public static func activitySummaryType() -> HKActivitySummaryType { _idle(); return HKActivitySummaryType() }
  public static func electrocardiogramType() -> HKElectrocardiogramType { _idle(); return HKElectrocardiogramType() }
  public static func audiogramSampleType() -> HKAudiogramSampleType { _idle(); return HKAudiogramSampleType() }
  public static func visionPrescriptionType() -> HKPrescriptionType { _idle(); return HKPrescriptionType() }
  public static func clinicalType(forIdentifier: HKClinicalTypeIdentifier) -> HKClinicalType? { _idle(); return nil }
  public static func seriesType(forIdentifier: String) -> HKSeriesType? { _idle(); return nil }
  public static func documentType(forIdentifier: HKDocumentTypeIdentifier) -> HKDocumentType? { _idle(); return nil }
  public func requiresPerObjectAuthorization() -> Bool { _idle(); return false }
  public static func medicationDoseEventType() -> HKMedicationDoseEventType { _idle(); return HKMedicationDoseEventType() }
  public static func stateOfMindType() -> HKStateOfMindType { _idle(); return HKStateOfMindType() }
  public static func userAnnotatedMedicationType() -> HKUserAnnotatedMedicationType { _idle(); return HKUserAnnotatedMedicationType() }
}
extension HKQuantityTypeIdentifier {
  public init(rawValue: String) { self.rawValue = rawValue }
}
public enum HKVO2MaxTestType: Int, Sendable {
  case maxExercise
  case predictionSubMaxExercise
  case predictionNonExercise
  case predictionStepTest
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
  case active
  case notSet
  case sedentary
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
  case postprandial
  case preprandial
}
public enum HKInsulinDeliveryReason: Int, Sendable {
  case basal
  case bolus
}
extension HKCategoryTypeIdentifier {
  public init(rawValue: String) { self.rawValue = rawValue }
}
public enum HKCategoryValueEnvironmentalAudioExposureEvent: Int, Sendable {
  case momentaryLimit
}
public enum HKCategoryValueHeadphoneAudioExposureEvent: Int, Sendable {
  case sevenDayLimit
}
extension HKCharacteristicTypeIdentifier {
  public init(rawValue: String) { self.rawValue = rawValue }
}
extension HKCorrelationTypeIdentifier {
  public init(rawValue: String) { self.rawValue = rawValue }
}
public struct HKDocumentTypeIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let CDA = HKDocumentTypeIdentifier(rawValue: "CDA")
}
open class HKAttachment: NSObject, @unchecked Sendable {
  open var name: String = ""
  open var identifier: UUID = UUID()
  private var _contentType: UTType?; open var contentType: UTType { get { if let it = _contentType { return it }; let it: UTType = .data; _contentType = it; return it } set { _contentType = newValue } }
  open var size: Int = 0
  open var creationDate: Date = Date(timeIntervalSince1970: 0)
  open var metadata: [String : Any]? = nil
}
extension HKAttachment { public struct AsyncBytes: @unchecked Sendable {
  init() {}
} }
open class HKAttachmentStore: NSObject, @unchecked Sendable {
  public convenience init(healthStore: HKHealthStore) { self.init() }
  open func addAttachment(to: HKObject, name: String, contentType: UTType, url: URL, metadata: [String : Any]) async throws -> HKAttachment { throw _unavailable() }
  open func addAttachment(to: HKObject, name: String, contentType: UTType, url: URL, metadata: [String : Any], completion: @escaping (HKAttachment?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  open func getAttachments(for a: HKObject, completion: @escaping ([HKAttachment]?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  open func dataReader(for a: HKAttachment) -> HKAttachmentDataReader { _idle(); return HKAttachmentDataReader() }
  @discardableResult open func getData(for a: HKAttachment, completion: @escaping (Data?, (any Error)?) -> Void) -> Progress { _idle(); return completion(nil, _unavailable()); return Progress(totalUnitCount: 0) }
  @discardableResult open func streamData(for a: HKAttachment, dataHandler: @escaping (Data?, (any Error)?, Bool) -> Void) -> Progress { _idle(); return dataHandler(nil, _unavailable(), false); return Progress(totalUnitCount: 0) }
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
  case unspecified
  case light
  case medium
  case heavy
  case none
}
public enum HKCategoryValueMenopausalState: Int, Sendable {
  case menopause
  case perimenopause
  case none
}
public enum HKAppleSleepingBreathingDisturbancesClassification: Int, Sendable, CaseIterable {
  case elevated
  case notElevated
  public var minimum: HKQuantity { _missing() }
}
public struct HKClinicalTypeIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let allergyRecord = HKClinicalTypeIdentifier(rawValue: "allergyRecord")
  public static let clinicalNoteRecord = HKClinicalTypeIdentifier(rawValue: "clinicalNoteRecord")
  public static let conditionRecord = HKClinicalTypeIdentifier(rawValue: "conditionRecord")
  public static let immunizationRecord = HKClinicalTypeIdentifier(rawValue: "immunizationRecord")
  public static let labResultRecord = HKClinicalTypeIdentifier(rawValue: "labResultRecord")
  public static let medicationRecord = HKClinicalTypeIdentifier(rawValue: "medicationRecord")
  public static let procedureRecord = HKClinicalTypeIdentifier(rawValue: "procedureRecord")
  public static let vitalSignRecord = HKClinicalTypeIdentifier(rawValue: "vitalSignRecord")
  public static let coverageRecord = HKClinicalTypeIdentifier(rawValue: "coverageRecord")
}
public struct BufferedAsyncByteIterator: @unchecked Sendable {
  init() {}
}
open class HKCumulativeQuantitySample: NSObject, @unchecked Sendable {
  private var _sumQuantity: HKQuantity?; open var sumQuantity: HKQuantity { get { if let it = _sumQuantity { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _sumQuantity = it; return it } set { _sumQuantity = newValue } }
}
open class HKDiscreteQuantitySample: NSObject, @unchecked Sendable {
  private var _averageQuantity: HKQuantity?; open var averageQuantity: HKQuantity { get { if let it = _averageQuantity { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _averageQuantity = it; return it } set { _averageQuantity = newValue } }
  private var _maximumQuantity: HKQuantity?; open var maximumQuantity: HKQuantity { get { if let it = _maximumQuantity { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _maximumQuantity = it; return it } set { _maximumQuantity = newValue } }
  private var _minimumQuantity: HKQuantity?; open var minimumQuantity: HKQuantity { get { if let it = _minimumQuantity { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _minimumQuantity = it; return it } set { _minimumQuantity = newValue } }
  private var _mostRecentQuantity: HKQuantity?; open var mostRecentQuantity: HKQuantity { get { if let it = _mostRecentQuantity { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _mostRecentQuantity = it; return it } set { _mostRecentQuantity = newValue } }
  private var _mostRecentQuantityDateInterval: DateInterval?; open var mostRecentQuantityDateInterval: DateInterval { get { if let it = _mostRecentQuantityDateInterval { return it }; let it: DateInterval = DateInterval(); _mostRecentQuantityDateInterval = it; return it } set { _mostRecentQuantityDateInterval = newValue } }
}
extension HKQuantitySample {
  public convenience init(type: HKQuantityType, quantity: HKQuantity, startDate: Date, endDate: Date) { self.init(); self.quantity = quantity }
  public convenience init(type: HKQuantityType, quantity: HKQuantity, startDate: Date, endDate: Date, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.quantity = quantity }
  public convenience init(type: HKQuantityType, quantity: HKQuantity, startDate: Date, endDate: Date, metadata: [String : Any]? = nil) { self.init(); self.quantity = quantity }
}
extension HKCategorySample {
  public convenience init(type: HKCategoryType, value: Int, start: Date, end: Date) { self.init(); self.value = value }
  public convenience init(type: HKCategoryType, value: Int, start: Date, end: Date, metadata: [String : Any]? = nil) { self.init(); self.value = value }
  public convenience init(type: HKCategoryType, value: Int, start: Date, end: Date, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.value = value }
  public convenience init(type: HKCategoryType, value: Int, startDate: Date, endDate: Date) { self.init(); self.value = value }
  public convenience init(type: HKCategoryType, value: Int, startDate: Date, endDate: Date, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.value = value }
  public convenience init(type: HKCategoryType, value: Int, startDate: Date, endDate: Date, metadata: [String : Any]? = nil) { self.init(); self.value = value }
}
public enum HKCategoryValueCervicalMucusQuality: Int, Sendable {
  case dry
  case sticky
  case creamy
  case watery
  case eggWhite
}
public enum HKCategoryValueMenstrualFlow: Int, Sendable {
  case unspecified
  case none
  case light
  case medium
  case heavy
}
public enum HKCategoryValueOvulationTestResult: Int, Sendable {
  case negative
  case luteinizingHormoneSurge
  case indeterminate
  case estrogenSurge
  public static var positive: HKCategoryValueOvulationTestResult { .negative }
}
public enum HKCategoryValueContraceptive: Int, Sendable {
  case unspecified
  case implant
  case injection
  case intrauterineDevice
  case intravaginalRing
  case oral
  case patch
}
public enum HKCategoryValueAppetiteChanges: Int, Sendable {
  case decreased
  case increased
  case noChange
  case unspecified
}
public enum HKCategoryValueLowCardioFitnessEvent: Int, Sendable {
  case lowFitness
}
public enum HKAppleWalkingSteadinessClassification: Int, Sendable, CaseIterable {
  case ok
  case low
  case veryLow
  public var minimum: HKQuantity { _missing() }
  public var maximum: HKQuantity { _missing() }
}
public enum HKCategoryValueAppleWalkingSteadinessEvent: Int, Sendable {
  case initialLow
  case initialVeryLow
  case repeatLow
  case repeatVeryLow
}
public enum HKCategoryValuePregnancyTestResult: Int, Sendable {
  case positive
  case negative
  case indeterminate
}
public enum HKCategoryValueProgesteroneTestResult: Int, Sendable {
  case positive
  case negative
  case indeterminate
}
public enum HKCategoryValueAudioExposureEvent: Int, Sendable {
  case loudEnvironment
}
extension HKCorrelation {
  public convenience init(type: HKCorrelationType, start: Date, end: Date, objects: Set<HKSample>) { self.init(); self.objects = objects }
  public convenience init(type: HKCorrelationType, start: Date, end: Date, objects: Set<HKSample>, metadata: [String : Any]? = nil) { self.init(); self.objects = objects }
  public convenience init(type: HKCorrelationType, start: Date, end: Date, objects: Set<HKSample>, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.objects = objects }
  public convenience init(type: HKCorrelationType, startDate: Date, endDate: Date, objects: Set<HKSample>) { self.init(); self.objects = objects }
  public convenience init(type: HKCorrelationType, startDate: Date, endDate: Date, objects: Set<HKSample>, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.objects = objects }
  public convenience init(type: HKCorrelationType, startDate: Date, endDate: Date, objects: Set<HKSample>, metadata: [String : Any]? = nil) { self.init(); self.objects = objects }
  public func objects(for a: HKObjectType) -> Set<HKSample> { _idle(); return [] }
}
extension HKQuantity {
  public convenience init(unit: HKUnit, doubleValue: Double) { self.init() }
  public func `is`(compatibleWith: HKUnit) -> Bool { _idle(); return false }
  public func doubleValue(for a: HKUnit) -> Double { _idle(); return 0 }
}
extension HKUnit {
  public convenience init(from: String) { self.init() }
  public convenience init(from: EnergyFormatter.Unit) { self.init() }
  public convenience init(from: LengthFormatter.Unit) { self.init() }
  public convenience init(from: MassFormatter.Unit) { self.init() }
  public convenience init(fromEnergyFormatterUnit: EnergyFormatter.Unit) { self.init() }
  public convenience init(fromLengthFormatterUnit: LengthFormatter.Unit) { self.init() }
  public convenience init(fromMassFormatterUnit: MassFormatter.Unit) { self.init() }
  public convenience init(fromString: String) { self.init() }
  public func isNull() -> Bool { _idle(); return false }
  public static func energyFormatterUnit(from: HKUnit) -> EnergyFormatter.Unit { _missing("energyFormatterUnit") }
  public static func lengthFormatterUnit(from: HKUnit) -> LengthFormatter.Unit { _missing("lengthFormatterUnit") }
  public static func massFormatterUnit(from: HKUnit) -> MassFormatter.Unit { _missing("massFormatterUnit") }
  public static func gram() -> Self { _missing("gram") }
  public static func gramUnit(with: HKMetricPrefix) -> Self { _missing("gramUnit") }
  public static func ounce() -> Self { _missing("ounce") }
  public static func pound() -> Self { _missing("pound") }
  public static func stone() -> Self { _missing("stone") }
  public static func moleUnit(withMolarMass: Double) -> Self { _missing("moleUnit") }
  public static func moleUnit(with: HKMetricPrefix, molarMass: Double) -> Self { _missing("moleUnit") }
  public static func meter() -> Self { _missing("meter") }
  public static func meterUnit(with: HKMetricPrefix) -> Self { _missing("meterUnit") }
  public static func inch() -> Self { _missing("inch") }
  public static func foot() -> Self { _missing("foot") }
  public static func yard() -> Self { _missing("yard") }
  public static func mile() -> Self { _missing("mile") }
  public static func liter() -> Self { _missing("liter") }
  public static func literUnit(with: HKMetricPrefix) -> Self { _missing("literUnit") }
  public static func fluidOunceUS() -> Self { _missing("fluidOunceUS") }
  public static func fluidOunceImperial() -> Self { _missing("fluidOunceImperial") }
  public static func cupUS() -> Self { _missing("cupUS") }
  public static func cupImperial() -> Self { _missing("cupImperial") }
  public static func pintUS() -> Self { _missing("pintUS") }
  public static func pintImperial() -> Self { _missing("pintImperial") }
  public static func pascal() -> Self { _missing("pascal") }
  public static func pascalUnit(with: HKMetricPrefix) -> Self { _missing("pascalUnit") }
  public static func millimeterOfMercury() -> Self { _missing("millimeterOfMercury") }
  public static func inchesOfMercury() -> Self { _missing("inchesOfMercury") }
  public static func centimeterOfWater() -> Self { _missing("centimeterOfWater") }
  public static func atmosphere() -> Self { _missing("atmosphere") }
  public static func decibelAWeightedSoundPressureLevel() -> Self { _missing("decibelAWeightedSoundPressureLevel") }
  public static func second() -> Self { _missing("second") }
  public static func secondUnit(with: HKMetricPrefix) -> Self { _missing("secondUnit") }
  public static func minute() -> Self { _missing("minute") }
  public static func hour() -> Self { _missing("hour") }
  public static func day() -> Self { _missing("day") }
  public static func joule() -> Self { _missing("joule") }
  public static func jouleUnit(with: HKMetricPrefix) -> Self { _missing("jouleUnit") }
  public static func kilocalorie() -> Self { _missing("kilocalorie") }
  public static func largeCalorie() -> Self { _missing("largeCalorie") }
  public static func smallCalorie() -> Self { _missing("smallCalorie") }
  public static func calorie() -> Self { _missing("calorie") }
  public static func watt() -> Self { _missing("watt") }
  public static func wattUnit(with: HKMetricPrefix) -> Self { _missing("wattUnit") }
  public static func degreeCelsius() -> Self { _missing("degreeCelsius") }
  public static func degreeFahrenheit() -> Self { _missing("degreeFahrenheit") }
  public static func kelvin() -> Self { _missing("kelvin") }
  public static func decibelHearingLevel() -> Self { _missing("decibelHearingLevel") }
  public static func hertz() -> Self { _missing("hertz") }
  public static func hertzUnit(with: HKMetricPrefix) -> Self { _missing("hertzUnit") }
  public static func diopter() -> Self { _missing("diopter") }
  public static func prismDiopter() -> Self { _missing("prismDiopter") }
  public static func degreeAngle() -> Self { _missing("degreeAngle") }
  public static func radianAngle() -> Self { _missing("radianAngle") }
  public static func radianAngleUnit(with: HKMetricPrefix) -> Self { _missing("radianAngleUnit") }
  public static func siemen() -> Self { _missing("siemen") }
  public static func siemenUnit(with: HKMetricPrefix) -> Self { _missing("siemenUnit") }
  public static func volt() -> Self { _missing("volt") }
  public static func voltUnit(with: HKMetricPrefix) -> Self { _missing("voltUnit") }
  public static func internationalUnit() -> Self { _missing("internationalUnit") }
  public static func count() -> Self { _missing("count") }
  public static func percent() -> Self { _missing("percent") }
  public func unitMultiplied(by: HKUnit) -> HKUnit { _idle(); return HKUnit() }
  public func unitDivided(by: HKUnit) -> HKUnit { _idle(); return HKUnit() }
  public func unitRaised(toPower: Int) -> HKUnit { _idle(); return HKUnit() }
  public func reciprocal() -> HKUnit { _idle(); return HKUnit() }
  public static func appleEffortScore() -> Self { _missing("appleEffortScore") }
  public static func lux() -> Self { _missing("lux") }
  public static func luxUnit(with: HKMetricPrefix) -> Self { _missing("luxUnit") }
}
public enum HKDevicePlacementSide: Int, Sendable {
  case central
  case left
  case right
  case unknown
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
  case maxExercise20Minute
  case maxExercise60Minute
  case predictionExercise
  case rampTest
}
public enum HKPhysicalEffortEstimationType: Int, Sendable {
  case activityLookup
  case deviceSensed
}
public enum HKWorkoutSwimmingLocationType: Int, Sendable {
  case openWater
  case pool
  case unknown
}
public enum HKSwimmingStrokeStyle: Int, Sendable {
  case backstroke
  case breaststroke
  case butterfly
  case freestyle
  case mixed
  case kickboard
  case unknown
}
public enum HKWaterSalinity: Int, Sendable {
  case freshWater
  case saltWater
}
public enum HKUserMotionContext: Int, Sendable {
  case notSet
  case active
  case stationary
}
public enum HKHeartRateRecoveryTestType: Int, Sendable {
  case maxExercise
  case predictionNonExercise
  case predictionSubMaxExercise
  case stepTest
}
public enum HKAppleECGAlgorithmVersion: Int, Sendable {
  case version1
  case version2
}
open class HKQuantitySeriesSampleBuilder: NSObject, @unchecked Sendable {
  private var _quantityType: HKQuantityType?; open var quantityType: HKQuantityType { get { if let it = _quantityType { return it }; let it: HKQuantityType = HKQuantityType(); _quantityType = it; return it } set { _quantityType = newValue } }
  open var startDate: Date = Date(timeIntervalSince1970: 0)
  open var device: HKDevice? = nil
  public convenience init(healthStore: HKHealthStore, quantityType: HKQuantityType, startDate: Date, device: HKDevice? = nil) { self.init(); self.quantityType = quantityType; self.startDate = startDate; self.device = device }
  open func insert(_ a: HKQuantity, at: Date) throws { throw _unavailable() }
  open func insert(_ a: HKQuantity, for b: DateInterval) throws { throw _unavailable() }
  open func discard() { _idle() }
  open func finishSeries(metadata: [String : Any]? = nil, completion: @escaping ([HKQuantitySample]?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  open func finishSeries(metadata: [String : Any]? = nil, endDate: Date? = nil, completion: @escaping ([HKQuantitySample]?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  open func finishSeries(metadata: [String : Any]? = nil) async throws -> [HKQuantitySample] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[HKQuantitySample], any Error>) in finishSeries(metadata: metadata, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func finishSeries(metadata: [String : Any]? = nil, endDate: Date? = nil) async throws -> [HKQuantitySample] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[HKQuantitySample], any Error>) in finishSeries(metadata: metadata, endDate: endDate, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
open class HKHeartbeatSeriesBuilder: NSObject, @unchecked Sendable {
  public static var maximumCount: Int { 0 }
  public convenience init(healthStore: HKHealthStore, device: HKDevice? = nil, start: Date) { self.init() }
  public convenience init(healthStore: HKHealthStore, device: HKDevice? = nil, startDate: Date) { self.init() }
  open func addHeartbeatWithTimeInterval(sinceSeriesStartDate: TimeInterval, precededByGap: Bool, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  open func addMetadata(_ a: [String : Any], completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  open func finishSeries(completion: @escaping (HKHeartbeatSeriesSample?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  @discardableResult open func addHeartbeatWithTimeInterval(sinceSeriesStartDate: TimeInterval, precededByGap: Bool) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in addHeartbeatWithTimeInterval(sinceSeriesStartDate: sinceSeriesStartDate, precededByGap: precededByGap, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult open func addMetadata(_ a: [String : Any]) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in addMetadata(a, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  open func finishSeries() async throws -> HKHeartbeatSeriesSample { try await withCheckedThrowingContinuation { (done: CheckedContinuation<HKHeartbeatSeriesSample, any Error>) in finishSeries(completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
open class HKHeartbeatSeriesSample: NSObject, @unchecked Sendable {
}
open class HKElectrocardiogram: NSObject, @unchecked Sendable {
  open var classification: HKElectrocardiogram.Classification = .sinusRhythm
  open var averageHeartRate: HKQuantity? = nil
  open var symptomsStatus: HKElectrocardiogram.SymptomsStatus = .none
  open var numberOfVoltageMeasurements: Int = 0
  open var samplingFrequency: HKQuantity? = nil
}
extension HKElectrocardiogram { public enum Classification: Int, Sendable {
  case sinusRhythm
  case atrialFibrillation
  case inconclusiveHighHeartRate
  case inconclusiveLowHeartRate
  case inconclusivePoorReading
  case inconclusiveOther
  case unrecognized
  case notSet
} }
extension HKElectrocardiogram { public enum SymptomsStatus: Int, Sendable {
  case none
  case present
  case notSet
} }
extension HKElectrocardiogram { open class VoltageMeasurement: NSObject, @unchecked Sendable {
  open var timeSinceSampleStart: TimeInterval = 0
  open func quantity(for a: HKElectrocardiogram.Lead) -> HKQuantity? { _idle(); return nil }
} }
extension HKElectrocardiogram { public enum Lead: Int, Sendable {
  case appleWatchSimilarToLeadI
} }
open class HKAudiogramSample: NSObject, @unchecked Sendable {
  open var sensitivityPoints: [HKAudiogramSensitivityPoint] = []
  public convenience init(sensitivityPoints: [HKAudiogramSensitivityPoint], start: Date, end: Date, metadata: [String : Any]? = nil) { self.init(); self.sensitivityPoints = sensitivityPoints }
  public convenience init(sensitivityPoints: [HKAudiogramSensitivityPoint], start: Date, end: Date, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.sensitivityPoints = sensitivityPoints }
  public convenience init(sensitivityPoints: [HKAudiogramSensitivityPoint], startDate: Date, endDate: Date, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.sensitivityPoints = sensitivityPoints }
  public convenience init(sensitivityPoints: [HKAudiogramSensitivityPoint], startDate: Date, endDate: Date, metadata: [String : Any]? = nil) { self.init(); self.sensitivityPoints = sensitivityPoints }
}
open class HKAudiogramSensitivityPoint: NSObject, @unchecked Sendable {
  private var _frequency: HKQuantity?; open var frequency: HKQuantity { get { if let it = _frequency { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _frequency = it; return it } set { _frequency = newValue } }
  open var leftEarSensitivity: HKQuantity? = nil
  open var rightEarSensitivity: HKQuantity? = nil
  open var tests: [HKAudiogramSensitivityTest] = []
  public convenience init(frequency: HKQuantity, leftEarSensitivity: HKQuantity? = nil, rightEarSensitivity: HKQuantity? = nil) throws { self.init(); self.frequency = frequency; self.leftEarSensitivity = leftEarSensitivity; self.rightEarSensitivity = rightEarSensitivity }
  public convenience init(frequency: HKQuantity, tests: [HKAudiogramSensitivityTest]) throws { self.init(); self.frequency = frequency; self.tests = tests }
}
open class HKClinicalRecord: NSObject, @unchecked Sendable {
  private var _clinicalType: HKClinicalType?; open var clinicalType: HKClinicalType { get { if let it = _clinicalType { return it }; let it: HKClinicalType = HKClinicalType(); _clinicalType = it; return it } set { _clinicalType = newValue } }
  open var displayName: String = ""
  open var fhirResource: HKFHIRResource? = nil
}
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
  public static let dstu2 = HKFHIRRelease(rawValue: "dstu2")
  public static let r4 = HKFHIRRelease(rawValue: "r4")
  public static let unknown = HKFHIRRelease(rawValue: "unknown")
}
public struct HKFHIRResourceType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let allergyIntolerance = HKFHIRResourceType(rawValue: "allergyIntolerance")
  public static let condition = HKFHIRResourceType(rawValue: "condition")
  public static let diagnosticReport = HKFHIRResourceType(rawValue: "diagnosticReport")
  public static let documentReference = HKFHIRResourceType(rawValue: "documentReference")
  public static let immunization = HKFHIRResourceType(rawValue: "immunization")
  public static let medicationOrder = HKFHIRResourceType(rawValue: "medicationOrder")
  public static let medicationDispense = HKFHIRResourceType(rawValue: "medicationDispense")
  public static let medicationStatement = HKFHIRResourceType(rawValue: "medicationStatement")
  public static let medicationRequest = HKFHIRResourceType(rawValue: "medicationRequest")
  public static let observation = HKFHIRResourceType(rawValue: "observation")
  public static let procedure = HKFHIRResourceType(rawValue: "procedure")
  public static let coverage = HKFHIRResourceType(rawValue: "coverage")
}
open class HKVerifiableClinicalRecord: NSObject, @unchecked Sendable {
  private var _subject: HKVerifiableClinicalRecordSubject?; open var subject: HKVerifiableClinicalRecordSubject { get { if let it = _subject { return it }; let it: HKVerifiableClinicalRecordSubject = HKVerifiableClinicalRecordSubject(); _subject = it; return it } set { _subject = newValue } }
  open var issuerIdentifier: String = ""
  open var issuedDate: Date = Date(timeIntervalSince1970: 0)
  open var relevantDate: Date = Date(timeIntervalSince1970: 0)
  open var expirationDate: Date? = nil
  open var recordTypes: [String] = []
  open var sourceType: HKVerifiableClinicalRecordSourceType? = nil
  open var itemNames: [String] = []
  open var dataRepresentation: Data = Data()
  open var jwsRepresentation: Data = Data()
}
public struct HKVerifiableClinicalRecordSourceType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let euDigitalCOVIDCertificate = HKVerifiableClinicalRecordSourceType(rawValue: "euDigitalCOVIDCertificate")
  public static let smartHealthCard = HKVerifiableClinicalRecordSourceType(rawValue: "smartHealthCard")
}
open class HKVerifiableClinicalRecordSubject: NSObject, @unchecked Sendable {
  open var fullName: String = ""
  open var dateOfBirthComponents: DateComponents? = nil
}
open class HKCDADocumentSample: NSObject, @unchecked Sendable {
  open var document: HKCDADocument? = nil
  public convenience init(data: Data, start: Date, end: Date, metadata: [String : Any]? = nil) throws { self.init() }
  public convenience init(data: Data, startDate: Date, endDate: Date, metadata: [String : Any]? = nil) throws { self.init() }
}
open class HKCDADocument: NSObject, @unchecked Sendable {
  open var authorName: String = ""
  open var custodianName: String = ""
  open var documentData: Data? = nil
  open var patientName: String = ""
  open var title: String = ""
}
open class HKDocumentSample: NSObject, @unchecked Sendable {
  private var _documentType: HKDocumentType?; open var documentType: HKDocumentType { get { if let it = _documentType { return it }; let it: HKDocumentType = HKDocumentType(); _documentType = it; return it } set { _documentType = newValue } }
}
open class HKDocumentType: NSObject, @unchecked Sendable {
  public convenience init(_ a: HKDocumentTypeIdentifier) { self.init() }
}
open class HKVisionPrescription: NSObject, @unchecked Sendable {
  open var prescriptionType: HKVisionPrescriptionType = .glasses
  open var dateIssued: Date = Date(timeIntervalSince1970: 0)
  open var expirationDate: Date? = nil
  public convenience init(type: HKVisionPrescriptionType, dateIssued: Date, expirationDate: Date? = nil, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.dateIssued = dateIssued; self.expirationDate = expirationDate }
}
public enum HKVisionPrescriptionType: UInt, Sendable {
  case glasses
  case contacts
}
open class HKGlassesPrescription: NSObject, @unchecked Sendable {
  open var leftEye: HKGlassesLensSpecification? = nil
  open var rightEye: HKGlassesLensSpecification? = nil
  public convenience init(rightEyeSpecification: HKGlassesLensSpecification? = nil, leftEyeSpecification: HKGlassesLensSpecification? = nil, dateIssued: Date, expirationDate: Date? = nil, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init() }
}
open class HKContactsPrescription: NSObject, @unchecked Sendable {
  open var brand: String = ""
  open var leftEye: HKContactsLensSpecification? = nil
  open var rightEye: HKContactsLensSpecification? = nil
  public convenience init(rightEyeSpecification: HKContactsLensSpecification? = nil, leftEyeSpecification: HKContactsLensSpecification? = nil, brand: String, dateIssued: Date, expirationDate: Date? = nil, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.brand = brand }
}
open class HKGlassesLensSpecification: NSObject, @unchecked Sendable {
  open var farPupillaryDistance: HKQuantity? = nil
  open var nearPupillaryDistance: HKQuantity? = nil
  open var prism: HKVisionPrism? = nil
  open var vertexDistance: HKQuantity? = nil
  public convenience init(sphere: HKQuantity, cylinder: HKQuantity? = nil, axis: HKQuantity? = nil, addPower: HKQuantity? = nil, vertexDistance: HKQuantity? = nil, prism: HKVisionPrism? = nil, farPupillaryDistance: HKQuantity? = nil, nearPupillaryDistance: HKQuantity? = nil) { self.init(); self.vertexDistance = vertexDistance; self.prism = prism; self.farPupillaryDistance = farPupillaryDistance; self.nearPupillaryDistance = nearPupillaryDistance }
}
open class HKContactsLensSpecification: NSObject, @unchecked Sendable {
  open var baseCurve: HKQuantity? = nil
  open var diameter: HKQuantity? = nil
  public convenience init(sphere: HKQuantity, cylinder: HKQuantity? = nil, axis: HKQuantity? = nil, addPower: HKQuantity? = nil, baseCurve: HKQuantity? = nil, diameter: HKQuantity? = nil) { self.init(); self.baseCurve = baseCurve; self.diameter = diameter }
}
open class HKLensSpecification: NSObject, @unchecked Sendable {
  private var _sphere: HKQuantity?; open var sphere: HKQuantity { get { if let it = _sphere { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _sphere = it; return it } set { _sphere = newValue } }
  open var cylinder: HKQuantity? = nil
  open var axis: HKQuantity? = nil
  open var addPower: HKQuantity? = nil
}
open class HKVisionPrism: NSObject, @unchecked Sendable {
  open var eye: HKVisionEye = .left
  private var _amount: HKQuantity?; open var amount: HKQuantity { get { if let it = _amount { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _amount = it; return it } set { _amount = newValue } }
  private var _angle: HKQuantity?; open var angle: HKQuantity { get { if let it = _angle { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _angle = it; return it } set { _angle = newValue } }
  private var _horizontalAmount: HKQuantity?; open var horizontalAmount: HKQuantity { get { if let it = _horizontalAmount { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _horizontalAmount = it; return it } set { _horizontalAmount = newValue } }
  open var horizontalBase: HKPrismBase = .none
  private var _verticalAmount: HKQuantity?; open var verticalAmount: HKQuantity { get { if let it = _verticalAmount { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _verticalAmount = it; return it } set { _verticalAmount = newValue } }
  open var verticalBase: HKPrismBase = .none
  public convenience init(amount: HKQuantity, angle: HKQuantity, eye: HKVisionEye) { self.init(); self.amount = amount; self.angle = angle; self.eye = eye }
  public convenience init(verticalAmount: HKQuantity, verticalBase: HKPrismBase, horizontalAmount: HKQuantity, horizontalBase: HKPrismBase, eye: HKVisionEye) { self.init(); self.verticalAmount = verticalAmount; self.verticalBase = verticalBase; self.horizontalAmount = horizontalAmount; self.horizontalBase = horizontalBase; self.eye = eye }
}
public enum HKVisionEye: Int, Sendable {
  case left
  case right
}
public enum HKPrismBase: Int, Sendable {
  case none
  case up
  case down
  case `in`
  case out
}
open class HKPrescriptionType: NSObject, @unchecked Sendable {
}
open class HKCumulativeQuantitySeriesSample: NSObject, @unchecked Sendable {
  private var _sum: HKQuantity?; open var sum: HKQuantity { get { if let it = _sum { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _sum = it; return it } set { _sum = newValue } }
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
extension HKSampleQuery {
  public convenience init(sampleType: HKSampleType, predicate: NSPredicate? = nil, limit: Int, sortDescriptors: [NSSortDescriptor]? = nil, resultsHandler: @escaping (HKSampleQuery, [HKSample]?, (any Error)?) -> Void) { self.init(); self.limit = limit; self.sortDescriptors = sortDescriptors }
  public convenience init(queryDescriptors: [HKQueryDescriptor], limit: Int, resultsHandler: @escaping (HKSampleQuery, [HKSample]?, (any Error)?) -> Void) { self.init(); self.limit = limit }
  public convenience init(queryDescriptors: [HKQueryDescriptor], limit: Int, sortDescriptors: [NSSortDescriptor], resultsHandler: @escaping (HKSampleQuery, [HKSample]?, (any Error)?) -> Void) { self.init(); self.limit = limit; self.sortDescriptors = sortDescriptors }
}
open class HKCorrelationQuery: NSObject, @unchecked Sendable {
  private var _correlationType: HKCorrelationType?; open var correlationType: HKCorrelationType { get { if let it = _correlationType { return it }; let it: HKCorrelationType = HKCorrelationType(); _correlationType = it; return it } set { _correlationType = newValue } }
  open var samplePredicates: [HKSampleType : NSPredicate]? = nil
  public convenience init(type: HKCorrelationType, predicate: NSPredicate? = nil, samplePredicates: [HKSampleType : NSPredicate]? = nil, completion: @escaping (HKCorrelationQuery, [HKCorrelation]?, (any Error)?) -> Void) { self.init(); self.samplePredicates = samplePredicates }
}
extension HKQueryDescriptor {
}
extension HKQuery {
  public static func predicateForObjects(from: Set<HKDevice>) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForObjects(withDeviceProperty: String, allowedValues: Set<String>) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForObjects(from: Set<HKSourceRevision>) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForObjectsWithNoCorrelation() -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForClinicalRecords(from: HKSource, fhirResourceType: HKFHIRResourceType, identifier: String) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForClinicalRecords(withFHIRResourceType: HKFHIRResourceType) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForVerifiableClinicalRecords(withRelevantDateWithin: DateInterval) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForWorkouts(activityPredicate: NSPredicate) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForWorkoutActivities(workoutActivityType: HKWorkoutActivityType) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForWorkoutActivities(start: Date? = nil, end: Date? = nil, options: HKQueryOptions = []) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForActivitySummary(with: DateComponents) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicate(forActivitySummariesBetweenStart: DateComponents, end: DateComponents) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForElectrocardiograms(classification: HKElectrocardiogram.Classification) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForElectrocardiograms(symptomsStatus: HKElectrocardiogram.SymptomsStatus) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForObjectsAssociated(electrocardiogram: HKElectrocardiogram) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForMedicationDoseEvent(medicationConceptIdentifier: HKHealthConceptIdentifier) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForMedicationDoseEvent(medicationConceptIdentifiers: Set<HKHealthConceptIdentifier>) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForMedicationDoseEvent(scheduledDate: Date) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForMedicationDoseEvent(scheduledDates: Set<Date>) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForMedicationDoseEvent(scheduledStart: Date? = nil, end: Date? = nil) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForMedicationDoseEvent(status: HKMedicationDoseEvent.LogStatus) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForMedicationDoseEvent(statuses: Set<NSNumber>) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForStatesOfMind(with: HKStateOfMind.Label) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForStatesOfMind(with: HKStateOfMind.Kind) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForStatesOfMind(with: HKStateOfMind.Association) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForUserAnnotatedMedications(hasSchedule: Bool) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForUserAnnotatedMedications(isArchived: Bool) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForWorkoutEffortSamplesRelated(workout: HKWorkout, activity: HKWorkoutActivity? = nil) -> NSPredicate { _idle(); return NSPredicate(value: true) }
}
extension HKQueryOptions {
}
public protocol HKCategoryValuePredicateProviding {
}
extension HKCategoryValuePredicateProviding {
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
open class HKQuantitySeriesSampleQuery: NSObject, @unchecked Sendable {
  open var includeSample: Bool = false
  open var orderByQuantitySampleStartDate: Bool = false
  public convenience init(quantityType: HKQuantityType, predicate: NSPredicate? = nil, quantityHandler: @escaping (HKQuantitySeriesSampleQuery, HKQuantity?, DateInterval?, HKQuantitySample?, Bool, (any Error)?) -> Void) { self.init() }
  public convenience init(sample: HKQuantitySample, quantityHandler: @escaping (HKQuantitySeriesSampleQuery, HKQuantity?, Date?, Bool, (any Error)?) -> Void) { self.init() }
}
public struct HKWorkoutRouteQueryDescriptor: @unchecked Sendable {
  private var _workoutRoute: HKWorkoutRoute?; public var workoutRoute: HKWorkoutRoute { get { _workoutRoute ?? HKWorkoutRoute() } set { _workoutRoute = newValue } }
  public init(_ a: HKWorkoutRoute) {  }
  init() {}
  public func results(for a: HKHealthStore) -> HKWorkoutRouteQueryDescriptor.Results { _idle(); return HKWorkoutRouteQueryDescriptor.Results() }
}
extension HKWorkoutRouteQueryDescriptor { public struct Results: @unchecked Sendable {
  init() {}
} }
extension HKWorkoutRouteQueryDescriptor.Results { public struct Iterator: @unchecked Sendable {
  init() {}
} }
open class HKWorkoutRouteQuery: NSObject, @unchecked Sendable {
  public convenience init(route: HKWorkoutRoute, dataHandler: @escaping (HKWorkoutRouteQuery, [CLLocation]?, Bool, (any Error)?) -> Void) { self.init() }
  public convenience init(route: HKWorkoutRoute, dateInterval: DateInterval, dataHandler: @escaping (HKWorkoutRouteQuery, [CLLocation]?, Bool, (any Error)?) -> Void) { self.init() }
}
public struct HKHeartbeatSeriesQueryDescriptor: @unchecked Sendable {
  private var _sample: HKHeartbeatSeriesSample?; public var sample: HKHeartbeatSeriesSample { get { _sample ?? HKHeartbeatSeriesSample() } set { _sample = newValue } }
  public init(_ a: HKHeartbeatSeriesSample) {  }
  init() {}
  public func results(for a: HKHealthStore) -> HKHeartbeatSeriesQueryDescriptor.Results { _idle(); return HKHeartbeatSeriesQueryDescriptor.Results() }
}
extension HKHeartbeatSeriesQueryDescriptor { public struct Results: @unchecked Sendable {
  init() {}
} }
extension HKHeartbeatSeriesQueryDescriptor.Results { public struct Iterator: @unchecked Sendable {
  init() {}
} }
extension HKHeartbeatSeriesQueryDescriptor { public struct Heartbeat: @unchecked Sendable {
  public var precededByGap: Bool = false
  public var timeIntervalSinceStart: TimeInterval = 0
  init() {}
} }
open class HKHeartbeatSeriesQuery: NSObject, @unchecked Sendable {
  public convenience init(heartbeatSeries: HKHeartbeatSeriesSample, dataHandler: @escaping (HKHeartbeatSeriesQuery, TimeInterval, Bool, Bool, (any Error)?) -> Void) { self.init() }
}
public struct HKElectrocardiogramQueryDescriptor: @unchecked Sendable {
  private var _electrocardiogram: HKElectrocardiogram?; public var electrocardiogram: HKElectrocardiogram { get { _electrocardiogram ?? HKElectrocardiogram() } set { _electrocardiogram = newValue } }
  public init(_ a: HKElectrocardiogram) {  }
  init() {}
  public func results(for a: HKHealthStore) -> HKElectrocardiogramQueryDescriptor.Results { _idle(); return HKElectrocardiogramQueryDescriptor.Results() }
}
extension HKElectrocardiogramQueryDescriptor { public struct Results: @unchecked Sendable {
  init() {}
} }
extension HKElectrocardiogramQueryDescriptor.Results { public struct Iterator: @unchecked Sendable {
  init() {}
} }
open class HKElectrocardiogramQuery: NSObject, @unchecked Sendable {
  public convenience init(_ a: HKElectrocardiogram, dataHandler: @escaping (HKElectrocardiogramQuery, HKElectrocardiogramQuery.Result) -> Void) { self.init() }
  public convenience init(electrocardiogram: HKElectrocardiogram, dataHandler: @escaping (HKElectrocardiogramQuery, HKElectrocardiogram.VoltageMeasurement?, Bool, (any Error)?) -> Void) { self.init() }
}
extension HKElectrocardiogramQuery { public enum Result: Sendable {
  case measurement(HKElectrocardiogram.VoltageMeasurement)
  case done
  case error(any Error)
} }
open class HKWorkoutEffortRelationship: NSObject, @unchecked Sendable {
  open var activity: HKWorkoutActivity? = nil
  open var samples: [HKSample]? = nil
  private var _workout: HKWorkout?; open var workout: HKWorkout { get { if let it = _workout { return it }; let it: HKWorkout = HKWorkout(); _workout = it; return it } set { _workout = newValue } }
}
open class HKWorkoutEffortRelationshipQuery: NSObject, @unchecked Sendable {
  public convenience init(predicate: NSPredicate? = nil, anchor: HKQueryAnchor? = nil, options: HKWorkoutEffortRelationshipQueryOptions, resultsHandler: @escaping (HKWorkoutEffortRelationshipQuery, [HKWorkoutEffortRelationship]?, HKQueryAnchor?, (any Error)?) -> Void) { self.init() }
}
public struct HKActivitySummaryQueryDescriptor: @unchecked Sendable {
  public var predicate: NSPredicate? = nil
  public init(predicate: NSPredicate? = nil) { self.predicate = predicate }
  init() {}
  public func result(for a: HKHealthStore) async throws -> [HKActivitySummary] { throw _unavailable() }
  public func results(for a: HKHealthStore) -> HKActivitySummaryQueryDescriptor.Results { _idle(); return HKActivitySummaryQueryDescriptor.Results() }
}
extension HKActivitySummaryQueryDescriptor { public struct Results: @unchecked Sendable {
  init() {}
} }
extension HKActivitySummaryQueryDescriptor.Results { public struct Iterator: @unchecked Sendable {
  init() {}
} }
open class HKActivitySummaryQuery: NSObject, @unchecked Sendable {
  open var updateHandler: ((HKActivitySummaryQuery, [HKActivitySummary]?, (any Error)?) -> Void)? = nil
  public convenience init(predicate: NSPredicate? = nil, resultsHandler: @escaping (HKActivitySummaryQuery, [HKActivitySummary]?, (any Error)?) -> Void) { self.init() }
}
extension HKAnchoredObjectQueryDescriptor { public struct Results: @unchecked Sendable {
  init() {}
} }
extension HKAnchoredObjectQueryDescriptor.Results { public struct Iterator: @unchecked Sendable {
  init() {}
} }
extension HKAnchoredObjectQuery {
  public convenience init(type: HKSampleType, predicate: NSPredicate? = nil, anchor: HKQueryAnchor? = nil, limit: Int, resultsHandler: @escaping (HKAnchoredObjectQuery, [HKSample]?, [HKDeletedObject]?, HKQueryAnchor?, (any Error)?) -> Void) { self.init() }
  public convenience init(queryDescriptors: [HKQueryDescriptor], anchor: HKQueryAnchor? = nil, limit: Int, resultsHandler: @escaping (HKAnchoredObjectQuery, [HKSample]?, [HKDeletedObject]?, HKQueryAnchor?, (any Error)?) -> Void) { self.init() }
  public convenience init(type: HKSampleType, predicate: NSPredicate? = nil, anchor: Int, limit: Int, completionHandler: @escaping (HKAnchoredObjectQuery, [HKSample]?, Int, (any Error)?) -> Void) { self.init() }
}
extension HKQueryAnchor {
}
public struct HKSourceQueryDescriptor: @unchecked Sendable {
  init() {}
  public func result(for a: HKHealthStore) async throws -> [HKSource] { throw _unavailable() }
}
extension HKSourceRevision {
  public convenience init(source: HKSource, version: String? = nil) { self.init(); self.source = source; self.version = version }
  public convenience init(source: HKSource, version: String? = nil, productType: String? = nil, operatingSystemVersion: OperatingSystemVersion) { self.init(); self.source = source; self.version = version; self.productType = productType; self.operatingSystemVersion = operatingSystemVersion }
}
extension HKSource {
  public static func `default`() -> HKSource { _idle(); return HKSource() }
}
extension HKDevice {
  public convenience init(name: String? = nil, manufacturer: String? = nil, model: String? = nil, hardwareVersion: String? = nil, firmwareVersion: String? = nil, softwareVersion: String? = nil, localIdentifier: String? = nil, udiDeviceIdentifier: String? = nil) { self.init(); self.name = name; self.manufacturer = manufacturer; self.model = model; self.hardwareVersion = hardwareVersion; self.firmwareVersion = firmwareVersion; self.softwareVersion = softwareVersion; self.localIdentifier = localIdentifier; self.udiDeviceIdentifier = udiDeviceIdentifier }
  public convenience init(name: String? = nil, manufacturer: String? = nil, model: String? = nil, hardwareVersion: String? = nil, firmwareVersion: String? = nil, softwareVersion: String? = nil, localIdentifier: String? = nil, UDIDeviceIdentifier: String? = nil) { self.init(); self.name = name; self.manufacturer = manufacturer; self.model = model; self.hardwareVersion = hardwareVersion; self.firmwareVersion = firmwareVersion; self.softwareVersion = softwareVersion; self.localIdentifier = localIdentifier }
  public static func local() -> HKDevice { _idle(); return HKDevice() }
}
extension HKSourceQuery {
  public convenience init(sampleType: HKSampleType, samplePredicate: NSPredicate? = nil, completionHandler: @escaping (HKSourceQuery, Set<HKSource>?, (any Error)?) -> Void) { self.init() }
}
extension HKStatisticsQueryDescriptor {
}
extension HKStatisticsQuery {
  public convenience init(quantityType: HKQuantityType, quantitySamplePredicate: NSPredicate? = nil, options: HKStatisticsOptions = [], completionHandler: @escaping (HKStatisticsQuery, HKStatistics?, (any Error)?) -> Void) { self.init() }
}
extension HKStatisticsCollectionQueryDescriptor {
  public func results(for a: HKHealthStore) -> HKStatisticsCollectionQueryDescriptor.Results { _idle(); return HKStatisticsCollectionQueryDescriptor.Results() }
}
extension HKStatisticsCollectionQueryDescriptor { public struct Results: @unchecked Sendable {
  init() {}
} }
extension HKStatisticsCollectionQueryDescriptor.Results { public struct Iterator: @unchecked Sendable {
  init() {}
} }
extension HKStatisticsCollectionQuery {
}
extension HKStatistics {
  public func averageQuantity() -> HKQuantity? { _idle(); return nil }
  public func averageQuantity(for a: HKSource) -> HKQuantity? { _idle(); return nil }
  public func maximumQuantity() -> HKQuantity? { _idle(); return nil }
  public func maximumQuantity(for a: HKSource) -> HKQuantity? { _idle(); return nil }
  public func minimumQuantity() -> HKQuantity? { _idle(); return nil }
  public func minimumQuantity(for a: HKSource) -> HKQuantity? { _idle(); return nil }
  public func sumQuantity() -> HKQuantity? { _idle(); return nil }
  public func sumQuantity(for a: HKSource) -> HKQuantity? { _idle(); return nil }
  public func duration() -> HKQuantity? { _idle(); return nil }
  public func duration(for a: HKSource) -> HKQuantity? { _idle(); return nil }
  public func mostRecentQuantity() -> HKQuantity? { _idle(); return nil }
  public func mostRecentQuantity(for a: HKSource) -> HKQuantity? { _idle(); return nil }
  public func mostRecentQuantityDateInterval() -> DateInterval? { _idle(); return nil }
  public func mostRecentQuantityDateInterval(for a: HKSource) -> DateInterval? { _idle(); return nil }
}
extension HKStatisticsCollection {
}
extension HKStatisticsOptions {
}
public struct HKVerifiableClinicalRecordQueryDescriptor: @unchecked Sendable {
  public var recordTypes: [HKVerifiableClinicalRecordCredentialType] = []
  public var sourceTypes: [HKVerifiableClinicalRecordSourceType] = []
  public var predicate: NSPredicate? = nil
  public init(recordTypes: [HKVerifiableClinicalRecordCredentialType], sourceTypes: [HKVerifiableClinicalRecordSourceType], predicate: NSPredicate? = nil) { self.recordTypes = recordTypes; self.sourceTypes = sourceTypes; self.predicate = predicate }
  init() {}
  public func result(for a: HKHealthStore) async throws -> [HKVerifiableClinicalRecord] { throw _unavailable() }
}
open class HKVerifiableClinicalRecordQuery: NSObject, @unchecked Sendable {
  open var recordTypes: [String] = []
  open var sourceTypes: [HKVerifiableClinicalRecordSourceType] = []
  public convenience init(recordTypes: [String], sourceTypes: [HKVerifiableClinicalRecordSourceType], predicate: NSPredicate? = nil, resultsHandler: @escaping (HKVerifiableClinicalRecordQuery, [HKVerifiableClinicalRecord]?, (any Error)?) -> Void) { self.init(); self.recordTypes = recordTypes; self.sourceTypes = sourceTypes }
  public convenience init(recordTypes: [String], predicate: NSPredicate? = nil, resultsHandler: @escaping (HKVerifiableClinicalRecordQuery, [HKVerifiableClinicalRecord]?, (any Error)?) -> Void) { self.init(); self.recordTypes = recordTypes }
}
public struct HKVerifiableClinicalRecordCredentialType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let covid19 = HKVerifiableClinicalRecordCredentialType(rawValue: "covid19")
  public static let immunization = HKVerifiableClinicalRecordCredentialType(rawValue: "immunization")
  public static let laboratory = HKVerifiableClinicalRecordCredentialType(rawValue: "laboratory")
  public static let recovery = HKVerifiableClinicalRecordCredentialType(rawValue: "recovery")
}
open class HKDocumentQuery: NSObject, @unchecked Sendable {
  open var includeDocumentData: Bool = false
  open var limit: Int = 0
  open var sortDescriptors: [NSSortDescriptor]? = nil
  public convenience init(documentType: HKDocumentType, predicate: NSPredicate? = nil, limit: Int, sortDescriptors: [NSSortDescriptor]? = nil, includeDocumentData: Bool, resultsHandler: @escaping (HKDocumentQuery, [HKDocumentSample]?, Bool, (any Error)?) -> Void) { self.init(); self.limit = limit; self.sortDescriptors = sortDescriptors; self.includeDocumentData = includeDocumentData }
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
open class HKMedicationDoseEvent: NSObject, @unchecked Sendable {
  open var doseQuantity: Double? = nil
  open var logStatus: HKMedicationDoseEvent.LogStatus = .notInteracted
  private var _medicationConceptIdentifier: HKHealthConceptIdentifier?; open var medicationConceptIdentifier: HKHealthConceptIdentifier { get { if let it = _medicationConceptIdentifier { return it }; let it: HKHealthConceptIdentifier = HKHealthConceptIdentifier(); _medicationConceptIdentifier = it; return it } set { _medicationConceptIdentifier = newValue } }
  private var _medicationDoseEventType: HKMedicationDoseEventType?; open var medicationDoseEventType: HKMedicationDoseEventType { get { if let it = _medicationDoseEventType { return it }; let it: HKMedicationDoseEventType = HKMedicationDoseEventType(); _medicationDoseEventType = it; return it } set { _medicationDoseEventType = newValue } }
  open var scheduleType: HKMedicationDoseEvent.ScheduleType = .asNeeded
  open var scheduledDate: Date? = nil
  open var scheduledDoseQuantity: Double? = nil
  private var _unit: HKUnit?; open var unit: HKUnit { get { if let it = _unit { return it }; let it: HKUnit = HKUnit(); _unit = it; return it } set { _unit = newValue } }
}
extension HKMedicationDoseEvent { public enum LogStatus: Int, Sendable {
  case notInteracted
  case notLogged
  case notificationNotSent
  case skipped
  case snoozed
  case taken
} }
extension HKMedicationDoseEvent { public enum ScheduleType: Int, Sendable {
  case asNeeded
  case schedule
} }
open class HKMedicationDoseEventType: NSObject, @unchecked Sendable {
}
open class HKUserAnnotatedMedication: NSObject, @unchecked Sendable {
  open var hasSchedule: Bool = false
  open var isArchived: Bool = false
  private var _medication: HKMedicationConcept?; open var medication: HKMedicationConcept { get { if let it = _medication { return it }; let it: HKMedicationConcept = HKMedicationConcept(); _medication = it; return it } set { _medication = newValue } }
  open var nickname: String? = nil
}
open class HKUserAnnotatedMedicationQuery: NSObject, @unchecked Sendable {
  public convenience init(predicate: NSPredicate? = nil, limit: Int, resultsHandler: @escaping (HKUserAnnotatedMedicationQuery, HKUserAnnotatedMedication?, Bool, (any Error)?) -> Void) { self.init() }
}
open class HKUserAnnotatedMedicationType: NSObject, @unchecked Sendable {
}
public struct HKHealthConceptDomain: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let medication = HKHealthConceptDomain(rawValue: "medication")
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
  public convenience init(activityType: HKWorkoutActivityType, start: Date, end: Date) { self.init() }
  public convenience init(activityType: HKWorkoutActivityType, start: Date, end: Date, duration: TimeInterval, totalEnergyBurned: HKQuantity? = nil, totalDistance: HKQuantity? = nil, metadata: [String : Any]? = nil) { self.init(); self.duration = duration; self.totalEnergyBurned = totalEnergyBurned; self.totalDistance = totalDistance }
  public convenience init(activityType: HKWorkoutActivityType, start: Date, end: Date, workoutEvents: [HKWorkoutEvent]? = nil, totalEnergyBurned: HKQuantity? = nil, totalDistance: HKQuantity? = nil, metadata: [String : Any]? = nil) { self.init(); self.workoutEvents = workoutEvents; self.totalEnergyBurned = totalEnergyBurned; self.totalDistance = totalDistance }
  public convenience init(activityType: HKWorkoutActivityType, start: Date, end: Date, duration: TimeInterval, totalEnergyBurned: HKQuantity? = nil, totalDistance: HKQuantity? = nil, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.duration = duration; self.totalEnergyBurned = totalEnergyBurned; self.totalDistance = totalDistance }
  public convenience init(activityType: HKWorkoutActivityType, start: Date, end: Date, workoutEvents: [HKWorkoutEvent]? = nil, totalEnergyBurned: HKQuantity? = nil, totalDistance: HKQuantity? = nil, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.workoutEvents = workoutEvents; self.totalEnergyBurned = totalEnergyBurned; self.totalDistance = totalDistance }
  public convenience init(activityType: HKWorkoutActivityType, start: Date, end: Date, workoutEvents: [HKWorkoutEvent]? = nil, totalEnergyBurned: HKQuantity? = nil, totalDistance: HKQuantity? = nil, totalFlightsClimbed: HKQuantity? = nil, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.workoutEvents = workoutEvents; self.totalEnergyBurned = totalEnergyBurned; self.totalDistance = totalDistance; self.totalFlightsClimbed = totalFlightsClimbed }
  public convenience init(activityType: HKWorkoutActivityType, start: Date, end: Date, workoutEvents: [HKWorkoutEvent]? = nil, totalEnergyBurned: HKQuantity? = nil, totalDistance: HKQuantity? = nil, totalSwimmingStrokeCount: HKQuantity? = nil, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.workoutEvents = workoutEvents; self.totalEnergyBurned = totalEnergyBurned; self.totalDistance = totalDistance; self.totalSwimmingStrokeCount = totalSwimmingStrokeCount }
  public convenience init(activityType: HKWorkoutActivityType, startDate: Date, endDate: Date) { self.init() }
  public convenience init(activityType: HKWorkoutActivityType, startDate: Date, endDate: Date, duration: TimeInterval, totalEnergyBurned: HKQuantity? = nil, totalDistance: HKQuantity? = nil, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.duration = duration; self.totalEnergyBurned = totalEnergyBurned; self.totalDistance = totalDistance }
  public convenience init(activityType: HKWorkoutActivityType, startDate: Date, endDate: Date, duration: TimeInterval, totalEnergyBurned: HKQuantity? = nil, totalDistance: HKQuantity? = nil, metadata: [String : Any]? = nil) { self.init(); self.duration = duration; self.totalEnergyBurned = totalEnergyBurned; self.totalDistance = totalDistance }
  public convenience init(activityType: HKWorkoutActivityType, startDate: Date, endDate: Date, workoutEvents: [HKWorkoutEvent]? = nil, totalEnergyBurned: HKQuantity? = nil, totalDistance: HKQuantity? = nil, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.workoutEvents = workoutEvents; self.totalEnergyBurned = totalEnergyBurned; self.totalDistance = totalDistance }
  public convenience init(activityType: HKWorkoutActivityType, startDate: Date, endDate: Date, workoutEvents: [HKWorkoutEvent]? = nil, totalEnergyBurned: HKQuantity? = nil, totalDistance: HKQuantity? = nil, metadata: [String : Any]? = nil) { self.init(); self.workoutEvents = workoutEvents; self.totalEnergyBurned = totalEnergyBurned; self.totalDistance = totalDistance }
  public convenience init(activityType: HKWorkoutActivityType, startDate: Date, endDate: Date, workoutEvents: [HKWorkoutEvent]? = nil, totalEnergyBurned: HKQuantity? = nil, totalDistance: HKQuantity? = nil, totalFlightsClimbed: HKQuantity? = nil, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.workoutEvents = workoutEvents; self.totalEnergyBurned = totalEnergyBurned; self.totalDistance = totalDistance; self.totalFlightsClimbed = totalFlightsClimbed }
  public convenience init(activityType: HKWorkoutActivityType, startDate: Date, endDate: Date, workoutEvents: [HKWorkoutEvent]? = nil, totalEnergyBurned: HKQuantity? = nil, totalDistance: HKQuantity? = nil, totalSwimmingStrokeCount: HKQuantity? = nil, device: HKDevice? = nil, metadata: [String : Any]? = nil) { self.init(); self.workoutEvents = workoutEvents; self.totalEnergyBurned = totalEnergyBurned; self.totalDistance = totalDistance; self.totalSwimmingStrokeCount = totalSwimmingStrokeCount }
  public func statistics(for a: HKQuantityType) -> HKStatistics? { _idle(); return nil }
  public func zoneGroup(for a: HKQuantityType) -> HKWorkoutZoneGroup? { _idle(); return nil }
}
open class HKWorkoutActivity: NSObject, @unchecked Sendable {
  open var uuid: UUID = UUID()
  open var startDate: Date = Date(timeIntervalSince1970: 0)
  open var endDate: Date? = nil
  open var duration: TimeInterval = 0
  open var allStatistics: [HKQuantityType : HKStatistics] = [:]
  open var metadata: [String : Any]? = nil
  private var _workoutConfiguration: HKWorkoutConfiguration?; open var workoutConfiguration: HKWorkoutConfiguration { get { if let it = _workoutConfiguration { return it }; let it: HKWorkoutConfiguration = HKWorkoutConfiguration(); _workoutConfiguration = it; return it } set { _workoutConfiguration = newValue } }
  open var workoutEvents: [HKWorkoutEvent] = []
  open var zoneGroupsByType: [HKQuantityType : HKWorkoutZoneGroup]? = nil
  public convenience init(workoutConfiguration: HKWorkoutConfiguration, start: Date, end: Date? = nil, metadata: [String : Any]? = nil) { self.init(); self.workoutConfiguration = workoutConfiguration; self.metadata = metadata }
  public convenience init(workoutConfiguration: HKWorkoutConfiguration, startDate: Date, endDate: Date? = nil, metadata: [String : Any]? = nil) { self.init(); self.workoutConfiguration = workoutConfiguration; self.startDate = startDate; self.endDate = endDate; self.metadata = metadata }
  open func statistics(for a: HKQuantityType) -> HKStatistics? { _idle(); return nil }
  open func zoneGroup(for a: HKQuantityType) -> HKWorkoutZoneGroup? { _idle(); return nil }
}
extension HKWorkoutBuilder {
  public func beginCollection(withStart: Date, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func elapsedTime(at: Date) -> TimeInterval { _idle(); return 0 }
  public func add(_ a: [HKSample], completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func seriesBuilder(for a: HKSeriesType) -> HKSeriesBuilder? { _idle(); return nil }
  public func addMetadata(_ a: [String : Any], completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func addWorkoutEvents(_ a: [HKWorkoutEvent], completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func addWorkoutActivity(_ a: HKWorkoutActivity, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func updateActivity(uuid: UUID, adding: [String : Any], completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func updateActivity(uuid: UUID, end: Date, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func endCollection(withEnd: Date, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  public func finishWorkout(completion: @escaping (HKWorkout?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  public func setCustomZoneConfiguration(_ a: HKWorkoutZoneConfiguration?, for b: HKQuantityType) async throws { throw _unavailable() }
  public func zoneConfiguration(for a: HKQuantityType) async throws -> HKWorkoutZoneConfiguration? { throw _unavailable() }
  public func zoneGroup(for a: HKQuantityType) -> HKWorkoutZoneGroup? { _idle(); return nil }
  @discardableResult public func beginCollection(withStart: Date) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in beginCollection(withStart: withStart, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func add(_ a: [HKSample]) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in add(a, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func addMetadata(_ a: [String : Any]) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in addMetadata(a, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func addWorkoutEvents(_ a: [HKWorkoutEvent]) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in addWorkoutEvents(a, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func addWorkoutActivity(_ a: HKWorkoutActivity) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in addWorkoutActivity(a, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func updateActivity(uuid: UUID, adding: [String : Any]) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in updateActivity(uuid: uuid, adding: adding, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func updateActivity(uuid: UUID, end: Date) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in updateActivity(uuid: uuid, end: end, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult public func endCollection(withEnd: Date) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in endCollection(withEnd: withEnd, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  public func finishWorkout() async throws -> HKWorkout { try await withCheckedThrowingContinuation { (done: CheckedContinuation<HKWorkout, any Error>) in finishWorkout(completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
public enum HKWorkoutSessionType: Int, Sendable {
  case mirrored
  case primary
}
extension HKWorkoutEvent {
  public convenience init(type: HKWorkoutEventType, dateInterval: DateInterval, metadata: [String : Any]? = nil) { self.init(); self.type = type; self.dateInterval = dateInterval; self.metadata = metadata }
  public convenience init(type: HKWorkoutEventType, date: Date) { self.init(); self.type = type; self.date = date }
  public convenience init(type: HKWorkoutEventType, date: Date, metadata: [String : Any]) { self.init(); self.type = type; self.date = date; self.metadata = metadata }
}
open class HKWorkoutSession: NSObject, @unchecked Sendable {
  open weak var delegate: (any HKWorkoutSessionDelegate)? = nil
  private var _workoutConfiguration: HKWorkoutConfiguration?; open var workoutConfiguration: HKWorkoutConfiguration { get { if let it = _workoutConfiguration { return it }; let it: HKWorkoutConfiguration = HKWorkoutConfiguration(); _workoutConfiguration = it; return it } set { _workoutConfiguration = newValue } }
  open var endDate: Date? = nil
  open var startDate: Date? = nil
  open var state: HKWorkoutSessionState = .notStarted
  open var type: HKWorkoutSessionType = .mirrored
  open var activityType: HKWorkoutActivityType = .archery
  open var locationType: HKWorkoutSessionLocationType = .unknown
  private var _currentActivity: HKWorkoutActivity?; open var currentActivity: HKWorkoutActivity { get { if let it = _currentActivity { return it }; let it: HKWorkoutActivity = HKWorkoutActivity(); _currentActivity = it; return it } set { _currentActivity = newValue } }
  public convenience init(healthStore: HKHealthStore, configuration: HKWorkoutConfiguration) throws { self.init() }
  public convenience init(activityType: HKWorkoutActivityType, locationType: HKWorkoutSessionLocationType) { self.init(); self.activityType = activityType; self.locationType = locationType }
  public convenience init(configuration: HKWorkoutConfiguration) throws { self.init() }
  open func associatedWorkoutBuilder() -> HKLiveWorkoutBuilder { _idle(); return HKLiveWorkoutBuilder() }
  open func prepare() { _idle() }
  open func startActivity(with: Date? = nil) { _idle() }
  open func pause() { _idle() }
  open func resume() { _idle() }
  open func stopActivity(with: Date? = nil) { _idle() }
  open func end() { _idle() }
  open func startMirroringToCompanionDevice(completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  open func stopMirroringToCompanionDevice(completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  open func sendToRemoteWorkoutSession(data: Data, completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  open func beginNewActivity(configuration: HKWorkoutConfiguration, date: Date, metadata: [String : Any]? = nil) { _idle() }
  open func endCurrentActivity(on: Date) { _idle() }
  @discardableResult open func startMirroringToCompanionDevice() async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in startMirroringToCompanionDevice(completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult open func stopMirroringToCompanionDevice() async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in stopMirroringToCompanionDevice(completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult open func sendToRemoteWorkoutSession(data: Data) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in sendToRemoteWorkoutSession(data: data, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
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
  case notStarted
  case prepared
  case running
  case paused
  case stopped
  case ended
}
open class HKLiveWorkoutBuilder: NSObject, @unchecked Sendable {
  open weak var dataSource: HKLiveWorkoutDataSource? = nil
  open var workoutSession: HKWorkoutSession? = nil
  open weak var delegate: (any HKLiveWorkoutBuilderDelegate)? = nil
  open var currentWorkoutActivity: HKWorkoutActivity? = nil
  open var shouldCollectWorkoutEvents: Bool = false
  open var elapsedTime: TimeInterval = 0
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
open class HKLiveWorkoutDataSource: NSObject, @unchecked Sendable {
  open var typesToCollect: Set<HKQuantityType> = []
  public convenience init(healthStore: HKHealthStore, workoutConfiguration: HKWorkoutConfiguration? = nil) { self.init() }
  open func enableCollection(for a: HKQuantityType, predicate: NSPredicate? = nil) { _idle() }
  open func disableCollection(for a: HKQuantityType) { _idle() }
}
open class HKActivitySummary: NSObject, @unchecked Sendable {
  open var activityMoveMode: HKActivityMoveMode = .activeEnergy
  private var _activeEnergyBurned: HKQuantity?; open var activeEnergyBurned: HKQuantity { get { if let it = _activeEnergyBurned { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _activeEnergyBurned = it; return it } set { _activeEnergyBurned = newValue } }
  private var _activeEnergyBurnedGoal: HKQuantity?; open var activeEnergyBurnedGoal: HKQuantity { get { if let it = _activeEnergyBurnedGoal { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _activeEnergyBurnedGoal = it; return it } set { _activeEnergyBurnedGoal = newValue } }
  private var _appleMoveTime: HKQuantity?; open var appleMoveTime: HKQuantity { get { if let it = _appleMoveTime { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _appleMoveTime = it; return it } set { _appleMoveTime = newValue } }
  private var _appleMoveTimeGoal: HKQuantity?; open var appleMoveTimeGoal: HKQuantity { get { if let it = _appleMoveTimeGoal { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _appleMoveTimeGoal = it; return it } set { _appleMoveTimeGoal = newValue } }
  private var _appleExerciseTime: HKQuantity?; open var appleExerciseTime: HKQuantity { get { if let it = _appleExerciseTime { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _appleExerciseTime = it; return it } set { _appleExerciseTime = newValue } }
  private var _appleExerciseTimeGoal: HKQuantity?; open var appleExerciseTimeGoal: HKQuantity { get { if let it = _appleExerciseTimeGoal { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _appleExerciseTimeGoal = it; return it } set { _appleExerciseTimeGoal = newValue } }
  open var exerciseTimeGoal: HKQuantity? = nil
  private var _appleStandHours: HKQuantity?; open var appleStandHours: HKQuantity { get { if let it = _appleStandHours { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _appleStandHours = it; return it } set { _appleStandHours = newValue } }
  open var standHoursGoal: HKQuantity? = nil
  private var _appleStandHoursGoal: HKQuantity?; open var appleStandHoursGoal: HKQuantity { get { if let it = _appleStandHoursGoal { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _appleStandHoursGoal = it; return it } set { _appleStandHoursGoal = newValue } }
  open var isPaused: Bool = false
  open func dateComponents(for a: Calendar) -> DateComponents { _idle(); return DateComponents() }
}
public enum HKActivityMoveMode: Int, Sendable {
  case activeEnergy
  case appleMoveTime
}
open class HKActivityMoveModeObject: NSObject, @unchecked Sendable {
  open var activityMoveMode: HKActivityMoveMode = .activeEnergy
}
open class HKWorkoutRouteBuilder: NSObject, @unchecked Sendable {
  public convenience init(healthStore: HKHealthStore, device: HKDevice? = nil) { self.init() }
  open func finishRoute(with: HKWorkout, metadata: [String : Any]? = nil, completion: @escaping (HKWorkoutRoute?, (any Error)?) -> Void) { _idle(); return completion(nil, _unavailable()) }
  open func insertRouteData(_ a: [CLLocation], completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  open func addMetadata(_ a: [String : Any], completion: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completion(false, _unavailable()) }
  open func finishRoute(with: HKWorkout, metadata: [String : Any]? = nil) async throws -> HKWorkoutRoute { try await withCheckedThrowingContinuation { (done: CheckedContinuation<HKWorkoutRoute, any Error>) in finishRoute(with: with, metadata: metadata, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  @discardableResult open func insertRouteData(_ a: [CLLocation]) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in insertRouteData(a, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  @discardableResult open func addMetadata(_ a: [String : Any]) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in addMetadata(a, completion: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
open class HKWorkoutRoute: NSObject, @unchecked Sendable {
}
open class HKSeriesBuilder: NSObject, @unchecked Sendable {
  open func discard() { _idle() }
}
open class HKSeriesSample: NSObject, @unchecked Sendable {
  open var count: Int = 0
}
public struct HKWorkoutZone: @unchecked Sendable {
  public var index: Int = 0
  public var minimum: HKQuantity? = nil
  public var maximum: HKQuantity? = nil
  init() {}
}
public struct HKWorkoutZoneConfiguration: Equatable, @unchecked Sendable {
  public static func == (a: Self, b: Self) -> Bool { _idle(); return String(describing: a) == String(describing: b) }
  private var _quantityType: HKQuantityType?; public var quantityType: HKQuantityType { get { _quantityType ?? HKQuantityType() } set { _quantityType = newValue } }
  public var zones: [HKWorkoutZone] = []
  public var source: HKWorkoutZoneConfiguration.Source = .system
  public init(quantityType: HKQuantityType, zoneBoundaries: [HKQuantity]) throws { self.quantityType = quantityType }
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
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "HKErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var noError: HKError.Code { .noError }
  public static var errorHealthDataUnavailable: HKError.Code { .errorHealthDataUnavailable }
  public static var errorHealthDataRestricted: HKError.Code { .errorHealthDataRestricted }
  public static var errorInvalidArgument: HKError.Code { .errorInvalidArgument }
  public static var errorAuthorizationDenied: HKError.Code { .errorAuthorizationDenied }
  public static var errorAuthorizationNotDetermined: HKError.Code { .errorAuthorizationNotDetermined }
  public static var errorRequiredAuthorizationDenied: HKError.Code { .errorRequiredAuthorizationDenied }
  public static var errorDatabaseInaccessible: HKError.Code { .errorDatabaseInaccessible }
  public static var errorUserCanceled: HKError.Code { .errorUserCanceled }
  public static var errorAnotherWorkoutSessionStarted: HKError.Code { .errorAnotherWorkoutSessionStarted }
  public static var errorUserExitedWorkoutSession: HKError.Code { .errorUserExitedWorkoutSession }
  public static var errorBackgroundWorkoutSessionNotAllowed: HKError.Code { .errorBackgroundWorkoutSessionNotAllowed }
  public static var errorDataSizeExceeded: HKError.Code { .errorDataSizeExceeded }
  public static var errorNotPermissibleForGuestUserMode: HKError.Code { .errorNotPermissibleForGuestUserMode }
  public static var errorWorkoutActivityNotAllowed: HKError.Code { .errorWorkoutActivityNotAllowed }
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
  case moreThanHalfTheDays
  case nearlyEveryDay
  case notAtAll
  case severalDays
} }
extension HKGAD7Assessment { public enum Risk: Int, Sendable {
  case mild
  case moderate
  case noneToMinimal
  case severe
} }
extension HKPHQ9Assessment { public enum Answer: Int, Sendable {
  case moreThanHalfTheDays
  case nearlyEveryDay
  case notAtAll
  case preferNotToAnswer
  case severalDays
} }
extension HKPHQ9Assessment { public enum Risk: Int, Sendable {
  case mild
  case moderate
  case moderatelySevere
  case noneToMinimal
  case severe
} }
extension HKStateOfMind { public enum Association: Int, Sendable {
  case community
  case currentEvents
  case dating
  case education
  case family
  case fitness
  case friends
  case health
  case hobbies
  case identity
  case money
  case partner
  case selfCare
  case spirituality
  case tasks
  case travel
  case weather
  case work
} }
extension HKStateOfMind { public enum Kind: Int, Sendable {
  case dailyMood
  case momentaryEmotion
} }
extension HKStateOfMind { public enum Label: Int, Sendable {
  case amazed
  case amused
  case angry
  case annoyed
  case anxious
  case ashamed
  case brave
  case calm
  case confident
  case content
  case disappointed
  case discouraged
  case disgusted
  case drained
  case embarrassed
  case excited
  case frustrated
  case grateful
  case guilty
  case happy
  case hopeful
  case hopeless
  case indifferent
  case irritated
  case jealous
  case joyful
  case lonely
  case overwhelmed
  case passionate
  case peaceful
  case proud
  case relieved
  case sad
  case satisfied
  case scared
  case stressed
  case surprised
  case worried
} }
extension HKStateOfMind { public enum ValenceClassification: Int, Sendable {
  case neutral
  case pleasant
  case slightlyPleasant
  case slightlyUnpleasant
  case unpleasant
  case veryPleasant
  case veryUnpleasant
} }
public enum HKWorkoutEffortRelationshipQueryOptions: Int, Sendable {
  case `default`
  case mostRelevant
}
open class HKAudiogramSensitivityPointClampingRange: NSObject, @unchecked Sendable {
  open var lowerBound: HKQuantity? = nil
  open var upperBound: HKQuantity? = nil
  public convenience init(lowerBound: NSNumber? = nil, upperBound: NSNumber? = nil) throws { self.init() }
}
open class HKAudiogramSensitivityTest: NSObject, @unchecked Sendable {
  open var clampingRange: HKAudiogramSensitivityPointClampingRange? = nil
  open var masked: Bool = false
  private var _sensitivity: HKQuantity?; open var sensitivity: HKQuantity { get { if let it = _sensitivity { return it }; let it: HKQuantity = HKQuantity(unit: .count(), doubleValue: 0); _sensitivity = it; return it } set { _sensitivity = newValue } }
  open var side: HKAudiogramSensitivityTestSide = .left
  open var type: HKAudiogramConductionType = .air
  public convenience init(sensitivity: HKQuantity, type: HKAudiogramConductionType, masked: Bool, side: HKAudiogramSensitivityTestSide, clampingRange: HKAudiogramSensitivityPointClampingRange? = nil) throws { self.init(); self.sensitivity = sensitivity; self.type = type; self.masked = masked; self.side = side; self.clampingRange = clampingRange }
}
open class HKGAD7Assessment: NSObject, @unchecked Sendable {
  open var answers: [HKGAD7Assessment.Answer] = []
  open var risk: HKGAD7Assessment.Risk = .mild
  public convenience init(date: Date, answers: [HKGAD7Assessment.Answer], metadata: [String : Any]? = nil) { self.init(); self.answers = answers }
}
open class HKPHQ9Assessment: NSObject, @unchecked Sendable {
  open var answers: [HKPHQ9Assessment.Answer] = []
  open var risk: HKPHQ9Assessment.Risk = .mild
  public convenience init(date: Date, answers: [HKPHQ9Assessment.Answer], metadata: [String : Any]? = nil) { self.init(); self.answers = answers }
}
open class HKScoredAssessment: NSObject, @unchecked Sendable {
  open var score: Int = 0
}
open class HKScoredAssessmentType: NSObject, @unchecked Sendable {
  public convenience init(_ a: HKScoredAssessmentTypeIdentifier) { self.init() }
}
open class HKStateOfMind: NSObject, @unchecked Sendable {
  open var associations: [HKStateOfMind.Association] = []
  open var kind: HKStateOfMind.Kind = .dailyMood
  open var labels: [HKStateOfMind.Label] = []
  open var valence: Double = 0
  open var valenceClassification: HKStateOfMind.ValenceClassification = .neutral
  public convenience init(date: Date, kind: HKStateOfMind.Kind, valence: Double, labels: [HKStateOfMind.Label], associations: [HKStateOfMind.Association], metadata: [String : Any]? = nil) { self.init(); self.kind = kind; self.valence = valence; self.labels = labels; self.associations = associations }
}
open class HKStateOfMindType: NSObject, @unchecked Sendable {
}
public struct HKScoredAssessmentTypeIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let GAD7 = HKScoredAssessmentTypeIdentifier(rawValue: "GAD7")
  public static let PHQ9 = HKScoredAssessmentTypeIdentifier(rawValue: "PHQ9")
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
  private var _newAnchor: HKQueryAnchor?; public var newAnchor: HKQueryAnchor { get { _newAnchor ?? HKQueryAnchor() } set { _newAnchor = newValue } }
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
public let HKMetadataKeyVO2MaxTestType: String = "HKMetadataKeyVO2MaxTestType"
public let HKMetadataKeyHeartRateSensorLocation: String = "HKMetadataKeyHeartRateSensorLocation"
public let HKMetadataKeyHeartRateMotionContext: String = "HKMetadataKeyHeartRateMotionContext"
public let HKMetadataKeyAlgorithmVersion: String = "HKMetadataKeyAlgorithmVersion"
public let HKMetadataKeyBodyTemperatureSensorLocation: String = "HKMetadataKeyBodyTemperatureSensorLocation"
public let HKMetadataKeyBloodGlucoseMealTime: String = "HKMetadataKeyBloodGlucoseMealTime"
public let HKMetadataKeyInsulinDeliveryReason: String = "HKMetadataKeyInsulinDeliveryReason"
public let HKMetadataKeyDateOfEarliestDataUsedForEstimate: String = "HKMetadataKeyDateOfEarliestDataUsedForEstimate"
public let HKMetadataKeyMenstrualCycleStart: String = "HKMetadataKeyMenstrualCycleStart"
public let HKMetadataKeySexualActivityProtectionUsed: String = "HKMetadataKeySexualActivityProtectionUsed"
public let HKMetadataKeyAudioExposureLevel: String = "HKMetadataKeyAudioExposureLevel"
public let HKMetadataKeyAudioExposureDuration: String = "HKMetadataKeyAudioExposureDuration"
public let HKMetadataKeyHeartRateEventThreshold: String = "HKMetadataKeyHeartRateEventThreshold"
public let HKDataTypeIdentifierHeartbeatSeries: String = "HKDataTypeIdentifierHeartbeatSeries"
public let HKMetadataKeyFoodType: String = "HKMetadataKeyFoodType"
public let HKWorkoutTypeIdentifier: String = "HKWorkoutTypeIdentifier"
public let HKWorkoutRouteTypeIdentifier: String = "HKWorkoutRouteTypeIdentifier"
public let HKVisionPrescriptionTypeIdentifier: String = "HKVisionPrescriptionTypeIdentifier"
public let HKPredicateKeyPathMin: String = "HKPredicateKeyPathMin"
public let HKPredicateKeyPathAverage: String = "HKPredicateKeyPathAverage"
public let HKPredicateKeyPathMax: String = "HKPredicateKeyPathMax"
public let HKPredicateKeyPathMostRecent: String = "HKPredicateKeyPathMostRecent"
public let HKPredicateKeyPathMostRecentStartDate: String = "HKPredicateKeyPathMostRecentStartDate"
public let HKPredicateKeyPathMostRecentEndDate: String = "HKPredicateKeyPathMostRecentEndDate"
public let HKPredicateKeyPathMostRecentDuration: String = "HKPredicateKeyPathMostRecentDuration"
public let HKPredicateKeyPathQuantity: String = "HKPredicateKeyPathQuantity"
public let HKPredicateKeyPathCount: String = "HKPredicateKeyPathCount"
public let HKPredicateKeyPathCategoryValue: String = "HKPredicateKeyPathCategoryValue"
public let HKPredicateKeyPathCorrelation: String = "HKPredicateKeyPathCorrelation"
public let HKUnitMolarMassBloodGlucose: Double = 0
public let HKMetadataKeyExternalUUID: String = "HKMetadataKeyExternalUUID"
public let HKMetadataKeyTimeZone: String = "HKMetadataKeyTimeZone"
public let HKMetadataKeyWasUserEntered: String = "HKMetadataKeyWasUserEntered"
public let HKMetadataKeyQuantityClampedToLowerBound: String = "HKMetadataKeyQuantityClampedToLowerBound"
public let HKMetadataKeyQuantityClampedToUpperBound: String = "HKMetadataKeyQuantityClampedToUpperBound"
public let HKMetadataKeySessionEstimate: String = "HKMetadataKeySessionEstimate"
public let HKMetadataKeyDeviceSerialNumber: String = "HKMetadataKeyDeviceSerialNumber"
public let HKMetadataKeyUDIDeviceIdentifier: String = "HKMetadataKeyUDIDeviceIdentifier"
public let HKMetadataKeyUDIProductionIdentifier: String = "HKMetadataKeyUDIProductionIdentifier"
public let HKMetadataKeyDigitalSignature: String = "HKMetadataKeyDigitalSignature"
public let HKMetadataKeyDeviceName: String = "HKMetadataKeyDeviceName"
public let HKMetadataKeyDeviceManufacturerName: String = "HKMetadataKeyDeviceManufacturerName"
public let HKMetadataKeyDevicePlacementSide: String = "HKMetadataKeyDevicePlacementSide"
public let HKMetadataKeyAppleDeviceCalibrated: String = "HKMetadataKeyAppleDeviceCalibrated"
public let HKMetadataKeySyncIdentifier: String = "HKMetadataKeySyncIdentifier"
public let HKMetadataKeySyncVersion: String = "HKMetadataKeySyncVersion"
public let HKMetadataKeyWasTakenInLab: String = "HKMetadataKeyWasTakenInLab"
public let HKMetadataKeyReferenceRangeLowerLimit: String = "HKMetadataKeyReferenceRangeLowerLimit"
public let HKMetadataKeyReferenceRangeUpperLimit: String = "HKMetadataKeyReferenceRangeUpperLimit"
public let HKMetadataKeyBarometricPressure: String = "HKMetadataKeyBarometricPressure"
public let HKMetadataKeyWeatherCondition: String = "HKMetadataKeyWeatherCondition"
public let HKMetadataKeyWeatherHumidity: String = "HKMetadataKeyWeatherHumidity"
public let HKMetadataKeyWeatherTemperature: String = "HKMetadataKeyWeatherTemperature"
public let HKMetadataKeyActivityType: String = "HKMetadataKeyActivityType"
public let HKMetadataKeyAppleFitnessPlusSession: String = "HKMetadataKeyAppleFitnessPlusSession"
public let HKMetadataKeyCoachedWorkout: String = "HKMetadataKeyCoachedWorkout"
public let HKMetadataKeyGroupFitness: String = "HKMetadataKeyGroupFitness"
public let HKMetadataKeyIndoorWorkout: String = "HKMetadataKeyIndoorWorkout"
public let HKMetadataKeyWorkoutBrandName: String = "HKMetadataKeyWorkoutBrandName"
public let HKMetadataKeyCyclingFunctionalThresholdPowerTestType: String = "HKMetadataKeyCyclingFunctionalThresholdPowerTestType"
public let HKMetadataKeyFitnessMachineDuration: String = "HKMetadataKeyFitnessMachineDuration"
public let HKMetadataKeyCrossTrainerDistance: String = "HKMetadataKeyCrossTrainerDistance"
public let HKMetadataKeyIndoorBikeDistance: String = "HKMetadataKeyIndoorBikeDistance"
public let HKMetadataKeyAverageMETs: String = "HKMetadataKeyAverageMETs"
public let HKMetadataKeyPhysicalEffortEstimationType: String = "HKMetadataKeyPhysicalEffortEstimationType"
public let HKMetadataKeyAlpineSlopeGrade: String = "HKMetadataKeyAlpineSlopeGrade"
public let HKMetadataKeyElevationAscended: String = "HKMetadataKeyElevationAscended"
public let HKMetadataKeyElevationDescended: String = "HKMetadataKeyElevationDescended"
public let HKMetadataKeyAverageSpeed: String = "HKMetadataKeyAverageSpeed"
public let HKMetadataKeyMaximumSpeed: String = "HKMetadataKeyMaximumSpeed"
public let HKMetadataKeySwimmingLocationType: String = "HKMetadataKeySwimmingLocationType"
public let HKMetadataKeySwimmingStrokeStyle: String = "HKMetadataKeySwimmingStrokeStyle"
public let HKMetadataKeyLapLength: String = "HKMetadataKeyLapLength"
public let HKMetadataKeySWOLFScore: String = "HKMetadataKeySWOLFScore"
public let HKMetadataKeyWaterSalinity: String = "HKMetadataKeyWaterSalinity"
public let HKMetadataKeyVO2MaxValue: String = "HKMetadataKeyVO2MaxValue"
public let HKMetadataKeyLowCardioFitnessEventThreshold: String = "HKMetadataKeyLowCardioFitnessEventThreshold"
public let HKMetadataKeyUserMotionContext: String = "HKMetadataKeyUserMotionContext"
public let HKPredicateKeyPathAverageHeartRate: String = "HKPredicateKeyPathAverageHeartRate"
public let HKMetadataKeyHeartRateRecoveryActivityDuration: String = "HKMetadataKeyHeartRateRecoveryActivityDuration"
public let HKMetadataKeyHeartRateRecoveryActivityType: String = "HKMetadataKeyHeartRateRecoveryActivityType"
public let HKMetadataKeyHeartRateRecoveryMaxObservedRecoveryHeartRate: String = "HKMetadataKeyHeartRateRecoveryMaxObservedRecoveryHeartRate"
public let HKMetadataKeyHeartRateRecoveryTestType: String = "HKMetadataKeyHeartRateRecoveryTestType"
public let HKMetadataKeyHeadphoneGain: String = "HKMetadataKeyHeadphoneGain"
public let HKMetadataKeyAppleECGAlgorithmVersion: String = "HKMetadataKeyAppleECGAlgorithmVersion"
public let HKPredicateKeyPathECGClassification: String = "HKPredicateKeyPathECGClassification"
public let HKPredicateKeyPathECGSymptomsStatus: String = "HKPredicateKeyPathECGSymptomsStatus"
public let HKDetailedCDAValidationErrorKey: String = "HKDetailedCDAValidationErrorKey"
public let HKPredicateKeyPathCDAAuthorName: String = "HKPredicateKeyPathCDAAuthorName"
public let HKPredicateKeyPathCDACustodianName: String = "HKPredicateKeyPathCDACustodianName"
public let HKPredicateKeyPathCDAPatientName: String = "HKPredicateKeyPathCDAPatientName"
public let HKPredicateKeyPathCDATitle: String = "HKPredicateKeyPathCDATitle"
public let HKMetadataKeyGlassesPrescriptionDescription: String = "HKMetadataKeyGlassesPrescriptionDescription"
public let HKSampleSortIdentifierStartDate: String = "HKSampleSortIdentifierStartDate"
public let HKPredicateKeyPathStartDate: String = "HKPredicateKeyPathStartDate"
public let HKPredicateKeyPathEndDate: String = "HKPredicateKeyPathEndDate"
public let HKPredicateKeyPathUUID: String = "HKPredicateKeyPathUUID"
public let HKPredicateKeyPathMetadata: String = "HKPredicateKeyPathMetadata"
public let HKPredicateKeyPathSum: String = "HKPredicateKeyPathSum"
public let HKWorkoutSortIdentifierDuration: String = "HKWorkoutSortIdentifierDuration"
public let HKWorkoutSortIdentifierTotalDistance: String = "HKWorkoutSortIdentifierTotalDistance"
public let HKWorkoutSortIdentifierTotalFlightsClimbed: String = "HKWorkoutSortIdentifierTotalFlightsClimbed"
public let HKWorkoutSortIdentifierTotalEnergyBurned: String = "HKWorkoutSortIdentifierTotalEnergyBurned"
public let HKWorkoutSortIdentifierTotalSwimmingStrokeCount: String = "HKWorkoutSortIdentifierTotalSwimmingStrokeCount"
public let HKDevicePropertyKeyName: String = "HKDevicePropertyKeyName"
public let HKDevicePropertyKeyManufacturer: String = "HKDevicePropertyKeyManufacturer"
public let HKDevicePropertyKeyModel: String = "HKDevicePropertyKeyModel"
public let HKDevicePropertyKeyHardwareVersion: String = "HKDevicePropertyKeyHardwareVersion"
public let HKDevicePropertyKeyFirmwareVersion: String = "HKDevicePropertyKeyFirmwareVersion"
public let HKDevicePropertyKeySoftwareVersion: String = "HKDevicePropertyKeySoftwareVersion"
public let HKDevicePropertyKeyLocalIdentifier: String = "HKDevicePropertyKeyLocalIdentifier"
public let HKDevicePropertyKeyUDIDeviceIdentifier: String = "HKDevicePropertyKeyUDIDeviceIdentifier"
public let HKPredicateKeyPathDevice: String = "HKPredicateKeyPathDevice"
public let HKPredicateKeyPathSource: String = "HKPredicateKeyPathSource"
public let HKPredicateKeyPathSourceRevision: String = "HKPredicateKeyPathSourceRevision"
public let HKPredicateKeyPathDateComponents: String = "HKPredicateKeyPathDateComponents"
public let HKPredicateKeyPathClinicalRecordFHIRResourceIdentifier: String = "HKPredicateKeyPathClinicalRecordFHIRResourceIdentifier"
public let HKPredicateKeyPathClinicalRecordFHIRResourceType: String = "HKPredicateKeyPathClinicalRecordFHIRResourceType"
public let HKPredicateKeyPathWorkout: String = "HKPredicateKeyPathWorkout"
public let HKPredicateKeyPathWorkoutType: String = "HKPredicateKeyPathWorkoutType"
public let HKPredicateKeyPathWorkoutDuration: String = "HKPredicateKeyPathWorkoutDuration"
public let HKPredicateKeyPathWorkoutAverageQuantity: String = "HKPredicateKeyPathWorkoutAverageQuantity"
public let HKPredicateKeyPathWorkoutMaximumQuantity: String = "HKPredicateKeyPathWorkoutMaximumQuantity"
public let HKPredicateKeyPathWorkoutMinimumQuantity: String = "HKPredicateKeyPathWorkoutMinimumQuantity"
public let HKPredicateKeyPathWorkoutSumQuantity: String = "HKPredicateKeyPathWorkoutSumQuantity"
public let HKPredicateKeyPathWorkoutTotalDistance: String = "HKPredicateKeyPathWorkoutTotalDistance"
public let HKPredicateKeyPathWorkoutTotalEnergyBurned: String = "HKPredicateKeyPathWorkoutTotalEnergyBurned"
public let HKPredicateKeyPathWorkoutTotalFlightsClimbed: String = "HKPredicateKeyPathWorkoutTotalFlightsClimbed"
public let HKPredicateKeyPathWorkoutTotalSwimmingStrokeCount: String = "HKPredicateKeyPathWorkoutTotalSwimmingStrokeCount"
public let HKPredicateKeyPathWorkoutActivity: String = "HKPredicateKeyPathWorkoutActivity"
public let HKPredicateKeyPathWorkoutActivityType: String = "HKPredicateKeyPathWorkoutActivityType"
public let HKPredicateKeyPathWorkoutActivityStartDate: String = "HKPredicateKeyPathWorkoutActivityStartDate"
public let HKPredicateKeyPathWorkoutActivityEndDate: String = "HKPredicateKeyPathWorkoutActivityEndDate"
public let HKPredicateKeyPathWorkoutActivityDuration: String = "HKPredicateKeyPathWorkoutActivityDuration"
public let HKPredicateKeyPathWorkoutActivityAverageQuantity: String = "HKPredicateKeyPathWorkoutActivityAverageQuantity"
public let HKPredicateKeyPathWorkoutActivityMaximumQuantity: String = "HKPredicateKeyPathWorkoutActivityMaximumQuantity"
public let HKPredicateKeyPathWorkoutActivityMinimumQuantity: String = "HKPredicateKeyPathWorkoutActivityMinimumQuantity"
public let HKPredicateKeyPathWorkoutActivitySumQuantity: String = "HKPredicateKeyPathWorkoutActivitySumQuantity"
public let HKAnchoredObjectQueryNoAnchor: Int32 = 0
public let HKSourceRevisionAnyVersion: String = "HKSourceRevisionAnyVersion"
// let HKSourceRevisionAnyOperatingSystem: OperatingSystemVersion
public let HKSourceRevisionAnyProductType: String = "HKSourceRevisionAnyProductType"
public let HKErrorDomain: String = "HKErrorDomain"
public let HKDataTypeIdentifierStateOfMind: String = "HKDataTypeIdentifierStateOfMind"
public let HKMetadataKeyAppleFitnessPlusCatalogIdentifier: String = "HKMetadataKeyAppleFitnessPlusCatalogIdentifier"
public let HKMetadataKeyMaximumLightIntensity: String = "HKMetadataKeyMaximumLightIntensity"
public let HKPredicateKeyPathWorkoutEffortRelationship: String = "HKPredicateKeyPathWorkoutEffortRelationship"
public let HKDataTypeIdentifierUserAnnotatedMedicationConcept: String = "HKDataTypeIdentifierUserAnnotatedMedicationConcept"
public let HKMedicationDoseEventTypeIdentifierMedicationDoseEvent: String = "HKMedicationDoseEventTypeIdentifierMedicationDoseEvent"
public let HKPredicateKeyPathLogOrigin: String = "HKPredicateKeyPathLogOrigin"
public let HKPredicateKeyPathMedicationConceptIdentifier: String = "HKPredicateKeyPathMedicationConceptIdentifier"
public let HKPredicateKeyPathScheduledDate: String = "HKPredicateKeyPathScheduledDate"
public let HKPredicateKeyPathStatus: String = "HKPredicateKeyPathStatus"
public let HKUserAnnotatedMedicationPredicateKeyPathHasSchedule: String = "HKUserAnnotatedMedicationPredicateKeyPathHasSchedule"
public let HKUserAnnotatedMedicationPredicateKeyPathIsArchived: String = "HKUserAnnotatedMedicationPredicateKeyPathIsArchived"
