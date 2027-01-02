// Checks the values that pass between SwiftUI and UIKit. Run with scripts/test.sh.
import SwiftUI
import UIKit
import CoreImage
import ImageIO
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
        func jpeg(_ quality: Double) -> Int {
            let noise = CIFilter(name: "CIRandomGenerator")!.outputImage!.cropped(to: CGRect(x: 0, y: 0, width: 64, height: 64))
            return CIContext().jpegRepresentation(of: noise, colorSpace: CGColorSpaceCreateDeviceRGB(), options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: quality])?.count ?? 0
        }
        check("Image I/O's quality as a key of Core Image", jpeg(0.1) > 0 && jpeg(0.1) < jpeg(0.9) / 2)
        check("plain color", rgb(Color(UIColor(red: 1, green: 0, blue: 0.2, alpha: 0.6)), .light) == [255, 0, 51, 153])
        check("clear is UIKit's", rgb(Color(.clear), .light)[3] == 0 && rgb(Color(CGColor(red: 1, green: 0, blue: 0, alpha: 1)), .light) == [255, 0, 0, 255])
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
        check("a path added and drawn through cgContext twice, blue first", (twoSteps.cgImage?.dataProvider?.data as Data?)?.prefix(4).elementsEqual([0, 0, 255, 255]) == true)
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
        let made: UIFont = CTFontCreateWithName("Helvetica" as CFString, 21, nil); check("a new CTFont as UIFont", made.pointSize == 21)
        let environment = EnvironmentValues()
        func resolved(_ font: Font) -> UIFont { font.resolve(in: environment.fontResolutionContext).ctFont as UIFont }
        check("Font as CTFont", resolved(.body).pointSize == 17 && resolved(.system(size: 20, weight: .bold)).fontDescriptor.symbolicTraits.contains(.traitBold)
            && resolved(.body.italic()).fontDescriptor.symbolicTraits.contains(.traitItalic) && resolved(.system(size: 12, design: .monospaced)).fontDescriptor.symbolicTraits.contains(.traitMonoSpace))
        check("UIFont as CTFont", CTFontGetSize(large as CTFont) == 40)
        check("a CTFont from UIKit's descriptor", CTFontGetSize(CTFont(large.fontDescriptor, size: 12)) == 12 && CTFont(large.fontDescriptor, size: 12)._uiFont.familyName == large.familyName)
        check("a font from a CTFont", Font(large as CTFont) == Font(large))
        check("legibility weights", UILegibilityWeight(LegibilityWeight.bold) == .bold && UILegibilityWeight(nil) == .unspecified && LegibilityWeight(UILegibilityWeight.unspecified) == nil)
        check("scaled fonts", resolved(.body.scaled(by: 2).scaled(by: 0.75)).pointSize == 25.5)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: "Wide", attributes: [.font: large, .foregroundColor: UIColor.red, .paragraphStyle: centered]))
        check("UIKit font in a CTLine", abs(CTLineGetTypographicBounds(line, nil, nil, nil) - Double(("Wide" as NSString).size(withAttributes: [.font: large]).width)) < 1)
        check("feature keys", UIFontDescriptor.FeatureKey.type == .featureIdentifier)
        check("system font", Font(UIFont.systemFont(ofSize: 20, weight: .semibold)) == .system(size: 20, weight: .semibold, design: .default))
        check("Core Text font", Font(.init(.system, size: 14)) == .system(size: 14, weight: .regular, design: .default))
        check("CTFont", Font(UIFont.systemFont(ofSize: 20, weight: .semibold) as CTFont) == .system(size: 20, weight: .semibold, design: .default))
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
        // What the user chose, kept in an archive
        func again<T: NSObject & NSSecureCoding>(_ v: T) -> T? { (try? NSKeyedArchiver.archivedData(withRootObject: v, requiringSecureCoding: true)).flatMap { try? NSKeyedUnarchiver.unarchivedObject(ofClass: T.self, from: $0) } }
        for font in [UIFont.systemFont(ofSize: 15), .systemFont(ofSize: 21, weight: .heavy), .italicSystemFont(ofSize: 12), .monospacedSystemFont(ofSize: 14, weight: .regular), UIFont(name: "Georgia", size: 18) ?? .boldSystemFont(ofSize: 9)] {
            let back = again(font)
            check("archived font \(font.fontName) \(font.pointSize), now \(back?.fontName ?? "none") \(back?.pointSize ?? 0)", back?.fontName == font.fontName && back?.pointSize == font.pointSize)
        }
        check("archived color", again(UIColor(red: 0.2, green: 0.4, blue: 0.6, alpha: 0.5)) == UIColor(red: 0.2, green: 0.4, blue: 0.6, alpha: 0.5))
        check("archived dynamic color", again(UIColor.systemBackground)?.resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark)) == UIColor(red: 0, green: 0, blue: 0, alpha: 1))
        check("scaled value", UIFontMetrics(forTextStyle: .body).scaledValue(for: 10) == 10 && UIFontMetrics.default.scaledValue(for: 10, compatibleWith: nil) == 10)
        // A color that both frameworks have is SwiftUI's
        var both = AttributedString("Hello"); both.backgroundColor = .yellow; both.foregroundColor = .systemRed
        check("colors of both", both.swiftUI.backgroundColor == Color.yellow && both.uiKit.foregroundColor == UIColor.systemRed)
        let marked = NSAttributedString(string: "a", attributes: [.foregroundColor: UIColor.red])
        var spaced = AttributeContainer(); spaced.uiKit.tracking = 2; spaced.uiKit.strokeColor = .green; spaced.uiKit.ligature = 0
        let old = NSAttributedString(AttributedString("a", attributes: spaced)).attributes(at: 0, effectiveRange: nil)
        check("tracking and strokes", old[.tracking] as? CGFloat == 2 && old[.strokeColor] as? UIColor == .green && AttributeContainer(old).uiKit.ligature == 0)
        check("attributes as a dictionary", Dictionary(spaced)[.tracking] as? CGFloat == 2 && Dictionary(spaced).count == 3)
        // A UIFont and a CTFont are one class at Apple
        let bold: UIFont = CTFontCreateCopyWithSymbolicTraits(UIFont.systemFont(ofSize: 15), 0, nil, .traitBold, .traitBold) ?? .systemFont(ofSize: 1)
        func plain(_ font: Font.Resolved) -> UIFont { font.ctFont }
        check("bold font", bold.pointSize == 15 && (CTFontCopyTraits(bold) as NSDictionary).count > 0)
        check("kinds of accessories", UICellAccessory.reorder(displayed: .always).accessoryType == .reorder && UICellAccessory.checkmark().accessoryType != .delete)
        let item = UINavigationItem(); item.navigationBarMinimization.restorationBehavior = .atScrollEdge
        check("bar minimization", item.navigationBarMinimization.restorationBehavior == .atScrollEdge && item.navigationBarMinimization.minimizationBehavior == .automatic)
        let options = UIViewController.Transition.ZoomOptions()
        options.alignmentRectProvider = { _ in nil }
        check("no alignment rectangle", options.alignmentRectProvider != nil)
        let dark = UITraitCollection { traits in traits.userInterfaceStyle = .dark }
        let look = UITabBarAppearance(); look.overrideUserInterfaceStyle = .dark
        check("bar style", dark.userInterfaceStyle == .dark && look.copy().overrideUserInterfaceStyle == .dark)
        check("attributes of a scope", (try? AttributedString(marked, including: \.uiKit))?.uiKit.foregroundColor == .red)
        let names = [NSDictionary(dictionary: ["name": "b"]), NSDictionary(dictionary: ["name": "a10"]), NSDictionary(dictionary: ["name": "A9"])]
        let byName = NSSortDescriptor(key: "name", ascending: true, selector: #selector(NSString.localizedStandardCompare(_:)))
        check("sorted with a method", (names as NSArray).sortedArray(using: [byName]).compactMap { ($0 as? NSDictionary)?["name"] as? String } == ["A9", "a10", "b"])
        let traits = UITraitCollection.current
        check("no vertical bar", traits.verticalBarEdge == .unspecified && UITraitCollection.systemTraitsAffectingVerticalBarEdge.count == 1)
        let wish = UIBarButtonItem(); wish.axisBehavior = .verticalPreferred
        check("wish for a bar", wish.axisBehavior == .verticalPreferred && UIViewController().preferredVerticalBarBehavior == .automatic)
        let word: AnyObject = "tree" as NSString, list: [AnyObject] = [["a": 1] as NSDictionary]
        check("AnyObject compares", word.isEqual(to: "tree") && !word.isEqual(to: "bush") && list.filter { !$0.isEqual(to: ["a": 1]) }.isEmpty)
        let titles = list.compactMap { item in item["a"] as? Int }, numbers = [["a": 2]].compactMap { item in item["a"] as Int? }
        check("AnyObject as a dictionary", titles == [1] && numbers == [2])
        // As SwiftGen writes it
        func first<T: UIViewController>(_ board: UIStoryboard, _ creator: @escaping (NSCoder) -> T?) -> T? { board.instantiateInitialViewController(creator: creator) }
        _ = first as (UIStoryboard, @escaping (NSCoder) -> UITableViewController?) -> UITableViewController?
        // Told to stop through a weak `self`, with a task for the main actor in between
        let picture = Picture(), waits = Task { await picture.load() }; waits.cancel()
        let until = Date() + 5
        while !picture.isStopped, until > Date() { RunLoop.main.run(until: Date() + 0.01) }
        check("a stopped task says so", picture.isStopped)
        check("a class answers for its objects", UITableViewCell.classForCoder() == UITableViewCell.self)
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
@MainActor final class Picture {
    var isStopped = false
    func stop() { isStopped = true }
    func load() async -> Int { await withTaskCancellationHandler { 1 } onCancel: { [weak self] in Task { @MainActor in self?.stop() } } }
}
