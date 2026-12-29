import UIKit

/// Tile heights shared by both apps, so the columns fill the same way.
let waterfallHeights: [CGFloat] = [120, 180, 90, 150, 210, 100, 160, 130, 190, 110, 140, 170, 95, 200, 125, 155]

/// Puts each tile in the shortest of two columns.
final class WaterfallLayout: UICollectionViewLayout {
    private var attributes: [UICollectionViewLayoutAttributes] = []
    private var height: CGFloat = 0

    override func prepare() {
        super.prepare()
        guard let collectionView else { return }
        let width = (collectionView.bounds.width - 16 * 2 - 12) / 2
        var bottoms: [CGFloat] = [16, 16]
        attributes = (0..<collectionView.numberOfItems(inSection: 0)).map { item in
            let column = bottoms[0] <= bottoms[1] ? 0 : 1
            let result = UICollectionViewLayoutAttributes(forCellWith: IndexPath(item: item, section: 0))
            result.frame = CGRect(x: 16 + CGFloat(column) * (width + 12), y: bottoms[column], width: width, height: waterfallHeights[item])
            bottoms[column] = result.frame.maxY + 12
            return result
        }
        height = bottoms.max()! + 4
    }

    override var collectionViewContentSize: CGSize { CGSize(width: collectionView?.bounds.width ?? 0, height: height) }

    override func layoutAttributesForElements(in rect: CGRect) -> [UICollectionViewLayoutAttributes]? {
        attributes.filter { $0.frame.intersects(rect) }
    }

    override func layoutAttributesForItem(at indexPath: IndexPath) -> UICollectionViewLayoutAttributes? { attributes[indexPath.item] }

    override func shouldInvalidateLayout(forBoundsChange newBounds: CGRect) -> Bool { newBounds.width != collectionView?.bounds.width }
}

final class WaterfallViewController: UIViewController, UICollectionViewDataSource {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Waterfall"
        view.backgroundColor = .systemBackground
        let collectionView = UICollectionView(frame: view.bounds, collectionViewLayout: WaterfallLayout())
        collectionView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        collectionView.register(TileCell.self, forCellWithReuseIdentifier: "tile")
        collectionView.dataSource = self
        view.addSubview(collectionView)
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { waterfallHeights.count }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "tile", for: indexPath) as! TileCell
        cell.show(indexPath.item, id: "fall")
        return cell
    }
}
