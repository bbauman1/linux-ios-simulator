import Foundation
import Testing
@_spi(Host) @testable import SwiftUI

@MainActor @Suite struct TimeTextTests {
    private let start = Date(timeIntervalSinceReferenceDate: 700_000_000)
    private func text<F: FormatStyle>(_ f: F, _ seconds: Double) -> String where F.FormatInput == Date, F.FormatOutput == AttributedString { String(f.format(start.addingTimeInterval(seconds)).characters) }

    @Test func stopwatch() {
        #expect(text(.stopwatch(startingAt: start), 5.23) == "00:05.23")
        #expect(text(.stopwatch(startingAt: start), -3) == "00:00.00")
        #expect(text(.stopwatch(startingAt: start), 2730.12) == "45:30.12")
        #expect(text(.stopwatch(startingAt: start), 3600) == "01:00:00.00")
        #expect(text(.stopwatch(startingAt: start, maxPrecision: .seconds(1)), 83.4) == "01:23")
        #expect(text(.stopwatch(startingAt: start, maxPrecision: .milliseconds(100)), 83.46) == "01:23.4")
        #expect(text(.stopwatch(startingAt: start, maxFieldCount: 3), 5025.67) == "01:23:45")
        #expect(text(.stopwatch(startingAt: start, maxFieldCount: 2), 5025.67) == "1:23")
        #expect(text(.stopwatch(startingAt: start, showsHours: false), 4530) == "75:30.00")
        #expect(text(.stopwatch(startingAt: start, maxPrecision: .seconds(60)), 1400) == "23 minutes")
    }
    @Test func timer() {
        let down = SystemFormatStyle.Timer(countingDownIn: start..<start.addingTimeInterval(300))
        #expect([0, 60, 269.5, 270, 300, 400].map { text(down, $0) } == ["5:00", "4:00", "0:31", "0:30", "0:00", "0:00"])
        let up = SystemFormatStyle.Timer(countingUpIn: start..<start.addingTimeInterval(3600))
        #expect([0, 30, 3599, 3600, 5000].map { text(up, $0) } == ["0:00", "0:30", "59:59", "1:00:00", "1:00:00"])
        #expect(text(.timer(countingDownIn: start..<start.addingTimeInterval(5400), showsHours: false), 0) == "90:00")
    }
    @Test func offset() {
        #expect(text(.offset(to: start), 5663) == "1 hour, 34 minutes")
        #expect(text(.offset(to: start, maxFieldCount: 1), 5663) == "1 hour")
        #expect(text(.offset(to: start, maxFieldCount: 3), 5663) == "1 hour, 34 minutes, 23 seconds")
        #expect(text(.offset(to: start), -5) == "\u{2212}5 seconds")
        #expect(text(.offset(to: start, sign: .never), -5) == "5 seconds")
        #expect(text(.offset(to: start, sign: .always(includingZero: false)), 5) == "+5 seconds")
        #expect(text(.offset(to: start, sign: .always(includingZero: false)), 0) == "0 seconds")
        #expect(text(.offset(to: start, allowedFields: [.hour, .minute, .second], maxFieldCount: 3), 3932) == "1:05:32")
        #expect(text(.offset(to: start, allowedFields: [.minute, .second]), 332) == "5:32")
    }
    @Test func reference() {
        #expect(text(.reference(to: start), -300) == "in 5 minutes")
        #expect(text(.reference(to: start), 3 * 86400) == "3 days ago")
        #expect(!text(.reference(to: start), 60 * 86400).contains("ago"))
        #expect(text(.reference(to: start), 800 * 86400).hasSuffix("2023"))
    }
    @Test func liveTexts() {
        let h = phone(VStack {
            Text(.currentDate, format: .timer(countingDownIn: Date()..<Date().addingTimeInterval(100)))
            Text(TimeDataSource<Date>.currentDate, format: Date.FormatStyle().year())
        })
        #expect(h.labels.first == "1:40" && h.labels.last?.hasPrefix("20") == true)
    }
}

private struct FirstTabs: TabContent {
    let showsMore: Bool
    @TabContentBuilder<Int> var body: some TabContent<Int> {
        Tab("One", systemImage: "star", value: 1) { Text("First page") }
        if showsMore { Tab("Two", systemImage: "circle", value: 2) { Text("Second page") }.badge(4) }
    }
}
@MainActor @Suite struct TabContentTests {
    @TabContentBuilder<Int> private func more() -> some TabContent<Int> {
        TabSection("More") { Tab("Three", systemImage: "square", value: 3) { Text("Third page") } }
        Tab("Four", systemImage: "gear", value: 4) { Text("Fourth page") }.hidden()
        TabSection("Less") { Tab("Five", systemImage: "gear", value: 5) { Text("Fifth page") }; Tab("Six", systemImage: "gear", value: 6) { Text("Sixth page") } }.hidden()
    }
    @Test func tabsFromTypesAndFunctions() {
        struct Page: View {
            @State private var selection = 1
            let tests: TabContentTests
            var body: some View { TabView(selection: $selection) { FirstTabs(showsMore: true); tests.more() } }
        }
        let h = phone(Page(tests: self))
        #expect(h.labels.contains("First page"))
        #expect(["One", "Two", "Three"].allSatisfy(h.labels.contains) && !["Four", "Five", "Six"].contains(where: h.labels.contains))
        if let three = h.element(label: "Three") { h.tap(three) }
        #expect(h.labels.contains("Third page"))
    }
}
