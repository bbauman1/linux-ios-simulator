// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import CoreLocation
import Foundation
import FoundationAdditions

extension HKHealthStore {
  public var workoutSessionMirroringStartHandler: ((HKWorkoutSession) -> Void)? { get { _simKept(self, "workoutSessionMirroringStartHandler") ?? nil } set { _simKeep(self, "workoutSessionMirroringStartHandler", newValue) } }
  public var referenceSex: HKReferenceSex { get { _simKept(self, "referenceSex") ?? .female } set { _simKeep(self, "referenceSex", newValue) } }
}
extension HKQuantityAggregationStyle {
  public static var discrete: HKQuantityAggregationStyle { .cumulative }
}
extension HKQuantityTypeIdentifier {
  public static let crossCountrySkiingSpeed = HKQuantityTypeIdentifier(rawValue: "crossCountrySkiingSpeed")
  public static let distanceCrossCountrySkiing = HKQuantityTypeIdentifier(rawValue: "distanceCrossCountrySkiing")
  public static let distancePaddleSports = HKQuantityTypeIdentifier(rawValue: "distancePaddleSports")
  public static let distanceRowing = HKQuantityTypeIdentifier(rawValue: "distanceRowing")
  public static let distanceSkatingSports = HKQuantityTypeIdentifier(rawValue: "distanceSkatingSports")
  public static let estimatedWorkoutEffortScore = HKQuantityTypeIdentifier(rawValue: "estimatedWorkoutEffortScore")
  public static let paddleSportsSpeed = HKQuantityTypeIdentifier(rawValue: "paddleSportsSpeed")
  public static let rowingSpeed = HKQuantityTypeIdentifier(rawValue: "rowingSpeed")
  public static let environmentalSoundReduction = HKQuantityTypeIdentifier(rawValue: "environmentalSoundReduction")
  public static let appleSleepingBreathingDisturbances = HKQuantityTypeIdentifier(rawValue: "appleSleepingBreathingDisturbances")
  public static let heartRateVariabilityRMSSD = HKQuantityTypeIdentifier(rawValue: "heartRateVariabilityRMSSD")
  public static let hipCircumference = HKQuantityTypeIdentifier(rawValue: "hipCircumference")
}
extension HKCategoryTypeIdentifier {
  public static let lowCardioFitnessEvent = HKCategoryTypeIdentifier(rawValue: "lowCardioFitnessEvent")
  public static let infrequentMenstrualCycles = HKCategoryTypeIdentifier(rawValue: "infrequentMenstrualCycles")
  public static let irregularMenstrualCycles = HKCategoryTypeIdentifier(rawValue: "irregularMenstrualCycles")
  public static let persistentIntermenstrualBleeding = HKCategoryTypeIdentifier(rawValue: "persistentIntermenstrualBleeding")
  public static let prolongedMenstrualPeriods = HKCategoryTypeIdentifier(rawValue: "prolongedMenstrualPeriods")
  public static let progesteroneTestResult = HKCategoryTypeIdentifier(rawValue: "progesteroneTestResult")
  public static let menopausalState = HKCategoryTypeIdentifier(rawValue: "menopausalState")
  public static let bleedingAfterMenopause = HKCategoryTypeIdentifier(rawValue: "bleedingAfterMenopause")
  public static let environmentalAudioExposureEvent = HKCategoryTypeIdentifier(rawValue: "environmentalAudioExposureEvent")
  public static let headphoneAudioExposureEvent = HKCategoryTypeIdentifier(rawValue: "headphoneAudioExposureEvent")
  public static let audioExposureEvent = HKCategoryTypeIdentifier(rawValue: "audioExposureEvent")
  public static let appleWalkingSteadinessEvent = HKCategoryTypeIdentifier(rawValue: "appleWalkingSteadinessEvent")
  public static let constipation = HKCategoryTypeIdentifier(rawValue: "constipation")
  public static let diarrhea = HKCategoryTypeIdentifier(rawValue: "diarrhea")
  public static let heartburn = HKCategoryTypeIdentifier(rawValue: "heartburn")
  public static let vomiting = HKCategoryTypeIdentifier(rawValue: "vomiting")
  public static let chills = HKCategoryTypeIdentifier(rawValue: "chills")
  public static let fainting = HKCategoryTypeIdentifier(rawValue: "fainting")
  public static let generalizedBodyAche = HKCategoryTypeIdentifier(rawValue: "generalizedBodyAche")
  public static let chestTightnessOrPain = HKCategoryTypeIdentifier(rawValue: "chestTightnessOrPain")
  public static let rapidPoundingOrFlutteringHeartbeat = HKCategoryTypeIdentifier(rawValue: "rapidPoundingOrFlutteringHeartbeat")
  public static let shortnessOfBreath = HKCategoryTypeIdentifier(rawValue: "shortnessOfBreath")
  public static let skippedHeartbeat = HKCategoryTypeIdentifier(rawValue: "skippedHeartbeat")
  public static let wheezing = HKCategoryTypeIdentifier(rawValue: "wheezing")
  public static let memoryLapse = HKCategoryTypeIdentifier(rawValue: "memoryLapse")
  public static let lossOfSmell = HKCategoryTypeIdentifier(rawValue: "lossOfSmell")
  public static let lossOfTaste = HKCategoryTypeIdentifier(rawValue: "lossOfTaste")
  public static let runnyNose = HKCategoryTypeIdentifier(rawValue: "runnyNose")
  public static let sinusCongestion = HKCategoryTypeIdentifier(rawValue: "sinusCongestion")
  public static let breastPain = HKCategoryTypeIdentifier(rawValue: "breastPain")
  public static let pelvicPain = HKCategoryTypeIdentifier(rawValue: "pelvicPain")
  public static let vaginalDryness = HKCategoryTypeIdentifier(rawValue: "vaginalDryness")
  public static let drySkin = HKCategoryTypeIdentifier(rawValue: "drySkin")
  public static let hairLoss = HKCategoryTypeIdentifier(rawValue: "hairLoss")
  public static let nightSweats = HKCategoryTypeIdentifier(rawValue: "nightSweats")
  public static let bladderIncontinence = HKCategoryTypeIdentifier(rawValue: "bladderIncontinence")
  public static let hypertensionEvent = HKCategoryTypeIdentifier(rawValue: "hypertensionEvent")
  public static let bleedingAfterPregnancy = HKCategoryTypeIdentifier(rawValue: "bleedingAfterPregnancy")
  public static let bleedingDuringPregnancy = HKCategoryTypeIdentifier(rawValue: "bleedingDuringPregnancy")
  public static let sleepApneaEvent = HKCategoryTypeIdentifier(rawValue: "sleepApneaEvent")
}
extension HKCharacteristicTypeIdentifier {
  public static let referenceSex = HKCharacteristicTypeIdentifier(rawValue: "referenceSex")
}
extension HKSampleType {
  public var minimumAllowedDuration: TimeInterval { get { _simKept(self, "minimumAllowedDuration") ?? 0 } set { _simKeep(self, "minimumAllowedDuration", newValue) } }
  public var maximumAllowedDuration: TimeInterval { get { _simKept(self, "maximumAllowedDuration") ?? 0 } set { _simKeep(self, "maximumAllowedDuration", newValue) } }
  public var allowsRecalibrationForEstimates: Bool { get { _simKept(self, "allowsRecalibrationForEstimates") ?? false } set { _simKeep(self, "allowsRecalibrationForEstimates", newValue) } }
}
extension HKAttachment {
}
extension HKAttachmentStore {
  @discardableResult public func getData(for a: HKAttachment, completion: @escaping (Data?, (any Error)?) -> Void) -> Progress { completion(nil, _unavailable()); return Progress(totalUnitCount: 0) }
  @discardableResult public func streamData(for a: HKAttachment, dataHandler: @escaping (Data?, (any Error)?, Bool) -> Void) -> Progress { dataHandler(nil, _unavailable(), false); return Progress(totalUnitCount: 0) }
}
extension HKQuantitySeriesSampleBuilder {
  public var quantityType: HKQuantityType { get { _simKept(self, "quantityType") ?? _missing() } set { _simKeep(self, "quantityType", newValue) } }
}
extension HKSamplePredicate {
  public var nsPredicate: NSPredicate? { nil }
  public var sampleType: HKSampleType { _missing() }
}
extension HKCorrelationQuery {
  public var correlationType: HKCorrelationType { get { _simKept(self, "correlationType") ?? _missing() } set { _simKeep(self, "correlationType", newValue) } }
}
extension HKWorkoutEffortRelationship {
  public var workout: HKWorkout { get { _simKept(self, "workout") ?? _missing() } set { _simKeep(self, "workout", newValue) } }
}
extension HKStatisticsOptions {
  public static let discreteMostRecent = HKStatisticsOptions(rawValue: 1 << 7)
}
extension HKMedicationDoseEvent {
  public var unit: HKUnit { get { _simKept(self, "unit") ?? _missing() } set { _simKeep(self, "unit", newValue) } }
}
extension HKWorkout {
  public var workoutActivities: [HKWorkoutActivity] { get { _simKept(self, "workoutActivities") ?? [] } set { _simKeep(self, "workoutActivities", newValue) } }
  public var allStatistics: [HKQuantityType : HKStatistics] { get { _simKept(self, "allStatistics") ?? [:] } set { _simKeep(self, "allStatistics", newValue) } }
  public var totalFlightsClimbed: HKQuantity? { get { _simKept(self, "totalFlightsClimbed") ?? nil } set { _simKeep(self, "totalFlightsClimbed", newValue) } }
  public var totalSwimmingStrokeCount: HKQuantity? { get { _simKept(self, "totalSwimmingStrokeCount") ?? nil } set { _simKeep(self, "totalSwimmingStrokeCount", newValue) } }
  public var zoneGroupsByType: [HKQuantityType : HKWorkoutZoneGroup]? { get { _simKept(self, "zoneGroupsByType") ?? nil } set { _simKeep(self, "zoneGroupsByType", newValue) } }
}
extension HKWorkoutBuilder {
  public var workoutActivities: [HKWorkoutActivity] { get { _simKept(self, "workoutActivities") ?? [] } set { _simKeep(self, "workoutActivities", newValue) } }
  public var allStatistics: [HKQuantityType : HKStatistics] { get { _simKept(self, "allStatistics") ?? [:] } set { _simKeep(self, "allStatistics", newValue) } }
}
extension HKWorkoutEvent {
  public var date: Date { get { _simKept(self, "date") ?? Date(timeIntervalSince1970: 0) } set { _simKeep(self, "date", newValue) } }
}
extension HKWorkoutConfiguration {
  public var swimmingLocationType: HKWorkoutSwimmingLocationType { get { _simKept(self, "swimmingLocationType") ?? .unknown } set { _simKeep(self, "swimmingLocationType", newValue) } }
}
extension HKWorkoutZoneConfiguration {
  public var quantityType: HKQuantityType { _missing() }
}
extension HKError {
  public static var noError: HKError.Code { .noError }
}
extension HKError.Code {
  public static var noError: HKError.Code { .errorHealthDataUnavailable }
}
extension HKWorkoutEffortRelationshipQueryDescriptor.Result {
  public var newAnchor: HKQueryAnchor { _missing() }
}
