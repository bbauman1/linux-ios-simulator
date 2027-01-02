// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import Foundation
import CoreFoundation
import FoundationAdditions

extension CGContext {
  public var contentToneMappingInfo: CGContentToneMappingInfo { get { _simKept(self, "contentToneMappingInfo") ?? .none } set { _simKeep(self, "contentToneMappingInfo", newValue) } }
}
extension CGImage {
  public var calculatedContentHeadroom: Float { get { _simKept(self, "calculatedContentHeadroom") ?? 0 } set { _simKeep(self, "calculatedContentHeadroom", newValue) } }
  public var calculatedContentAverageLightLevel: Float { get { _simKept(self, "calculatedContentAverageLightLevel") ?? 0 } set { _simKeep(self, "calculatedContentAverageLightLevel", newValue) } }
  public var containsImageSpecificToneMappingMetadata: Bool { get { _simKept(self, "containsImageSpecificToneMappingMetadata") ?? false } set { _simKeep(self, "containsImageSpecificToneMappingMetadata", newValue) } }
  public var shouldToneMap: Bool { get { _simKept(self, "shouldToneMap") ?? false } set { _simKeep(self, "shouldToneMap", newValue) } }
}
extension CGBitmapInfo {
  public var component: CGImageComponentInfo { CGImageComponentInfo(rawValue: rawValue & 0xf00) ?? .integer }
}
extension CGColor {
  public var contentHeadroom: Float { get { _simKept(self, "contentHeadroom") ?? 0 } set { _simKeep(self, "contentHeadroom", newValue) } }
}
extension CGColorSpace {
  public var colorTable: [UInt8]? { get { _simKept(self, "colorTable") ?? nil } set { _simKeep(self, "colorTable", newValue) } }
}
extension CGFont {
  public var fontBBox: CGRect { get { _simKept(self, "fontBBox") ?? .zero } set { _simKeep(self, "fontBBox", newValue) } }
  public var italicAngle: CGFloat { get { _simKept(self, "italicAngle") ?? 0 } set { _simKeep(self, "italicAngle", newValue) } }
  public var stemV: CGFloat { get { _simKept(self, "stemV") ?? 0 } set { _simKeep(self, "stemV", newValue) } }
  public var tableTags: CFArray? { get { _simKept(self, "tableTags") ?? nil } set { _simKeep(self, "tableTags", newValue) } }
  public var variations: CFDictionary? { get { _simKept(self, "variations") ?? nil } set { _simKeep(self, "variations", newValue) } }
  public var variationAxes: CFArray? { get { _simKept(self, "variationAxes") ?? nil } set { _simKeep(self, "variationAxes", newValue) } }
}
extension CGPDFDocument {
  public var catalog: CGPDFDictionaryRef? { get { _simKept(self, "catalog") ?? nil } set { _simKeep(self, "catalog", newValue) } }
  public var fileIdentifier: CGPDFArrayRef? { get { _simKept(self, "fileIdentifier") ?? nil } set { _simKeep(self, "fileIdentifier", newValue) } }
  public var info: CGPDFDictionaryRef? { get { _simKept(self, "info") ?? nil } set { _simKeep(self, "info", newValue) } }
  public var accessPermissions: CGPDFAccessPermissions { get { _simKept(self, "accessPermissions") ?? [] } set { _simKeep(self, "accessPermissions", newValue) } }
  public var outline: CFDictionary? { get { _simKept(self, "outline") ?? nil } set { _simKeep(self, "outline", newValue) } }
}
extension CGPDFPage {
  public var dictionary: CGPDFDictionaryRef? { get { _simKept(self, "dictionary") ?? nil } set { _simKeep(self, "dictionary", newValue) } }
}
extension CGDataConsumer {
  public static var typeID: CFTypeID { _missing() }
}
extension CGGradient {
  public var contentHeadroom: Float { get { _simKept(self, "contentHeadroom") ?? 0 } set { _simKeep(self, "contentHeadroom", newValue) } }
}
extension CGImageByteOrderInfo {
  public static var order16Host: CGImageByteOrderInfo { .order16Little }
  public static var order32Host: CGImageByteOrderInfo { .order32Little }
}
extension CGBitmapParameters {
  public var colorSpace: CGColorSpace { _missing() }
}

public typealias CGWindowLevel = Int32
public typealias CGKeyCode = UInt16
public typealias CGPathApplyBlock = (UnsafePointer<CGPathElement>) -> Void
