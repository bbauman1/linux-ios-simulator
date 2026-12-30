// PDF files from stock Swift, with Apple's names.
import UIKit

@main struct Main {
    @MainActor static func main() {
        let bounds = CGRect(x: 0, y: 0, width: 200, height: 100)
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = ["kCGPDFContextTitle": "Plan"]
        let renderer = UIGraphicsPDFRenderer(bounds: bounds, format: format)
        let data: Data = renderer.pdfData { context in
            context.beginPage()
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 20, height: 20))
            context.setURL(URL(string: "https://example.com")!, for: bounds)
            context.addDestination(withName: "top", at: .zero)
            context.beginPage(withBounds: bounds, pageInfo: [:])
            context.setDestinationWithName("top", for: bounds)
            context.cgContext.fill(bounds)
        }
        precondition(data.starts(with: Array("%PDF".utf8)) && data.count > 500)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("tapsim-pdf-test.pdf")
        try! renderer.writePDF(to: url) { $0.beginPage() }
        precondition(try! Data(contentsOf: url).count > 300)
        try? FileManager.default.removeItem(at: url)

        let old = NSMutableData()
        UIGraphicsBeginPDFContextToData(old, bounds, nil)
        UIGraphicsBeginPDFPageWithInfo(bounds, nil)
        UIGraphicsGetCurrentContext()!.fill(bounds)
        UIGraphicsEndPDFContext()
        precondition(old.length > 300)
        print("pdf: all passed")
    }
}
