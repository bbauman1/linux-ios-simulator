import Foundation
@testable @_spi(Host) import SwiftUI
import Testing

/// Texts that count time by themselves.
@MainActor @Suite struct LiveTextTests {
    private let start = Date(timeIntervalSinceReferenceDate: 1000)
    private func text(_ style: Text.DateStyle, _ seconds: Double) -> String {
        var env = EnvironmentValues()
        env.locale = Locale(identifier: "en_US")
        return LiveDate.text(start, style, env, now: start.addingTimeInterval(seconds)).replacingOccurrences(of: "\u{a0}", with: " ")
    }
    @Test func timesFromADate() {
        #expect(text(.timer, 75) == "1:15" && text(.timer, 3723) == "1:02:03" && text(.timer, -5) == "0:05")
        #expect(text(.relative, 332) == "5 min, 32 sec" && text(.relative, 7300) == "2 hr, 1 min")
        #expect(text(.offset, 7300) == "+2 hours" && text(.offset, -60) == "-1 minute")
    }
    @Test func timersCountThroughTheirRange() {
        let down = TimerInterval(range: start...start.addingTimeInterval(90), pause: nil, countsDown: true, showsHours: true)
        #expect(down.text(at: start) == "1:30" && down.text(at: start.addingTimeInterval(30.5)) == "1:00" && down.text(at: start.addingTimeInterval(500)) == "0:00")
        #expect(down.nextChange(after: start.addingTimeInterval(30.5)) == start.addingTimeInterval(31))
        #expect(down.nextChange(after: start.addingTimeInterval(90)) == nil)
        let up = TimerInterval(range: start...start.addingTimeInterval(9000), pause: start.addingTimeInterval(4000), countsDown: false, showsHours: false)
        #expect(up.text(at: start.addingTimeInterval(65)) == "1:05" && up.text(at: start.addingTimeInterval(8000)) == "66:40")
        #expect(up.nextChange(after: start.addingTimeInterval(5000)) == nil)
    }
    @Test func aTimerChangesOnScreen() async throws {
        let host = phone(Text(Date(), style: .timer))
        host.update()
        let before = host.labels
        try await Task.sleep(nanoseconds: 1_300_000_000)
        host.update()
        #expect(before.count == 1 && host.labels.count == 1 && host.labels != before)
    }
    @Test func timedProgress() {
        let host = phone(ProgressView(timerInterval: Date().addingTimeInterval(-50)...Date().addingTimeInterval(50), countsDown: false) { Text("Load") })
        host.update()
        #expect(host.labels.count == 1 && host.labels[0].hasPrefix("Load, 0:"))
    }
}
