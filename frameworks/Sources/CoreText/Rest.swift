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

open class CTFontCollection: NSObject, @unchecked Sendable {
}
open class CTMutableFontCollection: CTFontCollection, @unchecked Sendable {
}
public struct CTFontCollectionCopyOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let standardSort = CTFontCollectionCopyOptions(rawValue: 2)
  public static let unique = CTFontCollectionCopyOptions(rawValue: 1)
}
public enum CTFontFormat: UInt32, Sendable {
  case unrecognized
  case openTypePostScript
  case openTypeTrueType
  case trueType
  case postScript
  case bitmap
}
public struct CTFontStylisticClass: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let classOldStyleSerifs = CTFontStylisticClass(rawValue: 268435456)
  public static let classTransitionalSerifs = CTFontStylisticClass(rawValue: 536870912)
  public static let classModernSerifs = CTFontStylisticClass(rawValue: 805306368)
  public static let classClarendonSerifs = CTFontStylisticClass(rawValue: 1073741824)
  public static let classSlabSerifs = CTFontStylisticClass(rawValue: 1342177280)
  public static let classFreeformSerifs = CTFontStylisticClass(rawValue: 1879048192)
  public static let classSansSerif = CTFontStylisticClass(rawValue: 2147483648)
  public static let classOrnamentals = CTFontStylisticClass(rawValue: 2415919104)
  public static let classScripts = CTFontStylisticClass(rawValue: 2684354560)
  public static let classSymbolic = CTFontStylisticClass(rawValue: 3221225472)
  public static let oldStyleSerifsClass = CTFontStylisticClass(rawValue: 268435456)
  public static let transitionalSerifsClass = CTFontStylisticClass(rawValue: 536870912)
  public static let modernSerifsClass = CTFontStylisticClass(rawValue: 805306368)
  public static let clarendonSerifsClass = CTFontStylisticClass(rawValue: 1073741824)
  public static let slabSerifsClass = CTFontStylisticClass(rawValue: 1342177280)
  public static let freeformSerifsClass = CTFontStylisticClass(rawValue: 1879048192)
  public static let sansSerifClass = CTFontStylisticClass(rawValue: 2147483648)
  public static let ornamentalsClass = CTFontStylisticClass(rawValue: 2415919104)
  public static let scriptsClass = CTFontStylisticClass(rawValue: 2684354560)
  public static let symbolicClass = CTFontStylisticClass(rawValue: 3221225472)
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
  case auto = 0
  case start = 1
  case center = 2
  case end = 3
  case distributeLetter = 4
  case distributeSpace = 5
  case lineEdge = 6
  case invalid = 255
}
public enum CTRubyOverhang: UInt8, Sendable {
  case auto = 0
  case start = 1
  case end = 2
  case none = 3
  case invalid = 255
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
public func CTFontGetGlyphWithName(_ font: CTFont, _ name: CFString) -> CGGlyph { CTFontCopyGraphicsFont(font, nil).getGlyphWithGlyphName(name: name) }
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
public let kCTFontTableDSIG: Int = 1146308935
public let kCTFontTableEBDT: Int = 1161970772
public let kCTFontTableEBLC: Int = 1161972803
public let kCTFontTableEBSC: Int = 1161974595
public let kCTFontTableJSTF: Int = 1246975046
public let kCTFontTableLTSH: Int = 1280594760
public let kCTFontTablePCLT: Int = 1346587732
public let kCTFontTableVDMX: Int = 1447316824
public let kCTFontTableVORG: Int = 1448038983
public let kCTFontTableZapf: Int = 1516335206
public let kCTFontTableAcnt: Int = 1633906292
public let kCTFontTableAvar: Int = 1635148146
public let kCTFontTableBdat: Int = 1650745716
public let kCTFontTableBhed: Int = 1651008868
public let kCTFontTableBloc: Int = 1651273571
public let kCTFontTableBsln: Int = 1651731566
public let kCTFontTableCvar: Int = 1668702578
public let kCTFontTableCvt: Int = 1668707360
public let kCTFontTableFdsc: Int = 1717859171
public let kCTFontTableFeat: Int = 1717920116
public let kCTFontTableFmtx: Int = 1718449272
public let kCTFontTableFpgm: Int = 1718642541
public let kCTFontTableGasp: Int = 1734439792
public let kCTFontTableGvar: Int = 1735811442
public let kCTFontTableHdmx: Int = 1751412088
public let kCTFontTableHsty: Int = 1752396921
public let kCTFontTableJust: Int = 1786082164
public let kCTFontTableKerx: Int = 1801810552
public let kCTFontTableLcar: Int = 1818452338
public let kCTFontTableMort: Int = 1836020340
public let kCTFontTableMorx: Int = 1836020344
public let kCTFontTableOpbd: Int = 1869636196
public let kCTFontTablePrep: Int = 1886545264
public let kCTFontTableProp: Int = 1886547824
public let kCTFontTableSbit: Int = 1935829364
public let kCTFontTableTrak: Int = 1953653099
public let kCTFontTableVhea: Int = 1986553185
public let kCTFontTableVmtx: Int = 1986884728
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
public let kCTFontPrioritySystem: Int = 10000
public let kCTFontPriorityNetwork: Int = 20000
public let kCTFontPriorityComputer: Int = 30000
public let kCTFontPriorityUser: Int = 40000
public let kCTFontPriorityDynamic: Int = 50000
public let kCTFontPriorityProcess: Int = 60000
public let kCTFontClassMaskShift: Int = 28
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
public let ATSFONTREF_DEFINED: Int32 = 1
public let kBSLNIdeographicHighBaseline: Int = 5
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
nonisolated(unsafe) public let kCTFontRegistrationUserInfoAttribute: CFString = "kCTFontRegistrationUserInfoAttribute"
public let kCTFontTableAnkr: Int = 1634626418
public let kCTFontTableLtag: Int = 1819566439
public let kCTFontTableMATH: Int = 1296127048
nonisolated(unsafe) public let kCTFontVariationAxesAttribute: CFString = "kCTFontVariationAxesAttribute"
nonisolated(unsafe) public let kCTHorizontalInVerticalFormsAttributeName: CFString = "kCTHorizontalInVerticalFormsAttributeName"
nonisolated(unsafe) public let kCTRubyAnnotationAttributeName: CFString = "kCTRubyAnnotationAttributeName"
nonisolated(unsafe) public let kCTRubyAnnotationScaleToFitAttributeName: CFString = "kCTRubyAnnotationScaleToFitAttributeName"
nonisolated(unsafe) public let kCTRubyAnnotationSizeFactorAttributeName: CFString = "kCTRubyAnnotationSizeFactorAttributeName"
public let kCTVersionNumber10_10: Int32 = 458752
public let kCTVersionNumber10_11: Int32 = 524288
public let kCTVersionNumber10_12: Int32 = 589824
public let kCTVersionNumber10_13: Int32 = 655360
public let kCTVersionNumber10_14: Int32 = 720896
public let kCTVersionNumber10_15: Int32 = 786432
public let kCTVersionNumber10_5_2: Int32 = 131073
public let kCTVersionNumber10_5_3: Int32 = 131074
public let kCTVersionNumber10_5_5: Int32 = 131075
public let kCTVersionNumber10_5: Int32 = 131072
public let kCTVersionNumber10_6: Int32 = 196608
public let kCTVersionNumber10_7: Int32 = 262144
public let kCTVersionNumber10_8: Int32 = 327680
public let kCTVersionNumber10_9: Int32 = 393216
public let kCTVersionNumber11_0: Int32 = 851968
public let kCTWritingDirectionEmbedding: Int = 0
public let kCTWritingDirectionOverride: Int = 2
public let kKERXDescending: Int = 268435456
public let kKERXValuesAreLong: Int = 1
public let kLTAGCurrentVersion: Int = 1
public let kMORXCoverLogicalOrder: Int = 268435456
public let kSTKCrossStreamReset: Int = 8192
public func CTFontManagerCompareFontFamilyNames(_ a: UnsafeRawPointer, _ b: UnsafeRawPointer, _ c: UnsafeMutableRawPointer?) -> CFComparisonResult { _missing("CTFontManagerCompareFontFamilyNames") }
public func CTFontManagerCopyAvailableFontFamilyNames() -> CFArray { _families() as NSArray }
private func _families() -> [String] {
  final class Names { var all: [String] = [] }
  let names = Names()
  sr_fonts_visit_families({ user, family in
    if let user, let family { Unmanaged<Names>.fromOpaque(user).takeUnretainedValue().all.append(String(cString: family)) }
  }, Unmanaged.passUnretained(names).toOpaque())
  return withExtendedLifetime(names) { names.all.sorted() }
}
public func CTFontManagerCopyAvailableFontURLs() -> CFArray { _idle(); return NSArray() }
/// The renderer gives the closest face to a weight, so asking for all of them finds each one.
public func CTFontManagerCopyAvailablePostScriptNames() -> CFArray {
  var found: Set<String> = []
  for family in _families() { for italic in [false, true] { for weight in stride(from: 100, through: 900, by: 100) {
    guard let font = sr_font_create(family, 12, Double(weight), italic) else { continue }
    var name = [CChar](repeating: 0, count: 256)
    if sr_font_postscript_name(font, &name, name.count) != 0 { found.insert(String(cString: name)) }
    sr_release(.init(font))
  } } }
  return found.sorted() as NSArray
}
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
public func CTFontCopyNameForGlyph(_ font: CTFont, _ glyph: CGGlyph) -> CFString? { CTFontCopyGraphicsFont(font, nil).name(for: glyph) }
public func CTFontDrawImageFromAdaptiveImageProviderAtPoint(_ a: CTFont, _ b: any CTAdaptiveImageProviding, _ c: CGPoint, _ d: CGContext) { _idle() }
public func CTFontGetTypographicBoundsForAdaptiveImageProvider(_ a: CTFont, _ b: (any CTAdaptiveImageProviding)?) -> CGRect { _idle(); return .zero }
public let cmapFontTableTag: Int = 1668112752
public let descriptorFontTableTag: Int = 1717859171
public let featureFontTableTag: Int = 1717920116
public let kANKRCurrentVersion: Int = 0
public let kBSLNCurrentVersion: Int = 65536
public let kBSLNHangingBaseline: Int = 3
public let kBSLNIdeographicCenterBaseline: Int = 1
public let kBSLNIdeographicLowBaseline: Int = 2
public let kBSLNLastBaseline: Int = 31
public let kBSLNMathBaseline: Int = 4
public let kBSLNNoBaseline: Int = 255
public let kBSLNNoBaselineOverride: Int = 255
public let kBSLNRomanBaseline: Int = 0
public let kBSLNTag: Int = 1651731566
public let kCTFontTableCBDT: Int = 1128416340
public let kCTFontTableCBLC: Int = 1128418371
public let kCTFontTableCFF2: Int = 1128678962
public let kCTFontTableCOLR: Int = 1129270354
public let kCTFontTableCPAL: Int = 1129333068
public let kCTFontTableCidg: Int = 1667851367
public let kCTFontTableFond: Int = 1718578788
public let kCTFontTableHVAR: Int = 1213612370
public let kCTFontTableMERG: Int = 1296388679
public let kCTFontTableMVAR: Int = 1297498450
public let kCTFontTableMeta: Int = 1835365473
public let kCTFontTableSVG: Int = 1398163232
public let kCTFontTableVVAR: Int = 1448493394
public let kCTFontTableXref: Int = 2020762982
public let kFontAlbanianLanguage: Int = 36
public let kFontAmharicLanguage: Int = 85
public let kFontAmharicScript: Int = 28
public let kFontArabicLanguage: Int = 12
public let kFontArabicScript: Int = 4
public let kFontArmenianLanguage: Int = 51
public let kFontArmenianScript: Int = 24
public let kFontAssameseLanguage: Int = 68
public let kFontAymaraLanguage: Int = 134
public let kFontAzerbaijanArLanguage: Int = 50
public let kFontAzerbaijaniLanguage: Int = 49
public let kFontBasqueLanguage: Int = 129
public let kFontBengaliLanguage: Int = 67
public let kFontBengaliScript: Int = 13
public let kFontBulgarianLanguage: Int = 44
public let kFontBurmeseLanguage: Int = 77
public let kFontBurmeseScript: Int = 19
public let kFontByelorussianLanguage: Int = 46
public let kFontCatalanLanguage: Int = 130
public let kFontChewaLanguage: Int = 92
public let kFontChineseScript: Int = 2
public let kFontCopyrightName: Int = 0
public let kFontCroatianLanguage: Int = 18
public let kFontCustom16BitScript: Int = 2
public let kFontCustom816BitScript: Int = 1
public let kFontCustom8BitScript: Int = 0
public let kFontCustomPlatform: Int = 4
public let kFontCyrillicScript: Int = 7
public let kFontCzechLanguage: Int = 38
public let kFontDanishLanguage: Int = 7
public let kFontDescriptionName: Int = 10
public let kFontDesignerName: Int = 9
public let kFontDesignerURLName: Int = 12
public let kFontDevanagariScript: Int = 9
public let kFontDutchLanguage: Int = 4
public let kFontDzongkhaLanguage: Int = 137
public let kFontEastEuropeanRomanScript: Int = 29
public let kFontEnglishLanguage: Int = 0
public let kFontEsperantoLanguage: Int = 94
public let kFontEstonianLanguage: Int = 27
public let kFontEthiopicScript: Int = 28
public let kFontExtendedArabicScript: Int = 31
public let kFontFaeroeseLanguage: Int = 30
public let kFontFamilyName: Int = 1
public let kFontFarsiLanguage: Int = 31
public let kFontFinnishLanguage: Int = 13
public let kFontFlemishLanguage: Int = 34
public let kFontFrenchLanguage: Int = 1
public let kFontFullName: Int = 4
public let kFontGallaLanguage: Int = 87
public let kFontGeezScript: Int = 28
public let kFontGeorgianLanguage: Int = 52
public let kFontGeorgianScript: Int = 23
public let kFontGermanLanguage: Int = 2
public let kFontGreekLanguage: Int = 14
public let kFontGreekScript: Int = 6
public let kFontGuaraniLanguage: Int = 133
public let kFontGujaratiLanguage: Int = 69
public let kFontGujaratiScript: Int = 11
public let kFontGurmukhiScript: Int = 10
public let kFontHebrewLanguage: Int = 10
public let kFontHebrewScript: Int = 5
public let kFontHindiLanguage: Int = 21
public let kFontHungarianLanguage: Int = 26
public let kFontISO10646_1993Semantics: Int = 2
public let kFontIcelandicLanguage: Int = 15
public let kFontIndonesianLanguage: Int = 81
public let kFontIrishLanguage: Int = 35
public let kFontItalianLanguage: Int = 3
public let kFontJapaneseLanguage: Int = 11
public let kFontJapaneseScript: Int = 1
public let kFontJavaneseRomLanguage: Int = 138
public let kFontKannadaLanguage: Int = 73
public let kFontKannadaScript: Int = 16
public let kFontKashmiriLanguage: Int = 61
public let kFontKazakhLanguage: Int = 48
public let kFontKhmerLanguage: Int = 78
public let kFontKhmerScript: Int = 20
public let kFontKirghizLanguage: Int = 54
public let kFontKoreanLanguage: Int = 23
public let kFontKoreanScript: Int = 3
public let kFontKurdishLanguage: Int = 60
public let kFontLaoLanguage: Int = 79
public let kFontLaotianScript: Int = 22
public let kFontLappishLanguage: Int = 29
public let kFontLastReservedName: Int = 255
public let kFontLatinLanguage: Int = 131
public let kFontLatvianLanguage: Int = 28
public let kFontLettishLanguage: Int = 28
public let kFontLicenseDescriptionName: Int = 13
public let kFontLicenseInfoURLName: Int = 14
public let kFontLithuanianLanguage: Int = 24
public let kFontMacCompatibleFullName: Int = 18
public let kFontMacedonianLanguage: Int = 43
public let kFontMacintoshPlatform: Int = 1
public let kFontMalagasyLanguage: Int = 93
public let kFontMalayArabicLanguage: Int = 84
public let kFontMalayRomanLanguage: Int = 83
public let kFontMalayalamLanguage: Int = 72
public let kFontMalayalamScript: Int = 17
public let kFontMalteseLanguage: Int = 16
public let kFontManufacturerName: Int = 8
public let kFontMarathiLanguage: Int = 66
public let kFontMicrosoftPlatform: Int = 3
public let kFontMicrosoftStandardScript: Int = 1
public let kFontMicrosoftSymbolScript: Int = 0
public let kFontMicrosoftUCS4Script: Int = 10
public let kFontMoldavianLanguage: Int = 53
public let kFontMongolianCyrLanguage: Int = 58
public let kFontMongolianLanguage: Int = 57
public let kFontMongolianScript: Int = 27
public let kFontNepaliLanguage: Int = 64
public let kFontNoLanguageCode: UInt32 = 4294967295
public let kFontNoNameCode: UInt32 = 4294967295
public let kFontNoPlatformCode: UInt32 = 4294967295
public let kFontNoScriptCode: UInt32 = 4294967295
public let kFontNorwegianLanguage: Int = 9
public let kFontOriyaLanguage: Int = 71
public let kFontOriyaScript: Int = 12
public let kFontOromoLanguage: Int = 87
public let kFontPashtoLanguage: Int = 59
public let kFontPersianLanguage: Int = 31
public let kFontPolishLanguage: Int = 25
public let kFontPortugueseLanguage: Int = 8
public let kFontPostScriptCIDName: Int = 20
public let kFontPostscriptName: Int = 6
public let kFontPreferredFamilyName: Int = 16
public let kFontPreferredSubfamilyName: Int = 17
public let kFontPunjabiLanguage: Int = 70
public let kFontQuechuaLanguage: Int = 132
public let kFontRSymbolScript: Int = 8
public let kFontReservedPlatform: Int = 2
public let kFontRomanScript: Int = 0
public let kFontRomanianLanguage: Int = 37
public let kFontRuandaLanguage: Int = 90
public let kFontRundiLanguage: Int = 91
public let kFontRussian: Int = 7
public let kFontRussianLanguage: Int = 32
public let kFontSaamiskLanguage: Int = 29
public let kFontSampleTextName: Int = 19
public let kFontSanskritLanguage: Int = 65
public let kFontSerbianLanguage: Int = 42
public let kFontSimpChineseLanguage: Int = 33
public let kFontSimpleChineseScript: Int = 25
public let kFontSindhiLanguage: Int = 62
public let kFontSindhiScript: Int = 31
public let kFontSinhaleseLanguage: Int = 76
public let kFontSinhaleseScript: Int = 18
public let kFontSlavicScript: Int = 29
public let kFontSlovakLanguage: Int = 39
public let kFontSlovenianLanguage: Int = 40
public let kFontSomaliLanguage: Int = 88
public let kFontSpanishLanguage: Int = 6
public let kFontStyleName: Int = 2
public let kFontSundaneseRomLanguage: Int = 139
public let kFontSwahiliLanguage: Int = 89
public let kFontSwedishLanguage: Int = 5
public let kFontTagalogLanguage: Int = 82
public let kFontTajikiLanguage: Int = 55
public let kFontTamilLanguage: Int = 74
public let kFontTamilScript: Int = 14
public let kFontTatarLanguage: Int = 135
public let kFontTeluguLanguage: Int = 75
public let kFontTeluguScript: Int = 15
public let kFontThaiLanguage: Int = 22
public let kFontThaiScript: Int = 21
public let kFontTibetanLanguage: Int = 63
public let kFontTibetanScript: Int = 26
public let kFontTigrinyaLanguage: Int = 86
public let kFontTradChineseLanguage: Int = 19
public let kFontTrademarkName: Int = 7
public let kFontTraditionalChineseScript: Int = 2
public let kFontTurkishLanguage: Int = 17
public let kFontTurkmenLanguage: Int = 56
public let kFontUighurLanguage: Int = 136
public let kFontUkrainianLanguage: Int = 45
public let kFontUnicodeDefaultSemantics: Int = 0
public let kFontUnicodePlatform: Int = 0
public let kFontUnicodeV1_1Semantics: Int = 1
public let kFontUnicodeV2_0BMPOnlySemantics: Int = 3
public let kFontUnicodeV2_0FullCoverageSemantics: Int = 4
public let kFontUnicodeV4_0VariationSequenceSemantics: Int = 5
public let kFontUnicode_FullRepertoire: Int = 6
public let kFontUninterpretedScript: Int = 32
public let kFontUniqueName: Int = 3
public let kFontUrduLanguage: Int = 20
public let kFontUzbekLanguage: Int = 47
public let kFontVendorURLName: Int = 11
public let kFontVersionName: Int = 5
public let kFontVietnameseLanguage: Int = 80
public let kFontVietnameseScript: Int = 30
public let kFontWelshLanguage: Int = 128
public let kFontYiddishLanguage: Int = 41
public let kJUSTCurrentVersion: Int = 65536
public let kJUSTKashidaPriority: Int = 0
public let kJUSTLetterPriority: Int = 2
public let kJUSTNullPriority: Int = 3
public let kJUSTOverrideLimits: Int = 16384
public let kJUSTOverridePriority: Int = 32768
public let kJUSTOverrideUnlimited: Int = 8192
public let kJUSTPriorityCount: Int = 4
public let kJUSTPriorityMask: Int = 3
public let kJUSTSpacePriority: Int = 1
public let kJUSTTag: Int = 1786082164
public let kJUSTUnlimited: Int = 4096
public let kJUSTnoGlyphcode: Int = 65535
public let kJUSTpcConditionalAddAction: Int = 2
public let kJUSTpcDecompositionAction: Int = 0
public let kJUSTpcDuctilityAction: Int = 4
public let kJUSTpcGlyphRepeatAddAction: Int = 5
public let kJUSTpcGlyphStretchAction: Int = 3
public let kJUSTpcUnconditionalAddAction: Int = 1
public let kKERNCrossStream: Int = 16384
public let kKERNCrossStreamResetNote: Int = 2
public let kKERNCurrentVersion: Int = 65536
public let kKERNIndexArray: Int = 3
public let kKERNLineEndKerning: Int = 2
public let kKERNLineStart: Int = 1
public let kKERNNoCrossKerning: Int = 4
public let kKERNNoStakeNote: Int = 1
public let kKERNNotApplied: Int = 1
public let kKERNNotesRequested: Int = 8
public let kKERNOrderedList: Int = 0
public let kKERNResetCrossStream: Int = 32768
public let kKERNSimpleArray: Int = 2
public let kKERNTag: Int = 1801810542
public let kKERNUnusedBits: Int = 7936
public let kKERNVariation: Int = 8192
public let kKERNVertical: Int = 32768
public let kKERXActionOffsetMask: UInt32 = 16777215
public let kKERXActionTypeAnchorPoints: UInt32 = 1073741824
public let kKERXActionTypeControlPoints: UInt32 = 0
public let kKERXActionTypeCoordinates: UInt32 = 2147483648
public let kKERXActionTypeMask: UInt32 = 3221225472
public let kKERXControlPoint: Int = 4
public let kKERXCrossStream: Int = 1073741824
public let kKERXCrossStreamResetNote: Int = 2
public let kKERXCurrentVersion: Int = 131072
public let kKERXFormatMask: Int = 255
public let kKERXIndexArray: Int = 6
public let kKERXLineEndKerning: Int = 2
public let kKERXLineStart: Int = 1
public let kKERXNoCrossKerning: Int = 4
public let kKERXNoStakeNote: Int = 1
public let kKERXNotApplied: Int = 1
public let kKERXNotesRequested: Int = 8
public let kKERXOrderedList: Int = 0
public let kKERXResetCrossStream: Int = 32768
public let kKERXSimpleArray: Int = 2
public let kKERXStateTable: Int = 1
public let kKERXTag: Int = 1801810552
public let kKERXUnusedBits: Int = 268435200
public let kKERXUnusedFlags: UInt32 = 1056964608
public let kKERXVariation: Int = 536870912
public let kKERXVertical: Int = -2147483648
public let kLCARCurrentVersion: Int = 65536
public let kLCARTag: Int = 1818452338
public let kMORTContextualType: Int = 1
public let kMORTCoverDescending: Int = 16384
public let kMORTCoverIgnoreVertical: Int = 8192
public let kMORTCoverTypeMask: Int = 15
public let kMORTCoverVertical: Int = 32768
public let kMORTCurrInsertBefore: Int = 2048
public let kMORTCurrInsertCountMask: Int = 992
public let kMORTCurrInsertCountShift: Int = 5
public let kMORTCurrInsertKashidaLike: Int = 8192
public let kMORTCurrentVersion: Int = 65536
public let kMORTDoInsertionsBefore: Int = 128
public let kMORTInsertionType: Int = 5
public let kMORTInsertionsCountMask: Int = 63
public let kMORTIsSplitVowelPiece: Int = 64
public let kMORTLigFormOffsetMask: Int = 1073741823
public let kMORTLigFormOffsetShift: Int = 2
public let kMORTLigLastAction: Int = -2147483648
public let kMORTLigStoreLigature: Int = 1073741824
public let kMORTLigatureType: Int = 2
public let kMORTMarkInsertBefore: Int = 1024
public let kMORTMarkInsertCountMask: Int = 31
public let kMORTMarkInsertCountShift: Int = 0
public let kMORTMarkInsertKashidaLike: Int = 4096
public let kMORTRearrangementType: Int = 0
public let kMORTSwashType: Int = 4
public let kMORTTag: Int = 1836020340
public let kMORTraCDx: Int = 6
public let kMORTraCDxA: Int = 8
public let kMORTraCDxAB: Int = 12
public let kMORTraCDxBA: Int = 13
public let kMORTraDCx: Int = 7
public let kMORTraDCxA: Int = 9
public let kMORTraDCxAB: Int = 14
public let kMORTraDCxBA: Int = 15
public let kMORTraDx: Int = 2
public let kMORTraDxA: Int = 3
public let kMORTraDxAB: Int = 10
public let kMORTraDxBA: Int = 11
public let kMORTraNoAction: Int = 0
public let kMORTraxA: Int = 1
public let kMORTraxAB: Int = 4
public let kMORTraxBA: Int = 5
public let kMORXCoverDescending: Int = 1073741824
public let kMORXCoverIgnoreVertical: Int = 536870912
public let kMORXCoverTypeMask: Int = 255
public let kMORXCoverVertical: Int = -2147483648
public let kMORXCurrentVersion: Int = 131072
public let kMORXTag: Int = 1836020344
public let kOPBDCurrentVersion: Int = 65536
public let kOPBDTag: Int = 1869636196
public let kPROPCanHangLTMask: Int = 16384
public let kPROPCanHangRBMask: Int = 8192
public let kPROPCurrentVersion: Int = 196608
public let kPROPDirectionMask: Int = 31
public let kPROPIsFloaterMask: Int = 32768
public let kPROPRightConnectMask: Int = 128
public let kPROPTag: Int = 1886547824
public let kPROPZeroReserved: Int = 96
public let kSFNTLookupSegmentArray: Int = 4
public let kSFNTLookupSegmentSingle: Int = 2
public let kSFNTLookupSimpleArray: Int = 0
public let kSFNTLookupSingleTable: Int = 6
public let kSFNTLookupTrimmedArray: Int = 8
public let kSFNTLookupVector: Int = 10
public let kSTClassDeletedGlyph: Int = 2
public let kSTClassEndOfLine: Int = 3
public let kSTClassEndOfText: Int = 0
public let kSTClassOutOfBounds: Int = 1
public let kSTLigActionMask: Int = 16383
public let kSTMarkEnd: Int = 8192
public let kSTNoAdvance: Int = 16384
public let kSTRearrVerbMask: Int = 15
public let kSTSetMark: Int = 32768
public let kSTXHasLigAction: Int = 8192
public let kTRAKCurrentVersion: Int = 65536
public let kTRAKTag: Int = 1953653099
public let nameFontTableTag: Int = 1851878757
public let nonGlyphID: Int = 65535
public let os2FontTableTag: Int = 1330851634
public let sizeof_sfntCMapEncoding: Int = 8
public let sizeof_sfntCMapExtendedSubHeader: Int = 12
public let sizeof_sfntCMapHeader: Int = 4
public let sizeof_sfntCMapSubHeader: Int = 6
public let sizeof_sfntDescriptorHeader: Int = 8
public let sizeof_sfntDirectory: Int = 12
public let sizeof_sfntInstance: Int = 4
public let sizeof_sfntNameHeader: Int = 6
public let sizeof_sfntNameRecord: Int = 12
public let sizeof_sfntVariationAxis: Int = 20
public let sizeof_sfntVariationHeader: Int = 16
public let variationFontTableTag: Int = 1719034226
nonisolated(unsafe) public let kCTFontDescriptorLanguageAttribute: CFString = "kCTFontDescriptorLanguageAttribute"
