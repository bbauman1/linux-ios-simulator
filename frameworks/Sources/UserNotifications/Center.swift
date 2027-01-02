import Dispatch
import FoundationAdditions
@_exported import Foundation

/*@objc(UNNotificationSettings)*/ /*@objcMembers*/ open class UNNotificationSettings: NSObject, @unchecked Sendable {
  public let authorizationStatus: UNAuthorizationStatus
  private let options: UNAuthorizationOptions
  init(_ status: UNAuthorizationStatus, _ options: UNAuthorizationOptions) { authorizationStatus = status; self.options = options }
  private func setting(_ option: UNAuthorizationOptions) -> UNNotificationSetting { (authorizationStatus == .authorized || authorizationStatus == .provisional) && options.contains(option) ? .enabled : .disabled }
  open var alertSetting: UNNotificationSetting { setting(.alert) }
  open var badgeSetting: UNNotificationSetting { setting(.badge) }
  open var soundSetting: UNNotificationSetting { setting(.sound) }
  open var lockScreenSetting: UNNotificationSetting { setting(.alert) }
  open var notificationCenterSetting: UNNotificationSetting { setting(.alert) }
  open var carPlaySetting: UNNotificationSetting { .notSupported }
  open var criticalAlertSetting: UNNotificationSetting { .notSupported }
  open var announcementSetting: UNNotificationSetting { .notSupported }
  open var timeSensitiveSetting: UNNotificationSetting { .notSupported }
  open var scheduledDeliverySetting: UNNotificationSetting { .disabled }
  open var directMessagesSetting: UNNotificationSetting { .disabled }
  open var alertStyle: UNAlertStyle { alertSetting == .enabled ? .banner : .none }
  open var showPreviewsSetting: UNShowPreviewsSetting { .always }
  open var providesAppNotificationSettings: Bool { options.contains(.providesAppNotificationSettings) }
}

@preconcurrency public protocol UNUserNotificationCenterDelegate: NSObjectProtocol {
  func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping @Sendable (UNNotificationPresentationOptions) -> Void)
  func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping @Sendable () -> Void)
  func userNotificationCenter(_ center: UNUserNotificationCenter, openSettingsFor notification: UNNotification?)
  // Apps write either these or the ones with a completion handler.
  func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions
  func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async
}
extension UNUserNotificationCenterDelegate {
  @preconcurrency public func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping @Sendable (UNNotificationPresentationOptions) -> Void) {
    nonisolated(unsafe) let me = self, done = completionHandler
    Task { @MainActor in done(await me.userNotificationCenter(center, willPresent: notification)) }
  }
  @preconcurrency public func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping @Sendable () -> Void) {
    nonisolated(unsafe) let me = self, done = completionHandler
    Task { @MainActor in await me.userNotificationCenter(center, didReceive: response); done() }
  }
  public func userNotificationCenter(_ center: UNUserNotificationCenter, openSettingsFor notification: UNNotification?) {}
  // Without either, a notification stays hidden while the app is open.
  public func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions { [] }
  public func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {}
}

/// Notifications of this app. Those that wait are kept for the next start; see Keeping.swift. The user's side is played through the default notification center:
/// `SimulatorNotificationPresented` is posted when one is shown, with the UNNotification as its object. Posting
/// `SimulatorNotificationTapped` with "identifier", and maybe "action" and "text", answers a delivered one.
/*@objc(UNUserNotificationCenter)*/ /*@objcMembers*/ open class UNUserNotificationCenter: NSObject, @unchecked Sendable {
  private static let shared = UNUserNotificationCenter()
  /*@objc(currentNotificationCenter)*/ open class func current() -> UNUserNotificationCenter { shared }

  private let lock = NSLock(), queue = DispatchQueue(label: "UNUserNotificationCenter")
  private var pending: [(request: UNNotificationRequest, timer: DispatchWorkItem, place: RegionWatch?)] = [], delivered: [UNNotification] = [], banner: UNNotification?, categories: Set<UNNotificationCategory> = []
  private var dates: [ObjectIdentifier: Date] = [:]
  private weak var watcher: (any UNUserNotificationCenterDelegate)?
  private static let key = "simulator.UNAuthorizationOptions"

  /// Whether the app was left. UIKit says so.
  private var isAway = false
  private var leaving: [any NSObjectProtocol] = []
  private override init() {
    super.init()
    leaving = [("UIApplicationDidEnterBackgroundNotification", true), ("UIApplicationWillEnterForegroundNotification", false)].map { name, away in
      NotificationCenter.default.addObserver(forName: .init(name), object: nil, queue: nil) { [weak self] _ in guard let self else { return }; self.lock.withLock { self.isAway = away } }
    }
    NotificationCenter.default.addObserver(forName: .init("SimulatorNotificationTapped"), object: nil, queue: nil) { [weak self] note in
      guard let self, let id = note.userInfo?["identifier"] as? String else { return }
      self.tap(id, note.userInfo?["action"] as? String ?? UNNotificationDefaultActionIdentifier, note.userInfo?["text"] as? String)
    }
    // What was due while the app was closed is in the list of delivered ones, the rest goes on waiting.
    let kept = Kept.read(), now = Date()
    delivered = kept.filter { $0.due <= now }.map { UNNotification($0.request, $0.due) }
    for one in kept where one.due > now || one.request.trigger?.repeats == true { schedule(one.request) }
    if !kept.isEmpty { keep() }
  }
  open weak var delegate: (any UNUserNotificationCenterDelegate)? { get { lock.withLock { watcher } } set { lock.withLock { watcher = newValue } } }
  open var supportsContentExtensions: Bool { false }

  // MARK: Permission. The user is asked once. With SIM_NOTIFICATIONS "allow" or "deny" that is the answer, without a question.
  private static let refusedKey = "simulator.UNAuthorizationRefused"
  private var settings: UNNotificationSettings {
    guard let options = UserDefaults.standard.object(forKey: Self.key) as? Int else { return UNNotificationSettings(.notDetermined, []) }
    let asked = UNAuthorizationOptions(rawValue: UInt(options))
    return UNNotificationSettings(denied ? .denied : asked.contains(.provisional) ? .provisional : .authorized, asked)
  }
  private var fixed: String? { ProcessInfo.processInfo.environment["SIM_NOTIFICATIONS"] }
  private var denied: Bool { fixed.map { $0 == "deny" } ?? UserDefaults.standard.bool(forKey: Self.refusedKey) }
  @preconcurrency open func requestAuthorization(options: UNAuthorizationOptions = [], completionHandler: @escaping @Sendable (Bool, (any Error)?) -> Void) {
    let finish: @Sendable () -> Void = {
      if !self.denied || self.fixed != nil { UserDefaults.standard.set(Int(options.rawValue), forKey: Self.key) }
      self.queue.async { completionHandler(!self.denied, self.fixed == "deny" ? UNError(.notificationsNotAllowed) : nil) }
    }
    // Provisional permission is given without a question, and a decision stands until the app is installed again.
    if fixed != nil || options.contains(.provisional) || settings.authorizationStatus == .authorized || settings.authorizationStatus == .denied { return finish() }
    simulatorAsk(identifier: "notifications", title: "“\(simulatorAppName)” Would Like to Send You Notifications",
                 message: "Notifications may include alerts, sounds, and icon badges. These can be configured in Settings.") { allowed in
      UserDefaults.standard.set(!allowed, forKey: Self.refusedKey)
      UserDefaults.standard.set(Int(options.rawValue), forKey: Self.key)
      finish()
    }
  }
  @discardableResult
  /*@nonobjc*/ open func requestAuthorization(options: UNAuthorizationOptions = []) async throws -> Bool {
    try await withCheckedThrowingContinuation { continuation in requestAuthorization(options: options) { granted, error in if let error { continuation.resume(throwing: error) } else { continuation.resume(returning: granted) } } }
  }
  @preconcurrency open func getNotificationSettings(completionHandler: @escaping @Sendable (UNNotificationSettings) -> Void) { queue.async { completionHandler(self.settings) } }
  /*@nonobjc*/ open func notificationSettings() async -> UNNotificationSettings { settings }

  open func setNotificationCategories(_ categories: Set<UNNotificationCategory>) { lock.withLock { self.categories = categories } }
  @preconcurrency open func getNotificationCategories(completionHandler: @escaping @Sendable (Set<UNNotificationCategory>) -> Void) { queue.async { completionHandler(self.lock.withLock { self.categories }) } }
  /*@nonobjc*/ open func notificationCategories() async -> Set<UNNotificationCategory> { lock.withLock { categories } }

  // MARK: Scheduling
  /*@objc(addNotificationRequest:withCompletionHandler:)*/ @preconcurrency open func add(_ request: UNNotificationRequest, withCompletionHandler completionHandler: (@Sendable ((any Error)?) -> Void)? = nil) {
    let status = settings.authorizationStatus
    var problem: UNError?
    if status == .denied || status == .notDetermined { problem = UNError(.notificationsNotAllowed) }
    else if let trigger = request.trigger, !(trigger is UNPushNotificationTrigger), !(trigger is UNLocationNotificationTrigger), trigger.next(after: Date()) == nil { problem = UNError(.notificationInvalidNoDate) }
    if problem == nil { schedule(request) }
    queue.async { [problem] in completionHandler?(problem) }
  }
  /*@nonobjc*/ open func add(_ request: UNNotificationRequest) async throws {
    try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in add(request) { if let error = $0 { continuation.resume(throwing: error) } else { continuation.resume() } } }
  }
  private func schedule(_ request: UNNotificationRequest) {
    // A request replaces the waiting one of the same name.
    removePendingNotificationRequests(withIdentifiers: [request.identifier])
    if let trigger = request.trigger as? UNLocationNotificationTrigger {
      let watch = RegionWatch(trigger.region) { [weak self] in
        guard let self, self.lock.withLock({ self.pending.contains { $0.request === request } }) else { return }
        if !trigger.repeats { self.removePendingNotificationRequests(withIdentifiers: [request.identifier]) }
        self.queue.async { self.deliver(request) }
      }
      lock.withLock { pending.append((request, DispatchWorkItem {}, watch)); dates[ObjectIdentifier(request)] = .distantFuture }
      return keep()
    }
    guard let trigger = request.trigger, let date = trigger.next(after: Date()) else { return queue.async { self.deliver(request) } }
    let timer = DispatchWorkItem { [weak self] in
      guard let self else { return }
      self.lock.withLock { self.pending.removeAll { $0.request === request } }; self.keep()
      self.deliver(request)
      if trigger.repeats { self.schedule(request) }
    }
    lock.withLock { pending.append((request, timer, nil)); dates[ObjectIdentifier(request)] = date }; keep()
    queue.asyncAfter(wallDeadline: .now() + max(0, date.timeIntervalSinceNow), execute: timer)
  }
  private func keep() {
    lock.withLock {
      dates = dates.filter { id, _ in pending.contains { ObjectIdentifier($0.request) == id } }
      Kept.write(pending.compactMap { one in dates[ObjectIdentifier(one.request)].map { (one.request, $0) } })
    }
  }
  private func deliver(_ request: UNNotificationRequest) {
    let notification = UNNotification(request)
    let show: @Sendable (UNNotificationPresentationOptions) -> Void = { options in
      guard !options.isEmpty else { return }
      if !options.isDisjoint(with: [.list, .alert]) { self.lock.withLock { self.delivered.removeAll { $0.request.identifier == request.identifier }; self.delivered.append(notification) } }
      if options.contains(.badge), let badge = request.content.badge { UserDefaults.standard.set(badge.intValue, forKey: "simulator.badge") }
      if !options.isDisjoint(with: [.banner, .alert]) { self.lock.withLock { self.banner = notification }; NotificationCenter.default.post(name: .init("SimulatorNotificationPresented"), object: notification); Banner.show(notification) }
    }
    // Only an app on the screen is asked. Otherwise the system shows it.
    if lock.withLock({ isAway }) { return show([.banner, .list, .badge, .sound]) }
    DispatchQueue.main.async { self.delegate?.userNotificationCenter(self, willPresent: notification, withCompletionHandler: show) }
  }
  /// A push from the viewer. Returns why it can't be shown.
  func receive(_ payload: [String: Any]) -> String? {
    guard let system = payload["aps"] as? [String: Any] else { return "the payload has no aps dictionary" }
    let content = UNMutableNotificationContent(), alert = system["alert"] as? [String: Any]
    content.userInfo = payload
    content.title = alert?["title"] as? String ?? ""; content.subtitle = alert?["subtitle"] as? String ?? ""
    content.body = system["alert"] as? String ?? alert?["body"] as? String ?? ""
    content.badge = (system["badge"] as? Int).map { NSNumber(value: $0) }
    content.sound = (system["sound"] as? String).map { $0 == "default" ? .default : UNNotificationSound(named: .init($0)) }
    content.categoryIdentifier = system["category"] as? String ?? ""; content.threadIdentifier = system["thread-id"] as? String ?? ""
    if content.title.isEmpty, content.body.isEmpty, content.badge == nil, content.sound == nil { return "a push without an alert, a badge or a sound is not supported yet" }
    switch settings.authorizationStatus {
    case .notDetermined: return "the app has not asked to show notifications"
    case .denied: return "the app may not show notifications"
    default: deliver(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: UNPushNotificationTrigger(repeats: false))); return nil
    }
  }
  /// For the viewer: what waits and what was shown. It can also show a waiting one now, or answer one that was shown.
  func manage(_ request: [String: String]) -> [String: Any] {
    if let id = request["deliver"] {
      guard let request = lock.withLock({ () -> UNNotificationRequest? in
        guard let place = pending.firstIndex(where: { $0.request.identifier == id }) else { return nil }
        let item = pending.remove(at: place); item.timer.cancel(); return item.request
      }) else { return ["error": "no waiting notification has the identifier \(id)"] }
      deliver(request)
      if request.trigger?.repeats == true { schedule(request) }
    }
    if let id = request["open"] {
      guard let content = lock.withLock({ (delivered.first { $0.request.identifier == id } ?? banner.flatMap { $0.request.identifier == id ? $0 : nil })?.request.content }) else { return ["error": "no notification that was shown has the identifier \(id)"] }
      var action = UNNotificationDefaultActionIdentifier
      if let name = request["action"] {
        let actions = actions(of: content)
        guard let found = actions.first(where: { $0.identifier == name || $0.title == name }) else { return ["error": "the notification has no action \(name). It has: \(actions.isEmpty ? "none" : actions.map(\.title).joined(separator: ", "))"] }
        action = found.identifier
      }
      tap(id, action, request["text"])
    }
    func describe(_ request: UNNotificationRequest) -> [String: Any] {
      let content = request.content
      var item: [String: Any] = ["id": request.identifier, "title": content.title, "subtitle": content.subtitle, "body": content.body]
      let actions = actions(of: content).map(\.title); if !actions.isEmpty { item["actions"] = actions }
      return item
    }
    let (waiting, shown) = lock.withLock { (pending.map(\.request), delivered.map(\.request)) }
    return ["shown": shown.map(describe), "waiting": waiting.map { request in
      var item = describe(request)
      // Not next(after:), which is for scheduling. A trigger for a place has no date.
      let date = (request.trigger as? UNTimeIntervalNotificationTrigger)?.nextTriggerDate() ?? (request.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate()
      item["when"] = date.map { ISO8601DateFormatter().string(from: $0) }; item["repeats"] = request.trigger?.repeats ?? false
      return item
    }]
  }
  private func actions(of content: UNNotificationContent) -> [UNNotificationAction] { lock.withLock { categories.first { $0.identifier == content.categoryIdentifier }?.actions ?? [] } }
  func details(_ id: String) -> [String: Any] {
    guard let content = lock.withLock({ banner?.request.identifier == id ? banner?.request.content : delivered.first { $0.request.identifier == id }?.request.content }) else { return [:] }
    var details: [String: Any] = [:]
    let pictures = ["png", "jpg", "jpeg", "gif", "heic", "webp", "public.png", "public.jpeg", "com.compuserve.gif", "public.heic"]
    if let picture = content.attachments.first(where: { pictures.contains($0.type.lowercased()) || pictures.contains($0.url.pathExtension.lowercased()) }) { details["picture"] = picture.url.path }
    let actions = lock.withLock { categories.first { $0.identifier == content.categoryIdentifier }?.actions ?? [] }
    if !actions.isEmpty {
      details["actions"] = actions.map { action -> [String: Any] in
        var item: [String: Any] = ["id": action.identifier, "title": action.title, "destructive": action.options.contains(.destructive)]
        if let icon = action.icon { item["icon"] = icon.name; item["systemIcon"] = icon.system }
        if let typed = action as? UNTextInputNotificationAction { item["textButton"] = typed.textInputButtonTitle; item["placeholder"] = typed.textInputPlaceholder }
        return item
      }
    }
    return details
  }
  func tap(_ id: String, _ action: String, _ text: String?) {
    // A banner can be tapped also when it isn't kept in the list.
    guard let notification = lock.withLock({ () -> UNNotification? in
      let shown = banner?.request.identifier == id ? banner : nil; if shown != nil { banner = nil }
      return delivered.firstIndex { $0.request.identifier == id }.map { delivered.remove(at: $0) } ?? shown
    }) else { return }
    if action == UNNotificationDismissActionIdentifier {
      let wanted = lock.withLock { categories.first { $0.identifier == notification.request.content.categoryIdentifier }?.options.contains(.customDismissAction) ?? false }
      if !wanted { return }
    }
    let response = text.map { UNTextInputNotificationResponse(notification, action, $0) } ?? UNNotificationResponse(notification, action)
    DispatchQueue.main.async { self.delegate?.userNotificationCenter(self, didReceive: response, withCompletionHandler: {}) }
  }

  // MARK: Lists
  @preconcurrency open func getPendingNotificationRequests(completionHandler: @escaping @Sendable ([UNNotificationRequest]) -> Void) { queue.async { completionHandler(self.lock.withLock { self.pending.map(\.request) }) } }
  /*@nonobjc*/ open func pendingNotificationRequests() async -> [UNNotificationRequest] { lock.withLock { pending.map(\.request) } }
  open func removePendingNotificationRequests(withIdentifiers identifiers: [String]) {
    lock.withLock { pending.removeAll { item in let gone = identifiers.contains(item.request.identifier); if gone { item.timer.cancel() }; return gone } }; keep()
  }
  open func removeAllPendingNotificationRequests() { lock.withLock { pending.forEach { $0.timer.cancel() }; pending = [] }; keep() }
  @preconcurrency open func getDeliveredNotifications(completionHandler: @escaping @Sendable ([UNNotification]) -> Void) { queue.async { completionHandler(self.lock.withLock { self.delivered }) } }
  /*@nonobjc*/ open func deliveredNotifications() async -> [UNNotification] { lock.withLock { delivered } }
  open func removeDeliveredNotifications(withIdentifiers identifiers: [String]) { lock.withLock { delivered.removeAll { identifiers.contains($0.request.identifier) } } }
  open func removeAllDeliveredNotifications() { lock.withLock { delivered = [] } }
  @preconcurrency open func setBadgeCount(_ count: Int, withCompletionHandler completionHandler: (@Sendable ((any Error)?) -> Void)? = nil) {
    UserDefaults.standard.set(count, forKey: "simulator.badge"); queue.async { completionHandler?(count < 0 ? UNError(.badgeInputInvalid) : nil) }
  }
  /*@nonobjc*/ open func setBadgeCount(_ count: Int) async throws { if count < 0 { throw UNError(.badgeInputInvalid) }; UserDefaults.standard.set(count, forKey: "simulator.badge") }
}

/// For the program that runs the app: the viewer's requests come through here. The answer is nil or an error for the caller to free.
@_cdecl("tapsim_receive_push") public func receivePush(_ json: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>? {
  guard let payload = try? JSONSerialization.jsonObject(with: Data(String(cString: json).utf8)) as? [String: Any] else { return strdup("the payload is not a JSON object") }
  return UNUserNotificationCenter.current().receive(payload).flatMap { strdup($0) }
}

/// The same for `UNUserNotificationCenter.manage`, whose answer is JSON for the caller to free.
@_cdecl("tapsim_notifications") public func manageNotifications(_ json: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>? {
  let request = (try? JSONSerialization.jsonObject(with: Data(String(cString: json).utf8))) as? [String: String] ?? [:]
  let answer = (try? JSONSerialization.data(withJSONObject: UNUserNotificationCenter.current().manage(request), options: .sortedKeys)) ?? Data("{}".utf8)
  return strdup(String(decoding: answer, as: UTF8.self))
}

/// Banners are drawn by the program that runs the app, on the main thread. It gives a function that gets identifier, title, subtitle and body.
enum Banner {
  typealias Handler = @convention(c) (UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>) -> Void
  nonisolated(unsafe) static var handler: Handler?
  static func show(_ notification: UNNotification) {
    let request = notification.request
    DispatchQueue.main.async { handler?(request.identifier, request.content.title, request.content.subtitle, request.content.body) }
  }
}
@_cdecl("tapsim_on_banner") public func onBanner(_ handler: (@convention(c) (UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>) -> Void)?) { Banner.handler = handler }
/// `action` is nil for a plain tap.
@_cdecl("tapsim_answer_banner") public func answerBanner(_ identifier: UnsafePointer<CChar>, _ action: UnsafePointer<CChar>?) {
  UNUserNotificationCenter.current().tap(String(cString: identifier), action.map { String(cString: $0) } ?? UNNotificationDefaultActionIdentifier, nil)
}
/// The same with what was typed, for an action that asks for text.
@_cdecl("tapsim_answer_banner_text") public func answerBannerText(_ identifier: UnsafePointer<CChar>, _ action: UnsafePointer<CChar>, _ text: UnsafePointer<CChar>) {
  UNUserNotificationCenter.current().tap(String(cString: identifier), String(cString: action), String(cString: text))
}
/// What a banner shows besides its text, as JSON for the caller to free: "picture" is a path, and "actions" have id, title, destructive,
/// icon and systemIcon, and for typing textButton and placeholder. Nil if there is nothing more.
@_cdecl("tapsim_banner_details") public func bannerDetails(_ identifier: UnsafePointer<CChar>) -> UnsafeMutablePointer<CChar>? {
  let details = UNUserNotificationCenter.current().details(String(cString: identifier))
  guard !details.isEmpty, let data = try? JSONSerialization.data(withJSONObject: details) else { return nil }
  return strdup(String(decoding: data, as: UTF8.self))
}
