import UIKit

/// One date control per page, chosen with `-page inline|compact|wheels|multiple`. Dates are fixed in 2025, so today never shows.
final class CalendarViewController: UIViewController, UICalendarSelectionMultiDateDelegate, UICalendarViewDelegate {
    private static func date(_ month: Int, _ day: Int) -> DateComponents {
        DateComponents(calendar: .current, year: 2025, month: month, day: day, hour: 14, minute: 30)
    }

    private let picker = UIDatePicker()
    private let status = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        status.accessibilityIdentifier = "status"
        status.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(status)
        NSLayoutConstraint.activate([
            status.topAnchor.constraint(equalTo: view.topAnchor, constant: 80),
            status.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
        ])

        switch UserDefaults.standard.string(forKey: "page") {
        case "multiple": addCalendar()
        case "compact": addPicker(style: .compact, mode: .dateAndTime)
        case "wheels": addPicker(style: .wheels, mode: .dateAndTime)
        default: addPicker(style: .inline, mode: .date)
        }
    }

    private func addPicker(style: UIDatePickerStyle, mode: UIDatePicker.Mode) {
        picker.datePickerMode = mode
        picker.preferredDatePickerStyle = style
        picker.minimumDate = Self.date(3, 5).date
        picker.maximumDate = Self.date(6, 20).date
        picker.date = Self.date(3, 18).date!
        picker.accessibilityIdentifier = "picker"
        picker.addAction(UIAction { [weak self] _ in self?.showPickedDate() }, for: .valueChanged)
        place(picker, fillsWidth: style != .compact)
        showPickedDate()
    }

    private func showPickedDate() {
        status.text = picker.date.formatted(date: .abbreviated, time: picker.datePickerMode == .date ? .omitted : .shortened)
    }

    private func addCalendar() {
        let calendar = UICalendarView()
        calendar.calendar = .current
        calendar.locale = Locale(identifier: "en_US")
        calendar.availableDateRange = DateInterval(start: Self.date(3, 5).date!, end: Self.date(6, 20).date!)
        calendar.visibleDateComponents = DateComponents(calendar: .current, year: 2025, month: 3)
        calendar.delegate = self
        calendar.accessibilityIdentifier = "picker"
        let selection = UICalendarSelectionMultiDate(delegate: self)
        selection.selectedDates = [11, 12, 20].map { DateComponents(calendar: .current, year: 2025, month: 3, day: $0) }
        calendar.selectionBehavior = selection
        place(calendar, fillsWidth: true)
        status.text = "3 dates"
    }

    private func place(_ control: UIView, fillsWidth: Bool) {
        control.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(control)
        NSLayoutConstraint.activate([
            control.topAnchor.constraint(equalTo: status.bottomAnchor, constant: 24),
            control.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
        ])
        if fillsWidth { control.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16).isActive = true }
    }

    func multiDateSelection(_ selection: UICalendarSelectionMultiDate, didSelectDate dateComponents: DateComponents) { count(selection) }
    func multiDateSelection(_ selection: UICalendarSelectionMultiDate, didDeselectDate dateComponents: DateComponents) { count(selection) }
    private func count(_ selection: UICalendarSelectionMultiDate) { status.text = "\(selection.selectedDates.count) dates" }

    func calendarView(_ calendarView: UICalendarView, decorationFor dateComponents: DateComponents) -> UICalendarView.Decoration? {
        dateComponents.month == 3 && dateComponents.day == 26 ? .default(color: .systemRed, size: .large) : nil
    }
}
