import Foundation
import FoundationAdditions

public struct HKError: Error, CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable {
    case unknownError = 0, errorHealthDataUnavailable, errorHealthDataRestricted, errorInvalidArgument, errorAuthorizationDenied, errorAuthorizationNotDetermined, errorDatabaseInaccessible, errorUserCanceled, errorAnotherWorkoutSessionStarted, errorUserExitedWorkoutSession, errorRequiredAuthorizationDenied, errorNoData
  }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { "com.apple.healthkit" }
  public var errorCode: Int { code.rawValue }
  public static var errorHealthDataUnavailable: Code { .errorHealthDataUnavailable }
  public static var errorInvalidArgument: Code { .errorInvalidArgument }
  public static var errorAuthorizationDenied: Code { .errorAuthorizationDenied }
  public static var errorAuthorizationNotDetermined: Code { .errorAuthorizationNotDetermined }
  public static var errorDatabaseInaccessible: Code { .errorDatabaseInaccessible }
  public static var errorNoData: Code { .errorNoData }
}
public func ~= (code: HKError.Code, error: any Error) -> Bool { (error as? HKError)?.code == code }
public let HKErrorDomain = "com.apple.healthkit"
public enum HKAuthorizationStatus: Int, Sendable { case notDetermined, sharingDenied, sharingAuthorized }
public enum HKAuthorizationRequestStatus: Int, Sendable { case unknown, shouldRequest, unnecessary }
public enum HKUpdateFrequency: Int, Sendable { case immediate = 1, hourly, daily, weekly }

/// What one app's store holds, kept in Library/Health/store.json of the app's own folder.
final class Database: @unchecked Sendable {
  static let shared = Database()
  let queue = DispatchQueue(label: "HealthKit"), lock = NSRecursiveLock()
  private(set) var samples: [(number: Int, sample: HKSample)] = [], deleted: [(number: Int, type: HKSampleType, id: UUID)] = [], share: [String: Bool] = [:], read: Set<String> = [], last = 0
  var watchers: [ObjectIdentifier: (HKQuery, Set<HKSampleType>, () -> Void)] = [:]
  private let file: URL

  struct Saved: Codable {
    struct Amount: Codable { var value: Double, unit: String }
    struct Event: Codable { var type: Int, start: Date, end: Date }
    struct Sample: Codable {
      var number: Int, id: UUID, type: String, start: Date, end: Date, metadata: Data?, source: [String]; var amount: Amount?, value: Int?
      var activity: UInt?, duration: Double?, energy: Amount?, distance: Amount?, flights: Amount?, strokes: Amount?, events: [Event]?, parts: [Sample]?, device: [String?]?, rows: [[Double]]?, kept: Data?, sections: [Section]?
    }
    struct Section: Codable { var id: UUID, activity: UInt, place: Int, start: Date, end: Date? }
    struct Gone: Codable { var number: Int, type: String, id: UUID }
    var last = 0, samples: [Sample] = [], deleted: [Gone] = [], share: [String: Bool] = [:], read: Set<String> = []
  }
  init() {
    file = URL.libraryDirectory.appending(path: "Health/store.json")
    guard let data = try? Data(contentsOf: file), let saved = try? JSONDecoder().decode(Saved.self, from: data) else { return }
    last = saved.last; share = saved.share; read = saved.read
    samples = saved.samples.compactMap { s in Self.sample(s).map { (s.number, $0) } }
    deleted = saved.deleted.map { ($0.number, .stored($0.type), $0.id) }
  }
  private static func amount(_ quantity: HKQuantity?) -> Saved.Amount? { quantity.map { .init(value: $0.value, unit: $0.unit.unitString.replacingOccurrences(of: "·", with: "*")) } }
  private static func quantity(_ amount: Saved.Amount?) -> HKQuantity? { amount.map { HKQuantity(unit: HKUnit(from: $0.unit), doubleValue: $0.value) } }
  private static func saved(_ number: Int, _ sample: HKSample) -> Saved.Sample {
    let metadata = sample.metadata.flatMap { try? PropertyListSerialization.data(fromPropertyList: $0.mapValues { ($0 as? HKQuantity).map { q in ["HKQuantity": q.value, "unit": q.unit.unitString] as [String: Any] } ?? $0 }, format: .binary, options: 0) }
    let source = sample.sourceRevision
    var out = Saved.Sample(number: number, id: sample.uuid, type: sample.sampleType.identifier, start: sample.startDate, end: sample.endDate, metadata: metadata, source: [source.source.name, source.source.bundleIdentifier] + (source.version.map { [$0] } ?? []))
    out.amount = amount((sample as? HKQuantitySample)?.quantity); out.value = (sample as? HKCategorySample)?.value
    out.device = sample.device.map { [$0.name, $0.manufacturer, $0.model, $0.hardwareVersion, $0.firmwareVersion, $0.softwareVersion, $0.localIdentifier, $0.udiDeviceIdentifier] }
    if let workout = sample as? HKWorkout {
      out.activity = workout.workoutActivityType.rawValue; out.duration = workout.duration; out.energy = amount(workout.totalEnergyBurned); out.distance = amount(workout.totalDistance); out.flights = amount(workout.flights); out.strokes = amount(workout.strokes)
      out.events = workout.workoutEvents?.map { .init(type: $0.type.rawValue, start: $0.dateInterval.start, end: $0.dateInterval.end) }
    }
    out.parts = (sample as? HKCorrelation)?.objects.map { saved(0, $0) }
    out.rows = (sample as? HKSeriesSample)?.rows; out.kept = (sample as? any Kept)?.kept
    if let parts = (sample as? HKWorkout)?.parts, !parts.isEmpty { out.sections = parts.map { .init(id: $0.uuid, activity: $0.workoutConfiguration.activityType.rawValue, place: $0.workoutConfiguration.locationType.rawValue, start: $0.startDate, end: $0.endDate) } }
    return out
  }
  /// nil for a sample that can't be read any more.
  private static func sample(_ s: Saved.Sample) -> HKSample? {
    let plain = s.metadata.flatMap { try? PropertyListSerialization.propertyList(from: $0, format: nil) as? [String: Any] }
    let metadata = plain?.mapValues { value -> Any in
      guard let parts = value as? [String: Any], let number = parts["HKQuantity"] as? Double, let unit = parts["unit"] as? String else { return value }
      return HKQuantity(unit: HKUnit(from: unit.replacingOccurrences(of: "·", with: "*")), doubleValue: number)
    }
    let d = s.device, device = d.map { HKDevice(name: $0[0], manufacturer: $0[1], model: $0[2], hardwareVersion: $0[3], firmwareVersion: $0[4], softwareVersion: $0[5], localIdentifier: $0[6], udiDeviceIdentifier: $0[7]) }
    let type = HKSampleType.stored(s.type), result: HKSample
    switch type {
    case let type as HKQuantityType: result = HKQuantitySample(type: type, quantity: quantity(s.amount)!, start: s.start, end: s.end, device: device, metadata: metadata)
    case let type as HKCategoryType: result = HKCategorySample(type: type, value: s.value ?? 0, start: s.start, end: s.end, device: device, metadata: metadata)
    case let type as HKCorrelationType: result = HKCorrelation(type: type, start: s.start, end: s.end, objects: Set((s.parts ?? []).compactMap(sample)), device: device, metadata: metadata)
    case let type as HKSeriesType:
      result = type == .workoutRoute() ? HKWorkoutRoute(type, s.start, s.end, s.rows ?? [], device, metadata) : HKHeartbeatSeriesSample(type, s.start, s.end, s.rows ?? [], device, metadata)
    case _ where !(type is HKWorkoutType):
      guard let kind = keptClasses[type.identifier], let kept = s.kept, let made = kind.read(kept, Frame(type: type, start: s.start, end: s.end, device: device, metadata: metadata)) else { return nil }
      result = made
    default:
      let events = s.events?.map { HKWorkoutEvent(type: .init(rawValue: $0.type) ?? .marker, dateInterval: DateInterval(start: $0.start, end: $0.end), metadata: nil) }
      result = HKWorkout(.init(rawValue: s.activity ?? 3000) ?? .other, s.start, s.end, duration: s.duration, energy: quantity(s.energy), distance: quantity(s.distance), events: events, device: device, metadata: metadata)
      (result as? HKWorkout)?.flights = quantity(s.flights); (result as? HKWorkout)?.strokes = quantity(s.strokes)
      (result as? HKWorkout)?.parts = (s.sections ?? []).map { one in
        let c = HKWorkoutConfiguration(); c.activityType = .init(rawValue: one.activity) ?? .other; c.locationType = .init(rawValue: one.place) ?? .unknown
        let part = HKWorkoutActivity(workoutConfiguration: c, start: one.start, end: one.end); part.uuid = one.id; return part
      }
    }
    result.uuid = s.id; result.sourceRevision = HKSourceRevision(source: HKSource(name: s.source[0], bundleIdentifier: s.source[1]), version: s.source.count > 2 ? s.source[2] : nil)
    return result
  }
  private func write() throws {
    var saved = Saved(); saved.last = last; saved.share = share; saved.read = read
    saved.samples = samples.map { Self.saved($0.number, $0.sample) }; saved.deleted = deleted.map { .init(number: $0.number, type: $0.type.identifier, id: $0.id) }
    try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    do { try JSONEncoder().encode(saved).write(to: file, options: .atomic) } catch { throw HKError(.errorDatabaseInaccessible) }
  }
  private func changed(_ types: Set<HKSampleType>) { for (query, wanted, run) in watchers.values where !wanted.isDisjoint(with: types) { let news = wanted.intersection(types); queue.async { query.news.formUnion(news); run() } } }

  /// Asks once for what wasn't asked for before. The question allows or refuses all of it, where iOS has a switch for each type.
  func ask(share types: Set<HKSampleType>, read others: Set<HKObjectType>, _ done: @escaping @Sendable ((any Error)?) -> Void) {
    let new = lock.withLock { types.contains { share[$0.identifier] == nil } || others.contains { !read.contains($0.identifier) } }
    let answer: @Sendable (Bool) -> Void = { allowed in self.queue.async { do { try self.allow(share: types, read: others, allowed); done(nil) } catch { done(error) } } }
    switch ProcessInfo.processInfo.environment["SIM_HEALTH"] {
    case "deny": answer(false)
    case nil where new && !(types.isEmpty && others.isEmpty):
      simulatorAsk(forAccessTo: "health", purposes: types.isEmpty ? ["NSHealthShareUsageDescription"] : ["NSHealthUpdateUsageDescription", "NSHealthShareUsageDescription"], title: "“\(simulatorAppName)” would like to access\(types.isEmpty ? "" : " and update") your Health data", answer: answer)
    default: answer(true)
    }
  }
  func allow(share types: Set<HKSampleType>, read others: Set<HKObjectType>, _ allowed: Bool) throws {
    try lock.withLock { for type in types where share[type.identifier] == nil { share[type.identifier] = allowed }; read.formUnion(others.map(\.identifier)); try write() }
  }
  func check(_ type: HKSampleType) throws {
    if type is HKCorrelationType { return }  // only its parts need permission
    guard let allowed = lock.withLock({ share[type.identifier] }) else { throw HKError(.errorAuthorizationNotDetermined) }
    if !allowed { throw HKError(.errorAuthorizationDenied) }
  }
  func save(_ new: [HKSample]) throws {
    let all = new + new.flatMap { ($0 as? HKCorrelation).map { Array($0.objects) } ?? [] }
    for sample in all { try check(sample.sampleType) }
    try lock.withLock {
      for sample in all {
        // A sample with the sync identifier of an older one replaces it, if its version is higher.
        if let id = sample.metadata?[HKMetadataKeySyncIdentifier] as? String, let old = samples.first(where: { $0.sample.sampleType == sample.sampleType && $0.sample.metadata?[HKMetadataKeySyncIdentifier] as? String == id })?.sample {
          func version(_ s: HKSample) -> Double { (s.metadata?[HKMetadataKeySyncVersion] as? NSNumber)?.doubleValue ?? 0 }
          if version(sample) <= version(old) { continue }
          remove([old.uuid])
        }
        if samples.contains(where: { $0.sample.uuid == sample.uuid }) { throw HKError(.errorInvalidArgument) }
        last += 1; samples.append((last, sample))
      }
      try write(); changed(Set(all.map(\.sampleType)))
    }
  }
  private func remove(_ ids: Set<UUID>) {
    for (_, sample) in samples where ids.contains(sample.uuid) { last += 1; deleted.append((last, sample.sampleType, sample.uuid)) }
    samples.removeAll { ids.contains($0.sample.uuid) }
  }
  func delete(_ objects: [HKSample]) throws {
    for object in objects { try check(object.sampleType) }
    try lock.withLock {
      let ids = Set(objects.map(\.uuid)); guard samples.contains(where: { ids.contains($0.sample.uuid) }) else { throw HKError(.errorInvalidArgument) }
      remove(ids); try write(); changed(Set(objects.map(\.sampleType)))
    }
  }
  /// An app isn't told that reading was denied. It finds only what it wrote itself, and all samples here are its own.
  func find(_ type: HKSampleType, _ predicate: NSPredicate?, after: Int = 0) throws -> [HKSample] {
    try lock.withLock {
      guard read.contains(type.identifier) || share[type.identifier] != nil || type is HKCorrelationType else { throw HKError(.errorAuthorizationNotDetermined) }
      return samples.filter { $0.number > after && $0.sample.sampleType == type && predicate?.evaluate(with: $0.sample) ?? true }.map(\.sample)
    }
  }
}

open class HKHealthStore: NSObject, @unchecked Sendable {
  open class func isHealthDataAvailable() -> Bool { true }
  open func supportsHealthRecords() -> Bool { false }
  open func earliestPermittedSampleDate() -> Date { Date(timeIntervalSince1970: 0) }
  private var database: Database { .shared }
  /// Says whether the app may write. Whether it may read stays hidden, as in Apple's.
  /// iOS 27. Nobody can limit here how far back an app may read, so no type has such a date.
  open func earliestAuthorizedSampleDate(for types: Set<HKObjectType>) async throws -> [HKObjectType: Date] { [:] }
  open func authorizationStatus(for type: HKObjectType) -> HKAuthorizationStatus {
    switch database.lock.withLock({ database.share[type.identifier] }) { case nil: .notDetermined; case true?: .sharingAuthorized; case false?: .sharingDenied }
  }
  private func run(_ completion: @escaping @Sendable (Bool, (any Error)?) -> Void, _ body: @escaping @Sendable () throws -> Void) {
    database.queue.async { do { try body(); completion(true, nil) } catch { completion(false, error) } }
  }
  @preconcurrency open func requestAuthorization(toShare share: Set<HKSampleType>?, read: Set<HKObjectType>?, completion: @escaping @Sendable (Bool, (any Error)?) -> Void) {
    database.ask(share: share ?? [], read: read ?? []) { completion($0 == nil, $0) }
  }
  open func requestAuthorization(toShare share: Set<HKSampleType>, read: Set<HKObjectType>) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in database.ask(share: share, read: read) { if let error = $0 { done.resume(throwing: error) } else { done.resume() } } }
  }
  @preconcurrency open func getRequestStatusForAuthorization(toShare share: Set<HKSampleType>, read: Set<HKObjectType>, completion: @escaping @Sendable (HKAuthorizationRequestStatus, (any Error)?) -> Void) {
    let known = database.lock.withLock { share.allSatisfy { database.share[$0.identifier] != nil } && read.allSatisfy { database.read.contains($0.identifier) } }
    database.queue.async { completion(known ? .unnecessary : .shouldRequest, nil) }
  }
  open func statusForAuthorizationRequest(toShare share: Set<HKSampleType>, read: Set<HKObjectType>) async throws -> HKAuthorizationRequestStatus {
    try await withCheckedThrowingContinuation { done in getRequestStatusForAuthorization(toShare: share, read: read) { status, error in if let error { done.resume(throwing: error) } else { done.resume(returning: status) } } }
  }
  @preconcurrency open func save(_ object: HKObject, withCompletion completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { save([object], withCompletion: completion) }
  @preconcurrency open func save(_ objects: [HKObject], withCompletion completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { run(completion) { try Database.shared.save(objects.compactMap { $0 as? HKSample }) } }
  open func save(_ object: HKObject) async throws { try database.save([object].compactMap { $0 as? HKSample }) }
  open func save(_ objects: [HKObject]) async throws { try database.save(objects.compactMap { $0 as? HKSample }) }
  @preconcurrency open func delete(_ object: HKObject, withCompletion completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { delete([object], withCompletion: completion) }
  @preconcurrency open func delete(_ objects: [HKObject], withCompletion completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { run(completion) { try Database.shared.delete(objects.compactMap { $0 as? HKSample }) } }
  open func delete(_ object: HKObject) async throws { try database.delete([object].compactMap { $0 as? HKSample }) }
  open func delete(_ objects: [HKObject]) async throws { try database.delete(objects.compactMap { $0 as? HKSample }) }
  private func matching(_ type: HKObjectType, _ predicate: NSPredicate) throws -> [HKSample] { guard let type = type as? HKSampleType else { throw HKError(.errorInvalidArgument) }; return try database.find(type, predicate) }
  @preconcurrency open func deleteObjects(of type: HKObjectType, predicate: NSPredicate, withCompletion completion: @escaping @Sendable (Bool, Int, (any Error)?) -> Void) {
    nonisolated(unsafe) let predicate = predicate
    database.queue.async { [self] in do { let found = try matching(type, predicate); if !found.isEmpty { try Database.shared.delete(found) }; completion(true, found.count, nil) } catch { completion(false, 0, error) } }
  }
  @discardableResult open func deleteObjects(of type: HKObjectType, predicate: NSPredicate) async throws -> Int { let found = try matching(type, predicate); if !found.isEmpty { try database.delete(found) }; return found.count }
  open func execute(_ query: HKQuery) { query.start() }
  open func stop(_ query: HKQuery) { database.lock.withLock { _ = database.watchers.removeValue(forKey: ObjectIdentifier(query)) } }
  /// Nothing wakes an app in the background.
  @preconcurrency open func enableBackgroundDelivery(for type: HKObjectType, frequency: HKUpdateFrequency, withCompletion completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { run(completion) {} }
  open func enableBackgroundDelivery(for type: HKObjectType, frequency: HKUpdateFrequency) async throws {}
  @preconcurrency open func disableBackgroundDelivery(for type: HKObjectType, withCompletion completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { run(completion) {} }
  @preconcurrency open func disableAllBackgroundDelivery(completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { run(completion) {} }
  /// The unit that people in the device's region use.
  @preconcurrency open func preferredUnits(for types: Set<HKQuantityType>, completion: @escaping @Sendable ([HKQuantityType: HKUnit], (any Error)?) -> Void) { let units = Self.units(types); database.queue.async { completion(units, nil) } }
  open func preferredUnits(for types: Set<HKQuantityType>) async throws -> [HKQuantityType: HKUnit] { Self.units(types) }
  private static func units(_ types: Set<HKQuantityType>) -> [HKQuantityType: HKUnit] {
    let us = Locale.current.measurementSystem == .us
    return Dictionary(uniqueKeysWithValues: types.map { type in
      let unit: HKUnit = switch type.short {
      case "BodyMass", "LeanBodyMass": us ? .pound() : .gramUnit(with: .kilo)
      case "Height": us ? .foot() : .meterUnit(with: .centi)
      case "HeartRate", "RestingHeartRate", "WalkingHeartRateAverage", "RespiratoryRate": HKUnit(from: "count/min")
      case "HeartRateVariabilitySDNN": .secondUnit(with: .milli)
      case "BodyTemperature", "BasalBodyTemperature": us ? .degreeFahrenheit() : .degreeCelsius()
      case "BloodPressureSystolic", "BloodPressureDiastolic": .millimeterOfMercury()
      case "BodyFatPercentage", "OxygenSaturation": .percent()
      case "BloodGlucose": HKUnit(from: "mg/dL")
      case "DietaryWater": us ? .fluidOunceUS() : .literUnit(with: .milli)
      case let name where name.hasPrefix("Distance"): us ? .mile() : .meterUnit(with: .kilo)
      case let name where name.hasSuffix("EnergyBurned") || name == "DietaryEnergyConsumed": .kilocalorie()
      case let name where name.hasSuffix("Time"): .minute()
      case let name where name.hasPrefix("Dietary"): .gram()
      default: type.canonical ?? .count()
      }
      return (type, unit)
    })
  }
}
