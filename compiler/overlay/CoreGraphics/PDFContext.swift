// Contexts that write a PDF. frameworks/Sources/CoreGraphics/PDFWriting.swift has the rest.
@_implementationOnly import SimRender
import Foundation

@_silgen_name("SIMContextMake") private func makeContext(_ taking: OpaquePointer) -> Unmanaged<CGContext>
@_silgen_name("SIMContextTurnPage") private func turn(_ c: CGContext, _ page: OpaquePointer, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat)

/// What a context holds on to. When the context goes away, this goes too, and saves the PDF if nobody did.
private final class OpenPDF: NSObject {
  let writer: PDFWriter; var paper: OpaquePointer
  init(_ writer: PDFWriter, _ paper: OpaquePointer) { self.writer = writer; self.paper = paper; sr_retain(UnsafeMutableRawPointer(paper)) }
  func turn(to new: OpaquePointer) { sr_retain(UnsafeMutableRawPointer(new)); sr_release(UnsafeMutableRawPointer(paper)); paper = new }
  deinit { _ = writer.finish(paper); writer.save(); sr_release(UnsafeMutableRawPointer(paper)) }
}
nonisolated(unsafe) private var place: UInt8 = 0

extension CGContext: _CGContextMaking {}
public protocol _CGContextMaking {}
extension _CGContextMaking where Self: CGContext {
  /// The initializer of iOS 26 takes the kind of number, and not only its bits.
  public init?(data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: CGBitmapInfo) {
    guard let made = CGContext(data: data, width: width, height: height, bitsPerComponent: bitsPerComponent, bytesPerRow: bytesPerRow, space: space, bitmapInfo: bitmapInfo.rawValue) else { return nil }
    self = unsafeDowncast(made, to: Self.self)
  }
  public init?(consumer: CGDataConsumer, mediaBox: UnsafePointer<CGRect>?, _ auxiliaryInfo: CFDictionary?) {
    guard let writer = PDFWriter(consumer, mediaBox?.pointee, auxiliaryInfo) else { return nil }
    let paper = PDFWriter.paper(writer.box), context = makeContext(paper).takeRetainedValue()
    objc_setAssociatedObject(context, &place, OpenPDF(writer, paper), .OBJC_ASSOCIATION_RETAIN)
    self = unsafeDowncast(context, to: Self.self)
  }
  public init?(_ url: CFURL, mediaBox: UnsafePointer<CGRect>?, _ auxiliaryInfo: CFDictionary?) {
    guard let consumer = CGDataConsumer(url: url) else { return nil }
    self.init(consumer: consumer, mediaBox: mediaBox, auxiliaryInfo)
  }
}
extension CGContext {
  private var openPDF: OpenPDF? { objc_getAssociatedObject(self, &place) as? OpenPDF }
  var pdf: PDFWriter? {
    get { openPDF?.writer }
    set { if newValue == nil { objc_setAssociatedObject(self, &place, nil, .OBJC_ASSOCIATION_RETAIN) } }
  }
  /// Goes on with an empty page, which it takes over.
  func turnPage(_ new: OpaquePointer, _ box: CGRect) {
    openPDF?.turn(to: new); turn(self, new, box.minX, box.minY, box.width, box.height)
  }
  func toPage(_ rect: CGRect, _ page: CGRect) -> CGRect { rect.applying(ctm).offsetBy(dx: page.minX, dy: page.minY) }
}
