import UIKit
import Foundation

// In a project whose code belongs to the main actor, classes override what Apple's classes declare for any thread.
final class Model { static let shared = Model(); var count = 0 }
class Ring: CALayer {
    var width: CGFloat = 2
    let model = Model.shared
    override var bounds: CGRect { didSet { if oldValue != bounds { model.count += 1 } } }
    override class func needsDisplay(forKey key: String) -> Bool { key == "width" || super.needsDisplay(forKey: key) }
    override func draw(in ctx: CGContext) { guard width > 1 else { return }; Model.shared.count += 10 }
}
class Named: Ring {
    let title: String
    init(title: String) { self.title = title; super.init() }
    override init(layer: Any) { title = (layer as? Named)?.title ?? "none"; super.init(layer: layer); width = 7 }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    override var description: String { "ring \(title) \(width)" }
}
class Work: Operation {
    private var done = false
    override func main() { done = true; Model.shared.count += 100 }
    override var isAsynchronous: Bool { get { done } }
}
class Item: NSObject { var id = 3; override var hash: Int { id }; override func isEqual(_ object: Any?) -> Bool { (object as? Item)?.id == id } }

@main class Delegate: UIResponder, UIApplicationDelegate {
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        CIFilter.registerName("Halved", constructor: FilterMaker(), classAttributes: [:])
        let ring = Named(title: "one"); ring.bounds.size.width = 20; ring.draw(in: UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).contextForTest)
        let work = Work(); work.start()
        let copy = Named(layer: ring)
        let halved = CIFilter(name: "Halved", parameters: ["inputImage": CIImage(color: .red).cropped(to: CGRect(x: 0, y: 0, width: 8, height: 8)), "inputPart": 0.5])
        let passed = halved?.outputImage?.extent.width == 4 && Model.shared.count == 111 && copy.description == "ring one 7.0" && Ring.needsDisplay(forKey: "width") && !Ring.needsDisplay(forKey: "x")
            && work.isAsynchronous && Ring().width == 2 && Item().isEqual(Item()) && Set([Item(), Item()]).count == 1
        print(passed ? "free-overrides: passed" : "FAILED \(Model.shared.count) \(copy)")
        exit(passed ? 0 : 1)
    }
}
extension UIGraphicsImageRenderer { var contextForTest: CGContext { CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)! } }
