import SwiftUI

@main
struct CalendarApp: App {
    private let page = UserDefaults.standard.string(forKey: "page") ?? "inline"

    var body: some Scene {
        WindowGroup {
            CalendarPage(name: page)
                .padding(.horizontal, 16)
                .padding(.top, 80)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .ignoresSafeArea()
        }
    }
}

/// One date control per page: inline, compact, wheels or multiple. Dates are fixed in 2025, so today never shows.
struct CalendarPage: View {
    let name: String
    @State private var date = Self.day(3, 18)
    @State private var dates = Set([11, 12, 20].map { DateComponents(calendar: .current, year: 2025, month: 3, day: $0) })

    private static func day(_ month: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: 2025, month: month, day: day, hour: 14, minute: 30))!
    }
    private let range = day(3, 5)...day(6, 20)

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text(status).accessibilityIdentifier("status")
            Group {
                switch name {
                case "compact": DatePicker("Date", selection: $date, in: range).datePickerStyle(.compact).labelsHidden()
                case "wheels": DatePicker("Date", selection: $date, in: range).datePickerStyle(.wheel).labelsHidden()
                case "multiple": MultiDatePicker("Dates", selection: $dates, in: range.lowerBound..<range.upperBound)
                default: DatePicker("Date", selection: $date, in: range, displayedComponents: .date).datePickerStyle(.graphical)
                }
            }
            .accessibilityIdentifier("picker")
        }
    }

    private var status: String {
        switch name {
        case "multiple": "\(dates.count) dates"
        case "compact", "wheels": date.formatted(date: .abbreviated, time: .shortened)
        default: date.formatted(date: .abbreviated, time: .omitted)
        }
    }
}
