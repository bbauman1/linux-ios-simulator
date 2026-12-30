import HealthKit
import WorkoutKit

@main struct Tests {
  static func main() async throws {
    try? FileManager.default.removeItem(at: FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0].appendingPathComponent("Workouts.json"))
    let sprint = IntervalStep(.work, goal: .distance(400, .meters), alert: .speed(4...5, unit: .metersPerSecond, metric: .current))
    let rest = IntervalStep(.recovery, step: WorkoutStep(goal: .time(90, .seconds), alert: .heartRate(zone: 2), displayName: "Breathe"))
    let custom = CustomWorkout(activity: .running, location: .outdoor, displayName: "Track", warmup: WorkoutStep(goal: .time(10, .minutes)), blocks: [IntervalBlock(steps: [sprint, rest], iterations: 4)], cooldown: WorkoutStep())
    let plan = WorkoutPlan(.custom(custom)), copy = try WorkoutPlan(from: plan.dataRepresentation)
    same(copy, plan, "a plan after saving"); same(copy.workout.activity, .running, "its activity")
    if case .custom(let it) = copy.workout { same((it.blocks[0].steps[0].step.alert as? SpeedRangeAlert)?.target.upperBound.value, 5, "an alert"); same(it.blocks[0].steps[1].step.displayName, "Breathe", "a step's name") } else { check(false, "a custom workout") }
    for workout in [WorkoutPlan.Workout.goal(SingleGoalWorkout(activity: .swimming, location: .indoor, swimmingLocation: .pool, goal: .energy(200, .kilocalories))), .pacer(PacerWorkout(activity: .cycling, location: .outdoor, distance: Measurement(value: 20, unit: .kilometers), time: Measurement(value: 1, unit: .hours))), .swimBikeRun(SwimBikeRunWorkout(activities: [.swimming(.openWater), .cycling(.outdoor), .running(.outdoor)], displayName: "Race"))] {
      let plan = WorkoutPlan(workout); same(try WorkoutPlan(from: plan.dataRepresentation), plan, "saved: \(workout.activity)")
    }
    do { _ = try WorkoutPlan(from: Data("x".utf8)); check(false, "no plan") } catch { check(true, "no plan") }
    check(CustomWorkout.supportsGoal(.distance(5, .kilometers), activity: .running, location: .outdoor), "a distance for running"); check(!CustomWorkout.supportsGoal(.distance(5, .kilometers), activity: .yoga, location: .indoor), "none for yoga")
    check(!CustomWorkout.supportsAlert(.power(zone: 3), activity: .yoga, location: .indoor), "no power for yoga"); check(SwimBikeRunWorkout.supportsActivityOrdering([.cycling(.outdoor), .running(.outdoor)]), "an order"); check(!SwimBikeRunWorkout.supportsActivityOrdering([.running(.outdoor), .running(.outdoor)]), "not twice")
    let beat = HeartRateRangeAlert(target: Measurement(value: 120, unit: WorkoutAlertMetric.countPerMinute)...Measurement(value: 140, unit: WorkoutAlertMetric.countPerMinute))
    same(beat.targetQuantityUpperBound.doubleValue(for: HKUnit.count().unitDivided(by: .minute())).rounded(), 140, "beats per minute")
    let scheduler = WorkoutScheduler.shared, day = DateComponents(year: 2027, month: 1, day: 5, hour: 7)
    await scheduler.schedule(plan, at: day); same(await scheduler.scheduledWorkouts.count, 0, "nothing without permission"); same(await scheduler.authorizationState, .notDetermined, "not asked")
    same(await scheduler.requestAuthorization(), .authorized, "permission"); await scheduler.schedule(plan, at: day); await scheduler.schedule(plan, at: day); same(await scheduler.scheduledWorkouts.count, 1, "on the schedule once")
    await scheduler.markComplete(plan, at: day); same(await scheduler.scheduledWorkouts.first?.complete, true, "done"); same(await scheduler.scheduledWorkouts.first?.plan, plan, "the same plan"); await scheduler.remove(plan, at: day); same(await scheduler.scheduledWorkouts.count, 0, "taken off")
    do { try await plan.openInWorkoutApp(); check(false, "no watch") } catch { same(error as? StateError, .watchNotPaired, "no watch") }
    finish("WorkoutKit")
  }
}
