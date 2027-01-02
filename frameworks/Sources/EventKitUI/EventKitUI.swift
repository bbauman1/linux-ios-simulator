@_exported import EventKit
@_exported import UIKit

// Three screens over EventKit's store: an event, a form to add or change one, and a list of calendars to choose from.

public enum EKEventViewAction: Int, Sendable { case done, responded, deleted }
public enum EKEventEditViewAction: Int, Sendable { case canceled, saved, deleted; public static var cancelled: Self { .canceled } }
public enum EKCalendarChooserSelectionStyle: Int, Sendable { case single, multiple }
public enum EKCalendarChooserDisplayStyle: Int, Sendable { case allCalendars, writableCalendarsOnly }

@preconcurrency @MainActor public protocol EKEventViewDelegate: NSObjectProtocol { func eventViewController(_ controller: EKEventViewController, didCompleteWith action: EKEventViewAction) }
@preconcurrency @MainActor public protocol EKEventEditViewDelegate: NSObjectProtocol {
  func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction)
  func eventEditViewControllerDefaultCalendar(forNewEvents controller: EKEventEditViewController) -> EKCalendar
}
extension EKEventEditViewDelegate {
  public func eventEditViewControllerDefaultCalendar(forNewEvents controller: EKEventEditViewController) -> EKCalendar { controller.eventStore?.defaultCalendarForNewEvents ?? EKCalendar(for: .event, eventStore: controller.eventStore ?? EKEventStore()) }
}
@preconcurrency @MainActor public protocol EKCalendarChooserDelegate: NSObjectProtocol {
  func calendarChooserSelectionDidChange(_ calendarChooser: EKCalendarChooser)
  func calendarChooserDidFinish(_ calendarChooser: EKCalendarChooser)
  func calendarChooserDidCancel(_ calendarChooser: EKCalendarChooser)
}
extension EKCalendarChooserDelegate {
  public func calendarChooserSelectionDidChange(_ calendarChooser: EKCalendarChooser) {}
  public func calendarChooserDidFinish(_ calendarChooser: EKCalendarChooser) {}
  public func calendarChooserDidCancel(_ calendarChooser: EKCalendarChooser) {}
}

// MARK: Words

private let alertChoices: [(String, TimeInterval?)] = [("None", nil), ("At time of event", 0), ("5 minutes before", -300), ("10 minutes before", -600), ("15 minutes before", -900), ("30 minutes before", -1800), ("1 hour before", -3600), ("2 hours before", -7200), ("1 day before", -86400), ("2 days before", -172800), ("1 week before", -604800)]
private let repeatChoices: [(String, EKRecurrenceFrequency, Int)?] = [nil, ("Every Day", .daily, 1), ("Every Week", .weekly, 1), ("Every 2 Weeks", .weekly, 2), ("Every Month", .monthly, 1), ("Every Year", .yearly, 1)]
private func words(for alarm: EKAlarm?) -> String {
  guard let alarm else { return "None" }
  if let date = alarm.absoluteDate { return DateFormatter.localizedString(from: date, dateStyle: .short, timeStyle: .short) }
  return alertChoices.first { $0.1 == alarm.relativeOffset }?.0 ?? "\(Int(abs(alarm.relativeOffset) / 60)) minutes \(alarm.relativeOffset < 0 ? "before" : "after")"
}
private func words(for rule: EKRecurrenceRule?) -> String {
  guard let rule else { return "Never" }
  return repeatChoices.compactMap { $0 }.first { $0.1 == rule.frequency && $0.2 == rule.interval }?.0 ?? "Custom"
}
/// "Friday, Jan 2, 2026" over "from 9:00 AM to 10:00 AM", as the event's screen says it
private func words(from start: Date, to end: Date, allDay: Bool) -> String {
  let day = DateFormatter(), time = DateFormatter(); day.setLocalizedDateFormatFromTemplate("EEEE MMM d yyyy"); time.dateStyle = .none; time.timeStyle = .short
  if Calendar.current.isDate(start, inSameDayAs: end) { return allDay ? "\(day.string(from: start))\nall-day" : "\(day.string(from: start))\nfrom \(time.string(from: start)) to \(time.string(from: end))" }
  let short = DateFormatter(); short.setLocalizedDateFormatFromTemplate(allDay ? "EEE MMM d yyyy" : "EEE MMM d yyyy j mm"); return "from \(short.string(from: start))\nto \(short.string(from: end))"
}
private func dot(_ calendar: EKCalendar?) -> UIImage? {
  UIGraphicsImageRenderer(size: CGSize(width: 12, height: 12)).image { _ in (calendar?.cgColor.map { UIColor(cgColor: $0) } ?? .systemRed).setFill(); UIBezierPath(ovalIn: CGRect(x: 1, y: 1, width: 10, height: 10)).fill() }
}
@MainActor private func ask(_ over: UIViewController, _ button: String, message: String?, _ choices: [(String, () -> Void)]) {
  let sheet = UIAlertController(title: nil, message: message, preferredStyle: .actionSheet)
  for (title, action) in choices { sheet.addAction(UIAlertAction(title: title, style: .destructive) { _ in action() }) }
  sheet.addAction(UIAlertAction(title: button, style: .cancel)); over.present(sheet, animated: true)
}

// MARK: One event

/// Shows an event. It belongs in a navigation controller, or is presented in one.
@preconcurrency @MainActor open class EKEventViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, EKEventEditViewDelegate {
  open weak var delegate: (any EKEventViewDelegate)?
  open var event: EKEvent! { didSet { if isViewLoaded { show() } } }
  open var allowsEditing = false { didSet { if isViewLoaded { show() } } }
  open var allowsCalendarPreview = false
  private let table = UITableView(frame: .zero, style: .insetGrouped), head = UILabel(), store = EKEventStore()
  private var rows: [(String, String)] = []
  open override func viewDidLoad() {
    super.viewDidLoad(); title = "Event Details"; view.backgroundColor = .systemGroupedBackground
    head.numberOfLines = 0; table.dataSource = self; table.delegate = self; view.addSubview(table); show()
  }
  open override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews(); table.frame = view.bounds
    let wide = view.bounds.width - 40, high = head.sizeThatFits(CGSize(width: wide, height: 1000)).height, box = table.tableHeaderView
    if box == nil || box!.frame.size != CGSize(width: view.bounds.width, height: high + 24) { let new = UIView(frame: CGRect(x: 0, y: 0, width: view.bounds.width, height: high + 24)); head.frame = CGRect(x: 20, y: 12, width: wide, height: high); new.addSubview(head); table.tableHeaderView = new }
  }
  private func show() {
    guard let event else { return }
    let text = NSMutableAttributedString(string: event.title ?? "New Event", attributes: [.font: UIFont.systemFont(ofSize: 22, weight: .bold), .foregroundColor: UIColor.label])
    if let place = event.location, !place.isEmpty { text.append(NSAttributedString(string: "\n" + place, attributes: [.font: UIFont.preferredFont(forTextStyle: .subheadline), .foregroundColor: UIColor.secondaryLabel])) }
    if let start = event.startDate, let end = event.endDate { text.append(NSAttributedString(string: "\n" + words(from: start, to: end, allDay: event.isAllDay), attributes: [.font: UIFont.preferredFont(forTextStyle: .subheadline), .foregroundColor: UIColor.secondaryLabel])) }
    head.attributedText = text
    rows = [("Calendar", event.calendar?.title ?? "")]
    if let rule = event.recurrenceRules?.first { rows.append(("Repeat", words(for: rule))) }
    for alarm in event.alarms ?? [] { rows.append(("Alert", words(for: alarm))) }
    if let url = event.url { rows.append(("URL", url.absoluteString)) }
    if let notes = event.notes, !notes.isEmpty { rows.append(("Notes", notes)) }
    navigationItem.rightBarButtonItem = mayChange ? UIBarButtonItem(title: "Edit", primaryAction: UIAction(title: "Edit") { [weak self] _ in self?.edit() }) : nil
    if navigationController?.viewControllers.first === self, presentingViewController != nil { navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in self?.end(.done) }) }
    table.reloadData(); view.setNeedsLayout()
  }
  private var mayChange: Bool { allowsEditing && event?.calendar?.allowsContentModifications ?? false }
  private func end(_ action: EKEventViewAction) { if let delegate { delegate.eventViewController(self, didCompleteWith: action) } else { dismiss(animated: true) } }
  private func edit() { let form = EKEventEditViewController(); form.event = event; form.eventStore = store; form.editViewDelegate = self; present(form, animated: true) }
  open func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) { controller.dismiss(animated: true) { [weak self] in if action == .deleted { self?.end(.deleted) } else { self?.show() } } }
  private func delete() {
    let remove = { [weak self] (span: EKSpan) in guard let self else { return }; if (try? store.remove(event, span: span, commit: true)) != nil { end(.deleted) } }
    ask(self, "Cancel", message: event.hasRecurrenceRules ? "This is a repeating event." : "Are you sure you want to delete this event?", event.hasRecurrenceRules ? [("Delete This Event Only", { remove(.thisEvent) }), ("Delete All Future Events", { remove(.futureEvents) })] : [("Delete Event", { remove(.thisEvent) })])
  }
  open func numberOfSections(in tableView: UITableView) -> Int { mayChange ? 2 : 1 }
  open func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { section == 0 ? rows.count : 1 }
  open func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    if indexPath.section == 1 { let cell = UITableViewCell(style: .default, reuseIdentifier: nil); cell.textLabel?.text = "Delete Event"; cell.textLabel?.textColor = .systemRed; cell.textLabel?.textAlignment = .center; return cell }
    let (name, value) = rows[indexPath.row], long = name == "Notes" || name == "URL", cell = UITableViewCell(style: long ? .subtitle : .value1, reuseIdentifier: nil)
    cell.textLabel?.text = name; cell.detailTextLabel?.text = value; cell.detailTextLabel?.numberOfLines = 0; cell.detailTextLabel?.textColor = name == "URL" ? .systemBlue : .secondaryLabel
    if name == "Calendar" { let picture = UIImageView(image: dot(event.calendar)); picture.sizeToFit(); cell.accessoryView = picture }
    return cell
  }
  open func tableView(_ tableView: UITableView, willSelectRowAt indexPath: IndexPath) -> IndexPath? { indexPath.section == 1 || rows[indexPath.row].0 == "URL" ? indexPath : nil }
  open func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
    tableView.deselectRow(at: indexPath, animated: true)
    if indexPath.section == 1 { delete() } else if let url = event.url { UIApplication.shared.open(url) }
  }
}

// MARK: Adding and changing

/// A form for a new event, or for `event`. It is presented, and doesn't leave by itself: the delegate dismisses it.
@preconcurrency @MainActor open class EKEventEditViewController: UINavigationController {
  open weak var editViewDelegate: (any EKEventEditViewDelegate)?
  open var eventStore: EKEventStore! = EKEventStore()
  open var event: EKEvent?
  private var form: EventForm?
  open override func viewDidLoad() { super.viewDidLoad(); prepare() }
  open override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); prepare() }
  private func prepare() {
    guard form == nil else { return }
    if eventStore == nil { eventStore = EKEventStore() }
    let event = event ?? EKEvent(eventStore: eventStore); self.event = event
    if event.startDate == nil {  // the next whole hour, for an hour
      let now = Calendar.current.dateInterval(of: .hour, for: Date())!.end; event.startDate = now; event.endDate = now.addingTimeInterval(3600)
    } else if event.endDate == nil { event.endDate = event.startDate.addingTimeInterval(3600) }
    if event.calendar == nil { event.calendar = editViewDelegate?.eventEditViewControllerDefaultCalendar(forNewEvents: self) ?? eventStore.defaultCalendarForNewEvents }
    let form = EventForm(event, self); self.form = form; setViewControllers([form], animated: false)
  }
  open func cancelEditing() { event?.rollback(); finish(.canceled) }
  fileprivate func finish(_ action: EKEventEditViewAction) { if let editViewDelegate { editViewDelegate.eventEditViewController(self, didCompleteWith: action) } else { dismiss(animated: true) } }
}

@MainActor private final class EventForm: UIViewController, UITableViewDataSource, UITableViewDelegate, UITextViewDelegate {
  private enum Row { case title, place, allDay, start, end, again, until, calendar, alert, url, notes, delete }
  private let event: EKEvent, owner: () -> EKEventEditViewController?, isNew: Bool, table = UITableView(frame: .zero, style: .insetGrouped), notes = UITextView(), hint = UILabel()
  private let from = UIDatePicker(), to = UIDatePicker(), until = UIDatePicker(), allDay = UISwitch()
  private var cells: [Row: UITableViewCell] = [:]
  init(_ event: EKEvent, _ controller: EKEventEditViewController) { self.event = event; owner = { [weak controller] in controller }; isNew = event.isNew; super.init(nibName: nil, bundle: nil) }
  required init?(coder: NSCoder) { nil }
  private var sections: [[Row]] { [[.title, .place], [.allDay, .start, .end], event.hasRecurrenceRules ? [.again, .until] : [.again], [.calendar], [.alert], [.url, .notes]] + (isNew ? [] : [[.delete]]) }

  override func viewDidLoad() {
    super.viewDidLoad(); title = isNew ? "New Event" : "Edit Event"; view.backgroundColor = .systemGroupedBackground
    navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in self?.cancel() })
    let done = UIBarButtonItem(title: isNew ? "Add" : "Done", primaryAction: UIAction(title: isNew ? "Add" : "Done") { [weak self] _ in self?.save() }); done.style = .done; navigationItem.rightBarButtonItem = done
    for picker in [from, to, until] { picker.preferredDatePickerStyle = .compact }
    from.date = event.startDate; to.date = event.endDate; until.datePickerMode = .date; until.date = event.recurrenceRules?.first?.recurrenceEnd?.endDate ?? event.startDate.addingTimeInterval(7 * 86400)
    allDay.isOn = event.isAllDay; setMode()
    from.addAction(UIAction { [weak self] _ in guard let self else { return }; let length = event.endDate.timeIntervalSince(event.startDate); event.startDate = from.date; event.endDate = from.date.addingTimeInterval(max(length, 0)); to.date = event.endDate; check() }, for: .valueChanged)
    to.addAction(UIAction { [weak self] _ in guard let self else { return }; event.endDate = to.date; check() }, for: .valueChanged)
    allDay.addAction(UIAction { [weak self] _ in guard let self else { return }; event.isAllDay = allDay.isOn; setMode(); check() }, for: .valueChanged)
    until.addAction(UIAction { [weak self] _ in guard let self, let rule = event.recurrenceRules?.first else { return }; event.recurrenceRules = [EKRecurrenceRule(recurrenceWith: rule.frequency, interval: rule.interval, daysOfTheWeek: rule.daysOfTheWeek, daysOfTheMonth: rule.daysOfTheMonth, monthsOfTheYear: rule.monthsOfTheYear, weeksOfTheYear: nil, daysOfTheYear: nil, setPositions: rule.setPositions, end: EKRecurrenceEnd(end: until.date))] }, for: .valueChanged)
    notes.font = .preferredFont(forTextStyle: .body); notes.backgroundColor = .clear; notes.text = event.notes; notes.delegate = self; hint.text = "Notes"; hint.font = notes.font; hint.textColor = .placeholderText; hint.isHidden = event.hasNotes
    table.dataSource = self; table.delegate = self; table.keyboardDismissMode = .interactive; view.addSubview(table); check()
  }
  override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); table.frame = view.bounds }
  private func setMode() { for picker in [from, to] { picker.datePickerMode = event.isAllDay ? .date : .dateAndTime } }
  private func check() {
    let wrong = event.endDate < event.startDate; navigationItem.rightBarButtonItem?.isEnabled = !wrong && !(event.title ?? "").isEmpty
    cells[.end]?.textLabel?.textColor = wrong ? .systemRed : .label
  }
  private func cancel() {
    guard event.hasChanges, !isNew || !(event.title ?? "").isEmpty else { owner()?.cancelEditing(); return }
    ask(self, "Keep Editing", message: isNew ? "Are you sure you want to discard this new event?" : nil, [("Discard Changes", { [weak self] in self?.owner()?.cancelEditing() })])
  }
  private func save() {
    view.endEditing(true)
    guard !isNew, event.hasRecurrenceRules else { write(.thisEvent); return }
    let sheet = UIAlertController(title: nil, message: "This is a repeating event.", preferredStyle: .actionSheet)
    sheet.addAction(UIAlertAction(title: "Save for This Event Only", style: .default) { [weak self] _ in self?.write(.thisEvent) }); sheet.addAction(UIAlertAction(title: "Save for Future Events", style: .default) { [weak self] _ in self?.write(.futureEvents) })
    sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel)); present(sheet, animated: true)
  }
  private func write(_ span: EKSpan) {
    do { try owner()?.eventStore.save(event, span: span, commit: true); owner()?.finish(.saved) } catch {
      let alert = UIAlertController(title: "Cannot Save Event", message: error.localizedDescription, preferredStyle: .alert); alert.addAction(UIAlertAction(title: "OK", style: .default)); present(alert, animated: true)
    }
  }
  private func delete() {
    let remove = { [weak self] (span: EKSpan) in guard let self else { return }; if (try? owner()?.eventStore.remove(event, span: span, commit: true)) != nil { owner()?.finish(.deleted) } }
    ask(self, "Cancel", message: event.hasRecurrenceRules ? "This is a repeating event." : "Are you sure you want to delete this event?", event.hasRecurrenceRules ? [("Delete This Event Only", { remove(.thisEvent) }), ("Delete All Future Events", { remove(.futureEvents) })] : [("Delete Event", { remove(.thisEvent) })])
  }
  func textViewDidChange(_ textView: UITextView) { event.notes = textView.text.isEmpty ? nil : textView.text; hint.isHidden = !textView.text.isEmpty }

  private func field(_ hint: String, _ text: String?, _ keys: UIKeyboardType = .default, _ set: @escaping (String?) -> Void) -> UITableViewCell {
    let cell = UITableViewCell(style: .default, reuseIdentifier: nil), field = UITextField(frame: cell.contentView.bounds.insetBy(dx: 20, dy: 0)); field.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    field.placeholder = hint; field.text = text; field.keyboardType = keys; field.clearButtonMode = .whileEditing; if keys == .URL { field.autocapitalizationType = .none; field.autocorrectionType = .no }
    field.addAction(UIAction { [weak self] action in set((action.sender as? UITextField)?.text.flatMap { $0.isEmpty ? nil : $0 }); self?.check() }, for: .editingChanged); cell.contentView.addSubview(field); cell.selectionStyle = .none; return cell
  }
  private func line(_ title: String, _ control: UIView) -> UITableViewCell { let cell = UITableViewCell(style: .default, reuseIdentifier: nil); cell.textLabel?.text = title; control.sizeToFit(); cell.accessoryView = control; cell.selectionStyle = .none; return cell }
  private func menu(_ title: String, _ now: String, _ choices: [(String, UIImage?, () -> Void)]) -> UITableViewCell {
    let button = UIButton(type: .system); var look = UIButton.Configuration.plain(); look.baseForegroundColor = .secondaryLabel; look.contentInsets = .init(top: 6, leading: 6, bottom: 6, trailing: 0); button.configuration = look
    button.showsMenuAsPrimaryAction = true; button.changesSelectionAsPrimaryAction = true
    button.menu = UIMenu(children: choices.map { name, image, action in UIAction(title: name, image: image, state: name == now ? .on : .off) { _ in action() } })
    return line(title, button)
  }
  private func make(_ row: Row) -> UITableViewCell {
    switch row {
    case .title: return field("Title", event.title) { [event] in event.title = $0 }
    case .place: return field("Location or Video Call", event.location) { [event] in event.location = $0 }
    case .allDay: return line("All-day", allDay)
    case .start: return line("Starts", from)
    case .end: return line("Ends", to)
    case .until: return line("End Repeat", until)
    case .again:
      let now = words(for: event.recurrenceRules?.first); var choices = repeatChoices.map { choice in (choice?.0 ?? "Never", nil as UIImage?, { [weak self] in self?.again(choice.map { EKRecurrenceRule(recurrenceWith: $0.1, interval: $0.2, end: nil) }); return }) }
      if now == "Custom" { choices.append(("Custom", nil, {})) }; return menu("Repeat", now, choices)
    case .calendar: return menu("Calendar", event.calendar?.title ?? "None", (owner()?.eventStore.calendars(for: .event) ?? []).filter(\.allowsContentModifications).map { one in (one.title, dot(one), { [event] in event.calendar = one }) })
    case .alert:
      let now = words(for: event.alarms?.first); var choices = alertChoices.map { choice in (choice.0, nil as UIImage?, { [event] in event.alarms = choice.1.map { [EKAlarm(relativeOffset: $0)] } }) }
      if !choices.contains(where: { $0.0 == now }) { choices.append((now, nil, {})) }; return menu("Alert", now, choices)
    case .url: return field("URL", event.url?.absoluteString, .URL) { [event] in event.url = $0.flatMap(URL.init(string:)) }
    case .notes:
      let cell = UITableViewCell(style: .default, reuseIdentifier: nil); notes.frame = cell.contentView.bounds.insetBy(dx: 15, dy: 4); notes.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      hint.frame = CGRect(x: 20, y: 12, width: 200, height: 22); cell.contentView.addSubview(notes); cell.contentView.addSubview(hint); cell.selectionStyle = .none; return cell
    case .delete: let cell = UITableViewCell(style: .default, reuseIdentifier: nil); cell.textLabel?.text = "Delete Event"; cell.textLabel?.textColor = .systemRed; cell.textLabel?.textAlignment = .center; return cell
    }
  }
  private func again(_ rule: EKRecurrenceRule?) { event.recurrenceRules = rule.map { [$0] }; table.reloadSections(IndexSet(integer: 2), with: .automatic) }
  func numberOfSections(in tableView: UITableView) -> Int { sections.count }
  func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { sections[section].count }
  func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell { let row = sections[indexPath.section][indexPath.row]; if let cell = cells[row] { return cell }; let cell = make(row); cells[row] = cell; check(); return cell }
  func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat { sections[indexPath.section][indexPath.row] == .notes ? 160 : 44 }
  func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) { tableView.deselectRow(at: indexPath, animated: true); if sections[indexPath.section][indexPath.row] == .delete { delete() } }
}

// MARK: Calendars

/// A list of calendars with check marks. It belongs in a navigation controller.
@preconcurrency @MainActor open class EKCalendarChooser: UIViewController, UITableViewDataSource, UITableViewDelegate {
  open weak var delegate: (any EKCalendarChooserDelegate)?
  public let selectionStyle: EKCalendarChooserSelectionStyle
  open var showsDoneButton = false { didSet { buttons() } }
  open var showsCancelButton = false { didSet { buttons() } }
  open var selectedCalendars: Set<EKCalendar> { get { Set(all.filter { chosen.contains($0.calendarIdentifier) }) } set { chosen = Set(newValue.map(\.calendarIdentifier)); if isViewLoaded { table.reloadData() } } }
  private var chosen: Set<String> = [], all: [EKCalendar] = [], watching: (any NSObjectProtocol)?
  private let table = UITableView(frame: .zero, style: .insetGrouped), store: EKEventStore, type: EKEntityType, writable: Bool
  public convenience init(selectionStyle: EKCalendarChooserSelectionStyle, displayStyle: EKCalendarChooserDisplayStyle, eventStore: EKEventStore) { self.init(selectionStyle: selectionStyle, displayStyle: displayStyle, entityType: .event, eventStore: eventStore) }
  public init(selectionStyle: EKCalendarChooserSelectionStyle, displayStyle: EKCalendarChooserDisplayStyle, entityType: EKEntityType, eventStore: EKEventStore) {
    self.selectionStyle = selectionStyle; store = eventStore; type = entityType; writable = displayStyle == .writableCalendarsOnly; super.init(nibName: nil, bundle: nil); start()
  }
  /// As from a storyboard: all calendars for events, one of which can be chosen
  public override init(nibName nibNameOrNil: String?, bundle nibBundleOrNil: Bundle?) {
    selectionStyle = .single; store = EKEventStore(); type = .event; writable = false; super.init(nibName: nibNameOrNil, bundle: nibBundleOrNil); start()
  }
  public required init?(coder: NSCoder) {
    selectionStyle = .single; store = EKEventStore(); type = .event; writable = false; super.init(coder: coder); start()
  }
  private func start() {
    title = "Calendars"; load()
    watching = NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: nil, queue: nil) { [weak self] _ in DispatchQueue.main.async { self?.load(); self?.table.reloadData() } }
  }
  deinit { if let watching { NotificationCenter.default.removeObserver(watching) } }
  private func load() { all = store.calendars(for: type).filter { !writable || $0.allowsContentModifications } }
  private func buttons() {
    navigationItem.rightBarButtonItem = showsDoneButton ? UIBarButtonItem(systemItem: .done, primaryAction: UIAction { [weak self] _ in if let self { delegate?.calendarChooserDidFinish(self) } }) : nil
    navigationItem.leftBarButtonItem = showsCancelButton ? UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in if let self { delegate?.calendarChooserDidCancel(self) } }) : nil
  }
  open override func viewDidLoad() { super.viewDidLoad(); view.backgroundColor = .systemGroupedBackground; table.dataSource = self; table.delegate = self; view.addSubview(table) }
  open override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); table.frame = view.bounds }
  open func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { all.count }
  open func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { all.isEmpty ? nil : UIDevice.current.userInterfaceIdiom == .pad ? "On My iPad" : "On My iPhone" }
  open func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    let cell = UITableViewCell(style: .default, reuseIdentifier: nil), one = all[indexPath.row]; cell.textLabel?.text = one.title; cell.imageView?.image = dot(one); cell.accessoryType = chosen.contains(one.calendarIdentifier) ? .checkmark : .none; return cell
  }
  open func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
    let id = all[indexPath.row].calendarIdentifier; tableView.deselectRow(at: indexPath, animated: true)
    if selectionStyle == .single { guard chosen != [id] else { return }; chosen = [id] } else if chosen.remove(id) == nil { chosen.insert(id) }
    tableView.reloadData(); delegate?.calendarChooserSelectionDidChange(self)
  }
}
public func EventKitUIBundle() -> Bundle! { Bundle(for: EKEventEditViewController.self) }
public let EKUI_IS_IOS: Int32 = 1, EKUI_IS_SIMULATOR: Int32 = 1
