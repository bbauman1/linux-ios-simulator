import UIKit
// Setters that are called by name, and batch updates from a closure that can't escape
final class Source: NSObject, UICollectionViewDataSource {
  var count = 3
  func collectionView(_ v: UICollectionView, numberOfItemsInSection section: Int) -> Int { count }
  func collectionView(_ v: UICollectionView, cellForItemAt i: IndexPath) -> UICollectionViewCell { v.dequeueReusableCell(withReuseIdentifier: "c", for: i) }
}
@MainActor func update(_ v: UICollectionView, _ changes: () -> Void) { v.performBatchUpdates({ changes() }, completion: { _ in }) }
@main struct Main {
  @MainActor static func main() {
    let label = UILabel()
    precondition(label.responds(to: #selector(setter: label.isHidden)))
    label.perform(#selector(setter: label.isHidden), with: true); precondition(label.isHidden)
    label.perform(#selector(setter: label.isHidden), with: false); precondition(!label.isHidden)
    label.perform(#selector(setter: label.text), with: "later"); precondition(label.text == "later")
    let source = Source(), v = UICollectionView(frame: CGRect(x: 0, y: 0, width: 300, height: 300), collectionViewLayout: UICollectionViewFlowLayout())
    v.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "c"); v.dataSource = source; v.layoutIfNeeded()
    update(v) { source.count = 4; v.insertItems(at: [IndexPath(item: 3, section: 0)]) }
    precondition(v.numberOfItems(inSection: 0) == 4)
    print("setters: passed")
  }
}
