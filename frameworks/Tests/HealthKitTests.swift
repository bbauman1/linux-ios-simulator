import Accounts
import CFNetwork
import GameController
import HealthKit

final class Seen: @unchecked Sendable { let lock = NSLock(); var counts: [Int] = [], gone = 0, calls = 0; func add(_ body: (Seen) -> Void) { lock.withLock { body(self) } } }
@main @MainActor struct Tests {
  static func fails(_ code: HKError.Code, _ what: String, _ body: () async throws -> Void) async { do { try await body(); check(false, what) } catch { same((error as? HKError)?.code, code, what) } }
  static func near(_ a: Double?, _ b: Double, _ what: String, line: Int = #line) { check(a.map { abs($0 - b) < 1e-6 * max(1, abs(b)) } ?? false, "\(what): got \(a as Any), expected \(b)", line: line) }
  @MainActor static func wait(_ body: () -> Bool) async { for _ in 0..<200 where !body() { try? await Task.sleep(for: .milliseconds(10)) } }

  static func main() async throws {
    // Units
    near(HKQuantity(unit: .pound(), doubleValue: 150).doubleValue(for: .gramUnit(with: .kilo)), 68.0388555, "pounds")
    near(HKQuantity(unit: .degreeFahrenheit(), doubleValue: 98.6).doubleValue(for: .degreeCelsius()), 37, "degrees")
    near(HKQuantity(unit: HKUnit(from: "1/s"), doubleValue: 1).doubleValue(for: HKUnit(from: "1/min")), 60, "one over a time"); check(HKUnit(from: "1").isNull(), "no unit")
    let perMinute = HKUnit(from: "count/min"); same(perMinute, HKUnit.count().unitDivided(by: .minute()), "per minute")
    near(HKQuantity(unit: perMinute, doubleValue: 90).doubleValue(for: HKUnit(from: "count/s")), 1.5, "heart beats"); near(HKQuantity(unit: .hertz(), doubleValue: 1).doubleValue(for: perMinute), 60, "hertz")
    near(HKQuantity(unit: HKUnit(from: "mL/(kg*min)"), doubleValue: 42).doubleValue(for: HKUnit(from: "L/(kg*min)")), 0.042, "oxygen")
    near(HKQuantity(unit: .moleUnit(with: .milli, molarMass: HKUnitMolarMassBloodGlucose).unitDivided(by: .liter()), doubleValue: 5.5).doubleValue(for: HKUnit(from: "mg/dL")), 99.0857, "glucose")
    near(HKQuantity(unit: .kilocalorie(), doubleValue: 1).doubleValue(for: .joule()), 4184, "calories"); near(HKQuantity(unit: HKUnit(from: "m/s^2"), doubleValue: 1).doubleValue(for: HKUnit(from: "cm/s^2")), 100, "powers")
    check(!HKQuantity(unit: .meter(), doubleValue: 1).is(compatibleWith: .gram()), "not a weight"); same(HKQuantity(unit: .mile(), doubleValue: 1).compare(HKQuantity(unit: .meterUnit(with: .kilo), doubleValue: 1)), .orderedDescending, "longer")

    if ProcessInfo.processInfo.environment["LATER"] != nil {
      let store = HKHealthStore(); same(store.authorizationStatus(for: HKQuantityType(.stepCount)), .sharingAuthorized, "still allowed")
      let run = try await HKSampleQueryDescriptor(predicates: [.workout()], sortDescriptors: []).result(for: store).first; same(run?.duration, 2700, "its time"); same(run?.workoutActivityType, .running, "its kind"); same(run?.workoutEvents?.map(\.type), [.pause, .resume], "its events"); same(run?.device?.name, "iPhone", "its device"); near(run?.totalDistance?.doubleValue(for: .mile()), 3, "its distance")
      let night = try await HKSampleQueryDescriptor(predicates: [.categorySample(type: HKCategoryType(.sleepAnalysis), predicate: HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeyWasUserEntered))], sortDescriptors: []).result(for: store).first; same(night?.value, 5, "sleep"); same(night?.metadata?[HKMetadataKeyWasUserEntered] as? Bool, true, "metadata")
      finish("  a later run")
    }

    // Permission
    let store = HKHealthStore(), steps = HKQuantityType(.stepCount), heart = HKQuantityType.quantityType(forIdentifier: .heartRate)!, sleep = HKCategoryType(.sleepAnalysis), energy = HKQuantityType(.activeEnergyBurned)
    let days = Calendar.current, day = days.startOfDay(for: Date(timeIntervalSince1970: 1_780_000_000))
    func at(_ d: Int, _ hour: Double) -> Date { days.date(byAdding: .day, value: d, to: day)!.addingTimeInterval(hour * 3600) }
    func walk(_ d: Int, _ hour: Double, _ count: Double, _ length: Double = 0.5, _ more: [String: Any]? = nil) -> HKQuantitySample { HKQuantitySample(type: steps, quantity: HKQuantity(unit: .count(), doubleValue: count), start: at(d, hour), end: at(d, hour + length), metadata: more) }
    same(store.authorizationStatus(for: steps), .notDetermined, "not asked"); await fails(.errorAuthorizationNotDetermined, "saving") { try await store.save(walk(0, 9, 10)) }
    await fails(.errorAuthorizationNotDetermined, "reading") { _ = try await HKSampleQueryDescriptor(predicates: [.quantitySample(type: steps)], sortDescriptors: []).result(for: store) }
    let all: Set<HKSampleType> = [steps, heart, sleep, energy, HKObjectType.workoutType(), HKQuantityType(.distanceWalkingRunning)]
    same(try await store.statusForAuthorizationRequest(toShare: all, read: [steps]), .shouldRequest, "should ask"); try await store.requestAuthorization(toShare: all, read: [steps, sleep])
    same(store.authorizationStatus(for: steps), .sharingAuthorized, "allowed"); same(try await store.statusForAuthorizationRequest(toShare: all, read: [steps]), .unnecessary, "asked")
    same(steps, HKObjectType.quantityType(forIdentifier: .stepCount), "same type"); same(steps.aggregationStyle, .cumulative, "a sum"); same(heart.aggregationStyle, .discreteTemporallyWeighted, "measured")

    // An observer sees each change.
    let seen = Seen(), observer = HKObserverQuery(sampleType: steps, predicate: nil) { _, done, _ in seen.add { $0.calls += 1 }; done() }
    store.execute(observer); await wait { seen.lock.withLock { seen.calls == 1 } }
    let anchored = HKAnchoredObjectQuery(type: steps, predicate: nil, anchor: nil, limit: HKObjectQueryNoLimit) { _, new, gone, _, _ in seen.add { $0.counts.append(new?.count ?? -1); $0.gone += gone?.count ?? 0 } }
    anchored.updateHandler = { _, new, gone, _, _ in seen.add { $0.counts.append(new?.count ?? -1); $0.gone += gone?.count ?? 0 } }; store.execute(anchored); await wait { seen.lock.withLock { seen.counts.count == 1 } }
    let morning = walk(0, 9, 1000); try await store.save([morning, walk(0, 15, 500)]); try await store.save([walk(1, 10, 700), walk(3, 23.5, 600, 1)])
    await wait { seen.lock.withLock { seen.counts.reduce(0, +) == 4 } }; same(seen.lock.withLock { seen.counts.reduce(0, +) }, 4, "all arrive once"); await wait { seen.lock.withLock { seen.calls >= 3 } }; check(seen.lock.withLock { seen.calls >= 3 }, "told each time")

    // Queries
    func find(_ predicate: NSPredicate?, _ limit: Int? = nil, _ order: SortOrder = .forward) async throws -> [Double] {
      try await HKSampleQueryDescriptor(predicates: [.quantitySample(type: steps, predicate: predicate)], sortDescriptors: [SortDescriptor(\.startDate, order: order)], limit: limit).result(for: store).map { $0.quantity.doubleValue(for: .count()) }
    }
    same(try await find(nil), [1000, 500, 700, 600], "all"); same(try await find(nil, 1, .reverse), [600], "the last"); same(try await find(HKQuery.predicateForSamples(withStart: at(0, 0), end: at(1, 0))), [1000, 500], "a day")
    same(try await find(HKQuery.predicateForSamples(withStart: at(4, 0), end: nil)), [600], "overlaps"); same(try await find(HKQuery.predicateForSamples(withStart: at(4, 0), end: nil, options: .strictStartDate)), [], "starts before")
    same(try await find(HKQuery.predicateForQuantitySamples(with: .greaterThan, quantity: HKQuantity(unit: .count(), doubleValue: 650))), [1000, 700], "more than")
    same(try await find(NSCompoundPredicate(andPredicateWithSubpredicates: [HKQuery.predicateForSamples(withStart: at(0, 0), end: at(1, 0)), HKQuery.predicateForObject(with: morning.uuid)])), [1000], "both")
    let old: [Double] = await withCheckedContinuation { done in
      store.execute(HKSampleQuery(sampleType: steps, predicate: nil, limit: 2, sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]) { _, found, _ in done.resume(returning: (found as? [HKQuantitySample] ?? []).map { $0.quantity.doubleValue(for: .count()) }) })
    }
    same(old, [600, 700], "with a handler")

    // Statistics
    let total = try await HKStatisticsQueryDescriptor(predicate: .quantitySample(type: steps), options: .cumulativeSum).result(for: store); near(total?.sumQuantity()?.doubleValue(for: .count()), 2800, "sum"); check(total?.averageQuantity() == nil, "not asked for")
    let byDay = try await HKStatisticsCollectionQueryDescriptor(predicate: .quantitySample(type: steps), options: .cumulativeSum, anchorDate: at(-7, 0), intervalComponents: DateComponents(day: 1)).result(for: store)
    var sums: [Double] = []; byDay.enumerateStatistics(from: at(0, 0), to: at(4, 0)) { one, _ in sums.append(one.sumQuantity()?.doubleValue(for: .count()) ?? 0) }
    same(sums, [1500, 700, 0, 300, 300], "by day, and one shared by two days"); near(byDay.statistics(for: at(1, 12))?.sumQuantity()?.doubleValue(for: .count()), 700, "one day"); check(byDay.statistics(for: at(2, 12)) == nil, "empty day")
    for (hour, rate) in [(8.0, 60.0), (9, 90), (10, 120)] { try await store.save(HKQuantitySample(type: heart, quantity: HKQuantity(unit: perMinute, doubleValue: rate), start: at(0, hour), end: at(0, hour))) }
    let beats = try await HKStatisticsQueryDescriptor(predicate: .quantitySample(type: heart), options: [.discreteAverage, .discreteMin, .discreteMax, .mostRecent]).result(for: store)
    same([beats?.averageQuantity(), beats?.minimumQuantity(), beats?.maximumQuantity(), beats?.mostRecentQuantity()].map { $0?.doubleValue(for: perMinute) }, [90, 60, 120, 120], "heart")

    // Sleep, replacing by sync identifier, deleting
    let night = HKCategorySample(type: sleep, value: HKCategoryValueSleepAnalysis.asleepREM.rawValue, start: at(0, 1), end: at(0, 6), metadata: [HKMetadataKeyWasUserEntered: true]); try await store.save([night, HKCategorySample(type: sleep, value: 0, start: at(0, 0), end: at(0, 7))])
    let asleep = try await HKSampleQueryDescriptor(predicates: [.categorySample(type: sleep, predicate: HKCategoryValueSleepAnalysis.predicateForSamples(equalTo: HKCategoryValueSleepAnalysis.allAsleepValues))], sortDescriptors: []).result(for: store); same(asleep, [night], "asleep")
    try await store.save(walk(5, 1, 10, 0.5, [HKMetadataKeySyncIdentifier: "a", HKMetadataKeySyncVersion: 1])); try await store.save(walk(5, 1, 20, 0.5, [HKMetadataKeySyncIdentifier: "a", HKMetadataKeySyncVersion: 2])); try await store.save(walk(5, 1, 5, 0.5, [HKMetadataKeySyncIdentifier: "a", HKMetadataKeySyncVersion: 1]))
    same(try await find(HKQuery.predicateForObjects(withMetadataKey: HKMetadataKeySyncIdentifier)), [20], "newest version")
    try await store.delete(morning); await wait { seen.lock.withLock { seen.gone == 2 } }; same(seen.lock.withLock { seen.gone }, 2, "deletions arrive"); await fails(.errorInvalidArgument, "gone already") { try await store.delete(morning) }
    same(try await store.deleteObjects(of: steps, predicate: HKQuery.predicateForSamples(withStart: at(3, 0), end: nil)), 2, "by predicate"); same(try await find(nil), [500, 700], "left")
    store.stop(observer); store.stop(anchored); try await Task.sleep(for: .milliseconds(50)); let calls = seen.lock.withLock { seen.calls }
    let start = try await HKAnchoredObjectQueryDescriptor(predicates: [.quantitySample(type: steps)], anchor: nil).result(for: store); same(start.addedSamples.count, 2, "from the start")
    try await store.save(walk(6, 1, 1)); let next = try await HKAnchoredObjectQueryDescriptor(predicates: [.quantitySample(type: steps)], anchor: start.newAnchor).result(for: store); same(next.addedSamples.count, 1, "since then")
    let anchor = try NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: NSKeyedArchiver.archivedData(withRootObject: next.newAnchor, requiringSecureCoding: true)); same(anchor, next.newAnchor, "a kept anchor")
    try await Task.sleep(for: .milliseconds(50)); same(seen.lock.withLock { seen.calls }, calls, "stopped")
    var updates = HKAnchoredObjectQueryDescriptor(predicates: [.quantitySample(type: steps)], anchor: next.newAnchor).results(for: store).makeAsyncIterator(); same(try await updates.next()?.addedSamples.count, 0, "nothing new")
    try await store.save(walk(7, 1, 2)); same(try await updates.next()?.addedSamples.count, 1, "an update")
    // Two questions, one of them asked twice, in steps of one sample
    let both: [HKSamplePredicate<HKSample>] = [.sample(type: steps), .sample(type: sleep), .sample(type: steps)], whole = try await HKAnchoredObjectQueryDescriptor(predicates: both, anchor: nil).result(for: store).addedSamples.map(\.uuid)
    var place: HKQueryAnchor?, single: [UUID] = []; for _ in 0..<50 { let part = try await HKAnchoredObjectQueryDescriptor(predicates: both, anchor: place, limit: 1).result(for: store); check(part.addedSamples.count <= 1, "one at a time"); single += part.addedSamples.map(\.uuid); place = part.newAnchor }
    check(whole.count > 3 && Set(whole).count == whole.count, "each once"); same(single, whole, "nothing left out, nothing twice")

    // Workouts
    let plan = HKWorkoutConfiguration(); plan.activityType = .running
    let builder = HKWorkoutBuilder(healthStore: store, configuration: plan, device: .local()); try await builder.beginCollection(at: at(0, 7))
    try await builder.addSamples([HKQuantitySample(type: energy, quantity: HKQuantity(unit: .kilocalorie(), doubleValue: 200), start: at(0, 7), end: at(0, 7.5)), HKQuantitySample(type: HKQuantityType(.distanceWalkingRunning), quantity: HKQuantity(unit: .mile(), doubleValue: 3), start: at(0, 7), end: at(0, 7.5))])
    try await builder.addWorkoutEvents([HKWorkoutEvent(type: .pause, dateInterval: DateInterval(start: at(0, 7.25), duration: 0), metadata: nil), HKWorkoutEvent(type: .resume, dateInterval: DateInterval(start: at(0, 7.5), duration: 0), metadata: nil)])
    try await builder.endCollection(at: at(0, 8)); let run = try await builder.finishWorkout()!
    same(run.duration, 2700, "without the pause"); near(run.totalDistance?.doubleValue(for: .mile()), 3, "distance"); near(run.statistics(for: energy)?.sumQuantity()?.doubleValue(for: .kilocalorie()), 200, "energy")
    let runs = try await HKSampleQueryDescriptor(predicates: [.workout(HKQuery.predicateForWorkouts(with: .running))], sortDescriptors: []).result(for: store); same(runs, [run], "the run")
    same(try await HKSampleQueryDescriptor(predicates: [.quantitySample(type: energy, predicate: HKQuery.predicateForObjects(from: run))], sortDescriptors: []).result(for: store).count, 1, "its samples")
    check((try? store.dateOfBirthComponents()) == nil, "no birthday"); check((try? store.biologicalSex()) == nil, "not allowed yet")
    // What a later start of the app reads
    if true { let again = Process(); again.executableURL = URL(filePath: CommandLine.arguments[0]); var more = ProcessInfo.processInfo.environment; more["LATER"] = "1"; again.environment = more; try again.run(); again.waitUntilExit(); same(again.terminationStatus, 0, "a later run") }
    let saved = try JSONSerialization.jsonObject(with: Data(contentsOf: URL.libraryDirectory.appending(path: "Health/store.json"))) as? [String: Any]; same((saved?["samples"] as? [Any])?.count, 12, "kept")

    // The small modules
    let pad = GCController.withExtendedGamepad().extendedGamepad!; var pressed: [Bool] = [], moves: [Float] = []
    pad.buttonA.pressedChangedHandler = { _, _, down in pressed.append(down) }; pad.leftThumbstick.valueChangedHandler = { _, x, y in moves += [x, y] }
    pad.buttonA.setValue(1); pad.buttonA.setValue(0.5); pad.buttonA.setValue(0); pad.leftThumbstick.setValueForXAxis(-0.5, yAxis: 2); same(pressed, [true, false], "button"); same(moves, [-0.5, 1], "stick"); check(pad.leftThumbstick.left.isPressed, "left")
    check(GCKeyboard.coalesced == nil && GCController.controllers().isEmpty, "nothing connected"); check(ACAccountStore().accounts(with: ACAccountStore().accountType(withAccountTypeIdentifier: ACAccountTypeIdentifierTwitter)).isEmpty, "no accounts")
    setenv("http_proxy", "http://proxy.example:3128", 1); same((CFNetworkCopySystemProxySettings()?.takeRetainedValue() as? [String: Any])?["HTTPPort"] as? Int, 3128, "proxy")
    finish("HealthKit, GameController, CFNetwork, Accounts")
  }
}
