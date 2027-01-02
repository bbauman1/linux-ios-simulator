@_implementationOnly import CPDF
@_implementationOnly import SimRender
import Foundation

public enum CGPDFBox: Int32, Sendable { case mediaBox, cropBox, bleedBox, trimBox, artBox }

/// Read by PDFium. PDFObjects.swift reads its dictionaries and streams.
public final class CGPDFDocument: @unchecked Sendable {
    /// For PDFKit: the document in Sources/CPDF, nil while it needs a password.
    public private(set) var _handle: OpaquePointer?
    private var locked: Data?
    private let needsPassword: Bool
    private var files: [PDFFile] = []
    private let fileLock = NSLock()
    /// The objects that it is made of, read again after pages came or went. The old ones stay, as an app may have their addresses.
    var _file: PDFFile? {
        fileLock.lock(); defer { fileLock.unlock() }
        guard let _handle else { return nil }
        if let last = files.last, last.pages.count == numberOfPages { return last }
        final class Bytes { var all: [UInt8] = [] }
        let bytes = Bytes()
        guard sim_pdf_save_plain(_handle, Unmanaged.passUnretained(bytes).toOpaque(), { Unmanaged<Bytes>.fromOpaque($0!).takeUnretainedValue().all += UnsafeRawBufferPointer(start: $1, count: $2) }),
              let file = PDFFile(bytes.all, _handle) else { return files.last }
        files.append(file)
        return file
    }

    public convenience init?(_ url: CFURL) {
        guard let data = try? Data(contentsOf: url as URL) else { return nil }
        self.init(_data: data)
    }
    public convenience init?(_ provider: CGDataProvider) {
        guard let data = provider.data else { return nil }
        self.init(_data: data as Data)
    }
    public init?(_data data: Data) {
        var error: Int32 = 0
        _handle = data.withUnsafeBytes { sim_pdf_open($0.baseAddress, $0.count, nil, &error) }
        needsPassword = error == 4
        if _handle == nil { guard needsPassword else { return nil }; locked = data }
    }
    /// An empty one, for PDFKit
    public init?(_empty: Void) { _handle = sim_pdf_new(); needsPassword = false; if _handle == nil { return nil } }
    deinit { if let _handle { sim_pdf_close(_handle) } }

    public var numberOfPages: Int { _handle.map { Int(sim_pdf_count($0)) } ?? 0 }
    /// The first page is 1.
    public func page(at number: Int) -> CGPDFPage? {
        guard let _handle, number > 0, number <= numberOfPages, let page = sim_pdf_page_load(_handle, Int32(number - 1)) else { return nil }
        return CGPDFPage(self, page, number)
    }
    /// For PDFKit: an empty page at the end, or one that the picture fills
    public func _addPage(_ size: CGSize, _ image: CGImage? = nil) -> CGPDFPage? {
        guard let _handle else { return nil }
        let at = numberOfPages
        guard let image else { return sim_pdf_page_new(_handle, Int32(at), Double(size.width), Double(size.height), nil, 0, 0).map { CGPDFPage(self, $0, at + 1) } }
        guard let c = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: Self.layout) else { return nil }
        c.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let count = image.width * image.height * 4
        var pixels = [UInt8](UnsafeRawBufferPointer(start: c.data, count: count))
        for i in stride(from: 0, to: count, by: 4) where pixels[i + 3] != 0 && pixels[i + 3] != 255 { for j in 0..<3 { pixels[i + j] = UInt8(min(255, (Int(pixels[i + j]) * 255 + Int(pixels[i + 3]) / 2) / Int(pixels[i + 3]))) } }
        return sim_pdf_page_new(_handle, Int32(at), Double(size.width), Double(size.height), pixels, Int32(image.width), Int32(image.height)).map { CGPDFPage(self, $0, at + 1) }
    }
    fileprivate static let layout = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue

    public var isEncrypted: Bool { needsPassword || _handle.map(sim_pdf_is_encrypted) ?? false }
    public var isUnlocked: Bool { _handle != nil }
    public func unlockWithPassword(_ password: UnsafePointer<CChar>) -> Bool {
        guard let data = locked else { return isUnlocked }
        var error: Int32 = 0
        _handle = data.withUnsafeBytes { sim_pdf_open($0.baseAddress, $0.count, password, &error) }
        if _handle != nil { locked = nil }
        return _handle != nil
    }
    private func allows(_ bit: Int) -> Bool { _handle.map { sim_pdf_permissions($0) & 1 << (bit - 1) != 0 } ?? false }
    public var allowsPrinting: Bool { allows(3) }
    public var allowsCopying: Bool { allows(5) }
    public func getVersion(majorVersion: UnsafeMutablePointer<Int32>, minorVersion: UnsafeMutablePointer<Int32>) {
        let version = _handle.map(sim_pdf_version) ?? 0
        majorVersion.pointee = version / 10; minorVersion.pointee = version % 10
    }
}

public final class CGPDFPage: @unchecked Sendable {
    public let document: CGPDFDocument?, pageNumber: Int
    /// For PDFKit: the page in Sources/CPDF
    public let _handle: OpaquePointer
    init(_ document: CGPDFDocument, _ handle: OpaquePointer, _ number: Int) { self.document = document; _handle = handle; pageNumber = number }
    deinit { sim_pdf_page_close(_handle) }

    /// A box that the page leaves out is the crop box, and that is the media box.
    public func getBoxRect(_ box: CGPDFBox) -> CGRect {
        var r = [0.0, 0, 0, 0]
        guard sim_pdf_page_box(_handle, box.rawValue, &r) || box != .mediaBox && sim_pdf_page_box(_handle, 1, &r) || sim_pdf_page_box(_handle, 5, &r) else { return .zero }
        return CGRect(x: min(r[0], r[2]), y: min(r[1], r[3]), width: abs(r[2] - r[0]), height: abs(r[3] - r[1]))
    }
    public var rotationAngle: Int32 { sim_pdf_page_rotation(_handle) * 90 }
    /// Puts the box in the middle of the rectangle, turned as the page says. It makes a box smaller, but never larger.
    public func getDrawingTransform(_ box: CGPDFBox, rect: CGRect, rotate: Int32, preserveAspectRatio: Bool) -> CGAffineTransform {
        let from = getBoxRect(box), turns = (((rotationAngle + rotate) / 90) % 4 + 4) % 4
        guard from.width > 0, from.height > 0 else { return .identity }
        let size = turns % 2 == 0 ? from.size : CGSize(width: from.height, height: from.width)
        var x = min(1, rect.width / size.width), y = min(1, rect.height / size.height)
        if preserveAspectRatio { x = min(x, y); y = x }
        return CGAffineTransform(translationX: -from.midX, y: -from.midY).concatenating(CGAffineTransform(rotationAngle: -CGFloat(turns) * .pi / 2))
            .concatenating(CGAffineTransform(scaleX: x, y: y)).concatenating(CGAffineTransform(translationX: rect.midX, y: rect.midY))
    }
}

extension CGContext {
    public func drawPDFPage(_ page: CGPDFPage) { _drawPDFPage(page, annotations: false) }
    /// For PDFKit, which draws notes and highlights too. The page is drawn at the pixels that it covers, and put in place as an image.
    public func _drawPDFPage(_ page: CGPDFPage, annotations: Bool) {
        // The renderer's own space, where y goes down. A context that a view draws in records in points and doesn't say how many
        // pixels they become, so it gets three for each.
        let ctm = cg(sr_context_get_ctm(ref)), clip = boundingBoxOfClipPath.applying(ctm), isLive = width == 0, density: CGFloat = isLive ? 3 : 1
        var area = page.getBoxRect(.cropBox).applying(ctm).intersection(clip)
        guard !area.isNull, ctm.a * ctm.d - ctm.b * ctm.c != 0 else { return }
        area = CGRect(x: area.minX * density, y: area.minY * density, width: area.width * density, height: area.height * density).insetBy(dx: -1, dy: -1).integral
        if !isLive { area = area.intersection(CGRect(x: 0, y: 0, width: width, height: height)) }
        guard !area.isNull, area.width >= 1, area.height >= 1, area.width * area.height < 1e8 else { return }
        let w = Int(area.width), h = Int(area.height)
        let m = ctm.concatenating(CGAffineTransform(a: density, b: 0, c: 0, d: density, tx: -area.minX, ty: -area.minY))
        guard let part = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGPDFDocument.layout), let pixels = part.data,
              sim_pdf_page_draw(page._handle, pixels.assumingMemoryBound(to: UInt8.self), Int32(w), Int32(h), Int32(part.bytesPerRow), sim_pdf_matrix(a: m.a, b: m.b, c: m.c, d: m.d, tx: m.tx, ty: m.ty), annotations),
              let image = part.makeImage() else { return }
        saveGState()
        concatenate(ctm.inverted()); translateBy(x: area.minX / density, y: area.maxY / density); scaleBy(x: 1 / density, y: -1 / density)
        draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        restoreGState()
    }
}
