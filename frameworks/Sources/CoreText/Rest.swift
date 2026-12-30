// Names of CoreText that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreGraphics
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreText: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CoreText: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension CTFont {
}
extension CTFontTableOptions {
}
extension CTFontOptions {
}
open class CTFontCollection: NSObject, @unchecked Sendable {
}
open class CTMutableFontCollection: NSObject, @unchecked Sendable {
}
public struct CTFontCollectionCopyOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let standardSort = CTFontCollectionCopyOptions(rawValue: 1 << 0)
  public static let unique = CTFontCollectionCopyOptions(rawValue: 1 << 1)
}
public enum CTFontFormat: UInt32, Sendable {
  case unrecognized
  case openTypePostScript
  case openTypeTrueType
  case trueType
  case postScript
  case bitmap
}
extension CTFontSymbolicTraits {
}
public struct CTFontStylisticClass: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let classOldStyleSerifs = CTFontStylisticClass(rawValue: 1 << 0)
  public static let classTransitionalSerifs = CTFontStylisticClass(rawValue: 1 << 1)
  public static let classModernSerifs = CTFontStylisticClass(rawValue: 1 << 2)
  public static let classClarendonSerifs = CTFontStylisticClass(rawValue: 1 << 3)
  public static let classSlabSerifs = CTFontStylisticClass(rawValue: 1 << 4)
  public static let classFreeformSerifs = CTFontStylisticClass(rawValue: 1 << 5)
  public static let classSansSerif = CTFontStylisticClass(rawValue: 1 << 6)
  public static let classOrnamentals = CTFontStylisticClass(rawValue: 1 << 7)
  public static let classScripts = CTFontStylisticClass(rawValue: 1 << 8)
  public static let classSymbolic = CTFontStylisticClass(rawValue: 1 << 9)
  public static let oldStyleSerifsClass = CTFontStylisticClass(rawValue: 1 << 10)
  public static let transitionalSerifsClass = CTFontStylisticClass(rawValue: 1 << 11)
  public static let modernSerifsClass = CTFontStylisticClass(rawValue: 1 << 12)
  public static let clarendonSerifsClass = CTFontStylisticClass(rawValue: 1 << 13)
  public static let slabSerifsClass = CTFontStylisticClass(rawValue: 1 << 14)
  public static let freeformSerifsClass = CTFontStylisticClass(rawValue: 1 << 15)
  public static let sansSerifClass = CTFontStylisticClass(rawValue: 1 << 16)
  public static let ornamentalsClass = CTFontStylisticClass(rawValue: 1 << 17)
  public static let scriptsClass = CTFontStylisticClass(rawValue: 1 << 18)
  public static let symbolicClass = CTFontStylisticClass(rawValue: 1 << 19)
}
public enum CTFramePathFillRule: UInt32, Sendable {
  case evenOdd
  case windingNumber
}
public enum CTFrameProgression: UInt32, Sendable {
  case topToBottom
  case rightToLeft
  case leftToRight
}
open class CTGlyphInfo: NSObject, @unchecked Sendable {
}
public enum CTCharacterCollection: UInt16, Sendable {
  case identityMapping
  case adobeCNS1
  case adobeGB1
  case adobeJapan1
  case adobeJapan2
  case adobeKorea1
  public static var kCTIdentityMappingCharacterCollection: CTCharacterCollection { .identityMapping }
  public static var kCTAdobeCNS1CharacterCollection: CTCharacterCollection { .identityMapping }
  public static var kCTAdobeGB1CharacterCollection: CTCharacterCollection { .identityMapping }
  public static var kCTAdobeJapan1CharacterCollection: CTCharacterCollection { .identityMapping }
  public static var kCTAdobeJapan2CharacterCollection: CTCharacterCollection { .identityMapping }
  public static var kCTAdobeKorea1CharacterCollection: CTCharacterCollection { .identityMapping }
}
extension CTParagraphStyleSetting {
}
extension CTRunStatus {
}
extension CTUnderlineStyle {
}
extension CTUnderlineStyleModifiers {
}
extension CTLineBoundsOptions {
}
public struct LtagStringRange: @unchecked Sendable {
  public var length: UInt16 = 0
  public var offset: UInt16 = 0
  public init() {  }
  public init(offset: UInt16, length: UInt16) { self.offset = offset; self.length = length }
}
public struct LtagTable: @unchecked Sendable {
  public var flags: UInt32 = 0
  public var numTags: UInt32 = 0
  private var _tagRange: LtagStringRange?; public var tagRange: LtagStringRange { get { _tagRange ?? LtagStringRange() } set { _tagRange = newValue } }
  public var version: UInt32 = 0
  public init() {  }
  public init(version: UInt32, flags: UInt32, numTags: UInt32, tagRange: LtagStringRange) { self.version = version; self.flags = flags; self.numTags = numTags; self.tagRange = tagRange }
}
public struct SFNTLookupVectorHeader: @unchecked Sendable {
  public var count: UInt16 = 0
  public var firstGlyph: UInt16 = 0
  public var valueSize: UInt16 = 0
  public var values: UInt8 = 0
  public init() {  }
  public init(valueSize: UInt16, firstGlyph: UInt16, count: UInt16, values: UInt8) { self.valueSize = valueSize; self.firstGlyph = firstGlyph; self.count = count; self.values = values }
}
public enum CTFontDescriptorMatchingState: UInt32, Sendable {
  case didBegin
  case didFinish
  case willBeginQuerying
  case stalled
  case willBeginDownloading
  case downloading
  case didFinishDownloading
  case didMatch
  case didFailWithError
}
public enum CTFontManagerAutoActivationSetting: UInt32, Sendable {
  case `default`
  case disabled
  case enabled
  case promptUser
}
public enum CTRubyAlignment: UInt8, Sendable {
  case auto
  case start
  case center
  case end
  case distributeLetter
  case distributeSpace
  case lineEdge
  case invalid
}
public enum CTRubyOverhang: UInt8, Sendable {
  case auto
  case start
  case end
  case none
  case invalid
}
public enum CTRubyPosition: UInt8, Sendable {
  case before
  case after
  case interCharacter
  case inline
  case count
}
public struct AnchorPoint: @unchecked Sendable {
  public var x: Int16 = 0
  public var y: Int16 = 0
  public init() {  }
  public init(x: Int16, y: Int16) { self.x = x; self.y = y }
}
public struct FontVariation: @unchecked Sendable {
  public init() {  }
}
public struct JustPCAction: @unchecked Sendable {
  public var actionCount: UInt32 = 0
  public init() {  }
}
public struct JustPCConditionalAddAction: @unchecked Sendable {
  public var addGlyph: UInt16 = 0
  public var substGlyph: UInt16 = 0
  public init() {  }
}
public struct JustPCDecompositionAction: @unchecked Sendable {
  public var count: UInt16 = 0
  public var glyphs: UInt16 = 0
  public var order: UInt16 = 0
  public init() {  }
}
public struct JustPCDuctilityAction: @unchecked Sendable {
  public var ductilityAxis: UInt32 = 0
  public init() {  }
}
public struct JustPCGlyphRepeatAddAction: @unchecked Sendable {
  public var flags: UInt16 = 0
  public var glyph: UInt16 = 0
  public init() {  }
  public init(flags: UInt16, glyph: UInt16) { self.flags = flags; self.glyph = glyph }
}
public struct JustWidthDeltaGroup: @unchecked Sendable {
  public var count: UInt32 = 0
  public init() {  }
}
public struct KernVersion0Header: @unchecked Sendable {
  public var firstSubtable: UInt16 = 0
  public var nTables: UInt16 = 0
  public var version: UInt16 = 0
  public init() {  }
  public init(version: UInt16, nTables: UInt16, firstSubtable: UInt16) { self.version = version; self.nTables = nTables; self.firstSubtable = firstSubtable }
}
public struct KernVersion0SubtableHeader: @unchecked Sendable {
  public var length: UInt16 = 0
  public var version: UInt16 = 0
  public init() {  }
}
public struct KerxAnchorPointAction: @unchecked Sendable {
  public var currAnchorPoint: UInt16 = 0
  public var markAnchorPoint: UInt16 = 0
  public init() {  }
  public init(markAnchorPoint: UInt16, currAnchorPoint: UInt16) { self.markAnchorPoint = markAnchorPoint; self.currAnchorPoint = currAnchorPoint }
}
public struct KerxControlPointAction: @unchecked Sendable {
  public var currControlPoint: UInt16 = 0
  public var markControlPoint: UInt16 = 0
  public init() {  }
  public init(markControlPoint: UInt16, currControlPoint: UInt16) { self.markControlPoint = markControlPoint; self.currControlPoint = currControlPoint }
}
public struct KerxControlPointEntry: @unchecked Sendable {
  public var actionIndex: UInt16 = 0
  public var flags: UInt16 = 0
  public var newState: UInt16 = 0
  public init() {  }
  public init(newState: UInt16, flags: UInt16, actionIndex: UInt16) { self.newState = newState; self.flags = flags; self.actionIndex = actionIndex }
}
public struct KerxControlPointHeader: @unchecked Sendable {
  public var firstTable: UInt8 = 0
  public var flags: UInt32 = 0
  private var _header: STXHeader?; public var header: STXHeader { get { _header ?? STXHeader() } set { _header = newValue } }
  public init() {  }
  public init(header: STXHeader, flags: UInt32, firstTable: UInt8) { self.header = header; self.flags = flags; self.firstTable = firstTable }
}
public struct KerxCoordinateAction: @unchecked Sendable {
  public var currX: UInt16 = 0
  public var currY: UInt16 = 0
  public var markX: UInt16 = 0
  public var markY: UInt16 = 0
  public init() {  }
  public init(markX: UInt16, markY: UInt16, currX: UInt16, currY: UInt16) { self.markX = markX; self.markY = markY; self.currX = currX; self.currY = currY }
}
public struct KerxFormatSpecificHeader: @unchecked Sendable {
  private var _controlPoint: KerxControlPointHeader?; public var controlPoint: KerxControlPointHeader { get { _controlPoint ?? KerxControlPointHeader() } set { _controlPoint = newValue } }
  private var _indexArray: KerxIndexArrayHeader?; public var indexArray: KerxIndexArrayHeader { get { _indexArray ?? KerxIndexArrayHeader() } set { _indexArray = newValue } }
  private var _orderedList: KerxOrderedListHeader?; public var orderedList: KerxOrderedListHeader { get { _orderedList ?? KerxOrderedListHeader() } set { _orderedList = newValue } }
  private var _simpleArray: KerxSimpleArrayHeader?; public var simpleArray: KerxSimpleArrayHeader { get { _simpleArray ?? KerxSimpleArrayHeader() } set { _simpleArray = newValue } }
  private var _stateTable: KerxStateHeader?; public var stateTable: KerxStateHeader { get { _stateTable ?? KerxStateHeader() } set { _stateTable = newValue } }
  public init() {  }
  public init(controlPoint: KerxControlPointHeader) { self.controlPoint = controlPoint }
  public init(indexArray: KerxIndexArrayHeader) { self.indexArray = indexArray }
  public init(orderedList: KerxOrderedListHeader) { self.orderedList = orderedList }
  public init(simpleArray: KerxSimpleArrayHeader) { self.simpleArray = simpleArray }
  public init(stateTable: KerxStateHeader) { self.stateTable = stateTable }
}
public struct KerxIndexArrayHeader: @unchecked Sendable {
  public var columnCount: UInt16 = 0
  public var columnIndexTableOffset: UInt32 = 0
  public var flags: UInt32 = 0
  public var kerningArrayOffset: UInt32 = 0
  public var kerningVectorOffset: UInt32 = 0
  public var rowCount: UInt16 = 0
  public var rowIndexTableOffset: UInt32 = 0
  public init() {  }
  public init(flags: UInt32, rowCount: UInt16, columnCount: UInt16, rowIndexTableOffset: UInt32, columnIndexTableOffset: UInt32, kerningArrayOffset: UInt32, kerningVectorOffset: UInt32) { self.flags = flags; self.rowCount = rowCount; self.columnCount = columnCount; self.rowIndexTableOffset = rowIndexTableOffset; self.columnIndexTableOffset = columnIndexTableOffset; self.kerningArrayOffset = kerningArrayOffset; self.kerningVectorOffset = kerningVectorOffset }
}
public struct KerxKerningPair: @unchecked Sendable {
  public var left: UInt16 = 0
  public var right: UInt16 = 0
  public init() {  }
  public init(left: UInt16, right: UInt16) { self.left = left; self.right = right }
}
public struct KerxOrderedListEntry: @unchecked Sendable {
  private var _pair: KerxKerningPair?; public var pair: KerxKerningPair { get { _pair ?? KerxKerningPair() } set { _pair = newValue } }
  public init() {  }
}
public struct KerxOrderedListHeader: @unchecked Sendable {
  public var entrySelector: UInt32 = 0
  public var nPairs: UInt32 = 0
  public var rangeShift: UInt32 = 0
  public var searchRange: UInt32 = 0
  public var table: UInt32 = 0
  public init() {  }
  public init(nPairs: UInt32, searchRange: UInt32, entrySelector: UInt32, rangeShift: UInt32, table: UInt32) { self.nPairs = nPairs; self.searchRange = searchRange; self.entrySelector = entrySelector; self.rangeShift = rangeShift; self.table = table }
}
public struct KerxSimpleArrayHeader: @unchecked Sendable {
  public var firstTable: UInt32 = 0
  public var leftOffsetTable: UInt32 = 0
  public var rightOffsetTable: UInt32 = 0
  public var rowWidth: UInt32 = 0
  public init() {  }
}
public struct KerxStateEntry: @unchecked Sendable {
  public var flags: UInt16 = 0
  public var newState: UInt16 = 0
  public var valueIndex: UInt16 = 0
  public init() {  }
  public init(newState: UInt16, flags: UInt16, valueIndex: UInt16) { self.newState = newState; self.flags = flags; self.valueIndex = valueIndex }
}
public struct KerxStateHeader: @unchecked Sendable {
  public var firstTable: UInt8 = 0
  private var _header: STXHeader?; public var header: STXHeader { get { _header ?? STXHeader() } set { _header = newValue } }
  public var valueTable: UInt32 = 0
  public init() {  }
  public init(header: STXHeader, valueTable: UInt32, firstTable: UInt8) { self.header = header; self.valueTable = valueTable; self.firstTable = firstTable }
}
public struct KerxSubtableHeader: @unchecked Sendable {
  private var _fsHeader: KerxFormatSpecificHeader?; public var fsHeader: KerxFormatSpecificHeader { get { _fsHeader ?? KerxFormatSpecificHeader() } set { _fsHeader = newValue } }
  public var length: UInt32 = 0
  public var tupleCount: UInt32 = 0
  public init() {  }
}
public struct KerxTableHeader: @unchecked Sendable {
  public var firstSubtable: UInt32 = 0
  public var nTables: UInt32 = 0
  public init() {  }
}
public struct MorxChain: @unchecked Sendable {
  public var length: UInt32 = 0
  public var nFeatures: UInt32 = 0
  public var nSubtables: UInt32 = 0
  public init() {  }
}
public struct MorxContextualSubtable: @unchecked Sendable {
  private var _header: STXHeader?; public var header: STXHeader { get { _header ?? STXHeader() } set { _header = newValue } }
  public var substitutionTableOffset: UInt32 = 0
  public init() {  }
  public init(header: STXHeader, substitutionTableOffset: UInt32) { self.header = header; self.substitutionTableOffset = substitutionTableOffset }
}
public struct MorxInsertionSubtable: @unchecked Sendable {
  private var _header: STXHeader?; public var header: STXHeader { get { _header ?? STXHeader() } set { _header = newValue } }
  public var insertionGlyphTableOffset: UInt32 = 0
  public init() {  }
  public init(header: STXHeader, insertionGlyphTableOffset: UInt32) { self.header = header; self.insertionGlyphTableOffset = insertionGlyphTableOffset }
}
public struct MorxLigatureSubtable: @unchecked Sendable {
  public var componentTableOffset: UInt32 = 0
  private var _header: STXHeader?; public var header: STXHeader { get { _header ?? STXHeader() } set { _header = newValue } }
  public var ligatureActionTableOffset: UInt32 = 0
  public var ligatureTableOffset: UInt32 = 0
  public init() {  }
  public init(header: STXHeader, ligatureActionTableOffset: UInt32, componentTableOffset: UInt32, ligatureTableOffset: UInt32) { self.header = header; self.ligatureActionTableOffset = ligatureActionTableOffset; self.componentTableOffset = componentTableOffset; self.ligatureTableOffset = ligatureTableOffset }
}
public struct MorxRearrangementSubtable: @unchecked Sendable {
  private var _header: STXHeader?; public var header: STXHeader { get { _header ?? STXHeader() } set { _header = newValue } }
  public init() {  }
  public init(header: STXHeader) { self.header = header }
}
public struct MorxSpecificSubtable: @unchecked Sendable {
  private var _contextual: MorxContextualSubtable?; public var contextual: MorxContextualSubtable { get { _contextual ?? MorxContextualSubtable() } set { _contextual = newValue } }
  private var _insertion: MorxInsertionSubtable?; public var insertion: MorxInsertionSubtable { get { _insertion ?? MorxInsertionSubtable() } set { _insertion = newValue } }
  private var _ligature: MorxLigatureSubtable?; public var ligature: MorxLigatureSubtable { get { _ligature ?? MorxLigatureSubtable() } set { _ligature = newValue } }
  private var _rearrangement: MorxRearrangementSubtable?; public var rearrangement: MorxRearrangementSubtable { get { _rearrangement ?? MorxRearrangementSubtable() } set { _rearrangement = newValue } }
  public init() {  }
  public init(contextual: MorxContextualSubtable) { self.contextual = contextual }
  public init(insertion: MorxInsertionSubtable) { self.insertion = insertion }
  public init(ligature: MorxLigatureSubtable) { self.ligature = ligature }
  public init(rearrangement: MorxRearrangementSubtable) { self.rearrangement = rearrangement }
}
public struct MorxSubtable: @unchecked Sendable {
  public var coverage: UInt32 = 0
  public var length: UInt32 = 0
  private var _u: MorxSpecificSubtable?; public var u: MorxSpecificSubtable { get { _u ?? MorxSpecificSubtable() } set { _u = newValue } }
  public init() {  }
}
public struct MorxTable: @unchecked Sendable {
  private var _chains: MorxChain?; public var chains: MorxChain { get { _chains ?? MorxChain() } set { _chains = newValue } }
  public var nChains: UInt32 = 0
  public init() {  }
}
public struct OpbdSideValues: @unchecked Sendable {
  public var bottomSideShift: Int16 = 0
  public var leftSideShift: Int16 = 0
  public var rightSideShift: Int16 = 0
  public var topSideShift: Int16 = 0
  public init() {  }
  public init(leftSideShift: Int16, topSideShift: Int16, rightSideShift: Int16, bottomSideShift: Int16) { self.leftSideShift = leftSideShift; self.topSideShift = topSideShift; self.rightSideShift = rightSideShift; self.bottomSideShift = bottomSideShift }
}
public struct PropLookupSegment: @unchecked Sendable {
  public var firstGlyph: UInt16 = 0
  public var lastGlyph: UInt16 = 0
  public var value: UInt16 = 0
  public init() {  }
  public init(lastGlyph: UInt16, firstGlyph: UInt16, value: UInt16) { self.lastGlyph = lastGlyph; self.firstGlyph = firstGlyph; self.value = value }
}
public struct PropLookupSingle: @unchecked Sendable {
  public var glyph: UInt16 = 0
  public init() {  }
}
public struct ROTAGlyphEntry: @unchecked Sendable {
  public var GlyphIndexOffset: Int16 = 0
  public var HBaselineOffset: Int16 = 0
  public var VBaselineOffset: Int16 = 0
  public init() {  }
  public init(GlyphIndexOffset: Int16, HBaselineOffset: Int16, VBaselineOffset: Int16) { self.GlyphIndexOffset = GlyphIndexOffset; self.HBaselineOffset = HBaselineOffset; self.VBaselineOffset = VBaselineOffset }
}
public struct ROTAHeader: @unchecked Sendable {
  public var FirstGlyph: UInt16 = 0
  public var Flags: UInt16 = 0
  public var LastGlyph: UInt16 = 0
  public var NMasters: UInt16 = 0
  private var _lookup: SFNTLookupTable?; public var lookup: SFNTLookupTable { get { _lookup ?? SFNTLookupTable() } set { _lookup = newValue } }
  public init() {  }
}
public struct SFNTLookupArrayHeader: @unchecked Sendable {
  public init() {  }
}
public struct SFNTLookupBinarySearchHeader: @unchecked Sendable {
  public var entrySelector: UInt16 = 0
  public var nUnits: UInt16 = 0
  public var rangeShift: UInt16 = 0
  public var searchRange: UInt16 = 0
  public var unitSize: UInt16 = 0
  public init() {  }
  public init(unitSize: UInt16, nUnits: UInt16, searchRange: UInt16, entrySelector: UInt16, rangeShift: UInt16) { self.unitSize = unitSize; self.nUnits = nUnits; self.searchRange = searchRange; self.entrySelector = entrySelector; self.rangeShift = rangeShift }
}
public struct SFNTLookupFormatSpecificHeader: @unchecked Sendable {
  private var _segment: SFNTLookupSegmentHeader?; public var segment: SFNTLookupSegmentHeader { get { _segment ?? SFNTLookupSegmentHeader() } set { _segment = newValue } }
  private var _single: SFNTLookupSingleHeader?; public var single: SFNTLookupSingleHeader { get { _single ?? SFNTLookupSingleHeader() } set { _single = newValue } }
  private var _theArray: SFNTLookupArrayHeader?; public var theArray: SFNTLookupArrayHeader { get { _theArray ?? SFNTLookupArrayHeader() } set { _theArray = newValue } }
  private var _trimmedArray: SFNTLookupTrimmedArrayHeader?; public var trimmedArray: SFNTLookupTrimmedArrayHeader { get { _trimmedArray ?? SFNTLookupTrimmedArrayHeader() } set { _trimmedArray = newValue } }
  private var _vector: SFNTLookupVectorHeader?; public var vector: SFNTLookupVectorHeader { get { _vector ?? SFNTLookupVectorHeader() } set { _vector = newValue } }
  public init() {  }
  public init(segment: SFNTLookupSegmentHeader) { self.segment = segment }
  public init(single: SFNTLookupSingleHeader) { self.single = single }
  public init(theArray: SFNTLookupArrayHeader) { self.theArray = theArray }
  public init(trimmedArray: SFNTLookupTrimmedArrayHeader) { self.trimmedArray = trimmedArray }
  public init(vector: SFNTLookupVectorHeader) { self.vector = vector }
}
public struct SFNTLookupSegment: @unchecked Sendable {
  public var firstGlyph: UInt16 = 0
  public var lastGlyph: UInt16 = 0
  public var value: UInt16 = 0
  public init() {  }
  public init(lastGlyph: UInt16, firstGlyph: UInt16, value: UInt16) { self.lastGlyph = lastGlyph; self.firstGlyph = firstGlyph; self.value = value }
}
public struct SFNTLookupSegmentHeader: @unchecked Sendable {
  private var _binSearch: SFNTLookupBinarySearchHeader?; public var binSearch: SFNTLookupBinarySearchHeader { get { _binSearch ?? SFNTLookupBinarySearchHeader() } set { _binSearch = newValue } }
  private var _segments: SFNTLookupSegment?; public var segments: SFNTLookupSegment { get { _segments ?? SFNTLookupSegment() } set { _segments = newValue } }
  public init() {  }
  public init(binSearch: SFNTLookupBinarySearchHeader, segments: SFNTLookupSegment) { self.binSearch = binSearch; self.segments = segments }
}
public struct SFNTLookupSingle: @unchecked Sendable {
  public var glyph: UInt16 = 0
  public var value: UInt16 = 0
  public init() {  }
  public init(glyph: UInt16, value: UInt16) { self.glyph = glyph; self.value = value }
}
public struct SFNTLookupSingleHeader: @unchecked Sendable {
  private var _binSearch: SFNTLookupBinarySearchHeader?; public var binSearch: SFNTLookupBinarySearchHeader { get { _binSearch ?? SFNTLookupBinarySearchHeader() } set { _binSearch = newValue } }
  private var _entries: SFNTLookupSingle?; public var entries: SFNTLookupSingle { get { _entries ?? SFNTLookupSingle() } set { _entries = newValue } }
  public init() {  }
  public init(binSearch: SFNTLookupBinarySearchHeader, entries: SFNTLookupSingle) { self.binSearch = binSearch; self.entries = entries }
}
public struct SFNTLookupTable: @unchecked Sendable {
  private var _fsHeader: SFNTLookupFormatSpecificHeader?; public var fsHeader: SFNTLookupFormatSpecificHeader { get { _fsHeader ?? SFNTLookupFormatSpecificHeader() } set { _fsHeader = newValue } }
  public init() {  }
}
public struct SFNTLookupTrimmedArrayHeader: @unchecked Sendable {
  public var count: UInt16 = 0
  public var firstGlyph: UInt16 = 0
  public init() {  }
}
public struct STClassTable: @unchecked Sendable {
  public var firstGlyph: UInt16 = 0
  public var nGlyphs: UInt16 = 0
  public init() {  }
}
public struct STEntryOne: @unchecked Sendable {
  public var flags: UInt16 = 0
  public var newState: UInt16 = 0
  public var offset1: UInt16 = 0
  public init() {  }
  public init(newState: UInt16, flags: UInt16, offset1: UInt16) { self.newState = newState; self.flags = flags; self.offset1 = offset1 }
}
public struct STEntryTwo: @unchecked Sendable {
  public var flags: UInt16 = 0
  public var newState: UInt16 = 0
  public var offset1: UInt16 = 0
  public var offset2: UInt16 = 0
  public init() {  }
  public init(newState: UInt16, flags: UInt16, offset1: UInt16, offset2: UInt16) { self.newState = newState; self.flags = flags; self.offset1 = offset1; self.offset2 = offset2 }
}
public struct STEntryZero: @unchecked Sendable {
  public var flags: UInt16 = 0
  public var newState: UInt16 = 0
  public init() {  }
  public init(newState: UInt16, flags: UInt16) { self.newState = newState; self.flags = flags }
}
public struct STHeader: @unchecked Sendable {
  public var classTableOffset: UInt16 = 0
  public var entryTableOffset: UInt16 = 0
  public var filler: UInt8 = 0
  public var stateArrayOffset: UInt16 = 0
  public init() {  }
}
public struct STXEntryOne: @unchecked Sendable {
  public var flags: UInt16 = 0
  public var index1: UInt16 = 0
  public init() {  }
}
public struct STXEntryTwo: @unchecked Sendable {
  public var flags: UInt16 = 0
  public var index1: UInt16 = 0
  public var index2: UInt16 = 0
  public init() {  }
}
public struct STXEntryZero: @unchecked Sendable {
  public var flags: UInt16 = 0
  public init() {  }
}
public struct STXHeader: @unchecked Sendable {
  public var classTableOffset: UInt32 = 0
  public var entryTableOffset: UInt32 = 0
  public var nClasses: UInt32 = 0
  public var stateArrayOffset: UInt32 = 0
  public init() {  }
  public init(nClasses: UInt32, classTableOffset: UInt32, stateArrayOffset: UInt32, entryTableOffset: UInt32) { self.nClasses = nClasses; self.classTableOffset = classTableOffset; self.stateArrayOffset = stateArrayOffset; self.entryTableOffset = entryTableOffset }
}
public struct sfntCMapEncoding: @unchecked Sendable {
  public var offset: UInt32 = 0
  public var platformID: UInt16 = 0
  public var scriptID: UInt16 = 0
  public init() {  }
  public init(platformID: UInt16, scriptID: UInt16, offset: UInt32) { self.platformID = platformID; self.scriptID = scriptID; self.offset = offset }
}
public struct sfntCMapExtendedSubHeader: @unchecked Sendable {
  public var format: UInt16 = 0
  public var language: UInt32 = 0
  public var length: UInt32 = 0
  public var reserved: UInt16 = 0
  public init() {  }
  public init(format: UInt16, reserved: UInt16, length: UInt32, language: UInt32) { self.format = format; self.reserved = reserved; self.length = length; self.language = language }
}
public struct sfntCMapHeader: @unchecked Sendable {
  private var _encoding: sfntCMapEncoding?; public var encoding: sfntCMapEncoding { get { _encoding ?? sfntCMapEncoding() } set { _encoding = newValue } }
  public var numTables: UInt16 = 0
  public var version: UInt16 = 0
  public init() {  }
  public init(version: UInt16, numTables: UInt16, encoding: sfntCMapEncoding) { self.version = version; self.numTables = numTables; self.encoding = encoding }
}
public struct sfntCMapSubHeader: @unchecked Sendable {
  public var format: UInt16 = 0
  public var languageID: UInt16 = 0
  public var length: UInt16 = 0
  public init() {  }
  public init(format: UInt16, length: UInt16, languageID: UInt16) { self.format = format; self.length = length; self.languageID = languageID }
}
public struct sfntDescriptorHeader: @unchecked Sendable {
  private var _descriptor: sfntFontDescriptor?; public var descriptor: sfntFontDescriptor { get { _descriptor ?? sfntFontDescriptor() } set { _descriptor = newValue } }
  public var descriptorCount: Int32 = 0
  public init() {  }
}
public struct sfntDirectory: @unchecked Sendable {
  public var entrySelector: UInt16 = 0
  public var numOffsets: UInt16 = 0
  public var rangeShift: UInt16 = 0
  public var searchRange: UInt16 = 0
  private var _table: sfntDirectoryEntry?; public var table: sfntDirectoryEntry { get { _table ?? sfntDirectoryEntry() } set { _table = newValue } }
  public init() {  }
}
public struct sfntDirectoryEntry: @unchecked Sendable {
  public var checkSum: UInt32 = 0
  public var length: UInt32 = 0
  public var offset: UInt32 = 0
  public init() {  }
}
public struct sfntFeatureHeader: @unchecked Sendable {
  public var featureNameCount: UInt16 = 0
  public var featureSetCount: UInt16 = 0
  private var _names: sfntFeatureName?; public var names: sfntFeatureName { get { _names ?? sfntFeatureName() } set { _names = newValue } }
  public var reserved: Int32 = 0
  private var _runs: sfntFontRunFeature?; public var runs: sfntFontRunFeature { get { _runs ?? sfntFontRunFeature() } set { _runs = newValue } }
  private var _settings: sfntFontFeatureSetting?; public var settings: sfntFontFeatureSetting { get { _settings ?? sfntFontFeatureSetting() } set { _settings = newValue } }
  public var version: Int32 = 0
  public init() {  }
  public init(version: Int32, featureNameCount: UInt16, featureSetCount: UInt16, reserved: Int32, names: sfntFeatureName, settings: sfntFontFeatureSetting, runs: sfntFontRunFeature) { self.version = version; self.featureNameCount = featureNameCount; self.featureSetCount = featureSetCount; self.reserved = reserved; self.names = names; self.settings = settings; self.runs = runs }
}
public struct sfntFeatureName: @unchecked Sendable {
  public var featureFlags: UInt16 = 0
  public var featureType: UInt16 = 0
  public var nameID: Int16 = 0
  public var offsetToSettings: Int32 = 0
  public var settingCount: UInt16 = 0
  public init() {  }
  public init(featureType: UInt16, settingCount: UInt16, offsetToSettings: Int32, featureFlags: UInt16, nameID: Int16) { self.featureType = featureType; self.settingCount = settingCount; self.offsetToSettings = offsetToSettings; self.featureFlags = featureFlags; self.nameID = nameID }
}
public struct sfntFontDescriptor: @unchecked Sendable {
  public init() {  }
}
public struct sfntFontFeatureSetting: @unchecked Sendable {
  public var nameID: Int16 = 0
  public var setting: UInt16 = 0
  public init() {  }
  public init(setting: UInt16, nameID: Int16) { self.setting = setting; self.nameID = nameID }
}
public struct sfntFontRunFeature: @unchecked Sendable {
  public var featureType: UInt16 = 0
  public var setting: UInt16 = 0
  public init() {  }
  public init(featureType: UInt16, setting: UInt16) { self.featureType = featureType; self.setting = setting }
}
public struct sfntInstance: @unchecked Sendable {
  public var flags: Int16 = 0
  public var nameID: Int16 = 0
  public init() {  }
}
public struct sfntNameHeader: @unchecked Sendable {
  public var count: UInt16 = 0
  public var format: UInt16 = 0
  private var _rec: sfntNameRecord?; public var rec: sfntNameRecord { get { _rec ?? sfntNameRecord() } set { _rec = newValue } }
  public var stringOffset: UInt16 = 0
  public init() {  }
  public init(format: UInt16, count: UInt16, stringOffset: UInt16, rec: sfntNameRecord) { self.format = format; self.count = count; self.stringOffset = stringOffset; self.rec = rec }
}
public struct sfntNameRecord: @unchecked Sendable {
  public var languageID: UInt16 = 0
  public var length: UInt16 = 0
  public var nameID: UInt16 = 0
  public var offset: UInt16 = 0
  public var platformID: UInt16 = 0
  public var scriptID: UInt16 = 0
  public init() {  }
  public init(platformID: UInt16, scriptID: UInt16, languageID: UInt16, nameID: UInt16, length: UInt16, offset: UInt16) { self.platformID = platformID; self.scriptID = scriptID; self.languageID = languageID; self.nameID = nameID; self.length = length; self.offset = offset }
}
public struct sfntVariationAxis: @unchecked Sendable {
  public var flags: Int16 = 0
  public var nameID: Int16 = 0
  public init() {  }
}
public struct sfntVariationHeader: @unchecked Sendable {
  private var _axis: sfntVariationAxis?; public var axis: sfntVariationAxis { get { _axis ?? sfntVariationAxis() } set { _axis = newValue } }
  public var axisCount: UInt16 = 0
  public var axisSize: UInt16 = 0
  public var countSizePairs: UInt16 = 0
  private var _instance: sfntInstance?; public var instance: sfntInstance { get { _instance ?? sfntInstance() } set { _instance = newValue } }
  public var instanceCount: UInt16 = 0
  public var instanceSize: UInt16 = 0
  public var offsetToData: UInt16 = 0
  public init() {  }
}
public struct ALMXGlyphEntry: @unchecked Sendable {
  public var GlyphIndexOffset: Int16 = 0
  public var HorizontalAdvance: Int16 = 0
  public var VerticalAdvance: Int16 = 0
  public var XOffsetToHOrigin: Int16 = 0
  public var YOffsetToVOrigin: Int16 = 0
  public init() {  }
  public init(GlyphIndexOffset: Int16, HorizontalAdvance: Int16, XOffsetToHOrigin: Int16, VerticalAdvance: Int16, YOffsetToVOrigin: Int16) { self.GlyphIndexOffset = GlyphIndexOffset; self.HorizontalAdvance = HorizontalAdvance; self.XOffsetToHOrigin = XOffsetToHOrigin; self.VerticalAdvance = VerticalAdvance; self.YOffsetToVOrigin = YOffsetToVOrigin }
}
public struct ALMXHeader: @unchecked Sendable {
  public var FirstGlyph: UInt16 = 0
  public var Flags: UInt16 = 0
  public var LastGlyph: UInt16 = 0
  public var NMasters: UInt16 = 0
  private var _lookup: SFNTLookupTable?; public var lookup: SFNTLookupTable { get { _lookup ?? SFNTLookupTable() } set { _lookup = newValue } }
  public init() {  }
}
open class CTRubyAnnotation: NSObject, @unchecked Sendable {
}
public protocol CTAdaptiveImageProviding {
  func image(forProposedSize: CGSize, scaleFactor: CGFloat, imageOffset: UnsafeMutablePointer<CGPoint>, imageSize: UnsafeMutablePointer<CGSize>) -> CGImage?
}
extension CTAdaptiveImageProviding {
  public func image(forProposedSize: CGSize, scaleFactor: CGFloat, imageOffset: UnsafeMutablePointer<CGPoint>, imageSize: UnsafeMutablePointer<CGSize>) -> CGImage? { nil }
}
public func CTFontCopyDefaultCascadeListForLanguages(_ a: CTFont, _ b: CFArray?) -> CFArray? { _idle(); return nil }
public func CTFontCopyLocalizedName(_ a: CTFont, _ b: CFString, _ c: UnsafeMutablePointer<Unmanaged<CFString>?>?) -> CFString? { _idle(); return nil }
public func CTFontCopyCharacterSet(_ a: CTFont) -> CFCharacterSet { _missing("CTFontCopyCharacterSet") }
public func CTFontGetStringEncoding(_ a: CTFont) -> CFStringEncoding { _missing("CTFontGetStringEncoding") }
public func CTFontCopySupportedLanguages(_ a: CTFont) -> CFArray { _idle(); return NSArray() }
public func CTFontGetBoundingBox(_ a: CTFont) -> CGRect { _idle(); return .zero }
public func CTFontGetGlyphWithName(_ a: CTFont, _ b: CFString) -> CGGlyph { _missing("CTFontGetGlyphWithName") }
public func CTFontGetOpticalBoundsForGlyphs(_ a: CTFont, _ b: UnsafePointer<CGGlyph>, _ c: UnsafeMutablePointer<CGRect>?, _ d: CFIndex, _ e: CFOptionFlags) -> CGRect { _idle(); return .zero }
public func CTFontGetVerticalTranslationsForGlyphs(_ a: CTFont, _ b: UnsafePointer<CGGlyph>, _ c: UnsafeMutablePointer<CGSize>, _ d: CFIndex) { _idle() }
public func CTFontCopyVariationAxes(_ a: CTFont) -> CFArray? { _idle(); return nil }
public func CTFontCopyVariation(_ a: CTFont) -> CFDictionary? { _idle(); return nil }
public func CTFontCopyFeatures(_ a: CTFont) -> CFArray? { _idle(); return nil }
public func CTFontCopyFeatureSettings(_ a: CTFont) -> CFArray? { _idle(); return nil }
public func CTFontGetLigatureCaretPositions(_ a: CTFont, _ b: CGGlyph, _ c: UnsafeMutablePointer<CGFloat>?, _ d: CFIndex) -> CFIndex { _missing("CTFontGetLigatureCaretPositions") }
public func CTFontCopyAvailableTables(_ a: CTFont, _ b: CTFontTableOptions) -> CFArray? { _idle(); return nil }
nonisolated(unsafe) public let kCTFontCopyrightNameKey: CFString = "kCTFontCopyrightNameKey"
nonisolated(unsafe) public let kCTFontSubFamilyNameKey: CFString = "kCTFontSubFamilyNameKey"
nonisolated(unsafe) public let kCTFontUniqueNameKey: CFString = "kCTFontUniqueNameKey"
nonisolated(unsafe) public let kCTFontVersionNameKey: CFString = "kCTFontVersionNameKey"
nonisolated(unsafe) public let kCTFontTrademarkNameKey: CFString = "kCTFontTrademarkNameKey"
nonisolated(unsafe) public let kCTFontManufacturerNameKey: CFString = "kCTFontManufacturerNameKey"
nonisolated(unsafe) public let kCTFontDesignerNameKey: CFString = "kCTFontDesignerNameKey"
nonisolated(unsafe) public let kCTFontDescriptionNameKey: CFString = "kCTFontDescriptionNameKey"
nonisolated(unsafe) public let kCTFontVendorURLNameKey: CFString = "kCTFontVendorURLNameKey"
nonisolated(unsafe) public let kCTFontDesignerURLNameKey: CFString = "kCTFontDesignerURLNameKey"
nonisolated(unsafe) public let kCTFontLicenseNameKey: CFString = "kCTFontLicenseNameKey"
nonisolated(unsafe) public let kCTFontLicenseURLNameKey: CFString = "kCTFontLicenseURLNameKey"
nonisolated(unsafe) public let kCTFontSampleTextNameKey: CFString = "kCTFontSampleTextNameKey"
nonisolated(unsafe) public let kCTFontPostScriptCIDNameKey: CFString = "kCTFontPostScriptCIDNameKey"
nonisolated(unsafe) public let kCTFontVariationAxisIdentifierKey: CFString = "kCTFontVariationAxisIdentifierKey"
nonisolated(unsafe) public let kCTFontVariationAxisMinimumValueKey: CFString = "kCTFontVariationAxisMinimumValueKey"
nonisolated(unsafe) public let kCTFontVariationAxisMaximumValueKey: CFString = "kCTFontVariationAxisMaximumValueKey"
nonisolated(unsafe) public let kCTFontVariationAxisDefaultValueKey: CFString = "kCTFontVariationAxisDefaultValueKey"
nonisolated(unsafe) public let kCTFontVariationAxisNameKey: CFString = "kCTFontVariationAxisNameKey"
nonisolated(unsafe) public let kCTFontVariationAxisHiddenKey: CFString = "kCTFontVariationAxisHiddenKey"
nonisolated(unsafe) public let kCTFontFeatureTypeNameKey: CFString = "kCTFontFeatureTypeNameKey"
nonisolated(unsafe) public let kCTFontFeatureTypeExclusiveKey: CFString = "kCTFontFeatureTypeExclusiveKey"
nonisolated(unsafe) public let kCTFontFeatureTypeSelectorsKey: CFString = "kCTFontFeatureTypeSelectorsKey"
nonisolated(unsafe) public let kCTFontFeatureSelectorNameKey: CFString = "kCTFontFeatureSelectorNameKey"
nonisolated(unsafe) public let kCTFontFeatureSelectorDefaultKey: CFString = "kCTFontFeatureSelectorDefaultKey"
nonisolated(unsafe) public let kCTFontFeatureSelectorSettingKey: CFString = "kCTFontFeatureSelectorSettingKey"
nonisolated(unsafe) public let kCTFontFeatureSampleTextKey: CFString = "kCTFontFeatureSampleTextKey"
nonisolated(unsafe) public let kCTFontFeatureTooltipTextKey: CFString = "kCTFontFeatureTooltipTextKey"
public let kCTFontTableDSIG: Int = 0
public let kCTFontTableEBDT: Int = 0
public let kCTFontTableEBLC: Int = 0
public let kCTFontTableEBSC: Int = 0
public let kCTFontTableJSTF: Int = 0
public let kCTFontTableLTSH: Int = 0
public let kCTFontTablePCLT: Int = 0
public let kCTFontTableVDMX: Int = 0
public let kCTFontTableVORG: Int = 0
public let kCTFontTableZapf: Int = 0
public let kCTFontTableAcnt: Int = 0
public let kCTFontTableAvar: Int = 0
public let kCTFontTableBdat: Int = 0
public let kCTFontTableBhed: Int = 0
public let kCTFontTableBloc: Int = 0
public let kCTFontTableBsln: Int = 0
public let kCTFontTableCvar: Int = 0
public let kCTFontTableCvt: Int = 0
public let kCTFontTableFdsc: Int = 0
public let kCTFontTableFeat: Int = 0
public let kCTFontTableFmtx: Int = 0
public let kCTFontTableFpgm: Int = 0
public let kCTFontTableGasp: Int = 0
public let kCTFontTableGvar: Int = 0
public let kCTFontTableHdmx: Int = 0
public let kCTFontTableHsty: Int = 0
public let kCTFontTableJust: Int = 0
public let kCTFontTableKerx: Int = 0
public let kCTFontTableLcar: Int = 0
public let kCTFontTableMort: Int = 0
public let kCTFontTableMorx: Int = 0
public let kCTFontTableOpbd: Int = 0
public let kCTFontTablePrep: Int = 0
public let kCTFontTableProp: Int = 0
public let kCTFontTableSbit: Int = 0
public let kCTFontTableTrak: Int = 0
public let kCTFontTableVhea: Int = 0
public let kCTFontTableVmtx: Int = 0
public func CTFontCollectionCreateFromAvailableFonts(_ a: CFDictionary?) -> CTFontCollection { _idle(); return CTFontCollection() }
public func CTFontCollectionCreateWithFontDescriptors(_ a: CFArray?, _ b: CFDictionary?) -> CTFontCollection { _idle(); return CTFontCollection() }
public func CTFontCollectionCreateCopyWithFontDescriptors(_ a: CTFontCollection, _ b: CFArray?, _ c: CFDictionary?) -> CTFontCollection { _idle(); return CTFontCollection() }
public func CTFontCollectionCreateMutableCopy(_ a: CTFontCollection) -> CTMutableFontCollection { _idle(); return CTMutableFontCollection() }
public func CTFontCollectionCopyExclusionDescriptors(_ a: CTFontCollection) -> CFArray? { _idle(); return nil }
public func CTFontCollectionCopyQueryDescriptors(_ a: CTFontCollection) -> CFArray? { _idle(); return nil }
public func CTFontCollectionSetExclusionDescriptors(_ a: CTMutableFontCollection, _ b: CFArray?) { _idle() }
public func CTFontCollectionSetQueryDescriptors(_ a: CTMutableFontCollection, _ b: CFArray?) { _idle() }
public func CTFontCollectionCreateMatchingFontDescriptors(_ a: CTFontCollection) -> CFArray? { _idle(); return nil }
public func CTFontCollectionCreateMatchingFontDescriptorsWithOptions(_ a: CTFontCollection, _ b: CFDictionary?) -> CFArray? { _idle(); return nil }
public func CTFontCollectionCreateMatchingFontDescriptorsForFamily(_ a: CTFontCollection, _ b: CFString, _ c: CFDictionary?) -> CFArray? { _idle(); return nil }
public func CTFontCollectionCopyFontAttribute(_ a: CTFontCollection, _ b: CFString, _ c: CTFontCollectionCopyOptions) -> CFArray { _idle(); return NSArray() }
public func CTFontCollectionCopyFontAttributes(_ a: CTFontCollection, _ b: CFSet, _ c: CTFontCollectionCopyOptions) -> CFArray { _idle(); return NSArray() }
public func CTFontCollectionGetTypeID() -> CFTypeID { _missing("CTFontCollectionGetTypeID") }
nonisolated(unsafe) public let kCTFontCollectionRemoveDuplicatesOption: CFString = "kCTFontCollectionRemoveDuplicatesOption"
public func CTFontDescriptorCreateCopyWithFamily(_ a: CTFontDescriptor, _ b: CFString) -> CTFontDescriptor? { _idle(); return nil }
public func CTFontDescriptorCopyLocalizedAttribute(_ a: CTFontDescriptor, _ b: CFString, _ c: UnsafeMutablePointer<Unmanaged<CFString>?>?) -> CFTypeRef? { _idle(); return nil }
nonisolated(unsafe) public let kCTFontLanguagesAttribute: CFString = "kCTFontLanguagesAttribute"
nonisolated(unsafe) public let kCTFontBaselineAdjustAttribute: CFString = "kCTFontBaselineAdjustAttribute"
nonisolated(unsafe) public let kCTFontMacintoshEncodingsAttribute: CFString = "kCTFontMacintoshEncodingsAttribute"
nonisolated(unsafe) public let kCTFontFeaturesAttribute: CFString = "kCTFontFeaturesAttribute"
nonisolated(unsafe) public let kCTFontFixedAdvanceAttribute: CFString = "kCTFontFixedAdvanceAttribute"
nonisolated(unsafe) public let kCTFontOrientationAttribute: CFString = "kCTFontOrientationAttribute"
nonisolated(unsafe) public let kCTFontFormatAttribute: CFString = "kCTFontFormatAttribute"
nonisolated(unsafe) public let kCTFontRegistrationScopeAttribute: CFString = "kCTFontRegistrationScopeAttribute"
nonisolated(unsafe) public let kCTFontPriorityAttribute: CFString = "kCTFontPriorityAttribute"
nonisolated(unsafe) public let kCTFontEnabledAttribute: CFString = "kCTFontEnabledAttribute"
nonisolated(unsafe) public let kCTFontDownloadableAttribute: CFString = "kCTFontDownloadableAttribute"
nonisolated(unsafe) public let kCTFontDownloadedAttribute: CFString = "kCTFontDownloadedAttribute"
public let kCTFontPrioritySystem: Int = 0
public let kCTFontPriorityNetwork: Int = 0
public let kCTFontPriorityComputer: Int = 0
public let kCTFontPriorityUser: Int = 0
public let kCTFontPriorityDynamic: Int = 0
public let kCTFontPriorityProcess: Int = 0
public let kCTFontClassMaskShift: Int = 0
nonisolated(unsafe) public let kCTFramePathWidthAttributeName: CFString = "kCTFramePathWidthAttributeName"
nonisolated(unsafe) public let kCTFrameClippingPathsAttributeName: CFString = "kCTFrameClippingPathsAttributeName"
nonisolated(unsafe) public let kCTFramePathClippingPathAttributeName: CFString = "kCTFramePathClippingPathAttributeName"
public func CTGlyphInfoGetTypeID() -> CFTypeID { _missing("CTGlyphInfoGetTypeID") }
public func CTGlyphInfoCreateWithGlyphName(_ a: CFString, _ b: CTFont, _ c: CFString) -> CTGlyphInfo? { _idle(); return nil }
public func CTGlyphInfoCreateWithGlyph(_ a: CGGlyph, _ b: CTFont, _ c: CFString) -> CTGlyphInfo? { _idle(); return nil }
public func CTGlyphInfoCreateWithCharacterIdentifier(_ a: CGFontIndex, _ b: CTCharacterCollection, _ c: CFString) -> CTGlyphInfo? { _idle(); return nil }
public func CTGlyphInfoGetGlyphName(_ a: CTGlyphInfo) -> CFString? { _idle(); return nil }
public func CTGlyphInfoGetCharacterIdentifier(_ a: CTGlyphInfo) -> CGFontIndex { _missing("CTGlyphInfoGetCharacterIdentifier") }
public func CTGlyphInfoGetCharacterCollection(_ a: CTGlyphInfo) -> CTCharacterCollection { _idle(); return .identityMapping }
public func CTGlyphInfoGetGlyph(_ a: CTGlyphInfo) -> CGGlyph { _missing("CTGlyphInfoGetGlyph") }
public func CTRunGetBaseAdvancesAndOrigins(_ a: CTRun, _ b: CFRange, _ c: UnsafeMutablePointer<CGSize>?, _ d: UnsafeMutablePointer<CGPoint>?) { _idle() }
nonisolated(unsafe) public let kCTTabColumnTerminatorsAttributeName: CFString = "kCTTabColumnTerminatorsAttributeName"
nonisolated(unsafe) public let kCTTypesetterOptionForcedEmbeddingLevel: CFString = "kCTTypesetterOptionForcedEmbeddingLevel"
nonisolated(unsafe) public let kCTTypesetterOptionAllowUnboundedLayout: CFString = "kCTTypesetterOptionAllowUnboundedLayout"
nonisolated(unsafe) public let kCTTypesetterOptionDisableBidiProcessing: CFString = "kCTTypesetterOptionDisableBidiProcessing"
nonisolated(unsafe) public let kCTCharacterShapeAttributeName: CFString = "kCTCharacterShapeAttributeName"
nonisolated(unsafe) public let kCTVerticalFormsAttributeName: CFString = "kCTVerticalFormsAttributeName"
nonisolated(unsafe) public let kCTGlyphInfoAttributeName: CFString = "kCTGlyphInfoAttributeName"
public let ATSFONTREF_DEFINED: Int32 = 0
public let kBSLNIdeographicHighBaseline: Int = 0
nonisolated(unsafe) public let kCTAdaptiveImageProviderAttributeName: CFString = "kCTAdaptiveImageProviderAttributeName"
nonisolated(unsafe) public let kCTBaselineClassAttributeName: CFString = "kCTBaselineClassAttributeName"
nonisolated(unsafe) public let kCTBaselineClassHanging: CFString = "kCTBaselineClassHanging"
nonisolated(unsafe) public let kCTBaselineClassIdeographicCentered: CFString = "kCTBaselineClassIdeographicCentered"
nonisolated(unsafe) public let kCTBaselineClassIdeographicHigh: CFString = "kCTBaselineClassIdeographicHigh"
nonisolated(unsafe) public let kCTBaselineClassIdeographicLow: CFString = "kCTBaselineClassIdeographicLow"
nonisolated(unsafe) public let kCTBaselineClassMath: CFString = "kCTBaselineClassMath"
nonisolated(unsafe) public let kCTBaselineClassRoman: CFString = "kCTBaselineClassRoman"
nonisolated(unsafe) public let kCTBaselineInfoAttributeName: CFString = "kCTBaselineInfoAttributeName"
nonisolated(unsafe) public let kCTBaselineOriginalFont: CFString = "kCTBaselineOriginalFont"
nonisolated(unsafe) public let kCTBaselineReferenceFont: CFString = "kCTBaselineReferenceFont"
nonisolated(unsafe) public let kCTBaselineReferenceInfoAttributeName: CFString = "kCTBaselineReferenceInfoAttributeName"
nonisolated(unsafe) public let kCTFontCollectionDisallowAutoActivationOption: CFString = "kCTFontCollectionDisallowAutoActivationOption"
nonisolated(unsafe) public let kCTFontCollectionIncludeDisabledFontsOption: CFString = "kCTFontCollectionIncludeDisabledFontsOption"
nonisolated(unsafe) public let kCTFontDescriptorMatchingCurrentAssetSize: CFString = "kCTFontDescriptorMatchingCurrentAssetSize"
nonisolated(unsafe) public let kCTFontDescriptorMatchingDescriptors: CFString = "kCTFontDescriptorMatchingDescriptors"
nonisolated(unsafe) public let kCTFontDescriptorMatchingError: CFString = "kCTFontDescriptorMatchingError"
nonisolated(unsafe) public let kCTFontDescriptorMatchingPercentage: CFString = "kCTFontDescriptorMatchingPercentage"
nonisolated(unsafe) public let kCTFontDescriptorMatchingResult: CFString = "kCTFontDescriptorMatchingResult"
nonisolated(unsafe) public let kCTFontDescriptorMatchingSourceDescriptor: CFString = "kCTFontDescriptorMatchingSourceDescriptor"
nonisolated(unsafe) public let kCTFontDescriptorMatchingTotalAssetSize: CFString = "kCTFontDescriptorMatchingTotalAssetSize"
nonisolated(unsafe) public let kCTFontDescriptorMatchingTotalDownloadedSize: CFString = "kCTFontDescriptorMatchingTotalDownloadedSize"
nonisolated(unsafe) public let kCTFontManagerBundleIdentifier: CFString = "kCTFontManagerBundleIdentifier"
nonisolated(unsafe) public let kCTFontManagerErrorFontAssetNameKey: CFString = "kCTFontManagerErrorFontAssetNameKey"
nonisolated(unsafe) public let kCTFontManagerErrorFontDescriptorsKey: CFString = "kCTFontManagerErrorFontDescriptorsKey"
nonisolated(unsafe) public let kCTFontOpticalSizeAttribute: CFString = "kCTFontOpticalSizeAttribute"
nonisolated(unsafe) public let kCTFontRegistrationUserInfoAttribute: CFString = "kCTFontRegistrationUserInfoAttribute"
public let kCTFontTableAnkr: Int = 0
public let kCTFontTableLtag: Int = 0
public let kCTFontTableMATH: Int = 0
nonisolated(unsafe) public let kCTFontVariationAxesAttribute: CFString = "kCTFontVariationAxesAttribute"
nonisolated(unsafe) public let kCTHorizontalInVerticalFormsAttributeName: CFString = "kCTHorizontalInVerticalFormsAttributeName"
nonisolated(unsafe) public let kCTRubyAnnotationAttributeName: CFString = "kCTRubyAnnotationAttributeName"
nonisolated(unsafe) public let kCTRubyAnnotationScaleToFitAttributeName: CFString = "kCTRubyAnnotationScaleToFitAttributeName"
nonisolated(unsafe) public let kCTRubyAnnotationSizeFactorAttributeName: CFString = "kCTRubyAnnotationSizeFactorAttributeName"
public let kCTVersionNumber10_10: Int32 = 0
public let kCTVersionNumber10_11: Int32 = 0
public let kCTVersionNumber10_12: Int32 = 0
public let kCTVersionNumber10_13: Int32 = 0
public let kCTVersionNumber10_14: Int32 = 0
public let kCTVersionNumber10_15: Int32 = 0
public let kCTVersionNumber10_5_2: Int32 = 0
public let kCTVersionNumber10_5_3: Int32 = 0
public let kCTVersionNumber10_5_5: Int32 = 0
public let kCTVersionNumber10_5: Int32 = 0
public let kCTVersionNumber10_6: Int32 = 0
public let kCTVersionNumber10_7: Int32 = 0
public let kCTVersionNumber10_8: Int32 = 0
public let kCTVersionNumber10_9: Int32 = 0
public let kCTVersionNumber11_0: Int32 = 0
public let kCTWritingDirectionEmbedding: Int = 0
public let kCTWritingDirectionOverride: Int = 0
public let kKERXDescending: Int = 0
public let kKERXValuesAreLong: Int = 0
public let kLanguageTagType: Int = 0
public let kLTAGCurrentVersion: Int = 0
public let kMORXCoverLogicalOrder: Int = 0
public let kSTKCrossStreamReset: Int = 0
public func CTFontManagerCompareFontFamilyNames(_ a: UnsafeRawPointer, _ b: UnsafeRawPointer, _ c: UnsafeMutableRawPointer?) -> CFComparisonResult { _missing("CTFontManagerCompareFontFamilyNames") }
public func CTFontManagerCopyAvailableFontFamilyNames() -> CFArray { _idle(); return NSArray() }
public func CTFontManagerCopyAvailableFontURLs() -> CFArray { _idle(); return NSArray() }
public func CTFontManagerCopyAvailablePostScriptNames() -> CFArray { _idle(); return NSArray() }
@discardableResult public func CTFontManagerCreateFontRequestRunLoopSource(_ a: CFIndex, _ b: @escaping (CFDictionary, pid_t) -> Unmanaged<CFArray>) -> CFRunLoopSource? { _idle(); return nil }
public func CTFontManagerEnableFontDescriptors(_ a: CFArray, _ b: Bool) { _idle() }
public func CTFontManagerGetAutoActivationSetting(_ a: CFString?) -> CTFontManagerAutoActivationSetting { _idle(); return .`default` }
public func CTFontManagerGetScopeForURL(_ a: CFURL) -> CTFontManagerScope { _idle(); return .none }
public func CTFontManagerIsSupportedFont(_ a: CFURL) -> Bool { _idle(); return false }
public func CTFontManagerRegisterFontsForURLs(_ a: CFArray, _ b: CTFontManagerScope, _ c: UnsafeMutablePointer<Unmanaged<CFArray>?>?) -> Bool { _idle(); return false }
public func CTFontManagerSetAutoActivationSetting(_ a: CFString?, _ b: CTFontManagerAutoActivationSetting) { _idle() }
public func CTFontManagerUnregisterFontsForURLs(_ a: CFArray, _ b: CTFontManagerScope, _ c: UnsafeMutablePointer<Unmanaged<CFArray>?>?) -> Bool { _idle(); return false }
public func CTFontManagerCopyRegisteredFontDescriptors(_ a: CTFontManagerScope, _ b: Bool) -> CFArray { _idle(); return NSArray() }
public func CTFontManagerCreateFontDescriptorsFromData(_ a: CFData) -> CFArray { _idle(); return NSArray() }
public func CTFontManagerRegisterFontDescriptors(_ a: CFArray, _ b: CTFontManagerScope, _ c: Bool, _ d: ((CFArray, Bool) -> Bool)?) { _idle() }
public func CTFontManagerRegisterFontsWithAssetNames(_ a: CFArray, _ b: CFBundle?, _ c: CTFontManagerScope, _ d: Bool, _ e: ((CFArray, Bool) -> Bool)?) { _idle() }
public func CTFontManagerRequestFonts(_ a: CFArray, _ b: @escaping (CFArray) -> Void) { _idle() }
public func CTFontManagerUnregisterFontDescriptors(_ a: CFArray, _ b: CTFontManagerScope, _ c: ((CFArray, Bool) -> Bool)?) { _idle() }
public func CTFontManagerUnregisterFontURLs(_ a: CFArray, _ b: CTFontManagerScope, _ c: ((CFArray, Bool) -> Bool)?) { _idle() }
public func CTGetCoreTextVersion() -> UInt32 { _idle(); return 0 }
public func CTRubyAnnotationCreate(_ a: CTRubyAlignment, _ b: CTRubyOverhang, _ c: CGFloat, _ d: UnsafeMutablePointer<Unmanaged<CFString>?>) -> CTRubyAnnotation { _idle(); return CTRubyAnnotation() }
public func CTRubyAnnotationCreateCopy(_ a: CTRubyAnnotation) -> CTRubyAnnotation { _idle(); return CTRubyAnnotation() }
public func CTRubyAnnotationCreateWithAttributes(_ a: CTRubyAlignment, _ b: CTRubyOverhang, _ c: CTRubyPosition, _ d: CFString, _ e: CFDictionary) -> CTRubyAnnotation { _idle(); return CTRubyAnnotation() }
public func CTRubyAnnotationGetAlignment(_ a: CTRubyAnnotation) -> CTRubyAlignment { _idle(); return .auto }
public func CTRubyAnnotationGetOverhang(_ a: CTRubyAnnotation) -> CTRubyOverhang { _idle(); return .none }
public func CTRubyAnnotationGetSizeFactor(_ a: CTRubyAnnotation) -> CGFloat { _idle(); return 0 }
public func CTRubyAnnotationGetTextForPosition(_ a: CTRubyAnnotation, _ b: CTRubyPosition) -> CFString? { _idle(); return nil }
public func CTRubyAnnotationGetTypeID() -> CFTypeID { _missing("CTRubyAnnotationGetTypeID") }
public func CTFontCopyNameForGlyph(_ a: CTFont, _ b: CGGlyph) -> CFString? { _idle(); return nil }
public func CTFontDrawImageFromAdaptiveImageProviderAtPoint(_ a: CTFont, _ b: any CTAdaptiveImageProviding, _ c: CGPoint, _ d: CGContext) { _idle() }
public func CTFontGetTypographicBoundsForAdaptiveImageProvider(_ a: CTFont, _ b: (any CTAdaptiveImageProviding)?) -> CGRect { _idle(); return .zero }
public let cmapFontTableTag: Int = 0
public let descriptorFontTableTag: Int = 0
public let featureFontTableTag: Int = 0
public let kANKRCurrentVersion: Int = 0
public let kAbbrevSquaredLigaturesOffSelector: Int = 0
public let kAbbrevSquaredLigaturesOnSelector: Int = 0
public let kAllCapsSelector: Int = 0
public let kAllLowerCaseSelector: Int = 0
public let kAllTypeFeaturesOffSelector: Int = 0
public let kAllTypeFeaturesOnSelector: Int = 0
public let kAllTypographicFeaturesType: Int = 0
public let kAltHalfWidthTextSelector: Int = 0
public let kAltProportionalTextSelector: Int = 0
public let kAlternateHorizKanaOffSelector: Int = 0
public let kAlternateHorizKanaOnSelector: Int = 0
public let kAlternateKanaType: Int = 0
public let kAlternateVertKanaOffSelector: Int = 0
public let kAlternateVertKanaOnSelector: Int = 0
public let kAnnotationType: Int = 0
public let kAsteriskToMultiplyOffSelector: Int = 0
public let kAsteriskToMultiplyOnSelector: Int = 0
public let kBSLNCurrentVersion: Int = 0
public let kBSLNHangingBaseline: Int = 0
public let kBSLNIdeographicCenterBaseline: Int = 0
public let kBSLNIdeographicLowBaseline: Int = 0
public let kBSLNLastBaseline: Int = 0
public let kBSLNMathBaseline: Int = 0
public let kBSLNNoBaseline: Int = 0
public let kBSLNNoBaselineOverride: Int = 0
public let kBSLNRomanBaseline: Int = 0
public let kBSLNTag: Int = 0
public let kBoxAnnotationSelector: Int = 0
public let kCJKItalicRomanOffSelector: Int = 0
public let kCJKItalicRomanOnSelector: Int = 0
public let kCJKItalicRomanSelector: Int = 0
public let kCJKRomanSpacingType: Int = 0
public let kCJKSymbolAltFiveSelector: Int = 0
public let kCJKSymbolAltFourSelector: Int = 0
public let kCJKSymbolAltOneSelector: Int = 0
public let kCJKSymbolAltThreeSelector: Int = 0
public let kCJKSymbolAltTwoSelector: Int = 0
public let kCJKSymbolAlternativesType: Int = 0
public let kCJKVerticalRomanCenteredSelector: Int = 0
public let kCJKVerticalRomanHBaselineSelector: Int = 0
public let kCJKVerticalRomanPlacementType: Int = 0
public let kCTFontTableCBDT: Int = 0
public let kCTFontTableCBLC: Int = 0
public let kCTFontTableCFF2: Int = 0
public let kCTFontTableCOLR: Int = 0
public let kCTFontTableCPAL: Int = 0
public let kCTFontTableCidg: Int = 0
public let kCTFontTableFond: Int = 0
public let kCTFontTableHVAR: Int = 0
public let kCTFontTableMERG: Int = 0
public let kCTFontTableMVAR: Int = 0
public let kCTFontTableMeta: Int = 0
public let kCTFontTableSVG: Int = 0
public let kCTFontTableVVAR: Int = 0
public let kCTFontTableXref: Int = 0
public let kCanonicalCompositionOffSelector: Int = 0
public let kCanonicalCompositionOnSelector: Int = 0
public let kCaseSensitiveLayoutOffSelector: Int = 0
public let kCaseSensitiveLayoutOnSelector: Int = 0
public let kCaseSensitiveLayoutType: Int = 0
public let kCaseSensitiveSpacingOffSelector: Int = 0
public let kCaseSensitiveSpacingOnSelector: Int = 0
public let kCharacterAlternativesType: Int = 0
public let kCharacterShapeType: Int = 0
public let kCircleAnnotationSelector: Int = 0
public let kCommonLigaturesOffSelector: Int = 0
public let kCommonLigaturesOnSelector: Int = 0
public let kCompatibilityCompositionOffSelector: Int = 0
public let kCompatibilityCompositionOnSelector: Int = 0
public let kContextualAlternatesOffSelector: Int = 0
public let kContextualAlternatesOnSelector: Int = 0
public let kContextualAlternatesType: Int = 0
public let kContextualLigaturesOffSelector: Int = 0
public let kContextualLigaturesOnSelector: Int = 0
public let kContextualSwashAlternatesOffSelector: Int = 0
public let kContextualSwashAlternatesOnSelector: Int = 0
public let kCursiveConnectionType: Int = 0
public let kCursiveSelector: Int = 0
public let kDecomposeDiacriticsSelector: Int = 0
public let kDecorativeBordersSelector: Int = 0
public let kDefaultCJKRomanSelector: Int = 0
public let kDefaultLowerCaseSelector: Int = 0
public let kDefaultUpperCaseSelector: Int = 0
public let kDesignComplexityType: Int = 0
public let kDesignLevel1Selector: Int = 0
public let kDesignLevel2Selector: Int = 0
public let kDesignLevel3Selector: Int = 0
public let kDesignLevel4Selector: Int = 0
public let kDesignLevel5Selector: Int = 0
public let kDiacriticsType: Int = 0
public let kDiagonalFractionsSelector: Int = 0
public let kDiamondAnnotationSelector: Int = 0
public let kDingbatsSelector: Int = 0
public let kDiphthongLigaturesOffSelector: Int = 0
public let kDiphthongLigaturesOnSelector: Int = 0
public let kDisplayTextSelector: Int = 0
public let kEngravedTextSelector: Int = 0
public let kExpertCharactersSelector: Int = 0
public let kExponentsOffSelector: Int = 0
public let kExponentsOnSelector: Int = 0
public let kFleuronsSelector: Int = 0
public let kFontAlbanianLanguage: Int = 0
public let kFontAmharicLanguage: Int = 0
public let kFontAmharicScript: Int = 0
public let kFontArabicLanguage: Int = 0
public let kFontArabicScript: Int = 0
public let kFontArmenianLanguage: Int = 0
public let kFontArmenianScript: Int = 0
public let kFontAssameseLanguage: Int = 0
public let kFontAymaraLanguage: Int = 0
public let kFontAzerbaijanArLanguage: Int = 0
public let kFontAzerbaijaniLanguage: Int = 0
public let kFontBasqueLanguage: Int = 0
public let kFontBengaliLanguage: Int = 0
public let kFontBengaliScript: Int = 0
public let kFontBulgarianLanguage: Int = 0
public let kFontBurmeseLanguage: Int = 0
public let kFontBurmeseScript: Int = 0
public let kFontByelorussianLanguage: Int = 0
public let kFontCatalanLanguage: Int = 0
public let kFontChewaLanguage: Int = 0
public let kFontChineseScript: Int = 0
public let kFontCopyrightName: Int = 0
public let kFontCroatianLanguage: Int = 0
public let kFontCustom16BitScript: Int = 0
public let kFontCustom816BitScript: Int = 0
public let kFontCustom8BitScript: Int = 0
public let kFontCustomPlatform: Int = 0
public let kFontCyrillicScript: Int = 0
public let kFontCzechLanguage: Int = 0
public let kFontDanishLanguage: Int = 0
public let kFontDescriptionName: Int = 0
public let kFontDesignerName: Int = 0
public let kFontDesignerURLName: Int = 0
public let kFontDevanagariScript: Int = 0
public let kFontDutchLanguage: Int = 0
public let kFontDzongkhaLanguage: Int = 0
public let kFontEastEuropeanRomanScript: Int = 0
public let kFontEnglishLanguage: Int = 0
public let kFontEsperantoLanguage: Int = 0
public let kFontEstonianLanguage: Int = 0
public let kFontEthiopicScript: Int = 0
public let kFontExtendedArabicScript: Int = 0
public let kFontFaeroeseLanguage: Int = 0
public let kFontFamilyName: Int = 0
public let kFontFarsiLanguage: Int = 0
public let kFontFinnishLanguage: Int = 0
public let kFontFlemishLanguage: Int = 0
public let kFontFrenchLanguage: Int = 0
public let kFontFullName: Int = 0
public let kFontGallaLanguage: Int = 0
public let kFontGeezScript: Int = 0
public let kFontGeorgianLanguage: Int = 0
public let kFontGeorgianScript: Int = 0
public let kFontGermanLanguage: Int = 0
public let kFontGreekLanguage: Int = 0
public let kFontGreekScript: Int = 0
public let kFontGuaraniLanguage: Int = 0
public let kFontGujaratiLanguage: Int = 0
public let kFontGujaratiScript: Int = 0
public let kFontGurmukhiScript: Int = 0
public let kFontHebrewLanguage: Int = 0
public let kFontHebrewScript: Int = 0
public let kFontHindiLanguage: Int = 0
public let kFontHungarianLanguage: Int = 0
public let kFontISO10646_1993Semantics: Int = 0
public let kFontIcelandicLanguage: Int = 0
public let kFontIndonesianLanguage: Int = 0
public let kFontIrishLanguage: Int = 0
public let kFontItalianLanguage: Int = 0
public let kFontJapaneseLanguage: Int = 0
public let kFontJapaneseScript: Int = 0
public let kFontJavaneseRomLanguage: Int = 0
public let kFontKannadaLanguage: Int = 0
public let kFontKannadaScript: Int = 0
public let kFontKashmiriLanguage: Int = 0
public let kFontKazakhLanguage: Int = 0
public let kFontKhmerLanguage: Int = 0
public let kFontKhmerScript: Int = 0
public let kFontKirghizLanguage: Int = 0
public let kFontKoreanLanguage: Int = 0
public let kFontKoreanScript: Int = 0
public let kFontKurdishLanguage: Int = 0
public let kFontLaoLanguage: Int = 0
public let kFontLaotianScript: Int = 0
public let kFontLappishLanguage: Int = 0
public let kFontLastReservedName: Int = 0
public let kFontLatinLanguage: Int = 0
public let kFontLatvianLanguage: Int = 0
public let kFontLettishLanguage: Int = 0
public let kFontLicenseDescriptionName: Int = 0
public let kFontLicenseInfoURLName: Int = 0
public let kFontLithuanianLanguage: Int = 0
public let kFontMacCompatibleFullName: Int = 0
public let kFontMacedonianLanguage: Int = 0
public let kFontMacintoshPlatform: Int = 0
public let kFontMalagasyLanguage: Int = 0
public let kFontMalayArabicLanguage: Int = 0
public let kFontMalayRomanLanguage: Int = 0
public let kFontMalayalamLanguage: Int = 0
public let kFontMalayalamScript: Int = 0
public let kFontMalteseLanguage: Int = 0
public let kFontManufacturerName: Int = 0
public let kFontMarathiLanguage: Int = 0
public let kFontMicrosoftPlatform: Int = 0
public let kFontMicrosoftStandardScript: Int = 0
public let kFontMicrosoftSymbolScript: Int = 0
public let kFontMicrosoftUCS4Script: Int = 0
public let kFontMoldavianLanguage: Int = 0
public let kFontMongolianCyrLanguage: Int = 0
public let kFontMongolianLanguage: Int = 0
public let kFontMongolianScript: Int = 0
public let kFontNepaliLanguage: Int = 0
public let kFontNoLanguageCode: UInt32 = 0
public let kFontNoNameCode: UInt32 = 0
public let kFontNoPlatformCode: UInt32 = 0
public let kFontNoScriptCode: UInt32 = 0
public let kFontNorwegianLanguage: Int = 0
public let kFontOriyaLanguage: Int = 0
public let kFontOriyaScript: Int = 0
public let kFontOromoLanguage: Int = 0
public let kFontPashtoLanguage: Int = 0
public let kFontPersianLanguage: Int = 0
public let kFontPolishLanguage: Int = 0
public let kFontPortugueseLanguage: Int = 0
public let kFontPostScriptCIDName: Int = 0
public let kFontPostscriptName: Int = 0
public let kFontPreferredFamilyName: Int = 0
public let kFontPreferredSubfamilyName: Int = 0
public let kFontPunjabiLanguage: Int = 0
public let kFontQuechuaLanguage: Int = 0
public let kFontRSymbolScript: Int = 0
public let kFontReservedPlatform: Int = 0
public let kFontRomanScript: Int = 0
public let kFontRomanianLanguage: Int = 0
public let kFontRuandaLanguage: Int = 0
public let kFontRundiLanguage: Int = 0
public let kFontRussian: Int = 0
public let kFontRussianLanguage: Int = 0
public let kFontSaamiskLanguage: Int = 0
public let kFontSampleTextName: Int = 0
public let kFontSanskritLanguage: Int = 0
public let kFontSerbianLanguage: Int = 0
public let kFontSimpChineseLanguage: Int = 0
public let kFontSimpleChineseScript: Int = 0
public let kFontSindhiLanguage: Int = 0
public let kFontSindhiScript: Int = 0
public let kFontSinhaleseLanguage: Int = 0
public let kFontSinhaleseScript: Int = 0
public let kFontSlavicScript: Int = 0
public let kFontSlovakLanguage: Int = 0
public let kFontSlovenianLanguage: Int = 0
public let kFontSomaliLanguage: Int = 0
public let kFontSpanishLanguage: Int = 0
public let kFontStyleName: Int = 0
public let kFontSundaneseRomLanguage: Int = 0
public let kFontSwahiliLanguage: Int = 0
public let kFontSwedishLanguage: Int = 0
public let kFontTagalogLanguage: Int = 0
public let kFontTajikiLanguage: Int = 0
public let kFontTamilLanguage: Int = 0
public let kFontTamilScript: Int = 0
public let kFontTatarLanguage: Int = 0
public let kFontTeluguLanguage: Int = 0
public let kFontTeluguScript: Int = 0
public let kFontThaiLanguage: Int = 0
public let kFontThaiScript: Int = 0
public let kFontTibetanLanguage: Int = 0
public let kFontTibetanScript: Int = 0
public let kFontTigrinyaLanguage: Int = 0
public let kFontTradChineseLanguage: Int = 0
public let kFontTrademarkName: Int = 0
public let kFontTraditionalChineseScript: Int = 0
public let kFontTurkishLanguage: Int = 0
public let kFontTurkmenLanguage: Int = 0
public let kFontUighurLanguage: Int = 0
public let kFontUkrainianLanguage: Int = 0
public let kFontUnicodeDefaultSemantics: Int = 0
public let kFontUnicodePlatform: Int = 0
public let kFontUnicodeV1_1Semantics: Int = 0
public let kFontUnicodeV2_0BMPOnlySemantics: Int = 0
public let kFontUnicodeV2_0FullCoverageSemantics: Int = 0
public let kFontUnicodeV4_0VariationSequenceSemantics: Int = 0
public let kFontUnicode_FullRepertoire: Int = 0
public let kFontUninterpretedScript: Int = 0
public let kFontUniqueName: Int = 0
public let kFontUrduLanguage: Int = 0
public let kFontUzbekLanguage: Int = 0
public let kFontVendorURLName: Int = 0
public let kFontVersionName: Int = 0
public let kFontVietnameseLanguage: Int = 0
public let kFontVietnameseScript: Int = 0
public let kFontWelshLanguage: Int = 0
public let kFontYiddishLanguage: Int = 0
public let kFormInterrobangOffSelector: Int = 0
public let kFormInterrobangOnSelector: Int = 0
public let kFractionsType: Int = 0
public let kFullWidthCJKRomanSelector: Int = 0
public let kFullWidthIdeographsSelector: Int = 0
public let kFullWidthKanaSelector: Int = 0
public let kHalfWidthCJKRomanSelector: Int = 0
public let kHalfWidthIdeographsSelector: Int = 0
public let kHalfWidthTextSelector: Int = 0
public let kHanjaToHangulAltOneSelector: Int = 0
public let kHanjaToHangulAltThreeSelector: Int = 0
public let kHanjaToHangulAltTwoSelector: Int = 0
public let kHanjaToHangulSelector: Int = 0
public let kHideDiacriticsSelector: Int = 0
public let kHiraganaToKatakanaSelector: Int = 0
public let kHistoricalLigaturesOffSelector: Int = 0
public let kHistoricalLigaturesOnSelector: Int = 0
public let kHojoCharactersSelector: Int = 0
public let kHyphenToEnDashOffSelector: Int = 0
public let kHyphenToEnDashOnSelector: Int = 0
public let kHyphenToMinusOffSelector: Int = 0
public let kHyphenToMinusOnSelector: Int = 0
public let kHyphensToEmDashOffSelector: Int = 0
public let kHyphensToEmDashOnSelector: Int = 0
public let kIdeographicAltFiveSelector: Int = 0
public let kIdeographicAltFourSelector: Int = 0
public let kIdeographicAltOneSelector: Int = 0
public let kIdeographicAltThreeSelector: Int = 0
public let kIdeographicAltTwoSelector: Int = 0
public let kIdeographicAlternativesType: Int = 0
public let kIdeographicSpacingType: Int = 0
public let kIlluminatedCapsSelector: Int = 0
public let kInequalityLigaturesOffSelector: Int = 0
public let kInequalityLigaturesOnSelector: Int = 0
public let kInferiorsSelector: Int = 0
public let kInitialCapsAndSmallCapsSelector: Int = 0
public let kInitialCapsSelector: Int = 0
public let kInternationalSymbolsSelector: Int = 0
public let kInvertedBoxAnnotationSelector: Int = 0
public let kInvertedCircleAnnotationSelector: Int = 0
public let kInvertedRoundedBoxAnnotationSelector: Int = 0
public let kItalicCJKRomanType: Int = 0
public let kJIS1978CharactersSelector: Int = 0
public let kJIS1983CharactersSelector: Int = 0
public let kJIS1990CharactersSelector: Int = 0
public let kJIS2004CharactersSelector: Int = 0
public let kJUSTCurrentVersion: Int = 0
public let kJUSTKashidaPriority: Int = 0
public let kJUSTLetterPriority: Int = 0
public let kJUSTNullPriority: Int = 0
public let kJUSTOverrideLimits: Int = 0
public let kJUSTOverridePriority: Int = 0
public let kJUSTOverrideUnlimited: Int = 0
public let kJUSTPriorityCount: Int = 0
public let kJUSTPriorityMask: Int = 0
public let kJUSTSpacePriority: Int = 0
public let kJUSTTag: Int = 0
public let kJUSTUnlimited: Int = 0
public let kJUSTnoGlyphcode: Int = 0
public let kJUSTpcConditionalAddAction: Int = 0
public let kJUSTpcDecompositionAction: Int = 0
public let kJUSTpcDuctilityAction: Int = 0
public let kJUSTpcGlyphRepeatAddAction: Int = 0
public let kJUSTpcGlyphStretchAction: Int = 0
public let kJUSTpcUnconditionalAddAction: Int = 0
public let kKERNCrossStream: Int = 0
public let kKERNCrossStreamResetNote: Int = 0
public let kKERNCurrentVersion: Int = 0
public let kKERNIndexArray: Int = 0
public let kKERNLineEndKerning: Int = 0
public let kKERNLineStart: Int = 0
public let kKERNNoCrossKerning: Int = 0
public let kKERNNoStakeNote: Int = 0
public let kKERNNotApplied: Int = 0
public let kKERNNotesRequested: Int = 0
public let kKERNOrderedList: Int = 0
public let kKERNResetCrossStream: Int = 0
public let kKERNSimpleArray: Int = 0
public let kKERNTag: Int = 0
public let kKERNUnusedBits: Int = 0
public let kKERNVariation: Int = 0
public let kKERNVertical: Int = 0
public let kKERXActionOffsetMask: UInt32 = 0
public let kKERXActionTypeAnchorPoints: UInt32 = 0
public let kKERXActionTypeControlPoints: UInt32 = 0
public let kKERXActionTypeCoordinates: UInt32 = 0
public let kKERXActionTypeMask: UInt32 = 0
public let kKERXControlPoint: Int = 0
public let kKERXCrossStream: Int = 0
public let kKERXCrossStreamResetNote: Int = 0
public let kKERXCurrentVersion: Int = 0
public let kKERXFormatMask: Int = 0
public let kKERXIndexArray: Int = 0
public let kKERXLineEndKerning: Int = 0
public let kKERXLineStart: Int = 0
public let kKERXNoCrossKerning: Int = 0
public let kKERXNoStakeNote: Int = 0
public let kKERXNotApplied: Int = 0
public let kKERXNotesRequested: Int = 0
public let kKERXOrderedList: Int = 0
public let kKERXResetCrossStream: Int = 0
public let kKERXSimpleArray: Int = 0
public let kKERXStateTable: Int = 0
public let kKERXTag: Int = 0
public let kKERXUnusedBits: Int = 0
public let kKERXUnusedFlags: UInt32 = 0
public let kKERXVariation: Int = 0
public let kKERXVertical: Int = 0
public let kKanaSpacingType: Int = 0
public let kKanaToRomanizationSelector: Int = 0
public let kKatakanaToHiraganaSelector: Int = 0
public let kLCARCurrentVersion: Int = 0
public let kLCARTag: Int = 0
public let kLastFeatureType: Int = 0
public let kLetterCaseType: Int = 0
public let kLigaturesType: Int = 0
public let kLineFinalSwashesOffSelector: Int = 0
public let kLineFinalSwashesOnSelector: Int = 0
public let kLineInitialSwashesOffSelector: Int = 0
public let kLineInitialSwashesOnSelector: Int = 0
public let kLinguisticRearrangementOffSelector: Int = 0
public let kLinguisticRearrangementOnSelector: Int = 0
public let kLinguisticRearrangementType: Int = 0
public let kLogosOffSelector: Int = 0
public let kLogosOnSelector: Int = 0
public let kLowerCaseNumbersSelector: Int = 0
public let kLowerCasePetiteCapsSelector: Int = 0
public let kLowerCaseSmallCapsSelector: Int = 0
public let kLowerCaseType: Int = 0
public let kMORTContextualType: Int = 0
public let kMORTCoverDescending: Int = 0
public let kMORTCoverIgnoreVertical: Int = 0
public let kMORTCoverTypeMask: Int = 0
public let kMORTCoverVertical: Int = 0
public let kMORTCurrInsertBefore: Int = 0
public let kMORTCurrInsertCountMask: Int = 0
public let kMORTCurrInsertCountShift: Int = 0
public let kMORTCurrInsertKashidaLike: Int = 0
public let kMORTCurrentVersion: Int = 0
public let kMORTDoInsertionsBefore: Int = 0
public let kMORTInsertionType: Int = 0
public let kMORTInsertionsCountMask: Int = 0
public let kMORTIsSplitVowelPiece: Int = 0
public let kMORTLigFormOffsetMask: Int = 0
public let kMORTLigFormOffsetShift: Int = 0
public let kMORTLigLastAction: Int = 0
public let kMORTLigStoreLigature: Int = 0
public let kMORTLigatureType: Int = 0
public let kMORTMarkInsertBefore: Int = 0
public let kMORTMarkInsertCountMask: Int = 0
public let kMORTMarkInsertCountShift: Int = 0
public let kMORTMarkInsertKashidaLike: Int = 0
public let kMORTRearrangementType: Int = 0
public let kMORTSwashType: Int = 0
public let kMORTTag: Int = 0
public let kMORTraCDx: Int = 0
public let kMORTraCDxA: Int = 0
public let kMORTraCDxAB: Int = 0
public let kMORTraCDxBA: Int = 0
public let kMORTraDCx: Int = 0
public let kMORTraDCxA: Int = 0
public let kMORTraDCxAB: Int = 0
public let kMORTraDCxBA: Int = 0
public let kMORTraDx: Int = 0
public let kMORTraDxA: Int = 0
public let kMORTraDxAB: Int = 0
public let kMORTraDxBA: Int = 0
public let kMORTraNoAction: Int = 0
public let kMORTraxA: Int = 0
public let kMORTraxAB: Int = 0
public let kMORTraxBA: Int = 0
public let kMORXCoverDescending: Int = 0
public let kMORXCoverIgnoreVertical: Int = 0
public let kMORXCoverTypeMask: Int = 0
public let kMORXCoverVertical: Int = 0
public let kMORXCurrentVersion: Int = 0
public let kMORXTag: Int = 0
public let kMathSymbolsSelector: Int = 0
public let kMathematicalExtrasType: Int = 0
public let kMathematicalGreekOffSelector: Int = 0
public let kMathematicalGreekOnSelector: Int = 0
public let kMonospacedNumbersSelector: Int = 0
public let kMonospacedTextSelector: Int = 0
public let kNLCCharactersSelector: Int = 0
public let kNoAlternatesSelector: Int = 0
public let kNoAnnotationSelector: Int = 0
public let kNoCJKItalicRomanSelector: Int = 0
public let kNoCJKSymbolAlternativesSelector: Int = 0
public let kNoFractionsSelector: Int = 0
public let kNoIdeographicAlternativesSelector: Int = 0
public let kNoOrnamentsSelector: Int = 0
public let kNoRubyKanaSelector: Int = 0
public let kNoStyleOptionsSelector: Int = 0
public let kNoStylisticAlternatesSelector: Int = 0
public let kNoTransliterationSelector: Int = 0
public let kNonFinalSwashesOffSelector: Int = 0
public let kNonFinalSwashesOnSelector: Int = 0
public let kNormalPositionSelector: Int = 0
public let kNumberCaseType: Int = 0
public let kNumberSpacingType: Int = 0
public let kOPBDCurrentVersion: Int = 0
public let kOPBDTag: Int = 0
public let kOrdinalsSelector: Int = 0
public let kOrnamentSetsType: Int = 0
public let kOverlappingCharactersType: Int = 0
public let kPROPCanHangLTMask: Int = 0
public let kPROPCanHangRBMask: Int = 0
public let kPROPCurrentVersion: Int = 0
public let kPROPDirectionMask: Int = 0
public let kPROPIsFloaterMask: Int = 0
public let kPROPRightConnectMask: Int = 0
public let kPROPTag: Int = 0
public let kPROPZeroReserved: Int = 0
public let kParenthesisAnnotationSelector: Int = 0
public let kPartiallyConnectedSelector: Int = 0
public let kPeriodAnnotationSelector: Int = 0
public let kPeriodsToEllipsisOffSelector: Int = 0
public let kPeriodsToEllipsisOnSelector: Int = 0
public let kPiCharactersSelector: Int = 0
public let kPreventOverlapOffSelector: Int = 0
public let kPreventOverlapOnSelector: Int = 0
public let kProportionalCJKRomanSelector: Int = 0
public let kProportionalIdeographsSelector: Int = 0
public let kProportionalKanaSelector: Int = 0
public let kProportionalNumbersSelector: Int = 0
public let kProportionalTextSelector: Int = 0
public let kQuarterWidthNumbersSelector: Int = 0
public let kQuarterWidthTextSelector: Int = 0
public let kRareLigaturesOffSelector: Int = 0
public let kRareLigaturesOnSelector: Int = 0
public let kRebusPicturesOffSelector: Int = 0
public let kRebusPicturesOnSelector: Int = 0
public let kRequiredLigaturesOffSelector: Int = 0
public let kRequiredLigaturesOnSelector: Int = 0
public let kRomanNumeralAnnotationSelector: Int = 0
public let kRomanizationToHiraganaSelector: Int = 0
public let kRomanizationToKatakanaSelector: Int = 0
public let kRoundedBoxAnnotationSelector: Int = 0
public let kRubyKanaOffSelector: Int = 0
public let kRubyKanaOnSelector: Int = 0
public let kRubyKanaSelector: Int = 0
public let kRubyKanaType: Int = 0
public let kSFNTLookupSegmentArray: Int = 0
public let kSFNTLookupSegmentSingle: Int = 0
public let kSFNTLookupSimpleArray: Int = 0
public let kSFNTLookupSingleTable: Int = 0
public let kSFNTLookupTrimmedArray: Int = 0
public let kSFNTLookupVector: Int = 0
public let kSTClassDeletedGlyph: Int = 0
public let kSTClassEndOfLine: Int = 0
public let kSTClassEndOfText: Int = 0
public let kSTClassOutOfBounds: Int = 0
public let kSTLigActionMask: Int = 0
public let kSTMarkEnd: Int = 0
public let kSTNoAdvance: Int = 0
public let kSTRearrVerbMask: Int = 0
public let kSTSetMark: Int = 0
public let kSTXHasLigAction: Int = 0
public let kScientificInferiorsSelector: Int = 0
public let kShowDiacriticsSelector: Int = 0
public let kSimplifiedCharactersSelector: Int = 0
public let kSlashToDivideOffSelector: Int = 0
public let kSlashToDivideOnSelector: Int = 0
public let kSlashedZeroOffSelector: Int = 0
public let kSlashedZeroOnSelector: Int = 0
public let kSmallCapsSelector: Int = 0
public let kSmartQuotesOffSelector: Int = 0
public let kSmartQuotesOnSelector: Int = 0
public let kSmartSwashType: Int = 0
public let kSquaredLigaturesOffSelector: Int = 0
public let kSquaredLigaturesOnSelector: Int = 0
public let kStyleOptionsType: Int = 0
public let kStylisticAltEightOffSelector: Int = 0
public let kStylisticAltEightOnSelector: Int = 0
public let kStylisticAltEighteenOffSelector: Int = 0
public let kStylisticAltEighteenOnSelector: Int = 0
public let kStylisticAltElevenOffSelector: Int = 0
public let kStylisticAltElevenOnSelector: Int = 0
public let kStylisticAltFifteenOffSelector: Int = 0
public let kStylisticAltFifteenOnSelector: Int = 0
public let kStylisticAltFiveOffSelector: Int = 0
public let kStylisticAltFiveOnSelector: Int = 0
public let kStylisticAltFourOffSelector: Int = 0
public let kStylisticAltFourOnSelector: Int = 0
public let kStylisticAltFourteenOffSelector: Int = 0
public let kStylisticAltFourteenOnSelector: Int = 0
public let kStylisticAltNineOffSelector: Int = 0
public let kStylisticAltNineOnSelector: Int = 0
public let kStylisticAltNineteenOffSelector: Int = 0
public let kStylisticAltNineteenOnSelector: Int = 0
public let kStylisticAltOneOffSelector: Int = 0
public let kStylisticAltOneOnSelector: Int = 0
public let kStylisticAltSevenOffSelector: Int = 0
public let kStylisticAltSevenOnSelector: Int = 0
public let kStylisticAltSeventeenOffSelector: Int = 0
public let kStylisticAltSeventeenOnSelector: Int = 0
public let kStylisticAltSixOffSelector: Int = 0
public let kStylisticAltSixOnSelector: Int = 0
public let kStylisticAltSixteenOffSelector: Int = 0
public let kStylisticAltSixteenOnSelector: Int = 0
public let kStylisticAltTenOffSelector: Int = 0
public let kStylisticAltTenOnSelector: Int = 0
public let kStylisticAltThirteenOffSelector: Int = 0
public let kStylisticAltThirteenOnSelector: Int = 0
public let kStylisticAltThreeOffSelector: Int = 0
public let kStylisticAltThreeOnSelector: Int = 0
public let kStylisticAltTwelveOffSelector: Int = 0
public let kStylisticAltTwelveOnSelector: Int = 0
public let kStylisticAltTwentyOffSelector: Int = 0
public let kStylisticAltTwentyOnSelector: Int = 0
public let kStylisticAltTwoOffSelector: Int = 0
public let kStylisticAltTwoOnSelector: Int = 0
public let kStylisticAlternativesType: Int = 0
public let kSubstituteVerticalFormsOffSelector: Int = 0
public let kSubstituteVerticalFormsOnSelector: Int = 0
public let kSuperiorsSelector: Int = 0
public let kSwashAlternatesOffSelector: Int = 0
public let kSwashAlternatesOnSelector: Int = 0
public let kSymbolLigaturesOffSelector: Int = 0
public let kSymbolLigaturesOnSelector: Int = 0
public let kTRAKCurrentVersion: Int = 0
public let kTRAKTag: Int = 0
public let kTallCapsSelector: Int = 0
public let kTextSpacingType: Int = 0
public let kThirdWidthNumbersSelector: Int = 0
public let kThirdWidthTextSelector: Int = 0
public let kTitlingCapsSelector: Int = 0
public let kTraditionalAltFiveSelector: Int = 0
public let kTraditionalAltFourSelector: Int = 0
public let kTraditionalAltOneSelector: Int = 0
public let kTraditionalAltThreeSelector: Int = 0
public let kTraditionalAltTwoSelector: Int = 0
public let kTraditionalCharactersSelector: Int = 0
public let kTraditionalNamesCharactersSelector: Int = 0
public let kTranscodingCompositionOffSelector: Int = 0
public let kTranscodingCompositionOnSelector: Int = 0
public let kTransliterationType: Int = 0
public let kTypographicExtrasType: Int = 0
public let kUnconnectedSelector: Int = 0
public let kUnicodeDecompositionType: Int = 0
public let kUpperAndLowerCaseSelector: Int = 0
public let kUpperCaseNumbersSelector: Int = 0
public let kUpperCasePetiteCapsSelector: Int = 0
public let kUpperCaseSmallCapsSelector: Int = 0
public let kUpperCaseType: Int = 0
public let kVerticalFractionsSelector: Int = 0
public let kVerticalPositionType: Int = 0
public let kVerticalSubstitutionType: Int = 0
public let kWordFinalSwashesOffSelector: Int = 0
public let kWordFinalSwashesOnSelector: Int = 0
public let kWordInitialSwashesOffSelector: Int = 0
public let kWordInitialSwashesOnSelector: Int = 0
public let nameFontTableTag: Int = 0
public let nonGlyphID: Int = 0
public let os2FontTableTag: Int = 0
public let sizeof_sfntCMapEncoding: Int = 0
public let sizeof_sfntCMapExtendedSubHeader: Int = 0
public let sizeof_sfntCMapHeader: Int = 0
public let sizeof_sfntCMapSubHeader: Int = 0
public let sizeof_sfntDescriptorHeader: Int = 0
public let sizeof_sfntDirectory: Int = 0
public let sizeof_sfntInstance: Int = 0
public let sizeof_sfntNameHeader: Int = 0
public let sizeof_sfntNameRecord: Int = 0
public let sizeof_sfntVariationAxis: Int = 0
public let sizeof_sfntVariationHeader: Int = 0
public let variationFontTableTag: Int = 0
nonisolated(unsafe) public let kCTFontDescriptorLanguageAttribute: CFString = "kCTFontDescriptorLanguageAttribute"
