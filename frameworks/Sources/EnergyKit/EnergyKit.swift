// The names of Apple's EnergyKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("EnergyKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct ElectricityGuidance: @unchecked Sendable, Codable {
  public static var sharedService: ElectricityGuidance.Service { ElectricityGuidance.Service() }
  public var values: [ElectricityGuidance.Value] = []
  public var options: Set<ElectricityGuidance.Options> = []
  private var _interval: DateInterval?; public var interval: DateInterval { get { _interval ?? DateInterval() } set { _interval = newValue } }
  public var energyVenueID: UUID = UUID()
  public var guidanceToken: UUID = UUID()
  public var suggestedAction: ElectricityGuidance.SuggestedAction = .reduce
  init() {}
}
extension ElectricityGuidance { open class Service: NSObject, @unchecked Sendable {
  open func guidance(using: ElectricityGuidance.Query, at: UUID) -> some AsyncSequence<ElectricityGuidance, any Error> { AsyncThrowingStream<ElectricityGuidance, any Error> { $0.finish() } }
} }
extension ElectricityGuidance { public struct Value: @unchecked Sendable, Codable {
  private var _interval: DateInterval?; public var interval: DateInterval { get { _interval ?? DateInterval() } set { _interval = newValue } }
  public var rating: Double = 0
  public init(interval: DateInterval, rating: Double) { self.interval = interval; self.rating = rating }
  init() {}
} }
extension ElectricityGuidance { public enum Options: Sendable, CaseIterable, Codable {
  case locationHasRatePlan
  case guidanceIncorporatesRatePlan
} }
extension ElectricityGuidance { public struct Query: @unchecked Sendable, Codable {
  public init(suggestedAction: ElectricityGuidance.SuggestedAction) {  }
  init() {}
} }
extension ElectricityGuidance { public enum SuggestedAction: Sendable, Codable {
  case reduce
  case shift
} }
public struct ElectricVehicleLoadEvent: @unchecked Sendable, Identifiable {
  public var id: UUID = UUID()
  public var timestamp: Date = Date(timeIntervalSince1970: 0)
  private var _session: ElectricVehicleLoadEvent.Session?; public var session: ElectricVehicleLoadEvent.Session { get { _session ?? ElectricVehicleLoadEvent.Session() } set { _session = newValue } }
  public var deviceID: String = ""
  public var deviceName: String = ""
  private var _measurement: ElectricVehicleLoadEvent.ElectricalMeasurement?; public var measurement: ElectricVehicleLoadEvent.ElectricalMeasurement { get { _measurement ?? ElectricVehicleLoadEvent.ElectricalMeasurement() } set { _measurement = newValue } }
  public init(timestamp: Date, measurement: ElectricVehicleLoadEvent.ElectricalMeasurement, session: ElectricVehicleLoadEvent.Session, device: ElectricalLoadDevice) { self.timestamp = timestamp; self.measurement = measurement; self.session = session }
  public init(timestamp: Date, measurement: ElectricVehicleLoadEvent.ElectricalMeasurement, session: ElectricVehicleLoadEvent.Session, deviceID: String) { self.timestamp = timestamp; self.measurement = measurement; self.session = session; self.deviceID = deviceID }
  init() {}
}
extension ElectricVehicleLoadEvent { public struct Session: @unchecked Sendable {
  private var _guidanceState: ElectricVehicleLoadEvent.Session.GuidanceState?; public var guidanceState: ElectricVehicleLoadEvent.Session.GuidanceState { get { _guidanceState ?? ElectricVehicleLoadEvent.Session.GuidanceState() } set { _guidanceState = newValue } }
  public var id: UUID = UUID()
  public var state: ElectricVehicleLoadEvent.Session.State = .active
  public init(id: UUID, state: ElectricVehicleLoadEvent.Session.State, guidanceState: ElectricVehicleLoadEvent.Session.GuidanceState) { self.id = id; self.state = state; self.guidanceState = guidanceState }
  init() {}
} }
extension ElectricVehicleLoadEvent.Session { public struct GuidanceState: @unchecked Sendable {
  public var guidanceToken: UUID = UUID()
  public var wasFollowingGuidance: Bool = false
  public init(wasFollowingGuidance: Bool, guidanceToken: UUID) { self.wasFollowingGuidance = wasFollowingGuidance; self.guidanceToken = guidanceToken }
  init() {}
} }
extension ElectricVehicleLoadEvent.Session { public enum State: Sendable {
  case active
  case begin
  case end
} }
extension ElectricVehicleLoadEvent { public struct ElectricalMeasurement: @unchecked Sendable, Codable {
  public var stateOfCharge: Int = 0
  public var direction: ElectricityFlowDirection = .exported
  private var _power: Measurement<UnitPower>?; public var power: Measurement<UnitPower> { get { _power ?? Measurement(value: 0, unit: .baseUnit()) } set { _power = newValue } }
  private var _energy: Measurement<UnitEnergy>?; public var energy: Measurement<UnitEnergy> { get { _energy ?? Measurement(value: 0, unit: .baseUnit()) } set { _energy = newValue } }
  public var performanceMetrics: ElectricVehicleLoadEvent.ElectricalMeasurement.PerformanceMetrics? = nil
  public init(stateOfCharge: Int, direction: ElectricityFlowDirection, power: Measurement<UnitPower>, energy: Measurement<UnitEnergy>) { self.stateOfCharge = stateOfCharge; self.direction = direction; self.power = power; self.energy = energy }
  public init(stateOfCharge: Int, direction: ElectricityFlowDirection, power: Measurement<UnitPower>, energy: Measurement<UnitEnergy>, performanceMetrics: ElectricVehicleLoadEvent.ElectricalMeasurement.PerformanceMetrics? = nil) { self.stateOfCharge = stateOfCharge; self.direction = direction; self.power = power; self.energy = energy; self.performanceMetrics = performanceMetrics }
  init() {}
} }
extension ElectricVehicleLoadEvent.ElectricalMeasurement { public struct PerformanceMetrics: @unchecked Sendable, Codable {
  public var estimatedRange: Measurement<UnitLength>? = nil
  public var batteryTemperature: Measurement<UnitTemperature>? = nil
  public init(estimatedRange: Measurement<UnitLength>? = nil, batteryTemperature: Measurement<UnitTemperature>? = nil) { self.estimatedRange = estimatedRange; self.batteryTemperature = batteryTemperature }
  init() {}
} }
public struct ElectricVehicleStatusEvent: @unchecked Sendable, Codable, Identifiable {
  public var status: ElectricVehicleStatusEvent.Status = .chargerPluggedIn
  public var stateOfCharge: Int = 0
  private var _energy: Measurement<UnitEnergy>?; public var energy: Measurement<UnitEnergy> { get { _energy ?? Measurement(value: 0, unit: .baseUnit()) } set { _energy = newValue } }
  public var estimatedRange: Measurement<UnitLength>? = nil
  public var chargingTarget: ElectricVehicleStatusEvent.ChargingTarget? = nil
  public var id: UUID = UUID()
  public var timestamp: Date = Date(timeIntervalSince1970: 0)
  public var sessionIdentifier: UUID? = nil
  public var deviceID: String = ""
  public var deviceName: String = ""
  public var venueID: UUID = UUID()
  public init(timestamp: Date, device: ElectricalLoadDevice, venueID: UUID, status: ElectricVehicleStatusEvent.Status, stateOfCharge: Int, energy: Measurement<UnitEnergy>, estimatedRange: Measurement<UnitLength>? = nil, chargingTarget: ElectricVehicleStatusEvent.ChargingTarget? = nil, sessionIdentifier: UUID? = nil) { self.timestamp = timestamp; self.venueID = venueID; self.status = status; self.stateOfCharge = stateOfCharge; self.energy = energy; self.estimatedRange = estimatedRange; self.chargingTarget = chargingTarget; self.sessionIdentifier = sessionIdentifier }
  init() {}
}
extension ElectricVehicleStatusEvent { public enum Status: Sendable, Codable {
  case chargerPluggedIn
  case chargerUnplugged
  case chargingActive(ElectricVehicleChargingReason.ActiveReason)
  case chargingIdle(ElectricVehicleChargingReason.IdleReason)
} }
extension ElectricVehicleStatusEvent { public struct ChargingTarget: @unchecked Sendable, Codable {
  public var stateOfCharge: Int = 0
  public var estimatedCompletionTime: Date = Date(timeIntervalSince1970: 0)
  public var scheduledStartTime: Date = Date(timeIntervalSince1970: 0)
  public var estimatedRangeAtTarget: Measurement<UnitLength>? = nil
  public init(stateOfCharge: Int, estimatedCompletionTime: Date, scheduledStartTime: Date, estimatedRangeAtTarget: Measurement<UnitLength>? = nil) { self.stateOfCharge = stateOfCharge; self.estimatedCompletionTime = estimatedCompletionTime; self.scheduledStartTime = scheduledStartTime; self.estimatedRangeAtTarget = estimatedRangeAtTarget }
  init() {}
} }
public enum ElectricVehicleChargingReason: Sendable {
}
extension ElectricVehicleChargingReason { public enum ActiveReason: Sendable, CaseIterable, Codable {
  case cleanerEnergyAvailable
  case lowerElectricityRatesAvailable
  case userInitiated
  case userResumed
  case scheduledStart
  case scheduledResume
  case demandResponseEnded
  case batteryThermalManagementCompleted
  case batteryHealthManagementCompleted
  case chargerFaultCleared
  case sufficientPowerRestored
  case loadBalancingCompleted
  case unknown
} }
extension ElectricVehicleChargingReason { public enum IdleReason: Sendable, CaseIterable, Codable {
  case targetStateOfChargeReached
  case batteryFull
  case targetAlreadyReached
  case scheduledEnd
  case scheduledPause
  case waitingForCleanerEnergy
  case waitingForLowerElectricityRates
  case userPaused
  case userStopped
  case chargerFault
  case demandResponseActive
  case batteryThermalManagement
  case batteryHealthManagement
  case insufficientPower
  case loadBalancing
  case unknown
} }
public struct ElectricHVACLoadEvent: @unchecked Sendable, Identifiable {
  public var id: UUID = UUID()
  public var timestamp: Date = Date(timeIntervalSince1970: 0)
  private var _session: ElectricHVACLoadEvent.Session?; public var session: ElectricHVACLoadEvent.Session { get { _session ?? ElectricHVACLoadEvent.Session() } set { _session = newValue } }
  public var deviceID: String = ""
  public var deviceName: String = ""
  private var _measurement: ElectricHVACLoadEvent.ElectricalMeasurement?; public var measurement: ElectricHVACLoadEvent.ElectricalMeasurement { get { _measurement ?? ElectricHVACLoadEvent.ElectricalMeasurement() } set { _measurement = newValue } }
  public init(timestamp: Date, measurement: ElectricHVACLoadEvent.ElectricalMeasurement, session: ElectricHVACLoadEvent.Session, device: ElectricalLoadDevice) { self.timestamp = timestamp; self.measurement = measurement; self.session = session }
  public init(timestamp: Date, measurement: ElectricHVACLoadEvent.ElectricalMeasurement, session: ElectricHVACLoadEvent.Session, deviceID: String) { self.timestamp = timestamp; self.measurement = measurement; self.session = session; self.deviceID = deviceID }
  init() {}
}
extension ElectricHVACLoadEvent { public struct Session: @unchecked Sendable {
  public var id: UUID = UUID()
  public var state: ElectricHVACLoadEvent.Session.State = .active
  private var _guidanceState: ElectricHVACLoadEvent.Session.GuidanceState?; public var guidanceState: ElectricHVACLoadEvent.Session.GuidanceState { get { _guidanceState ?? ElectricHVACLoadEvent.Session.GuidanceState() } set { _guidanceState = newValue } }
  public init(id: UUID, state: ElectricHVACLoadEvent.Session.State, guidanceState: ElectricHVACLoadEvent.Session.GuidanceState) { self.id = id; self.state = state; self.guidanceState = guidanceState }
  init() {}
} }
extension ElectricHVACLoadEvent.Session { public enum State: Sendable {
  case active
  case begin
  case end
} }
extension ElectricHVACLoadEvent.Session { public struct GuidanceState: @unchecked Sendable {
  public var guidanceToken: UUID = UUID()
  public var wasFollowingGuidance: Bool = false
  public init(wasFollowingGuidance: Bool, guidanceToken: UUID) { self.wasFollowingGuidance = wasFollowingGuidance; self.guidanceToken = guidanceToken }
  init() {}
} }
extension ElectricHVACLoadEvent { public struct ElectricalMeasurement: @unchecked Sendable, Codable {
  public var stage: Int = 0
  public init(stage: Int) { self.stage = stage }
  init() {}
} }
public struct ElectricalLoadDevice: @unchecked Sendable, Codable {
  public var id: String = ""
  public var name: String = ""
  public var type: ElectricalLoadDevice.DeviceType = .hvac
  public init(id: String, name: String, type: ElectricalLoadDevice.DeviceType) { self.id = id; self.name = name; self.type = type }
  init() {}
}
extension ElectricalLoadDevice { public enum DeviceType: String, Sendable, Codable {
  case hvac
  case electricVehicle
} }
public protocol ElectricalLoadEventProtocol {
}
public struct EnergyVenue: @unchecked Sendable, Codable, Identifiable {
  public var id: UUID = UUID()
  public var name: String = ""
  init() {}
  public static func venue(for a: UUID) async throws -> EnergyVenue { throw _unavailable() }
  public static func venue(matchingHomeUniqueIdentifier: UUID) async throws -> EnergyVenue { throw _unavailable() }
  public func submitEvents<Event>(_ a: [Event]) async throws { throw _unavailable() }
  public static func venues() async throws -> [EnergyVenue] { throw _unavailable() }
}
open class ElectricityInsightService: NSObject, @unchecked Sendable {
  public static let shared: ElectricityInsightService = ElectricityInsightService()
  open func energyInsights(forDeviceID: String, using: ElectricityInsightQuery, atVenue: UUID) async throws -> AsyncStream<ElectricityInsightRecord<Measurement<UnitEnergy>>> { throw _unavailable() }
  open func runtimeInsights(forDeviceID: String, using: ElectricityInsightQuery, atVenue: UUID) async throws -> AsyncStream<ElectricityInsightRecord<Duration>> { throw _unavailable() }
}
public struct ElectricityInsightQuery: @unchecked Sendable, Codable {
  public var options: ElectricityInsightQuery.Options = []
  public var granularity: ElectricityInsightQuery.Granularity = .daily
  public var flowDirection: ElectricityFlowDirection = .exported
  private var _range: DateInterval?; public var range: DateInterval { get { _range ?? DateInterval() } set { _range = newValue } }
  public init(options: ElectricityInsightQuery.Options = [], range: DateInterval, granularity: ElectricityInsightQuery.Granularity, flowDirection: ElectricityFlowDirection) { self.options = options; self.range = range; self.granularity = granularity; self.flowDirection = flowDirection }
  init() {}
}
extension ElectricityInsightQuery { public struct Options: OptionSet, @unchecked Sendable, Codable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let cleanliness = Options(rawValue: 1 << 0)
  public static let tariff = Options(rawValue: 1 << 1)
} }
extension ElectricityInsightQuery { public enum Granularity: Sendable, Codable {
  case daily
  case hourly
  case monthly
  case weekly
  case yearly
} }
public struct ElectricityInsightRecord<Measure: Sendable>: @unchecked Sendable {
  public var dataByGridCleanliness: ElectricityInsightRecord<Measure>.GridCleanliness? = nil
  public var dataByTariffPeak: ElectricityInsightRecord<Measure>.TariffPeak? = nil
  public var totalRuntime: Duration? = nil
  private var _range: DateInterval?; public var range: DateInterval { get { _range ?? DateInterval() } set { _range = newValue } }
  public var totalEnergy: Measurement<UnitEnergy>? = nil
  init() {}
}
extension ElectricityInsightRecord { public struct GridCleanliness: @unchecked Sendable {
  public var cleaner: Measure? = nil
  public var lessClean: Measure? = nil
  public var avoid: Measure? = nil
  public var unknown: Measure? = nil
  public init(cleaner: Measure? = nil, lessClean: Measure? = nil, avoid: Measure? = nil, unknown: Measure? = nil) { self.cleaner = cleaner; self.lessClean = lessClean; self.avoid = avoid; self.unknown = unknown }
  init() {}
} }
extension ElectricityInsightRecord { public struct TariffPeak: @unchecked Sendable {
  public var criticalPeak: Measure? = nil
  public var offPeak: Measure? = nil
  public var onPeak: Measure? = nil
  public var partialPeak: Measure? = nil
  public var superOffPeak: Measure? = nil
  public var unknown: Measure? = nil
  public init(superOffPeak: Measure? = nil, offPeak: Measure? = nil, partialPeak: Measure? = nil, onPeak: Measure? = nil, criticalPeak: Measure? = nil, unknown: Measure? = nil) { self.superOffPeak = superOffPeak; self.offPeak = offPeak; self.partialPeak = partialPeak; self.onPeak = onPeak; self.criticalPeak = criticalPeak; self.unknown = unknown }
  init() {}
} }
public protocol ElectricityInsightMeasure {
}
public enum ElectricityFlowDirection: Sendable, Codable {
  case exported
  case imported
}
public enum EnergyKitError: Swift.Error, Sendable, LocalizedError {
  case guidanceUnavailable
  case inProgress
  case invalidLoadEvent
  case permissionDenied
  case serviceUnavailable
  case venueUnavailable
  case locationServicesDenied
  case rateLimitExceeded
  case unsupportedRegion
  public var errorDescription: String? { nil }
  public var failureReason: String? { nil }
  public var helpAnchor: String? { nil }
  public var recoverySuggestion: String? { nil }
}
