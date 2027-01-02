import BackgroundTasks
import Foundation
import LocalAuthentication
import MobileCoreServices
import UserNotifications

final class Delegate: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
  var shown: [String] = [], answers: [String] = [], options: UNNotificationPresentationOptions = [.banner, .list, .badge]
  func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
    shown.append(notification.request.identifier); completionHandler(options)
  }
  func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
    let answer = response.actionIdentifier + ((response as? UNTextInputNotificationResponse).map { ":" + $0.userText } ?? "")
    await MainActor.run { answers.append(answer) }
  }
}

nonisolated(unsafe) var banners: [[String]] = []
@main struct Main {
  @MainActor static func notifications() async throws {
    let center = UNUserNotificationCenter.current(), delegate = Delegate(); center.delegate = delegate
    func request(_ id: String, _ trigger: UNNotificationTrigger?) -> UNNotificationRequest { let content = UNMutableNotificationContent(); content.title = "T " + id; content.badge = 3; return UNNotificationRequest(identifier: id, content: content, trigger: trigger) }
    same(await center.notificationSettings().authorizationStatus, .notDetermined, "nobody asked")
    do { try await center.add(request("early", nil)); check(false, "not allowed yet") } catch { same((error as? UNError)?.code, .notificationsNotAllowed, "not allowed yet") }
    let granted = try await center.requestAuthorization(options: [.alert, .badge]); check(granted, "granted")
    let settings = await center.notificationSettings(); check(settings.authorizationStatus == .authorized && settings.alertSetting == .enabled && settings.soundSetting == .disabled, "settings")
    try await center.add(request("now", nil)); try await center.add(request("soon", UNTimeIntervalNotificationTrigger(timeInterval: 0.2, repeats: false)))
    try await center.add(request("later", UNTimeIntervalNotificationTrigger(timeInterval: 100, repeats: false))); try await center.add(request("later", UNTimeIntervalNotificationTrigger(timeInterval: 200, repeats: false)))
    same(await center.pendingNotificationRequests().map(\.identifier), ["soon", "later"], "waiting")
    try await Task.sleep(for: .milliseconds(500)); same(delegate.shown, ["now", "soon"], "shown"); same(await center.deliveredNotifications().map(\.request.content.title), ["T now", "T soon"], "delivered")
    same(await center.pendingNotificationRequests().map(\.identifier), ["later"], "still waiting"); center.removeAllPendingNotificationRequests(); same(await center.pendingNotificationRequests().count, 0, "removed")
    NotificationCenter.default.post(name: .init("SimulatorNotificationTapped"), object: nil, userInfo: ["identifier": "now"])
    NotificationCenter.default.post(name: .init("SimulatorNotificationTapped"), object: nil, userInfo: ["identifier": "soon", "action": "reply", "text": "hi"])
    try await Task.sleep(for: .milliseconds(100)); same(Set(delegate.answers), [UNNotificationDefaultActionIdentifier, "reply:hi"], "answers"); same(await center.deliveredNotifications().count, 0, "none left")
    // The viewer lists them, shows one early and answers one.
    let manage = unsafeBitCast(dlsym(nil, "tapsim_notifications"), to: (@convention(c) (UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?).self)
    func ask(_ json: String) -> [String: Any] { manage(json).map { text in defer { free(text) }; return (try? JSONSerialization.jsonObject(with: Data(String(cString: text).utf8))) as? [String: Any] ?? [:] } ?? [:] }
    func ids(_ key: String) -> [String] { (ask("{}")[key] as? [[String: Any]] ?? []).compactMap { $0["id"] as? String } }
    delegate.answers = []; try await center.add(request("tomorrow", UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: 9), repeats: true))); try await center.add(request("once", UNTimeIntervalNotificationTrigger(timeInterval: 500, repeats: false)))
    same(ids("waiting"), ["tomorrow", "once"], "listed"); check(((ask("{}")["waiting"] as? [[String: Any]])?.first?["when"] as? String)?.isEmpty == false, "when")
    _ = ask(#"{"deliver":"once"}"#); _ = ask(#"{"deliver":"tomorrow"}"#); try await Task.sleep(for: .milliseconds(100))
    same(ids("shown"), ["once", "tomorrow"], "shown early"); same(ids("waiting"), ["tomorrow"], "a repeating one waits again")
    check(ask(#"{"deliver":"once"}"#)["error"] != nil && ask(#"{"open":"none"}"#)["error"] != nil && ask(#"{"open":"once","action":"none"}"#)["error"] != nil, "problems are told")
    _ = ask(#"{"open":"once"}"#); try await Task.sleep(for: .milliseconds(100)); same(delegate.answers, [UNNotificationDefaultActionIdentifier], "opened"); same(ids("shown"), ["tomorrow"], "one left")
    center.removeAllPendingNotificationRequests(); center.removeAllDeliveredNotifications()
    // The viewer sends a push.
    let push = unsafeBitCast(dlsym(nil, "tapsim_receive_push"), to: (@convention(c) (UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?).self)
    func send(_ json: String) -> String? { push(json).map { text in defer { free(text) }; return String(cString: text) } }
    let watch = unsafeBitCast(dlsym(nil, "tapsim_on_banner"), to: (@convention(c) (@convention(c) (UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>) -> Void) -> Void).self)
    let answer = unsafeBitCast(dlsym(nil, "tapsim_answer_banner"), to: (@convention(c) (UnsafePointer<CChar>, UnsafePointer<CChar>?) -> Void).self)
    watch { id, title, _, body in banners.append([id, title, body].map { String(cString: $0) }) }
    delegate.shown = []; same(send(#"{"aps":{"alert":{"title":"Hi","body":"There"},"badge":2,"category":"c"},"id":7}"#), nil, "push"); try await Task.sleep(for: .milliseconds(100))
    let pushed = await center.deliveredNotifications().first?.request; same(delegate.shown.count, 1, "push shown")
    check(pushed?.content.title == "Hi" && pushed?.content.body == "There" && pushed?.content.badge == 2 && pushed?.content.userInfo["id"] as? Int == 7 && pushed?.trigger is UNPushNotificationTrigger, "what it says")
    same(banners.map { Array($0.dropFirst()) }, [["Hi", "There"]], "banner"); delegate.answers = []; answer(banners[0][0], nil); try await Task.sleep(for: .milliseconds(100)); same(delegate.answers, [UNNotificationDefaultActionIdentifier], "banner tapped")
    check(send("[]") != nil && send("{}") != nil && send(#"{"aps":{"content-available":1}}"#) != nil, "pushes that can't be shown"); same(send(#"{"aps":{"alert":"Short"}}"#), nil, "short form")
    try await Task.sleep(for: .milliseconds(100)); center.removeAllDeliveredNotifications(); banners = []; delegate.answers = []; delegate.options = .banner
    try await center.add(request("brief", nil)); try await Task.sleep(for: .milliseconds(100)); same(await center.deliveredNotifications().count, 0, "only a banner")
    answer("brief", nil); answer("brief", nil); try await Task.sleep(for: .milliseconds(100)); same(delegate.answers, [UNNotificationDefaultActionIdentifier], "tapped once")
    // A picture and actions, for a host that shows them
    let details = unsafeBitCast(dlsym(nil, "tapsim_banner_details"), to: (@convention(c) (UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>?).self)
    let answerText = unsafeBitCast(dlsym(nil, "tapsim_answer_banner_text"), to: (@convention(c) (UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>) -> Void).self)
    same(details("nothing") == nil, true, "no such banner")
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("banner-\(getpid()).png"); try Data([1]).write(to: file); defer { try? FileManager.default.removeItem(at: file) }
    center.setNotificationCategories([UNNotificationCategory(identifier: "tea", actions: [
      UNNotificationAction(identifier: "stop", title: "Stop", options: .destructive, icon: UNNotificationActionIcon(systemImageName: "xmark")),
      UNTextInputNotificationAction(identifier: "say", title: "Reply", textInputButtonTitle: "Send", textInputPlaceholder: "Message")], intentIdentifiers: [])])
    let rich = UNMutableNotificationContent(); rich.title = "Tea"; rich.categoryIdentifier = "tea"; rich.attachments = [try UNNotificationAttachment(identifier: "", url: file)]
    try await center.add(UNNotificationRequest(identifier: "rich", content: rich, trigger: nil)); try await Task.sleep(for: .milliseconds(100))
    let json = details("rich").map { text in defer { free(text) }; return Data(String(cString: text).utf8) } ?? Data()
    let shown = try JSONSerialization.jsonObject(with: json) as? [String: Any], actions = shown?["actions"] as? [[String: Any]]
    same(shown?["picture"] as? String, file.path, "picture"); same(actions?.map { $0["title"] as? String }, ["Stop", "Reply"], "actions")
    check(actions?[0]["destructive"] as? Bool == true && actions?[0]["icon"] as? String == "xmark" && actions?[1]["textButton"] as? String == "Send" && actions?[1]["placeholder"] as? String == "Message", "what they show")
    delegate.answers = []; answerText("rich", "say", "two sugars"); try await Task.sleep(for: .milliseconds(100)); same(delegate.answers, ["say:two sugars"], "typed answer")
    var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(identifier: "UTC")!
    let daily = UNCalendarNotificationTrigger(dateMatching: DateComponents(calendar: calendar, timeZone: calendar.timeZone, hour: 9, minute: 30), repeats: true).nextTriggerDate()!
    check(calendar.component(.hour, from: daily) == 9 && calendar.component(.minute, from: daily) == 30 && daily > Date() && daily.timeIntervalSinceNow <= 86_400, "next half past nine")
    let copy = request("a", nil).content.mutableCopy() as! UNMutableNotificationContent; copy.body = "b"; same(copy.title, "T a", "copied")
  }
  static func main() async throws {
    try await notifications()
    let context = LAContext(); var problem: NSError?
    check(context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &problem) && context.biometryType == .faceID, "Face ID"); let letIn = try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "test"); check(letIn, "let in")
    setenv("SIM_AUTHENTICATION", "cancel", 1)
    do { try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "test"); check(false, "cancelled") } catch LAError.userCancel { check(true, "") } catch { check(false, "cancelled: \(error)") }
    setenv("SIM_BIOMETRY", "none", 1); check(!context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &problem) && problem?.code == LAError.Code.biometryNotAvailable.rawValue, "no hardware")
    check(!BGTaskScheduler.supportedResources.contains(.gpu), "no graphics in the background"); check(!BGTaskScheduler.shared.register(forTaskWithIdentifier: "x", using: nil) { _ in }, "not in Info.plist"); do { try BGTaskScheduler.shared.submit(BGAppRefreshTaskRequest(identifier: "x")); check(false, "not permitted") } catch { same((error as? BGTaskScheduler.Error)?.code, .notPermitted, "not permitted") }
    check(BGTaskScheduler.Error(.immediateRunIneligible).errorCode == 4, "not run at once")
    same(UTTypeCreatePreferredIdentifierForTag(kUTTagClassFilenameExtension, "png" as NSString, nil)?.takeRetainedValue() as String?, "public.png", "type of png")
    same(UTTypeCopyPreferredTagWithClass(kUTTypeJPEG, kUTTagClassMIMEType)?.takeRetainedValue() as String?, "image/jpeg", "MIME type"); check(UTTypeConformsTo(kUTTypePNG, kUTTypeImage), "conforms")
    finish("UserNotifications, LocalAuthentication, BackgroundTasks, CoreServices")
  }
}
