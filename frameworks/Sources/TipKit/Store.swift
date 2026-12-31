import Foundation

/// What TipKit remembers, in Application Support/.tipkit/tips.json.
final class Store: @unchecked Sendable {
  static let shared = Store()
  struct Record: Codable { var shows = 0, reason: Tips.InvalidationReason? }
  struct Donated: Codable { var date: Date, info: Data }
  struct Saved: Codable { var tips: [String: Record] = [:], values: [String: Data] = [:], events: [String: [Donated]] = [:], lastTip: String?, lastDate: Date? }
  struct Testing { var showsAll = false, hidesAll = false, shown: Set<ObjectIdentifier> = [], hidden: Set<ObjectIdentifier> = [] }

  private let lock = NSRecursiveLock()
  private var saved = Saved(), passing: [String: Data] = [:], file: URL?, opened = false, frequency: TimeInterval = 0, tests = Testing()
  /// On screen now, by the views that show them, and closed since the app started.
  private var onScreen: [String: Set<UUID>] = [:], closed: Set<String> = []
  private var watchers: [Int: @Sendable () -> Void] = [:], count = 0, alarm: Date?

  private static func path(_ folder: URL?) -> URL {
    (folder ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent(".tipkit")).appendingPathComponent("tips.json")
  }
  func open(_ options: [Tips.ConfigurationOption]) throws {
    try lock.withLock {
      if opened { throw TipKitError.tipsDatastoreAlreadyConfigured }
      let place = options.compactMap(\.location).last
      if let group = place?.group {
        guard let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) else { throw TipKitError.missingGroupContainerEntitlements }
        file = Self.path(folder.appendingPathComponent(".tipkit"))
      } else { file = Self.path(place?.folder) }
      // What was set before stays.
      let early = saved
      if let data = try? Data(contentsOf: file!), let old = try? JSONDecoder().decode(Saved.self, from: data) { saved = old }
      saved.values.merge(early.values) { $1 }; saved.tips.merge(early.tips) { $1 }
      for (id, donations) in early.events { saved.events[id, default: []] += donations }
      frequency = options.compactMap(\.frequency).last ?? 0; opened = true
      let given = CommandLine.arguments
      if given.contains("-com.apple.TipKit.ShowAllTips") { tests.showsAll = true }
      if given.contains("-com.apple.TipKit.HideAllTips") { tests.hidesAll = true }
    }
    changed()
  }
  func reset() throws {
    try lock.withLock {
      if opened { throw TipKitError.tipsDatastoreAlreadyConfigured }
      saved = Saved(); let file = Self.path(nil)
      if FileManager.default.fileExists(atPath: file.path) { try FileManager.default.removeItem(at: file) }
    }
  }
  func testing(_ change: (inout Testing) -> Void) { lock.withLock { change(&tests) }; changed() }

  func status(of tip: some Tip) -> Tips.Status {
    let tip: any Tip = (tip as? AnyTip)?.base ?? tip, name = ObjectIdentifier(type(of: tip)), id = tip.id
    let (ready, test, record, shown, closed) = lock.withLock { (opened, tests, saved.tips[id] ?? Record(), onScreen[id] != nil, self.closed.contains(id)) }
    let forced = !test.hidden.contains(name) && (test.showsAll || test.shown.contains(name))
    if let reason = record.reason, !forced || closed { return .invalidated(reason) }
    guard ready, !test.hidden.contains(name), !test.hidesAll || forced else { return .pending }
    if forced { return .available }
    let options = tip.options
    if !shown, let most = options.compactMap({ ($0 as? Tips.MaxDisplayCount)?.count }).min(), record.shows >= most { return .invalidated(.displayCountExceeded) }
    guard tip.rules.allSatisfy({ $0.holds() }) else { return .pending }
    if shown || options.contains(where: { ($0 as? Tips.IgnoresDisplayFrequency)?.ignores == true }) { return .available }
    return lock.withLock {
      guard frequency > 0, let last = saved.lastDate, saved.lastTip != id else { return .available }
      let next = last.addingTimeInterval(frequency)
      if next <= Date() { return .available }
      if alarm.map({ $0 < Date() || $0 > next }) ?? true {
        alarm = next
        DispatchQueue.global().asyncAfter(deadline: .now() + next.timeIntervalSinceNow + 0.05) { [weak self] in self?.changed() }
      }
      return .pending
    }
  }

  // MARK: Changes
  func invalidate(_ id: String, _ reason: Tips.InvalidationReason) {
    let new = lock.withLock { () -> Bool in
      let first = closed.insert(id).inserted
      guard saved.tips[id]?.reason == nil else { return first }
      saved.tips[id, default: Record()].reason = reason; save(); return true
    }
    if new { changed() }
  }
  func forget(_ id: String) { lock.withLock { saved.tips[id] = nil; closed.remove(id); if saved.lastTip == id { saved.lastTip = nil; saved.lastDate = nil }; save() }; changed() }
  func appeared(_ tip: some Tip, in view: UUID) {
    let id = tip.id
    let first = lock.withLock { () -> Bool in
      guard onScreen[id, default: []].insert(view).inserted, onScreen[id]?.count == 1 else { return false }
      saved.tips[id, default: Record()].shows += 1; saved.lastTip = id; saved.lastDate = Date(); save(); return true
    }
    guard first else { return }
    if let seconds = tip.options.compactMap({ ($0 as? Tips.MaxDisplayDuration)?.seconds }).min() {
      DispatchQueue.global().asyncAfter(deadline: .now() + seconds) { [self] in if lock.withLock({ onScreen[id] != nil }) { invalidate(id, .displayDurationExceeded) } }
    }
    changed()
  }
  func disappeared(_ tip: some Tip, in view: UUID) {
    let id = tip.id
    let shows = lock.withLock { () -> Int? in
      guard onScreen[id]?.remove(view) != nil, onScreen[id]?.isEmpty == true else { return nil }
      onScreen[id] = nil; return saved.tips[id]?.shows ?? 0
    }
    guard let shows else { return }
    if let most = tip.options.compactMap({ ($0 as? Tips.MaxDisplayCount)?.count }).min(), shows >= most { invalidate(id, .displayCountExceeded) } else { changed() }
  }

  func value<T: Codable>(_ key: String, _ transient: Bool) -> T? {
    lock.withLock { transient ? passing[key] : saved.values[key] }.flatMap { try? JSONDecoder().decode([T].self, from: $0).first }
  }
  func set<T: Codable>(_ key: String, _ value: T, _ transient: Bool) {
    guard let data = try? JSONEncoder().encode([value]) else { return }
    let new = lock.withLock { () -> Bool in
      guard (transient ? passing[key] : saved.values[key]) != data else { return false }
      if transient { passing[key] = data } else { saved.values[key] = data; save() }
      return true
    }
    if new { changed() }
  }
  func donations<Info: Codable>(_ id: String) -> [Tips.Donation<Info>] {
    lock.withLock { saved.events[id] ?? [] }.compactMap { one in (try? JSONDecoder().decode([Info].self, from: one.info))?.first.map { Tips.Donation(date: one.date, info: $0) } }
  }
  func donate(_ id: String, _ info: some Codable) {
    guard let data = try? JSONEncoder().encode([info]) else { return }
    lock.withLock { saved.events[id] = (saved.events[id] ?? []).suffix(999) + [Donated(date: Date(), info: data)]; save() }
    changed()
  }

  private func save() {
    guard let file else { return }
    try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? JSONEncoder().encode(saved).write(to: file, options: .atomic)
  }
  private func changed() { for watcher in lock.withLock({ Array(watchers.values) }) { watcher() } }

  // MARK: Popovers
  // iOS shows one popover at a time. The other tips wait until it is gone.
  nonisolated(unsafe) private var popover: UUID?, dismissed: Set<UUID> = []
  /// Whether this view's tip may open now. It then has the place until it gives it back.
  func takesPopover(_ view: UUID, ready: Bool) -> Bool {
    lock.withLock {
      guard ready else { dismissed.remove(view); if popover == view { popover = nil; DispatchQueue.global().async { self.changed() } }; return false }
      guard !dismissed.contains(view), popover == nil || popover == view else { return false }
      popover = view; return true
    }
  }
  /// After a tap next to it, or when the view goes away
  func leavesPopover(_ view: UUID, forGood: Bool) {
    let had = lock.withLock { () -> Bool in
      if forGood { dismissed.remove(view) } else { dismissed.insert(view) }
      guard popover == view else { return false }
      popover = nil; return true
    }
    if had { changed() }
  }

  /// What `read` gives now, and then each time it gives something else.
  func updates<T: Equatable & Sendable>(_ read: @escaping @Sendable () -> T) -> AsyncStream<T> {
    AsyncStream { stream in
      let last = Last<T>()
      // Reading and telling in one step, so that a late reader doesn't tell something old.
      let look: @Sendable () -> Void = { last.lock.withLock { let now = read(); if now != last.value { last.value = now; stream.yield(now) } } }
      let key = lock.withLock { () -> Int in count += 1; watchers[count] = look; return count }
      stream.onTermination = { [weak self] _ in _ = self?.lock.withLock { self?.watchers.removeValue(forKey: key) } }
      look()
    }
  }
  private final class Last<T>: @unchecked Sendable { let lock = NSRecursiveLock(); var value: T? }
}
