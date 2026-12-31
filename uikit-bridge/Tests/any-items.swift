import Foundation
import SafariServices
import UIKit
// Items of AnyObject, and optional methods of a delegate that isn't one of UIKit's
func code(_ text: String) -> Int? {
  guard let json = try? JSONSerialization.jsonObject(with: Data(text.utf8), options: []), let table = json as? [String: AnyObject] else { return nil }
  let first = table["list"]?[0] as? Int
  return (table["error"]?["code"] as? Int).map { $0 + (first ?? 0) }
}
final class Page: NSObject, SFSafariViewControllerDelegate {
  var finished = 0
  weak var next: (any SFSafariViewControllerDelegate)?
  func safariViewControllerDidFinish(_ controller: SFSafariViewController) { finished += 1; next?.safariViewControllerDidFinish?(controller) }
  func safariViewController(_ controller: SFSafariViewController, activityItemsFor URL: URL, title: String?) -> [UIActivity] {
    next?.safariViewController?(controller, activityItemsFor: URL, title: title) ?? [UIActivity()]
  }
}
@main struct Main {
  @MainActor static func main() {
    precondition(code(#"{"error": {"code": 190}, "list": [2]}"#) == 192 && code("{}") == nil)
    let page = Page(), other = Page(), address = URL(string: "https://example.com")!, controller = SFSafariViewController(url: address)
    page.next = other; page.safariViewControllerDidFinish(controller)
    precondition(page.finished == 1 && other.finished == 1)
    precondition(page.safariViewController(controller, activityItemsFor: address, title: nil).count == 1)
    print("any-items: all passed")
  }
}
