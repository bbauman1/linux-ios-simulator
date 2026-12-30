@_implementationOnly import CPDF
@_implementationOnly import SimRender
import Foundation

public struct CGDataConsumerCallbacks: @unchecked Sendable {
    public var putBytes: (@convention(c) (UnsafeMutableRawPointer?, UnsafeRawPointer, Int) -> Int)?
    public var releaseConsumer: (@convention(c) (UnsafeMutableRawPointer?) -> Void)?
    public init() {}
    public init(putBytes: (@convention(c) (UnsafeMutableRawPointer?, UnsafeRawPointer, Int) -> Int)?, releaseConsumer: (@convention(c) (UnsafeMutableRawPointer?) -> Void)?) { self.putBytes = putBytes; self.releaseConsumer = releaseConsumer }
}
/// Where a PDF or a picture is written to.
public final class CGDataConsumer {
    private let put: (Data) -> Bool, done: () -> Void
    public init?(data: CFMutableData) { put = { data.append($0); return true }; done = {} }
    public init?(url: CFURL) {
        let url = url as URL
        guard url.isFileURL, FileManager.default.createFile(atPath: url.path, contents: nil), let file = try? FileHandle(forWritingTo: url) else { return nil }
        put = { (try? file.write(contentsOf: $0)) != nil }; done = { try? file.close() }
    }
    public init?(info: UnsafeMutableRawPointer?, cbks: UnsafePointer<CGDataConsumerCallbacks>) {
        let calls = cbks.pointee
        guard let write = calls.putBytes else { return nil }
        put = { data in data.isEmpty || data.withUnsafeBytes { write(info, $0.baseAddress!, $0.count) == $0.count } }; done = { calls.releaseConsumer?(info) }
    }
    deinit { done() }
    /// For ImageIO
    public func _put(_ data: Data) -> Bool { put(data) }
}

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
    /// Adds the open page, with what was drawn on `paper`. Answers its size.
    func finish(_ paper: OpaquePointer) -> CGRect? {
        guard let box = page else { return nil }
        page = nil
        let scale = min(3, 8192 / Double(max(box.width, box.height)))
        guard let drawn = sr_context_finish_recording(paper) else { return nil }
        defer { sr_release(UnsafeMutableRawPointer(drawn)) }
        let picture = sr_image_create_from_picture(drawn, SrSize(width: Double(box.width), height: Double(box.height)), scale, false)
        defer { if let picture { sr_release(UnsafeMutableRawPointer(picture)) } }
        let page = document._addPage(box.size, picture.map { CGImage._sim(retaining: UnsafeMutableRawPointer($0), alpha: .last, gray: false) })
        for (rect, address) in links {
            guard let page, let link = sim_pdf_annot_add(page._handle, 2) else { continue }
            sim_pdf_annot_set_rect(link, [Double(rect.minX - box.minX), Double(rect.minY - box.minY), Double(rect.maxX - box.minX), Double(rect.maxY - box.minY)])
            sim_pdf_annot_set_link(link, address); sim_pdf_annot_close(link)
        }
        links = []
        return box
    }
    private var isSaved = false
    func save() {
        guard !isSaved else { return }
        isSaved = true
        var data = Data()
        let isWritten = withUnsafeMutablePointer(to: &data) { place in
            sim_pdf_save(document._handle, place) { context, bytes, count in context!.assumingMemoryBound(to: Data.self).pointee.append(bytes!.assumingMemoryBound(to: UInt8.self), count: count) }
        }
        if isWritten { _ = consumer._put(data) }
    }
}
#if !SIM_OBJC_RUNTIME  // compiler/overlay/CoreGraphics/PDFContext.swift has these for the contexts that are C's.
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
    func toPage(_ rect: CGRect, _ page: CGRect) -> CGRect { convertToDeviceSpace(rect) }
}
#endif
extension CGContext {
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
        guard let pdf, let box = pdf.finish(ref) else { return }
        turnPage(PDFWriter.paper(box), box)  // what comes before the next page is lost
    }
    /// Also happens when the context goes away.
    public func closePDF() {
        guard let pdf else { return }
        endPDFPage(); self.pdf = nil
        pdf.save()
    }
    /// A link on the page, in the coordinates of the drawing.
    public func setURL(_ url: CFURL, for rect: CGRect) {
        guard let pdf, let page = pdf.page else { return }
        pdf.links.append((toPage(rect, page), (url as URL).absoluteString))
    }
    /// Links inside a document are left out.
    public func addDestination(_ name: CFString, at point: CGPoint) {}
    public func setDestination(_ name: CFString, for rect: CGRect) {}
}
