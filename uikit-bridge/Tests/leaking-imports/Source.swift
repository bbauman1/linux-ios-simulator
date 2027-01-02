import Foundation

/// UIKit's names are known here because the other file imports UIKit.
class OneCell: NSObject { var asked = 0 }
extension OneCell: UICollectionViewDataSource {
    func collectionView(_ v: UICollectionView, numberOfItemsInSection s: Int) -> Int { 1 }
    func collectionView(_ v: UICollectionView, cellForItemAt p: IndexPath) -> UICollectionViewCell { v.dequeueReusableCell(withReuseIdentifier: "c", for: p) }
}
extension OneCell: UICollectionViewDelegateFlowLayout {
    func collectionView(_ v: UICollectionView, layout: UICollectionViewLayout, sizeForItemAt p: IndexPath) -> CGSize { asked += 1; return CGSize(width: v.bounds.width, height: 70) }
}
