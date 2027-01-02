// A delegate that hands a fetched results controller's calls on, and text storage in a file that only imports SwiftUI.
import CoreData
import UIKit

final class Inner: NSObject, NSFetchedResultsControllerDelegate {
    var calls: [String] = []
    func controllerWillChangeContent(_ controller: NSFetchedResultsController<any NSFetchRequestResult>) { calls.append("will") }
    func controllerDidChangeContent(_ controller: NSFetchedResultsController<any NSFetchRequestResult>) { calls.append("did") }
}
final class Outer: NSObject, NSFetchedResultsControllerDelegate {
    weak var inner: (any NSFetchedResultsControllerDelegate)?
    func controllerWillChangeContent(_ controller: NSFetchedResultsController<any NSFetchRequestResult>) { inner?.controllerWillChangeContent?(controller) }
    func controllerDidChangeContent(_ controller: NSFetchedResultsController<any NSFetchRequestResult>) { inner?.controllerDidChangeContent?(controller) }
}
@main enum Main {
    @MainActor static func main() {
        let inner = Inner(), outer = Outer(); outer.inner = inner
        let request = NSFetchRequest<any NSFetchRequestResult>(entityName: "A"); request.sortDescriptors = []
        let controller = NSFetchedResultsController(fetchRequest: request, managedObjectContext: NSManagedObjectContext(concurrencyType: .mainQueueConcurrencyType), sectionNameKeyPath: nil, cacheName: nil)
        outer.controllerWillChangeContent(controller); outer.controllerDidChangeContent(controller)
        precondition(inner.calls == ["will", "did"], "\(inner.calls)")
        let view = UITextView(); view.text = "abc"
        let storage = view.textStorage
        storage.addAttribute(.kern, value: 2, range: NSRange(location: 0, length: 1))
        precondition(count(storage) == 3)
        print("ok")
    }
    static func count(_ text: NSAttributedString) -> Int { text.length }
}
