// An app may have types of its own with Foundation's names. The files that are compiled into its modules must not mix them up.
import Foundation

struct Notification { struct Name {} }
struct NotificationCenter {}
struct Timer {}
struct TimeInterval {}
struct OperationQueue {}
struct BlockOperation {}
struct RunLoop {}
struct Bundle {}
struct Locale {}
struct URL {}
struct URLResourceKey {}
struct URLResourceValues {}
struct Date {}
struct Set {}

// Kingfisher lets OperationQueue fulfil a protocol of its own. So the replaced methods have to be public.
public protocol Working { func addOperation(_ block: @Sendable @escaping () -> Void) }
extension Foundation.OperationQueue: Working {}
public protocol Telling { func addObserver(forName name: Foundation.Notification.Name?, object: Any?, queue: Foundation.OperationQueue?, using block: @escaping @Sendable (Foundation.Notification) -> Void) -> any NSObjectProtocol }
extension Foundation.NotificationCenter: Telling {}
public protocol Performing { func perform(_ block: @escaping @Sendable () -> Void) }
extension Foundation.RunLoop: Performing {}
public protocol Translating { func localizedString(forKey key: String, value: String?, table: String?) -> String }
extension Foundation.Bundle: Translating {}

// Subclasses of the types that the file replaces, as a package would offer them
open class NameFormatter: PersonNameComponentsFormatter, @unchecked Sendable {}
open class Term: NSExpression, @unchecked Sendable {}
open class Comparison: NSComparisonPredicate, @unchecked Sendable {}

// As in swift-http-types, which only sees what it imports itself (MemberImportVisibility). If a module under Foundation imports
// RegexBuilder, the separator counts as a regex here, and the package doesn't build.
func parts(_ text: String) -> [String] { Array(text.split(separator: "; ", omittingEmptySubsequences: false).lazy.map { String($0) }) }

@main struct Tests {
  static func main() {
    var heard = 0
    let center = Foundation.NotificationCenter.default
    let observer = center.addObserver(forName: Foundation.Notification.Name("own"), object: nil, queue: nil) { _ in MainActor.assumeIsolated { heard += 1 } }
    center.post(name: Foundation.Notification.Name("own"), object: nil)
    precondition(parts("a; b") == ["a", "b"])
    center.removeObserver(observer)
    precondition(heard == 1)
    precondition(String(format: "%.1f", 2.5) == "2.5" && String.localizedStringWithFormat("%d", 3) == "3")
    precondition(NSLocalizedString("own", comment: "") == "own")
    let queue = Foundation.OperationQueue(), working: any Working = queue, hits = Hits()
    working.addOperation { hits.add() }; queue.addOperation { hits.add() }; queue.waitUntilAllOperationsAreFinished()
    precondition(hits.count == 2)
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("own-\(UUID().uuidString)"), manager = FileManager.default
    try! manager.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? manager.removeItem(at: folder) }
    let old = folder.appendingPathComponent("old"), new = folder.appendingPathComponent("new"), kept = folder.appendingPathComponent("kept")
    func text(_ url: Foundation.URL) -> String? { try? String(contentsOf: url, encoding: .utf8) }
    try! Data("1".utf8).write(to: old); try! Data("2".utf8).write(to: new)
    precondition(try! manager.replaceItemAt(old, withItemAt: new) == old && text(old) == "2" && text(new) == nil)
    try! Data("3".utf8).write(to: new); try! manager.replaceItemAt(old, withItemAt: new, backupItemName: "kept", options: .withoutDeletingBackupItem)
    precondition(text(old) == "3" && text(kept) == "2")
    precondition((try? manager.replaceItemAt(old, withItemAt: new)) == nil && text(old) == "3")
    // Sockets with the types of Apple's constants
    var pair: [Int32] = [0, 0], on: Int32 = 1, waiting: Int32 = 0, size = socklen_t(4); let stream: Int32 = SOCK_STREAM
    precondition(socketpair(AF_UNIX, SOCK_STREAM, 0, &pair) == 0 && stream == 1 && setsockopt(pair[0], SOL_SOCKET, SO_NOSIGPIPE, &on, socklen_t(MemoryLayout<Int32>.size)) == 0)
    precondition(write(pair[0], "abc", 3) == 3 && getsockopt(pair[1], SOL_SOCKET, SO_NREAD, &waiting, &size) == 0 && waiting == 3)
    shutdown(pair[1], SHUT_RDWR); close(pair[1]); precondition(send(pair[0], "abc", 3, 0) == -1 && errno == EPIPE)
    precondition(setsockopt(pair[0], SOL_SOCKET, SO_SNDBUF, &on, size) == 0 && Int32(SOCK_STREAM.rawValue) == 1 && Int32(IPPROTO_TCP) == 6); close(pair[0])
    let progress = Progress(totalUnitCount: 4); progress.completedUnitCount = 1
    precondition(progress.localizedDescription == "25% completed" && progress.localizedAdditionalDescription == "1 of 4")
    progress.localizedDescription = "Working"; precondition(progress.localizedDescription == "Working"); progress.localizedDescription = nil; precondition(progress.localizedDescription == "25% completed")
    var list: UnsafeMutablePointer<ifaddrs>?; precondition(getifaddrs(&list) == 0)
    let names = Swift.Set(sequence(first: list!, next: { $0.pointee.ifa_next }).map { String(cString: $0.pointee.ifa_name) }); Glibc.freeifaddrs(list)
    precondition(!names.contains("en0") || (if_nametoindex("en0") > 1 && !names.contains("eth0")), "\(names)"); precondition(if_nametoindex("lo") == 1 && if_nametoindex("none") == 0)
    print("Interfaces: \(names.sorted().joined(separator: " "))")
    let begun = Foundation.Date(), due = Foundation.Timer(timeInterval: 0.2, repeats: false) { _ in hits.add() }
    Foundation.RunLoop.main.add(due, forMode: .default); Foundation.RunLoop.main.run(until: Foundation.Date(timeIntervalSinceNow: 0.05))
    precondition(hits.count == 2, "a timer is due after its interval")
    while hits.count == 2, Foundation.Date().timeIntervalSince(begun) < 5 { Foundation.RunLoop.main.run(until: Foundation.Date(timeIntervalSinceNow: 0.05)) }
    precondition(hits.count == 3 && Foundation.Date().timeIntervalSince(begun) >= 0.19)
    print("Types of an app with Foundation's names: passed")
  }
}
final class Hits: @unchecked Sendable { private let lock = NSLock(); private(set) var count = 0; func add() { lock.withLock { count += 1 } } }
