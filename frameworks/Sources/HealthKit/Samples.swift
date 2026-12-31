import Foundation

public let HKMetadataKeyExternalUUID = "HKExternalUUID", HKMetadataKeyWasUserEntered = "HKWasUserEntered", HKMetadataKeyTimeZone = "HKTimeZone", HKMetadataKeySyncIdentifier = "HKMetadataKeySyncIdentifier"
public let HKMetadataKeySyncVersion = "HKMetadataKeySyncVersion", HKMetadataKeyIndoorWorkout = "HKIndoorWorkout", HKMetadataKeyWorkoutBrandName = "HKWorkoutBrandName", HKMetadataKeyFoodType = "HKFoodType"
public let HKMetadataKeyHeartRateMotionContext = "HKMetadataKeyHeartRateMotionContext", HKMetadataKeyDeviceName = "HKDeviceName", HKMetadataKeyInsulinDeliveryReason = "HKInsulinDeliveryReason", HKMetadataKeyMenstrualCycleStart = "HKMenstrualCycleStart"

open class HKSource: NSObject, @unchecked Sendable {
  public let name: String, bundleIdentifier: String
  init(name: String, bundleIdentifier: String) { self.name = name; self.bundleIdentifier = bundleIdentifier }
  open class func `default`() -> HKSource {
    let info = Bundle.main.infoDictionary
    return HKSource(name: info?["CFBundleDisplayName"] as? String ?? info?["CFBundleName"] as? String ?? ProcessInfo.processInfo.processName, bundleIdentifier: Bundle.main.bundleIdentifier ?? "app")
  }
  open override func isEqual(_ object: Any?) -> Bool { (object as? HKSource)?.bundleIdentifier == bundleIdentifier }
  open override var hash: Int { bundleIdentifier.hashValue }
}
open class HKSourceRevision: NSObject, @unchecked Sendable {
  public let source: HKSource, version: String?, productType: String?
  public let operatingSystemVersion: OperatingSystemVersion
  public convenience init(source: HKSource, version: String?) { self.init(source: source, version: version, productType: "iPhone17,3", operatingSystemVersion: ProcessInfo.processInfo.operatingSystemVersion) }
  public init(source: HKSource, version: String?, productType: String?, operatingSystemVersion: OperatingSystemVersion) { self.source = source; self.version = version; self.productType = productType; self.operatingSystemVersion = operatingSystemVersion }
}
open class HKDevice: NSObject, @unchecked Sendable {
  public let name: String?, manufacturer: String?, model: String?, hardwareVersion: String?, firmwareVersion: String?, softwareVersion: String?, localIdentifier: String?, udiDeviceIdentifier: String?
  public init(name: String?, manufacturer: String?, model: String?, hardwareVersion: String?, firmwareVersion: String?, softwareVersion: String?, localIdentifier: String?, udiDeviceIdentifier: String?) {
    self.name = name; self.manufacturer = manufacturer; self.model = model; self.hardwareVersion = hardwareVersion; self.firmwareVersion = firmwareVersion
    self.softwareVersion = softwareVersion; self.localIdentifier = localIdentifier; self.udiDeviceIdentifier = udiDeviceIdentifier
  }
  open class func local() -> HKDevice { HKDevice(name: "iPhone", manufacturer: "Apple Inc.", model: "iPhone", hardwareVersion: "iPhone17,3", firmwareVersion: nil, softwareVersion: "18.0", localIdentifier: nil, udiDeviceIdentifier: nil) }
}

open class HKObject: NSObject, @unchecked Sendable {
  public internal(set) var uuid = UUID()
  open internal(set) var sourceRevision = HKSourceRevision(source: .default(), version: Bundle.main.infoDictionary?["CFBundleVersion"] as? String)
  open var source: HKSource { sourceRevision.source }
  open internal(set) var device: HKDevice?
  open internal(set) var metadata: [String: Any]?
  open override func isEqual(_ object: Any?) -> Bool { (object as? HKObject)?.uuid == uuid }
  open override var hash: Int { uuid.hashValue }
}
open class HKSample: HKObject, @unchecked Sendable {
  public let sampleType: HKSampleType, startDate: Date, endDate: Date
  open var hasUndeterminedDuration: Bool { endDate == .distantFuture }
  init(_ type: HKSampleType, _ start: Date, _ end: Date, _ device: HKDevice? = nil, _ metadata: [String: Any]? = nil) {
    precondition(end >= start, "startDate must be before endDate")
    sampleType = type; startDate = start; endDate = end; super.init(); self.device = device; self.metadata = metadata
  }
}
public let HKSampleSortIdentifierStartDate = "startDate", HKSampleSortIdentifierEndDate = "endDate"
public let HKPredicateKeyPathStartDate = "startDate", HKPredicateKeyPathEndDate = "endDate", HKPredicateKeyPathQuantity = "quantity", HKPredicateKeyPathUUID = "UUID"
open class HKQuantitySample: HKSample, @unchecked Sendable {
  public let quantity: HKQuantity
  open var quantityType: HKQuantityType { sampleType as! HKQuantityType }
  open var count: Int { 1 }
  public convenience init(type: HKQuantityType, quantity: HKQuantity, start: Date, end: Date) { self.init(type: type, quantity: quantity, start: start, end: end, device: nil, metadata: nil) }
  public convenience init(type: HKQuantityType, quantity: HKQuantity, start: Date, end: Date, metadata: [String: Any]?) { self.init(type: type, quantity: quantity, start: start, end: end, device: nil, metadata: metadata) }
  public init(type: HKQuantityType, quantity: HKQuantity, start: Date, end: Date, device: HKDevice?, metadata: [String: Any]?) {
    precondition(type.is(compatibleWith: quantity.unit), "HKQuantitySample \(type) requires unit of type \(type.canonical!). Incompatible unit: \(quantity.unit)")
    self.quantity = quantity; super.init(type, start, end, device, metadata)
  }
  open override var description: String { "\(quantity) \(startDate) - \(endDate)" }
}
open class HKCategorySample: HKSample, @unchecked Sendable {
  public let value: Int
  open var categoryType: HKCategoryType { sampleType as! HKCategoryType }
  public convenience init(type: HKCategoryType, value: Int, start: Date, end: Date) { self.init(type: type, value: value, start: start, end: end, device: nil, metadata: nil) }
  public convenience init(type: HKCategoryType, value: Int, start: Date, end: Date, metadata: [String: Any]?) { self.init(type: type, value: value, start: start, end: end, device: nil, metadata: metadata) }
  public init(type: HKCategoryType, value: Int, start: Date, end: Date, device: HKDevice?, metadata: [String: Any]?) { self.value = value; super.init(type, start, end, device, metadata) }
}
open class HKCorrelation: HKSample, @unchecked Sendable {
  public let objects: Set<HKSample>
  open var correlationType: HKCorrelationType { sampleType as! HKCorrelationType }
  public convenience init(type: HKCorrelationType, start: Date, end: Date, objects: Set<HKSample>) { self.init(type: type, start: start, end: end, objects: objects, metadata: nil) }
  public convenience init(type: HKCorrelationType, start: Date, end: Date, objects: Set<HKSample>, metadata: [String: Any]?) { self.init(type: type, start: start, end: end, objects: objects, device: nil, metadata: metadata) }
  public init(type: HKCorrelationType, start: Date, end: Date, objects: Set<HKSample>, device: HKDevice?, metadata: [String: Any]?) { self.objects = objects; super.init(type, start, end, device, metadata) }
  open func objects(for type: HKObjectType) -> Set<HKSample> { objects.filter { $0.sampleType == type } }
}
public enum HKWorkoutEventType: Int, Sendable { case pause = 1, resume, lap, marker, motionPaused, motionResumed, segment, pauseOrResumeRequest }
open class HKWorkoutEvent: NSObject, @unchecked Sendable {
  public let type: HKWorkoutEventType, dateInterval: DateInterval, metadata: [String: Any]?
  public init(type: HKWorkoutEventType, dateInterval: DateInterval, metadata: [String: Any]?) { self.type = type; self.dateInterval = dateInterval; self.metadata = metadata }
}
open class HKWorkout: HKSample, @unchecked Sendable {
  public let workoutActivityType: HKWorkoutActivityType, duration: TimeInterval, totalEnergyBurned: HKQuantity?, totalDistance: HKQuantity?
  open internal(set) var workoutEvents: [HKWorkoutEvent]?
  var parts: [HKWorkoutActivity] = [], flights: HKQuantity?, strokes: HKQuantity?
  init(_ activity: HKWorkoutActivityType, _ start: Date, _ end: Date, duration: TimeInterval?, energy: HKQuantity?, distance: HKQuantity?, events: [HKWorkoutEvent]?, device: HKDevice?, metadata: [String: Any]?) {
    workoutActivityType = activity
    var paused: TimeInterval = 0, since: Date?
    for event in (events ?? []).sorted(by: { $0.dateInterval.start < $1.dateInterval.start }) {
      if event.type == .pause { since = since ?? event.dateInterval.start }
      if event.type == .resume, let from = since { paused += event.dateInterval.start.timeIntervalSince(from); since = nil }
    }
    if let since { paused += end.timeIntervalSince(since) }
    self.duration = duration ?? end.timeIntervalSince(start) - paused
    totalEnergyBurned = energy; totalDistance = distance; super.init(HKObjectType.workoutType(), start, end, device, metadata); workoutEvents = events
  }
  public convenience init(activityType: HKWorkoutActivityType, start: Date, end: Date) { self.init(activityType, start, end, duration: nil, energy: nil, distance: nil, events: nil, device: nil, metadata: nil) }
  public convenience init(activityType: HKWorkoutActivityType, start: Date, end: Date, workoutEvents: [HKWorkoutEvent]?, totalEnergyBurned: HKQuantity?, totalDistance: HKQuantity?, metadata: [String: Any]?) {
    self.init(activityType, start, end, duration: nil, energy: totalEnergyBurned, distance: totalDistance, events: workoutEvents, device: nil, metadata: metadata)
  }
  public convenience init(activityType: HKWorkoutActivityType, start: Date, end: Date, duration: TimeInterval, totalEnergyBurned: HKQuantity?, totalDistance: HKQuantity?, metadata: [String: Any]?) {
    self.init(activityType, start, end, duration: duration, energy: totalEnergyBurned, distance: totalDistance, events: nil, device: nil, metadata: metadata)
  }
  public convenience init(activityType: HKWorkoutActivityType, start: Date, end: Date, duration: TimeInterval, totalEnergyBurned: HKQuantity?, totalDistance: HKQuantity?, device: HKDevice?, metadata: [String: Any]?) {
    self.init(activityType, start, end, duration: duration, energy: totalEnergyBurned, distance: totalDistance, events: nil, device: device, metadata: metadata)
  }
  public convenience init(activityType: HKWorkoutActivityType, start: Date, end: Date, workoutEvents: [HKWorkoutEvent]?, totalEnergyBurned: HKQuantity?, totalDistance: HKQuantity?, device: HKDevice?, metadata: [String: Any]?) {
    self.init(activityType, start, end, duration: nil, energy: totalEnergyBurned, distance: totalDistance, events: workoutEvents, device: device, metadata: metadata)
  }
  public convenience init(activityType: HKWorkoutActivityType, start: Date, end: Date, workoutEvents: [HKWorkoutEvent]?, totalEnergyBurned: HKQuantity?, totalDistance: HKQuantity?, totalFlightsClimbed: HKQuantity?, device: HKDevice?, metadata: [String: Any]?) {
    self.init(activityType, start, end, duration: nil, energy: totalEnergyBurned, distance: totalDistance, events: workoutEvents, device: device, metadata: metadata); flights = totalFlightsClimbed
  }
  public convenience init(activityType: HKWorkoutActivityType, start: Date, end: Date, workoutEvents: [HKWorkoutEvent]?, totalEnergyBurned: HKQuantity?, totalDistance: HKQuantity?, totalSwimmingStrokeCount: HKQuantity?, device: HKDevice?, metadata: [String: Any]?) {
    self.init(activityType, start, end, duration: nil, energy: totalEnergyBurned, distance: totalDistance, events: workoutEvents, device: device, metadata: metadata); strokes = totalSwimmingStrokeCount
  }
  /// The sum that the workout itself knows: its energy or its distance.
  open func statistics(for type: HKQuantityType) -> HKStatistics? {
    let total = type.short.hasSuffix("ActiveEnergyBurned") ? totalEnergyBurned : type.short.hasPrefix("Distance") ? totalDistance : nil
    return total.map { HKStatistics(type, startDate, endDate, [HKQuantitySample(type: type, quantity: $0, start: startDate, end: endDate)], .cumulativeSum) }
  }
}
open class HKDeletedObject: NSObject, @unchecked Sendable {
  public let uuid: UUID; open var metadata: [String: Any]? { nil }
  init(_ uuid: UUID) { self.uuid = uuid }
}

public struct HKStatisticsOptions: OptionSet, Sendable {
  public var rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let separateBySource = Self(rawValue: 1), discreteAverage = Self(rawValue: 2), discreteMin = Self(rawValue: 4), discreteMax = Self(rawValue: 8), cumulativeSum = Self(rawValue: 16), mostRecent = Self(rawValue: 32), duration = Self(rawValue: 64)
}
open class HKStatistics: NSObject, @unchecked Sendable {
  public let quantityType: HKQuantityType, startDate: Date, endDate: Date
  let samples: [HKQuantitySample], options: HKStatisticsOptions
  init(_ type: HKQuantityType, _ start: Date, _ end: Date, _ samples: [HKQuantitySample], _ options: HKStatisticsOptions) {
    quantityType = type; startDate = start; endDate = end; self.samples = samples.sorted { $0.startDate < $1.startDate }; self.options = options
  }
  open var sources: [HKSource]? { options.contains(.separateBySource) ? Array(Set(samples.map(\.source))) : nil }
  private func only(_ source: HKSource) -> HKStatistics { HKStatistics(quantityType, startDate, endDate, samples.filter { $0.source == source }, options) }
  private func reduce(_ option: HKStatisticsOptions, _ body: ([Double]) -> Double) -> HKQuantity? {
    guard options.contains(option), let unit = samples.first?.quantity.unit else { return nil }
    return HKQuantity(unit: unit, doubleValue: body(samples.map { $0.quantity.doubleValue(for: unit) }))
  }
  open func sumQuantity() -> HKQuantity? { reduce(.cumulativeSum) { $0.reduce(0, +) } }
  open func averageQuantity() -> HKQuantity? { reduce(.discreteAverage) { $0.reduce(0, +) / Double($0.count) } }
  open func minimumQuantity() -> HKQuantity? { reduce(.discreteMin) { $0.min()! } }
  open func maximumQuantity() -> HKQuantity? { reduce(.discreteMax) { $0.max()! } }
  open func mostRecentQuantity() -> HKQuantity? { reduce(.mostRecent) { $0.last! } }
  open func mostRecentQuantityDateInterval() -> DateInterval? { options.contains(.mostRecent) ? samples.last.map { DateInterval(start: $0.startDate, end: $0.endDate) } : nil }
  open func duration() -> HKQuantity? { options.contains(.duration) && !samples.isEmpty ? HKQuantity(unit: .second(), doubleValue: samples.reduce(0) { $0 + $1.endDate.timeIntervalSince($1.startDate) }) : nil }
  open func sumQuantity(for source: HKSource) -> HKQuantity? { only(source).sumQuantity() }
  open func averageQuantity(for source: HKSource) -> HKQuantity? { only(source).averageQuantity() }
  open func minimumQuantity(for source: HKSource) -> HKQuantity? { only(source).minimumQuantity() }
  open func maximumQuantity(for source: HKSource) -> HKQuantity? { only(source).maximumQuantity() }
}
