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
        objects()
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

    // MARK: Objects and commands
    static func objects() {
        func document(_ data: Data) -> CGPDFDocument { CGPDFDocument(CGDataProvider(data: data as CFData)!)! }
        // Its commands come in two streams, one of them packed, with a picture among them and a form that draws text.
        let first = "q 2 0 0 2 10 20 cm /Im 12.5 true [1 (a\\)b\\101) /N#41] TEST", second = "BI /W 2 /H 2 /BPC 8 /CS /G ID EI E EI BT (Hi) Tj <4A4B> Tj ET /X1 Do Q -.5 +3 TEST2"
        let form = "(In a form) Tj"
        func stream(_ text: String, _ more: String = "") -> String { "<< /Length \(text.utf8.count) \(more) >>\nstream\n\(text)\nendstream" }
        let objects = ["<< /Type /Catalog /Pages 2 0 R /Flag false /Long 1234567890 /Nothing null >>", "<< /Type /Pages /Kids [3 0 R] /Count 1 /MediaBox [0 0 200 100] /Resources << /XObject << /X1 6 0 R >> >> >>",
                       "<< /Type /Page /Parent 2 0 R /Contents [4 0 R 5 0 R] /Rates [1 2.5 -3 (s) 7 0 R] >>", stream(first),
                       stream(second.utf8.map { String(format: "%02x", $0) }.joined() + ">", "/Filter /ASCIIHexDecode"), stream(form, "/Type /XObject /Subtype /Form /BBox [0 0 10 10] /Matrix [1 0 0 1 5 6]"),
                       stream("800B6050220C0C8501>", "/Filter [/ASCIIHexDecode /LZWDecode]"), "<< /Title (Caf\\351 \\200) /CreationDate (D:20270102153000-05'00') /Author <FEFF00E9D83DDE00> >>"]
        var text = "%PDF-1.7\n", table = "xref\n0 9\n0000000000 65535 f \n"
        for (i, object) in objects.enumerated() { table += String(format: "%010d 00000 n \n", text.utf8.count); text += "\(i + 1) 0 obj\n\(object)\nendobj\n" }
        let data = Data((text + table + "trailer << /Root 1 0 R /Info 8 0 R /Size 9 >>\nstartxref\n\(text.utf8.count)\n%%EOF\n").utf8)
        let pdf = document(data), page = pdf.page(at: 1)!
        let catalog = pdf.catalog!, dictionary = page.dictionary!
        var name: UnsafePointer<CChar>?, flag: CGPDFBoolean = 9, long: CGPDFInteger = 0, real: CGPDFReal = 0, array: CGPDFArrayRef?, string: CGPDFStringRef?, packed: CGPDFStreamRef?, object: CGPDFObjectRef?
        check(CGPDFDictionaryGetName(catalog, "Type", &name) && String(cString: name!) == "Catalog", "name")
        check(CGPDFDictionaryGetBoolean(catalog, "Flag", &flag) && flag == 0, "boolean"); check(CGPDFDictionaryGetInteger(catalog, "Long", &long) && long == 1234567890, "integer")
        check(CGPDFDictionaryGetNumber(catalog, "Long", &real) && real == 1234567890, "an integer is a number too"); check(!CGPDFDictionaryGetObject(catalog, "Nothing", &object) && !CGPDFDictionaryGetName(catalog, "Long", nil), "nothing, and another type")
        check(CGPDFDictionaryGetArray(dictionary, "Rates", &array), "array"); same(CGPDFArrayGetCount(array!), 5, "count")
        same((0..<3).map { var n: CGPDFReal = 0; return CGPDFArrayGetNumber(array!, $0, &n) ? n : 99 }, [1, 2.5, -3], "numbers"); check(!CGPDFArrayGetInteger(array!, 1, nil) && !CGPDFArrayGetNumber(array!, 3, nil) && !CGPDFArrayGetNull(array!, 9), "types")
        check(CGPDFArrayGetStream(array!, 4, &packed), "through a link"); var format = CGPDFDataFormat.jpegEncoded
        same([UInt8]((CGPDFStreamCopyData(packed!, &format)! as Data)), [45, 45, 45, 45, 45, 65, 45, 45, 45, 66], "LZW, the example of the PDF standard"); same(format, .raw, "format")
        var types: [CGPDFObjectType] = []; CGPDFArrayApplyBlock(array!, { _, o, _ in types.append(CGPDFObjectGetType(o)); return types.count < 4 }, nil); same(types, [.integer, .real, .integer, .string], "one after the other, until told to stop")
        var keys: Set<String> = []; withUnsafeMutablePointer(to: &keys) { CGPDFDictionaryApplyFunction(pdf.info!, { key, _, info in info!.assumingMemoryBound(to: Set<String>.self).pointee.insert(String(cString: key)) }, $0) }
        check(keys.isSuperset(of: ["Title", "CreationDate", "Author"]), "keys")
        check(CGPDFDictionaryGetString(pdf.info!, "Title", &string), "string"); same(CGPDFStringCopyTextString(string!)! as String, "Café •", "a PDF's own letters"); same(CGPDFStringGetLength(string!), 6, "bytes"); same(CGPDFStringGetBytePtr(string!)![3], 0xE9, "byte")
        check(CGPDFDictionaryGetString(pdf.info!, "CreationDate", &string), "date"); same((CGPDFStringCopyDate(string!)! as Date).timeIntervalSince1970, 1_798_921_800, "date")
        check(CGPDFDictionaryGetString(pdf.info!, "Author", &string), "string"); same(CGPDFStringCopyTextString(string!)! as String, "é😀", "UTF-16")

        // The commands, each with what came before it
        final class Log { var lines: [String] = [], table: CGPDFOperatorTableRef; init(_ t: CGPDFOperatorTableRef) { table = t } }
        func log(_ info: UnsafeMutableRawPointer?) -> Log { Unmanaged<Log>.fromOpaque(info!).takeUnretainedValue() }
        let operators = CGPDFOperatorTableCreate()!, found = Log(operators), info = Unmanaged.passUnretained(found).toOpaque()
        CGPDFOperatorTableSetCallback(operators, "cm") { s, i in
            var all: [CGPDFReal] = [], n: CGPDFReal = 0
            while CGPDFScannerPopNumber(s, &n) { all.append(n) }
            Unmanaged<Log>.fromOpaque(i!).takeUnretainedValue().lines.append("cm \(all.map { Int($0) })")
        }
        CGPDFOperatorTableSetCallback(operators, "TEST") { s, i in
            var a: CGPDFArrayRef?, text: CGPDFStringRef?, name: UnsafePointer<CChar>?, yes: CGPDFBoolean = 0, n: CGPDFReal = 0
            let order = !CGPDFScannerPopName(s, &name) && CGPDFScannerPopArray(s, &a) && CGPDFScannerPopBoolean(s, &yes) && !CGPDFScannerPopInteger(s, nil) && CGPDFScannerPopNumber(s, &n) && CGPDFScannerPopName(s, &name) && !CGPDFScannerPopObject(s, nil)
            var inner: UnsafePointer<CChar>?
            guard order, CGPDFArrayGetString(a!, 1, &text), CGPDFArrayGetName(a!, 2, &inner) else { return }
            Unmanaged<Log>.fromOpaque(i!).takeUnretainedValue().lines.append("TEST \(String(cString: name!)) \(n) \(yes) \(CGPDFStringCopyTextString(text!)! as String) \(String(cString: inner!))")
        }
        CGPDFOperatorTableSetCallback(operators, "TEST2") { s, i in
            var a = 0, b: CGPDFReal = 0
            if CGPDFScannerPopInteger(s, &a), CGPDFScannerPopNumber(s, &b) { Unmanaged<Log>.fromOpaque(i!).takeUnretainedValue().lines.append("TEST2 \(a) \(b)") }
        }
        CGPDFOperatorTableSetCallback(operators, "EI") { s, i in
            var picture: CGPDFStreamRef?, wide = 0
            guard CGPDFScannerPopStream(s, &picture), let d = CGPDFStreamGetDictionary(picture!), CGPDFDictionaryGetInteger(d, "Width", &wide), let data = CGPDFStreamCopyData(picture!, nil) else { return }
            Unmanaged<Log>.fromOpaque(i!).takeUnretainedValue().lines.append("EI \(wide) \(String(decoding: data as Data, as: UTF8.self))")
        }
        CGPDFOperatorTableSetCallback(operators, "Tj") { s, i in
            var text: CGPDFStringRef?
            if CGPDFScannerPopString(s, &text) { Unmanaged<Log>.fromOpaque(i!).takeUnretainedValue().lines.append("Tj \(CGPDFStringCopyTextString(text!)! as String)") }
        }
        CGPDFOperatorTableSetCallback(operators, "Do") { s, i in
            var name: UnsafePointer<CChar>?, form: CGPDFStreamRef?
            let parent = CGPDFScannerGetContentStream(s), log = Unmanaged<Log>.fromOpaque(i!).takeUnretainedValue()
            guard CGPDFScannerPopName(s, &name), let object = CGPDFContentStreamGetResource(parent, "XObject", name!), CGPDFObjectGetValue(object, .stream, &form) else { return }
            let inner = CGPDFContentStreamCreateWithStream(form!, CGPDFStreamGetDictionary(form!)!, parent), scanner = CGPDFScannerCreate(inner, log.table, i)
            log.lines.append("Do \(CGPDFContentStreamGetResource(inner, "XObject", "X1") == object)")  // found where the form was drawn
            CGPDFScannerScan(scanner); CGPDFScannerRelease(scanner); CGPDFContentStreamRelease(inner)
        }
        let content = CGPDFContentStreamCreateWithPage(page), scanner = CGPDFScannerCreate(content, operators, info)
        same((CGPDFContentStreamGetStreams(content)! as NSArray).count, 2, "two streams")
        CGPDFContentStreamRelease(content)  // the scanner has its own hold on it
        check(CGPDFScannerScan(scanner), "all read"); CGPDFScannerRelease(scanner); CGPDFOperatorTableRelease(operators)
        same(found.lines, ["cm [20, 10, 2, 0, 0, 2]", "TEST Im 12.5 1 a)bA NA", "EI 2 EI E", "Tj Hi", "Tj JK", "Do true", "Tj In a form", "TEST2 3 -0.5"], "commands")

        // What this module writes, with its packed streams
        let out = NSMutableData(); var box = CGRect(x: 0, y: 0, width: 100, height: 100)
        let writer = CGContext(consumer: CGDataConsumer(data: out)!, mediaBox: &box, [kCGPDFContextTitle: "Own"] as NSDictionary)!
        writer.beginPDFPage(nil); writer.fill(CGRect(x: 1, y: 2, width: 3, height: 4)); writer.endPDFPage(); writer.closePDF()
        let own = document(out as Data), fills = CGPDFOperatorTableCreate()!, count = Log(fills)
        for name in ["f", "f*", "re", "l"] { CGPDFOperatorTableSetCallback(fills, name) { _, i in Unmanaged<Log>.fromOpaque(i!).takeUnretainedValue().lines.append("") } }
        let ownContent = CGPDFContentStreamCreateWithPage(own.page(at: 1)!), ownScanner = CGPDFScannerCreate(ownContent, fills, Unmanaged.passUnretained(count).toOpaque())
        check(CGPDFScannerScan(ownScanner) && !count.lines.isEmpty, "a page that was written here"); check(CGPDFDictionaryGetString(own.info!, "Title", &string) && CGPDFStringCopyTextString(string!)! as String == "Own", "its title")
        CGPDFScannerRelease(ownScanner); CGPDFContentStreamRelease(ownContent); CGPDFOperatorTableRelease(fills)
        check(own.accessPermissions.contains([.allowsContentCopying, .allowsHighQualityPrinting]) && own.outline == nil, "permissions, no outline")
    }
}
