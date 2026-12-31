import CoreLocation
import Foundation
import FoundationAdditions
import HealthKit

nonisolated(unsafe) var question: [String] = [], place = [CLLocation](), ends = 0
func show(_ a: UnsafePointer<CChar>, _ b: UnsafePointer<CChar>, _ c: UnsafePointer<CChar>, _ d: UnsafePointer<CChar>, _ e: UnsafePointer<CChar>) { question = [a, b, c, d, e].map { String(cString: $0) }; answerQuestion(a, 1) }
@Sendable func piece(_ q: HKWorkoutRouteQuery, _ some: [CLLocation]?, _ done: Bool, _ error: (any Error)?) { place += some ?? []; if done { ends += 1 } }

func near(_ a: Double?, _ b: Double, _ what: String, line: Int = #line) { check(a.map { abs($0 - b) < 1e-6 * max(1, abs(b)) } ?? false, "\(what): got \(a as Any), expected \(b)", line: line) }

@main struct Main {
  static func main() async throws {
    let store = HKHealthStore(), later = ProcessInfo.processInfo.environment["LATER"] != nil
    setenv("SIM_HEALTH_PROFILE", "born=1990-05-04, sex=female,blood=O+,skin=2,wheelchair=no", 1)
    if later {
      let routes = try await HKSampleQueryDescriptor(predicates: [.sample(type: HKSeriesType.workoutRoute())], sortDescriptors: []).result(for: store) as? [HKWorkoutRoute]
      var n = 0; for try await it in HKWorkoutRouteQueryDescriptor(routes![0]).results(for: store) { if n == 1 { same(it.altitude, 12, "the second place") }; n += 1 }; same(n, 250, "kept"); finish("HealthKit, later"); return
    }
    let energy = HKQuantityType(.activeEnergyBurned), exercise = HKQuantityType(.appleExerciseTime), stand = HKCategoryType(.appleStandHour), calendar = Calendar(identifier: .gregorian)
    onQuestion(show)
    let who: [HKCharacteristicTypeIdentifier] = [.dateOfBirth, .biologicalSex, .bloodType, .fitzpatrickSkinType, .wheelchairUse]
    let read = Set(who.map { HKCharacteristicType($0) as HKObjectType } + [.activitySummaryType(), energy])
    check((try? store.dateOfBirthComponents()) == nil, "not allowed yet")
    try await store.requestAuthorization(toShare: [energy, exercise, stand, .workoutType(), HKSeriesType.workoutRoute(), HKSeriesType.heartbeat()], read: read)
    same(question.first, "health", "asked"); check(question[1].contains("access and update your Health data"), "the title"); question = []
    try await store.requestAuthorization(toShare: [energy], read: read); check(question.isEmpty, "asked once")

    same(try store.dateOfBirthComponents().month, 5, "born"); same(try store.biologicalSex().biologicalSex, .female, "sex"); same(try store.bloodType().bloodType, .oPositive, "blood"); same(try store.fitzpatrickSkinType().skinType, .II, "skin"); same(try store.wheelchairUse().wheelchairUse, .no, "wheelchair")

    let monday = calendar.date(from: DateComponents(year: 2026, month: 3, day: 2))!
    func at(_ day: Int, _ hour: Double) -> Date { calendar.date(byAdding: .day, value: day, to: monday)! + hour * 3600 }
    func some(_ type: HKQuantityType, _ unit: HKUnit, _ value: Double, _ day: Int) -> HKSample { HKQuantitySample(type: type, quantity: HKQuantity(unit: unit, doubleValue: value), start: at(day, 9), end: at(day, 10)) }
    try await store.save([some(energy, .kilocalorie(), 200, 0), some(energy, .kilocalorie(), 150, 0), some(exercise, .minute(), 25, 0), some(energy, .kilocalorie(), 90, 2), HKCategorySample(type: stand, value: 0, start: at(0, 9), end: at(0, 10)), HKCategorySample(type: stand, value: 1, start: at(0, 10), end: at(0, 11))])
    let days = try await HKActivitySummaryQueryDescriptor().result(for: store); same(days.count, 2, "two days")
    near(days[0].activeEnergyBurned.doubleValue(for: .kilocalorie()), 350, "moved"); near(days[0].appleExerciseTime.doubleValue(for: .minute()), 25, "exercise"); near(days[0].appleStandHours.doubleValue(for: .count()), 1, "stood"); near(days[0].standHoursGoal?.doubleValue(for: .count()), 12, "goal")
    let day = days[1].dateComponents(for: calendar); same([day.year, day.month, day.day], [2026, 3, 4], "its day")
    var from = DateComponents(year: 2026, month: 3, day: 3), to = DateComponents(year: 2026, month: 3, day: 9); from.calendar = calendar; to.calendar = calendar
    same(try await HKActivitySummaryQueryDescriptor(predicate: HKQuery.predicate(forActivitySummariesBetweenStart: from, end: to)).result(for: store).count, 1, "between")
    var updates = HKActivitySummaryQueryDescriptor(predicate: HKQuery.predicateForActivitySummary(with: day)).results(for: store).makeAsyncIterator(); near(try await updates.next()?.first?.activeEnergyBurned.doubleValue(for: .kilocalorie()), 90, "now")
    try await store.save(some(energy, .kilocalorie(), 10, 2)); near(try await updates.next()?.first?.activeEnergyBurned.doubleValue(for: .kilocalorie()), 100, "after a change")
    let (rest, active) = try await store.splitTotalEnergy(HKQuantity(unit: .kilocalorie(), doubleValue: 500), start: at(0, 0), end: at(0, 1)); near(rest.doubleValue(for: .kilocalorie()) + active.doubleValue(for: .kilocalorie()), 500, "both parts")

    let plan = HKWorkoutConfiguration(); plan.activityType = .running; let builder = HKWorkoutBuilder(healthStore: store, configuration: plan, device: nil)
    try await builder.beginCollection(at: at(1, 7)); try await builder.endCollection(at: at(1, 8)); let run = try await builder.finishWorkout()!
    let session = try HKWorkoutSession(healthStore: store, configuration: plan), live = session.associatedWorkoutBuilder(), start = Date(timeIntervalSinceNow: -60)
    check(live === session.associatedWorkoutBuilder() && live.workoutSession === session, "one builder")
    session.prepare(); session.startActivity(with: start); try await live.beginCollection(at: start); same(session.state, .running, "running"); near(live.elapsedTime(at: start + 40), 40, "elapsed")
    session.pause(); let pausedAt = live.elapsedTime(at: Date() + 100); check(pausedAt < 70, "stands still"); session.resume(); session.stopActivity(with: Date()); session.end(); same(session.state, .ended, "ended")
    try await live.endCollection(at: Date()); same(try await live.finishWorkout()?.workoutActivityType, .running, "workout of a session")

    let route = HKWorkoutRouteBuilder(healthStore: store, device: nil)
    try await route.insertRouteData((0..<250).map { CLLocation(coordinate: .init(latitude: 40 + Double($0) / 1e4, longitude: -73), altitude: 11 + Double($0), horizontalAccuracy: 5, verticalAccuracy: 5, course: 0, speed: 3, timestamp: at(1, 7) + Double($0)) })
    let made = try await route.finishRoute(with: run, metadata: nil); same(made.count, 250, "places"); same(made.endDate, at(1, 7) + 249, "until the last")
    do { try await route.insertRouteData([]); check(false, "finished") } catch { check(true, "") }
    let found = try await HKSampleQueryDescriptor(predicates: [.sample(type: HKSeriesType.workoutRoute(), predicate: HKQuery.predicateForObjects(from: run))], sortDescriptors: []).result(for: store); same(found.count, 1, "found by its workout")
    store.execute(HKWorkoutRouteQuery(route: found[0] as! HKWorkoutRoute, dataHandler: piece)); for _ in 0..<200 where ends == 0 { try await Task.sleep(nanoseconds: 10_000_000) }
    same(place.count, 250, "all places"); same(ends, 1, "one end"); near(place.last?.coordinate.latitude, 40.0249, "in order")

    let beats = HKHeartbeatSeriesBuilder(healthStore: store, device: nil, start: at(1, 7)); for (time, gap) in [(0.0, false), (0.8, false), (2.5, true)] { try await beats.addHeartbeatWithTimeInterval(sinceSeriesStartDate: time, precededByGap: gap) }
    do { try await beats.addHeartbeatWithTimeInterval(sinceSeriesStartDate: 1, precededByGap: false); check(false, "back in time") } catch { check(true, "") }
    let series = try await beats.finishSeries(); var gaps = [Bool](); for try await beat in HKHeartbeatSeriesQueryDescriptor(series).results(for: store) { gaps.append(beat.precededByGap) }; same(gaps, [false, false, true], "beats")

    let again = Process(); again.executableURL = URL(filePath: CommandLine.arguments[0]); var more = ProcessInfo.processInfo.environment; more["LATER"] = "1"; again.environment = more; try again.run(); again.waitUntilExit(); same(again.terminationStatus, 0, "a later start")
    finish("HealthKit activity")
  }
}
