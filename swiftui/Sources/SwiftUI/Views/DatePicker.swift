import Foundation

public struct DatePickerComponents: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let hourAndMinute = Self(rawValue: 1), date = Self(rawValue: 2)
}
public enum DatePickerStyleKind: Sendable { case automatic, compact, graphical, wheel }
private struct DatePickerStyleKey: EnvironmentKey { static var defaultValue: DatePickerStyleKind { .automatic } }
extension EnvironmentValues { var datePickerStyle: DatePickerStyleKind { get { self[DatePickerStyleKey.self] } set { self[DatePickerStyleKey.self] = newValue } } }
extension View { public func datePickerStyle(_ style: DatePickerStyleKind) -> some View { environment(\.datePickerStyle, style) } }

public struct DatePicker<Label: View>: View {
    @Binding var selection: Date
    let range: ClosedRange<Date>, components: DatePickerComponents, label: Label
    @State private var showsDate = false
    @State private var showsTime = false
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @Environment(\.calendar) private var calendar
    @Environment(\.datePickerStyle) private var style
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.dynamicTypeSize) private var typeSize
    private init(_ selection: Binding<Date>, _ range: ClosedRange<Date>, _ components: DatePickerComponents, _ label: Label) { (_selection, self.range, self.components, self.label) = (selection, range, components, label) }
    public init(selection: Binding<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date], @ViewBuilder label: () -> Label) {
        self.init(selection, .distantPast ... .distantFuture, displayedComponents, label())
    }
    public init(selection: Binding<Date>, in range: ClosedRange<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date], @ViewBuilder label: () -> Label) {
        self.init(selection, range, displayedComponents, label())
    }
    public init(selection: Binding<Date>, in range: PartialRangeFrom<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date], @ViewBuilder label: () -> Label) {
        self.init(selection, range.lowerBound ... max(range.lowerBound, .distantFuture), displayedComponents, label())
    }
    public init(selection: Binding<Date>, in range: PartialRangeThrough<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date], @ViewBuilder label: () -> Label) {
        self.init(selection, min(range.upperBound, .distantPast) ... range.upperBound, displayedComponents, label())
    }
    private var dates: DateFormats { DateFormats(calendar: calendar, locale: locale, timeZone: timeZone) }
    private func field(_ string: String, _ isOpen: Binding<Bool>) -> some View {
        Text(verbatim: string).foregroundStyle(!isEnabled ? AnyShapeStyle(Color.tertiary) : isOpen.wrappedValue ? AnyShapeStyle(TintShapeStyle()) : AnyShapeStyle(ForegroundStyle()))
            .lineLimit(1).fixedSize().padding(EdgeInsets(top: typeSize.isAccessibilitySize ? 7 : 0, leading: 11, bottom: typeSize.isAccessibilitySize ? 7 : 0, trailing: 11)).frame(minHeight: 34).background(Color.fill.opacity(0.6), in: RoundedRectangle(cornerRadius: 6))
            .contentShape(Rectangle())
            // Not a button, because only the field itself opens it, not the whole list row.
            .onTapGesture { isOpen.wrappedValue = true }
            .accessible { $0.element = .combineChildren; $0.role = "button" }
    }
    public var body: some View {
        let dates = dates, limited = Binding(get: { selection }, set: { selection = min(max($0, range.lowerBound), range.upperBound) })
        switch style {
        case .automatic, .compact:
            LabeledRow(title: label, control: HStack(spacing: 6) {
                if components.contains(.date) {
                    field(dates.string(selection, date: .medium), $showsDate)
                        .floating(isPresented: $showsDate, width: 320) { CalendarPicker(selection: limited, range: range, dates: dates) }
                }
                if components.contains(.hourAndMinute) {
                    field(dates.string(selection, time: .short), $showsTime)
                        .floating(isPresented: $showsTime, width: 216) { DateWheels(selection: limited, components: .hourAndMinute, dates: dates) }
                }
            })
        case .graphical:
            VStack(spacing: 0) {
                if components.contains(.date) { CalendarPicker(selection: limited, range: range, dates: dates) }
                if components.contains(.hourAndMinute) {
                    if components.contains(.date) { Divider() }
                    HStack {
                        Text(verbatim: "Time")
                        Spacer()
                        field(dates.string(selection, time: .short), $showsTime)
                            .floating(isPresented: $showsTime, width: 216) { DateWheels(selection: limited, components: .hourAndMinute, dates: dates) }
                    }
                    .padding(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
            }
        case .wheel: LabeledRow(title: label, control: DateWheels(selection: limited, components: components, dates: dates))
        }
    }
}
extension DatePicker where Label == Text {
    public init(_ title: LocalizedStringKey, selection: Binding<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) { self.init(selection: selection, displayedComponents: displayedComponents) { Text(title) } }
    public init(_ title: LocalizedStringKey, selection: Binding<Date>, in range: ClosedRange<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) { self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) } }
    public init(_ title: LocalizedStringKey, selection: Binding<Date>, in range: PartialRangeFrom<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) { self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) } }
    public init(_ title: LocalizedStringKey, selection: Binding<Date>, in range: PartialRangeThrough<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) { self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, selection: Binding<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) { self.init(selection: selection, displayedComponents: displayedComponents) { Text(title) } }
}

/// Dates in the calendar, language and time zone of the environment.
struct DateFormats {
    let calendar: Calendar, locale: Locale
    init(calendar: Calendar, locale: Locale, timeZone: TimeZone) {
        var calendar = calendar
        calendar.timeZone = timeZone
        calendar.locale = locale
        (self.calendar, self.locale) = (calendar, locale)
    }
    private func formatter() -> DateFormatter {
        let formatter = DateFormatter()
        (formatter.calendar, formatter.locale, formatter.timeZone) = (calendar, locale, calendar.timeZone)
        return formatter
    }
    func string(_ date: Date, date dateStyle: DateFormatter.Style = .none, time: DateFormatter.Style = .none) -> String {
        let formatter = formatter()
        (formatter.dateStyle, formatter.timeStyle) = (dateStyle, time)
        return formatter.string(from: date)
    }
    func string(_ date: Date, template: String) -> String {
        let formatter = formatter()
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter.string(from: date)
    }
    /// Weekday initials or short names, starting with the calendar's first day.
    var weekdays: [String] {
        let names = formatter().shortStandaloneWeekdaySymbols ?? [], first = calendar.firstWeekday - 1
        return names.isEmpty ? [] : (0..<7).map { names[($0 + first) % 7].uppercased() }
    }
    var months: [String] { formatter().standaloneMonthSymbols ?? [] }
    var halves: [String] { let f = formatter(); return [f.amSymbol ?? "AM", f.pmSymbol ?? "PM"] }
    var uses12Hours: Bool { (DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: locale) ?? "").contains("a") }
    /// The letters d, M and y in the order in which the language writes them.
    var dateOrder: [Character] {
        let format = DateFormatter.dateFormat(fromTemplate: "yMMMMd", options: 0, locale: locale) ?? "MMMM d, y"
        var order: [Character] = []
        for c in format { let c: Character = c == "L" ? "M" : c; if "dMy".contains(c), !order.contains(c) { order.append(c) } }
        return order.count == 3 ? order : ["M", "d", "y"]
    }
    func startOfMonth(_ date: Date) -> Date { calendar.date(from: calendar.dateComponents([.era, .year, .month], from: date)) ?? date }
    func days(inMonth date: Date) -> Int { calendar.range(of: .day, in: .month, for: date)?.count ?? 31 }
    /// Changes parts of a date and keeps the rest. A day that the month lacks becomes its last one.
    func changing(_ date: Date, year: Int? = nil, month: Int? = nil, day: Int? = nil, hour: Int? = nil, minute: Int? = nil) -> Date {
        var parts = calendar.dateComponents([.era, .year, .month, .day, .hour, .minute, .second], from: date)
        parts.year = year ?? parts.year
        parts.month = month ?? parts.month
        let wanted = day ?? parts.day ?? 1
        parts.day = 1
        if let first = calendar.date(from: parts) { parts.day = min(wanted, days(inMonth: first)) }
        parts.hour = hour ?? parts.hour
        parts.minute = minute ?? parts.minute
        return calendar.date(from: parts) ?? date
    }
}

// MARK: - Calendar

struct CalendarPicker: View {
    @Binding var selection: Date
    let range: ClosedRange<Date>, dates: DateFormats
    /// The month on show, until the first change that of the selection.
    @State private var shown: Date?
    @State private var choosesMonth = false
    private var month: Date { dates.startOfMonth(shown ?? selection) }
    private func moved(_ months: Int) -> Date? {
        guard let new = dates.calendar.date(byAdding: .month, value: months, to: month), let end = dates.calendar.date(byAdding: .month, value: 1, to: new) else { return nil }
        return new <= range.upperBound && end > range.lowerBound ? new : nil
    }
    private func arrow(_ symbol: String, _ name: String, _ months: Int) -> some View {
        let target = moved(months)
        return Button { withAnimation(.control) { shown = target } } label: { Image(systemName: symbol).font(.system(size: 20, weight: .medium)).frame(width: 44, height: 44).contentShape(Rectangle()) }
            .disabled(target == nil).accessibilityLabel(Text(verbatim: name))
    }
    private func day(_ number: Int) -> some View {
        let calendar = dates.calendar, date = dates.changing(month, day: number)
        let isSelected = calendar.isDate(date, inSameDayAs: selection), isToday = calendar.isDateInToday(date)
        let next = calendar.date(byAdding: .day, value: 1, to: date) ?? date, isAllowed = date <= range.upperBound && next > range.lowerBound
        let color = !isAllowed ? AnyShapeStyle(Color.tertiary) : isSelected && isToday ? AnyShapeStyle(Color.white) : isSelected || isToday ? AnyShapeStyle(TintShapeStyle()) : AnyShapeStyle(Color.primary)
        return Button {
            let time = calendar.dateComponents([.hour, .minute], from: selection)
            selection = dates.changing(date, hour: time.hour, minute: time.minute)
        } label: {
            Text(verbatim: dates.string(date, template: "d")).font(.system(size: 20, weight: isSelected ? .semibold : .regular)).foregroundStyle(color)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background { if isSelected { Circle().fill(.tint).opacity(isToday ? 1 : 0.15).frame(width: 44, height: 44) } }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(!isAllowed)
        .accessibilityLabel(Text(verbatim: dates.string(date, template: "EEEEMMMMd")))
        .accessible { $0.value = isSelected ? "1" : nil }
    }
    var body: some View {
        let month = month, first = (dates.calendar.component(.weekday, from: month) - dates.calendar.firstWeekday + 7) % 7, count = dates.days(inMonth: month)
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Button { withAnimation(.control) { choosesMonth.toggle() } } label: {
                    HStack(spacing: 4) {
                        Text(verbatim: dates.string(month, template: "yMMMM")).font(.system(size: 17, weight: .semibold)).foregroundStyle(choosesMonth ? AnyShapeStyle(TintShapeStyle()) : AnyShapeStyle(Color.primary))
                        Image(systemName: "chevron.forward").font(.system(size: 13, weight: .bold)).rotationEffect(.degrees(choosesMonth ? 90 : 0)).accessibilityHidden(true)
                    }
                    .frame(height: 44).contentShape(Rectangle())
                }
                Spacer(minLength: 0)
                if !choosesMonth { arrow("chevron.backward", "Previous Month", -1); arrow("chevron.forward", "Next Month", 1) }
            }
            .padding(EdgeInsets(top: 0, leading: 8, bottom: 0, trailing: -4))
            if choosesMonth {
                DateWheels(selection: Binding(get: { month }, set: { shown = min(max($0, dates.startOfMonth(range.lowerBound)), range.upperBound) }), components: .date, dates: dates, hidesDay: true)
                    .frame(maxWidth: .infinity, minHeight: 286)
            } else {
                HStack(spacing: 0) { ForEach(Array(dates.weekdays.enumerated()), id: \.offset) { Text(verbatim: $1).font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.tertiary).lineLimit(1).frame(maxWidth: .infinity) } }
                    .frame(height: 22).accessibilityHidden(true)
                // Always six weeks, so that the panel keeps its size.
                VStack(spacing: 0) {
                    ForEach(0..<6, id: \.self) { week in
                        HStack(spacing: 0) {
                            ForEach(0..<7, id: \.self) { column in
                                let number = week * 7 + column - first + 1
                                if number >= 1, number <= count { day(number) } else { Color.clear.frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44) }
                            }
                        }
                    }
                }
                .id(month)
            }
        }
        .padding(EdgeInsets(top: 4, leading: 8, bottom: 8, trailing: 8))
        .animation(nil, value: selection)
    }
}

// MARK: - Wheels

/// One column of a wheel picker. Dragging turns it, and it stops on a row.
struct WheelColumn<Row: View>: View {
    let range: Range<Int>
    /// Whether the last row is followed by the first one.
    var isLooping = false
    @Binding var selection: Int
    @ViewBuilder let row: (Int) -> Row
    /// How far the wheel is turned past the selected row, in rows.
    @State private var turn: CGFloat = 0
    static var height: CGFloat { 213 }
    private static var step: CGFloat { 32 }
    init(range: Range<Int>, isLooping: Bool = false, selection: Binding<Int>, @ViewBuilder row: @escaping (Int) -> Row) { (self.range, self.isLooping, _selection, self.row) = (range, isLooping, selection, row) }
    private func value(_ position: Int) -> Int? {
        if range.contains(position) { return position }
        guard isLooping, !range.isEmpty else { return nil }
        let offset = (position - range.lowerBound) % range.count
        return range.lowerBound + (offset < 0 ? offset + range.count : offset)
    }
    private func move(_ rows: CGFloat, isEnd: Bool) {
        guard !range.isEmpty else { return }
        var place = CGFloat(selection) + turn + rows
        if !isLooping { place = min(max(place, CGFloat(range.lowerBound)), CGFloat(range.upperBound - 1)) }
        let nearest = place.rounded()
        withAnimation(isEnd ? .control : nil) {
            turn = isEnd ? 0 : place - nearest
            if let new = value(Int(nearest)), new != selection { selection = new }
        }
    }
    var body: some View {
        let center = selection, turn = turn
        ZStack {
            ForEach(Array(center - 4...center + 4), id: \.self) { position in
                let offset = position - center
                // The rows sit on a drum that is seen from the front.
                let angle = Double(CGFloat(offset) - turn) * 0.33
                if let value = value(position), abs(angle) < 1.45 {
                    row(value).font(.system(size: 21)).lineLimit(1).frame(maxWidth: .infinity, minHeight: Self.step).contentShape(Rectangle())
                        .onTapGesture { move(CGFloat(offset), isEnd: true) }
                        .scaleEffect(x: 1, y: cos(angle))
                        .opacity(abs(angle) < 0.17 ? 1 : 0.45 * cos(angle))
                        .offset(y: Self.height / 2 * sin(angle))
                }
            }
        }
        .frame(height: Self.height).clipped().contentShape(Rectangle())
        .interactive { $0.settlesOnTargets = true; $0.onScroll = { move(-$0.height / Self.step, isEnd: $1) } }
    }
}
/// The gray bar behind the selected rows.
struct WheelBand: View { var body: some View { RoundedRectangle(cornerRadius: 8).fill(Color.tertiaryFill).frame(height: 34) } }

struct DateWheels: View {
    @Binding var selection: Date
    let components: DatePickerComponents, dates: DateFormats
    var hidesDay = false
    private func part(_ component: Calendar.Component) -> Int { dates.calendar.component(component, from: selection) }
    private func column(_ name: String, _ range: Range<Int>, isLooping: Bool = true, _ current: Int, _ set: @escaping (Int) -> Void, _ text: @escaping (Int) -> String) -> some View {
        WheelColumn(range: range, isLooping: isLooping, selection: Binding(get: { current }, set: set)) { Text(verbatim: text($0)) }
            .accessible { $0.element = .ignoreChildren; $0.role = "slider"; $0.label = name; $0.value = text(current) }
    }
    var body: some View {
        HStack(spacing: 0) {
            if components.contains(.date) {
                if components.contains(.hourAndMinute) {
                    // With a time next to it, the date is a single column of days.
                    let calendar = dates.calendar, base = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0)), today = calendar.dateComponents([.day], from: base, to: calendar.startOfDay(for: selection)).day ?? 0
                    let date = { calendar.date(byAdding: .day, value: $0, to: base) ?? base }
                    column("Date", (today - 5000)..<(today + 5000), isLooping: false, today, { let p = calendar.dateComponents([.year, .month, .day], from: date($0)); selection = dates.changing(selection, year: p.year, month: p.month, day: p.day) }) { dates.string(date($0), template: "EEEMMMd") }
                        .frame(minWidth: 120).layoutPriority(1)
                } else {
                    ForEach(dates.dateOrder.filter { !hidesDay || $0 != "d" }, id: \.self) { letter in
                        switch letter {
                        case "M": column("Month", 1..<(dates.months.count + 1), part(.month), { selection = dates.changing(selection, month: $0) }) { dates.months.indices.contains($0 - 1) ? dates.months[$0 - 1] : "\($0)" }.frame(minWidth: 116)
                        case "d": column("Day", 1..<(dates.days(inMonth: selection) + 1), part(.day), { selection = dates.changing(selection, day: $0) }) { "\($0)" }.frame(minWidth: 44)
                        default: column("Year", 1..<10000, isLooping: false, part(.year), { selection = dates.changing(selection, year: $0) }) { "\($0)" }.frame(minWidth: 70)
                        }
                    }
                }
            }
            if components.contains(.hourAndMinute) {
                let hour = part(.hour)
                if dates.uses12Hours {
                    column("Hour", 1..<13, (hour + 11) % 12 + 1, { selection = dates.changing(selection, hour: $0 % 12 + (hour >= 12 ? 12 : 0)) }) { "\($0)" }
                } else { column("Hour", 0..<24, hour, { selection = dates.changing(selection, hour: $0) }) { String(format: "%02d", $0) } }
                column("Minute", 0..<60, part(.minute), { selection = dates.changing(selection, minute: $0) }) { String(format: "%02d", $0) }
                if dates.uses12Hours {
                    let halves = dates.halves
                    column("AM/PM", 0..<2, isLooping: false, hour >= 12 ? 1 : 0, { selection = dates.changing(selection, hour: hour % 12 + $0 * 12) }) { halves[$0] }
                }
            }
        }
        .padding(.horizontal, 8).background { WheelBand().padding(.horizontal, 8) }
    }
}
