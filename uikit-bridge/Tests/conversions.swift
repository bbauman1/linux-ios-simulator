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
        // A closure that doesn't escape can be used in one that UIKit only borrows
        func drawn(_ f: (CGRect) -> UIColor) -> UIImage { UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { c in f(c.format.bounds).setFill(); c.fill(c.format.bounds) } }
        var asked = 0
        check("borrowed closure", drawn { asked += Int($0.width); return .red }.size.width == 2 && asked == 2)
        let shrunk = CALayer(); shrunk.minificationFilter = .trilinear; shrunk.contentsFormat = .RGBA16Float
        check("layer filters", shrunk.minificationFilter == .trilinear && shrunk.magnificationFilter == .linear && shrunk.contentsFormat == .RGBA16Float)
        let centred = NSMutableParagraphStyle(); centred.alignment = .center
        check("attributes from a dictionary", AttributeContainer([.paragraphStyle: centred, .foregroundColor: UIColor.red]).paragraphStyle?.alignment == .center)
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
        check("text sizes", DynamicTypeSize(UIContentSizeCategory.accessibilityLarge) == .accessibility2 && UIContentSizeCategory(DynamicTypeSize.small) == .small)
        check("color scheme", ColorScheme(UIUserInterfaceStyle.dark) == .dark && ColorScheme(.unspecified) == nil && UIUserInterfaceStyle(ColorScheme.light) == .light)
        let copies = CAReplicatorLayer()
        copies.instanceCount = 3; copies.instanceTransform = CATransform3DMakeTranslation(5, 0, 0); copies.instanceColor = UIColor.red.cgColor
        check("replicator", copies.instanceCount == 3 && copies.instanceTransform.m41 == 5 && copies.instanceDelay == 0)
        check("orientations", UIInterfaceOrientation.landscapeLeft.isLandscape && !UIInterfaceOrientation.portrait.isLandscape && UIDeviceOrientation.faceUp.isFlat && !UIDeviceOrientation.unknown.isValidInterfaceOrientation)
        check("equalTo", CGRect.zero.equalTo(.zero) && !CGPoint.zero.equalTo(CGPoint(x: 1, y: 0)))
        let steps = Steps(), undo = UndoManager()
        undo.registerUndo(withTarget: steps, selector: #selector(Steps.back), object: nil)
        undo.registerUndo(withTarget: steps, selector: #selector(Steps.add(_:)), object: NSNumber(value: 4))
        undo.undo()
        check("undo by selector", steps.total == 5)
        let dial = Dial(); dial.accessibilityIncrement(); (dial as UIView).accessibilityIncrement()
        check("accessibilityIncrement", dial.turns == 2)
        let pictures = UIImageView(); pictures.preferredImageDynamicRange = .high
        check("dynamic range", pictures.preferredImageDynamicRange == .high && pictures.imageDynamicRange == .unspecified)
        print(failed == 0 ? "conversions: all passed" : "conversions: \(failed) failed")
        exit(failed == 0 ? 0 : 1)
    }
}

final class Steps: NSObject {
    var total = 0
    @objc func back() { total += 1 }
    @objc func add(_ n: NSNumber) { total += n.intValue }
}
final class Dial: UIView {
    var turns = 0
    override func accessibilityIncrement() { turns += 1 }
}
