@_implementationOnly import CPDF
@_implementationOnly import SimRender
import Foundation

/// A PDF that a context writes. Every page is one picture of what was drawn, at three pixels per point: it prints well, but its words can't be selected.
final class PDFWriter {
    let consumer: CGDataConsumer, document: CGPDFDocument, box: CGRect
    var page: CGRect?, links: [(CGRect, String)] = []
    init?(_ consumer: CGDataConsumer, _ box: CGRect?) {
        guard let document = CGPDFDocument(_empty: ()) else { return nil }
        // Without a size, US Letter
        self.consumer = consumer; self.document = document; self.box = box.map(\.standardized).flatMap { $0.isEmpty ? nil : $0 } ?? CGRect(x: 0, y: 0, width: 612, height: 792)
    }
    static func paper(_ box: CGRect) -> OpaquePointer { sr_context_create_recording(SrSize(width: Double(box.width), height: Double(box.height))) }
}
extension CGContext {
    private convenience init?(_ consumer: CGDataConsumer, _ box: CGRect?) {
        guard let writer = PDFWriter(consumer, box) else { return nil }
        let first = PDFWriter.paper(writer.box)
        self.init(live: first, owner: nil); sr_release(UnsafeMutableRawPointer(first)); pdf = writer
    }
    public convenience init?(consumer: CGDataConsumer, mediaBox: UnsafePointer<CGRect>?, _ auxiliaryInfo: CFDictionary?) { self.init(consumer, mediaBox?.pointee) }
    public convenience init?(_ url: CFURL, mediaBox: UnsafePointer<CGRect>?, _ auxiliaryInfo: CFDictionary?) {
        guard let consumer = CGDataConsumer(url: url) else { return nil }
        self.init(consumer, mediaBox?.pointee)
    }
    public func beginPage(mediaBox: UnsafePointer<CGRect>?) {
        guard let pdf else { return }
        endPDFPage()
        let box = mediaBox?.pointee.standardized ?? pdf.box
        pdf.page = box.isEmpty ? pdf.box : box
        turnPage(PDFWriter.paper(pdf.page!), pdf.page!)
    }
    public func endPage() { endPDFPage() }
    /// `pageInfo` may give the size as the bytes of a CGRect under kCGPDFContextMediaBox.
    public func beginPDFPage(_ pageInfo: CFDictionary?) {
        let data = pageInfo?.object(forKey: kCGPDFContextMediaBox) as? Data
        var box = data.flatMap { $0.count >= MemoryLayout<CGRect>.size ? $0.withUnsafeBytes { $0.loadUnaligned(as: CGRect.self) } : nil }
        if box != nil { beginPage(mediaBox: &box!) } else { beginPage(mediaBox: nil) }
    }
    public func endPDFPage() {
        guard let pdf, let box = pdf.page else { return }
        pdf.page = nil
        let scale = min(3, 8192 / Double(max(box.width, box.height)))
        guard let drawn = sr_context_finish_recording(ref) else { return }
        defer { sr_release(UnsafeMutableRawPointer(drawn)) }
        let picture = sr_image_create_from_picture(drawn, SrSize(width: Double(box.width), height: Double(box.height)), scale, false)
        defer { if let picture { sr_release(UnsafeMutableRawPointer(picture)) } }
        let page = pdf.document._addPage(box.size, picture.map { CGImage._sim(retaining: UnsafeMutableRawPointer($0), alpha: .last, gray: false) })
        for (rect, address) in pdf.links {
            guard let page, let link = sim_pdf_annot_add(page._handle, 2) else { continue }
            sim_pdf_annot_set_rect(link, [Double(rect.minX - box.minX), Double(rect.minY - box.minY), Double(rect.maxX - box.minX), Double(rect.maxY - box.minY)])
            sim_pdf_annot_set_link(link, address); sim_pdf_annot_close(link)
        }
        pdf.links = []
        turnPage(PDFWriter.paper(box), box)  // what comes before the next page is lost
    }
    /// Also happens when the context goes away.
    public func closePDF() {
        guard let pdf else { return }
        endPDFPage(); self.pdf = nil
        var data = Data()
        let isSaved = withUnsafeMutablePointer(to: &data) { place in
            sim_pdf_save(pdf.document._handle, place) { context, bytes, count in context!.assumingMemoryBound(to: Data.self).pointee.append(bytes!.assumingMemoryBound(to: UInt8.self), count: count) }
        }
        if isSaved { _ = pdf.consumer._put(data) }
    }
    /// A link on the page, in the coordinates of the drawing.
    public func setURL(_ url: CFURL, for rect: CGRect) {
        guard let pdf, pdf.page != nil else { return }
        pdf.links.append((convertToDeviceSpace(rect), (url as URL).absoluteString))
    }
    /// Links inside a document are left out.
    public func addDestination(_ name: CFString, at point: CGPoint) {}
    public func setDestination(_ name: CFString, for rect: CGRect) {}
}
