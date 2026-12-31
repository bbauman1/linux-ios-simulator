// What UIKit draws into a PDF stays text and shapes.
import PDFKit
import UIKit

@main struct Main {
  @MainActor static func main() {
    let format = UIGraphicsPDFRendererFormat(); format.documentInfo = [kCGPDFContextTitle as String: "Field notes", kCGPDFContextCreator as String: "Tests", kCGPDFContextAuthor as String: "Zoë"]
    let bounds = CGRect(x: 0, y: 0, width: 612, height: 792)
    let data = UIGraphicsPDFRenderer(bounds: bounds, format: format).pdfData { context in
      for page in 1...3 {
        context.beginPage()
        "Observation \(page): a red kite over the moor".draw(at: CGPoint(x: 40, y: 40), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 22)])
        ("The quick brown fox jumps over the lazy dog. " as NSString).draw(in: CGRect(x: 40, y: 100, width: 300, height: 200), withAttributes: [.font: UIFont(name: "Georgia", size: 14) ?? .systemFont(ofSize: 14), .foregroundColor: UIColor.brown])
        "Grüße, 你好, привет 🦊".draw(at: CGPoint(x: 40, y: 300), withAttributes: [.font: UIFont.systemFont(ofSize: 16)])
        let label = UILabel(frame: CGRect(x: 0, y: 0, width: 200, height: 30)); label.text = "From a layer"
        context.cgContext.saveGState(); context.cgContext.translateBy(x: 40, y: 400); label.layer.render(in: context.cgContext); context.cgContext.restoreGState()
        UIColor.systemRed.setStroke(); UIBezierPath(ovalIn: CGRect(x: 100, y: 500, width: 200, height: 100)).stroke()
      }
    }
    if CommandLine.arguments.count > 1 { try! data.write(to: URL(fileURLWithPath: CommandLine.arguments[1])) }
    let document = PDFDocument(data: data)!; same(document.pageCount, 3, "pages")
    let about = document.documentAttributes ?? [:]; same(about[PDFDocumentAttribute.titleAttribute] as? String, "Field notes", "title"); same(about[PDFDocumentAttribute.creatorAttribute] as? String, "Tests", "creator"); same(about[PDFDocumentAttribute.authorAttribute] as? String, "Zoë", "author")
    let text = document.page(at: 1)?.string ?? ""; print(text.debugDescription)
    check(text.contains("Observation 2: a red kite over the moor"), "the system font"); check(text.contains("quick brown fox"), "another font"); check(text.contains("Grüße, 你好, привет"), "other scripts"); check(text.contains("From a layer"), "a layer")
    let found = document.findString("red kite", withOptions: .caseInsensitive); same(found.count, 3, "found on every page")
    if let place = found.first.flatMap({ $0.bounds(for: $0.pages[0]) }) { check(place.minX > 150 && place.minX < 260 && place.midY > 700 && place.midY < 750, "where it is: \(place)") }
    check(data.count < 200_000, "small: \(data.count)")
    finish("Text in PDFs")
  }
}
