import AlarmKit
import AppIntents
import Foundation
import FoundationAdditions

struct Meta: AlarmMetadata { var dish = "Rice" }
final class Ran: @unchecked Sendable { static let shared = Ran(); var names: [String] = [] }
struct Done: LiveActivityIntent { static let title: LocalizedStringResource = "Done"; func perform() async throws -> some IntentResult { Ran.shared.names.append("done"); return .result() } }
nonisolated(unsafe) var questions: [[String]] = []
func eventually(_ seconds: Double = 3, _ test: () -> Bool) async -> Bool { let end = Date() + seconds; while Date() < end { if test() { return true }; try? await Task.sleep(nanoseconds: 10_000_000) }; return false }

@main struct Main {
  @MainActor static func main() async throws {
    let manager = AlarmManager.shared; same(manager.authorizationState, .notDetermined, "nobody was asked")
    onQuestion { questions.append([$0, $1, $2, $3, $4].map { String(cString: $0) }) }
    let button = AlarmButton(text: "Again", textColor: .white, systemImageName: "repeat"), look = AlarmPresentation(alert: .init(title: "Rice is ready", secondaryButton: button, secondaryButtonBehavior: .countdown))
    let attributes = AlarmAttributes(presentation: look, metadata: Meta(), tintColor: .orange), id = UUID()
    func timer(_ time: Double, _ again: Double? = nil) -> AlarmManager.AlarmConfiguration<Meta> { .init(countdownDuration: .init(preAlert: time, postAlert: again ?? time), attributes: attributes, stopIntent: Done()) }
    let making = Task { try await manager.schedule(id: id, configuration: timer(0.4)) }
    var there = await eventually { questions.count == 1 }; check(there, "the first alarm asks for permission"); check(questions[0][1].contains("schedule alarms"), "with this title"); answerQuestion(questions[0][0], 1)
    let made = try await making.value; same(made.state, .countdown, "a timer counts"); same(manager.authorizationState, .authorized, "allowed")
    var seen: [Alarm.State?] = []; let watching = Task { @MainActor in for await now in manager.alarmUpdates { seen.append(now.first?.state) } }
    there = await eventually { questions.count == 2 }; check(there, "it goes off"); same(Array(questions[1][1...]), ["Rice is ready", simulatorAppName, "Stop", "Again"], "what is on screen"); same(try manager.alarms.map(\.state), [.alerting], "alerting")
    answerQuestion(questions[1][0], 1); same(try manager.alarms.map(\.state), [.countdown], "again"); there = await eventually { questions.count == 3 }; check(there, "and again")
    answerQuestion(questions[2][0], 0); same(try manager.alarms.count, 0, "stopped"); there = await eventually { Ran.shared.names == ["done"] }; check(there, "its intent ran"); there = await eventually { seen.last == .some(nil) }; check(there, "the app was told: \(seen)"); check(seen.contains(.alerting) && seen.contains(.countdown), "of each change")

    let second = UUID(); try await manager.schedule(id: second, configuration: timer(0.5)); try manager.pause(id: second); same(try manager.alarms[0].state, .paused, "paused"); try await Task.sleep(nanoseconds: 700_000_000); same(questions.count, 3, "it doesn't go off")
    check((try? manager.pause(id: second)) == nil, "it can't be paused twice"); check((try? manager.stop(id: UUID())) == nil, "an unknown alarm"); try manager.resume(id: second); there = await eventually { questions.count == 4 }; check(there, "goes on"); try manager.stop(id: second)
    do { try await manager.schedule(id: id, configuration: .alarm(schedule: .fixed(Date() - 5), attributes: attributes)); check(false, "a time that has passed") } catch { check(true, "") }
    try await manager.schedule(id: id, configuration: .alarm(schedule: .fixed(Date() + 0.3), attributes: attributes)); same(try manager.alarms[0].state, .scheduled, "scheduled"); there = await eventually { questions.count == 5 }; check(there, "at its time"); try manager.cancel(id: id)

    // Times of the week
    var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(identifier: "America/New_York")!; let wednesday = Date(timeIntervalSince1970: 1_798_639_200)  // 30 December 2026, 9:00
    func hours(_ s: Alarm.Schedule) -> Double { s.next(after: wednesday, calendar)!.timeIntervalSince(wednesday) / 3600 }
    let seven = Alarm.Schedule.Relative.Time(hour: 7, minute: 30)
    same(hours(.relative(.init(time: seven))), 22.5, "tomorrow"); same(hours(.relative(.init(time: seven, repeats: .weekly([.monday, .friday])))), 46.5, "on Friday"); same(hours(.relative(.init(time: .init(hour: 10, minute: 0), repeats: .weekly([.wednesday])))), 1, "today")
    let daily = UUID(); let made2 = try await manager.schedule(id: daily, configuration: .alarm(schedule: .relative(.init(time: seven, repeats: .weekly([.monday]))), attributes: attributes)); same(try JSONDecoder().decode(Alarm.self, from: JSONEncoder().encode(made2)), made2, "kept as JSON")
    watching.cancel(); finish("AlarmKit")
  }
}
