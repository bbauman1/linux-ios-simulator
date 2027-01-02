// UIKit calls the delegate methods of a file that doesn't import UIKit itself.
import UIKit

@main @MainActor struct Main {
    static func main() {
        let grid = UICollectionView(frame: CGRect(x: 0, y: 0, width: 200, height: 300), collectionViewLayout: UICollectionViewFlowLayout()), one = OneCell()
        grid.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "c")
        grid.dataSource = one; grid.delegate = one
        grid.layoutIfNeeded()
        guard one.asked > 0, grid.visibleCells.first?.frame == CGRect(x: 0, y: 0, width: 200, height: 70) else { print("FAIL", one.asked, grid.visibleCells.map(\.frame)); exit(1) }
        print("leaking-imports: all passed")
    }
}
