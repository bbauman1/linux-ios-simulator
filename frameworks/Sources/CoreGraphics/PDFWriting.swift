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

/// A PDF that a context writes. Pages are recordings, and the renderer turns them into real text and shapes.
final class PDFWriter {
    let consumer: CGDataConsumer, file: OpaquePointer, box: CGRect
    var page: CGRect?
    private var isSaved = false, hasPages = false
    init?(_ consumer: CGDataConsumer, _ box: CGRect?, _ info: CFDictionary? = nil) {
        // Without a size, US Letter
        self.consumer = consumer; self.box = box.map(\.standardized).flatMap { $0.isEmpty ? nil : $0 } ?? CGRect(x: 0, y: 0, width: 612, height: 792)
        func about(_ key: CFString) -> String? {
            let value = info?.object(forKey: key)
            return value as? String ?? (value as? [String])?.joined(separator: ", ")
        }
        guard let file = sr_pdf_create(about(kCGPDFContextTitle), about(kCGPDFContextAuthor), about(kCGPDFContextSubject), about(kCGPDFContextKeywords), about(kCGPDFContextCreator)) else { return nil }
        self.file = file
    }
    deinit { if !isSaved { _ = sr_pdf_finish(file, { _, _, _ in }, nil) } }
    static func paper(_ box: CGRect) -> OpaquePointer { sr_context_create_page(SrSize(width: Double(box.width), height: Double(box.height))) }
    /// From the page's coordinates, which go up, to the recording's.
    private func place(_ r: CGRect, _ page: CGRect) -> SrRect {
        SrRect(origin: SrPoint(x: Double(r.minX - page.minX), y: Double(page.maxY - r.maxY)), size: SrSize(width: Double(r.width), height: Double(r.height)))
    }
    func link(_ rect: CGRect, to address: String) { if let page { sr_pdf_link(file, place(rect, page), address) } }
    func link(_ rect: CGRect, toDestination name: String) { if let page { sr_pdf_link_to_destination(file, place(rect, page), name) } }
    func destination(_ name: String, at point: CGPoint) { if let page { sr_pdf_destination(file, place(CGRect(origin: point, size: .zero), page).origin, name) } }
    /// Adds the open page, with what was drawn on `paper`. Answers its size.
    func finish(_ paper: OpaquePointer) -> CGRect? {
        guard let box = page else { return nil }
        page = nil
        let drawn = sr_context_finish_recording(paper)
        sr_pdf_add_page(file, drawn, SrSize(width: Double(box.width), height: Double(box.height))); hasPages = true
        if let drawn { sr_release(UnsafeMutableRawPointer(drawn)) }
        return box
    }
    func save() {
        guard !isSaved else { return }
        isSaved = true
        var data = Data()
        let isWritten = withUnsafeMutablePointer(to: &data) { place in
            sr_pdf_finish(file, { context, bytes, count in context!.assumingMemoryBound(to: Data.self).pointee.append(bytes!.assumingMemoryBound(to: UInt8.self), count: count) }, place)
        }
        if isWritten { _ = consumer._put(data) }
    }
}
#if !SIM_OBJC_RUNTIME  // compiler/overlay/CoreGraphics/PDFContext.swift has these for the contexts that are C's.
extension CGContext {
    private convenience init?(_ consumer: CGDataConsumer, _ box: CGRect?, _ info: CFDictionary?) {
        guard let writer = PDFWriter(consumer, box, info) else { return nil }
        let first = PDFWriter.paper(writer.box)
        self.init(live: first, owner: nil); sr_release(UnsafeMutableRawPointer(first)); pdf = writer
    }
    public convenience init?(consumer: CGDataConsumer, mediaBox: UnsafePointer<CGRect>?, _ auxiliaryInfo: CFDictionary?) { self.init(consumer, mediaBox?.pointee, auxiliaryInfo) }
    public convenience init?(_ url: CFURL, mediaBox: UnsafePointer<CGRect>?, _ auxiliaryInfo: CFDictionary?) {
        guard let consumer = CGDataConsumer(url: url) else { return nil }
        self.init(consumer, mediaBox?.pointee, auxiliaryInfo)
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
        pdf.link(toPage(rect, page), to: (url as URL).absoluteString)
    }
    /// A place in the document that `setDestination` can link to.
    public func addDestination(_ name: CFString, at point: CGPoint) {
        guard let pdf, let page = pdf.page else { return }
        pdf.destination(name as String, at: toPage(CGRect(origin: point, size: .zero), page).origin)
    }
    public func setDestination(_ name: CFString, for rect: CGRect) {
        guard let pdf, let page = pdf.page else { return }
        pdf.link(toPage(rect, page), toDestination: name as String)
    }
}
