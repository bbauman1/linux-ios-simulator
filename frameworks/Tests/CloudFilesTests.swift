import Foundation
import FoundationAdditions

// Files in iCloud, and searches that go on. Started again with SIM_ICLOUD, which is read once.
@main struct Main {
  nonisolated static func names(_ q: NSMetadataQuery) -> [String] { q.results.map { ($0 as! NSMetadataItem).value(forAttribute: NSMetadataItemFSNameKey) as! String }.sorted() }
  nonisolated static func names(_ n: Notification, _ key: String) -> [String] { ((n.userInfo?[key] as? [NSMetadataItem]) ?? []).map { $0.value(forAttribute: NSMetadataItemFSNameKey) as! String }.sorted() }
  static func main() {
    let files = FileManager.default, home = files.temporaryDirectory.appendingPathComponent("cloud-\(getpid())")
    if ProcessInfo.processInfo.environment["SIM_ICLOUD"] == nil {
      check(files.ubiquityIdentityToken == nil && files.url(forUbiquityContainerIdentifier: nil) == nil, "nobody is signed in")
      let again = Process(); again.executableURL = URL(fileURLWithPath: "/proc/self/exe").resolvingSymlinksInPath()
      again.environment = ProcessInfo.processInfo.environment.merging(["SIM_ICLOUD": home.path]) { $1 }
      try! again.run(); again.waitUntilExit(); same(again.terminationStatus, 0, "signed in")
      finish("Files in iCloud, without an account")
      return
    }
    let box = files.url(forUbiquityContainerIdentifier: "iCloud.com.example.notes")!, documents = box.appendingPathComponent("Documents")
    check(files.ubiquityIdentityToken != nil && box.lastPathComponent == "iCloud~com~example~notes", "container"); check(files.url(forUbiquityContainerIdentifier: "a/b") == nil, "not a name")
    try! files.createDirectory(at: documents, withIntermediateDirectories: true)
    let mine = files.temporaryDirectory.appendingPathComponent("one-\(getpid()).txt"), one = documents.appendingPathComponent("one.txt")
    try! Data("1".utf8).write(to: mine); try! Data("x".utf8).write(to: box.appendingPathComponent("settings"))
    check(!files.isUbiquitousItem(at: mine), "a file of this device")
    try! files.setUbiquitous(true, itemAt: mine, destinationURL: one)
    check(files.isUbiquitousItem(at: one) && !files.fileExists(atPath: mine.path), "moved there"); check((try? files.startDownloadingUbiquitousItem(at: one)) != nil && (try? files.startDownloadingUbiquitousItem(at: documents.appendingPathComponent("no"))) == nil, "here already")
    check((try? files.setUbiquitous(true, itemAt: one, destinationURL: mine)) == nil, "not a place in iCloud")

    nonisolated(unsafe) let search = NSMetadataQuery(), everything = NSMetadataQuery()
    search.searchScopes = [NSMetadataQueryUbiquitousDocumentsScope]; search.predicate = NSPredicate { item, _ in ((item as! NSDictionary)[NSMetadataItemFSNameKey] as! String).hasSuffix(".txt") }
    search.notificationBatchingInterval = 0.5
    nonisolated(unsafe) var steps: [String] = []
    nonisolated(unsafe) let center = NotificationCenter.default
    _ = center.addObserver(forName: .NSMetadataQueryDidFinishGathering, object: search, queue: nil) { _ in
      steps.append("found \(names(search))")
      let item = search.result(at: 0) as! NSMetadataItem
      check(item.value(forAttribute: NSMetadataUbiquitousItemDownloadingStatusKey) as? String == NSMetadataUbiquitousItemDownloadingStatusCurrent && item.value(forAttribute: NSMetadataItemIsUbiquitousKey) as? Bool == true, "its state")
      try! Data("2".utf8).write(to: documents.appendingPathComponent("two.txt")); try! Data("3".utf8).write(to: documents.appendingPathComponent("three.png"))
    }
    _ = center.addObserver(forName: .NSMetadataQueryDidUpdate, object: search, queue: nil) { n in
      steps.append("+\(names(n, NSMetadataQueryUpdateAddedItemsKey)) -\(names(n, NSMetadataQueryUpdateRemovedItemsKey)) now \(names(search))")
      if steps.count == 2 { try! FileManager.default.removeItem(at: one) } else { search.stop(); try! Data("4".utf8).write(to: documents.appendingPathComponent("four.txt")) }
    }
    everything.searchScopes = [NSMetadataQueryUbiquitousDataScope]; everything.predicate = NSPredicate(value: true)
    check(search.start() && everything.start(), "started")
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 2.6))
    same(steps, ["found [\"one.txt\"]", "+[\"two.txt\"] -[] now [\"one.txt\", \"two.txt\"]", "+[] -[\"one.txt\"] now [\"two.txt\"]"], "what the search told")
    same(names(everything), ["settings"], "what isn't a document")
    everything.stop()
    try? files.removeItem(at: home)
    finish("Files in iCloud")
  }
}
