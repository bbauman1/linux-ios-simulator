import Foundation

public struct HKQuantityTypeIdentifier: RawRepresentable, Hashable, Sendable { public var rawValue: String; public init(rawValue: String) { self.rawValue = rawValue } }
public struct HKCategoryTypeIdentifier: RawRepresentable, Hashable, Sendable { public var rawValue: String; public init(rawValue: String) { self.rawValue = rawValue } }
public struct HKCharacteristicTypeIdentifier: RawRepresentable, Hashable, Sendable { public var rawValue: String; public init(rawValue: String) { self.rawValue = rawValue } }
public struct HKCorrelationTypeIdentifier: RawRepresentable, Hashable, Sendable { public var rawValue: String; public init(rawValue: String) { self.rawValue = rawValue } }
extension HKQuantityTypeIdentifier {
  private static func q(_ name: String) -> Self { Self(rawValue: "HKQuantityTypeIdentifier" + name) }
  public static let bodyMassIndex = q("BodyMassIndex"), bodyFatPercentage = q("BodyFatPercentage"), height = q("Height"), bodyMass = q("BodyMass")
  public static let leanBodyMass = q("LeanBodyMass"), waistCircumference = q("WaistCircumference"), appleSleepingWristTemperature = q("AppleSleepingWristTemperature"), stepCount = q("StepCount")
  public static let distanceWalkingRunning = q("DistanceWalkingRunning"), distanceCycling = q("DistanceCycling"), distanceWheelchair = q("DistanceWheelchair"), distanceSwimming = q("DistanceSwimming")
  public static let distanceDownhillSnowSports = q("DistanceDownhillSnowSports"), basalEnergyBurned = q("BasalEnergyBurned"), activeEnergyBurned = q("ActiveEnergyBurned"), flightsClimbed = q("FlightsClimbed")
  public static let nikeFuel = q("NikeFuel"), appleExerciseTime = q("AppleExerciseTime"), appleMoveTime = q("AppleMoveTime"), appleStandTime = q("AppleStandTime")
  public static let pushCount = q("PushCount"), swimmingStrokeCount = q("SwimmingStrokeCount"), vo2Max = q("VO2Max"), walkingSpeed = q("WalkingSpeed")
  public static let walkingDoubleSupportPercentage = q("WalkingDoubleSupportPercentage"), walkingAsymmetryPercentage = q("WalkingAsymmetryPercentage"), walkingStepLength = q("WalkingStepLength"), sixMinuteWalkTestDistance = q("SixMinuteWalkTestDistance")
  public static let stairAscentSpeed = q("StairAscentSpeed"), stairDescentSpeed = q("StairDescentSpeed"), runningStrideLength = q("RunningStrideLength"), runningVerticalOscillation = q("RunningVerticalOscillation")
  public static let runningGroundContactTime = q("RunningGroundContactTime"), runningPower = q("RunningPower"), runningSpeed = q("RunningSpeed"), cyclingSpeed = q("CyclingSpeed")
  public static let cyclingPower = q("CyclingPower"), cyclingFunctionalThresholdPower = q("CyclingFunctionalThresholdPower"), cyclingCadence = q("CyclingCadence"), heartRate = q("HeartRate")
  public static let restingHeartRate = q("RestingHeartRate"), walkingHeartRateAverage = q("WalkingHeartRateAverage"), heartRateVariabilitySDNN = q("HeartRateVariabilitySDNN"), heartRateRecoveryOneMinute = q("HeartRateRecoveryOneMinute")
  public static let atrialFibrillationBurden = q("AtrialFibrillationBurden"), oxygenSaturation = q("OxygenSaturation"), bodyTemperature = q("BodyTemperature"), basalBodyTemperature = q("BasalBodyTemperature")
  public static let bloodPressureSystolic = q("BloodPressureSystolic"), bloodPressureDiastolic = q("BloodPressureDiastolic"), respiratoryRate = q("RespiratoryRate"), bloodGlucose = q("BloodGlucose")
  public static let electrodermalActivity = q("ElectrodermalActivity"), forcedExpiratoryVolume1 = q("ForcedExpiratoryVolume1"), forcedVitalCapacity = q("ForcedVitalCapacity"), inhalerUsage = q("InhalerUsage")
  public static let insulinDelivery = q("InsulinDelivery"), numberOfTimesFallen = q("NumberOfTimesFallen"), peakExpiratoryFlowRate = q("PeakExpiratoryFlowRate"), peripheralPerfusionIndex = q("PeripheralPerfusionIndex")
  public static let bloodAlcoholContent = q("BloodAlcoholContent"), numberOfAlcoholicBeverages = q("NumberOfAlcoholicBeverages"), environmentalAudioExposure = q("EnvironmentalAudioExposure"), headphoneAudioExposure = q("HeadphoneAudioExposure")
  public static let uvExposure = q("UVExposure"), underwaterDepth = q("UnderwaterDepth"), waterTemperature = q("WaterTemperature"), appleWalkingSteadiness = q("AppleWalkingSteadiness")
  public static let timeInDaylight = q("TimeInDaylight"), physicalEffort = q("PhysicalEffort"), workoutEffortScore = q("WorkoutEffortScore"), dietaryFatTotal = q("DietaryFatTotal")
  public static let dietaryFatPolyunsaturated = q("DietaryFatPolyunsaturated"), dietaryFatMonounsaturated = q("DietaryFatMonounsaturated"), dietaryFatSaturated = q("DietaryFatSaturated"), dietaryCholesterol = q("DietaryCholesterol")
  public static let dietarySodium = q("DietarySodium"), dietaryCarbohydrates = q("DietaryCarbohydrates"), dietaryFiber = q("DietaryFiber"), dietarySugar = q("DietarySugar")
  public static let dietaryEnergyConsumed = q("DietaryEnergyConsumed"), dietaryProtein = q("DietaryProtein"), dietaryVitaminA = q("DietaryVitaminA"), dietaryVitaminB6 = q("DietaryVitaminB6")
  public static let dietaryVitaminB12 = q("DietaryVitaminB12"), dietaryVitaminC = q("DietaryVitaminC"), dietaryVitaminD = q("DietaryVitaminD"), dietaryVitaminE = q("DietaryVitaminE")
  public static let dietaryVitaminK = q("DietaryVitaminK"), dietaryCalcium = q("DietaryCalcium"), dietaryIron = q("DietaryIron"), dietaryThiamin = q("DietaryThiamin")
  public static let dietaryRiboflavin = q("DietaryRiboflavin"), dietaryNiacin = q("DietaryNiacin"), dietaryFolate = q("DietaryFolate"), dietaryBiotin = q("DietaryBiotin")
  public static let dietaryPantothenicAcid = q("DietaryPantothenicAcid"), dietaryPhosphorus = q("DietaryPhosphorus"), dietaryIodine = q("DietaryIodine"), dietaryMagnesium = q("DietaryMagnesium")
  public static let dietaryZinc = q("DietaryZinc"), dietarySelenium = q("DietarySelenium"), dietaryCopper = q("DietaryCopper"), dietaryManganese = q("DietaryManganese")
  public static let dietaryChromium = q("DietaryChromium"), dietaryMolybdenum = q("DietaryMolybdenum"), dietaryChloride = q("DietaryChloride"), dietaryPotassium = q("DietaryPotassium")
  public static let dietaryCaffeine = q("DietaryCaffeine"), dietaryWater = q("DietaryWater")
}
extension HKCategoryTypeIdentifier {
  private static func c(_ name: String) -> Self { Self(rawValue: "HKCategoryTypeIdentifier" + name) }
  public static let sleepAnalysis = c("SleepAnalysis"), appleStandHour = c("AppleStandHour"), cervicalMucusQuality = c("CervicalMucusQuality"), ovulationTestResult = c("OvulationTestResult")
  public static let menstrualFlow = c("MenstrualFlow"), intermenstrualBleeding = c("IntermenstrualBleeding"), sexualActivity = c("SexualActivity"), mindfulSession = c("MindfulSession")
  public static let highHeartRateEvent = c("HighHeartRateEvent"), lowHeartRateEvent = c("LowHeartRateEvent"), irregularHeartRhythmEvent = c("IrregularHeartRhythmEvent"), toothbrushingEvent = c("ToothbrushingEvent")
  public static let pregnancyTestResult = c("PregnancyTestResult"), pregnancy = c("Pregnancy"), lactation = c("Lactation"), contraceptive = c("Contraceptive")
  public static let handwashingEvent = c("HandwashingEvent"), headache = c("Headache"), fatigue = c("Fatigue"), nausea = c("Nausea")
  public static let dizziness = c("Dizziness"), fever = c("Fever"), coughing = c("Coughing"), soreThroat = c("SoreThroat")
  public static let abdominalCramps = c("AbdominalCramps"), bloating = c("Bloating"), moodChanges = c("MoodChanges"), lowerBackPain = c("LowerBackPain")
  public static let appetiteChanges = c("AppetiteChanges"), acne = c("Acne"), hotFlashes = c("HotFlashes"), sleepChanges = c("SleepChanges")
}
extension HKCharacteristicTypeIdentifier {
  private static func c(_ name: String) -> Self { Self(rawValue: "HKCharacteristicTypeIdentifier" + name) }
  public static let biologicalSex = c("BiologicalSex"), bloodType = c("BloodType"), dateOfBirth = c("DateOfBirth"), fitzpatrickSkinType = c("FitzpatrickSkinType"), wheelchairUse = c("WheelchairUse"), activityMoveMode = c("ActivityMoveMode")
}
extension HKCorrelationTypeIdentifier {
  public static let bloodPressure = Self(rawValue: "HKCorrelationTypeIdentifierBloodPressure"), food = Self(rawValue: "HKCorrelationTypeIdentifierFood")
}
public let HKWorkoutTypeIdentifier = "HKWorkoutTypeIdentifier"

/// Two types with the same identifier are equal, as in Apple's.
open class HKObjectType: NSObject, @unchecked Sendable {
  public let identifier: String
  init(_ identifier: String) { self.identifier = identifier }
  open class func quantityType(forIdentifier identifier: HKQuantityTypeIdentifier) -> HKQuantityType? { HKQuantityType(identifier) }
  open class func categoryType(forIdentifier identifier: HKCategoryTypeIdentifier) -> HKCategoryType? { HKCategoryType(identifier) }
  open class func characteristicType(forIdentifier identifier: HKCharacteristicTypeIdentifier) -> HKCharacteristicType? { HKCharacteristicType(identifier) }
  open class func correlationType(forIdentifier identifier: HKCorrelationTypeIdentifier) -> HKCorrelationType? { HKCorrelationType(identifier) }
  open class func workoutType() -> HKWorkoutType { HKWorkoutType(HKWorkoutTypeIdentifier) }
  open class func activitySummaryType() -> HKActivitySummaryType { HKActivitySummaryType("HKActivitySummaryTypeIdentifier") }
  open func requiresPerObjectAuthorization() -> Bool { false }
  open override func isEqual(_ object: Any?) -> Bool { (object as? HKObjectType)?.identifier == identifier }
  open override var hash: Int { identifier.hashValue }
  open override var description: String { identifier }
}
open class HKCharacteristicType: HKObjectType, @unchecked Sendable { public init(_ identifier: HKCharacteristicTypeIdentifier) { super.init(identifier.rawValue) } }
open class HKActivitySummaryType: HKObjectType, @unchecked Sendable {}
open class HKSampleType: HKObjectType, @unchecked Sendable {
  open var isMaximumDurationRestricted: Bool { false }
  open var isMinimumDurationRestricted: Bool { false }
}
open class HKWorkoutType: HKSampleType, @unchecked Sendable {}
open class HKCategoryType: HKSampleType, @unchecked Sendable { public init(_ identifier: HKCategoryTypeIdentifier) { super.init(identifier.rawValue) } }
open class HKCorrelationType: HKSampleType, @unchecked Sendable { public init(_ identifier: HKCorrelationTypeIdentifier) { super.init(identifier.rawValue) } }
public enum HKQuantityAggregationStyle: Int, Sendable { case cumulative, discreteArithmetic, discreteTemporallyWeighted, discreteEquivalentContinuousLevel }
open class HKQuantityType: HKSampleType, @unchecked Sendable {
  public init(_ identifier: HKQuantityTypeIdentifier) { super.init(identifier.rawValue) }
  var short: String { String(identifier.dropFirst("HKQuantityTypeIdentifier".count)) }
  open var aggregationStyle: HKQuantityAggregationStyle {
    if short == "HeartRate" { return .discreteTemporallyWeighted }
    if short.hasSuffix("AudioExposure") { return .discreteEquivalentContinuousLevel }
    let sums = ["StepCount", "FlightsClimbed", "PushCount", "SwimmingStrokeCount", "NikeFuel", "InhalerUsage", "InsulinDelivery", "NumberOfTimesFallen", "NumberOfAlcoholicBeverages", "TimeInDaylight"]
    return sums.contains(short) || short.hasPrefix("Dietary") || short.hasPrefix("Distance") || short.hasSuffix("EnergyBurned") || short.hasSuffix("Time") && short.hasPrefix("Apple") ? .cumulative : .discreteArithmetic
  }
  /// The unit whose dimensions a sample of this type must have. nil where we don't check.
  var canonical: HKUnit? {
    if short.hasPrefix("Distance") || ["Height", "WaistCircumference", "WalkingStrideLength"].contains(short) || short.hasSuffix("StrideLength") { return .meter() }
    if short.hasSuffix("EnergyBurned") || short == "DietaryEnergyConsumed" { return .joule() }
    if short == "DietaryWater" || short == "ForcedVitalCapacity" || short == "ForcedExpiratoryVolume1" { return .liter() }
    if short.hasPrefix("Dietary") || short == "BodyMass" || short == "LeanBodyMass" { return .gram() }
    if ["HeartRate", "RestingHeartRate", "WalkingHeartRateAverage", "RespiratoryRate", "HeartRateRecoveryOneMinute", "CyclingCadence"].contains(short) { return HKUnit(from: "count/s") }
    if short.hasPrefix("BloodPressure") { return .pascal() }
    if short.hasSuffix("Temperature") { return .kelvin() }
    if short == "HeartRateVariabilitySDNN" || short == "AppleExerciseTime" || short == "AppleStandTime" || short == "AppleMoveTime" || short == "TimeInDaylight" { return .second() }
    if short == "VO2Max" { return HKUnit(from: "mL/(kg*min)") }
    if short == "BloodGlucose" { return HKUnit(from: "g/L") }
    if ["StepCount", "FlightsClimbed", "BodyMassIndex", "BodyFatPercentage", "OxygenSaturation", "PushCount", "SwimmingStrokeCount"].contains(short) { return .count() }
    return nil
  }
  open func `is`(compatibleWith unit: HKUnit) -> Bool { canonical.map { $0.powers == unit.powers } ?? true }
}
extension HKSampleType {
  static func stored(_ identifier: String) -> HKSampleType {
    if identifier.hasPrefix("HKQuantity") { return HKQuantityType(.init(rawValue: identifier)) }
    if identifier.hasPrefix("HKCategory") { return HKCategoryType(.init(rawValue: identifier)) }
    if identifier.hasPrefix("HKCorrelation") { return HKCorrelationType(.init(rawValue: identifier)) }
    if identifier == HKObjectType.stateOfMindType().identifier { return HKObjectType.stateOfMindType() }
    if identifier == HKObjectType.audiogramSampleType().identifier { return HKObjectType.audiogramSampleType() }
    if identifier == HKObjectType.visionPrescriptionType().identifier { return HKObjectType.visionPrescriptionType() }
    if identifier.hasPrefix("HKDocument") { return HKDocumentType(.init(rawValue: identifier)) }
    if identifier.hasPrefix("HKScoredAssessment") { return HKScoredAssessmentType(.init(rawValue: identifier)) }
    return HKObjectType.seriesType(forIdentifier: identifier) ?? HKObjectType.workoutType()
  }
}

public enum HKBiologicalSex: Int, Sendable { case notSet, female, male, other }
public enum HKBloodType: Int, Sendable { case notSet, aPositive, aNegative, bPositive, bNegative, abPositive, abNegative, oPositive, oNegative }
public enum HKFitzpatrickSkinType: Int, Sendable { case notSet, I, II, III, IV, V, VI }
public enum HKWheelchairUse: Int, Sendable { case notSet, no, yes }

public enum HKCategoryValue: Int, Sendable { case notApplicable }
public enum HKCategoryValueSleepAnalysis: Int, CaseIterable, Sendable {
  case inBed, asleepUnspecified, awake, asleepCore, asleepDeep, asleepREM
  public static var asleep: Self { .asleepUnspecified }
  public static let allAsleepValues: Set<Self> = [.asleepUnspecified, .asleepCore, .asleepDeep, .asleepREM]
  public static func predicateForSamples(equalTo values: Set<Self>) -> NSPredicate { NSPredicate { sample, _ in (sample as? HKCategorySample).flatMap { Self(rawValue: $0.value) }.map(values.contains) ?? false } }
}
public enum HKCategoryValueAppleStandHour: Int, Sendable { case stood, idle }
public enum HKCategoryValueSeverity: Int, Sendable { case unspecified, notPresent, mild, moderate, severe }
public enum HKCategoryValuePresence: Int, Sendable { case present, notPresent }

public enum HKWorkoutActivityType: UInt, Sendable {
  case americanFootball = 1, archery, australianFootball, badminton, baseball, basketball, bowling, boxing, climbing, cricket, crossTraining, curling, cycling, dance, danceInspiredTraining, elliptical, equestrianSports, fencing, fishing, functionalStrengthTraining, golf, gymnastics, handball, hiking, hockey, hunting, lacrosse, martialArts, mindAndBody, mixedMetabolicCardioTraining, paddleSports, play, preparationAndRecovery, racquetball, rowing, rugby, running, sailing, skatingSports, snowSports, soccer, softball, squash, stairClimbing, surfingSports, swimming, tableTennis, tennis, trackAndField, traditionalStrengthTraining, volleyball, walking, waterFitness, waterPolo, waterSports, wrestling, yoga
  case barre, coreTraining, crossCountrySkiing, downhillSkiing, flexibility, highIntensityIntervalTraining, jumpRope, kickboxing, pilates, snowboarding, stairs, stepTraining, wheelchairWalkPace, wheelchairRunPace, taiChi, mixedCardio, handCycling, discSports, fitnessGaming, cardioDance, socialDance, pickleball, cooldown
  case swimBikeRun = 82, transition, underwaterDiving, other = 3000
}
