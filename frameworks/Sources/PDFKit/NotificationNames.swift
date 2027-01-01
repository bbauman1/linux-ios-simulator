import Foundation

// The names under which the notifications had their place in NSNotification.Name.
extension NSNotification.Name {
  public static let PDFDocumentDidBeginPageWrite = Self("PDFDidBeginPageWrite")
  public static let PDFDocumentDidBeginWrite = Self("PDFDidBeginDocumentWrite")
  public static let PDFDocumentDidEndPageWrite = Self("PDFDidEndPageWrite")
  public static let PDFDocumentDidEndWrite = Self("PDFDidEndDocumentWrite")
  public static let PDFThumbnailViewDocumentEdited = Self("PDFThumbnailViewDocumentEditedNotification")
  public static let PDFViewAnnotationWillHit = Self("PDFViewAnnotationWillHit")
  public static let PDFViewChangedHistory = Self("PDFViewChangedHistory")
  public static let PDFViewCopyPermission = Self("PDFViewCopyPermission")
  public static let PDFViewPrintPermission = Self("PDFViewPrintPermission")
}
