import CoreLocationUI
import EventKitUI
import ImageIO
import QuickLookThumbnailing
import UIKit

final class Listener: NSObject, EKEventEditViewDelegate, EKEventViewDelegate, EKCalendarChooserDelegate {
  var log: [String] = []
  func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) { log.append("edit \(action)") }
  func eventViewController(_ controller: EKEventViewController, didCompleteWith action: EKEventViewAction) { log.append("view \(action)") }
  func calendarChooserSelectionDidChange(_ calendarChooser: EKCalendarChooser) { log.append(calendarChooser.selectedCalendars.map(\.title).sorted().joined(separator: ",")) }
  func calendarChooserDidFinish(_ calendarChooser: EKCalendarChooser) { log.append("chosen") }
}
@MainActor func run(_ seconds: Double = 0.1) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
@MainActor func all<T: UIView>(_ type: T.Type, in view: UIView) -> [T] { ((view as? T).map { [$0] } ?? []) + view.subviews.flatMap { all(type, in: $0) } }
/// A button with a menu item's action runs it
@MainActor func press(_ item: UIBarButtonItem?) { let button = UIButton(type: .system); if let action = item?.primaryAction { button.addAction(action, for: .touchUpInside) }; button.sendActions(for: .touchUpInside) }
@MainActor func shoot(_ window: UIWindow, _ name: String) {
  guard let folder = ProcessInfo.processInfo.environment["PICTURES"] else { return }; window.layoutIfNeeded(); run(0.4)
  try? UIGraphicsImageRenderer(bounds: window.bounds).image { window.layer.render(in: $0.cgContext) }.pngData()?.write(to: URL(fileURLWithPath: "\(folder)/\(name).png"))
}

@main struct EventAndThumbnailTests {
  @MainActor static func main() async throws {
    let store = EKEventStore(), ear = Listener(), window = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852)); window.makeKeyAndVisible()
    let allowed = try await store.requestFullAccessToEvents(); check(allowed, "allowed")
    // a new event
    let form = EKEventEditViewController(); form.eventStore = store; form.editViewDelegate = ear; window.rootViewController = form; window.layoutIfNeeded(); run()
    let page = form.viewControllers[0], table = all(UITableView.self, in: page.view)[0]
    same(page.title, "New Event", "title"); same(form.event?.endDate.timeIntervalSince(form.event!.startDate), 3600, "an hour"); same(Calendar.current.component(.minute, from: form.event!.startDate), 0, "a whole hour"); check(page.navigationItem.rightBarButtonItem?.isEnabled == false, "it needs a title")
    let fields = all(UITextField.self, in: table), field = fields.first { $0.placeholder == "Title" }!; field.text = "Lunch"; field.sendActions(for: .editingChanged); same(form.event?.title, "Lunch", "typed"); check(page.navigationItem.rightBarButtonItem?.isEnabled == true, "now it can be added")
    let place = fields.first { $0.placeholder?.hasPrefix("Location") ?? false }!; place.text = "Park"; place.sendActions(for: .editingChanged)
    let menus = all(UIButton.self, in: table).compactMap { $0.menu }; same(menus.map(\.children.count).sorted(), [1, 6, 11], "calendars, ways to repeat, alerts")
    form.event!.alarms = [EKAlarm(relativeOffset: -900)]; form.event!.recurrenceRules = [EKRecurrenceRule(recurrenceWith: .weekly, interval: 1, end: nil)]
    shoot(window, "event-new")
    press(page.navigationItem.rightBarButtonItem); same(ear.log, ["edit saved"], "saved"); ear.log = []
    let start = form.event!.startDate!, found = store.events(matching: store.predicateForEvents(withStart: start.addingTimeInterval(-60), end: start.addingTimeInterval(60), calendars: nil)); same(found.map(\.title), ["Lunch"], "in the store")
    // shown, and changed
    let card = EKEventViewController(); card.event = found[0]; card.allowsEditing = true; card.delegate = ear; window.rootViewController = UINavigationController(rootViewController: card); window.layoutIfNeeded(); run()
    let rows = all(UITableView.self, in: card.view)[0]; same(rows.numberOfRows(inSection: 0), 3, "calendar, repeat, alert"); same(rows.cellForRow(at: IndexPath(row: 2, section: 0))?.detailTextLabel?.text, "15 minutes before", "alert"); same(rows.cellForRow(at: IndexPath(row: 1, section: 0))?.detailTextLabel?.text, "Every Week", "repeat")
    check(card.navigationItem.rightBarButtonItem?.title == "Edit", "may be edited"); shoot(window, "event-shown")
    let again = EKEventEditViewController(); again.event = found[0]; again.eventStore = store; again.editViewDelegate = ear; window.rootViewController = again; window.layoutIfNeeded(); run()
    same(again.viewControllers[0].title, "Edit Event", "editing"); same(all(UITableView.self, in: again.view)[0].numberOfSections, 7, "it can be deleted"); found[0].title = "Dinner"; again.cancelEditing(); same(found[0].title, "Lunch", "put back"); same(ear.log, ["edit canceled"], "cancelled"); ear.log = []
    // calendars
    let work = EKCalendar(for: .event, eventStore: store); work.title = "Work"; work.source = store.sources[0]; try store.saveCalendar(work, commit: true)
    let chooser = EKCalendarChooser(selectionStyle: .multiple, displayStyle: .allCalendars, eventStore: store); chooser.delegate = ear; chooser.showsDoneButton = true; window.rootViewController = UINavigationController(rootViewController: chooser); window.layoutIfNeeded(); run()
    let list = all(UITableView.self, in: chooser.view)[0]; same(list.numberOfRows(inSection: 0), 2, "two calendars"); chooser.tableView(list, didSelectRowAt: IndexPath(row: 1, section: 0)); same(ear.log, ["Work"], "one chosen"); same(chooser.selectedCalendars.map(\.title), ["Work"], "selected"); shoot(window, "event-calendars")
    press(chooser.navigationItem.rightBarButtonItem); same(ear.log.last, "chosen", "done")

    // location button
    let button = CLLocationButton(); button.label = .shareMyCurrentLocation; button.cornerRadius = 8; same(button.accessibilityLabel, "Share My Current Location", "its words"); let wide = button.intrinsicContentSize.width; button.label = .none; check(button.intrinsicContentSize.width < wide / 3, "only its picture")
    button.sendActions(for: .touchUpInside); check(CLLocationManager().authorizationStatus != .notDetermined || ProcessInfo.processInfo.environment["SIM_LOCATION"] == nil, "a tap asks")

    // thumbnails
    let folder = URL(fileURLWithPath: NSTemporaryDirectory()), photo = folder.appendingPathComponent("a.png"), text = folder.appendingPathComponent("b.txt"), other = folder.appendingPathComponent("c.xyz"), paper = folder.appendingPathComponent("d.pdf")
    try UIGraphicsImageRenderer(size: CGSize(width: 400, height: 200)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 400, height: 200)) }.pngData()!.write(to: photo); try Data("Hello".utf8).write(to: text); try Data([1, 2]).write(to: other)
    try UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 100, height: 200)).pdfData { $0.beginPage(); UIColor.blue.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 100, height: 200)) }.write(to: paper)
    func make(_ url: URL, _ types: QLThumbnailGenerator.Request.RepresentationTypes = .all) -> QLThumbnailGenerator.Request { .init(fileAt: url, size: CGSize(width: 60, height: 60), scale: 2, representationTypes: types) }
    let small = try await QLThumbnailGenerator.shared.generateBestRepresentation(for: make(photo)); same(small.uiImage.size, CGSize(width: 60, height: 30), "a photo keeps its shape"); same(small.type, .thumbnail, "a real thumbnail"); same(small.cgImage.width, 120, "in pixels")
    let sheet = try await QLThumbnailGenerator.shared.generateBestRepresentation(for: make(paper)); same(sheet.uiImage.size, CGSize(width: 30, height: 60), "the first page"); let words = try await QLThumbnailGenerator.shared.generateBestRepresentation(for: make(text)); same(words.type, .thumbnail, "text")
    let icon = try await QLThumbnailGenerator.shared.generateBestRepresentation(for: make(other)); same(icon.type, .icon, "an icon for the rest"); same(icon.uiImage.size.height, 60, "of the right size")
    do { _ = try await QLThumbnailGenerator.shared.generateBestRepresentation(for: make(other, .thumbnail)); check(false, "no thumbnail") } catch { same((error as? QLThumbnailError)?.code, .generationFailed, "no thumbnail") }
    do { _ = try await QLThumbnailGenerator.shared.generateBestRepresentation(for: make(folder.appendingPathComponent("none.png"))); check(false, "no file") } catch { same((error as? QLThumbnailError)?.code, .requestInvalid, "no file") }
    let saved = folder.appendingPathComponent("e.jpg"); try await QLThumbnailGenerator.shared.saveBestRepresentation(for: make(photo), to: saved, as: .jpeg); same(UIImage(contentsOfFile: saved.path)?.size, CGSize(width: 120, height: 60), "saved")
    if let to = ProcessInfo.processInfo.environment["PICTURES"] { try icon.uiImage.pngData()?.write(to: URL(fileURLWithPath: to + "/thumb-icon.png")); try words.uiImage.pngData()?.write(to: URL(fileURLWithPath: to + "/thumb-text.png")) }
    finish("Events, location button and thumbnails")
  }
}
