import PDFKit
import UIKit

/// Three pages of 200 by 100 points: a red square and two lines of text each. Page 1 has two links, page 2 is turned.
let sample: Data = {
  let content = "1 0 0 rg 0 0 50 50 re f 0 g BT /F 20 Tf 60 60 Td (Hello World) Tj 0 -30 Td (second line) Tj ET"
  func page(_ more: String) -> String { "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 100] /Contents 4 0 R /Resources << /Font << /F 5 0 R >> >> \(more) >>" }
  let objects = ["<< /Type /Catalog /Pages 2 0 R /Outlines 10 0 R >>", "<< /Type /Pages /Kids [3 0 R 6 0 R 7 0 R] /Count 3 >>", page("/Annots [8 0 R 9 0 R]"),
                 "<< /Length \(content.utf8.count) >>\nstream\n\(content)\nendstream", "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>", page("/Rotate 90"), page(""),
                 "<< /Type /Annot /Subtype /Link /Rect [0 0 50 50] /Border [0 0 0] /A << /S /URI /URI (https://example.com/a) >> >>", "<< /Type /Annot /Subtype /Link /Rect [150 0 200 20] /Border [0 0 0] /Dest [7 0 R /XYZ 0 80 0] >>",
                 "<< /Type /Outlines /First 11 0 R /Last 12 0 R /Count 2 >>", "<< /Title (One) /Parent 10 0 R /Next 12 0 R /Dest [3 0 R /XYZ 0 100 0] /First 13 0 R /Last 13 0 R /Count 1 >>",
                 "<< /Title <FEFF005A0077006500690020D83DDE00> /Parent 10 0 R /Prev 11 0 R /Dest [7 0 R /Fit] >>", "<< /Title (Inside) /Parent 11 0 R /Dest [6 0 R /XYZ 10 50 0] >>",
                 "<< /Title (A sample) /Author (Someone) /Keywords (a, b) /CreationDate (D:20260102030405+01'00') >>"]
  return Data(("%PDF-1.7\n" + objects.enumerated().map { "\($0 + 1) 0 obj\n\($1)\nendobj\n" }.joined() + "trailer << /Root 1 0 R /Info 14 0 R /Size 15 >>\n%%EOF\n").utf8)
}()
final class Follower: PDFViewDelegate, PDFDocumentDelegate {
  var links: [URL] = [], matches: [String] = [], isDone = false
  func pdfViewWillClick(onLink sender: PDFView, with url: URL) { links.append(url) }
  func didMatchString(_ instance: PDFSelection) { matches.append(instance.string ?? "") }
  func documentDidEndDocumentFind(_ notification: Notification) { isDone = true }
}
final class Stamp: PDFAnnotation { override func draw(with box: PDFDisplayBox, in context: CGContext) { context.setFillColor(red: 0, green: 1, blue: 0, alpha: 1); context.fill(bounds) } }

@main struct PDFKitTests {
  /// A pixel of a picture at a point, from the top left
  @MainActor static func color(_ image: UIImage, _ x: CGFloat, _ y: CGFloat) -> String {
    guard let source = image.cgImage else { return "no picture" }
    let c = CGContext(data: nil, width: source.width, height: source.height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.draw(source, in: CGRect(x: 0, y: 0, width: source.width, height: source.height))
    let p = c.data!.assumingMemoryBound(to: UInt8.self) + Int(y * image.scale) * c.bytesPerRow + Int(x * image.scale) * 4
    return switch (p[0] / 86, p[1] / 86, p[2] / 86) { case (2, 0, 0): "red"; case (0, 2, 0): "green"; case (2, 2, 2): "white"; case (2, 2, 0): "yellow"; case (0, 0, 2): "blue"; default: "\(p[0]) \(p[1]) \(p[2])" }
  }
  @MainActor static func look(_ page: PDFPage, _ x: CGFloat, _ y: CGFloat) -> String { let size = page.rotation % 180 == 0 ? CGSize(width: 200, height: 100) : CGSize(width: 100, height: 200); return color(page.thumbnail(of: size, for: .cropBox), x, y) }

  @MainActor static func main() {
    let document = PDFDocument(data: sample)!, page = document.page(at: 0)!
    same(document.pageCount, 3, "pages"); check(document.page(at: 0) === page && document.page(at: 3) == nil && document.index(for: page) == 0, "a page is one object"); check(PDFDocument(data: Data()) == nil, "not a PDF")
    same(document.documentAttributes?[PDFDocumentAttribute.titleAttribute] as? String, "A sample", "title"); same(document.documentAttributes?[PDFDocumentAttribute.creationDateAttribute] as? Date, Date(timeIntervalSince1970: 1_767_319_445), "date")
    same(page.bounds(for: .cropBox), CGRect(x: 0, y: 0, width: 200, height: 100), "bounds")

    same(page.string, "Hello World\nsecond line", "text"); same(page.numberOfCharacters, 23, "characters")
    let h = page.characterBounds(at: 0); check(h.minX > 58 && h.minX < 64 && h.minY > 55 && h.maxY < 80 && h.width > 5, "first character: \(h)"); same(page.characterIndex(at: page.characterBounds(at: 13).center), 13, "character at a point on the second line")
    let word = page.selectionForWord(at: page.characterBounds(at: 7).center); same(word?.string, "World", "word"); same(page.selectionForLine(at: page.characterBounds(at: 13).center)?.string, "second line", "line")
    same(page.selection(for: CGRect(x: 0, y: 50, width: 200, height: 50))?.string, "Hello World", "text in a rectangle")
    same(document.findString("LINE", withOptions: .caseInsensitive).count, 3, "find"); same(document.findString("world second").first?.selectionsByLine().compactMap(\.string) ?? [], [], "case counts"); same(document.findString("World second").first?.selectionsByLine().compactMap(\.string), ["World", "second"], "over two lines")
    let second = document.findString("Hello", fromSelection: document.findString("Hello").first, withOptions: []); same(second?.pages.first.map(document.index(for:)), 1, "next match")
    let follower = Follower(); document.delegate = follower; document.beginFindString("second"); check(document.isFinding, "finding")
    for _ in 0..<50 where !follower.isDone { RunLoop.main.run(until: Date() + 0.01) }; same(follower.matches, ["second", "second", "second"], "find in steps"); check(!document.isFinding, "done")
    same(document.selectionForEntireDocument?.pages.count, 3, "everything"); same(document.selection(from: page, atCharacterIndex: 6, to: document.page(at: 2)!, atCharacterIndex: 4)?.string?.hasSuffix("\nHello"), true, "over three pages")

    let outline = document.outlineRoot!; same((0..<outline.numberOfChildren).compactMap { outline.child(at: $0)?.label }, ["One", "Zwei 😀"], "outline"); same(outline.child(at: 0)?.child(at: 0)?.label, "Inside", "outline, inside")
    let place = outline.child(at: 0)?.child(at: 0)?.destination; check(place?.page === document.page(at: 1) && place?.point == CGPoint(x: 10, y: 50), "destination"); same(outline.child(at: 1)?.destination?.point.y, kPDFDestinationUnspecifiedValue, "no point")

    same(look(page, 10, 90), "red", "drawing"); same(look(page, 10, 10), "white", "drawing"); same(look(document.page(at: 1)!, 10, 10), "red", "turned page"); same(document.page(at: 1)!.thumbnail(of: CGSize(width: 50, height: 400), for: .cropBox).size, CGSize(width: 50, height: 100), "thumbnail's size")
    let links = page.annotations; same(links.map(\.type), ["Link", "Link"], "links"); same(links.first?.url?.absoluteString, "https://example.com/a", "address"); check(links.last?.destination?.page === document.page(at: 2), "link to a page")

    let mark = PDFAnnotation(bounds: CGRect(x: 100, y: 60, width: 60, height: 30), forType: .highlight, withProperties: nil); mark.color = .yellow; page.addAnnotation(mark)
    same(look(page, 155, 13), "yellow", "highlight"); mark.color = .green; same(look(page, 155, 13), "green", "changed color"); mark.bounds.origin.y = 5; same(look(page, 155, 13), "white", "moved away")
    let stamp = Stamp(bounds: CGRect(x: 0, y: 60, width: 20, height: 20), forType: .stamp, withProperties: nil); page.addAnnotation(stamp); same(look(page, 10, 30), "green", "an app's own drawing"); page.removeAnnotation(stamp); same(look(page, 10, 30), "white", "removed")
    let ink = PDFAnnotation(bounds: CGRect(x: 0, y: 60, width: 100, height: 40), forType: .ink, withProperties: nil), path = UIBezierPath(); path.move(to: CGPoint(x: 5, y: 20)); path.addLine(to: CGPoint(x: 40, y: 20)); ink.color = .blue; let border = PDFBorder(); border.lineWidth = 6; ink.border = border; ink.add(path); page.addAnnotation(ink); same(look(page, 20, 20), "blue", "ink")
    let note = PDFAnnotation(bounds: CGRect(x: 0, y: 80, width: 40, height: 20), forType: .freeText, withProperties: nil); note.color = .red; note.contents = "note ü"; page.addAnnotation(note); same(look(page, 38, 2), "red", "free text's background")
    page.removeAnnotation(links[0]); same(page.annotations.count, 4, "annotations")

    let back = PDFDocument(data: document.dataRepresentation()!)!, first = back.page(at: 0)!
    same(first.annotations.compactMap(\.type).sorted(), ["FreeText", "Highlight", "Ink", "Link"], "written annotations"); same(first.annotations.first { $0.type == "FreeText" }?.contents, "note ü", "written text"); check(back.outlineRoot?.numberOfChildren == 2, "outline stays"); same(look(first, 20, 20), "blue", "written ink")

    let picture = UIGraphicsImageRenderer(size: CGSize(width: 60, height: 40)).image { UIColor.green.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 60, height: 20)); UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 20, width: 60, height: 20)) }
    let new = PDFDocument(), photo = PDFPage(image: picture)!; new.insert(photo, at: 0); new.insert(document.page(at: 1)!, at: 1); new.insert(PDFPage(), at: 5); same(new.pageCount, 3, "new document"); new.exchangePage(at: 0, withPageAt: 1)
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("pdfkit-\(getpid()).pdf"); check(new.write(to: url), "write"); let read = PDFDocument(url: url); try? FileManager.default.removeItem(at: url)
    same(read?.pageCount, 3, "pages written"); same(read?.page(at: 0)?.rotation, 90, "turn written"); same(read?.page(at: 1)?.bounds(for: .mediaBox).size, CGSize(width: 60, height: 40), "picture's size")
    let shown = read!.page(at: 1)!.thumbnail(of: CGSize(width: 60, height: 40), for: .mediaBox); same(color(shown, 30, 5), "green", "picture's top"); same(color(shown, 30, 35), "red", "picture's bottom"); same(read?.page(at: 2)?.bounds(for: .mediaBox).size, CGSize(width: 612, height: 792), "empty page")
    new.removePage(at: 0); same(new.page(at: 0)?.bounds(for: .mediaBox).width, 60, "removed page")

    viewer(PDFDocument(data: sample)!, follower)
    finish("PDFKit")
  }

  @MainActor static func viewer(_ document: PDFDocument, _ follower: Follower) {
    let view = PDFView(frame: CGRect(x: 0, y: 0, width: 416, height: 300)); view.delegate = follower
    var changes = 0
    let token = NotificationCenter.default.addObserver(forName: .PDFViewPageChanged, object: view, queue: nil) { _ in changes += 1 }
    defer { NotificationCenter.default.removeObserver(token) }
    view.displaysPageBreaks = false; view.autoScales = true; view.document = document; view.layoutIfNeeded()
    let first = document.page(at: 0)!, last = document.page(at: 2)!
    same(view.scaleFactor, 2.08, "fits the width"); check(view.currentPage === first && changes == 1, "first page"); check(view.canGoToNextPage && !view.canGoToPreviousPage, "can go on")
    same(view.convert(CGPoint(x: 0, y: 100), from: first), .zero, "page's top left"); same(view.convert(CGPoint(x: 208, y: 104), to: first), CGPoint(x: 100, y: 50), "point of a page"); check(view.page(for: CGPoint(x: 10, y: 10), nearest: false) === first, "page at a point")
    let picture = UIGraphicsImageRenderer(size: view.bounds.size).image { _ in view.drawHierarchy(in: view.bounds, afterScreenUpdates: true) }; same(color(picture, 20, 190), "red", "page on the screen"); same(color(picture, 20, 20), "white", "page on the screen")
    view.goToNextPage(nil); check(view.currentPage === document.page(at: 1) && changes == 2, "next page: \(changes)")
    view.go(to: last); check(view.visiblePages.contains { $0 === last }, "last page")
    view.goToFirstPage(nil); view.scaleFactor = 4; check(!view.autoScales && view.scaleFactor == 4, "scale"); view.maxScaleFactor = 3; same(view.scaleFactor, 3, "largest scale")
    view.displayMode = .singlePage; view.autoScales = true; view.goToLastPage(nil); check(view.currentPage === last && view.visiblePages.count == 1 && !view.canGoToNextPage, "one page at a time"); same(view.convert(CGPoint(x: 0, y: 100), from: last), CGPoint(x: 0, y: 46), "in the middle")
    view.displayMode = .twoUp; view.go(to: first); same(view.visiblePages.count, 2, "two pages")
    view.currentSelection = document.findString("World").first; view.copy(nil); same(UIPasteboard.general.string, "World", "copy")
    let strip = PDFThumbnailView(frame: CGRect(x: 0, y: 0, width: 200, height: 60)); strip.layoutMode = .horizontal; strip.pdfView = view; strip.layoutIfNeeded(); same(strip.subviews.first?.subviews.filter { $0 is UIImageView && $0.frame.width >= 25 }.count, 3, "thumbnails")

    // The bar that finds words
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 416, height: 800)), page = UIViewController(); window.rootViewController = page; page.view.addSubview(view); window.makeKeyAndVisible()
    view.displayMode = .singlePageContinuous; view.goToFirstPage(nil); view.clearSelection(); check(view.findInteraction == nil, "off at first")
    view.isFindInteractionEnabled = true; let find = view.findInteraction!; find.presentFindNavigator(showingReplace: true); check(find.isFindNavigatorVisible, "shown")
    let session = find.activeFindSession!; check(!session.supportsReplacement, "nothing to replace"); session.performSearch(query: "world", options: nil)
    let all = document.findString("world", withOptions: .caseInsensitive); same(session.resultCount, all.count, "found"); same(view.highlightedSelections?.count, all.count, "marked"); same(view.currentSelection?.string?.lowercased(), "world", "current one"); same(session.highlightedResultIndex, 0, "first")
    session.highlightNextResult(in: .forward); same(session.highlightedResultIndex, 1 % all.count, "next"); session.performSearch(query: "orld", options: nil); same(session.resultCount, all.count, "inside words"); session.performSearch(query: "nowhere", options: nil); same(session.resultCount, 0, "nothing")
    session.performSearch(query: "world", options: nil); find.dismissFindNavigator(); check(view.highlightedSelections == nil && view.currentSelection == nil, "gone with the bar"); view.isFindInteractionEnabled = false; check(view.findInteraction == nil, "off again")
  }
}
private extension CGRect { var center: CGPoint { CGPoint(x: midX, y: midY) } }
