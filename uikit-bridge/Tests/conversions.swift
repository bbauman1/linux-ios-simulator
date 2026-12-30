// Checks the values that pass between SwiftUI and UIKit. Run with scripts/test.sh.
import SwiftUI
import UIKit
import FoundationNetworking
import CoreText

final class Forwarder: NSObject, URLSessionTaskDelegate, @unchecked Sendable { var called = false; func urlSession(_ s: URLSession, task: URLSessionTask, didCompleteWithError e: Error?) { called = true } }
/// Not on the main actor, which Swift 5 mode lets pass
final class Coordinator: NSObject, UINavigationControllerDelegate { init(_ c: UINavigationController) { super.init(); c.delegate = self } }
@main struct Test {
    @MainActor static func main() {
        var failed = 0
        func check(_ name: String, _ ok: Bool) { if !ok { failed += 1; print("FAILED \(name)") } }
        func rgb(_ c: Color, _ scheme: ColorScheme) -> [Int] {
            var env = EnvironmentValues(); env.colorScheme = scheme
            let r = c.resolve(in: env); return [r.red, r.green, r.blue, r.opacity].map { Int(($0 * 255).rounded()) }
        }
        check("plain color", rgb(Color(UIColor(red: 1, green: 0, blue: 0.2, alpha: 0.6)), .light) == [255, 0, 51, 153])
        check("dynamic color, light", rgb(Color(.systemGray6), .light) == [242, 242, 247, 255])
        check("dynamic color, dark", rgb(Color(uiColor: .systemGray6), .dark) == [28, 28, 30, 255])
        let back = UIColor(Color.primary)
        var w = CGFloat(0), a = CGFloat(0), g = CGFloat(0), b = CGFloat(0)
        _ = back.resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark)).getRed(&w, green: &g, blue: &b, alpha: &a)
        check("SwiftUI color in dark", w == 1 && a == 1)
        UINavigationBar.appearance().titleTextAttributes = [.foregroundColor: UIColor.red]
        check("appearance() remembers", (UINavigationBar.appearance().titleTextAttributes?[.foregroundColor] as? UIColor) == .red && UINavigationBar.appearance().barTintColor == nil)
        let literal: UIColor = #colorLiteral(red: 1, green: 0, blue: 0, alpha: 1)
        check("color literal", literal == UIColor(red: 1, green: 0, blue: 0, alpha: 1))
        _ = Coordinator(UINavigationController())
        let twoSteps = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { $0.cgContext.setFillColor(UIColor.red.cgColor); $0.cgContext.addRect(CGRect(x: 0, y: 0, width: 4, height: 4)); $0.cgContext.drawPath(using: .fill) }
        check("a path added and drawn through cgContext twice", (twoSteps.cgImage?.dataProvider?.data as Data?)?.prefix(4).elementsEqual([255, 0, 0, 255]) == true)
        let red = UIImage(ciImage: CIImage(color: CIColor(red: 1, green: 0, blue: 0)).cropped(to: CGRect(x: 0, y: 0, width: 4, height: 2)))
        check("UIImage(ciImage:)", red.size == CGSize(width: 4, height: 2) && red.preparingThumbnail(of: CGSize(width: 2, height: 1))?.size == CGSize(width: 2, height: 1))
        let forwarder: URLSessionTaskDelegate = Forwarder()
        (forwarder as? URLSessionTaskDelegate)?.urlSession?(URLSession.shared, task: URLSession.shared.dataTask(with: URL(string: "http://localhost")!), didCompleteWithError: nil)
        check("optional call of a session delegate", (forwarder as! Forwarder).called)
        let clip = NSTextAttachment()
        clip.bounds = CGRect(x: 0, y: 0, width: 30, height: 10)
        let clipped = NSAttributedString(attachment: clip)
        check("attachment", clipped.length == 1 && clipped.attribute(.attachment, at: 0, effectiveRange: nil) as? NSTextAttachment === clip)
        check("font names", UIFont.familyNames.allSatisfy { !UIFont.fontNames(forFamilyName: $0).isEmpty } && !UIFont.familyNames.isEmpty && UIFont.fontNames(forFamilyName: "No such family").isEmpty)
        let tab = UITabBarItem(title: "A", image: nil, tag: 0)
        tab.imageInsets = UIEdgeInsets(top: 5, left: 0, bottom: -5, right: 0)
        check("imageInsets", tab.imageInsets.bottom == -5)
        let large = UIFont.systemFont(ofSize: 40), centered = NSMutableParagraphStyle()
        centered.alignment = .center; centered.firstLineHeadIndent = 7
        check("UIFont as CTFont", CTFontGetSize(large as CTFont) == 40)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: "Wide", attributes: [.font: large, .foregroundColor: UIColor.red, .paragraphStyle: centered]))
        check("UIKit font in a CTLine", abs(CTLineGetTypographicBounds(line, nil, nil, nil) - Double(("Wide" as NSString).size(withAttributes: [.font: large]).width)) < 1)
        check("feature keys", UIFontDescriptor.FeatureKey.type == .featureIdentifier)
        check("system font", Font(UIFont.systemFont(ofSize: 20, weight: .semibold)) == .system(size: 20, weight: .semibold, design: .default))
        check("italic font", Font(UIFont.italicSystemFont(ofSize: 11)) == .system(size: 11, weight: .regular, design: .default).italic())
        check("monospaced font", Font(UIFont.monospacedSystemFont(ofSize: 9, weight: .bold)) == .system(size: 9, weight: .bold, design: .monospaced))
        let image = UIGraphicsImageRenderer(size: CGSize(width: 10, height: 8)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 5, height: 8)) }
        check("same image twice", Image(uiImage: image) == Image(uiImage: image))
        let host = UIHostingController(rootView: Image(uiImage: image))
        check("image size", host.sizeThatFits(in: CGSize(width: 100, height: 100)) == CGSize(width: 10, height: 8))
        var plain = AttributedString("Wide words"); plain.font = Font.system(size: 30)
        var words = AttributedString("Wide words"); words.font = UIFont.systemFont(ofSize: 30); words.foregroundColor = .red; words.underlineStyle = .single
        func size(_ s: AttributedString) -> CGSize { UIHostingController(rootView: Text(s)).sizeThatFits(in: CGSize(width: 500, height: 500)) }
        check("UIKit's font in a Text, \(size(words)) \(size(plain))", size(words) == size(plain) && size(words).height > 30)
        let drawn = ImageRenderer(content: Text(words)).uiImage?.cgImage
        let bytes = (drawn?.dataProvider?.data).map { [UInt8]($0 as Data) } ?? []
        // Red letters, and a line under all of them: a row that is mostly red
        let perRow = drawn?.bytesPerRow ?? 1
        var most = 0
        for row in stride(from: 0, to: bytes.count, by: perRow) {
            var count = 0
            for x in stride(from: row, to: min(row + perRow, bytes.count) - 3, by: 4) where max(bytes[x], bytes[x + 2]) > 200 && min(bytes[x], bytes[x + 2]) < 100 && bytes[x + 1] < 100 { count += 1 }
            most = max(most, count)
        }
        check("UIKit's red and underline in a Text, \(most) of \(drawn?.width ?? 0)", most * 10 > (drawn?.width ?? 1) * 8)
        check("text sizes", DynamicTypeSize(UIContentSizeCategory.accessibilityLarge) == .accessibility2 && UIContentSizeCategory(DynamicTypeSize.small) == .small)
        check("color scheme", ColorScheme(UIUserInterfaceStyle.dark) == .dark && ColorScheme(.unspecified) == nil && UIUserInterfaceStyle(ColorScheme.light) == .light)
        // What the user chose, kept in an archive
        func again<T: NSObject & NSSecureCoding>(_ v: T) -> T? { (try? NSKeyedArchiver.archivedData(withRootObject: v, requiringSecureCoding: true)).flatMap { try? NSKeyedUnarchiver.unarchivedObject(ofClass: T.self, from: $0) } }
        for font in [UIFont.systemFont(ofSize: 15), .systemFont(ofSize: 21, weight: .heavy), .italicSystemFont(ofSize: 12), .monospacedSystemFont(ofSize: 14, weight: .regular), UIFont(name: "Georgia", size: 18) ?? .boldSystemFont(ofSize: 9)] {
            let back = again(font)
            check("archived font \(font.fontName) \(font.pointSize), now \(back?.fontName ?? "none") \(back?.pointSize ?? 0)", back?.fontName == font.fontName && back?.pointSize == font.pointSize)
        }
        check("archived color", again(UIColor(red: 0.2, green: 0.4, blue: 0.6, alpha: 0.5)) == UIColor(red: 0.2, green: 0.4, blue: 0.6, alpha: 0.5))
        check("archived dynamic color", again(UIColor.systemBackground)?.resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark)) == UIColor(red: 0, green: 0, blue: 0, alpha: 1))
        check("scaled value", UIFontMetrics(forTextStyle: .body).scaledValue(for: 10) == 10 && UIFontMetrics.default.scaledValue(for: 10, compatibleWith: nil) == 10)
        print(failed == 0 ? "conversions: all passed" : "conversions: \(failed) failed")
        exit(failed == 0 ? 0 : 1)
    }
}
