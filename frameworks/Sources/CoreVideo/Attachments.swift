import CoreGraphics
import Foundation

// What is attached to a picture, with types (iOS 27): `buffer.attachments.colorPrimaries = .itu_R_709_2`.
// The values lie in the buffer as Core Video's old functions put them there, so both see the same.

public protocol CVAttachmentModePreference: Sendable { static var preferredMode: CVAttachmentMode { get } }
public enum CVAttachmentModePreferenceShouldPropagate: CVAttachmentModePreference { public static var preferredMode: CVAttachmentMode { .shouldPropagate } }
public enum CVAttachmentModePreferenceShouldNotPropagate: CVAttachmentModePreference { public static var preferredMode: CVAttachmentMode { .shouldNotPropagate } }

/// A value as it lies in the buffer: a dictionary, or a single thing.
public struct CVAttachmentRawValue: Equatable, ExpressibleByDictionaryLiteral {
  var single: Any?, parts: [String: Any] = [:]
  public init() {}
  init(single: Any) { self.single = single }
  public init(dictionaryLiteral elements: (String, (any CVAttachmentValueRepresentable)?)...) { for (k, v) in elements { if let v { parts[k] = v.rawAttachmentValueRepresentation.object } } }
  public subscript<Value: CVAttachmentValueRepresentable>(key: String, as type: Value.Type = Value.self) -> Value? { get { parts[key].flatMap { Value.makeFromRawAttachmentValue(.init(object: $0)) } } set { parts[key] = newValue?.rawAttachmentValueRepresentation.object } }
  /// Such a value in the form Core Foundation has for it
  var object: AnyObject { if let single { return boxed(single) }; let d = NSMutableDictionary(); for (k, v) in parts { d[k as NSString] = boxed(v) }; return d }
  init(object: Any) { if let d = object as? NSDictionary { for (k, v) in d { if let k = k as? String { parts[k] = v } } } else { single = object } }
  public static func == (a: Self, b: Self) -> Bool { if let x = a.object as? NSObject, let y = b.object as? NSObject { return x.isEqual(y) }; return a.object === b.object }
}
private func boxed(_ v: Any) -> AnyObject {
  switch v {
  case let v as Bool: NSNumber(value: v)
  case let v as Int: NSNumber(value: v)
  case let v as Double: NSNumber(value: v)
  case let v as String: v as NSString
  case let v as Data: v as NSData
  case let v as [Any]: v.map(boxed) as NSArray
  default: v as AnyObject
  }
}
public protocol CVAttachmentValueRepresentable {
  static func makeFromRawAttachmentValue(_ repr: CVAttachmentRawValue) -> Self?
  var rawAttachmentValueRepresentation: CVAttachmentRawValue { get }
}

// MARK: Plain values

private func number(_ r: CVAttachmentRawValue) -> NSNumber? { r.single as? NSNumber ?? (r.single as? Int).map { NSNumber(value: $0) } ?? (r.single as? Double).map { NSNumber(value: $0) } ?? (r.single as? Bool).map { NSNumber(value: $0) } }
extension Bool: CVAttachmentValueRepresentable { public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Bool? { number(r)?.boolValue }; public var rawAttachmentValueRepresentation: CVAttachmentRawValue { .init(single: self) } }
extension Int: CVAttachmentValueRepresentable { public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Int? { number(r)?.intValue }; public var rawAttachmentValueRepresentation: CVAttachmentRawValue { .init(single: self) } }
extension Int32: CVAttachmentValueRepresentable { public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Int32? { number(r)?.int32Value }; public var rawAttachmentValueRepresentation: CVAttachmentRawValue { .init(single: Int(self)) } }
extension UInt16: CVAttachmentValueRepresentable { public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> UInt16? { number(r)?.uint16Value }; public var rawAttachmentValueRepresentation: CVAttachmentRawValue { .init(single: Int(self)) } }
extension Float: CVAttachmentValueRepresentable { public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Float? { number(r)?.floatValue }; public var rawAttachmentValueRepresentation: CVAttachmentRawValue { .init(single: Double(self)) } }
extension Double: CVAttachmentValueRepresentable { public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Double? { number(r)?.doubleValue }; public var rawAttachmentValueRepresentation: CVAttachmentRawValue { .init(single: self) } }
extension String: CVAttachmentValueRepresentable { public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> String? { r.single as? String ?? (r.single as? NSString).map { $0 as String } }; public var rawAttachmentValueRepresentation: CVAttachmentRawValue { .init(single: self) } }
extension Data: CVAttachmentValueRepresentable { public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Data? { r.single as? Data ?? (r.single as? NSData).map { $0 as Data } }; public var rawAttachmentValueRepresentation: CVAttachmentRawValue { .init(single: self) } }
extension Array: CVAttachmentValueRepresentable where Element: CVAttachmentValueRepresentable {
  public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> [Element]? { (r.single as? [Any] ?? (r.single as? NSArray).map { $0.map { $0 } }).map { $0.compactMap { Element.makeFromRawAttachmentValue(.init(object: $0)) } } }
  public var rawAttachmentValueRepresentation: CVAttachmentRawValue { .init(single: map { $0.rawAttachmentValueRepresentation.object as Any }) }
}
extension CGColorSpace: CVAttachmentValueRepresentable { public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Self? { r.single as? Self }; public var rawAttachmentValueRepresentation: CVAttachmentRawValue { .init(single: self) } }
extension CGSize: CVAttachmentValueRepresentable {
  public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> CGSize? { guard let w: Double = r["Width"], let h: Double = r["Height"] else { return nil }; return .init(width: w, height: h) }
  public var rawAttachmentValueRepresentation: CVAttachmentRawValue { ["Width": Double(width), "Height": Double(height)] }
}
extension CGRect: CVAttachmentValueRepresentable {
  public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> CGRect? { guard let x: Double = r["X"], let y: Double = r["Y"], let w: Double = r["Width"], let h: Double = r["Height"] else { return nil }; return .init(x: x, y: y, width: w, height: h) }
  public var rawAttachmentValueRepresentation: CVAttachmentRawValue { ["X": Double(minX), "Y": Double(minY), "Width": Double(width), "Height": Double(height)] }
}

// MARK: Values of pictures

/// Cases that lie in the buffer as one of Core Video's strings
public protocol _SimNamedAttachment: CVAttachmentValueRepresentable, Hashable, Sendable { static var _simNames: [(Self, CFString)] { get } }
extension _SimNamedAttachment {
  public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Self? { String.makeFromRawAttachmentValue(r).flatMap { s in _simNames.first { $0.1 as String == s }?.0 } }
  public var rawAttachmentValueRepresentation: CVAttachmentRawValue { .init(single: Self._simNames.first { $0.0 == self }!.1 as String) }
}
public enum CVImageColorPrimaries: _SimNamedAttachment { case itu_R_709_2, ebu_3213, smpte_C, p22, dci_P3, p3_D65, itu_R_2020
  public static var _simNames: [(Self, CFString)] { [(.itu_R_709_2, kCVImageBufferColorPrimaries_ITU_R_709_2), (.ebu_3213, kCVImageBufferColorPrimaries_EBU_3213), (.smpte_C, kCVImageBufferColorPrimaries_SMPTE_C), (.p22, kCVImageBufferColorPrimaries_P22), (.dci_P3, kCVImageBufferColorPrimaries_DCI_P3), (.p3_D65, kCVImageBufferColorPrimaries_P3_D65), (.itu_R_2020, kCVImageBufferColorPrimaries_ITU_R_2020)] } }
public enum CVImageTransferFunction: _SimNamedAttachment { case itu_R_709_2, smpte_240M_1995, useGamma, sRGB, itu_R_2020, smpte_ST_428_1, smpte_ST_2084_PQ, itu_R_2100_HLG, linear
  public static var _simNames: [(Self, CFString)] { [(.itu_R_709_2, kCVImageBufferTransferFunction_ITU_R_709_2), (.smpte_240M_1995, kCVImageBufferTransferFunction_SMPTE_240M_1995), (.useGamma, kCVImageBufferTransferFunction_UseGamma), (.sRGB, kCVImageBufferTransferFunction_sRGB), (.itu_R_2020, kCVImageBufferTransferFunction_ITU_R_2020), (.smpte_ST_428_1, kCVImageBufferTransferFunction_SMPTE_ST_428_1), (.smpte_ST_2084_PQ, kCVImageBufferTransferFunction_SMPTE_ST_2084_PQ), (.itu_R_2100_HLG, kCVImageBufferTransferFunction_ITU_R_2100_HLG), (.linear, kCVImageBufferTransferFunction_Linear)] } }
public enum CVImageYCbCrMatrix: _SimNamedAttachment { case itu_R_709_2, itu_R_601_4, smpte_240M_1995, itu_R_2020
  public static var _simNames: [(Self, CFString)] { [(.itu_R_709_2, kCVImageBufferYCbCrMatrix_ITU_R_709_2), (.itu_R_601_4, kCVImageBufferYCbCrMatrix_ITU_R_601_4), (.smpte_240M_1995, kCVImageBufferYCbCrMatrix_SMPTE_240M_1995), (.itu_R_2020, kCVImageBufferYCbCrMatrix_ITU_R_2020)] } }
public enum CVImageAlphaChannelMode: _SimNamedAttachment { case straightAlpha, premultipliedAlpha
  public static var _simNames: [(Self, CFString)] { [(.straightAlpha, kCVImageBufferAlphaChannelMode_StraightAlpha), (.premultipliedAlpha, kCVImageBufferAlphaChannelMode_PremultipliedAlpha)] } }
public enum CVImageLogTransferFunction: _SimNamedAttachment { case appleLog, appleLog2
  public static var _simNames: [(Self, CFString)] { [(.appleLog, kCVImageBufferLogTransferFunction_AppleLog), (.appleLog2, kCVImageBufferLogTransferFunction_AppleLog2)] } }
public enum CVImageFieldDetail: _SimNamedAttachment { case temporalTopFirst, temporalBottomFirst, spatialFirstLineEarly, spatialFirstLineLate
  public static var _simNames: [(Self, CFString)] { [(.temporalTopFirst, kCVImageBufferFieldDetailTemporalTopFirst), (.temporalBottomFirst, kCVImageBufferFieldDetailTemporalBottomFirst), (.spatialFirstLineEarly, kCVImageBufferFieldDetailSpatialFirstLineEarly), (.spatialFirstLineLate, kCVImageBufferFieldDetailSpatialFirstLineLate)] } }
/// Which color lies in the first two pixels of the first two rows of a sensor
public enum CVSenselArrayPattern: CVAttachmentValueRepresentable, Hashable, Sendable { case bayerRGGB, bayerGRBG, bayerGBRG, bayerBGGR
  private static var all: [Self] { [.bayerRGGB, .bayerGRBG, .bayerGBRG, .bayerBGGR] }
  public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Self? { Int.makeFromRawAttachmentValue(r).flatMap { all.indices.contains($0) ? all[$0] : nil } }
  public var rawAttachmentValueRepresentation: CVAttachmentRawValue { Self.all.firstIndex(of: self)!.rawAttachmentValueRepresentation }
}
private func key(_ k: CFString) -> String { k as String }

@frozen public struct CVImageCleanAperture: CVAttachmentValueRepresentable, Hashable, Sendable {
  public var width: Float, height: Float, horizontalOffset: Float, verticalOffset: Float
  public init(width: Float, height: Float, horizontalOffset: Float, verticalOffset: Float) { (self.width, self.height, self.horizontalOffset, self.verticalOffset) = (width, height, horizontalOffset, verticalOffset) }
  public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Self? {
    guard let w: Float = r[key(kCVImageBufferCleanApertureWidthKey)], let h: Float = r[key(kCVImageBufferCleanApertureHeightKey)] else { return nil }
    return .init(width: w, height: h, horizontalOffset: r[key(kCVImageBufferCleanApertureHorizontalOffsetKey)] ?? 0, verticalOffset: r[key(kCVImageBufferCleanApertureVerticalOffsetKey)] ?? 0)
  }
  public var rawAttachmentValueRepresentation: CVAttachmentRawValue { [key(kCVImageBufferCleanApertureWidthKey): width, key(kCVImageBufferCleanApertureHeightKey): height, key(kCVImageBufferCleanApertureHorizontalOffsetKey): horizontalOffset, key(kCVImageBufferCleanApertureVerticalOffsetKey): verticalOffset] }
}
@frozen public struct CVImagePixelAspectRatio: CVAttachmentValueRepresentable, Hashable, Sendable {
  public var horizontalSpacing: Float, verticalSpacing: Float
  public init(horizontalSpacing: Float, verticalSpacing: Float) { self.horizontalSpacing = horizontalSpacing; self.verticalSpacing = verticalSpacing }
  public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Self? { guard let h: Float = r[key(kCVImageBufferPixelAspectRatioHorizontalSpacingKey)], let v: Float = r[key(kCVImageBufferPixelAspectRatioVerticalSpacingKey)] else { return nil }; return .init(horizontalSpacing: h, verticalSpacing: v) }
  public var rawAttachmentValueRepresentation: CVAttachmentRawValue { [key(kCVImageBufferPixelAspectRatioHorizontalSpacingKey): horizontalSpacing, key(kCVImageBufferPixelAspectRatioVerticalSpacingKey): verticalSpacing] }
}
public struct CVImageDisplayMaskRectangle: CVAttachmentValueRepresentable, Hashable, Sendable {
  public var left: UInt16, top: UInt16, width: UInt16, height: UInt16, referenceRasterWidth: UInt16, referenceRasterHeight: UInt16
  public init(left: UInt16, top: UInt16, width: UInt16, height: UInt16, referenceRasterWidth: UInt16, referenceRasterHeight: UInt16) { (self.left, self.top, self.width, self.height, self.referenceRasterWidth, self.referenceRasterHeight) = (left, top, width, height, referenceRasterWidth, referenceRasterHeight) }
  public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Self? {
    guard let l: UInt16 = r[key(kCVImageBufferDisplayMaskRectangle_RectangleLeftKey)], let t: UInt16 = r[key(kCVImageBufferDisplayMaskRectangle_RectangleTopKey)], let w: UInt16 = r[key(kCVImageBufferDisplayMaskRectangle_RectangleWidthKey)], let h: UInt16 = r[key(kCVImageBufferDisplayMaskRectangle_RectangleHeightKey)] else { return nil }
    return .init(left: l, top: t, width: w, height: h, referenceRasterWidth: r[key(kCVImageBufferDisplayMaskRectangle_ReferenceRasterWidthKey)] ?? 0, referenceRasterHeight: r[key(kCVImageBufferDisplayMaskRectangle_ReferenceRasterHeightKey)] ?? 0)
  }
  public var rawAttachmentValueRepresentation: CVAttachmentRawValue { [key(kCVImageBufferDisplayMaskRectangle_RectangleLeftKey): left, key(kCVImageBufferDisplayMaskRectangle_RectangleTopKey): top, key(kCVImageBufferDisplayMaskRectangle_RectangleWidthKey): width, key(kCVImageBufferDisplayMaskRectangle_RectangleHeightKey): height, key(kCVImageBufferDisplayMaskRectangle_ReferenceRasterWidthKey): referenceRasterWidth, key(kCVImageBufferDisplayMaskRectangle_ReferenceRasterHeightKey): referenceRasterHeight] }
}
public struct CVImageStereoDisplayMaskRectangle: CVAttachmentValueRepresentable, Hashable, Sendable {
  public struct EdgePoint: Hashable, Sendable { public var x: UInt16, y: UInt16; public init(x: UInt16, y: UInt16) { self.x = x; self.y = y } }
  public var maskRectangle: CVImageDisplayMaskRectangle, leftEdgePoints: [EdgePoint], rightEdgePoints: [EdgePoint]
  public init(maskRectangle: CVImageDisplayMaskRectangle, leftEdgePoints: [EdgePoint], rightEdgePoints: [EdgePoint]) { self.maskRectangle = maskRectangle; self.leftEdgePoints = leftEdgePoints; self.rightEdgePoints = rightEdgePoints }
  public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Self? {
    func points(_ k: CFString) -> [EdgePoint] { let v: [UInt16] = r[key(k)] ?? []; return stride(from: 0, to: v.count - 1, by: 2).map { .init(x: v[$0], y: v[$0 + 1]) } }
    return CVImageDisplayMaskRectangle.makeFromRawAttachmentValue(r).map { .init(maskRectangle: $0, leftEdgePoints: points(kCVImageBufferDisplayMaskRectangle_LeftEdgePointsKey), rightEdgePoints: points(kCVImageBufferDisplayMaskRectangle_RightEdgePointsKey)) }
  }
  public var rawAttachmentValueRepresentation: CVAttachmentRawValue { var r = maskRectangle.rawAttachmentValueRepresentation; r[key(kCVImageBufferDisplayMaskRectangle_LeftEdgePointsKey)] = leftEdgePoints.flatMap { [$0.x, $0.y] }; r[key(kCVImageBufferDisplayMaskRectangle_RightEdgePointsKey)] = rightEdgePoints.flatMap { [$0.x, $0.y] }; return r }
}
/// Where the colors were sampled, which take fewer places than the brightness
public struct CVImageChromaField: CVAttachmentValueRepresentable, Hashable, Sendable {
  public enum SampleLocation: _SimNamedAttachment { case left, center, topLeft, top, bottomLeft, bottom, dv420
    public static var _simNames: [(Self, CFString)] { [(.left, kCVImageBufferChromaLocation_Left), (.center, kCVImageBufferChromaLocation_Center), (.topLeft, kCVImageBufferChromaLocation_TopLeft), (.top, kCVImageBufferChromaLocation_Top), (.bottomLeft, kCVImageBufferChromaLocation_BottomLeft), (.bottom, kCVImageBufferChromaLocation_Bottom), (.dv420, kCVImageBufferChromaLocation_DV420)] } }
  public enum ChromaSubsampling: _SimNamedAttachment { case `4:2:0`, `4:2:2`, `4:1:1`
    public static var _simNames: [(Self, CFString)] { [(.`4:2:0`, kCVImageBufferChromaSubsampling_420), (.`4:2:2`, kCVImageBufferChromaSubsampling_422), (.`4:1:1`, kCVImageBufferChromaSubsampling_411)] } }
  public enum FieldLocation: CVAttachmentValueRepresentable, Hashable, Sendable { case progressive(SampleLocation), interlaced(top: SampleLocation, bottom: SampleLocation)
    public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Self? { guard let t: SampleLocation = r[key(kCVImageBufferChromaLocationTopFieldKey)] else { return nil }; if let b: SampleLocation = r[key(kCVImageBufferChromaLocationBottomFieldKey)], b != t { return .interlaced(top: t, bottom: b) }; return .progressive(t) }
    public var rawAttachmentValueRepresentation: CVAttachmentRawValue { let (t, b) = switch self { case .progressive(let l): (l, l); case .interlaced(let t, let b): (t, b) }; return [key(kCVImageBufferChromaLocationTopFieldKey): t, key(kCVImageBufferChromaLocationBottomFieldKey): b] }
  }
  public var fieldLocation: FieldLocation, subsampling: ChromaSubsampling
  public init(fieldLocation: FieldLocation, subsampling: ChromaSubsampling) { self.fieldLocation = fieldLocation; self.subsampling = subsampling }
  public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Self? { FieldLocation.makeFromRawAttachmentValue(r).map { .init(fieldLocation: $0, subsampling: r[key(kCVImageBufferChromaSubsamplingKey)] ?? .`4:2:0`) } }
  public var rawAttachmentValueRepresentation: CVAttachmentRawValue { var r = fieldLocation.rawAttachmentValueRepresentation; r[key(kCVImageBufferChromaSubsamplingKey)] = subsampling; return r }
}
public struct CVSenselSitingOffsets: CVAttachmentValueRepresentable, Hashable, Sendable {
  public struct Offset: Hashable, Sendable { public var horizontal: Float32, vertical: Float32; public init(horizontal: Float32, vertical: Float32) { self.horizontal = horizontal; self.vertical = vertical }; public static let zero = Offset(horizontal: 0, vertical: 0) }
  public var red: Offset, green: Offset, blue: Offset, alpha: Offset
  public init(red: Offset, green: Offset, blue: Offset, alpha: Offset) { self.red = red; self.green = green; self.blue = blue; self.alpha = alpha }
  public static let zero = Self(red: .zero, green: .zero, blue: .zero, alpha: .zero)
  private static var names: [(WritableKeyPath<Self, Offset>, String)] { [(\.red, "Red"), (\.green, "Green"), (\.blue, "Blue"), (\.alpha, "Alpha")] }
  public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Self? { guard !r.parts.isEmpty else { return nil }; var o = zero; for (k, n) in names { o[keyPath: k] = .init(horizontal: r[n + "Horizontal"] ?? 0, vertical: r[n + "Vertical"] ?? 0) }; return o }
  public var rawAttachmentValueRepresentation: CVAttachmentRawValue { var r = CVAttachmentRawValue(); for (k, n) in Self.names { r[n + "Horizontal"] = self[keyPath: k].horizontal; r[n + "Vertical"] = self[keyPath: k].vertical }; return r }
}
public struct CVProResRawMetadata: CVAttachmentValueRepresentable, Sendable {
  public struct RecommendedCrop: CVAttachmentValueRepresentable, Hashable, Sendable {
    public var pixelsToDiscardAtStartOfEachRow: Float32, pixelsToDiscardAtEndOfEachRow: Float32, rowsOfPixelsToDiscardAtTop: Float32, rowsOfPixelsToDiscardAtBottom: Float32
    public init(pixelsToDiscardAtStartOfEachRow: Float32, pixelsToDiscardAtEndOfEachRow: Float32, rowsOfPixelsToDiscardAtTop: Float32, rowsOfPixelsToDiscardAtBottom: Float32) { (self.pixelsToDiscardAtStartOfEachRow, self.pixelsToDiscardAtEndOfEachRow, self.rowsOfPixelsToDiscardAtTop, self.rowsOfPixelsToDiscardAtBottom) = (pixelsToDiscardAtStartOfEachRow, pixelsToDiscardAtEndOfEachRow, rowsOfPixelsToDiscardAtTop, rowsOfPixelsToDiscardAtBottom) }
    public static let zero = Self(pixelsToDiscardAtStartOfEachRow: 0, pixelsToDiscardAtEndOfEachRow: 0, rowsOfPixelsToDiscardAtTop: 0, rowsOfPixelsToDiscardAtBottom: 0)
    public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Self? { [Float].makeFromRawAttachmentValue(r).flatMap { $0.count == 4 ? .init(pixelsToDiscardAtStartOfEachRow: $0[0], pixelsToDiscardAtEndOfEachRow: $0[1], rowsOfPixelsToDiscardAtTop: $0[2], rowsOfPixelsToDiscardAtBottom: $0[3]) : nil } }
    public var rawAttachmentValueRepresentation: CVAttachmentRawValue { [pixelsToDiscardAtStartOfEachRow, pixelsToDiscardAtEndOfEachRow, rowsOfPixelsToDiscardAtTop, rowsOfPixelsToDiscardAtBottom].rawAttachmentValueRepresentation }
  }
  public var senselSitingOffsets: CVSenselSitingOffsets, blackLevel: Int32, whiteLevel: Int32, whiteBalanceCCT: Float32?, whiteBalanceRedFactor: Float32, whiteBalanceBlueFactor: Float32, colorMatrix: InlineArray<9, Float32>, gainFactor: Float32, recommendedCrop: RecommendedCrop, extensions: Data?
  public init(senselSitingOffsets: CVSenselSitingOffsets = .zero, blackLevel: Int32, whiteLevel: Int32, whiteBalanceCCT: Float32? = nil, whiteBalanceRedFactor: Float32, whiteBalanceBlueFactor: Float32, colorMatrix: InlineArray<9, Float32>, gainFactor: Float32, recommendedCrop: RecommendedCrop = .zero, extensions: Data? = nil) {
    (self.senselSitingOffsets, self.blackLevel, self.whiteLevel, self.whiteBalanceCCT, self.whiteBalanceRedFactor, self.whiteBalanceBlueFactor, self.colorMatrix, self.gainFactor, self.recommendedCrop, self.extensions) = (senselSitingOffsets, blackLevel, whiteLevel, whiteBalanceCCT, whiteBalanceRedFactor, whiteBalanceBlueFactor, colorMatrix, gainFactor, recommendedCrop, extensions)
  }
  public static func makeFromRawAttachmentValue(_ r: CVAttachmentRawValue) -> Self? {
    guard let black: Int32 = r["BlackLevel"], let white: Int32 = r["WhiteLevel"], let red: Float = r["WhiteBalanceRedFactor"], let blue: Float = r["WhiteBalanceBlueFactor"], let m: [Float] = r["ColorMatrix"], m.count == 9, let gain: Float = r["GainFactor"] else { return nil }
    return .init(senselSitingOffsets: r["SenselSitingOffsets"] ?? .zero, blackLevel: black, whiteLevel: white, whiteBalanceCCT: r["WhiteBalanceCCT"], whiteBalanceRedFactor: red, whiteBalanceBlueFactor: blue, colorMatrix: .init { m[$0] }, gainFactor: gain, recommendedCrop: r["RecommendedCrop"] ?? .zero, extensions: r["MetadataExtension"])
  }
  public var rawAttachmentValueRepresentation: CVAttachmentRawValue { ["SenselSitingOffsets": senselSitingOffsets, "BlackLevel": blackLevel, "WhiteLevel": whiteLevel, "WhiteBalanceCCT": whiteBalanceCCT, "WhiteBalanceRedFactor": whiteBalanceRedFactor, "WhiteBalanceBlueFactor": whiteBalanceBlueFactor, "ColorMatrix": colorMatrix.indices.map { colorMatrix[$0] }, "GainFactor": gainFactor, "RecommendedCrop": recommendedCrop, "MetadataExtension": extensions] }
}

// MARK: Keys

public struct CVAttachmentKeyDefinition<ModePreference: CVAttachmentModePreference, Value: CVAttachmentValueRepresentable>: Sendable { public let rawValue: String; public init(_ rawValue: String) { self.rawValue = rawValue } }
public struct CVAttachmentKeyDefinitionWithDefault<ModePreference: CVAttachmentModePreference, Value: CVAttachmentValueRepresentable & Equatable & Sendable>: Sendable { public let rawValue: String, defaultValue: Value; public init(_ rawValue: String, default defaultValue: Value) { self.rawValue = rawValue; self.defaultValue = defaultValue } }
/// A value that lies under several keys
public struct CVAttachmentCompositeKeyDefinition<ModePreference: CVAttachmentModePreference, Value: CVAttachmentValueRepresentable>: Sendable { public let rawValues: [String]; public init(_ rawValues: String...) { self.rawValues = rawValues } }
public protocol CVAttachmentKeyDefinitions {}
extension CVAttachmentKeyDefinitions {
  public typealias Key = CVAttachmentKeyDefinition
  public typealias KeyWithDefault = CVAttachmentKeyDefinitionWithDefault
  public typealias CompositeKey = CVAttachmentCompositeKeyDefinition
  public typealias ShouldPropagate = CVAttachmentModePreferenceShouldPropagate
  public typealias ShouldNotPropagate = CVAttachmentModePreferenceShouldNotPropagate
}
public protocol CVImageBufferAttachmentKeyDefinitions: CVAttachmentKeyDefinitions {}
extension CVImageBufferAttachmentKeyDefinitions {
  public static var alphaChannelIsOpaque: CVAttachmentKeyDefinition<ShouldPropagate, Bool> { .init(kCVImageBufferAlphaChannelIsOpaque as String) }
  public static var alphaChannelMode: CVAttachmentKeyDefinition<ShouldPropagate, CVImageAlphaChannelMode> { .init(kCVImageBufferAlphaChannelModeKey as String) }
  public static var ambientViewingEnvironment: CVAttachmentKeyDefinition<ShouldPropagate, Data> { .init(kCVImageBufferAmbientViewingEnvironmentKey as String) }
  public static var chromaField: CVAttachmentCompositeKeyDefinition<ShouldPropagate, CVImageChromaField> { .init(kCVImageBufferChromaLocationTopFieldKey as String, kCVImageBufferChromaLocationBottomFieldKey as String, kCVImageBufferChromaSubsamplingKey as String) }
  public static var cleanAperture: CVAttachmentKeyDefinition<ShouldPropagate, CVImageCleanAperture> { .init(kCVImageBufferCleanApertureKey as String) }
  public static var colorPrimaries: CVAttachmentKeyDefinition<ShouldPropagate, CVImageColorPrimaries> { .init(kCVImageBufferColorPrimariesKey as String) }
  public static var colorSpace: CVAttachmentKeyDefinition<ShouldPropagate, CGColorSpace> { .init(kCVImageBufferCGColorSpaceKey as String) }
  public static var contentLightLevelInfo: CVAttachmentKeyDefinition<ShouldPropagate, Data> { .init(kCVImageBufferContentLightLevelInfoKey as String) }
  public static var displayDimensions: CVAttachmentKeyDefinition<ShouldPropagate, CGSize> { .init(kCVImageBufferDisplayDimensionsKey as String) }
  public static var displayMaskRectangle: CVAttachmentKeyDefinition<ShouldPropagate, CVImageDisplayMaskRectangle> { .init(kCVImageBufferDisplayMaskRectangleKey as String) }
  public static var fieldDetail: CVAttachmentKeyDefinition<ShouldPropagate, CVImageFieldDetail> { .init(kCVImageBufferFieldDetailKey as String) }
  public static var gammaLevel: CVAttachmentKeyDefinition<ShouldPropagate, Double> { .init(kCVImageBufferGammaLevelKey as String) }
  public static var horizontalDisparityAdjustment: CVAttachmentKeyDefinitionWithDefault<ShouldPropagate, Int32> { .init(kCVImageBufferHorizontalDisparityAdjustmentKey as String, default: 0) }
  public static var iccProfile: CVAttachmentKeyDefinition<ShouldPropagate, Data> { .init(kCVImageBufferICCProfileKey as String) }
  public static var leftStereoDisplayMaskRectangle: CVAttachmentKeyDefinition<ShouldPropagate, CVImageStereoDisplayMaskRectangle> { .init(kCVImageBufferDisplayMaskRectangleStereoLeftKey as String) }
  public static var logTransferFunction: CVAttachmentKeyDefinition<ShouldPropagate, CVImageLogTransferFunction> { .init(kCVImageBufferLogTransferFunctionKey as String) }
  public static var masteringDisplayColorVolume: CVAttachmentKeyDefinition<ShouldPropagate, Data> { .init(kCVImageBufferMasteringDisplayColorVolumeKey as String) }
  public static var pixelAspectRatio: CVAttachmentKeyDefinition<ShouldPropagate, CVImagePixelAspectRatio> { .init(kCVImageBufferPixelAspectRatioKey as String) }
  public static var postDecodeProcessingFrameMetadata: CVAttachmentKeyDefinition<ShouldPropagate, Data> { .init("PostDecodeProcessingFrameMetadata") }
  public static var postDecodeProcessingSequenceMetadata: CVAttachmentKeyDefinition<ShouldPropagate, Data> { .init("PostDecodeProcessingSequenceMetadata") }
  public static var regionOfInterest: CVAttachmentKeyDefinition<ShouldPropagate, CGRect> { .init(kCVImageBufferRegionOfInterestKey as String) }
  public static var rightStereoDisplayMaskRectangle: CVAttachmentKeyDefinition<ShouldPropagate, CVImageStereoDisplayMaskRectangle> { .init(kCVImageBufferDisplayMaskRectangleStereoRightKey as String) }
  public static var sceneIllumination: CVAttachmentKeyDefinition<ShouldPropagate, Int> { .init(kCVImageBufferSceneIlluminationKey as String) }
  public static var transferFunction: CVAttachmentKeyDefinition<ShouldPropagate, CVImageTransferFunction> { .init(kCVImageBufferTransferFunctionKey as String) }
  public static var yCbCrMatrix: CVAttachmentKeyDefinition<ShouldPropagate, CVImageYCbCrMatrix> { .init(kCVImageBufferYCbCrMatrixKey as String) }
}
public enum CVPixelBufferAttachmentKeyDefinitions: CVImageBufferAttachmentKeyDefinitions {
  public static let proResRawMetadata = CVAttachmentCompositeKeyDefinition<ShouldPropagate, CVProResRawMetadata>("BlackLevel", "WhiteLevel", "WhiteBalanceCCT", "WhiteBalanceRedFactor", "WhiteBalanceBlueFactor", "ColorMatrix", "GainFactor", "RecommendedCrop", "SenselSitingOffsets", "MetadataExtension")
  public static let senselArrayPattern = CVAttachmentKeyDefinition<ShouldNotPropagate, CVSenselArrayPattern>(kCVPixelBufferVersatileBayerKey_BayerPattern as String)
}

// MARK: Reading and writing them

/// Values by their keys, of a buffer or on their own
protocol Holder { func value(_ k: String) -> (Any, CVAttachmentMode)?; mutating func put(_ k: String, _ v: Any?, _ m: CVAttachmentMode) }
extension Holder {
  func get<V: CVAttachmentValueRepresentable>(_ k: String) -> V? { value(k).flatMap { V.makeFromRawAttachmentValue(.init(object: $0.0)) } }
  func get<V: CVAttachmentValueRepresentable>(_ all: [String]) -> V? { var r = CVAttachmentRawValue(); for k in all { r.parts[k] = value(k)?.0 }; return r.parts.isEmpty ? nil : V.makeFromRawAttachmentValue(r) }
  mutating func set<V: CVAttachmentValueRepresentable>(_ k: String, _ v: V?, _ m: CVAttachmentMode) { put(k, v?.rawAttachmentValueRepresentation.object, m) }
  mutating func set<V: CVAttachmentValueRepresentable>(_ all: [String], _ v: V?, _ m: CVAttachmentMode) { let r = v?.rawAttachmentValueRepresentation.parts ?? [:]; for k in all { put(k, r[k], m) } }
}
@dynamicMemberLookup public struct CVAttachmentAccess<Keys: CVAttachmentKeyDefinitions>: Holder, @unchecked Sendable {
  private let buffer: CVBuffer
  init(_ b: CVBuffer) { buffer = b }
  func value(_ k: String) -> (Any, CVAttachmentMode)? { buffer.attached(k).map { ($0.value, $0.mode) } }
  func put(_ k: String, _ v: Any?, _ m: CVAttachmentMode) { buffer.set(k, v.map(boxed), m) }
  public func copy() -> CVAttachmentContainer<Keys> { var c = CVAttachmentContainer<Keys>(); for m in [CVAttachmentMode.shouldPropagate, .shouldNotPropagate] { for (k, v) in buffer.attached(m) { c.put(k, v, m) } }; return c }
  public mutating func propagate(from other: borrowing CVAttachmentAccess<Keys>) { CVBufferPropagateAttachments(other.buffer, buffer) }
  public mutating func removeAll() { buffer.clear() }
  public func update(from store: CVAttachmentContainer<Keys>) { for (k, v) in store.all { buffer.set(k, boxed(v.0), v.1) } }
  public subscript<ModePreference: CVAttachmentModePreference, Value: CVAttachmentValueRepresentable>(dynamicMember keyPath: KeyPath<Keys.Type, CVAttachmentKeyDefinition<ModePreference, Value>>) -> Value? { get { let k = Keys.self[keyPath: keyPath]; return get(k.rawValue) } set { set(Keys.self[keyPath: keyPath].rawValue, newValue, ModePreference.preferredMode) } }
  public func attachedMode<ModePreference: CVAttachmentModePreference, Value: CVAttachmentValueRepresentable>(of keyPath: KeyPath<Keys.Type, CVAttachmentKeyDefinition<ModePreference, Value>>) -> CVAttachmentMode? { value(Keys.self[keyPath: keyPath].rawValue)?.1 }
  public subscript<ModePreference: CVAttachmentModePreference, Value: CVAttachmentValueRepresentable & Equatable & Sendable>(dynamicMember keyPath: KeyPath<Keys.Type, CVAttachmentKeyDefinitionWithDefault<ModePreference, Value>>) -> Value { get { let k = Keys.self[keyPath: keyPath]; return get(k.rawValue) ?? k.defaultValue } set { set(Keys.self[keyPath: keyPath].rawValue, Optional(newValue), ModePreference.preferredMode) } }
  public func attachedMode<ModePreference: CVAttachmentModePreference, Value: CVAttachmentValueRepresentable & Equatable & Sendable>(of keyPath: KeyPath<Keys.Type, CVAttachmentKeyDefinitionWithDefault<ModePreference, Value>>) -> CVAttachmentMode? { value(Keys.self[keyPath: keyPath].rawValue)?.1 }
  public subscript<ModePreference: CVAttachmentModePreference, Value: CVAttachmentValueRepresentable>(dynamicMember keyPath: KeyPath<Keys.Type, CVAttachmentCompositeKeyDefinition<ModePreference, Value>>) -> Value? { get { let k = Keys.self[keyPath: keyPath]; return get(k.rawValues) } set { set(Keys.self[keyPath: keyPath].rawValues, newValue, ModePreference.preferredMode) } }
  public func attachedMode<ModePreference: CVAttachmentModePreference, Value: CVAttachmentValueRepresentable>(of keyPath: KeyPath<Keys.Type, CVAttachmentCompositeKeyDefinition<ModePreference, Value>>) -> CVAttachmentMode? { value(Keys.self[keyPath: keyPath].rawValues.first ?? "")?.1 }
  public subscript<Value: CVAttachmentValueRepresentable>(rawKey: String, as type: Value.Type = Value.self) -> (value: Value, mode: CVAttachmentMode)? {
    get { value(rawKey).flatMap { v in Value.makeFromRawAttachmentValue(.init(object: v.0)).map { ($0, v.1) } } }
    set { put(rawKey, newValue?.value.rawAttachmentValueRepresentation.object, newValue?.mode ?? .shouldPropagate) }
  }
}
@dynamicMemberLookup public struct CVAttachmentContainer<Keys: CVAttachmentKeyDefinitions>: Holder, @unchecked Sendable {
  var all: [String: (Any, CVAttachmentMode)] = [:]
  public init(propagated: [String: any CVAttachmentValueRepresentable] = [:], nonPropagated: [String: any CVAttachmentValueRepresentable] = [:]) { for (k, v) in propagated { all[k] = (v.rawAttachmentValueRepresentation.object, .shouldPropagate) }; for (k, v) in nonPropagated { all[k] = (v.rawAttachmentValueRepresentation.object, .shouldNotPropagate) } }
  func value(_ k: String) -> (Any, CVAttachmentMode)? { all[k] }
  mutating func put(_ k: String, _ v: Any?, _ m: CVAttachmentMode) { all[k] = v.map { ($0, m) } }
  public mutating func removeAll() { all = [:] }
  public mutating func update(from other: CVAttachmentContainer<Keys>) { all.merge(other.all) { $1 } }
  public subscript<ModePreference: CVAttachmentModePreference, Value: CVAttachmentValueRepresentable>(dynamicMember keyPath: KeyPath<Keys.Type, CVAttachmentKeyDefinition<ModePreference, Value>>) -> Value? { get { let k = Keys.self[keyPath: keyPath]; return get(k.rawValue) } set { set(Keys.self[keyPath: keyPath].rawValue, newValue, ModePreference.preferredMode) } }
  public func attachedMode<ModePreference: CVAttachmentModePreference, Value: CVAttachmentValueRepresentable>(of keyPath: KeyPath<Keys.Type, CVAttachmentKeyDefinition<ModePreference, Value>>) -> CVAttachmentMode? { value(Keys.self[keyPath: keyPath].rawValue)?.1 }
  public subscript<ModePreference: CVAttachmentModePreference, Value: CVAttachmentValueRepresentable & Equatable & Sendable>(dynamicMember keyPath: KeyPath<Keys.Type, CVAttachmentKeyDefinitionWithDefault<ModePreference, Value>>) -> Value { get { let k = Keys.self[keyPath: keyPath]; return get(k.rawValue) ?? k.defaultValue } set { set(Keys.self[keyPath: keyPath].rawValue, Optional(newValue), ModePreference.preferredMode) } }
  public func attachedMode<ModePreference: CVAttachmentModePreference, Value: CVAttachmentValueRepresentable & Equatable & Sendable>(of keyPath: KeyPath<Keys.Type, CVAttachmentKeyDefinitionWithDefault<ModePreference, Value>>) -> CVAttachmentMode? { value(Keys.self[keyPath: keyPath].rawValue)?.1 }
  public subscript<ModePreference: CVAttachmentModePreference, Value: CVAttachmentValueRepresentable>(dynamicMember keyPath: KeyPath<Keys.Type, CVAttachmentCompositeKeyDefinition<ModePreference, Value>>) -> Value? { get { let k = Keys.self[keyPath: keyPath]; return get(k.rawValues) } set { set(Keys.self[keyPath: keyPath].rawValues, newValue, ModePreference.preferredMode) } }
  public func attachedMode<ModePreference: CVAttachmentModePreference, Value: CVAttachmentValueRepresentable>(of keyPath: KeyPath<Keys.Type, CVAttachmentCompositeKeyDefinition<ModePreference, Value>>) -> CVAttachmentMode? { value(Keys.self[keyPath: keyPath].rawValues.first ?? "")?.1 }
  public subscript<Value: CVAttachmentValueRepresentable>(rawKey: String, as type: Value.Type = Value.self) -> (value: Value, mode: CVAttachmentMode)? {
    get { value(rawKey).flatMap { v in Value.makeFromRawAttachmentValue(.init(object: v.0)).map { ($0, v.1) } } }
    set { put(rawKey, newValue?.value.rawAttachmentValueRepresentation.object, newValue?.mode ?? .shouldPropagate) }
  }
}
