import CallKit
import ContactsUI
import IntentsUI
import UIKit
import VisionKit

final class Phone: NSObject, CXProviderDelegate, CXCallObserverDelegate {
  var log: [String] = [], refuses = false
  func providerDidBegin(_ provider: CXProvider) { log.append("begin") }
  func providerDidReset(_ provider: CXProvider) { log.append("reset") }
  func provider(_ provider: CXProvider, perform action: CXStartCallAction) { log.append("start \(action.handle.value)"); refuses ? action.fail() : action.fulfill() }
  func provider(_ provider: CXProvider, perform action: CXAnswerCallAction) { log.append("answer"); action.fulfill() }
  func provider(_ provider: CXProvider, perform action: CXEndCallAction) { log.append("end"); action.fulfill() }
  func provider(_ provider: CXProvider, didActivate audioSession: AVAudioSession) { log.append("sound on") }
  func provider(_ provider: CXProvider, didDeactivate audioSession: AVAudioSession) { log.append("sound off") }
  func callObserver(_ callObserver: CXCallObserver, callChanged call: CXCall) { log.append(call.hasEnded ? "over" : call.hasConnected ? "connected" : "new") }
}
final class Presenter: NSObject, INUIAddVoiceShortcutButtonDelegate {
  var log: [String] = []
  func present(_ controller: INUIAddVoiceShortcutViewController, for button: INUIAddVoiceShortcutButton) { log.append("add") }
  func present(_ controller: INUIEditVoiceShortcutViewController, for button: INUIAddVoiceShortcutButton) { log.append("edit Open mail") }
}
final class Chooser: NSObject, CNContactPickerDelegate, CNContactViewControllerDelegate, INUIAddVoiceShortcutViewControllerDelegate, VNDocumentCameraViewControllerDelegate {
  var log: [String] = []
  func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) { log.append(contact.givenName) }
  func contactViewController(_ viewController: CNContactViewController, didCompleteWith contact: CNContact?) { log.append("made \(contact?.givenName ?? "nobody")") }
  func contactViewController(_ viewController: CNContactViewController, shouldPerformDefaultActionFor property: CNContactProperty) -> Bool { log.append(property.key); return false }
  func addVoiceShortcutViewController(_ controller: INUIAddVoiceShortcutViewController, didFinishWith voiceShortcut: INVoiceShortcut?, error: (any Error)?) { log.append(voiceShortcut?.invocationPhrase ?? "") }
  func addVoiceShortcutViewControllerDidCancel(_ controller: INUIAddVoiceShortcutViewController) { log.append("cancelled") }
  func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: any Error) { log.append("no camera") }
}
final class Box: @unchecked Sendable { var errors: [Int?] = [] }
@MainActor func run(_ seconds: Double = 0.1) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }
@MainActor func all<T: UIView>(_ type: T.Type, in view: UIView) -> [T] { ((view as? T).map { [$0] } ?? []) + view.subviews.flatMap { all(type, in: $0) } }

/// There is no UIApplication here to pass on what a control sends.
@MainActor func send(_ control: UIControl, _ event: UIControl.Event) {
  for target in control.allTargets { for action in control.actions(forTarget: target, forControlEvent: event) ?? [] { _ = (target as? NSObject)?.perform(Selector(action), with: control) } }
}

@main struct CallsAndContactsTests {
  @MainActor static func main() {
    let phone = Phone(), box = Box(), controller = CXCallController(), id = UUID(), other = UUID()
    let note: @Sendable ((any Error)?) -> Void = { box.errors.append(($0 as? CXErrorCodeRequestTransactionError)?.code.rawValue ?? ($0 as? CXErrorCodeIncomingCallError)?.code.rawValue) }
    controller.request(CXTransaction(action: CXEndCallAction(call: id)), completion: note); run(); same(box.errors, [CXErrorCodeRequestTransactionError.Code.unknownCallProvider.rawValue], "no provider"); box.errors = []
    let provider = CXProvider(configuration: CXProviderConfiguration()); provider.setDelegate(phone, queue: nil); controller.callObserver.setDelegate(phone, queue: nil); run()
    provider.reportNewIncomingCall(with: id, update: CXCallUpdate(), completion: note); provider.reportNewIncomingCall(with: id, update: CXCallUpdate(), completion: note); run()
    same(box.errors, [nil, 2], "the second is known"); same(controller.callObserver.calls.map(\.uuid), [id], "listed")
    controller.request(CXTransaction(action: CXAnswerCallAction(call: id)), completion: note); run()
    same(phone.log, ["begin", "new", "answer", "connected", "sound on"], "answered"); phone.log = []
    phone.refuses = true; controller.request(CXTransaction(action: CXStartCallAction(call: other, handle: CXHandle(type: .generic, value: "Bob"))), completion: note); run()
    same(phone.log.filter { $0 != "new" }, ["start Bob", "over"], "refused"); phone.log = []
    controller.request(CXTransaction(action: CXEndCallAction(call: id)), completion: note); run(); same(phone.log, ["end", "over", "sound off"], "ended"); check(controller.callObserver.calls.isEmpty, "none left")
    controller.request(CXTransaction(action: CXSetMutedCallAction(call: id, muted: true)), completion: note); run(); same(box.errors.last, 4, "unknown call")

    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844)), chooser = Chooser(); window.makeKeyAndVisible()
    let start = CNMutableContact(); start.givenName = "Ada"; start.phoneNumbers = [CNLabeledValue(label: CNLabelPhoneNumberMobile, value: CNPhoneNumber(stringValue: "+1 555 0100"))]
    let form = CNContactViewController(forNewContact: start); form.delegate = chooser; window.rootViewController = UINavigationController(rootViewController: form); window.layoutIfNeeded(); run()
    let fields = all(UITextField.self, in: form.view).sorted { $0.tag < $1.tag }; same(fields.compactMap(\.text).prefix(4), ["Ada", "", "", "+1 555 0100"], "filled in")
    fields[1].text = "Lovelace"; send(fields[1], .editingChanged)
    let done = form.navigationItem.rightBarButtonItem!; _ = (done.target as? NSObject)?.perform(done.action!, with: done); same(chooser.log, ["made Ada"], "saved"); chooser.log = []
    let picker = CNContactPickerViewController(); picker.delegate = chooser; window.rootViewController = picker; window.layoutIfNeeded(); run()
    let table = all(UITableView.self, in: picker.view)[0]; same(table.numberOfRows(inSection: 0), 1, "one person"); same(table.cellForRow(at: IndexPath(row: 0, section: 0))?.textLabel?.text, "Ada Lovelace", "listed")
    picker.tableView(table, didSelectRowAt: IndexPath(row: 0, section: 0)); same(chooser.log, ["Ada"], "chosen"); chooser.log = []
    let card = CNContactViewController(for: start); card.delegate = chooser; window.rootViewController = card; window.layoutIfNeeded(); run()
    let lines = all(UITableView.self, in: card.view)[0]; same(lines.cellForRow(at: IndexPath(row: 0, section: 0))?.detailTextLabel?.text, "+1 555 0100", "its number")
    card.tableView(lines, didSelectRowAt: IndexPath(row: 0, section: 0)); same(chooser.log, [CNContactPhoneNumbersKey], "tapped"); chooser.log = []

    let activity = NSUserActivity(activityType: "a"); activity.suggestedInvocationPhrase = "Open mail"
    let siri = INUIAddVoiceShortcutViewController(shortcut: INShortcut(userActivity: activity)); siri.delegate = chooser; window.rootViewController = siri; window.layoutIfNeeded(); run()
    for button in all(UIButton.self, in: siri.view) where button.title(for: .normal) != "Delete Shortcut" { send(button, .touchUpInside) }
    same(chooser.log, ["cancelled", "Open mail"], "shortcut"); chooser.log = []
    let add = INUIAddVoiceShortcutButton(style: .blackOutline), added = Presenter(); add.shortcut = INShortcut(userActivity: activity); add.delegate = added; run(); send(add, .touchUpInside); run()
    same(added.log, ["edit Open mail"], "the button knows it was added"); add.shortcut = INShortcut(userActivity: NSUserActivity(activityType: "b")); run(); send(add, .touchUpInside); run(); same(added.log.last, "add", "a new one")
    check(!DataScannerViewController.isSupported && !VNDocumentCameraViewController.isSupported, "no camera"); let camera = VNDocumentCameraViewController(); camera.delegate = chooser; window.rootViewController = camera; run(); if chooser.log.isEmpty { camera.viewDidAppear(false) }
    same(chooser.log, ["no camera"], "says so")
    finish("Calls, contacts, shortcuts and scanners")
  }
}
