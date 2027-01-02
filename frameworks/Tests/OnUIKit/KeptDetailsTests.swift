import EventKit
import PDFKit
import SceneKit
import TabularData
import UIKit

/// Details that must survive an edit: strokes, link targets, groups, cameras, sizes.
@main struct KeptDetailsTests {
  @MainActor static func main() throws {
    pdf(); try tables(); scenes(); finish("Kept details")
  }

  @MainActor static func pdf() {
    let content = "BT /F 20 Tf 60 60 Td (Hello World) Tj ET"
    func page(_ more: String) -> String { "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] /Contents 4 0 R /Resources << /Font << /F 5 0 R >> >> \(more) >>" }
    let objects = ["<< /Type /Catalog /Pages 2 0 R >>", "<< /Type /Pages /Kids [3 0 R 6 0 R 7 0 R 10 0 R] /Count 4 >>", page("/Annots [8 0 R 9 0 R]"), "<< /Length \(content.utf8.count) >>\nstream\n\(content)\nendstream",
                   "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>", page(""), page(""), "<< /Type /Annot /Subtype /Link /Rect [150 0 200 20] /Border [0 0 0] /Dest [7 0 R /XYZ 0 80 0] >>",
                   "<< /Type /Annot /Subtype /Ink /Rect [10 10 60 60] /C [1 0 0] /InkList [[10 10 60 60 60 10] [20 20 30 40]] >>", page("")]
    let data = Data(("%PDF-1.7\n" + objects.enumerated().map { "\($0 + 1) 0 obj\n\($1)\nendobj\n" }.joined() + "trailer << /Root 1 0 R /Size 11 >>\n%%EOF\n").utf8)
    let document = PDFDocument(data: data)!, first = document.page(at: 0)!
    let link = first.annotations.first { $0.type == "Link" }!, ink = first.annotations.first { $0.type == "Ink" }!
    same(ink.paths?.count, 2, "strokes of the file"); same(ink.paths?.first?.cgPath.boundingBox, CGRect(x: 0, y: 0, width: 50, height: 50), "counted from the corner")
    same(link.destination?.page.map { document.index(for: $0) }, 2, "target"); ink.contents = "new"; link.contents = "still leads there"
    let again = PDFDocument(data: document.dataRepresentation()!)!, notes = again.page(at: 0)!.annotations; same(notes.count, 2, "none twice")
    let ink2 = notes.first { $0.type == "Ink" }, link2 = notes.first { $0.type == "Link" }
    same(ink2?.contents, "new", "changed"); same(ink2?.paths?.count, 2, "strokes are kept"); same(link2?.contents, "still leads there", "changed link"); same(link2?.destination?.page.map { again.index(for: $0) }, 2, "target is kept")

    let ear = Finder(); document.delegate = ear; document.beginFindStrings(["Hello", "World"]); while document.isFinding { RunLoop.main.run(until: Date().addingTimeInterval(0.01)) }
    same(ear.found.count, 8, "both words on all pages"); same(Set(ear.found), ["Hello", "World"], "each of them")

    let view = PDFView(frame: CGRect(x: 0, y: 0, width: 400, height: 400)); view.document = document; view.displayMode = .twoUp; view.displaysAsBook = true; view.layoutIfNeeded()
    func at() -> Int? { view.currentPage.map { document.index(for: $0) } }
    same(at(), 0, "the cover"); check(view.canGoToNextPage, "pages follow"); view.goToNextPage(nil); same(at(), 1, "the first pair")
    check(view.canGoToNextPage, "the last page is alone"); view.goToNextPage(nil); same(at(), 3, "last page"); check(!view.canGoToNextPage && !view.canGoToLastPage, "the end")
    view.goToPreviousPage(nil); same(at(), 1, "back"); view.goToFirstPage(nil); same(at(), 0, "to the cover"); check(!view.canGoToPreviousPage, "the start")
    view.displaysAsBook = false; view.goToNextPage(nil); same(at(), 2, "without a cover"); check(!view.canGoToNextPage, "the last pair")
  }

  static func tables() throws {
    let frame: DataFrame = ["a": ["x, y", "x", "x"], "b": ["z", "y, z", "z"], "n": [1, 2, 3]]
    same(frame.sorted(on: ColumnID("a", String.self), ColumnID("b", String.self), ColumnID("n", Int.self)).rows.map { $0["n"] as! Int }, [2, 3, 1], "sorted by three columns")
    same(frame.grouped(by: "a", "b").count, 3, "names with commas stay apart")
    let changed = frame.grouped(by: "a").mapGroups { DataFrame($0.prefix(1)) }; same(changed.ungrouped().shape.rows, 2, "changed groups come together"); same(changed.ungrouped()["n", Int.self][1], 2, "the second group")
    same(changed.counts()["a"][1] as? String, "x", "their names")
    let text: DataFrame = ["s": ["", nil, "NA", "b"]]; var how = CSVWritingOptions(); how.nilEncoding = "NA"
    same(String(decoding: try text.csvRepresentation(options: how), as: UTF8.self), "s\n\"\"\nNA\n\"NA\"\nb\n", "empty and missing differ")
  }

  @MainActor static func scenes() {
    // A node with an endless action goes away with its last owner.
    weak var gone: SCNNode?
    let scene = SCNScene(), renderer = SCNRenderer(device: nil, options: nil); renderer.scene = scene; renderer.update(atTime: 0)
    if true { let node = SCNNode(); scene.rootNode.addChildNode(node); node.runAction(.repeatForever(.move(by: SCNVector3(1, 0, 0), duration: 1))); renderer.update(atTime: 0.5); near(node.position.x, 0.5, "moves"); node.removeFromParentNode(); gone = node }
    check(gone == nil, "not kept by its own action")

    let element = SCNGeometryElement(indices: [0, 1, 2, 0, 2, 3] as [Int32], primitiveType: .triangles)
    let square = SCNGeometry(sources: [SCNGeometrySource(vertices: [SCNVector3(-1, -1, 0), SCNVector3(1, -1, 0), SCNVector3(1, 1, 0), SCNVector3(-1, 1, 0)])], elements: [element])
    square.firstMaterial = SCNMaterial(); square.firstMaterial!.diffuse.contents = UIColor.red; square.firstMaterial!.lightingModel = .constant; square.firstMaterial!.isDoubleSided = true
    let stage = SCNScene(), eye = SCNNode(); eye.camera = SCNCamera(); eye.position.z = 3; stage.rootNode.addChildNode(eye); stage.rootNode.addChildNode(SCNNode(geometry: square)); stage.background.contents = UIColor.white
    let camera = SCNRenderer(device: nil, options: nil); camera.scene = stage; camera.pointOfView = eye
    func red() -> Int {
      let image = camera.snapshot(atTime: 0, with: CGSize(width: 60, height: 60), antialiasingMode: .none).cgImage!, c = CGContext(data: nil, width: 60, height: 60, bitsPerComponent: 8, bytesPerRow: 240, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
      c.draw(image, in: CGRect(x: 0, y: 0, width: 60, height: 60)); let p = c.data!.assumingMemoryBound(to: UInt8.self); return (0..<3600).filter { p[$0 * 4 + 1] < 100 }.count
    }
    let whole = red(); element.primitiveRange = NSRange(location: 0, length: 1); let half = red(); check(whole > 500 && abs(half * 2 - whole) < whole / 5, "half of the triangles: \(half) of \(whole)")

    // A ball that is twice as large in the scene rests twice as high, and fades while it falls.
    let world = SCNScene(), ground = SCNNode(geometry: SCNFloor()), ball = SCNNode(geometry: SCNSphere(radius: 0.5)); ground.physicsBody = .static(); ball.scale = SCNVector3(2, 2, 2); ball.position.y = 1.5; ball.physicsBody = .dynamic()
    world.rootNode.addChildNode(ground); world.rootNode.addChildNode(ball); let motion = SCNRenderer(device: nil, options: nil); motion.scene = world
    let fade = CABasicAnimation(keyPath: "opacity"); fade.fromValue = 0; fade.toValue = 0; fade.duration = 100; ball.addAnimation(fade, forKey: "fade")
    for i in 0...180 { motion.update(atTime: Double(i) / 60) }
    check(abs(ball.presentation.position.y - 1) < 0.1, "rests at \(ball.presentation.position.y)"); check(ball.presentation.opacity < 0.05, "animated while it falls: \(ball.presentation.opacity)")
  }
  static func near(_ a: Float, _ b: Float, _ name: String) { check(abs(a - b) < 0.02, "\(name): \(a)") }
}
final class Finder: NSObject, PDFDocumentDelegate {
  var found: [String] = []
  func didMatchString(_ instance: PDFSelection) { found.append(instance.string ?? "") }
}
