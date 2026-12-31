import Foundation
import HealthKit

final class Log: NSObject, HKWorkoutSessionDelegate, HKLiveWorkoutBuilderDelegate, @unchecked Sendable {
  let lock = NSLock(); var states: [HKWorkoutSessionState] = [], events: [HKWorkoutEventType] = [], kinds: Set<HKSampleType> = [], begun = 0, ended = 0, errors = 0
  func workoutSession(_ s: HKWorkoutSession, didChangeTo to: HKWorkoutSessionState, from: HKWorkoutSessionState, date: Date) { lock.withLock { states.append(to) } }
  func workoutSession(_ s: HKWorkoutSession, didFailWithError error: any Error) { lock.withLock { errors += 1 } }
  func workoutSession(_ s: HKWorkoutSession, didGenerate event: HKWorkoutEvent) { lock.withLock { events.append(event.type) } }
  func workoutSession(_ s: HKWorkoutSession, didBeginActivityWith c: HKWorkoutConfiguration, date: Date) { lock.withLock { begun += 1 } }
  func workoutSession(_ s: HKWorkoutSession, didEndActivityWith c: HKWorkoutConfiguration, date: Date) { lock.withLock { ended += 1 } }
  func workoutBuilder(_ b: HKLiveWorkoutBuilder, didCollectDataOf types: Set<HKSampleType>) { lock.withLock { kinds.formUnion(types) } }
  func workoutBuilderDidCollectEvent(_ b: HKLiveWorkoutBuilder) {}
  subscript<T>(_ path: KeyPath<Log, T>) -> T { lock.withLock { self[keyPath: path] } }
}
@main struct Tests {
  static func wait(_ body: @Sendable () -> Bool) async { for _ in 0..<400 where !body() { try? await Task.sleep(for: .milliseconds(10)) } }
  static func main() async throws {
    setenv("SIM_HEALTH", "allow", 1)
    let store = HKHealthStore(), day = Date(timeIntervalSince1970: 1_700_000_000)
    let mind = HKSamplePredicate<HKStateOfMind>.stateOfMind(HKQuery.predicateForStatesOfMind(with: .happy))
    func moods() async throws -> [HKStateOfMind] { try await HKSampleQueryDescriptor(predicates: [mind], sortDescriptors: []).result(for: store) }
    if ProcessInfo.processInfo.environment["AGAIN"] != nil {
      let mood = try await moods().first; same(mood?.valence, 0.5, "valence later"); same(mood?.labels, [.happy, .calm], "labels later"); same(mood?.associations, [.family], "about later"); same(mood?.startDate, day, "date later")
      let ear = try await HKSampleQueryDescriptor(predicates: [.audiogram()], sortDescriptors: []).result(for: store).first
      same(ear?.sensitivityPoints.count, 2, "points later"); same(ear?.sensitivityPoints.first?.rightEarSensitivity?.doubleValue(for: .decibelHearingLevel()), 15, "right ear later"); same(ear?.sensitivityPoints.last?.leftEarSensitivity, nil, "no left ear")
      let glasses = try await HKSampleQueryDescriptor(predicates: [.visionPrescription()], sortDescriptors: [SortDescriptor(\.startDate)]).result(for: store)
      let first = glasses.first as? HKGlassesPrescription; same(first?.rightEye?.sphere.doubleValue(for: .diopter()), -1.25, "sphere later"); same(first?.rightEye?.prism?.verticalBase, .up, "prism later"); same(first?.leftEye == nil, true, "no left lens")
      same((glasses.last as? HKContactsPrescription)?.brand, "Clear", "brand later")
      same(try await HKSampleQueryDescriptor(predicates: [.gad7Assessment()], sortDescriptors: []).result(for: store).first?.score, 11, "score later")
      let run = try await HKSampleQueryDescriptor(predicates: [.workout()], sortDescriptors: []).result(for: store).first
      same(run?.workoutActivities.map(\.workoutConfiguration.activityType), [.running, .cycling], "parts later"); check(run?.allStatistics[HKQuantityType(.heartRate)] != nil, "heart rate of the workout")
      finish("Health records, later")
    }
    let types: Set<HKSampleType> = [HKObjectType.stateOfMindType(), HKObjectType.audiogramSampleType(), HKObjectType.visionPrescriptionType(), HKScoredAssessmentType(.GAD7), HKScoredAssessmentType(.PHQ9), HKDocumentType(.CDA), .workoutType(),
      HKQuantityType(.heartRate), HKQuantityType(.activeEnergyBurned), HKQuantityType(.distanceWalkingRunning), HKQuantityType(.stepCount)]
    try await store.requestAuthorization(toShare: types, read: types)

    let mood = HKStateOfMind(date: day, kind: .momentaryEmotion, valence: 0.5, labels: [.happy, .calm], associations: [.family], metadata: ["a": 1])
    try await store.save(mood); try await store.save(HKStateOfMind(date: day, kind: .dailyMood, valence: -1, labels: [.sad], associations: []))
    same(try await moods().count, 1, "found by label"); same(mood.valenceClassification, .pleasant, "words"); same(HKStateOfMind(date: day, kind: .dailyMood, valence: 0, labels: [], associations: []).valenceClassification, .neutral, "neutral")
    same(HKStateOfMind(date: day, kind: .dailyMood, valence: 1, labels: [], associations: []).valenceClassification, .veryPleasant, "the top"); same(mood.sampleType, HKObjectType.stateOfMindType(), "type")

    let anxiety = HKGAD7Assessment(date: day, answers: [.nearlyEveryDay, .moreThanHalfTheDays, .severalDays, .notAtAll, .moreThanHalfTheDays, .nearlyEveryDay, .notAtAll]); same(anxiety.score, 11, "GAD-7"); same(anxiety.risk, .moderate, "GAD-7 risk"); try await store.save(anxiety)
    let low = HKPHQ9Assessment(date: day, answers: Array(repeating: .severalDays, count: 8) + [.preferNotToAnswer]); same(low.score, 8, "PHQ-9"); same(low.risk, .mild, "PHQ-9 risk")

    let level = { HKQuantity(unit: .decibelHearingLevel(), doubleValue: $0) }, hz = { HKQuantity(unit: .hertz(), doubleValue: $0) }
    try await store.save(HKAudiogramSample(sensitivityPoints: [try HKAudiogramSensitivityPoint(frequency: hz(500), leftEarSensitivity: level(10), rightEarSensitivity: level(15)), try HKAudiogramSensitivityPoint(frequency: hz(1000), rightEarSensitivity: level(20))], start: day, end: day))
    check((try? HKAudiogramSensitivityPoint(frequency: level(5), leftEarSensitivity: level(1))) == nil, "a frequency in decibel")

    let d = { HKQuantity(unit: .diopter(), doubleValue: $0) }, p = { HKQuantity(unit: .prismDiopter(), doubleValue: $0) }
    let prism = HKVisionPrism(verticalAmount: p(3), verticalBase: .up, horizontalAmount: p(4), horizontalBase: .in, eye: .right)
    check(abs(prism.amount.doubleValue(for: .prismDiopter()) - 5) < 1e-9, "prism"); same(prism.horizontalBase, .in, "towards the nose"); same(HKVisionPrism(amount: prism.amount, angle: prism.angle, eye: .left).horizontalBase, .out, "the other eye")
    try await store.save(HKGlassesPrescription(rightEyeSpecification: HKGlassesLensSpecification(sphere: d(-1.25), cylinder: d(-0.5), axis: HKQuantity(unit: .degreeAngle(), doubleValue: 90), prism: prism), leftEyeSpecification: nil, dateIssued: day, expirationDate: day + 100))
    try await store.save(HKContactsPrescription(rightEyeSpecification: nil, leftEyeSpecification: HKContactsLensSpecification(sphere: d(2)), brand: "Clear", dateIssued: day + 5))
    check(abs(HKQuantity(unit: .degreeAngle(), doubleValue: 180).doubleValue(for: .radianAngle()) - .pi) < 1e-12, "angles")

    let xml = #"<?xml version="1.0"?><ClinicalDocument xmlns="urn:hl7-org:v3"><title>Visit</title><recordTarget><patientRole><patient><name><given>Ann</given> <family>Lee</family></name></patient></patientRole></recordTarget><custodian><assignedCustodian><representedCustodianOrganization><name>Clinic</name></representedCustodianOrganization></assignedCustodian></custodian></ClinicalDocument>"#
    let document = try HKCDADocumentSample(data: Data(xml.utf8), start: day, end: day); same(document.document?.title, "Visit", "title"); same(document.document?.patientName, "Ann Lee", "patient"); same(document.document?.custodianName, "Clinic", "clinic"); same(document.document?.authorName, "", "no author")
    check((try? HKCDADocumentSample(data: Data("<a/>".utf8), start: day, end: day)) == nil, "another document")

    // A live workout with two parts and a pause
    let c = HKWorkoutConfiguration(); c.activityType = .running; c.locationType = .outdoor
    let session = try HKWorkoutSession(healthStore: store, configuration: c), builder = session.associatedWorkoutBuilder(), log = Log(); session.delegate = log; builder.delegate = log
    check(builder === session.associatedWorkoutBuilder(), "one builder"); builder.dataSource = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: c)
    session.prepare(); session.startActivity(with: Date()); try await builder.beginCollection(at: Date()); await wait { log[\.kinds].count >= 3 }
    check(log[\.kinds].contains(HKQuantityType(.heartRate)), "a heart rate"); check((builder.statistics(for: HKQuantityType(.activeEnergyBurned))?.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? 0) > 0, "energy")
    session.pause(); let still = builder.elapsedTime; try await Task.sleep(for: .milliseconds(120)); check(abs(builder.elapsedTime - still) < 0.02, "no time passes in a pause"); session.resume()
    let bike = HKWorkoutConfiguration(); bike.activityType = .cycling; session.beginNewActivity(configuration: bike, date: Date()); session.endCurrentActivity(on: Date())
    session.stopActivity(with: Date()); session.end(); session.pause(); try await builder.endCollection(at: Date()); let done = try await builder.finishWorkout()
    await wait { log[\.errors] == 1 }; same(log[\.states], [.prepared, .running, .paused, .running, .stopped, .ended], "states"); same(log[\.events], [.pause, .resume], "events"); same(log[\.errors], 1, "no pause after the end"); same(log[\.begun], 1, "a part begins"); same(log[\.ended], 2, "parts end")
    same(done?.workoutActivities.count, 2, "parts"); same(done?.workoutEvents?.count, 2, "events are kept"); check((done?.totalDistance?.doubleValue(for: .meter()) ?? 0) > 0, "distance")
    same(try await HKSampleQueryDescriptor(predicates: [.workout(HKQuery.predicateForWorkouts(activityPredicate: HKQuery.predicateForWorkoutActivities(workoutActivityType: .cycling)))], sortDescriptors: []).result(for: store).count, 1, "found by its part")
    let one = HKWorkout(activityType: .yoga, start: day, end: day + 60); same(one.workoutActivities.first?.workoutConfiguration.activityType, .yoga, "always a part"); same(one.workoutActivities.first?.duration, 60, "its time")

    let series = HKQuantitySeriesSampleBuilder(healthStore: store, quantityType: HKQuantityType(.stepCount), startDate: day, device: nil); try series.insert(HKQuantity(unit: .count(), doubleValue: 5), at: day + 1); try series.insert(HKQuantity(unit: .count(), doubleValue: 6), at: day + 2)
    check((try? series.insert(HKQuantity(unit: .meter(), doubleValue: 6), at: day + 2)) == nil, "steps in meters"); same(try await series.finishSeries(metadata: nil, endDate: nil).count, 2, "a series")
    same(HKUnit.lengthFormatterUnit(from: .mile()), .mile, "formatter"); same(HKUnit.massFormatterUnit(from: .gramUnit(with: .kilo)), .kilogram, "formatter of masses")

    // Another launch reads what this one wrote.
    let again = Process(); again.executableURL = URL(fileURLWithPath: CommandLine.arguments[0]); again.environment = ProcessInfo.processInfo.environment.merging(["AGAIN": "1"]) { $1 }; try again.run(); again.waitUntilExit(); same(again.terminationStatus, 0, "another launch")
    finish("Health records")
  }
}
