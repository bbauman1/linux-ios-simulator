import Foundation

public struct DatePickerComponents: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let hourAndMinute = Self(rawValue: 1), date = Self(rawValue: 2)
}
public enum _DatePickerStyleKind: Sendable { case automatic, compact, graphical, wheel }
private struct DatePickerStyleKey: EnvironmentKey { static var defaultValue: AnyDatePickerStyle { AnyDatePickerStyle() } }
extension EnvironmentValues { var datePickerStyle: AnyDatePickerStyle { get { self[DatePickerStyleKey.self] } set { self[DatePickerStyleKey.self] = newValue } } }

public struct DatePicker<Label: View>: View {
    public typealias Components = DatePickerComponents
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
    @Environment(\.stacksControls) private var isStacked
    @Environment(\.isInList) private var isInList
    @Environment(\.usesGlass) private var usesGlass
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
    private func field(_ string: String, _ isOpen: Binding<Bool>, name: String? = nil) -> some View {
        Text(verbatim: string).foregroundStyle(!isEnabled ? AnyShapeStyle(Color.tertiary) : isOpen.wrappedValue ? AnyShapeStyle(TintShapeStyle()) : AnyShapeStyle(ForegroundStyle()))
            .lineLimit(1).fixedSize().padding(EdgeInsets(top: typeSize.isAccessibilitySize ? 7 : 0, leading: 12, bottom: typeSize.isAccessibilitySize ? 7 : 0, trailing: 12)).frame(minHeight: isInList && !isStacked ? 34.67 : 36).background(Color.fill.opacity(0.6), in: RoundedRectangle(cornerRadius: usesGlass ? 17 : 6))
            .contentShape(Rectangle())
            // Not a button, because only the field itself opens it, not the whole list row.
            .onTapGesture { isOpen.wrappedValue = true }
            .accessible { $0.element = .combineChildren; $0.role = "button"; if let name { ($0.label, $0.value) = (name, string) } }
    }
    @ViewBuilder private var content: some View {
        let dates = dates, limited = Binding(get: { selection }, set: { selection = min(max($0, range.lowerBound), range.upperBound) })
        switch style.kind {
        case .automatic, .compact:
            LabeledRow(title: label, control: HStack(spacing: 4) {
                if components.contains(.date) {
                    field(dates.string(selection, date: .medium), $showsDate, name: components.contains(.hourAndMinute) ? nil : "Date Picker")
                }
                if components.contains(.hourAndMinute) {
                    field(dates.string(selection, time: .short), $showsTime, name: components.contains(.date) ? nil : "Time Picker")
                }
            }
            // Both hang from the whole control.
            .floating(isPresented: $showsDate, width: 320, gap: -12, glassRadius: 28.5) { CalendarPicker(selection: limited, range: range, dates: dates, isPopup: true) }
            .floating(isPresented: $showsTime, width: 232, gap: -12, glassRadius: 28.5) { DateWheels(selection: limited, components: .hourAndMinute, dates: dates, height: 172, isOnGlass: true).padding(EdgeInsets(top: 16, leading: 7, bottom: 16, trailing: 7)) }, isRoomy: true)
        case .graphical:
            VStack(spacing: 0) {
                // On iOS 27 the calendar keeps a distance from the leading side only.
                if components.contains(.date) { CalendarPicker(selection: limited, range: range, dates: dates).padding(.leading, usesGlass ? 8 : 0) }
                if components.contains(.hourAndMinute) {
                    if components.contains(.date) { Divider() }
                    HStack {
                        Text(verbatim: "Time")
                        Spacer()
                        field(dates.string(selection, time: .short), $showsTime, name: components.contains(.date) ? nil : "Time Picker")
                            .floating(isPresented: $showsTime, width: 232, gap: -12, glassRadius: 28.5) { DateWheels(selection: limited, components: .hourAndMinute, dates: dates, height: 172, isOnGlass: true).padding(EdgeInsets(top: 16, leading: 7, bottom: 16, trailing: 7)) }
                    }
                    .padding(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
            }
        case .wheel: LabeledRow(title: label, control: DateWheels(selection: limited, components: components, dates: dates, limits: range).frame(width: 320))
        }
    }
    public var body: some View {
        if let make = style.make {
            make(DatePickerStyleConfiguration(label: StyleContent(view: AnyView(label)), selection: $selection, minimumDate: range.lowerBound == .distantPast ? nil : range.lowerBound,
                                              maximumDate: range.upperBound == .distantFuture ? nil : range.upperBound, displayedComponents: components))
        } else if isInList { content } else { content.accessibilityElement(children: .contain).accessibilityLabel(label as? Text ?? Text(verbatim: "Date Picker")) }
    }
}
extension DatePicker where Label == Text {
    public init(_ title: LocalizedStringKey, selection: Binding<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) { self.init(selection: selection, displayedComponents: displayedComponents) { Text(title) } }
    public init(_ title: LocalizedStringKey, selection: Binding<Date>, in range: ClosedRange<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) { self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, selection: Binding<Date>, in range: ClosedRange<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) { self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) } }
    public init(_ title: LocalizedStringKey, selection: Binding<Date>, in range: PartialRangeFrom<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) { self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, selection: Binding<Date>, in range: PartialRangeFrom<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) { self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) } }
    public init(_ title: LocalizedStringKey, selection: Binding<Date>, in range: PartialRangeThrough<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) { self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, selection: Binding<Date>, in range: PartialRangeThrough<Date>, displayedComponents: DatePickerComponents = [.hourAndMinute, .date]) { self.init(selection: selection, in: range, displayedComponents: displayedComponents) { Text(title) } }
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
    private struct Kind: Hashable { let calendar: Calendar, locale: Locale, date: DateFormatter.Style, time: DateFormatter.Style, template: String? }
    nonisolated(unsafe) private static var made: [Kind: DateFormatter] = [:]
    private static let lock = NSLock()
    /// Making one takes longer than a hundred texts with it, and a calendar asks for a text for each day whenever it moves.
    private func formatter(date: DateFormatter.Style = .none, time: DateFormatter.Style = .none, template: String? = nil) -> DateFormatter {
        let kind = Kind(calendar: calendar, locale: locale, date: date, time: time, template: template)
        Self.lock.lock()
        defer { Self.lock.unlock() }
        if let known = Self.made[kind] { return known }
        let formatter = DateFormatter()
        (formatter.calendar, formatter.locale, formatter.timeZone) = (calendar, locale, calendar.timeZone)
        (formatter.dateStyle, formatter.timeStyle) = (date, time)
        if let template { formatter.setLocalizedDateFormatFromTemplate(template) }
        if Self.made.count >= 50 { Self.made = [:] }
        Self.made[kind] = formatter
        return formatter
    }
    func string(_ date: Date, date dateStyle: DateFormatter.Style = .none, time: DateFormatter.Style = .none) -> String {
        formatter(date: dateStyle, time: time).string(from: date)
    }
    func string(_ date: Date, template: String) -> String {
        formatter(template: template).string(from: date)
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

/// A month at a time. All sizes are measured from iOS 18.0.
struct CalendarPicker: View {
    let range: ClosedRange<Date>, dates: DateFormats
    /// A date in the month to start with.
    let start: Date
    /// In a pop-up the content keeps a distance from the sides.
    var isPopup = false
    /// Nil fills the space there is.
    var height: CGFloat? = CalendarHeight.usual
    let isSelected: (Date) -> Bool, choose: (Date) -> Void
    /// The month on show, until the first change that of `start`.
    @State private var shown: Date?
    @State private var choosesMonth = false
    @State private var movesForward = true
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.colorScheme) private var colorScheme
    private var month: Date { dates.startOfMonth(shown ?? start) }
    private func moved(_ months: Int) -> Date? {
        guard let new = dates.calendar.date(byAdding: .month, value: months, to: month), let end = dates.calendar.date(byAdding: .month, value: 1, to: new) else { return nil }
        return new <= range.upperBound && end > range.lowerBound ? new : nil
    }
    private func arrow(_ symbol: String, _ name: String, _ months: Int) -> some View {
        let target = moved(months)
        return Button { movesForward = months > 0; withAnimation(.easeInOut(duration: 0.3)) { shown = target } } label: { Image(systemName: symbol).font(.system(size: 20, weight: .semibold)).offset(x: usesGlass ? (months > 0 ? 1.17 : -1.17) : 0).frame(width: 43.33, height: 37.67).contentShape(Rectangle()) }
            .disabled(target == nil).accessibilityLabel(Text(verbatim: name))
    }
    private func day(_ number: Int, height: CGFloat) -> some View {
        let calendar = dates.calendar, date = dates.changing(month, day: number)
        let isSelected = isSelected(date), isToday = calendar.isDateInToday(date)
        let next = calendar.date(byAdding: .day, value: 1, to: date) ?? date, isAllowed = date <= range.upperBound && next > range.lowerBound
        let color = !isAllowed ? AnyShapeStyle(usesGlass && isPopup ? Color.primary.opacity(colorScheme == .dark ? 0.17 : 0.25) : Color.quaternary) : isSelected && !isToday && usesGlass ? AnyShapeStyle(colorScheme == .dark ? Color.black : Color.white) : isSelected && isToday ? AnyShapeStyle(Color.white) : isSelected || isToday ? AnyShapeStyle(TintShapeStyle()) : AnyShapeStyle(Color.primary)
        let side = min(height, 44)
        return Text(verbatim: dates.string(date, template: "d")).font(.system(size: 20, weight: isSelected ? .semibold : .regular)).foregroundStyle(color)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background { if isSelected { Circle().fill(usesGlass && !isToday ? AnyShapeStyle(Color.primary) : AnyShapeStyle(TintShapeStyle())).opacity(isToday || usesGlass ? 1 : 0.12).frame(width: side, height: side) } }
            .contentShape(Rectangle())
            .interactive { $0.isEnabled = isAllowed; $0.onTap = { choose(date) } }
            .accessible {
                ($0.element, $0.role, $0.label) = (.containChildren, "button", dates.string(date, template: "EEEEMMMMd"))
                $0.value = isSelected ? "1" : nil
                $0.isDisabled = !isAllowed
            }
    }
    private var header: some View {
        HStack(spacing: 0) {
            Button { withAnimation(.easeInOut(duration: 0.25)) { choosesMonth.toggle() } } label: {
                HStack(spacing: 5) {
                    Text(verbatim: dates.string(month, template: "yMMMM")).font(.system(size: 17, weight: .semibold)).foregroundStyle(choosesMonth ? AnyShapeStyle(TintShapeStyle()) : AnyShapeStyle(Color.primary))
                    Image(systemName: "chevron.forward").font(.system(size: 13, weight: .bold)).rotationEffect(.degrees(choosesMonth ? 90 : 0)).accessibilityHidden(true)
                }
                .padding(.horizontal, 4).frame(height: 37.67).contentShape(Rectangle())
            }
            .accessibilityLabel(Text(verbatim: choosesMonth ? "Hide year picker" : "Show year picker"))
            Spacer(minLength: 0)
            if !choosesMonth {
                HStack(spacing: 0) { arrow("chevron.backward", "Previous Month", -1); arrow("chevron.forward", "Next Month", 1) }
                    .transformEnvironment(\.tint) { if usesGlass, isPopup { $0 = AnyShapeStyle(Color.primary) } }
            }
        }
        .padding(EdgeInsets(top: 0, leading: isPopup ? 16 : 8, bottom: 0, trailing: isPopup ? 2 : -6))
        .accessible { $0.element = .containChildren; $0.label = "Month"; $0.value = dates.string(month, template: "yMMMM") }
    }
    private var weekdays: some View {
        ForEach(Array(dates.weekdays.enumerated()), id: \.offset) { Text(verbatim: $1).font(.system(size: 13, weight: .semibold)).foregroundStyle(!usesGlass ? Color.tertiary : isPopup ? Color.primary.opacity(colorScheme == .dark ? 0.345 : 0.4) : Color.secondary).lineLimit(1) }
    }
    var body: some View {
        let month = month, first = (dates.calendar.component(.weekday, from: month) - dates.calendar.firstWeekday + 7) % 7, count = dates.days(inMonth: month)
        VStack(spacing: 0) {
            header.padding(.top, 16)
            if choosesMonth {
                DateWheels(selection: Binding(get: { month }, set: { shown = min(max($0, dates.startOfMonth(range.lowerBound)), range.upperBound) }), components: .date, dates: dates, hidesDay: true, limits: range)
                    .padding(EdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8))
                    .frame(maxHeight: .infinity).padding(.bottom, 8)  // 37.83 below the header in a calendar of the usual height
            } else {
                GeometryReader { area in
                    // The weeks share the height, so a month with fewer of them has taller rows.
                    let weeks = (first + count + 6) / 7, inset: CGFloat = isPopup ? 10.33 : 0
                    let below = height == nil ? area.windowBottomInset + (area.windowBottomInset > 0 ? usesGlass ? 15.67 : 14 : 0) : 0
                    let exact = (area.size.width - 2 * inset) / 7, column = (exact * 3).rounded(.down) / 3, row = ((area.size.height - below - 15.67 - 2.33) / CGFloat(weeks) * 3 + 0.01).rounded(.down) / 3
                    // On iOS 27 only the days sit on whole pixels, not the names above them.
                    HStack(spacing: 0) { weekdays.frame(width: usesGlass ? exact : column) }.frame(height: 15.67).padding(.leading, inset).accessibilityHidden(true)
                    ZStack(alignment: .topLeading) {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(0..<weeks, id: \.self) { week in
                                HStack(spacing: 0) {
                                    ForEach(0..<7, id: \.self) { place in
                                        let number = week * 7 + place - first + 1
                                        Group { if number >= 1, number <= count { day(number, height: row) } else { Color.clear } }.frame(width: column, height: row)
                                    }
                                }
                            }
                        }
                        .id(month)
                        .transition(.asymmetric(insertion: .move(edge: movesForward ? .trailing : .leading), removal: .move(edge: movesForward ? .leading : .trailing)))
                    }
                    .frame(width: area.size.width, height: max(area.size.height - 15.67, 0), alignment: .topLeading).clipped()
                    .padding(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0)).offset(x: inset, y: 16.67)
                }
                .padding(EdgeInsets(top: 16, leading: 0, bottom: isPopup ? 16 : 8, trailing: 0))
            }
        }
        .modifier(CalendarFrame(height: height))
    }
}
/// A calendar in the page is as high as its width asks for.
struct CalendarHeight: Layout {
    static let usual: CGFloat = 353.33
    /// Measured on iOS 18.0 and 27.2: 361 points wide is 353.33 high, 362 is 354 and 370 is 359.67. On an iPad with iOS 18.0 it gets no wider than 391, in the middle, and is 375.5 high.
    static let widest: CGFloat = 391
    static func height(width: CGFloat) -> CGFloat { width >= widest ? 375.5 : ((usual + (width - 361) * 0.704) * 3).rounded() / 3 }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 361
        return CGSize(width: width, height: Self.height(width: max(width, 320)))
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let width = min(bounds.width, Self.widest)
        for view in subviews { view.place(at: CGPoint(x: bounds.minX + (bounds.width - width) / 2, y: bounds.minY), proposal: ProposedViewSize(width: width, height: bounds.height)) }
    }
}
private struct CalendarFrame: ViewModifier {
    let height: CGFloat?
    @ViewBuilder func body(content: Content) -> some View {
        if height == CalendarHeight.usual { CalendarHeight { content } } else { content.frame(height: height) }
    }
}
extension CalendarPicker {
    /// For one date, which keeps its time of day.
    init(selection: Binding<Date>, range: ClosedRange<Date>, dates: DateFormats, isPopup: Bool = false) {
        let current = selection.wrappedValue
        self.init(range: range, dates: dates, start: current, isPopup: isPopup, height: isPopup ? 332 : CalendarHeight.usual, isSelected: { dates.calendar.isDate($0, inSameDayAs: current) }, choose: {
            let time = dates.calendar.dateComponents([.hour, .minute], from: current)
            selection.wrappedValue = dates.changing($0, hour: time.hour, minute: time.minute)
        })
    }
}

/// Chooses any number of days.
public struct MultiDatePicker<Label: View>: View {
    @Binding var selection: Set<DateComponents>
    let range: ClosedRange<Date>, label: Label
    @Environment(\.locale) private var locale
    @Environment(\.timeZone) private var timeZone
    @Environment(\.calendar) private var calendar
    private init(_ selection: Binding<Set<DateComponents>>, _ range: ClosedRange<Date>, _ label: Label) { (_selection, self.range, self.label) = (selection, range, label) }
    public init(selection: Binding<Set<DateComponents>>, @ViewBuilder label: () -> Label) { self.init(selection, .distantPast ... .distantFuture, label()) }
    public init(selection: Binding<Set<DateComponents>>, in bounds: Range<Date>, @ViewBuilder label: () -> Label) { self.init(selection, bounds.lowerBound ... max(bounds.upperBound.addingTimeInterval(-1), bounds.lowerBound), label()) }
    public init(selection: Binding<Set<DateComponents>>, in bounds: PartialRangeFrom<Date>, @ViewBuilder label: () -> Label) { self.init(selection, bounds.lowerBound ... max(bounds.lowerBound, .distantFuture), label()) }
    public init(selection: Binding<Set<DateComponents>>, in bounds: PartialRangeUpTo<Date>, @ViewBuilder label: () -> Label) { self.init(selection, min(bounds.upperBound, .distantPast) ... bounds.upperBound.addingTimeInterval(-1), label()) }
    public var body: some View {
        let dates = DateFormats(calendar: calendar, locale: locale, timeZone: timeZone)
        func same(_ date: Date) -> Set<DateComponents> {
            let day = dates.calendar.dateComponents([.year, .month, .day], from: date)
            return selection.filter { $0.year == day.year && $0.month == day.month && $0.day == day.day }
        }
        // It opens at today, not at the selection.
        return CalendarPicker(range: range, dates: dates, start: min(max(Date(), range.lowerBound), range.upperBound), height: nil, isSelected: { !same($0).isEmpty }, choose: { date in
            let known = same(date)
            if known.isEmpty { selection.insert(dates.calendar.dateComponents([.calendar, .era, .year, .month, .day], from: date)) } else { selection.subtract(known) }
        }).accessibilityElement(children: .contain)
    }
}
extension MultiDatePicker where Label == Text {
    public init(_ title: LocalizedStringKey, selection: Binding<Set<DateComponents>>) { self.init(selection: selection) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, selection: Binding<Set<DateComponents>>) { self.init(selection: selection) { Text(title) } }
    public init(_ title: LocalizedStringKey, selection: Binding<Set<DateComponents>>, in bounds: Range<Date>) { self.init(selection: selection, in: bounds) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, selection: Binding<Set<DateComponents>>, in bounds: Range<Date>) { self.init(selection: selection, in: bounds) { Text(title) } }
    public init(_ title: LocalizedStringKey, selection: Binding<Set<DateComponents>>, in bounds: PartialRangeFrom<Date>) { self.init(selection: selection, in: bounds) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, selection: Binding<Set<DateComponents>>, in bounds: PartialRangeFrom<Date>) { self.init(selection: selection, in: bounds) { Text(title) } }
    public init(_ title: LocalizedStringKey, selection: Binding<Set<DateComponents>>, in bounds: PartialRangeUpTo<Date>) { self.init(selection: selection, in: bounds) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, selection: Binding<Set<DateComponents>>, in bounds: PartialRangeUpTo<Date>) { self.init(selection: selection, in: bounds) { Text(title) } }
}

// MARK: - Wheels

/// One column of a wheel picker. Dragging turns it, and it stops on a row.
struct WheelColumn<Row: View>: View {
    let range: Range<Int>
    /// Whether the last row is followed by the first one.
    var isLooping = false
    @Binding var selection: Int
    let alignment: Alignment
    /// Rows outside a picker's limits are fainter.
    var isAllowed: (Int) -> Bool = { _ in true }
    @ViewBuilder let row: (Int) -> Row
    /// How far the wheel is turned past the selected row, in rows.
    @State private var turn: CGFloat = 0
    @State private var turns = 0
    /// How far text outside the band moves to the leading side. The hours shrink that way on iOS.
    var shift: CGFloat = 0
    @Environment(\.usesGlass) private var usesGlass
    private static var step: CGFloat { 32 }
    init(range: Range<Int>, isLooping: Bool = false, selection: Binding<Int>, alignment: Alignment = .center, shift: CGFloat = 0, isAllowed: @escaping (Int) -> Bool = { _ in true }, @ViewBuilder row: @escaping (Int) -> Row) {
        self.shift = shift
        (self.range, self.isLooping, _selection, self.alignment, self.isAllowed, self.row) = (range, isLooping, selection, alignment, isAllowed, row)
    }
    private func value(_ position: Int) -> Int? {
        if range.contains(position) { return position }
        guard isLooping, !range.isEmpty else { return nil }
        let offset = (position - range.lowerBound) % range.count
        return range.lowerBound + (offset < 0 ? offset + range.count : offset)
    }
    /// A turning wheel keeps its picker's value. It changes once the wheel rests, as on iOS.
    private func move(_ rows: CGFloat, isEnd: Bool, isFlick: Bool = false) {
        guard !range.isEmpty else { return }
        turns += 1
        let from = CGFloat(selection) + turn
        // A thrown wheel stops once it turns slower than 10 points per second, so 5 points early.
        var place = from + (isFlick ? (rows < 0 ? min(rows + 5 / Self.step, 0) : max(rows - 5 / Self.step, 0)) : rows)
        if !isLooping { place = min(max(place, CGFloat(range.lowerBound)), CGFloat(range.upperBound - 1)) }
        guard isEnd else { turn = place - CGFloat(selection); return }
        let target = Int(place.rounded()), own = turns, distance = CGFloat(target) - from
        // Measured in test-apps/10-calendar-swiftui, after a slow drag and after a flick.
        let animation = isFlick && distance * rows > 0 ? Animation(WheelCoast(distance: abs(distance) * Self.step)) : .spring(response: 0.217, dampingFraction: 1)
        withAnimation(animation) { turn = CGFloat(target - selection) }
        guard target != selection else { return }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64((isFlick ? animation.duration : 0.24) * 1e9))
            // A finger that turns it again in the meantime sets the value when it lets go.
            guard turns == own else { return }
            let new = value(target)
            // From a value outside the picker's limits the wheel turns back to the nearest one inside.
            withAnimation(new.map(isAllowed) == false ? .control : nil) {
                turn = 0
                if let new, new != selection { selection = new }
            }
        }
    }
    var body: some View {
        WheelRows(place: CGFloat(selection) + turn) { place in
            let center = Int(place.rounded())
            ForEach(Array(center - 5...center + 5), id: \.self) { position in
                let distance = CGFloat(position) - place, isChosen = abs(distance) < 0.5
                if let value = value(position) {
                    row(value).font(.system(size: isChosen ? 23.5 : 21.15)).lineLimit(1).fixedSize().padding(.trailing, isChosen ? 0 : shift)
                        .frame(maxWidth: .infinity, minHeight: Self.step, alignment: alignment).contentShape(Rectangle())
                        .onTapGesture { move(CGFloat(position) - CGFloat(selection) - turn, isEnd: true) }.testDetails(.init(selected: isChosen))
                        .modifyItems { WheelRowItem($0, id: $1, env: $2, rows: distance, rowHeight: Self.step, opacity: isChosen ? (usesGlass ? 1 : 0.79) : isAllowed(value) ? 0.36 : 0.12) }
                }
            }
        }
        .frame(maxHeight: .infinity).clipped().contentShape(Rectangle())
        .interactive { $0.settlesOnTargets = true; $0.onScroll = { move(-$0.height / Self.step, isEnd: $1, isFlick: $1 && $0.height != 0) } }
        .testContainer("pickerWheel")
    }
}
/// Works the rows out anew for every place that the wheel passes.
private struct WheelRows<Rows: View>: View, Animatable {
    var place: CGFloat
    @ViewBuilder let rows: (CGFloat) -> Rows
    nonisolated var animatableData: CGFloat { get { place } set { place = newValue } }
    var body: some View { ZStack { rows(place) } }
}
/// How a scroll view slows down that was thrown to end exactly `distance` points further on.
private struct WheelCoast: CustomAnimation {
    let distance: Double
    func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? {
        let part = (1 + 5 / distance) * (1 - exp(time * log(0.998) * 1000))
        return part < 1 ? value.scaled(by: part) : nil
    }
}
/// The gray bar behind the selected rows. On iOS 27 it is a capsule in front of them.
private struct WheelBand: ViewModifier {
    let inset: CGFloat, isOnGlass: Bool
    @Environment(\.usesGlass) private var usesGlass
    func body(content: Content) -> some View {
        content.background { if !usesGlass { RoundedRectangle(cornerRadius: 8).fill(Color.tertiaryFill.opacity(0.8)).frame(height: 34).padding(.horizontal, inset) } }
            .overlay { if usesGlass { Capsule(style: .circular).fill(isOnGlass ? Color.adaptive(0x000000, 0xFFFFFF, 0.08, 0.085) : Color.quaternaryFill).frame(height: 34).padding(.horizontal, inset).allowsHitTesting(false).accessibilityHidden(true) } }
    }
}
extension View { func wheelBand(inset: CGFloat = 0, isOnGlass: Bool = false) -> some View { modifier(WheelBand(inset: inset, isOnGlass: isOnGlass)) } }

struct DateWheels: View {
    @Binding var selection: Date
    let components: DatePickerComponents, dates: DateFormats
    var hidesDay = false
    var height: CGFloat = 216, isOnGlass = false
    var limits: ClosedRange<Date> = .distantPast ... .distantFuture
    private func isAllowed(_ year: Int, _ month: Int) -> Bool {
        let calendar = dates.calendar, start = dates.startOfMonth(dates.changing(selection, year: year, month: month, day: 1))
        return start <= limits.upperBound && (calendar.date(byAdding: .month, value: 1, to: start) ?? start) > limits.lowerBound
    }
    private func part(_ component: Calendar.Component) -> Int { dates.calendar.component(component, from: selection) }
    private func column(_ name: String, _ range: Range<Int>, isLooping: Bool = true, width: CGFloat, alignment: Alignment = .center, inset: CGFloat = 0, shift: CGFloat = 0, isAllowed: @escaping (Int) -> Bool = { _ in true }, _ current: Int, _ set: @escaping (Int) -> Void, _ text: @escaping (Int) -> String) -> some View {
        WheelColumn(range: range, isLooping: isLooping, selection: Binding(get: { current }, set: set), alignment: alignment, shift: shift, isAllowed: isAllowed) { Text(verbatim: text($0)).padding(.trailing, inset) }
            .accessible { $0.element = .ignoreChildren; $0.role = "slider"; $0.label = name; $0.value = text(current) }
            .frame(width: width)
    }
    var body: some View {
        HStack(spacing: 5) {
            if components.contains(.date) {
                if components.contains(.hourAndMinute) {
                    // With a time next to it, the date is a single column of days.
                    let calendar = dates.calendar, base = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0)), today = calendar.dateComponents([.day], from: base, to: calendar.startOfDay(for: selection)).day ?? 0
                    let date = { calendar.date(byAdding: .day, value: $0, to: base) ?? base }
                    column("Date", (today - 5000)..<(today + 5000), isLooping: false, width: 135, alignment: .trailing, inset: 12, isAllowed: { limits.contains(date($0)) || calendar.isDate(date($0), inSameDayAs: limits.lowerBound) }, today, { let p = calendar.dateComponents([.year, .month, .day], from: date($0)); selection = dates.changing(selection, year: p.year, month: p.month, day: p.day) }) { dates.string(date($0), template: "EEEMMMd").replacingOccurrences(of: ",", with: "") }
                } else {
                    ForEach(dates.dateOrder.filter { !hidesDay || $0 != "d" }, id: \.self) { letter in
                        switch letter {
                        case "M": column("Month", 1..<(dates.months.count + 1), width: 133, alignment: .leading, isAllowed: { isAllowed(part(.year), $0) }, part(.month), { selection = dates.changing(selection, month: $0) }) { dates.months.indices.contains($0 - 1) ? dates.months[$0 - 1] : "\($0)" }
                        case "d": column("Day", 1..<(dates.days(inMonth: selection) + 1), width: 45, alignment: .trailing, part(.day), { selection = dates.changing(selection, day: $0) }) { "\($0)" }
                        default: column("Year", 1..<10000, isLooping: false, width: 75, isAllowed: { isAllowed($0, part(.month)) }, part(.year), { selection = dates.changing(selection, year: $0) }) { "\($0)" }
                        }
                    }
                }
            }
            if components.contains(.hourAndMinute) {
                let hour = part(.hour), isAlone = !components.contains(.date), hourWidth: CGFloat = isAlone ? 55 : 45
                if dates.uses12Hours {
                    column("Hour", 1..<13, width: hourWidth, alignment: .trailing, inset: hourWidth - 28, shift: 2.8, (hour + 11) % 12 + 1, { selection = dates.changing(selection, hour: $0 % 12 + (hour >= 12 ? 12 : 0)) }) { "\($0)" }
                } else { column("Hour", 0..<24, width: hourWidth, alignment: .trailing, inset: hourWidth - 28, shift: 2.8, hour, { selection = dates.changing(selection, hour: $0) }) { String(format: "%02d", $0) } }
                column("Minute", 0..<60, width: 50, part(.minute), { selection = dates.changing(selection, minute: $0) }) { String(format: "%02d", $0) }
                if dates.uses12Hours {
                    let halves = dates.halves
                    column("AM/PM", 0..<2, isLooping: false, width: isAlone ? 65 : 51, hour >= 12 ? 1 : 0, { selection = dates.changing(selection, hour: hour % 12 + $0 * 12) }) { halves[$0] }
                }
            }
        }
        .frame(maxWidth: .infinity).frame(height: height).wheelBand(inset: hidesDay ? 0 : 9, isOnGlass: isOnGlass).wheelPicker()
    }
}
