import Foundation

// The names under which the notifications had their place in NSNotification.Name.
extension NSNotification.Name {
  public static let PDFDocumentDidBeginPageWrite = Self("PDFDocumentDidBeginPageWriteNotification")
  public static let PDFDocumentDidBeginWrite = Self("PDFDocumentDidBeginWriteNotification")
  public static let PDFDocumentDidEndPageWrite = Self("PDFDocumentDidEndPageWriteNotification")
  public static let PDFDocumentDidEndWrite = Self("PDFDocumentDidEndWriteNotification")
  public static let PDFThumbnailViewDocumentEdited = Self("PDFThumbnailViewDocumentEditedNotification")
  public static let PDFViewAnnotationWillHit = Self("PDFViewAnnotationWillHitNotification")
  public static let PDFViewChangedHistory = Self("PDFViewChangedHistoryNotification")
  public static let PDFViewCopyPermission = Self("PDFViewCopyPermissionNotification")
  public static let PDFViewPrintPermission = Self("PDFViewPrintPermissionNotification")
}
