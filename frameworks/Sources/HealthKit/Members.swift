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
  public static let crossCountrySkiingSpeed = HKQuantityTypeIdentifier(rawValue: "HKQuantityTypeIdentifierCrossCountrySkiingSpeed")
  public static let distanceCrossCountrySkiing = HKQuantityTypeIdentifier(rawValue: "HKQuantityTypeIdentifierDistanceCrossCountrySkiing")
  public static let distancePaddleSports = HKQuantityTypeIdentifier(rawValue: "HKQuantityTypeIdentifierDistancePaddleSports")
  public static let distanceRowing = HKQuantityTypeIdentifier(rawValue: "HKQuantityTypeIdentifierDistanceRowing")
  public static let distanceSkatingSports = HKQuantityTypeIdentifier(rawValue: "HKQuantityTypeIdentifierDistanceSkatingSports")
  public static let estimatedWorkoutEffortScore = HKQuantityTypeIdentifier(rawValue: "HKQuantityTypeIdentifierEstimatedWorkoutEffortScore")
  public static let paddleSportsSpeed = HKQuantityTypeIdentifier(rawValue: "HKQuantityTypeIdentifierPaddleSportsSpeed")
  public static let rowingSpeed = HKQuantityTypeIdentifier(rawValue: "HKQuantityTypeIdentifierRowingSpeed")
  public static let environmentalSoundReduction = HKQuantityTypeIdentifier(rawValue: "HKQuantityTypeIdentifierEnvironmentalSoundReduction")
  public static let appleSleepingBreathingDisturbances = HKQuantityTypeIdentifier(rawValue: "HKQuantityTypeIdentifierAppleSleepingBreathingDisturbances")
  public static let heartRateVariabilityRMSSD = HKQuantityTypeIdentifier(rawValue: "HKQuantityTypeIdentifierHeartRateVariabilityRMSSD")
  public static let hipCircumference = HKQuantityTypeIdentifier(rawValue: "HKQuantityTypeIdentifierHipCircumference")
}
extension HKCategoryTypeIdentifier {
  public static let lowCardioFitnessEvent = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierLowCardioFitnessEvent")
  public static let infrequentMenstrualCycles = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierInfrequentMenstrualCycles")
  public static let irregularMenstrualCycles = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierIrregularMenstrualCycles")
  public static let persistentIntermenstrualBleeding = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierPersistentIntermenstrualBleeding")
  public static let prolongedMenstrualPeriods = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierProlongedMenstrualPeriods")
  public static let progesteroneTestResult = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierProgesteroneTestResult")
  public static let menopausalState = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierMenopausalState")
  public static let bleedingAfterMenopause = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierBleedingAfterMenopause")
  public static let environmentalAudioExposureEvent = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierEnvironmentalAudioExposureEvent")
  public static let headphoneAudioExposureEvent = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierHeadphoneAudioExposureEvent")
  public static let audioExposureEvent = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierAudioExposureEvent")
  public static let appleWalkingSteadinessEvent = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierAppleWalkingSteadinessEvent")
  public static let constipation = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierConstipation")
  public static let diarrhea = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierDiarrhea")
  public static let heartburn = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierHeartburn")
  public static let vomiting = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierVomiting")
  public static let chills = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierChills")
  public static let fainting = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierFainting")
  public static let generalizedBodyAche = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierGeneralizedBodyAche")
  public static let chestTightnessOrPain = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierChestTightnessOrPain")
  public static let rapidPoundingOrFlutteringHeartbeat = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierRapidPoundingOrFlutteringHeartbeat")
  public static let shortnessOfBreath = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierShortnessOfBreath")
  public static let skippedHeartbeat = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierSkippedHeartbeat")
  public static let wheezing = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierWheezing")
  public static let memoryLapse = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierMemoryLapse")
  public static let lossOfSmell = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierLossOfSmell")
  public static let lossOfTaste = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierLossOfTaste")
  public static let runnyNose = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierRunnyNose")
  public static let sinusCongestion = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierSinusCongestion")
  public static let breastPain = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierBreastPain")
  public static let pelvicPain = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierPelvicPain")
  public static let vaginalDryness = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierVaginalDryness")
  public static let drySkin = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierDrySkin")
  public static let hairLoss = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierHairLoss")
  public static let nightSweats = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierNightSweats")
  public static let bladderIncontinence = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierBladderIncontinence")
  public static let hypertensionEvent = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierHypertensionEvent")
  public static let bleedingAfterPregnancy = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierBleedingAfterPregnancy")
  public static let bleedingDuringPregnancy = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierBleedingDuringPregnancy")
  public static let sleepApneaEvent = HKCategoryTypeIdentifier(rawValue: "HKCategoryTypeIdentifierSleepApneaEvent")
}
extension HKCharacteristicTypeIdentifier {
  public static let referenceSex = HKCharacteristicTypeIdentifier(rawValue: "HKCharacteristicTypeIdentifierReferenceSex")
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
