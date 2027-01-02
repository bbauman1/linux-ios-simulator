import Foundation
import FoundationAdditions

/// A folder of saved games and its copy in iCloud. Each side has a number that grows with every upload: a folder that changed while its
/// copy got a new number elsewhere is in conflict. The copy is where files in iCloud are (SIM_ICLOUD), so devices that share that
/// folder share their games.
final class Folder: @unchecked Sendable {
  enum State { case syncing, closed, local(URL), ready(URL), failed(any Error), conflicted([Found]) }
  struct Found: Sendable { var url: URL, isLocal: Bool, computer: String, date: Date }
  private struct Base: Codable { var number = 0, digest: UInt64 = 0 }
  private struct About: Codable { var number: Int, computer: String, date: Date, folder: String }

  private let data: URL, baseFile: URL, cloud: URL?, computer: String
  private let lock = NSLock(), queue = DispatchQueue(label: "GameSave")
  private var now = State.syncing, waiting: [() -> Void] = []
  private let files = FileManager.default

  init(_ identifier: String?, computer: String) {
    self.computer = computer
    let name = (identifier ?? _CloudFiles.mainContainer).replacingOccurrences(of: "/", with: "_")
    let home = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true).appendingPathComponent("Library/Application Support/GameSave", isDirectory: true).appendingPathComponent(name, isDirectory: true)
    data = home.appendingPathComponent("Data", isDirectory: true); baseFile = home.appendingPathComponent("synced.plist")
    cloud = _CloudFiles.container(identifier)?.appendingPathComponent(".GameSave", isDirectory: true)
    queue.async { [self] in begin() }
  }
  var state: State { lock.withLock { now } }
  private func become(_ state: State) {
    let all = lock.withLock { () -> [() -> Void] in
      if case .closed = now { return [] }  // for good
      now = state
      if case .syncing = state { return [] }
      defer { waiting = [] }
      return waiting
    }
    for one in all { one() }
  }
  func finished(_ done: @escaping () -> Void) {
    let wait = lock.withLock { () -> Bool in if case .syncing = now { waiting.append(done); return true }; return false }
    if !wait { done() }
  }

  // MARK: Both sides
  private var base: Base { get { (try? PropertyListDecoder().decode(Base.self, from: Data(contentsOf: baseFile))) ?? Base(number: 0, digest: digest(nil)) } }
  private func setBase(_ number: Int) throws { try PropertyListEncoder().encode(Base(number: number, digest: digest(data))).write(to: baseFile, options: .atomic) }
  private func about() -> About? { cloud.flatMap { try? PropertyListDecoder().decode(About.self, from: Data(contentsOf: $0.appendingPathComponent("about.plist"))) } }
  /// Of the names and contents, FNV-1a
  private func digest(_ folder: URL?) -> UInt64 {
    var hash: UInt64 = 0xcbf29ce484222325
    func add(_ bytes: some Sequence<UInt8>) { for b in bytes { hash = (hash ^ UInt64(b)) &* 0x100000001b3 } }
    for path in folder.flatMap({ try? files.subpathsOfDirectory(atPath: $0.path) })?.sorted() ?? [] { add(path.utf8); add([0]); if let d = files.contents(atPath: folder!.appendingPathComponent(path).path) { add(d) }; add([1]) }
    return hash
  }
  private func changed(_ folder: URL) -> Date {
    let all = [folder.path] + ((try? files.subpathsOfDirectory(atPath: folder.path)) ?? []).map { folder.appendingPathComponent($0).path }
    return all.compactMap { (try? files.attributesOfItem(atPath: $0))?[.modificationDate] as? Date }.max() ?? Date()
  }
  private func replace(_ to: URL, with from: URL) throws {
    guard to.standardizedFileURL != from.standardizedFileURL else { return }
    let new = to.deletingLastPathComponent().appendingPathComponent("new-" + UUID().uuidString)
    try files.copyItem(at: from, to: new)
    try? files.removeItem(at: to)
    try files.moveItem(at: new, to: to)
  }

  private func begin() {
    do {
      try files.createDirectory(at: data, withIntermediateDirectories: true)
      guard let cloud else { return become(.local(data)) }
      try files.createDirectory(at: cloud, withIntermediateDirectories: true)
      let base = base, isChanged = digest(data) != base.digest
      guard let about = about(), about.number != base.number else { if isChanged { try upload() }; return become(.ready(data)) }
      let theirs = cloud.appendingPathComponent(about.folder, isDirectory: true)
      if isChanged, digest(data) != digest(theirs) {
        // Both can be read and changed by the game, so the other one is a copy too.
        let copy = files.temporaryDirectory.appendingPathComponent("GameSave-" + UUID().uuidString, isDirectory: true)
        try files.copyItem(at: theirs, to: copy)
        return become(.conflicted([Found(url: data, isLocal: true, computer: computer, date: changed(data)), Found(url: copy, isLocal: false, computer: about.computer, date: about.date)]))
      }
      try replace(data, with: theirs); try setBase(about.number)
      become(.ready(data))
    } catch { become(.failed(error)) }
  }
  private func upload() throws {
    guard let cloud else { return }
    let old = about(), name = "Data-" + UUID().uuidString
    try files.copyItem(at: data, to: cloud.appendingPathComponent(name, isDirectory: true))
    let about = About(number: (old?.number ?? 0) + 1, computer: computer, date: changed(data), folder: name)
    try PropertyListEncoder().encode(about).write(to: cloud.appendingPathComponent("about.plist"), options: .atomic)
    if let old { try? files.removeItem(at: cloud.appendingPathComponent(old.folder)) }
    try setBase(about.number)
  }
  /// Uploads what the game wrote, unless another device was first: then the next time it is opened tells of the conflict.
  private func uploadPending() -> Bool {
    guard case .ready = state, digest(data) != base.digest, about().map({ $0.number == base.number }) ?? true else { return false }
    return (try? upload()) != nil
  }

  func resolve(with url: URL) {
    guard case .conflicted = state else { return }
    become(.syncing)
    queue.async { [self] in do { try replace(data, with: url); try upload(); become(.ready(data)) } catch { become(.failed(error)) } }
  }
  func pending(_ done: @escaping @Sendable (Bool) -> Void) { queue.async { [self] in done(uploadPending()) } }
  func close() {
    queue.sync { _ = uploadPending() }
    become(.closed)
  }
  deinit { if case .closed = now {} else { _ = uploadPending() } }
}
