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

@main struct Tests {
  static func main() {
    var heard = 0
    let center = Foundation.NotificationCenter.default
    let observer = center.addObserver(forName: Foundation.Notification.Name("own"), object: nil, queue: nil) { _ in MainActor.assumeIsolated { heard += 1 } }
    center.post(name: Foundation.Notification.Name("own"), object: nil)
    center.removeObserver(observer)
    precondition(heard == 1)
    precondition(String(format: "%.1f", 2.5) == "2.5" && String.localizedStringWithFormat("%d", 3) == "3")
    precondition(NSLocalizedString("own", comment: "") == "own")
    print("Types of an app with Foundation's names: passed")
  }
}
