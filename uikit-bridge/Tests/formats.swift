// Attributed strings from HTML and RTF, and effects while a section scrolls sideways.
import UIKit

final class Rows: NSObject, UICollectionViewDataSource {
    func collectionView(_ v: UICollectionView, numberOfItemsInSection section: Int) -> Int { 6 }
    func collectionView(_ v: UICollectionView, cellForItemAt p: IndexPath) -> UICollectionViewCell { v.dequeueReusableCell(withReuseIdentifier: "c", for: p) }
}
@main struct Test {
    @MainActor static func main() throws {
        var failed = 0
        func check(_ name: String, _ ok: Bool) { if !ok { failed += 1; print("FAILED \(name)") } }

        let html = "<p>One <b style=\"color:#f00\">two</b> <a href=\"https://example.com/x\">three</a></p>"
        let s = try NSAttributedString(data: Data(html.utf8), options: [.documentType: NSAttributedString.DocumentType.html, .characterEncoding: String.Encoding.utf8.rawValue], documentAttributes: nil)
        check("text", s.string == "One two three\n")
        let two = s.attributes(at: 4, effectiveRange: nil)
        check("bold", (two[.font] as? UIFont)?.fontDescriptor.symbolicTraits.contains(.traitBold) == true && (two[.foregroundColor] as? UIColor) == UIColor(red: 1, green: 0, blue: 0, alpha: 1))
        check("link", (s.attribute(.link, at: 8, effectiveRange: nil) as? URL)?.absoluteString == "https://example.com/x")
        check("space below", (two[.paragraphStyle] as? NSParagraphStyle)?.paragraphSpacing == 12)
        let whole = NSRange(location: 0, length: s.length)
        let rtf = try s.data(from: whole, documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
        check("rtf", rtf.starts(with: Data("{\\rtf1".utf8)))
        var found: NSDictionary?
        let back = NSMutableAttributedString()
        try back.read(from: rtf, documentAttributes: &found)
        check("back", back.string == s.string && found?["DocumentType"] as? NSAttributedString.DocumentType == .rtf)
        do { _ = try NSAttributedString(data: Data("x".utf8), options: [.documentType: NSAttributedString.DocumentType.rtf]); check("not rtf", false) } catch { check("error", (error as NSError).code == 259) }

        let item = NSCollectionLayoutItem(layoutSize: .init(widthDimension: .absolute(100), heightDimension: .absolute(80)))
        item.edgeSpacing = NSCollectionLayoutEdgeSpacing(leading: .fixed(10), top: nil, trailing: .fixed(10), bottom: nil)
        let group = NSCollectionLayoutGroup.horizontal(layoutSize: .init(widthDimension: .absolute(120), heightDimension: .absolute(80)), subitems: [item])
        let section = NSCollectionLayoutSection(group: group)
        section.orthogonalScrollingBehavior = .continuous
        var seen = 0
        section.visibleItemsInvalidationHandler = { items, offset, environment in
            seen = items.count
            items.forEach { $0.alpha = $0.indexPath.item == 1 ? 0.25 : 1; $0.transform = CGAffineTransform(scaleX: 0.5, y: 0.5) }
            check("environment", environment.container.contentSize.width == 393 && offset.x == 0)
        }
        let view = UICollectionView(frame: CGRect(x: 0, y: 0, width: 393, height: 300), collectionViewLayout: UICollectionViewCompositionalLayout(section: section)), rows = Rows()
        view.contentInsetAdjustmentBehavior = .never
        view.register(UICollectionViewCell.self, forCellWithReuseIdentifier: "c")
        view.dataSource = rows
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
        window.addSubview(view)
        window.isHidden = false
        view.layoutIfNeeded()
        let cell = view.cellForItem(at: IndexPath(item: 1, section: 0))
        check("effects", seen == 4 && cell?.alpha == 0.25 && cell?.transform.a == 0.5 && cell?.center.x == 180)
        if failed > 0 { print("seen \(seen), cell \(String(describing: cell))"); exit(1) }
        print("formats: all passed")
    }
}
