// Names of CoreGraphics that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreGraphics: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CoreGraphics: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension CGContext {
  public func selectFont(name: UnsafePointer<CChar>, size: CGFloat, textEncoding: CGTextEncoding) { _idle() }
  public func showText(string: UnsafePointer<CChar>, length: Int) { _idle() }
  public func showTextAtPoint(x: CGFloat, y: CGFloat, string: UnsafePointer<CChar>, length: Int) { _idle() }
  public func setFlatness(_ a: CGFloat) { _idle() }
  public func setRenderingIntent(_ a: CGColorRenderingIntent) { _idle() }
  public func addDestination(_ a: CFString, at: CGPoint) { _idle() }
  public func setDestination(_ a: CFString, for b: CGRect) { _idle() }
  public func setURL(_ a: CFURL, for b: CGRect) { _idle() }
  public func addDocumentMetadata(_ a: CFData?) { _idle() }
  public func draw(_ a: CGImage, in b: CGRect, by: CGToneMapping, options: CFDictionary? = nil) -> Bool { _idle(); return false }
  public func resetClip() { _idle() }
  public func addStructureTreeRootChild(_ a: CGPDFStructureElement) -> OSStatus { _idle(); return -4 }
  public func beginMarkedContentSequence(_ a: CGPDFTagType) -> CGPDFMarkedContentItem? { _idle(); return nil }
  public func beginNonStructuralMarkedContentSequence(_ a: CGPDFTagType) { _idle() }
  public func beginObjectReference() -> CGPDFMarkedContentItem? { _idle(); return nil }
  public func endMarkedContentSequence() { _idle() }
  public func endObjectReference() { _idle() }
  public func synchronizeAttributes() { _idle() }
}
public enum CGTextEncoding: Int32, Sendable {
  case encodingFontSpecific
  case encodingMacRoman
}
extension CGContext { public struct AuxiliaryInfo: @unchecked Sendable {
  public var maximumBitDepth: CGComponent = .unknown
  public init() {  }
  public init(maximumBitDepth: CGComponent) { self.maximumBitDepth = maximumBitDepth }
} }
extension CGImage {
  public func copy(contentAverageLightLevel: Float) -> CGImage? { _idle(); return nil }
  public func copyWithCalculatedHDRStats() -> CGImage? { _idle(); return nil }
}
extension CGBitmapInfo {
  public var pixelFormat: CGImagePixelFormatInfo { .RGB101010 }
}
extension CGPath {
  public func componentsSeparated(using: CGPathFillRule) -> [CGPath] { _idle(); return [] }
  public func intersects(_ a: CGPath, using: CGPathFillRule) -> Bool { _idle(); return false }
}
extension CGColor {
  public static var conversionTRCSize: CFString { "conversionTRCSize" as NSString }
  public static var conversionBlackPointCompensation: CFString { "conversionBlackPointCompensation" as NSString }
}
extension CGColorSpace {
  public static var displayP3_HLG: CFString { "kCGColorSpaceDisplayP3_HLG" as NSString }
  public static var displayP3_PQ_EOTF: CFString { "kCGColorSpaceDisplayP3_PQ_EOTF" as NSString }
  public static var genericLab: CFString { "kCGColorSpaceGenericLab" as NSString }
  public static var acescgLinear: CFString { "kCGColorSpaceAcescgLinear" as NSString }
  public static var rommrgb: CFString { "kCGColorSpaceRommrgb" as NSString }
  public static var itur_2020_HLG: CFString { "kCGColorSpaceItur_2020_HLG" as NSString }
  public static var itur_2020_PQ_EOTF: CFString { "kCGColorSpaceItur_2020_PQ_EOTF" as NSString }
  public static var extendedLinearITUR_2020: CFString { "kCGColorSpaceExtendedLinearITUR_2020" as NSString }
  public static var coreMedia709: CFString { "kCGColorSpaceCoreMedia709" as NSString }
  public static var displayP3_PQ: CFString { "kCGColorSpaceDisplayP3_PQ" as NSString }
  public static var extendedITUR_2020: CFString { "kCGColorSpaceExtendedITUR_2020" as NSString }
  public static var itur_2020_PQ: CFString { "kCGColorSpaceItur_2020_PQ" as NSString }
  public static var itur_2020_sRGBGamma: CFString { "kCGColorSpaceItur_2020_sRGBGamma" as NSString }
  public static var itur_2100_HLG: CFString { "kCGColorSpaceItur_2100_HLG" as NSString }
  public static var itur_2100_PQ: CFString { "kCGColorSpaceItur_2100_PQ" as NSString }
  public static var itur_709_HLG: CFString { "kCGColorSpaceItur_709_HLG" as NSString }
  public static var itur_709_PQ: CFString { "kCGColorSpaceItur_709_PQ" as NSString }
  public static var linearITUR_2020: CFString { "kCGColorSpaceLinearITUR_2020" as NSString }
  public func copyICCData() -> CFData? { _idle(); return nil }
  public func copyPropertyList() -> CFPropertyList? { _idle(); return nil }
}
extension CGFont {
  public static var variationAxisName: CFString { "variationAxisName" as NSString }
  public static var variationAxisMinValue: CFString { "variationAxisMinValue" as NSString }
  public static var variationAxisMaxValue: CFString { "variationAxisMaxValue" as NSString }
  public static var variationAxisDefaultValue: CFString { "variationAxisDefaultValue" as NSString }
  public func canCreatePostScriptSubset(_ a: CGFontPostScriptFormat) -> Bool { _idle(); return false }
}
public enum CGFontPostScriptFormat: Int32, Sendable {
  case type1
  case type3
  case type42
}
public struct CGPDFArrayRef: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: OpaquePointer
  public init(rawValue: OpaquePointer) { self.rawValue = rawValue }
  public init(_ rawValue: OpaquePointer) { self.rawValue = rawValue }
}
public struct CGPDFObjectRef: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: OpaquePointer
  public init(rawValue: OpaquePointer) { self.rawValue = rawValue }
  public init(_ rawValue: OpaquePointer) { self.rawValue = rawValue }
}
public enum CGPDFObjectType: Int32, Sendable {
  case null
  case boolean
  case integer
  case real
  case name
  case string
  case array
  case dictionary
  case stream
}
public struct CGPDFStreamRef: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: OpaquePointer
  public init(rawValue: OpaquePointer) { self.rawValue = rawValue }
  public init(_ rawValue: OpaquePointer) { self.rawValue = rawValue }
}
public enum CGPDFDataFormat: Int32, Sendable {
  case raw
  case jpegEncoded
  case JPEG2000
}
public struct CGPDFStringRef: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: OpaquePointer
  public init(rawValue: OpaquePointer) { self.rawValue = rawValue }
  public init(_ rawValue: OpaquePointer) { self.rawValue = rawValue }
}
public struct CGPDFDictionaryRef: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: OpaquePointer
  public init(rawValue: OpaquePointer) { self.rawValue = rawValue }
  public init(_ rawValue: OpaquePointer) { self.rawValue = rawValue }
}
public struct CGDataConsumerCallbacks: @unchecked Sendable {
  public init() {  }
}
public struct CGDataProviderSequentialCallbacks: @unchecked Sendable {
  public var version: UInt32 = 0
  public init() {  }
}
public struct CGDataProviderDirectCallbacks: @unchecked Sendable {
  public var version: UInt32 = 0
  public init() {  }
}
public struct CGDeviceColor: @unchecked Sendable {
  public var blue: Float = 0
  public var green: Float = 0
  public var red: Float = 0
  public init() {  }
  public init(red: Float, green: Float, blue: Float) { self.red = red; self.green = green; self.blue = blue }
}
public struct CGColorBufferFormat: @unchecked Sendable {
  public var bitmapInfo: CGBitmapInfo = []
  public var bitsPerComponent: Int = 0
  public var bitsPerPixel: Int = 0
  public var bytesPerRow: Int = 0
  public var version: UInt32 = 0
  public init() {  }
  public init(version: UInt32, bitmapInfo: CGBitmapInfo, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int) { self.version = version; self.bitmapInfo = bitmapInfo; self.bitsPerComponent = bitsPerComponent; self.bitsPerPixel = bitsPerPixel; self.bytesPerRow = bytesPerRow }
}
public struct CGColorDataFormat: @unchecked Sendable {
  public var bitmap_info: CGBitmapInfo = []
  public var bits_per_component: Int = 0
  public var bytes_per_row: Int = 0
  public var colorspace_info: Unmanaged<CFTypeRef>! = nil
  public var decode: UnsafeMutablePointer<CGFloat>! = nil
  public var intent: CGColorRenderingIntent = .defaultIntent
  public var version: UInt32 = 0
  public init() {  }
  public init(version: UInt32, colorspace_info: Unmanaged<CFTypeRef>!, bitmap_info: CGBitmapInfo, bits_per_component: Int, bytes_per_row: Int, intent: CGColorRenderingIntent, decode: UnsafeMutablePointer<CGFloat>!) { self.version = version; self.colorspace_info = colorspace_info; self.bitmap_info = bitmap_info; self.bits_per_component = bits_per_component; self.bytes_per_row = bytes_per_row; self.intent = intent; self.decode = decode }
}
public struct CGPDFAccessPermissions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let allowsCommenting = CGPDFAccessPermissions(rawValue: 1 << 0)
  public static let allowsContentAccessibility = CGPDFAccessPermissions(rawValue: 1 << 1)
  public static let allowsContentCopying = CGPDFAccessPermissions(rawValue: 1 << 2)
  public static let allowsDocumentAssembly = CGPDFAccessPermissions(rawValue: 1 << 3)
  public static let allowsDocumentChanges = CGPDFAccessPermissions(rawValue: 1 << 4)
  public static let allowsFormFieldEntry = CGPDFAccessPermissions(rawValue: 1 << 5)
  public static let allowsHighQualityPrinting = CGPDFAccessPermissions(rawValue: 1 << 6)
  public static let allowsLowQualityPrinting = CGPDFAccessPermissions(rawValue: 1 << 7)
}
public enum CGPDFTagType: Int32, Sendable {
  case TOC
  case TOCI
  case annotation
  case art
  case bibliography
  case blockQuote
  case caption
  case code
  case div
  case document
  case figure
  case form
  case formula
  case header
  case header1
  case header2
  case header3
  case header4
  case header5
  case header6
  case index
  case label
  case link
  case list
  case listBody
  case listItem
  case nonStructure
  case note
  case object
  case paragraph
  case part
  case `private`
  case quote
  case reference
  case ruby
  case rubyAnnotationText
  case rubyBaseText
  case rubyPunctuation
  case section
  case span
  case table
  case tableBody
  case tableDataCell
  case tableFooter
  case tableHeader
  case tableHeaderCell
  case tableRow
  case warichu
  case warichuPunctiation
  case warichuText
  case artifact
  public var name: UnsafePointer<CChar> { _missing() }
}
public enum CGToneMapping: UInt32, Sendable {
  case `default`
  case exrGamma
  case imageSpecificLumaScaling
  case ituRecommended
  case none
  case referenceWhiteBased
  case headroomAdaptiveGainCurve
}
public struct CGPDFTagProperty: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: CFString
  public init(rawValue: CFString) { self.rawValue = rawValue }
}
open class CGPDFMarkedContentItem: NSObject, @unchecked Sendable {
}
open class CGPDFStructureElement: NSObject, @unchecked Sendable {
  public convenience init(tagType: CGPDFTagType) { self.init() }
  open func addChild(_ a: CGPDFStructureElement) -> OSStatus { _idle(); return -4 }
  open func addMarkedContentItem(_ a: CGPDFMarkedContentItem) -> OSStatus { _idle(); return -4 }
}
extension CGPDFStructureElement { public struct Attributes: @unchecked Sendable {
  public var actualText: String? = nil
  public var alternativeText: String? = nil
  public var expansionText: String? = nil
  public var language: Locale.Language? = nil
  public var title: String? = nil
  public init(title: String? = nil, language: Locale.Language? = nil, alternativeText: String? = nil, expansionText: String? = nil, actualText: String? = nil) { self.title = title; self.language = language; self.alternativeText = alternativeText; self.expansionText = expansionText; self.actualText = actualText }
  init() {}
} }
open class CGRenderingBufferProvider: NSObject, @unchecked Sendable {
}
extension CGRenderingBufferProvider { public protocol Info {
  func lock() -> UnsafeMutableRawPointer?
  func unlock(_ a: UnsafeMutableRawPointer)
} }
extension CGRenderingBufferProvider.Info {
  public func lock() -> UnsafeMutableRawPointer? { nil }
  public func unlock(_ a: UnsafeMutableRawPointer) {  }
}
public struct CGBitmapParameters: @unchecked Sendable {
  init() {}
}
public struct CGColorModel: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let cmyk = CGColorModel(rawValue: 1 << 0)
  public static let deviceN = CGColorModel(rawValue: 1 << 1)
  public static let gray = CGColorModel(rawValue: 1 << 2)
  public static let lab = CGColorModel(rawValue: 1 << 3)
  public static let rgb = CGColorModel(rawValue: 1 << 4)
}
public struct CGContentInfo: @unchecked Sendable {
  public var contentColorModels: CGColorModel = []
  public var deepestImageComponent: CGComponent = .unknown
  public var hasTransparency: Bool = false
  public var hasWideGamut: Bool = false
  public var largestContentHeadroom: Float = 0
  public init() {  }
  public init(deepestImageComponent: CGComponent, contentColorModels: CGColorModel, hasWideGamut: Bool, hasTransparency: Bool, largestContentHeadroom: Float) { self.deepestImageComponent = deepestImageComponent; self.contentColorModels = contentColorModels; self.hasWideGamut = hasWideGamut; self.hasTransparency = hasTransparency; self.largestContentHeadroom = largestContentHeadroom }
}
public enum CGBitmapLayout: UInt32, Sendable {
  case abgr
  case alphaOnly
  case argb
  case bgra
  case bgrx
  case cmyk
  case gray
  case grayAlpha
  case rgba
  case rgbx
  case xbgr
  case xrgb
}
public enum CGComponent: UInt32, Sendable {
  case float16Bit
  case float32Bit
  case integer10Bit
  case integer16Bit
  case integer32Bit
  case integer8Bit
  case unknown
}
public enum CGContentToneMappingInfo: Sendable {
  case `default`(CGContentToneMappingInfo.DefaultOptions)
  case exrGamma(CGContentToneMappingInfo.EXRGammaOptions)
  case imageSpecificLumaScaling(CGContentToneMappingInfo.DefaultOptions)
  case ituRecommended(CGContentToneMappingInfo.ITURecommendedOptions)
  case none
  case referenceWhiteBased(CGContentToneMappingInfo.DefaultOptions)
}
extension CGContentToneMappingInfo { public struct DefaultOptions: @unchecked Sendable {
  private var _contentAverageLightLevel: CGContentToneMappingInfo.LightLevel?; public var contentAverageLightLevel: CGContentToneMappingInfo.LightLevel { get { _contentAverageLightLevel ?? _missing() } set { _contentAverageLightLevel = newValue } }
  public var preferredDynamicRange: CGContentToneMappingInfo.DynamicRange = .constrained
  public init() {  }
  public init(contentAverageLightLevel: CGContentToneMappingInfo.LightLevel, preferredDynamicRange: CGContentToneMappingInfo.DynamicRange) { self.contentAverageLightLevel = contentAverageLightLevel; self.preferredDynamicRange = preferredDynamicRange }
} }
extension CGContentToneMappingInfo { public struct EXRGammaOptions: @unchecked Sendable {
  public var defog: Float = 0
  public var exposure: Float = 0
  public var kneeHigh: Float = 0
  public var kneeLow: Float = 0
  public init() {  }
  public init(defog: Float, exposure: Float, kneeHigh: Float, kneeLow: Float) { self.defog = defog; self.exposure = exposure; self.kneeHigh = kneeHigh; self.kneeLow = kneeLow }
} }
extension CGContentToneMappingInfo { public struct ITURecommendedOptions: @unchecked Sendable {
  public var skipBoostToHDR: Bool = false
  public var use100nitsHLGOOTF: Bool = false
  public var useBT1886ForCoreVideoGamma: Bool = false
  public var useLegacyHDREcosystem: Bool = false
  public init() {  }
  public init(skipBoostToHDR: Bool, use100nitsHLGOOTF: Bool, useBT1886ForCoreVideoGamma: Bool, useLegacyHDREcosystem: Bool) { self.skipBoostToHDR = skipBoostToHDR; self.use100nitsHLGOOTF = use100nitsHLGOOTF; self.useBT1886ForCoreVideoGamma = useBT1886ForCoreVideoGamma; self.useLegacyHDREcosystem = useLegacyHDREcosystem }
} }
extension CGContentToneMappingInfo { public enum DynamicRange: Sendable {
  case constrained
  case high
  case standard
} }
extension CGContentToneMappingInfo { public enum LightLevel: Sendable {
  case nits(Int)
  case relative(Float)
} }
public enum CGImageComponentInfo: UInt32, Sendable {
  case float
  case integer
}
nonisolated(unsafe) public let kCGPDFContextAuthor: CFString = "kCGPDFContextAuthor"
nonisolated(unsafe) public let kCGPDFContextCreator: CFString = "kCGPDFContextCreator"
nonisolated(unsafe) public let kCGPDFContextTitle: CFString = "kCGPDFContextTitle"
nonisolated(unsafe) public let kCGPDFContextOwnerPassword: CFString = "kCGPDFContextOwnerPassword"
nonisolated(unsafe) public let kCGPDFContextUserPassword: CFString = "kCGPDFContextUserPassword"
nonisolated(unsafe) public let kCGPDFContextAllowsPrinting: CFString = "kCGPDFContextAllowsPrinting"
nonisolated(unsafe) public let kCGPDFContextAllowsCopying: CFString = "kCGPDFContextAllowsCopying"
nonisolated(unsafe) public let kCGPDFContextOutputIntent: CFString = "kCGPDFContextOutputIntent"
nonisolated(unsafe) public let kCGPDFContextOutputIntents: CFString = "kCGPDFContextOutputIntents"
nonisolated(unsafe) public let kCGPDFContextSubject: CFString = "kCGPDFContextSubject"
nonisolated(unsafe) public let kCGPDFContextKeywords: CFString = "kCGPDFContextKeywords"
nonisolated(unsafe) public let kCGPDFContextEncryptionKeyLength: CFString = "kCGPDFContextEncryptionKeyLength"
nonisolated(unsafe) public let kCGPDFContextMediaBox: CFString = "kCGPDFContextMediaBox"
nonisolated(unsafe) public let kCGPDFContextCropBox: CFString = "kCGPDFContextCropBox"
nonisolated(unsafe) public let kCGPDFContextBleedBox: CFString = "kCGPDFContextBleedBox"
nonisolated(unsafe) public let kCGPDFContextTrimBox: CFString = "kCGPDFContextTrimBox"
nonisolated(unsafe) public let kCGPDFContextArtBox: CFString = "kCGPDFContextArtBox"
nonisolated(unsafe) public let kCGPDFXOutputIntentSubtype: CFString = "kCGPDFXOutputIntentSubtype"
nonisolated(unsafe) public let kCGPDFXOutputConditionIdentifier: CFString = "kCGPDFXOutputConditionIdentifier"
nonisolated(unsafe) public let kCGPDFXOutputCondition: CFString = "kCGPDFXOutputCondition"
nonisolated(unsafe) public let kCGPDFXRegistryName: CFString = "kCGPDFXRegistryName"
nonisolated(unsafe) public let kCGPDFXInfo: CFString = "kCGPDFXInfo"
nonisolated(unsafe) public let kCGPDFXDestinationOutputProfile: CFString = "kCGPDFXDestinationOutputProfile"
// let kCGFontIndexMax: CGFontIndex
// let kCGFontIndexInvalid: CGFontIndex
// let kCGGlyphMax: CGFontIndex
public func CGPDFArrayGetArray(_ a: CGPDFArrayRef, _ b: Int, _ c: UnsafeMutablePointer<CGPDFArrayRef?>?) -> Bool { _idle(); return false }
public func CGPDFArrayGetCount(_ a: CGPDFArrayRef) -> Int { _idle(); return 0 }
public func CGPDFArrayGetDictionary(_ a: CGPDFArrayRef, _ b: Int, _ c: UnsafeMutablePointer<CGPDFDictionaryRef?>?) -> Bool { _idle(); return false }
public func CGPDFArrayGetName(_ a: CGPDFArrayRef, _ b: Int, _ c: UnsafeMutablePointer<UnsafePointer<CChar>?>?) -> Bool { _idle(); return false }
public func CGPDFArrayGetNull(_ a: CGPDFArrayRef, _ b: Int) -> Bool { _idle(); return false }
public func CGPDFArrayGetObject(_ a: CGPDFArrayRef, _ b: Int, _ c: UnsafeMutablePointer<CGPDFObjectRef?>?) -> Bool { _idle(); return false }
public func CGPDFArrayGetStream(_ a: CGPDFArrayRef, _ b: Int, _ c: UnsafeMutablePointer<CGPDFStreamRef?>?) -> Bool { _idle(); return false }
public func CGPDFArrayGetString(_ a: CGPDFArrayRef, _ b: Int, _ c: UnsafeMutablePointer<CGPDFStringRef?>?) -> Bool { _idle(); return false }
public func CGPDFObjectGetType(_ a: CGPDFObjectRef) -> CGPDFObjectType { _idle(); return .null }
public func CGPDFObjectGetValue(_ a: CGPDFObjectRef, _ b: CGPDFObjectType, _ c: UnsafeMutableRawPointer?) -> Bool { _idle(); return false }
public func CGPDFStreamCopyData(_ a: CGPDFStreamRef, _ b: UnsafeMutablePointer<CGPDFDataFormat>) -> CFData? { _idle(); return nil }
public func CGPDFStreamGetDictionary(_ a: CGPDFStreamRef) -> CGPDFDictionaryRef? { _idle(); return nil }
public func CGPDFStringCopyTextString(_ a: CGPDFStringRef) -> CFString? { _idle(); return nil }
public func CGPDFStringCopyDate(_ a: CGPDFStringRef) -> CFDate? { _idle(); return nil }
public func CGPDFStringGetBytePtr(_ a: CGPDFStringRef) -> UnsafePointer<UInt8>? { _idle(); return nil }
public func CGPDFStringGetLength(_ a: CGPDFStringRef) -> Int { _idle(); return 0 }
public func CGPDFDictionaryGetArray(_ a: CGPDFDictionaryRef, _ b: UnsafePointer<CChar>, _ c: UnsafeMutablePointer<CGPDFArrayRef?>?) -> Bool { _idle(); return false }
public func CGPDFDictionaryGetCount(_ a: CGPDFDictionaryRef) -> Int { _idle(); return 0 }
public func CGPDFDictionaryGetDictionary(_ a: CGPDFDictionaryRef, _ b: UnsafePointer<CChar>, _ c: UnsafeMutablePointer<CGPDFDictionaryRef?>?) -> Bool { _idle(); return false }
public func CGPDFDictionaryGetName(_ a: CGPDFDictionaryRef, _ b: UnsafePointer<CChar>, _ c: UnsafeMutablePointer<UnsafePointer<CChar>?>?) -> Bool { _idle(); return false }
public func CGPDFDictionaryGetObject(_ a: CGPDFDictionaryRef, _ b: UnsafePointer<CChar>, _ c: UnsafeMutablePointer<CGPDFObjectRef?>?) -> Bool { _idle(); return false }
public func CGPDFDictionaryGetStream(_ a: CGPDFDictionaryRef, _ b: UnsafePointer<CChar>, _ c: UnsafeMutablePointer<CGPDFStreamRef?>?) -> Bool { _idle(); return false }
public func CGPDFDictionaryGetString(_ a: CGPDFDictionaryRef, _ b: UnsafePointer<CChar>, _ c: UnsafeMutablePointer<CGPDFStringRef?>?) -> Bool { _idle(); return false }
// let kCGNullDirectDisplay: CGDirectDisplayID
// let kCGNullWindowID: CGWindowID
nonisolated(unsafe) public let kCGWindowNumber: CFString = "kCGWindowNumber"
nonisolated(unsafe) public let kCGWindowStoreType: CFString = "kCGWindowStoreType"
nonisolated(unsafe) public let kCGWindowLayer: CFString = "kCGWindowLayer"
nonisolated(unsafe) public let kCGWindowBounds: CFString = "kCGWindowBounds"
nonisolated(unsafe) public let kCGWindowSharingState: CFString = "kCGWindowSharingState"
nonisolated(unsafe) public let kCGWindowAlpha: CFString = "kCGWindowAlpha"
nonisolated(unsafe) public let kCGWindowOwnerPID: CFString = "kCGWindowOwnerPID"
nonisolated(unsafe) public let kCGWindowMemoryUsage: CFString = "kCGWindowMemoryUsage"
nonisolated(unsafe) public let kCGWindowWorkspace: CFString = "kCGWindowWorkspace"
nonisolated(unsafe) public let kCGWindowOwnerName: CFString = "kCGWindowOwnerName"
nonisolated(unsafe) public let kCGWindowName: CFString = "kCGWindowName"
nonisolated(unsafe) public let kCGWindowIsOnscreen: CFString = "kCGWindowIsOnscreen"
nonisolated(unsafe) public let kCGWindowBackingLocationVideoMemory: CFString = "kCGWindowBackingLocationVideoMemory"
nonisolated(unsafe) public let kCGDisplayShowDuplicateLowResolutionModes: CFString = "kCGDisplayShowDuplicateLowResolutionModes"
public let CG_HDR_BT_2100: Int32 = 0
nonisolated(unsafe) public let kCGColorSpaceExtendedRange: CFString = "kCGColorSpaceExtendedRange"
nonisolated(unsafe) public let kCGEXRToneMappingGammaDefog: CFString = "kCGEXRToneMappingGammaDefog"
nonisolated(unsafe) public let kCGEXRToneMappingGammaExposure: CFString = "kCGEXRToneMappingGammaExposure"
nonisolated(unsafe) public let kCGEXRToneMappingGammaKneeHigh: CFString = "kCGEXRToneMappingGammaKneeHigh"
nonisolated(unsafe) public let kCGEXRToneMappingGammaKneeLow: CFString = "kCGEXRToneMappingGammaKneeLow"
nonisolated(unsafe) public let kCGPDFContextAccessPermissions: CFString = "kCGPDFContextAccessPermissions"
nonisolated(unsafe) public let kCGPDFContextCreateLinearizedPDF: CFString = "kCGPDFContextCreateLinearizedPDF"
nonisolated(unsafe) public let kCGPDFContextCreatePDFA: CFString = "kCGPDFContextCreatePDFA"
nonisolated(unsafe) public let kCGPDFOutlineChildren: CFString = "kCGPDFOutlineChildren"
nonisolated(unsafe) public let kCGPDFOutlineDestination: CFString = "kCGPDFOutlineDestination"
nonisolated(unsafe) public let kCGPDFOutlineDestinationRect: CFString = "kCGPDFOutlineDestinationRect"
nonisolated(unsafe) public let kCGPDFOutlineTitle: CFString = "kCGPDFOutlineTitle"
nonisolated(unsafe) public let kCGSkipBoostToHDR: CFString = "kCGSkipBoostToHDR"
nonisolated(unsafe) public let kCGUse100nitsHLGOOTF: CFString = "kCGUse100nitsHLGOOTF"
nonisolated(unsafe) public let kCGUseBT1886ForCoreVideoGamma: CFString = "kCGUseBT1886ForCoreVideoGamma"
nonisolated(unsafe) public let kCGUseLegacyHDREcosystem: CFString = "kCGUseLegacyHDREcosystem"
// let kCGAssistiveTechHighWindowLevel: CGWindowLevel
// let kCGBackstopMenuLevel: CGWindowLevel
// let kCGDockWindowLevel: CGWindowLevel
// let kCGDraggingWindowLevel: CGWindowLevel
// let kCGFloatingWindowLevel: CGWindowLevel
// let kCGHelpWindowLevel: CGWindowLevel
// let kCGMainMenuWindowLevel: CGWindowLevel
// let kCGModalPanelWindowLevel: CGWindowLevel
// let kCGNormalWindowLevel: CGWindowLevel
// let kCGOverlayWindowLevel: CGWindowLevel
// let kCGPopUpMenuWindowLevel: CGWindowLevel
// let kCGScreenSaverWindowLevel: CGWindowLevel
// let kCGStatusWindowLevel: CGWindowLevel
// let kCGTornOffMenuWindowLevel: CGWindowLevel
// let kCGUtilityWindowLevel: CGWindowLevel
public func CGColorSpaceCreateLinearized(_ a: CGColorSpace) -> CGColorSpace? { _idle(); return nil }
public func CGColorSpaceCreateExtended(_ a: CGColorSpace) -> CGColorSpace? { _idle(); return nil }
public func CGColorSpaceCreateExtendedLinearized(_ a: CGColorSpace) -> CGColorSpace? { _idle(); return nil }
public func CGContextDrawConicGradient(_ a: CGContext, _ b: CGGradient?, _ c: CGPoint, _ d: CGFloat) { _idle() }
public func CGContextGetEDRTargetHeadroom(_ a: CGContext) -> Float { _idle(); return 0 }
public func CGConvertColorDataWithFormat(_ a: Int, _ b: Int, _ c: UnsafeMutableRawPointer!, _ d: CGColorDataFormat, _ e: UnsafeMutableRawPointer!, _ f: CGColorDataFormat, _ g: CFDictionary!) -> Bool { _idle(); return false }
public func CGImageCreateCopyWithContentHeadroom(_ a: Float, _ b: CGImage) -> CGImage? { _idle(); return nil }
public func CGPDFArrayApplyBlock(_ a: CGPDFArrayRef, _ b: @escaping (Int, CGPDFObjectRef, UnsafeMutableRawPointer?) -> Bool, _ c: UnsafeMutableRawPointer?) { _idle() }
public func CGPDFContextBeginTag(_ a: CGContext, _ b: CGPDFTagType, _ c: CFDictionary) { _idle() }
public func CGPDFContextEndTag(_ a: CGContext) { _idle() }
public func CGPDFContextSetIDTree(_ a: CGContext, _ b: CGPDFDictionaryRef) { _idle() }
public func CGPDFContextSetOutline(_ a: CGContext, _ b: CFDictionary?) { _idle() }
public func CGPDFContextSetPageTagStructureTree(_ a: CGContext, _ b: CFDictionary) { _idle() }
public func CGPDFContextSetParentTree(_ a: CGContext, _ b: CGPDFDictionaryRef) { _idle() }
public func CGPDFDictionaryApplyBlock(_ a: CGPDFDictionaryRef, _ b: @escaping (UnsafePointer<CChar>, CGPDFObjectRef, UnsafeMutableRawPointer?) -> Bool, _ c: UnsafeMutableRawPointer?) { _idle() }
