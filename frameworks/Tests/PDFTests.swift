import CoreGraphics
import Foundation

/// 200 by 100 points: a red square at the bottom left and the word Hello. Page 2 is the same, turned a quarter clockwise, and
/// page 3 shows only a part. Without a table of contents, which PDFium then makes itself.
let sample: Data = {
    let content = "1 0 0 rg 0 0 50 50 re f 0 0 1 rg BT /F 20 Tf 80 40 Td (Hello) Tj ET"
    func page(_ more: String) -> String { "<< /Type /Page /Parent 2 0 R /Contents 4 0 R /Resources << /Font << /F 5 0 R >> >> \(more) >>" }
    let objects = ["<< /Type /Catalog /Pages 2 0 R >>", "<< /Type /Pages /Kids [3 0 R 6 0 R 7 0 R] /Count 3 /MediaBox [0 0 200 100] >>", page(""),
                   "<< /Length \(content.utf8.count) >>\nstream\n\(content)\nendstream", "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
                   page("/Rotate 90"), page("/MediaBox [0 0 200 100] /CropBox [25 25 125 75]")]
    return Data(("%PDF-1.7\n" + objects.enumerated().map { "\($0 + 1) 0 obj\n\($1)\nendobj\n" }.joined() + "trailer << /Root 1 0 R /Size 8 >>\n%%EOF\n").utf8)
}()

@main struct Main {
    /// What a drawing leaves at a point, which counts from the bottom left
    struct Canvas {
        let context: CGContext
        init(_ width: Int, _ height: Int) { context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)! }
        func at(_ x: Int, _ y: Int) -> String {
            let p = context.data!.assumingMemoryBound(to: UInt8.self) + (context.height - 1 - y) * context.bytesPerRow + x * 4
            return p[3] < 30 ? "clear" : p[0] > 200 && p[2] < 60 ? "red" : p[2] > 100 && p[0] < 60 ? "blue" : "\(p[0]) \(p[1]) \(p[2]) \(p[3])"
        }
        func hasBlue(_ xs: Range<Int>, _ ys: Range<Int>) -> Bool { xs.contains { x in ys.contains { at(x, $0) == "blue" } } }
    }

    static func main() throws {
        let document = CGPDFDocument(CGDataProvider(data: sample as CFData)!)!
        same(document.numberOfPages, 3, "pages"); check(document.isUnlocked && !document.isEncrypted && document.allowsCopying && document.allowsPrinting, "open to all")
        var major: Int32 = 0, minor: Int32 = 0; document.getVersion(majorVersion: &major, minorVersion: &minor); same([major, minor], [1, 7], "version")
        check(document.page(at: 0) == nil && document.page(at: 4) == nil, "pages count from 1"); check(CGPDFDocument(CGDataProvider(data: Data("no".utf8) as CFData)!) == nil, "not a PDF")
        let (first, turned, part) = (document.page(at: 1)!, document.page(at: 2)!, document.page(at: 3)!)
        let full = CGRect(x: 0, y: 0, width: 200, height: 100)
        same(first.getBoxRect(.mediaBox), full, "inherited box"); same(first.getBoxRect(.artBox), full, "art box"); same(part.getBoxRect(.cropBox), CGRect(x: 25, y: 25, width: 100, height: 50), "crop box"); same(part.getBoxRect(.mediaBox), full, "media box")
        same([first.rotationAngle, turned.rotationAngle], [0, 90], "rotation"); same(turned.pageNumber, 2, "pageNumber")

        var c = Canvas(200, 100); c.context.drawPDFPage(first)
        same(c.at(10, 10), "red", "square"); same(c.at(60, 10), "clear", "nothing behind"); check(c.hasBlue(80..<130, 40..<56) && !c.hasBlue(80..<130, 60..<90), "text")
        // Core Graphics leaves it to getDrawingTransform to turn a page.
        c = Canvas(200, 100); c.context.drawPDFPage(turned); same(c.at(10, 10), "red", "not turned by itself"); same(c.at(10, 60), "clear", "not turned by itself")
        c = Canvas(100, 200); c.context.concatenate(turned.getDrawingTransform(.cropBox, rect: CGRect(x: 0, y: 0, width: 100, height: 200), rotate: 0, preserveAspectRatio: true)); c.context.drawPDFPage(turned)
        same(c.at(10, 190), "red", "turned: bottom left is now top left"); same(c.at(10, 10), "clear", "turned"); check(c.hasBlue(40..<56, 70..<120), "turned text")
        c = Canvas(200, 100); c.context.drawPDFPage(part); same(c.at(40, 40), "red", "cropped"); same(c.at(10, 10), "clear", "outside the crop box")
        // As an app draws in a view, with y down, twice as large
        c = Canvas(400, 200); c.context.translateBy(x: 0, y: 200); c.context.scaleBy(x: 2, y: -2); c.context.translateBy(x: 0, y: 100); c.context.scaleBy(x: 1, y: -1); c.context.drawPDFPage(first); same(c.at(90, 90), "red", "scaled"); same(c.at(110, 90), "clear", "scaled")
        c = Canvas(200, 200); c.context.translateBy(x: 100, y: 100); c.context.rotate(by: .pi / 4); c.context.drawPDFPage(first); same(c.at(100, 130), "red", "at an angle"); same(c.at(130, 100), "clear", "at an angle")
        c = Canvas(200, 100); c.context.clip(to: CGRect(x: 0, y: 0, width: 20, height: 100)); c.context.drawPDFPage(first); same(c.at(10, 10), "red", "clip"); same(c.at(30, 10), "clear", "clip")
        let small = first.getDrawingTransform(.mediaBox, rect: CGRect(x: 0, y: 0, width: 100, height: 100), rotate: 0, preserveAspectRatio: true)
        same(CGPoint(x: 200, y: 100).applying(small), CGPoint(x: 100, y: 75), "fits"); same(CGPoint.zero.applying(first.getDrawingTransform(.mediaBox, rect: CGRect(x: 0, y: 0, width: 400, height: 400), rotate: 0, preserveAspectRatio: true)), CGPoint(x: 100, y: 150), "never larger")
        // Writing
        let out = NSMutableData()
        do {
            var box = CGRect(x: 0, y: 0, width: 200, height: 100)
            let pdf = CGContext(consumer: CGDataConsumer(data: out)!, mediaBox: &box, [kCGPDFContextTitle: "Zwei Seiten", kCGPDFContextKeywords: ["a", "b"]] as NSDictionary)!
            pdf.setFillColor(red: 0, green: 0, blue: 1, alpha: 1); pdf.fill(box)  // before the first page: lost
            pdf.beginPDFPage(nil); pdf.setFillColor(red: 1, green: 0, blue: 0, alpha: 1); pdf.fill(CGRect(x: 0, y: 0, width: 50, height: 20)); pdf.scaleBy(x: 2, y: 2)
            pdf.setURL(URL(string: "https://example.com/a")! as NSURL, for: CGRect(x: 10, y: 5, width: 20, height: 10)); pdf.setDestination("end" as NSString, for: CGRect(x: 60, y: 5, width: 20, height: 10)); pdf.endPDFPage()
            var tall = CGRect(x: 10, y: 20, width: 60, height: 90); let size = Data(bytes: &tall, count: MemoryLayout<CGRect>.size)
            pdf.beginPDFPage([kCGPDFContextMediaBox: size as NSData] as NSDictionary); pdf.fill(CGRect(x: 10, y: 20, width: 60, height: 45)); pdf.addDestination("end" as NSString, at: CGPoint(x: 10, y: 65)); pdf.endPDFPage()
            same(out.length, 0, "written at the end"); pdf.closePDF(); check(out.length > 100, "written"); check((out as Data).range(of: Data("/Subtype /Image".utf8)) == nil, "shapes, not a picture")
        }
        let read = CGPDFDocument(CGDataProvider(data: out)!)!; same(read.numberOfPages, 2, "pages written"); same(read.page(at: 1)!.getBoxRect(.mediaBox).size, CGSize(width: 200, height: 100), "size"); same(read.page(at: 2)!.getBoxRect(.mediaBox).size, CGSize(width: 60, height: 90), "a size of its own")
        func shown(_ page: Int, _ w: Int, _ h: Int, _ x: Int, _ y: Int) -> [UInt8] {
            let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.setFillColor(red: 1, green: 1, blue: 1, alpha: 1); c.fill(CGRect(x: 0, y: 0, width: w, height: h)); c.drawPDFPage(read.page(at: page)!)
            let at = c.data!.assumingMemoryBound(to: UInt8.self) + ((h - 1 - y) * w + x) * 4; return [at[0], at[1], at[2]]
        }
        same(shown(1, 200, 100, 10, 10), [255, 0, 0], "drawn from the bottom"); same(shown(1, 200, 100, 100, 50), [255, 255, 255], "blank elsewhere"); same(shown(2, 60, 90, 30, 10), [0, 0, 0], "a new page starts afresh, at its own origin"); same(shown(2, 60, 90, 30, 80), [255, 255, 255], "above it")
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("written-\(ProcessInfo.processInfo.processIdentifier).pdf")
        do { let pdf = CGContext(file as NSURL, mediaBox: nil, nil)!; pdf.beginPage(mediaBox: nil); pdf.endPage() }
        same(CGPDFDocument(file as NSURL)?.page(at: 1)?.getBoxRect(.mediaBox).size, CGSize(width: 612, height: 792), "closed when the context goes away; US Letter"); try? FileManager.default.removeItem(at: file)
        finish("PDF in Core Graphics")
    }
}
