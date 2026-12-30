// Names of CoreMedia that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreGraphics
import CoreVideo
import CoreAudioTypes
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreMedia: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CoreMedia: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension CMSampleBuffer {
  public static var typeID: CFTypeID { _missing() }
  public static var dataBecameReady: NSNotification.Name { Notification.Name("dataBecameReady") }
  public static var dataFailed: NSNotification.Name { Notification.Name("dataFailed") }
  public func setDataReadiness(_ a: CMSampleBuffer.DataReadiness) throws { throw _unavailable() }
  public func trackDataReadiness(_ a: CMSampleBuffer) throws { throw _unavailable() }
  public func setInvalidateHandler(_ a: @escaping (CMSampleBuffer) throws -> Void) throws { throw _unavailable() }
  public func setOutputPresentationTimeStamp(_ a: CMTime) throws { throw _unavailable() }
  public func outputSampleTimingInfos() throws -> [CMSampleTimingInfo] { throw _unavailable() }
  @discardableResult public func withAudioBufferList<R>(blockBufferMemoryAllocator: CFAllocator? = nil, flags: CMSampleBuffer.Flags, body: @escaping (UnsafeMutableAudioBufferListPointer, CMBlockBuffer) throws -> R) throws -> R { throw _unavailable() }
  public func setDataBuffer(fromAudioBufferList: UnsafePointer<AudioBufferList>, blockBufferMemoryAllocator: CFAllocator? = nil, flags: CMSampleBuffer.Flags) throws { throw _unavailable() }
  public func audioStreamPacketDescriptions() throws -> [AudioStreamPacketDescription] { throw _unavailable() }
  @discardableResult public func withUnsafeAudioStreamPacketDescriptions<R>(_ a: @escaping (UnsafeBufferPointer<AudioStreamPacketDescription>) throws -> R) throws -> R { throw _unavailable() }
  public func singleSampleBuffers() throws -> CMSampleBuffer.SingleSampleBuffers { throw _unavailable() }
}
extension CMSampleBuffer { public enum DataReadiness: Sendable {
  case notReady
  case ready
  case failed(OSStatus)
} }
extension CMSampleBuffer { public struct SingleSampleBuffers: @unchecked Sendable {
  init() {}
} }
extension CMSampleBuffer { public struct AttachmentKey: @unchecked Sendable {
  private var _which = ""
  public static var cameraIntrinsicMatrix: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "cameraIntrinsicMatrix"; return it }
  public static var displayEmptyMediaImmediately: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "displayEmptyMediaImmediately"; return it }
  public static var drainAfterDecoding: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "drainAfterDecoding"; return it }
  public static var droppedFrameReason: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "droppedFrameReason"; return it }
  public static var droppedFrameReasonInfo: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "droppedFrameReasonInfo"; return it }
  public static var emptyMedia: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "emptyMedia"; return it }
  public static var endsPreviousSampleDuration: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "endsPreviousSampleDuration"; return it }
  public static var fillDiscontinuitiesWithSilence: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "fillDiscontinuitiesWithSilence"; return it }
  public static var forceKeyFrame: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "forceKeyFrame"; return it }
  public static var gradualDecoderRefresh: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "gradualDecoderRefresh"; return it }
  public static var permanentEmptyMedia: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "permanentEmptyMedia"; return it }
  public static var postNotificationWhenConsumed: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "postNotificationWhenConsumed"; return it }
  public static var resetDecoderBeforeDecoding: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "resetDecoderBeforeDecoding"; return it }
  public static var resumeOutput: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "resumeOutput"; return it }
  public static var reverse: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "reverse"; return it }
  public static var sampleReferenceByteOffset: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "sampleReferenceByteOffset"; return it }
  public static var sampleReferenceURL: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "sampleReferenceURL"; return it }
  public static var speedMultiplier: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "speedMultiplier"; return it }
  public static var stillImageLensStabilizationInfo: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "stillImageLensStabilizationInfo"; return it }
  public static var transitionID: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "transitionID"; return it }
  public static var trimDurationAtEnd: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "trimDurationAtEnd"; return it }
  public static var trimDurationAtStart: CMSampleBuffer.AttachmentKey { var it = AttachmentKey(); it._which = "trimDurationAtStart"; return it }
  init() {}
} }
extension CMSampleBuffer { public struct SampleAttachmentsArray: @unchecked Sendable {
  init() {}
} }
extension CMSampleBuffer { public struct PerSampleAttachmentsDictionary: @unchecked Sendable {
  init() {}
} }
extension CMSampleBuffer.PerSampleAttachmentsDictionary { public struct Key: @unchecked Sendable {
  private var _which = ""
  public static var audioIndependentSampleDecoderRefreshCount: CMSampleBuffer.PerSampleAttachmentsDictionary.Key { var it = Key(); it._which = "audioIndependentSampleDecoderRefreshCount"; return it }
  public static var dependsOnOthers: CMSampleBuffer.PerSampleAttachmentsDictionary.Key { var it = Key(); it._which = "dependsOnOthers"; return it }
  public static var displayImmediately: CMSampleBuffer.PerSampleAttachmentsDictionary.Key { var it = Key(); it._which = "displayImmediately"; return it }
  public static var doNotDisplay: CMSampleBuffer.PerSampleAttachmentsDictionary.Key { var it = Key(); it._which = "doNotDisplay"; return it }
  public static var earlierDisplayTimesAllowed: CMSampleBuffer.PerSampleAttachmentsDictionary.Key { var it = Key(); it._which = "earlierDisplayTimesAllowed"; return it }
  public static var hasRedundantCoding: CMSampleBuffer.PerSampleAttachmentsDictionary.Key { var it = Key(); it._which = "hasRedundantCoding"; return it }
  public static var hevcStepwiseTemporalSubLayerAccess: CMSampleBuffer.PerSampleAttachmentsDictionary.Key { var it = Key(); it._which = "hevcStepwiseTemporalSubLayerAccess"; return it }
  public static var hevcSyncSampleNALUnitType: CMSampleBuffer.PerSampleAttachmentsDictionary.Key { var it = Key(); it._which = "hevcSyncSampleNALUnitType"; return it }
  public static var hevcTemporalLevelInfo: CMSampleBuffer.PerSampleAttachmentsDictionary.Key { var it = Key(); it._which = "hevcTemporalLevelInfo"; return it }
  public static var hevcTemporalSubLayerAccess: CMSampleBuffer.PerSampleAttachmentsDictionary.Key { var it = Key(); it._which = "hevcTemporalSubLayerAccess"; return it }
  public static var isDependedOnByOthers: CMSampleBuffer.PerSampleAttachmentsDictionary.Key { var it = Key(); it._which = "isDependedOnByOthers"; return it }
  public static var notSync: CMSampleBuffer.PerSampleAttachmentsDictionary.Key { var it = Key(); it._which = "notSync"; return it }
  public static var partialSync: CMSampleBuffer.PerSampleAttachmentsDictionary.Key { var it = Key(); it._which = "partialSync"; return it }
  init() {}
} }
extension CMSampleBuffer { public struct Error: Swift.Error, @unchecked Sendable {
  public static var allocationFailed: NSError { _missing() }
  public static var alreadyHasDataBuffer: NSError { _missing() }
  public static var arrayTooSmall: NSError { _missing() }
  public static var bufferHasNoSampleSizes: NSError { _missing() }
  public static var bufferHasNoSampleTimingInfo: NSError { _missing() }
  public static var bufferNotReady: NSError { _missing() }
  public static var cannotSubdivide: NSError { _missing() }
  public static var dataCanceled: NSError { _missing() }
  public static var dataFailed: NSError { _missing() }
  public static var invalidEntryCount: NSError { _missing() }
  public static var invalidMediaFormat: NSError { _missing() }
  public static var invalidMediaTypeForOperation: NSError { _missing() }
  public static var invalidSampleData: NSError { _missing() }
  public static var invalidated: NSError { _missing() }
  public static var requiredParameterMissing: NSError { _missing() }
  public static var sampleIndexOutOfRange: NSError { _missing() }
  public static var sampleTimingInfoInvalid: NSError { _missing() }
  init() {}
} }
extension CMSampleBuffer { public struct Flags: @unchecked Sendable {
  private var _which = ""
  public static var audioBufferListAssure16ByteAlignment: CMSampleBuffer.Flags { var it = Flags(); it._which = "audioBufferListAssure16ByteAlignment"; return it }
  init() {}
} }
extension CMSampleBuffer { public struct NotificationKey: @unchecked Sendable {
  private var _which = ""
  public static var status: CMSampleBuffer.NotificationKey { var it = NotificationKey(); it._which = "status"; return it }
  init() {}
} }
extension CMSampleBuffer { public protocol Content {
} }
extension CMSampleBuffer { public protocol ContentWithFormatDescription {
} }
extension CMSampleBuffer { public protocol MultiSampleContent {
} }
extension CMSampleBuffer { public struct HEVCTemporalInfo: @unchecked Sendable {
  public var constraintIndicatorFlags: Data? = nil
  public var levelIndex: Int = 0
  public var profileCompatibilityFlags: Data? = nil
  public var profileIndex: Int = 0
  public var profileSpace: Int = 0
  public var temporalLayerID: Int = 0
  public var tierFlag: Int = 0
  public init(temporalLayerID: Int, profileSpace: Int, tierFlag: Int, profileIndex: Int, profileCompatibilityFlags: Data? = nil, constraintIndicatorFlags: Data? = nil, levelIndex: Int) { self.temporalLayerID = temporalLayerID; self.profileSpace = profileSpace; self.tierFlag = tierFlag; self.profileIndex = profileIndex; self.profileCompatibilityFlags = profileCompatibilityFlags; self.constraintIndicatorFlags = constraintIndicatorFlags; self.levelIndex = levelIndex }
  init() {}
} }
extension CMSampleBuffer { public struct SampleAttachments: @unchecked Sendable {
  public var audioIndependentSampleDecoderRefreshCount: Int? = nil
  public var cryptorSubsampleAuxiliaryData: Data? = nil
  public var dependsOnOthers: Bool? = nil
  public var dictionaryRepresentation: [String : any Sendable] = [:]
  public var displayImmediately: Bool = false
  public var doNotDisplay: Bool = false
  public var earlierDisplayTimesAllowed: Bool? = nil
  public var hasRedundantCoding: Bool? = nil
  public var hdr10PlusPerFrameData: Data? = nil
  public var hevcStepwiseTemporalSubLayerAccess: Bool = false
  public var hevcSyncSampleNALUnitType: Int? = nil
  public var hevcTemporalInfo: CMSampleBuffer.HEVCTemporalInfo? = nil
  public var hevcTemporalSubLayerAccess: Bool = false
  public var isDependedOnByOthers: Bool? = nil
  public var isNotSync: Bool = false
  public var isPartialSync: Bool = false
  public var postDecodeProcessingMetadata: [String : any Sendable]? = nil
  public init(_ a: [String : any Sendable]) {  }
  init() {}
} }
extension CMSampleBuffer { public struct SampleProperties: @unchecked Sendable {
  private var _attachments: CMSampleBuffer.SampleAttachments?; public var attachments: CMSampleBuffer.SampleAttachments { get { _attachments ?? CMSampleBuffer.SampleAttachments() } set { _attachments = newValue } }
  public var size: Int? = nil
  private var _timing: CMSampleTimingInfo?; public var timing: CMSampleTimingInfo { get { _timing ?? CMSampleTimingInfo() } set { _timing = newValue } }
  public init(size: Int? = nil, timing: CMSampleTimingInfo, attachments: CMSampleBuffer.SampleAttachments) { self.size = size; self.timing = timing; self.attachments = attachments }
  init() {}
} }
extension CMSampleBuffer { public struct SamplePropertiesCollection: @unchecked Sendable {
  public var attachments: [CMSampleBuffer.SampleAttachments]? = nil
  public var count: Int = 0
  public var endIndex: Int = 0
  public var sizes: CMSampleBuffer.SizePerSample? = nil
  public var startIndex: Int = 0
  public var timings: CMSampleBuffer.TimingPerSample? = nil
  public init() {  }
  public init(_ a: some Collection<CMSampleBuffer.SampleProperties>) {  }
  public init(sampleCount: Int, sizes: CMSampleBuffer.SizePerSample? = nil, timings: CMSampleBuffer.TimingPerSample? = nil, attachments: [CMSampleBuffer.SampleAttachments]? = nil) { self.sizes = sizes; self.timings = timings; self.attachments = attachments }
} }
extension CMSampleBuffer { public enum ContentType: Sendable {
  case dataBuffer
  case markerOnly
  case pixelBuffer
  case sampleReference
  case taggedBuffers
} }
extension CMSampleBuffer { public enum DynamicContent: Sendable {
  case dataBuffer(CMReadOnlyDataBlockBuffer)
  case markerOnly
  case sampleReference(CMSampleDataReference)
  case taggedBuffers([CMTaggedDynamicBuffer])
} }
extension CMSampleBuffer { public enum SizePerSample: Sendable {
  case distinct([Int])
  case uniform(Int)
} }
extension CMSampleBuffer { public enum TimingPerSample: Sendable {
  case distinct([CMSampleTimingInfo])
  case sequential(startingAt: CMSampleTimingInfo)
  public static func sequential(presentationTimeOfFirstSample: CMTime, uniformDuration: CMTime, decodeTimeOfFirstSample: CMTime) -> CMSampleBuffer.TimingPerSample { _missing("sequential") }
} }
extension CMSampleTimingInfo {
}
extension CMBlockBufferCustomBlockSource {
  public init(version: UInt32, AllocateBlock: ((UnsafeMutableRawPointer?, Int) -> UnsafeMutableRawPointer?)? = nil, FreeBlock: ((UnsafeMutableRawPointer?, UnsafeMutableRawPointer, Int) -> Void)? = nil, refCon: UnsafeMutableRawPointer? = nil) { self.version = version; self.AllocateBlock = AllocateBlock; self.FreeBlock = FreeBlock; self.refCon = refCon }
}
extension CMBlockBuffer {
  public static var typeID: CFTypeID { _missing() }
  public convenience init(referencing: CMBlockBuffer) { self.init() }
  public func append(length: Int, allocator: CFAllocator? = nil, range: Range<Int>? = nil, flags: CMBlockBuffer.Flags) throws { throw _unavailable() }
  public func append(buffer: UnsafeMutableRawBufferPointer, allocator: CFAllocator? = nil, flags: CMBlockBuffer.Flags) throws { throw _unavailable() }
  public func append<T>(bufferReference: T, flags: CMBlockBuffer.Flags) throws { throw _unavailable() }
  public func assureBlockMemory() throws { throw _unavailable() }
}
extension CMBlockBuffer { public struct Error: Swift.Error, @unchecked Sendable {
  public static var badCustomBlockSource: NSError { _missing() }
  public static var badLengthParameter: NSError { _missing() }
  public static var badOffsetParameter: NSError { _missing() }
  public static var badPointerParameter: NSError { _missing() }
  public static var blockAllocationFailed: NSError { _missing() }
  public static var emptyBlockBuffer: NSError { _missing() }
  public static var insufficientSpace: NSError { _missing() }
  public static var structureAllocationFailed: NSError { _missing() }
  public static var unallocatedBlock: NSError { _missing() }
  init() {}
} }
extension CMBlockBuffer.Flags {
}
extension CMBlockBuffer { public struct Slice: @unchecked Sendable {
  init() {}
} }
public protocol CMBlockBufferProtocol {
  func copyDataBytes(to: UnsafeMutableRawBufferPointer) throws
  func dataBytes() throws -> Data
  func fillDataBytes(with: UInt8) throws
  func replaceDataBytes(with: UnsafeRawBufferPointer) throws
  var isContiguous: Bool { get }
  func makeContiguous(allocator: CFAllocator?, flags: CMBlockBuffer.Flags) throws -> CMBlockBuffer
  @discardableResult func withContiguousStorage<R>(_ a: @escaping (UnsafeRawBufferPointer) throws -> R) throws -> R
  var dataLength: Int { get }
  var startIndex: Int { get }
  var endIndex: Int { get }
  var owner: CMBlockBuffer { get }
}
extension CMBlockBufferProtocol {
  public func copyDataBytes(to: UnsafeMutableRawBufferPointer) throws { throw _unavailable() }
  public func dataBytes() throws -> Data { throw _unavailable() }
  public func fillDataBytes(with: UInt8) throws { throw _unavailable() }
  public func replaceDataBytes(with: UnsafeRawBufferPointer) throws { throw _unavailable() }
  public var isContiguous: Bool { false }
  public func makeContiguous(allocator: CFAllocator?, flags: CMBlockBuffer.Flags) throws -> CMBlockBuffer { throw _unavailable() }
  @discardableResult public func withContiguousStorage<R>(_ a: @escaping (UnsafeRawBufferPointer) throws -> R) throws -> R { throw _unavailable() }
  public var dataLength: Int { 0 }
  public var startIndex: Int { 0 }
  public var endIndex: Int { 0 }
}
public struct CMSoundDescriptionFlavor: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: CFString
  public init(rawValue: CFString) { self.rawValue = rawValue }
  public init(_ rawValue: CFString) { self.rawValue = rawValue }
}
public struct CMImageDescriptionFlavor: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: CFString
  public init(rawValue: CFString) { self.rawValue = rawValue }
  public init(_ rawValue: CFString) { self.rawValue = rawValue }
}
public struct CMMetadataDescriptionFlavor: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: CFString
  public init(rawValue: CFString) { self.rawValue = rawValue }
  public init(_ rawValue: CFString) { self.rawValue = rawValue }
}
public struct CMTextDescriptionFlavor: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: CFString
  public init(rawValue: CFString) { self.rawValue = rawValue }
  public init(_ rawValue: CFString) { self.rawValue = rawValue }
}
public struct CMTimeCodeDescriptionFlavor: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: CFString
  public init(rawValue: CFString) { self.rawValue = rawValue }
  public init(_ rawValue: CFString) { self.rawValue = rawValue }
}
public struct CMClosedCaptionDescriptionFlavor: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: CFString
  public init(rawValue: CFString) { self.rawValue = rawValue }
  public init(_ rawValue: CFString) { self.rawValue = rawValue }
}
extension CMFormatDescription {
  public static var extensionKeysCommonWithImageBuffers: [CMFormatDescription.Extensions.Key] { [] }
  public static var typeID: CFTypeID { _missing() }
  public func matchesTaggedBufferGroup(_ a: [CMTaggedBuffer]) -> Bool { _idle(); return false }
  @discardableResult public func withMagicCookie<R>(_ a: @escaping (UnsafeRawBufferPointer?) throws -> R) rethrows -> R { _missing("withMagicCookie") }
  public func cleanAperture(originIsAtTopLeft: Bool) -> CGRect { _idle(); return .zero }
  public func keyWithLocalID(_ a: OSType) -> [String : CFPropertyList]? { _idle(); return nil }
  public func defaultStyle() throws -> (localFontID: Int, bold: Bool, italic: Bool, underline: Bool, fontSize: CGFloat, colorComponents: [CGFloat]) { throw _unavailable() }
  public func defaultTextBox(originIsAtTopLeft: Bool, heightOfTextTrack: CGFloat) throws -> CGRect { throw _unavailable() }
  public func displayFlags() throws -> CMFormatDescription.Extensions.Value.TextDisplayFlags { throw _unavailable() }
  public func fontName(localFontID: Int) throws -> String { throw _unavailable() }
  public func justification() throws -> (horizontal: CMFormatDescription.Extensions.Value.TextJustification, vertical: CMFormatDescription.Extensions.Value.TextJustification) { throw _unavailable() }
  public func equalTo(_ a: CMFormatDescription, extensionKeysToIgnore: [CMFormatDescription.Extensions.Key], sampleDescriptionExtensionAtomKeysToIgnore: [String]) -> Bool { _idle(); return false }
}
extension CMFormatDescription { public struct Error: Swift.Error, @unchecked Sendable {
  public static var allocationFailed: NSError { _missing() }
  public static var invalidParameter: NSError { _missing() }
  public static var valueNotAvailable: NSError { _missing() }
  init() {}
} }
extension CMFormatDescription.MediaType {
}
extension CMFormatDescription.MediaSubType {
}
extension CMFormatDescription { public struct TimeCode: @unchecked Sendable {
  init() {}
} }
extension CMFormatDescription.TimeCode { public struct Flag: @unchecked Sendable {
  private var _which = ""
  public static var dropFrame: CMFormatDescription.TimeCode.Flag { var it = Flag(); it._which = "dropFrame"; return it }
  public static var negTimesOK: CMFormatDescription.TimeCode.Flag { var it = Flag(); it._which = "negTimesOK"; return it }
  public static var twentyFourHourMax: CMFormatDescription.TimeCode.Flag { var it = Flag(); it._which = "twentyFourHourMax"; return it }
  init() {}
} }
extension CMFormatDescription { public struct EqualityMask: @unchecked Sendable {
  private var _which = ""
  public static var all: CMFormatDescription.EqualityMask { var it = EqualityMask(); it._which = "all"; return it }
  public static var channelLayout: CMFormatDescription.EqualityMask { var it = EqualityMask(); it._which = "channelLayout"; return it }
  public static var extensions: CMFormatDescription.EqualityMask { var it = EqualityMask(); it._which = "extensions"; return it }
  public static var magicCookie: CMFormatDescription.EqualityMask { var it = EqualityMask(); it._which = "magicCookie"; return it }
  public static var streamBasicDescription: CMFormatDescription.EqualityMask { var it = EqualityMask(); it._which = "streamBasicDescription"; return it }
  init() {}
} }
extension CMFormatDescription { public struct Extensions: @unchecked Sendable {
  public init() {  }
  public init(base: [CFString : CFPropertyList]? = nil) {  }
} }
extension CMFormatDescription.Extensions { public struct Key: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: CFString
  public init(rawValue: CFString) { self.rawValue = rawValue }
} }
extension CMFormatDescription.Extensions { public struct Value: @unchecked Sendable {
  private var _propertyListRepresentation: CFPropertyList?; public var propertyListRepresentation: CFPropertyList { get { _propertyListRepresentation ?? _missing() } set { _propertyListRepresentation = newValue } }
  public init(_ a: CFPropertyList) {  }
  init() {}
  public static func alphaChannelMode(_ a: CMFormatDescription.Extensions.Value.AlphaChannelMode) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func chromaLocation(_ a: CMFormatDescription.Extensions.Value.ChromaLocation) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func cleanAperture(width: (numerator: Int, denominator: Int), height: (numerator: Int, denominator: Int), horizontalOffet: (numerator: Int, denominator: Int), verticalOffset: (numerator: Int, denominator: Int)) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func cleanAperture<Width, Height, Horizontal, Vertical>(width: Width, height: Height, horizontalOffet: Horizontal, verticalOffset: Vertical) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func colorPrimaries(_ a: CMFormatDescription.Extensions.Value.ColorPrimaries) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func data(_ a: CFData) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func fieldDetail(_ a: CMFormatDescription.Extensions.Value.FieldDetail) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func fontTable(_ a: [Int : String]) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func mobile3GPPTextColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func mobile3GPPTextDefaultStyle(startChar: Int, endChar: Int, localFontID: Int, fontFace: CMFormatDescription.Extensions.Value.FontFace, fontSize: Int, foregroundColor: CMFormatDescription.Extensions.Value) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func mpeg2VideoProfile(_ a: CMFormatDescription.Extensions.Value.MPEG2VideoProfile) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func number<T>(_ a: T) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func pixelAspectRatio<Horizontal, Vertical>(horizontalSpacing: Horizontal, verticalSpacing: Vertical) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func qtTextColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func qtTextDefaultStyle(startChar: Int, height: Int, ascent: Int, localFontID: Int, fontFace: CMFormatDescription.Extensions.Value.FontFace, fontSize: Int, foregroundColor: CMFormatDescription.Extensions.Value, defaultFontName: String? = nil) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func sourceReferenceName(value: String, langCode: Int) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func string(_ a: String) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func string(_ a: CFString) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func textDisplayFlags(_ a: Set<CMFormatDescription.Extensions.Value.TextDisplayFlags>) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func textJustification(_ a: CMFormatDescription.Extensions.Value.TextJustification) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func textRect(top: Int, left: Int, bottom: Int, right: Int) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func transferFunction(_ a: CMFormatDescription.Extensions.Value.TransferFunction) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func vendor(_ a: CMFormatDescription.Extensions.Value.Vendor) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func vendor(_ a: String) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func yCbCrMatrix(_ a: CMFormatDescription.Extensions.Value.YCbCrMatrix) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func cameraCalibrationDataLensCollection(_ a: CMFormatDescription.Extensions.Value.CameraCalibrationDataLensCollection) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func heroEye(_ a: CMFormatDescription.Extensions.Value.HeroEye) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func logTransferFunction(_ a: CMFormatDescription.Extensions.Value.LogTransferFunction) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func projectionKind(_ a: CMFormatDescription.Extensions.Value.ProjectionKind) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
  public static func viewPackingKind(_ a: CMFormatDescription.Extensions.Value.ViewPackingKind) -> CMFormatDescription.Extensions.Value { _idle(); return CMFormatDescription.Extensions.Value() }
} }
extension CMFormatDescription.Extensions.Value { public struct AlphaChannelMode: @unchecked Sendable {
  private var _which = ""
  public static var premultipliedAlpha: CMFormatDescription.Extensions.Value.AlphaChannelMode { var it = AlphaChannelMode(); it._which = "premultipliedAlpha"; return it }
  public static var straightAlpha: CMFormatDescription.Extensions.Value.AlphaChannelMode { var it = AlphaChannelMode(); it._which = "straightAlpha"; return it }
  init() {}
} }
extension CMFormatDescription.Extensions.Value { public struct ChromaLocation: @unchecked Sendable {
  private var _which = ""
  public static var bottom: CMFormatDescription.Extensions.Value.ChromaLocation { var it = ChromaLocation(); it._which = "bottom"; return it }
  public static var bottomLeft: CMFormatDescription.Extensions.Value.ChromaLocation { var it = ChromaLocation(); it._which = "bottomLeft"; return it }
  public static var center: CMFormatDescription.Extensions.Value.ChromaLocation { var it = ChromaLocation(); it._which = "center"; return it }
  public static var dv420: CMFormatDescription.Extensions.Value.ChromaLocation { var it = ChromaLocation(); it._which = "dv420"; return it }
  public static var left: CMFormatDescription.Extensions.Value.ChromaLocation { var it = ChromaLocation(); it._which = "left"; return it }
  public static var top: CMFormatDescription.Extensions.Value.ChromaLocation { var it = ChromaLocation(); it._which = "top"; return it }
  public static var topLeft: CMFormatDescription.Extensions.Value.ChromaLocation { var it = ChromaLocation(); it._which = "topLeft"; return it }
  init() {}
} }
extension CMFormatDescription.Extensions.Value { public struct ColorPrimaries: @unchecked Sendable {
  private var _which = ""
  public static var dci_P3: CMFormatDescription.Extensions.Value.ColorPrimaries { var it = ColorPrimaries(); it._which = "dci_P3"; return it }
  public static var ebu_3213: CMFormatDescription.Extensions.Value.ColorPrimaries { var it = ColorPrimaries(); it._which = "ebu_3213"; return it }
  public static var itu_R_2020: CMFormatDescription.Extensions.Value.ColorPrimaries { var it = ColorPrimaries(); it._which = "itu_R_2020"; return it }
  public static var itu_R_709_2: CMFormatDescription.Extensions.Value.ColorPrimaries { var it = ColorPrimaries(); it._which = "itu_R_709_2"; return it }
  public static var p22: CMFormatDescription.Extensions.Value.ColorPrimaries { var it = ColorPrimaries(); it._which = "p22"; return it }
  public static var p3_D65: CMFormatDescription.Extensions.Value.ColorPrimaries { var it = ColorPrimaries(); it._which = "p3_D65"; return it }
  public static var smpte_C: CMFormatDescription.Extensions.Value.ColorPrimaries { var it = ColorPrimaries(); it._which = "smpte_C"; return it }
  init() {}
} }
extension CMFormatDescription.Extensions.Value { public struct FieldDetail: @unchecked Sendable {
  private var _which = ""
  public static var spatialFirstLineEarly: CMFormatDescription.Extensions.Value.FieldDetail { var it = FieldDetail(); it._which = "spatialFirstLineEarly"; return it }
  public static var spatialFirstLineLate: CMFormatDescription.Extensions.Value.FieldDetail { var it = FieldDetail(); it._which = "spatialFirstLineLate"; return it }
  public static var temporalBottomFirst: CMFormatDescription.Extensions.Value.FieldDetail { var it = FieldDetail(); it._which = "temporalBottomFirst"; return it }
  public static var temporalTopFirst: CMFormatDescription.Extensions.Value.FieldDetail { var it = FieldDetail(); it._which = "temporalTopFirst"; return it }
  init() {}
} }
extension CMFormatDescription.Extensions.Value { public struct FontFace: @unchecked Sendable {
  private var _which = ""
  public static var all: CMFormatDescription.Extensions.Value.FontFace { var it = FontFace(); it._which = "all"; return it }
  public static var bold: CMFormatDescription.Extensions.Value.FontFace { var it = FontFace(); it._which = "bold"; return it }
  public static var italic: CMFormatDescription.Extensions.Value.FontFace { var it = FontFace(); it._which = "italic"; return it }
  public static var underline: CMFormatDescription.Extensions.Value.FontFace { var it = FontFace(); it._which = "underline"; return it }
  init() {}
} }
extension CMFormatDescription.Extensions.Value { public struct MPEG2VideoProfile: OptionSet, @unchecked Sendable {
  public let rawValue: Int32
  public init(rawValue: Int32) { self.rawValue = rawValue }
  public static let hdv_1080i50 = MPEG2VideoProfile(rawValue: 1 << 0)
  public static let hdv_1080i60 = MPEG2VideoProfile(rawValue: 1 << 1)
  public static let hdv_1080p24 = MPEG2VideoProfile(rawValue: 1 << 2)
  public static let hdv_1080p25 = MPEG2VideoProfile(rawValue: 1 << 3)
  public static let hdv_1080p30 = MPEG2VideoProfile(rawValue: 1 << 4)
  public static let hdv_720p24 = MPEG2VideoProfile(rawValue: 1 << 5)
  public static let hdv_720p25 = MPEG2VideoProfile(rawValue: 1 << 6)
  public static let hdv_720p30 = MPEG2VideoProfile(rawValue: 1 << 7)
  public static let hdv_720p50 = MPEG2VideoProfile(rawValue: 1 << 8)
  public static let hdv_720p60 = MPEG2VideoProfile(rawValue: 1 << 9)
  public static let xdcam_EX_1080i50_VBR35 = MPEG2VideoProfile(rawValue: 1 << 10)
  public static let xdcam_EX_1080i60_VBR35 = MPEG2VideoProfile(rawValue: 1 << 11)
  public static let xdcam_EX_1080p24_VBR35 = MPEG2VideoProfile(rawValue: 1 << 12)
  public static let xdcam_EX_1080p25_VBR35 = MPEG2VideoProfile(rawValue: 1 << 13)
  public static let xdcam_EX_1080p30_VBR35 = MPEG2VideoProfile(rawValue: 1 << 14)
  public static let xdcam_EX_720p24_VBR35 = MPEG2VideoProfile(rawValue: 1 << 15)
  public static let xdcam_EX_720p25_VBR35 = MPEG2VideoProfile(rawValue: 1 << 16)
  public static let xdcam_EX_720p30_VBR35 = MPEG2VideoProfile(rawValue: 1 << 17)
  public static let xdcam_EX_720p50_VBR35 = MPEG2VideoProfile(rawValue: 1 << 18)
  public static let xdcam_EX_720p60_VBR35 = MPEG2VideoProfile(rawValue: 1 << 19)
  public static let xdcam_HD422_1080i50_CBR50 = MPEG2VideoProfile(rawValue: 1 << 20)
  public static let xdcam_HD422_1080i60_CBR50 = MPEG2VideoProfile(rawValue: 1 << 21)
  public static let xdcam_HD422_1080p24_CBR50 = MPEG2VideoProfile(rawValue: 1 << 22)
  public static let xdcam_HD422_1080p25_CBR50 = MPEG2VideoProfile(rawValue: 1 << 23)
  public static let xdcam_HD422_1080p30_CBR50 = MPEG2VideoProfile(rawValue: 1 << 24)
  public static let xdcam_HD422_540p = MPEG2VideoProfile(rawValue: 1 << 25)
  public static let xdcam_HD422_720p24_CBR50 = MPEG2VideoProfile(rawValue: 1 << 26)
  public static let xdcam_HD422_720p25_CBR50 = MPEG2VideoProfile(rawValue: 1 << 27)
  public static let xdcam_HD422_720p30_CBR50 = MPEG2VideoProfile(rawValue: 1 << 28)
  public static let xdcam_HD422_720p50_CBR50 = MPEG2VideoProfile(rawValue: 1 << 29)
  public static let xdcam_HD422_720p60_CBR50 = MPEG2VideoProfile(rawValue: 1 << 30)
  public static let xdcam_HD_1080i50_VBR35 = MPEG2VideoProfile(rawValue: 1 << 31)
  public static let xdcam_HD_1080i60_VBR35 = MPEG2VideoProfile(rawValue: 1 << 32)
  public static let xdcam_HD_1080p24_VBR35 = MPEG2VideoProfile(rawValue: 1 << 33)
  public static let xdcam_HD_1080p25_VBR35 = MPEG2VideoProfile(rawValue: 1 << 34)
  public static let xdcam_HD_1080p30_VBR35 = MPEG2VideoProfile(rawValue: 1 << 35)
  public static let xdcam_HD_540p = MPEG2VideoProfile(rawValue: 1 << 36)
  public static let xf = MPEG2VideoProfile(rawValue: 1 << 37)
} }
extension CMFormatDescription.Extensions.Value { public struct TextDisplayFlags: Hashable, @unchecked Sendable {
  private var _which = ""
  public static var allSubtitlesForced: CMFormatDescription.Extensions.Value.TextDisplayFlags { var it = TextDisplayFlags(); it._which = "allSubtitlesForced"; return it }
  public static var continuousKaraoke: CMFormatDescription.Extensions.Value.TextDisplayFlags { var it = TextDisplayFlags(); it._which = "continuousKaraoke"; return it }
  public static var fillTextRegion: CMFormatDescription.Extensions.Value.TextDisplayFlags { var it = TextDisplayFlags(); it._which = "fillTextRegion"; return it }
  public static var forcedSubtitlesPresent: CMFormatDescription.Extensions.Value.TextDisplayFlags { var it = TextDisplayFlags(); it._which = "forcedSubtitlesPresent"; return it }
  public static var obeySubtitleFormatting: CMFormatDescription.Extensions.Value.TextDisplayFlags { var it = TextDisplayFlags(); it._which = "obeySubtitleFormatting"; return it }
  public static var scrollDirectionMask: CMFormatDescription.Extensions.Value.TextDisplayFlags { var it = TextDisplayFlags(); it._which = "scrollDirectionMask"; return it }
  public static var scrollDirection_bottomToTop: CMFormatDescription.Extensions.Value.TextDisplayFlags { var it = TextDisplayFlags(); it._which = "scrollDirection_bottomToTop"; return it }
  public static var scrollDirection_leftToRight: CMFormatDescription.Extensions.Value.TextDisplayFlags { var it = TextDisplayFlags(); it._which = "scrollDirection_leftToRight"; return it }
  public static var scrollDirection_rightToLeft: CMFormatDescription.Extensions.Value.TextDisplayFlags { var it = TextDisplayFlags(); it._which = "scrollDirection_rightToLeft"; return it }
  public static var scrollDirection_topToBottom: CMFormatDescription.Extensions.Value.TextDisplayFlags { var it = TextDisplayFlags(); it._which = "scrollDirection_topToBottom"; return it }
  public static var scrollIn: CMFormatDescription.Extensions.Value.TextDisplayFlags { var it = TextDisplayFlags(); it._which = "scrollIn"; return it }
  public static var scrollOut: CMFormatDescription.Extensions.Value.TextDisplayFlags { var it = TextDisplayFlags(); it._which = "scrollOut"; return it }
  public static var writeTextVertically: CMFormatDescription.Extensions.Value.TextDisplayFlags { var it = TextDisplayFlags(); it._which = "writeTextVertically"; return it }
  init() {}
} }
extension CMFormatDescription.Extensions.Value { public struct TextJustification: @unchecked Sendable {
  private var _which = ""
  public static var bottom: CMFormatDescription.Extensions.Value.TextJustification { var it = TextJustification(); it._which = "bottom"; return it }
  public static var centered: CMFormatDescription.Extensions.Value.TextJustification { var it = TextJustification(); it._which = "centered"; return it }
  public static var left: CMFormatDescription.Extensions.Value.TextJustification { var it = TextJustification(); it._which = "left"; return it }
  public static var right: CMFormatDescription.Extensions.Value.TextJustification { var it = TextJustification(); it._which = "right"; return it }
  public static var top: CMFormatDescription.Extensions.Value.TextJustification { var it = TextJustification(); it._which = "top"; return it }
  init() {}
} }
extension CMFormatDescription.Extensions.Value { public struct TransferFunction: @unchecked Sendable {
  private var _which = ""
  public static var itu_R_2020: CMFormatDescription.Extensions.Value.TransferFunction { var it = TransferFunction(); it._which = "itu_R_2020"; return it }
  public static var itu_R_2100_HLG: CMFormatDescription.Extensions.Value.TransferFunction { var it = TransferFunction(); it._which = "itu_R_2100_HLG"; return it }
  public static var itu_R_709_2: CMFormatDescription.Extensions.Value.TransferFunction { var it = TransferFunction(); it._which = "itu_R_709_2"; return it }
  public static var linear: CMFormatDescription.Extensions.Value.TransferFunction { var it = TransferFunction(); it._which = "linear"; return it }
  public static var sRGB: CMFormatDescription.Extensions.Value.TransferFunction { var it = TransferFunction(); it._which = "sRGB"; return it }
  public static var smpte_240M_1995: CMFormatDescription.Extensions.Value.TransferFunction { var it = TransferFunction(); it._which = "smpte_240M_1995"; return it }
  public static var smpte_ST_2084_PQ: CMFormatDescription.Extensions.Value.TransferFunction { var it = TransferFunction(); it._which = "smpte_ST_2084_PQ"; return it }
  public static var smpte_ST_428_1: CMFormatDescription.Extensions.Value.TransferFunction { var it = TransferFunction(); it._which = "smpte_ST_428_1"; return it }
  public static var useGamma: CMFormatDescription.Extensions.Value.TransferFunction { var it = TransferFunction(); it._which = "useGamma"; return it }
  init() {}
} }
extension CMFormatDescription.Extensions.Value { public struct Vendor: @unchecked Sendable {
  private var _which = ""
  public static var apple: CMFormatDescription.Extensions.Value.Vendor { var it = Vendor(); it._which = "apple"; return it }
  init() {}
} }
extension CMFormatDescription.Extensions.Value { public struct YCbCrMatrix: @unchecked Sendable {
  private var _which = ""
  public static var itu_R_2020: CMFormatDescription.Extensions.Value.YCbCrMatrix { var it = YCbCrMatrix(); it._which = "itu_R_2020"; return it }
  public static var itu_R_601_4: CMFormatDescription.Extensions.Value.YCbCrMatrix { var it = YCbCrMatrix(); it._which = "itu_R_601_4"; return it }
  public static var itu_R_709_2: CMFormatDescription.Extensions.Value.YCbCrMatrix { var it = YCbCrMatrix(); it._which = "itu_R_709_2"; return it }
  public static var smpted_240M_1995: CMFormatDescription.Extensions.Value.YCbCrMatrix { var it = YCbCrMatrix(); it._which = "smpted_240M_1995"; return it }
  init() {}
} }
extension CMFormatDescription.Extensions.Value { public struct ContentColorVolume: @unchecked Sendable {
  public var averageLuminance: UInt32? = nil
  public var colorPrimaries: CMFormatDescription.Extensions.Value.ContentColorVolume.ColorPrimaries? = nil
  public var maximumLuminance: UInt32? = nil
  public var minimumLuminance: UInt32? = nil
  public init(colorPrimaries: CMFormatDescription.Extensions.Value.ContentColorVolume.ColorPrimaries? = nil, minimumLuminance: UInt32? = nil, maximumLuminance: UInt32? = nil, averageLuminance: UInt32? = nil) { self.colorPrimaries = colorPrimaries; self.minimumLuminance = minimumLuminance; self.maximumLuminance = maximumLuminance; self.averageLuminance = averageLuminance }
  init() {}
} }
extension CMFormatDescription.Extensions.Value.ContentColorVolume { public struct ColorPrimaries: @unchecked Sendable {
  private var _x: CMFormatDescription.Extensions.Value.ContentColorVolume.ColorVolume?; public var x: CMFormatDescription.Extensions.Value.ContentColorVolume.ColorVolume { get { _x ?? CMFormatDescription.Extensions.Value.ContentColorVolume.ColorVolume() } set { _x = newValue } }
  private var _y: CMFormatDescription.Extensions.Value.ContentColorVolume.ColorVolume?; public var y: CMFormatDescription.Extensions.Value.ContentColorVolume.ColorVolume { get { _y ?? CMFormatDescription.Extensions.Value.ContentColorVolume.ColorVolume() } set { _y = newValue } }
  public init(x: CMFormatDescription.Extensions.Value.ContentColorVolume.ColorVolume, y: CMFormatDescription.Extensions.Value.ContentColorVolume.ColorVolume) { self.x = x; self.y = y }
  init() {}
} }
extension CMFormatDescription.Extensions.Value.ContentColorVolume { public struct ColorVolume: @unchecked Sendable {
  public var blue: Int32 = 0
  public var green: Int32 = 0
  public var red: Int32 = 0
  public init(green: Int32, blue: Int32, red: Int32) { self.green = green; self.blue = blue; self.red = red }
  init() {}
} }
extension CMFormatDescription.Extensions.Value { public struct HeroEye: @unchecked Sendable {
  private var _which = ""
  public static var left: CMFormatDescription.Extensions.Value.HeroEye { var it = HeroEye(); it._which = "left"; return it }
  public static var right: CMFormatDescription.Extensions.Value.HeroEye { var it = HeroEye(); it._which = "right"; return it }
  init() {}
} }
extension CMFormatDescription.Extensions.Value { public struct LogTransferFunction: @unchecked Sendable {
  private var _which = ""
  public static var appleLog: CMFormatDescription.Extensions.Value.LogTransferFunction { var it = LogTransferFunction(); it._which = "appleLog"; return it }
  public static var appleLog2: CMFormatDescription.Extensions.Value.LogTransferFunction { var it = LogTransferFunction(); it._which = "appleLog2"; return it }
  init() {}
} }
extension CMFormatDescription.Extensions.Value { public struct ProjectionKind: @unchecked Sendable {
  private var _which = ""
  public static var appleImmersiveVideo: CMFormatDescription.Extensions.Value.ProjectionKind { var it = ProjectionKind(); it._which = "appleImmersiveVideo"; return it }
  public static var equirectangular: CMFormatDescription.Extensions.Value.ProjectionKind { var it = ProjectionKind(); it._which = "equirectangular"; return it }
  public static var halfEquirectangular: CMFormatDescription.Extensions.Value.ProjectionKind { var it = ProjectionKind(); it._which = "halfEquirectangular"; return it }
  public static var parametricImmersive: CMFormatDescription.Extensions.Value.ProjectionKind { var it = ProjectionKind(); it._which = "parametricImmersive"; return it }
  public static var rectilinear: CMFormatDescription.Extensions.Value.ProjectionKind { var it = ProjectionKind(); it._which = "rectilinear"; return it }
  init() {}
} }
extension CMFormatDescription.Extensions.Value { public struct ViewPackingKind: @unchecked Sendable {
  private var _which = ""
  public static var overUnder: CMFormatDescription.Extensions.Value.ViewPackingKind { var it = ViewPackingKind(); it._which = "overUnder"; return it }
  public static var sideBySide: CMFormatDescription.Extensions.Value.ViewPackingKind { var it = ViewPackingKind(); it._which = "sideBySide"; return it }
  init() {}
} }
extension CMFormatDescription.Extensions.Value { public enum CameraCalibrationDataLensCollection: Sendable {
  case mono(CMFormatDescription.Extensions.Value.CameraCalibrationDataLensCollection.Calibration)
  case stereo(left: CMFormatDescription.Extensions.Value.CameraCalibrationDataLensCollection.Calibration, right: CMFormatDescription.Extensions.Value.CameraCalibrationDataLensCollection.Calibration)
} }
extension CMFormatDescription.Extensions.Value.CameraCalibrationDataLensCollection { public struct Calibration: @unchecked Sendable {
  public var algorithmKind: CMFormatDescription.Extensions.Value.CameraCalibrationDataLensCollection.AlgorithmKind = .parametric
  public var distortionCoefficients: SIMD4<Float> = .zero
  public var domain: CMFormatDescription.Extensions.Value.CameraCalibrationDataLensCollection.LensDomain = .color
  public var extrinsicOrientationQuaternion: SIMD3<Float> = .zero
  public var extrinsicOriginSource: CMFormatDescription.Extensions.Value.CameraCalibrationDataLensCollection.ExtrinsicOriginSource = .stereoCameraSystemBaseline
  public var identifier: Int32 = 0
  public var intrinsicMatrixProjectionOffset: Float = 0
  public var intrinsicMatrixReferenceDimensions: CGSize = .zero
  public var radialAngleLimit: Float = 0
  public var role: CMFormatDescription.Extensions.Value.CameraCalibrationDataLensCollection.LensRole = .left
  public var xFrameAdjustmentsPolynomial: SIMD3<Float> = .zero
  public var yFrameAdjustmentsPolynomial: SIMD3<Float> = .zero
  init() {}
} }
extension CMFormatDescription.Extensions.Value.CameraCalibrationDataLensCollection { public enum AlgorithmKind: Sendable {
  case parametric
} }
extension CMFormatDescription.Extensions.Value.CameraCalibrationDataLensCollection { public enum ExtrinsicOriginSource: Sendable {
  case stereoCameraSystemBaseline
} }
extension CMFormatDescription.Extensions.Value.CameraCalibrationDataLensCollection { public enum LensDomain: Sendable {
  case color
} }
extension CMFormatDescription.Extensions.Value.CameraCalibrationDataLensCollection { public enum LensRole: Sendable {
  case left
  case mono
  case right
} }
extension CMFormatDescription { public struct ParameterSetCollection: @unchecked Sendable {
  init() {}
} }
extension CMVideoDimensions {
}
public protocol CMAttachmentBearerProtocol {
  var attachments: CMAttachmentBearerAttachments { get }
  func propagateAttachments<T>(to: T)
}
extension CMAttachmentBearerProtocol {
  public func propagateAttachments<T>(to: T) {  }
}
public struct CMAttachmentBearerAttachments: @unchecked Sendable {
  public var propagated: [String : Any] = [:]
  public var nonPropagated: [String : Any] = [:]
  init() {}
  public func merge(_ a: [String : Any], mode: CMAttachmentBearerAttachments.Mode) { _idle() }
  public func removeAll() { _idle() }
}
extension CMAttachmentBearerAttachments { public enum Value: Sendable {
  public var value: Any { () }
  public var mode: CMAttachmentBearerAttachments.Mode { .shouldPropagate }
} }
extension CMAttachmentBearerAttachments { public enum Mode: Sendable {
  case shouldPropagate
  case shouldNotPropagate
} }
public struct CMTaggedBuffer: @unchecked Sendable {
  public var tags: [CMTag] = []
  private var _buffer: CMTaggedBuffer.Buffer?; public var buffer: CMTaggedBuffer.Buffer { get { _buffer ?? _missing() } set { _buffer = newValue } }
  public init(tags: [CMTag], buffer: CMTaggedBuffer.Buffer) { self.tags = tags; self.buffer = buffer }
  public init(tags: [CMTag], sampleBuffer: CMSampleBuffer) { self.tags = tags }
  public init(tags: [CMTag], pixelBuffer: CVPixelBuffer) { self.tags = tags }
  init() {}
}
extension CMTaggedBuffer { public enum Buffer: Sendable {
  case pixelBuffer(CVPixelBuffer)
  case sampleBuffer(CMSampleBuffer)
} }
public struct CMMutableDataBlockBuffer: @unchecked Sendable {
  public var count: Int = 0
  public var endIndex: Int = 0
  public var isContiguous: Bool = false
  public var isEmpty: Bool = false
  public var startIndex: Int = 0
  public init(copying: UnsafePointer<AudioBufferList>, blockSource: CMMutableDataBlockBuffer.BlockSource? = nil) {  }
  public init(count: Int, blockSource: CMMutableDataBlockBuffer.BlockSource? = nil) { self.count = count }
  public init(subBlockCapacity: Int, blockSource: CMMutableDataBlockBuffer.BlockSource? = nil) {  }
  public init(unsafeBlockBuffer: CMBlockBuffer) {  }
  init() {}
  public func append(referenceOf: CMMutableDataBlockBuffer, range: Range<Int>? = nil, optimizeDepth: Bool) { _idle() }
  public func copyBytes(to: UnsafeMutableRawBufferPointer) { _idle() }
  public func copyBytes<R>(to: UnsafeMutableRawBufferPointer, from: R) { _idle() }
  public func extend(by: Int) { _idle() }
  public func isRangeContiguous(_ a: Range<Int>) -> Bool { _idle(); return false }
  public func replaceAll(repeating: UInt8) { _idle() }
  public func replaceAll(with: UnsafeRawBufferPointer) { _idle() }
  public func replaceAll(with: some DataProtocol) { _idle() }
  public func replaceSubrange(_ a: Range<Int>, repeating: UInt8) { _idle() }
  public func replaceSubrange(_ a: Range<Int>, with: some DataProtocol) { _idle() }
  public func replaceSubrange(_ a: Range<Int>, with: UnsafeRawBufferPointer) { _idle() }
  @discardableResult public func withContiguousMutableStorageIfAvailable<R>(in a: Range<Int>? = nil, _ b: @escaping (UnsafeMutableRawBufferPointer) throws -> R) rethrows -> R? { _idle(); return nil }
  @discardableResult public func withContiguousStorageIfAvailable<R>(in a: Range<Int>? = nil, _ b: @escaping (UnsafeRawBufferPointer) throws -> R) rethrows -> R? { _idle(); return nil }
  @discardableResult public func withUnsafeBlockBuffer<R>(_ a: @escaping (CMBlockBuffer) throws -> R) rethrows -> R { _missing("withUnsafeBlockBuffer") }
  @discardableResult public func withUnsafeBlockRegions<R>(_ a: @escaping ([CMReadOnlyDataBlockBuffer.BlockRegion]) throws -> R) rethrows -> R { _missing("withUnsafeBlockRegions") }
  @discardableResult public func withUnsafeMutableBlockRegions<R>(_ a: @escaping ([CMMutableDataBlockBuffer.BlockRegion]) throws -> R) rethrows -> R { _missing("withUnsafeMutableBlockRegions") }
}
extension CMMutableDataBlockBuffer { open class MemoryPool: NSObject, @unchecked Sendable {
  public convenience init(ageOutDuration: TimeInterval) { self.init() }
  open func flush() { _idle() }
  open func makeBlockBuffer(copying: UnsafePointer<AudioBufferList>) -> CMMutableDataBlockBuffer { _idle(); return CMMutableDataBlockBuffer() }
  open func makeBlockBuffer(count: Int) -> CMMutableDataBlockBuffer { _idle(); return CMMutableDataBlockBuffer() }
} }
extension CMMutableDataBlockBuffer { public struct BlockRegion: @unchecked Sendable {
  public var count: Int = 0
  public var endIndex: Int = 0
  public var startIndex: Int = 0
  init() {}
  @discardableResult public func withUnsafeBytes<ResultType>(_ a: @escaping (UnsafeRawBufferPointer) throws -> ResultType) rethrows -> ResultType { _missing("withUnsafeBytes") }
  @discardableResult public func withUnsafeMutableBytes<ResultType>(_ a: @escaping (UnsafeMutableRawBufferPointer) throws -> ResultType) rethrows -> ResultType { _missing("withUnsafeMutableBytes") }
} }
extension CMMutableDataBlockBuffer { public struct BlockSource: @unchecked Sendable {
  private var _allocate: ((Int) -> UnsafeMutableRawBufferPointer)?; public var allocate: (Int) -> UnsafeMutableRawBufferPointer { get { _allocate ?? _missing() } set { _allocate = newValue } }
  private var _deallocate: ((UnsafeMutableRawBufferPointer) -> Void)?; public var deallocate: (UnsafeMutableRawBufferPointer) -> Void { get { _deallocate ?? _missing() } set { _deallocate = newValue } }
  public init(allocate: @escaping (Int) -> UnsafeMutableRawBufferPointer, deallocate: @escaping (UnsafeMutableRawBufferPointer) -> Void) { self.allocate = allocate; self.deallocate = deallocate }
  init() {}
} }
public struct CMReadOnlyDataBlockBuffer: @unchecked Sendable {
  public var isContiguous: Bool = false
  public var count: Int = 0
  public var isEmpty: Bool = false
  public var regions: [CMReadOnlyDataBlockBuffer.BlockRegion] = []
  public var endIndex: Int = 0
  private var _indices: Range<Int>?; public var indices: Range<Int> { get { _indices ?? _missing() } set { _indices = newValue } }
  public var startIndex: Int = 0
  public init(_ a: CMMutableDataBlockBuffer) {  }
  public init(_ a: DispatchData) {  }
  public init(_ a: Data) {  }
  public init(subBlockCapacity: Int) {  }
  public init(unsafeBlockBuffer: CMBlockBuffer) {  }
  init() {}
  public func append(referenceOf: CMReadOnlyDataBlockBuffer, optimizeDepth: Bool) { _idle() }
  public func append(referenceOf: CMMutableDataBlockBuffer, optimizeDepth: Bool) { _idle() }
  @discardableResult public func withContiguousStorageIfAvailable<R>(_ a: @escaping (UnsafeRawBufferPointer) throws -> R) rethrows -> R? { _idle(); return nil }
  @discardableResult public func withUnsafeBlockBuffer<R>(_ a: @escaping (CMBlockBuffer) throws -> R) rethrows -> R { _missing("withUnsafeBlockBuffer") }
  @discardableResult public func withContiguousStorageIfAvailable<R>(_ a: @escaping (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R? { _idle(); return nil }
}
extension CMReadOnlyDataBlockBuffer { public struct BlockRegion: @unchecked Sendable {
  public var count: Int = 0
  public var endIndex: Int = 0
  public var startIndex: Int = 0
  init() {}
  @discardableResult public func withContiguousStorageIfAvailable<R>(_ a: @escaping (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R? { _idle(); return nil }
  @discardableResult public func withUnsafeBytes<ResultType>(_ a: @escaping (UnsafeRawBufferPointer) throws -> ResultType) rethrows -> ResultType { _missing("withUnsafeBytes") }
} }
public struct CMReadySampleBuffer: @unchecked Sendable {
  public var audioStreamPacketDescriptions: [AudioStreamPacketDescription]? = nil
  private var _content: CMSampleDataReference?; public var content: CMSampleDataReference { get { _content ?? CMSampleDataReference() } set { _content = newValue } }
  public var contentType: CMSampleBuffer.ContentType = .dataBuffer
  public var decodeTimeStamp: CMTime = .invalid
  public var duration: CMTime = .invalid
  public var markerTimeStamp: CMTime = .invalid
  public var outputDecodeTimeStamp: CMTime = .invalid
  public var outputDuration: CMTime = .invalid
  public var outputPresentationTimeStamp: CMTime = .invalid
  public var outputSampleTimings: CMSampleBuffer.TimingPerSample? = nil
  public var presentationTimeStamp: CMTime = .invalid
  private var _sampleAttachments: CMSampleBuffer.SampleAttachments?; public var sampleAttachments: CMSampleBuffer.SampleAttachments { get { _sampleAttachments ?? CMSampleBuffer.SampleAttachments() } set { _sampleAttachments = newValue } }
  public var sampleCount: Int = 0
  private var _sampleProperties: CMSampleBuffer.SamplePropertiesCollection?; public var sampleProperties: CMSampleBuffer.SamplePropertiesCollection { get { _sampleProperties ?? CMSampleBuffer.SamplePropertiesCollection() } set { _sampleProperties = newValue } }
  public var totalSampleSize: Int = 0
  public init(markerAt: CMTime, duration: CMTime) { self.duration = duration }
  public init(unsafeBuffer: CMSampleBuffer) {  }
  public init(unsafeMarkerOnlySampleBuffer: CMSampleBuffer) {  }
  public init(unsafeSampleDataReferenceBuffer: CMSampleBuffer) {  }
  public init(unsafeWithDataBuffer: CMSampleBuffer) {  }
  public init(unsafeWithPixelBuffer: CMSampleBuffer) {  }
  public init(unsafeWithTaggedBuffers: CMSampleBuffer) {  }
  init() {}
  public func copyPCMData(fromRange: Range<Int>, into: UnsafeMutablePointer<AudioBufferList>) throws { throw _unavailable() }
  @discardableResult public func withUnsafeSampleBuffer<R>(_ a: @escaping (CMSampleBuffer) throws -> R) rethrows -> R { _missing("withUnsafeSampleBuffer") }
}
public struct CMSampleDataReference: @unchecked Sendable {
  public var byteOffset: Int = 0
  public var containerLocation: URL = URL(fileURLWithPath: "/")
  public init(containerLocation: URL, byteOffset: Int) { self.containerLocation = containerLocation; self.byteOffset = byteOffset }
  init() {}
}
public struct CMTaggedDynamicBuffer: @unchecked Sendable {
  public var tags: [CMTag] = []
  public init(unsafeBuffer: CMTaggedBuffer) {  }
  init() {}
  @discardableResult public func withUnsafeTaggedBuffer<R>(_ a: @escaping (CMTaggedBuffer) throws -> R) rethrows -> R { _missing("withUnsafeTaggedBuffer") }
}
extension CMTaggedDynamicBuffer { public enum Content: Sendable {
} }
extension CMTime {
}
extension CMTimeFlags {
}
extension CMTimeRange {
}
extension CMTimeMapping {
}
open class CMClock: NSObject, @unchecked Sendable {
  open var time: CMTime = .invalid
  public static var typeID: CFTypeID { _missing() }
  public static let hostTimeClock: CMClock = CMClock()
  open var implementsPreferredStartTimePattern: Bool = false
  public static var genlockClock: CMClock? { nil }
  public static var isAnyDisplaySynchronizedToLockedGenlockSignal: Bool { false }
  public convenience init(referencing: CMClock) { self.init() }
  open func invalidate() { _idle() }
  open func anchorTime() throws -> (anchorTime: CMTime, referenceTime: CMTime) { throw _unavailable() }
  open func setAudioDeviceUID(_ a: String?) throws { throw _unavailable() }
  open func mightDrift(relativeTo: CMClock) -> Bool { _idle(); return false }
  public static func convertHostTimeToSystemUnits(_ a: CMTime) -> UInt64 { _idle(); return 0 }
  public static func convertSystemUnitsToHostTime(_ a: UInt64) -> CMTime { _idle(); return .invalid }
  open func nextPreferredStartTimePattern() -> CMClock.StartTimePattern? { _idle(); return nil }
}
extension CMClock { public struct Error: Swift.Error, @unchecked Sendable {
  public static var allocationFailed: NSError { _missing() }
  public static var invalidParameter: NSError { _missing() }
  public static var missingRequiredParameter: NSError { _missing() }
  public static var unsupportedOperation: NSError { _missing() }
  public static var preferredStartTimeNotAvailable: NSError { _missing() }
  init() {}
} }
extension CMClock { public struct DisplayGenlockModeChangedMessage: @unchecked Sendable {
  public var isAnyDisplaySynchronizedToLockedGenlockSignal: Bool = false
  init() {}
} }
extension CMClock { public struct StartTimePattern: @unchecked Sendable {
  public var clockStartTime: CMTime = .invalid
  public var deltaBetweenPreferredStartTimes: CMTime = .invalid
  public var hostClockStartTime: CMTime = .invalid
  public init(clockStartTime: CMTime, hostClockStartTime: CMTime, deltaBetweenPreferredStartTimes: CMTime) { self.clockStartTime = clockStartTime; self.hostClockStartTime = hostClockStartTime; self.deltaBetweenPreferredStartTimes = deltaBetweenPreferredStartTimes }
  init() {}
} }
open class CMTimebase: NSObject, @unchecked Sendable {
  public static var farFuture: CFAbsoluteTime { _missing() }
  public static var veryLongTimeInterval: CFTimeInterval { 0 }
  open var time: CMTime = .invalid
  open var rate: Double = 0
  private var _source: (any CMSyncProtocol)?; open var source: any CMSyncProtocol { get { _source ?? _missing() } set { _source = newValue } }
  open var sourceClock: CMClock? = nil
  open var sourceTimebase: CMTimebase? = nil
  open var effectiveRate: Double = 0
  private var _timeAndRate: (time: CMTime, rate: Double)?; open var timeAndRate: (time: CMTime, rate: Double) { get { _timeAndRate ?? _missing() } set { _timeAndRate = newValue } }
  private var _ultimateSourceClock: CMClock?; open var ultimateSourceClock: CMClock { get { if let it = _ultimateSourceClock { return it }; let it: CMClock = CMClock(); _ultimateSourceClock = it; return it } set { _ultimateSourceClock = newValue } }
  public static var effectiveRateChanged: NSNotification.Name { Notification.Name("effectiveRateChanged") }
  public static var timeJumped: NSNotification.Name { Notification.Name("timeJumped") }
  public static var typeID: CFTypeID { _missing() }
  private var _master: (any CMSyncProtocol)?; open var master: any CMSyncProtocol { get { _master ?? _missing() } set { _master = newValue } }
  open var masterClock: CMClock? = nil
  open var masterTimebase: CMTimebase? = nil
  private var _ultimateMasterClock: CMClock?; open var ultimateMasterClock: CMClock { get { if let it = _ultimateMasterClock { return it }; let it: CMClock = CMClock(); _ultimateMasterClock = it; return it } set { _ultimateMasterClock = newValue } }
  public convenience init(referencing: CMTimebase) { self.init() }
  open func addTimer(_ a: Timer, on: RunLoop) throws { throw _unavailable() }
  open func addTimer<T>(_ a: T) throws { throw _unavailable() }
  open func removeTimer(_ a: Timer) throws { throw _unavailable() }
  open func removeTimer<T>(_ a: T) throws { throw _unavailable() }
  open func setTime(_ a: CMTime) throws { throw _unavailable() }
  open func setRate(_ a: Double) throws { throw _unavailable() }
  open func setRateAndAnchorTime(rate: Double, anchorTime: CMTime, referenceTime: CMTime) throws { throw _unavailable() }
  open func setTimerNextFireTime(_ a: Timer, fireTime: CMTime) throws { throw _unavailable() }
  open func setTimerNextFireTime<T>(_ a: T, fireTime: CMTime) throws { throw _unavailable() }
  open func setTimerToFireImmediately(_ a: Timer) throws { throw _unavailable() }
  open func setTimerToFireImmediately<T>(_ a: T) throws { throw _unavailable() }
  open func notificationBarrier() throws { throw _unavailable() }
  open func setAnchorTime(_ a: CMTime, referenceTime: CMTime) throws { throw _unavailable() }
}
extension CMTimebase { public struct Error: Swift.Error, @unchecked Sendable {
  public static var allocationFailed: NSError { _missing() }
  public static var invalidParameter: NSError { _missing() }
  public static var missingRequiredParameter: NSError { _missing() }
  public static var readOnly: NSError { _missing() }
  public static var timerIntervalTooShort: NSError { _missing() }
  init() {}
} }
extension CMTimebase { public struct NotificationKey: @unchecked Sendable {
  private var _which = ""
  public static var eventTime: CMTimebase.NotificationKey { var it = NotificationKey(); it._which = "eventTime"; return it }
  init() {}
} }
public struct CMSync: @unchecked Sendable {
  init() {}
}
extension CMSync { public struct Error: Swift.Error, @unchecked Sendable {
  public static var allocationFailed: NSError { _missing() }
  public static var invalidParameter: NSError { _missing() }
  public static var missingRequiredParameter: NSError { _missing() }
  public static var rateMustBeNonZero: NSError { _missing() }
  init() {}
} }
public protocol CMSyncProtocol {
  var time: CMTime { get }
  func convertTime<T>(_ a: CMTime, to: T) -> CMTime
  func rate<T>(relativeTo: T) -> Double
  func rateAndAnchorTime<T>(relativeTo: T) throws -> (rate: Double, anchorTime: CMTime, referenceTime: CMTime)
  func mightDrift<T>(relativeTo: T) -> Bool
}
extension CMSyncProtocol {
  public var time: CMTime { .invalid }
  public func convertTime<T>(_ a: CMTime, to: T) -> CMTime { .invalid }
  public func rate<T>(relativeTo: T) -> Double { 0 }
  public func rateAndAnchorTime<T>(relativeTo: T) throws -> (rate: Double, anchorTime: CMTime, referenceTime: CMTime) { throw _unavailable() }
  public func mightDrift<T>(relativeTo: T) -> Bool { false }
}
open class CMTag: NSObject, @unchecked Sendable {
  private var _rawTagValue: CMTag.Value?; open var rawTagValue: CMTag.Value { get { _rawTagValue ?? _missing() } set { _rawTagValue = newValue } }
}
extension CMTag { public enum Value: Sendable {
  case int64(Int64)
  case float64(Float64)
  case flags(UInt64)
  case osType(OSType)
} }
open class CMTypedTag: NSObject, @unchecked Sendable {
}
extension CMTypedTag { public struct Category: @unchecked Sendable {
  init() {}
} }
public enum CMProjectionType: UInt64, Sendable {
  case rectangular
  case equirectangular
  case halfEquirectangular
  case fisheye
  case parametricImmersive
}
public struct CMStereoViewComponents: OptionSet, @unchecked Sendable {
  public let rawValue: UInt64
  public init(rawValue: UInt64) { self.rawValue = rawValue }
  public static let leftEye = CMStereoViewComponents(rawValue: 1 << 0)
  public static let rightEye = CMStereoViewComponents(rawValue: 1 << 1)
}
public struct CMStereoViewInterpretationOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt64
  public init(rawValue: UInt64) { self.rawValue = rawValue }
  public static let additionalViews = CMStereoViewInterpretationOptions(rawValue: 1 << 0)
  public static let stereoOrderReversed = CMStereoViewInterpretationOptions(rawValue: 1 << 1)
}
public enum CMPackingType: UInt64, Sendable {
  case none
  case sideBySide
  case overUnder
}
open class CMSimpleQueue: NSObject, @unchecked Sendable {
  open var head: UnsafeRawPointer? = nil
  open var capacity: Int = 0
  open var count: Int = 0
  open var fullness: Float = 0
  public static var typeID: CFTypeID { _missing() }
  public convenience init(referencing: CMSimpleQueue) { self.init() }
  open func enqueue(_ a: UnsafeRawPointer) throws { throw _unavailable() }
  open func dequeue() -> UnsafeRawPointer? { _idle(); return nil }
  open func reset() throws { throw _unavailable() }
}
extension CMSimpleQueue { public struct Error: Swift.Error, @unchecked Sendable {
  public static var allocationFailed: NSError { _missing() }
  public static var queueIsFull: NSError { _missing() }
  public static var parameterOutOfRange: NSError { _missing() }
  public static var requiredParameterMissing: NSError { _missing() }
  init() {}
} }
public struct CMBufferCallbacks: @unchecked Sendable {
  public var dataBecameReadyNotification: Unmanaged<CFString>? = nil
  public var refcon: UnsafeMutableRawPointer? = nil
  public var version: UInt32 = 0
  init() {}
}
open class CMBufferQueue: NSObject, @unchecked Sendable {
  open var duration: CMTime = .invalid
  open var totalSize: Int = 0
  open var firstDecodeTimeStamp: CMTime = .invalid
  open var firstPresentationTimeStamp: CMTime = .invalid
  open var endPresentationTimeStamp: CMTime = .invalid
  open var minDecodeTimeStamp: CMTime = .invalid
  open var minPresentationTimeStamp: CMTime = .invalid
  open var maxPresentationTimeStamp: CMTime = .invalid
  open var isEmpty: Bool = false
  open var containsEndOfData: Bool = false
  open var isAtEndOfData: Bool = false
  private var _buffers: CMBufferQueue.Buffers?; open var buffers: CMBufferQueue.Buffers { get { if let it = _buffers { return it }; let it: CMBufferQueue.Buffers = CMBufferQueue.Buffers(); _buffers = it; return it } set { _buffers = newValue } }
  public static var typeID: CFTypeID { _missing() }
  public convenience init(referencing: CMBufferQueue) { self.init() }
  open func markEndOfData() throws { throw _unavailable() }
  open func reset() throws { throw _unavailable() }
}
extension CMBufferQueue { public enum TriggerCondition: Sendable {
  case whenDataBecomesReady
  case whenDurationBecomesGreaterThan(CMTime)
  case whenDurationBecomesGreaterThanOrEqualTo(CMTime)
  case whenDurationBecomesLessThan(CMTime)
  case whenDurationBecomesLessThanOrEqualTo(CMTime)
  case whenEndOfDataReached
  case whenMaxPresentationTimeStampChanges
  case whenMinPresentationTimeStampChanges
  case whenReset
} }
extension CMBufferQueue { public struct Buffers: @unchecked Sendable {
  init() {}
} }
extension CMBufferQueue { public struct Handlers: @unchecked Sendable {
  private var _which = ""
  public var dataBecameReadyNotification: String? = nil
  public static var outputPTSSortedSampleBuffers: CMBufferQueue.Handlers { var it = Handlers(); it._which = "outputPTSSortedSampleBuffers"; return it }
  public static var unsortedSampleBuffers: CMBufferQueue.Handlers { var it = Handlers(); it._which = "unsortedSampleBuffers"; return it }
  public init(withHandlers: @escaping (inout CMBufferQueue.Handlers.Builder) -> Void) {  }
  init() {}
  @discardableResult public func withHandlers(_ a: @escaping (inout CMBufferQueue.Handlers.Builder) -> Void) -> CMBufferQueue.Handlers { _idle(); return CMBufferQueue.Handlers() }
} }
extension CMBufferQueue.Handlers { public struct Builder: @unchecked Sendable {
  public var dataBecameReadyNotification: String? = nil
  init() {}
} }
extension CMBufferQueue { public struct Error: Swift.Error, @unchecked Sendable {
  public static var allocationFailed: NSError { _missing() }
  public static var badTriggerDuration: NSError { _missing() }
  public static var cannotModifyQueueFromTriggerCallback: NSError { _missing() }
  public static var enqueueAfterEndOfData: NSError { _missing() }
  public static var invalidBuffer: NSError { _missing() }
  public static var invalidCMBufferCallbacksStruct: NSError { _missing() }
  public static var invalidTriggerCondition: NSError { _missing() }
  public static var invalidTriggerToken: NSError { _missing() }
  public static var queueIsFull: NSError { _missing() }
  public static var requiredParameterMissing: NSError { _missing() }
  init() {}
} }
open class CMMemoryPool: NSObject, @unchecked Sendable {
}
public struct CMCameraIntrinsicMatrix: @unchecked Sendable {
  init() {}
}
public struct CMCustomNotificationInfo: @unchecked Sendable {
  public var userInfo: [String : any Sendable] = [:]
  public init(userInfo: [String : any Sendable]) { self.userInfo = userInfo }
  init() {}
}
public enum CMBlockBufferAttachmentKeyDefinitions: Sendable {
}
public enum CMDroppedFrameReason: Sendable {
  case discontinuity
  case frameWasLate
  case outOfBuffers
}
extension CMDroppedFrameReason { public enum Info: Sendable {
  case cameraModeSwitch
} }
public enum CMSampleBufferAttachmentKeyDefinitions: Sendable {
}
public enum CMStillImageLensStabilization: Sendable {
  case active
  case off
  case outOfRange
  case unavailable
}
public func CMSampleBufferTrackDataReadiness(_ a: CMSampleBuffer, sampleBufferToTrack: CMSampleBuffer) -> OSStatus { _idle(); return -4 }
public func CMSampleBufferGetAudioStreamPacketDescriptions(_ a: CMSampleBuffer, allocatedSize: Int, packetDescriptionsOut: UnsafeMutablePointer<AudioStreamPacketDescription>? = nil, packetDescriptionsSizeNeededOut: UnsafeMutablePointer<Int>? = nil) -> OSStatus { _idle(); return -4 }
public func CMSampleBufferGetAudioStreamPacketDescriptionsPtr(_ a: CMSampleBuffer, packetDescriptionsPointerOut: UnsafeMutablePointer<UnsafePointer<AudioStreamPacketDescription>?>? = nil, sizeOut: UnsafeMutablePointer<Int>? = nil) -> OSStatus { _idle(); return -4 }
nonisolated(unsafe) public let kCMSampleAttachmentKey_PostDecodeProcessingMetadata: CFString = "kCMSampleAttachmentKey_PostDecodeProcessingMetadata"
nonisolated(unsafe) public let kCMSampleBufferAttachmentKey_DisplayEmptyMediaImmediately: CFString = "kCMSampleBufferAttachmentKey_DisplayEmptyMediaImmediately"
nonisolated(unsafe) public let kCMSampleBufferAttachmentKey_DroppedFrameReasonInfo: CFString = "kCMSampleBufferAttachmentKey_DroppedFrameReasonInfo"
nonisolated(unsafe) public let kCMSampleBufferDroppedFrameReasonInfo_CameraModeSwitch: CFString = "kCMSampleBufferDroppedFrameReasonInfo_CameraModeSwitch"
nonisolated(unsafe) public let kCMSampleBufferAttachmentKey_FillDiscontinuitiesWithSilence: CFString = "kCMSampleBufferAttachmentKey_FillDiscontinuitiesWithSilence"
nonisolated(unsafe) public let kCMSampleBufferAttachmentKey_ForceKeyFrame: CFString = "kCMSampleBufferAttachmentKey_ForceKeyFrame"
nonisolated(unsafe) public let kCMSampleBufferAttachmentKey_GradualDecoderRefresh: CFString = "kCMSampleBufferAttachmentKey_GradualDecoderRefresh"
nonisolated(unsafe) public let kCMSampleBufferAttachmentKey_PermanentEmptyMedia: CFString = "kCMSampleBufferAttachmentKey_PermanentEmptyMedia"
nonisolated(unsafe) public let kCMSampleBufferAttachmentKey_PostNotificationWhenConsumed: CFString = "kCMSampleBufferAttachmentKey_PostNotificationWhenConsumed"
nonisolated(unsafe) public let kCMSampleBufferAttachmentKey_ResumeOutput: CFString = "kCMSampleBufferAttachmentKey_ResumeOutput"
nonisolated(unsafe) public let kCMSampleBufferAttachmentKey_Reverse: CFString = "kCMSampleBufferAttachmentKey_Reverse"
nonisolated(unsafe) public let kCMSampleBufferAttachmentKey_SampleReferenceByteOffset: CFString = "kCMSampleBufferAttachmentKey_SampleReferenceByteOffset"
nonisolated(unsafe) public let kCMSampleBufferAttachmentKey_SampleReferenceURL: CFString = "kCMSampleBufferAttachmentKey_SampleReferenceURL"
nonisolated(unsafe) public let kCMSampleBufferAttachmentKey_SpeedMultiplier: CFString = "kCMSampleBufferAttachmentKey_SpeedMultiplier"
nonisolated(unsafe) public let kCMSampleBufferAttachmentKey_StillImageLensStabilizationInfo: CFString = "kCMSampleBufferAttachmentKey_StillImageLensStabilizationInfo"
nonisolated(unsafe) public let kCMSampleBufferLensStabilizationInfo_Active: CFString = "kCMSampleBufferLensStabilizationInfo_Active"
nonisolated(unsafe) public let kCMSampleBufferLensStabilizationInfo_OutOfRange: CFString = "kCMSampleBufferLensStabilizationInfo_OutOfRange"
nonisolated(unsafe) public let kCMSampleBufferLensStabilizationInfo_Unavailable: CFString = "kCMSampleBufferLensStabilizationInfo_Unavailable"
nonisolated(unsafe) public let kCMSampleBufferLensStabilizationInfo_Off: CFString = "kCMSampleBufferLensStabilizationInfo_Off"
nonisolated(unsafe) public let kCMSampleBufferAttachmentKey_TransitionID: CFString = "kCMSampleBufferAttachmentKey_TransitionID"
// let kCMMuxedStreamType_MPEG1System: CMMuxedStreamType
// let kCMMuxedStreamType_MPEG2Transport: CMMuxedStreamType
// let kCMMuxedStreamType_MPEG2Program: CMMuxedStreamType
// let kCMMuxedStreamType_DV: CMMuxedStreamType
nonisolated(unsafe) public let kCMSampleBufferNotification_DataBecameReady: CFString = "kCMSampleBufferNotification_DataBecameReady"
nonisolated(unsafe) public let kCMSampleBufferNotification_DataFailed: CFString = "kCMSampleBufferNotification_DataFailed"
nonisolated(unsafe) public let kCMSampleBufferNotificationParameter_OSStatus: CFString = "kCMSampleBufferNotificationParameter_OSStatus"
nonisolated(unsafe) public let kCMSampleBufferConsumerNotification_BufferConsumed: CFString = "kCMSampleBufferConsumerNotification_BufferConsumed"
nonisolated(unsafe) public let kCMSampleBufferConduitNotification_ResetOutput: CFString = "kCMSampleBufferConduitNotification_ResetOutput"
nonisolated(unsafe) public let kCMSampleBufferConduitNotification_InhibitOutputUntil: CFString = "kCMSampleBufferConduitNotification_InhibitOutputUntil"
nonisolated(unsafe) public let kCMSampleBufferConduitNotification_UpcomingOutputPTSRangeChanged: CFString = "kCMSampleBufferConduitNotification_UpcomingOutputPTSRangeChanged"
nonisolated(unsafe) public let kCMSampleBufferConduitNotificationParameter_UpcomingOutputPTSRangeMayOverlapQueuedOutputPTSRange: CFString = "kCMSampleBufferConduitNotificationParameter_UpcomingOutputPTSRangeMayOverlapQueuedOutputPTSRange"
nonisolated(unsafe) public let kCMSampleBufferConduitNotificationParameter_MinUpcomingOutputPTS: CFString = "kCMSampleBufferConduitNotificationParameter_MinUpcomingOutputPTS"
nonisolated(unsafe) public let kCMSampleBufferConduitNotificationParameter_MaxUpcomingOutputPTS: CFString = "kCMSampleBufferConduitNotificationParameter_MaxUpcomingOutputPTS"
nonisolated(unsafe) public let kCMSampleBufferConduitNotificationParameter_ResumeTag: CFString = "kCMSampleBufferConduitNotificationParameter_ResumeTag"
public let kCMSampleBufferError_InvalidMediaTypeForOperation: OSStatus = 0
public let kCMSampleBufferError_SampleTimingInfoInvalid: OSStatus = 0
// let kCMPersistentTrackID_Invalid: CMPersistentTrackID
public func CMTimeFoldIntoRange(_ a: CMTime, foldRange: CMTimeRange) -> CMTime { _idle(); return .invalid }
public func CMVideoFormatDescriptionGetHEVCParameterSetAtIndex(_ a: CMFormatDescription, parameterSetIndex: Int, parameterSetPointerOut: UnsafeMutablePointer<UnsafePointer<UInt8>?>? = nil, parameterSetSizeOut: UnsafeMutablePointer<Int>? = nil, parameterSetCountOut: UnsafeMutablePointer<Int>? = nil, nalUnitHeaderLengthOut: UnsafeMutablePointer<Int32>? = nil) -> OSStatus { _idle(); return -4 }
// let kCMBlockBufferAssureMemoryNowFlag: CMBlockBufferFlags
// let kCMBlockBufferAlwaysCopyDataFlag: CMBlockBufferFlags
// let kCMBlockBufferDontOptimizeDepthFlag: CMBlockBufferFlags
// let kCMBlockBufferPermitEmptyReferenceFlag: CMBlockBufferFlags
public let kCMBlockBufferCustomBlockSourceVersion: UInt32 = 0
public func CMFormatDescriptionEqualIgnoringExtensionKeys(_ a: CMFormatDescription?, otherFormatDescription: CMFormatDescription? = nil, extensionKeysToIgnore: CFTypeRef? = nil, sampleDescriptionExtensionAtomKeysToIgnore: CFTypeRef? = nil) -> Bool { _idle(); return false }
public func CMDoesBigEndianSoundDescriptionRequireLegacyCBRSampleTableLayout(_ a: CMBlockBuffer, flavor: CMSoundDescriptionFlavor? = nil) -> Bool { _idle(); return false }
public func CMSwapBigEndianSoundDescriptionToHost(_ a: UnsafeMutablePointer<UInt8>, _ b: Int) -> OSStatus { _idle(); return -4 }
public func CMSwapHostEndianSoundDescriptionToBig(_ a: UnsafeMutablePointer<UInt8>, _ b: Int) -> OSStatus { _idle(); return -4 }
public func CMVideoFormatDescriptionGetExtensionKeysCommonWithImageBuffers() -> CFArray { _idle(); return NSArray() }
public func CMVideoFormatDescriptionCreateFromHEVCParameterSets(allocator: CFAllocator? = nil, parameterSetCount: Int, parameterSetPointers: UnsafePointer<UnsafePointer<UInt8>>, parameterSetSizes: UnsafePointer<Int>, nalUnitHeaderLength: Int32, extensions: CFDictionary? = nil, formatDescriptionOut: UnsafeMutablePointer<CMFormatDescription?>) -> OSStatus { _idle(); return -4 }
public func CMSwapBigEndianImageDescriptionToHost(_ a: UnsafeMutablePointer<UInt8>, _ b: Int) -> OSStatus { _idle(); return -4 }
public func CMSwapHostEndianImageDescriptionToBig(_ a: UnsafeMutablePointer<UInt8>, _ b: Int) -> OSStatus { _idle(); return -4 }
public func CMSwapBigEndianMetadataDescriptionToHost(_ a: UnsafeMutablePointer<UInt8>, _ b: Int) -> OSStatus { _idle(); return -4 }
public func CMSwapHostEndianMetadataDescriptionToBig(_ a: UnsafeMutablePointer<UInt8>, _ b: Int) -> OSStatus { _idle(); return -4 }
public func CMTextFormatDescriptionGetDefaultStyle(_ a: CMFormatDescription, localFontIDOut: UnsafeMutablePointer<UInt16>? = nil, boldOut: UnsafeMutablePointer<DarwinBoolean>? = nil, italicOut: UnsafeMutablePointer<DarwinBoolean>? = nil, underlineOut: UnsafeMutablePointer<DarwinBoolean>? = nil, fontSizeOut: UnsafeMutablePointer<CGFloat>? = nil, colorComponentsOut: UnsafeMutablePointer<CGFloat>? = nil) -> OSStatus { _idle(); return -4 }
public func CMTextFormatDescriptionGetDefaultTextBox(_ a: CMFormatDescription, originIsAtTopLeft: Bool, heightOfTextTrack: CGFloat, defaultTextBoxOut: UnsafeMutablePointer<CGRect>) -> OSStatus { _idle(); return -4 }
public func CMTextFormatDescriptionGetFontName(_ a: CMFormatDescription, localFontID: UInt16, fontNameOut: UnsafeMutablePointer<CFString?>) -> OSStatus { _idle(); return -4 }
public func CMSwapBigEndianTextDescriptionToHost(_ a: UnsafeMutablePointer<UInt8>, _ b: Int) -> OSStatus { _idle(); return -4 }
public func CMSwapHostEndianTextDescriptionToBig(_ a: UnsafeMutablePointer<UInt8>, _ b: Int) -> OSStatus { _idle(); return -4 }
public func CMSwapBigEndianTimeCodeDescriptionToHost(_ a: UnsafeMutablePointer<UInt8>, _ b: Int) -> OSStatus { _idle(); return -4 }
public func CMSwapHostEndianTimeCodeDescriptionToBig(_ a: UnsafeMutablePointer<UInt8>, _ b: Int) -> OSStatus { _idle(); return -4 }
public func CMSwapHostEndianClosedCaptionDescriptionToBig(_ a: UnsafeMutablePointer<UInt8>, _ b: Int) -> OSStatus { _idle(); return -4 }
public func CMSwapBigEndianClosedCaptionDescriptionToHost(_ a: UnsafeMutablePointer<UInt8>, _ b: Int) -> OSStatus { _idle(); return -4 }
nonisolated(unsafe) public let kCMFormatDescriptionExtension_ContentColorVolume: CFString = "kCMFormatDescriptionExtension_ContentColorVolume"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_HasAdditionalViews: CFString = "kCMFormatDescriptionExtension_HasAdditionalViews"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_HasLeftStereoEyeView: CFString = "kCMFormatDescriptionExtension_HasLeftStereoEyeView"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_HasRightStereoEyeView: CFString = "kCMFormatDescriptionExtension_HasRightStereoEyeView"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_HeroEye: CFString = "kCMFormatDescriptionExtension_HeroEye"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_HorizontalDisparityAdjustment: CFString = "kCMFormatDescriptionExtension_HorizontalDisparityAdjustment"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_LogTransferFunction: CFString = "kCMFormatDescriptionExtension_LogTransferFunction"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_StereoCameraBaseline: CFString = "kCMFormatDescriptionExtension_StereoCameraBaseline"
nonisolated(unsafe) public let kCMFormatDescriptionHeroEye_Left: CFString = "kCMFormatDescriptionHeroEye_Left"
nonisolated(unsafe) public let kCMFormatDescriptionHeroEye_Right: CFString = "kCMFormatDescriptionHeroEye_Right"
// let kCMClosedCaptionFormatType_CEA608: CMClosedCaptionFormatType
// let kCMClosedCaptionFormatType_CEA708: CMClosedCaptionFormatType
// let kCMMetadataFormatType_ICY: CMMetadataFormatType
// let kCMMetadataFormatType_ID3: CMMetadataFormatType
// let kCMMetadataFormatType_Boxed: CMMetadataFormatType
// let kCMMetadataFormatType_EMSG: CMMetadataFormatType
// let kCMSubtitleFormatType_3GText: CMSubtitleFormatType
// let kCMSubtitleFormatType_WebVTT: CMSubtitleFormatType
// let kCMTimeCodeFormatType_TimeCode32: CMTimeCodeFormatType
// let kCMTimeCodeFormatType_TimeCode64: CMTimeCodeFormatType
// let kCMTimeCodeFormatType_Counter32: CMTimeCodeFormatType
// let kCMTimeCodeFormatType_Counter64: CMTimeCodeFormatType
// let kCMTextFormatType_QTText: CMTextFormatType
// let kCMTextFormatType_3GText: CMTextFormatType
// let kCMPixelFormat_32ARGB: CMPixelFormatType
// let kCMPixelFormat_32BGRA: CMPixelFormatType
// let kCMPixelFormat_24RGB: CMPixelFormatType
// let kCMPixelFormat_16BE555: CMPixelFormatType
// let kCMPixelFormat_16BE565: CMPixelFormatType
// let kCMPixelFormat_16LE555: CMPixelFormatType
// let kCMPixelFormat_16LE565: CMPixelFormatType
// let kCMPixelFormat_16LE5551: CMPixelFormatType
// let kCMPixelFormat_422YpCbCr8: CMPixelFormatType
// let kCMPixelFormat_422YpCbCr8_yuvs: CMPixelFormatType
// let kCMPixelFormat_444YpCbCr8: CMPixelFormatType
// let kCMPixelFormat_4444YpCbCrA8: CMPixelFormatType
// let kCMPixelFormat_422YpCbCr16: CMPixelFormatType
// let kCMPixelFormat_422YpCbCr10: CMPixelFormatType
// let kCMPixelFormat_444YpCbCr10: CMPixelFormatType
// let kCMPixelFormat_8IndexedGray_WhiteIsZero: CMPixelFormatType
// let kCMMediaType_Audio: CMMediaType
// let kCMMediaType_AuxiliaryPicture: CMMediaType
// let kCMMediaType_ClosedCaption: CMMediaType
// let kCMMediaType_Metadata: CMMediaType
// let kCMMediaType_Muxed: CMMediaType
// let kCMMediaType_Subtitle: CMMediaType
// let kCMMediaType_Text: CMMediaType
// let kCMMediaType_TimeCode: CMMediaType
// let kCMMediaType_Video: CMMediaType
// let kCMMediaType_TaggedBufferGroup: CMMediaType
// let kCMAudioCodecType_AAC_LCProtected: CMAudioCodecType
// let kCMAudioCodecType_AAC_AudibleProtected: CMAudioCodecType
// let kCMVideoCodecType_422YpCbCr8: CMVideoCodecType
// let kCMVideoCodecType_Animation: CMVideoCodecType
// let kCMVideoCodecType_AppleProRes422: CMVideoCodecType
// let kCMVideoCodecType_AppleProRes422HQ: CMVideoCodecType
// let kCMVideoCodecType_AppleProRes422LT: CMVideoCodecType
// let kCMVideoCodecType_AppleProRes422Proxy: CMVideoCodecType
// let kCMVideoCodecType_AppleProRes4444: CMVideoCodecType
// let kCMVideoCodecType_AppleProRes4444XQ: CMVideoCodecType
// let kCMVideoCodecType_AppleProResRAW: CMVideoCodecType
// let kCMVideoCodecType_AppleProResRAWHQ: CMVideoCodecType
// let kCMVideoCodecType_AV1: CMVideoCodecType
// let kCMVideoCodecType_Cinepak: CMVideoCodecType
// let kCMVideoCodecType_DepthHEVC: CMVideoCodecType
// let kCMVideoCodecType_DisparityHEVC: CMVideoCodecType
// let kCMVideoCodecType_DolbyVisionHEVC: CMVideoCodecType
// let kCMVideoCodecType_DVCNTSC: CMVideoCodecType
// let kCMVideoCodecType_DVCPAL: CMVideoCodecType
// let kCMVideoCodecType_DVCPro50NTSC: CMVideoCodecType
// let kCMVideoCodecType_DVCPro50PAL: CMVideoCodecType
// let kCMVideoCodecType_DVCPROHD1080i50: CMVideoCodecType
// let kCMVideoCodecType_DVCPROHD1080i60: CMVideoCodecType
// let kCMVideoCodecType_DVCPROHD1080p25: CMVideoCodecType
// let kCMVideoCodecType_DVCPROHD1080p30: CMVideoCodecType
// let kCMVideoCodecType_DVCPROHD720p50: CMVideoCodecType
// let kCMVideoCodecType_DVCPROHD720p60: CMVideoCodecType
// let kCMVideoCodecType_DVCProPAL: CMVideoCodecType
// let kCMVideoCodecType_H263: CMVideoCodecType
// let kCMVideoCodecType_H264: CMVideoCodecType
// let kCMVideoCodecType_HEVC: CMVideoCodecType
// let kCMVideoCodecType_HEVCWithAlpha: CMVideoCodecType
// let kCMVideoCodecType_JPEG_OpenDML: CMVideoCodecType
// let kCMVideoCodecType_JPEG_XL: CMVideoCodecType
// let kCMVideoCodecType_JPEG: CMVideoCodecType
// let kCMVideoCodecType_MPEG1Video: CMVideoCodecType
// let kCMVideoCodecType_MPEG2Video: CMVideoCodecType
// let kCMVideoCodecType_MPEG4Video: CMVideoCodecType
// let kCMVideoCodecType_SorensonVideo3: CMVideoCodecType
// let kCMVideoCodecType_SorensonVideo: CMVideoCodecType
// let kCMVideoCodecType_VP9: CMVideoCodecType
// let kCMTextDisplayFlag_scrollIn: CMTextDisplayFlags
// let kCMTextDisplayFlag_scrollOut: CMTextDisplayFlags
// let kCMTextDisplayFlag_scrollDirectionMask: CMTextDisplayFlags
// let kCMTextDisplayFlag_scrollDirection_bottomToTop: CMTextDisplayFlags
// let kCMTextDisplayFlag_scrollDirection_rightToLeft: CMTextDisplayFlags
// let kCMTextDisplayFlag_scrollDirection_topToBottom: CMTextDisplayFlags
// let kCMTextDisplayFlag_scrollDirection_leftToRight: CMTextDisplayFlags
// let kCMTextDisplayFlag_continuousKaraoke: CMTextDisplayFlags
// let kCMTextDisplayFlag_writeTextVertically: CMTextDisplayFlags
// let kCMTextDisplayFlag_fillTextRegion: CMTextDisplayFlags
// let kCMTextDisplayFlag_forcedSubtitlesPresent: CMTextDisplayFlags
// let kCMTextDisplayFlag_allSubtitlesForced: CMTextDisplayFlags
// let kCMTextJustification_left_top: CMTextJustificationValue
// let kCMTextJustification_centered: CMTextJustificationValue
// let kCMTextJustification_bottom_right: CMTextJustificationValue
// let kCMMuxedStreamType_EmbeddedDeviceScreenRecording: CMMuxedStreamType
// let kCMAudioFormatDescriptionMask_All: CMAudioFormatDescriptionMask
// let kCMAudioFormatDescriptionMask_ChannelLayout: CMAudioFormatDescriptionMask
// let kCMAudioFormatDescriptionMask_Extensions: CMAudioFormatDescriptionMask
// let kCMAudioFormatDescriptionMask_MagicCookie: CMAudioFormatDescriptionMask
// let kCMAudioFormatDescriptionMask_StreamBasicDescription: CMAudioFormatDescriptionMask
nonisolated(unsafe) public let kCMFormatDescriptionChromaLocation_Bottom: CFString = "kCMFormatDescriptionChromaLocation_Bottom"
nonisolated(unsafe) public let kCMFormatDescriptionChromaLocation_BottomLeft: CFString = "kCMFormatDescriptionChromaLocation_BottomLeft"
nonisolated(unsafe) public let kCMFormatDescriptionChromaLocation_Center: CFString = "kCMFormatDescriptionChromaLocation_Center"
nonisolated(unsafe) public let kCMFormatDescriptionChromaLocation_DV420: CFString = "kCMFormatDescriptionChromaLocation_DV420"
nonisolated(unsafe) public let kCMFormatDescriptionChromaLocation_Left: CFString = "kCMFormatDescriptionChromaLocation_Left"
nonisolated(unsafe) public let kCMFormatDescriptionChromaLocation_Top: CFString = "kCMFormatDescriptionChromaLocation_Top"
nonisolated(unsafe) public let kCMFormatDescriptionChromaLocation_TopLeft: CFString = "kCMFormatDescriptionChromaLocation_TopLeft"
nonisolated(unsafe) public let kCMFormatDescriptionKey_CleanApertureHeight: CFString = "kCMFormatDescriptionKey_CleanApertureHeight"
nonisolated(unsafe) public let kCMFormatDescriptionKey_CleanApertureHeightRational: CFString = "kCMFormatDescriptionKey_CleanApertureHeightRational"
nonisolated(unsafe) public let kCMFormatDescriptionKey_CleanApertureHorizontalOffset: CFString = "kCMFormatDescriptionKey_CleanApertureHorizontalOffset"
nonisolated(unsafe) public let kCMFormatDescriptionKey_CleanApertureHorizontalOffsetRational: CFString = "kCMFormatDescriptionKey_CleanApertureHorizontalOffsetRational"
nonisolated(unsafe) public let kCMFormatDescriptionKey_CleanApertureVerticalOffset: CFString = "kCMFormatDescriptionKey_CleanApertureVerticalOffset"
nonisolated(unsafe) public let kCMFormatDescriptionKey_CleanApertureVerticalOffsetRational: CFString = "kCMFormatDescriptionKey_CleanApertureVerticalOffsetRational"
nonisolated(unsafe) public let kCMFormatDescriptionKey_CleanApertureWidth: CFString = "kCMFormatDescriptionKey_CleanApertureWidth"
nonisolated(unsafe) public let kCMFormatDescriptionKey_CleanApertureWidthRational: CFString = "kCMFormatDescriptionKey_CleanApertureWidthRational"
// let kCMClosedCaptionFormatType_ATSC: CMClosedCaptionFormatType
nonisolated(unsafe) public let kCMFormatDescriptionColorPrimaries_DCI_P3: CFString = "kCMFormatDescriptionColorPrimaries_DCI_P3"
nonisolated(unsafe) public let kCMFormatDescriptionColorPrimaries_EBU_3213: CFString = "kCMFormatDescriptionColorPrimaries_EBU_3213"
nonisolated(unsafe) public let kCMFormatDescriptionColorPrimaries_ITU_R_2020: CFString = "kCMFormatDescriptionColorPrimaries_ITU_R_2020"
nonisolated(unsafe) public let kCMFormatDescriptionColorPrimaries_ITU_R_709_2: CFString = "kCMFormatDescriptionColorPrimaries_ITU_R_709_2"
nonisolated(unsafe) public let kCMFormatDescriptionColorPrimaries_P22: CFString = "kCMFormatDescriptionColorPrimaries_P22"
nonisolated(unsafe) public let kCMFormatDescriptionColorPrimaries_P3_D65: CFString = "kCMFormatDescriptionColorPrimaries_P3_D65"
nonisolated(unsafe) public let kCMFormatDescriptionColorPrimaries_SMPTE_C: CFString = "kCMFormatDescriptionColorPrimaries_SMPTE_C"
nonisolated(unsafe) public let kCMFormatDescriptionFieldDetail_SpatialFirstLineEarly: CFString = "kCMFormatDescriptionFieldDetail_SpatialFirstLineEarly"
nonisolated(unsafe) public let kCMFormatDescriptionFieldDetail_SpatialFirstLineLate: CFString = "kCMFormatDescriptionFieldDetail_SpatialFirstLineLate"
nonisolated(unsafe) public let kCMFormatDescriptionFieldDetail_TemporalTopFirst: CFString = "kCMFormatDescriptionFieldDetail_TemporalTopFirst"
nonisolated(unsafe) public let kCMFormatDescriptionFieldDetail_TemporalBottomFirst: CFString = "kCMFormatDescriptionFieldDetail_TemporalBottomFirst"
public let kCMFormatDescriptionBridgeError_InvalidParameter: OSStatus = 0
public let kCMFormatDescriptionBridgeError_AllocationFailed: OSStatus = 0
public let kCMFormatDescriptionBridgeError_IncompatibleFormatDescription: OSStatus = 0
public let kCMFormatDescriptionBridgeError_InvalidFormatDescription: OSStatus = 0
public let kCMFormatDescriptionBridgeError_InvalidSerializedSampleDescription: OSStatus = 0
public let kCMFormatDescriptionBridgeError_InvalidSlice: OSStatus = 0
public let kCMFormatDescriptionBridgeError_UnsupportedSampleDescriptionFlavor: OSStatus = 0
nonisolated(unsafe) public let kCMFormatDescriptionAlphaChannelMode_PremultipliedAlpha: CFString = "kCMFormatDescriptionAlphaChannelMode_PremultipliedAlpha"
nonisolated(unsafe) public let kCMFormatDescriptionAlphaChannelMode_StraightAlpha: CFString = "kCMFormatDescriptionAlphaChannelMode_StraightAlpha"
nonisolated(unsafe) public let kCMFormatDescriptionTransferFunction_ITU_R_2100_HLG: CFString = "kCMFormatDescriptionTransferFunction_ITU_R_2100_HLG"
nonisolated(unsafe) public let kCMFormatDescriptionTransferFunction_Linear: CFString = "kCMFormatDescriptionTransferFunction_Linear"
nonisolated(unsafe) public let kCMFormatDescriptionTransferFunction_SMPTE_ST_2084_PQ: CFString = "kCMFormatDescriptionTransferFunction_SMPTE_ST_2084_PQ"
nonisolated(unsafe) public let kCMFormatDescriptionTransferFunction_sRGB: CFString = "kCMFormatDescriptionTransferFunction_sRGB"
nonisolated(unsafe) public let kCMFormatDescriptionExtensionKey_MetadataKeyTable: CFString = "kCMFormatDescriptionExtensionKey_MetadataKeyTable"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_AlphaChannelMode: CFString = "kCMFormatDescriptionExtension_AlphaChannelMode"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_AlternativeTransferCharacteristics: CFString = "kCMFormatDescriptionExtension_AlternativeTransferCharacteristics"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_AmbientViewingEnvironment: CFString = "kCMFormatDescriptionExtension_AmbientViewingEnvironment"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_AuxiliaryTypeInfo: CFString = "kCMFormatDescriptionExtension_AuxiliaryTypeInfo"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_BitsPerComponent: CFString = "kCMFormatDescriptionExtension_BitsPerComponent"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_ChromaLocationBottomField: CFString = "kCMFormatDescriptionExtension_ChromaLocationBottomField"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_ChromaLocationTopField: CFString = "kCMFormatDescriptionExtension_ChromaLocationTopField"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_ContainsAlphaChannel: CFString = "kCMFormatDescriptionExtension_ContainsAlphaChannel"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_ContentLightLevelInfo: CFString = "kCMFormatDescriptionExtension_ContentLightLevelInfo"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_FieldCount: CFString = "kCMFormatDescriptionExtension_FieldCount"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_FieldDetail: CFString = "kCMFormatDescriptionExtension_FieldDetail"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_GammaLevel: CFString = "kCMFormatDescriptionExtension_GammaLevel"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_HorizontalFieldOfView: CFString = "kCMFormatDescriptionExtension_HorizontalFieldOfView"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_ICCProfile: CFString = "kCMFormatDescriptionExtension_ICCProfile"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_MasteringDisplayColorVolume: CFString = "kCMFormatDescriptionExtension_MasteringDisplayColorVolume"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_OriginalCompressionSettings: CFString = "kCMFormatDescriptionExtension_OriginalCompressionSettings"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_ProtectedContentOriginalFormat: CFString = "kCMFormatDescriptionExtension_ProtectedContentOriginalFormat"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_VerbatimISOSampleEntry: CFString = "kCMFormatDescriptionExtension_VerbatimISOSampleEntry"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_VerbatimImageDescription: CFString = "kCMFormatDescriptionExtension_VerbatimImageDescription"
nonisolated(unsafe) public let kCMHEVCTemporalLevelInfoKey_ConstraintIndicatorFlags: CFString = "kCMHEVCTemporalLevelInfoKey_ConstraintIndicatorFlags"
nonisolated(unsafe) public let kCMHEVCTemporalLevelInfoKey_LevelIndex: CFString = "kCMHEVCTemporalLevelInfoKey_LevelIndex"
nonisolated(unsafe) public let kCMHEVCTemporalLevelInfoKey_ProfileCompatibilityFlags: CFString = "kCMHEVCTemporalLevelInfoKey_ProfileCompatibilityFlags"
nonisolated(unsafe) public let kCMHEVCTemporalLevelInfoKey_ProfileIndex: CFString = "kCMHEVCTemporalLevelInfoKey_ProfileIndex"
nonisolated(unsafe) public let kCMHEVCTemporalLevelInfoKey_ProfileSpace: CFString = "kCMHEVCTemporalLevelInfoKey_ProfileSpace"
nonisolated(unsafe) public let kCMHEVCTemporalLevelInfoKey_TemporalLevel: CFString = "kCMHEVCTemporalLevelInfoKey_TemporalLevel"
nonisolated(unsafe) public let kCMHEVCTemporalLevelInfoKey_TierFlag: CFString = "kCMHEVCTemporalLevelInfoKey_TierFlag"
nonisolated(unsafe) public let kCMMetadataBaseDataType_AffineTransformF64: CFString = "kCMMetadataBaseDataType_AffineTransformF64"
nonisolated(unsafe) public let kCMMetadataFormatDescriptionKey_ConformingDataTypes: CFString = "kCMMetadataFormatDescriptionKey_ConformingDataTypes"
nonisolated(unsafe) public let kCMMetadataFormatDescriptionKey_DataType: CFString = "kCMMetadataFormatDescriptionKey_DataType"
nonisolated(unsafe) public let kCMMetadataFormatDescriptionKey_DataTypeNamespace: CFString = "kCMMetadataFormatDescriptionKey_DataTypeNamespace"
nonisolated(unsafe) public let kCMMetadataFormatDescriptionKey_LanguageTag: CFString = "kCMMetadataFormatDescriptionKey_LanguageTag"
nonisolated(unsafe) public let kCMMetadataFormatDescriptionKey_LocalID: CFString = "kCMMetadataFormatDescriptionKey_LocalID"
nonisolated(unsafe) public let kCMMetadataFormatDescriptionKey_Namespace: CFString = "kCMMetadataFormatDescriptionKey_Namespace"
nonisolated(unsafe) public let kCMMetadataFormatDescriptionKey_SetupData: CFString = "kCMMetadataFormatDescriptionKey_SetupData"
nonisolated(unsafe) public let kCMMetadataFormatDescriptionKey_StructuralDependency: CFString = "kCMMetadataFormatDescriptionKey_StructuralDependency"
nonisolated(unsafe) public let kCMMetadataFormatDescriptionKey_Value: CFString = "kCMMetadataFormatDescriptionKey_Value"
nonisolated(unsafe) public let kCMMetadataFormatDescriptionMetadataSpecificationKey_DataType: CFString = "kCMMetadataFormatDescriptionMetadataSpecificationKey_DataType"
nonisolated(unsafe) public let kCMMetadataFormatDescriptionMetadataSpecificationKey_ExtendedLanguageTag: CFString = "kCMMetadataFormatDescriptionMetadataSpecificationKey_ExtendedLanguageTag"
nonisolated(unsafe) public let kCMMetadataFormatDescriptionMetadataSpecificationKey_Identifier: CFString = "kCMMetadataFormatDescriptionMetadataSpecificationKey_Identifier"
nonisolated(unsafe) public let kCMMetadataFormatDescriptionMetadataSpecificationKey_SetupData: CFString = "kCMMetadataFormatDescriptionMetadataSpecificationKey_SetupData"
nonisolated(unsafe) public let kCMMetadataFormatDescriptionMetadataSpecificationKey_StructuralDependency: CFString = "kCMMetadataFormatDescriptionMetadataSpecificationKey_StructuralDependency"
nonisolated(unsafe) public let kCMMetadataFormatDescription_StructuralDependencyKey_DependencyIsInvalidFlag: CFString = "kCMMetadataFormatDescription_StructuralDependencyKey_DependencyIsInvalidFlag"
nonisolated(unsafe) public let kCMFormatDescriptionConformsToMPEG2VideoProfile: CFString = "kCMFormatDescriptionConformsToMPEG2VideoProfile"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_TemporalQuality: CFString = "kCMFormatDescriptionExtension_TemporalQuality"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_SpatialQuality: CFString = "kCMFormatDescriptionExtension_SpatialQuality"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_Version: CFString = "kCMFormatDescriptionExtension_Version"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_RevisionLevel: CFString = "kCMFormatDescriptionExtension_RevisionLevel"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_Vendor: CFString = "kCMFormatDescriptionExtension_Vendor"
nonisolated(unsafe) public let kCMFormatDescriptionVendor_Apple: CFString = "kCMFormatDescriptionVendor_Apple"
nonisolated(unsafe) public let kCMFormatDescriptionKey_PixelAspectRatioHorizontalSpacing: CFString = "kCMFormatDescriptionKey_PixelAspectRatioHorizontalSpacing"
nonisolated(unsafe) public let kCMFormatDescriptionKey_PixelAspectRatioVerticalSpacing: CFString = "kCMFormatDescriptionKey_PixelAspectRatioVerticalSpacing"
// let kCMTextDisplayFlag_obeySubtitleFormatting: CMTextDisplayFlags
nonisolated(unsafe) public let kCMTextFormatDescriptionColor_Red: CFString = "kCMTextFormatDescriptionColor_Red"
nonisolated(unsafe) public let kCMTextFormatDescriptionColor_Green: CFString = "kCMTextFormatDescriptionColor_Green"
nonisolated(unsafe) public let kCMTextFormatDescriptionColor_Blue: CFString = "kCMTextFormatDescriptionColor_Blue"
nonisolated(unsafe) public let kCMTextFormatDescriptionColor_Alpha: CFString = "kCMTextFormatDescriptionColor_Alpha"
nonisolated(unsafe) public let kCMTextFormatDescriptionRect_Top: CFString = "kCMTextFormatDescriptionRect_Top"
nonisolated(unsafe) public let kCMTextFormatDescriptionRect_Left: CFString = "kCMTextFormatDescriptionRect_Left"
nonisolated(unsafe) public let kCMTextFormatDescriptionRect_Bottom: CFString = "kCMTextFormatDescriptionRect_Bottom"
nonisolated(unsafe) public let kCMTextFormatDescriptionRect_Right: CFString = "kCMTextFormatDescriptionRect_Right"
nonisolated(unsafe) public let kCMTextFormatDescriptionStyle_StartChar: CFString = "kCMTextFormatDescriptionStyle_StartChar"
nonisolated(unsafe) public let kCMTextFormatDescriptionStyle_Font: CFString = "kCMTextFormatDescriptionStyle_Font"
nonisolated(unsafe) public let kCMTextFormatDescriptionStyle_FontFace: CFString = "kCMTextFormatDescriptionStyle_FontFace"
nonisolated(unsafe) public let kCMTextFormatDescriptionStyle_ForegroundColor: CFString = "kCMTextFormatDescriptionStyle_ForegroundColor"
nonisolated(unsafe) public let kCMTextFormatDescriptionStyle_EndChar: CFString = "kCMTextFormatDescriptionStyle_EndChar"
nonisolated(unsafe) public let kCMTextFormatDescriptionStyle_Height: CFString = "kCMTextFormatDescriptionStyle_Height"
nonisolated(unsafe) public let kCMTextFormatDescriptionStyle_Ascent: CFString = "kCMTextFormatDescriptionStyle_Ascent"
nonisolated(unsafe) public let kCMTextFormatDescriptionStyle_FontSize: CFString = "kCMTextFormatDescriptionStyle_FontSize"
nonisolated(unsafe) public let kCMTextFormatDescriptionExtension_DisplayFlags: CFString = "kCMTextFormatDescriptionExtension_DisplayFlags"
nonisolated(unsafe) public let kCMTextFormatDescriptionExtension_BackgroundColor: CFString = "kCMTextFormatDescriptionExtension_BackgroundColor"
nonisolated(unsafe) public let kCMTextFormatDescriptionExtension_DefaultTextBox: CFString = "kCMTextFormatDescriptionExtension_DefaultTextBox"
nonisolated(unsafe) public let kCMTextFormatDescriptionExtension_DefaultStyle: CFString = "kCMTextFormatDescriptionExtension_DefaultStyle"
nonisolated(unsafe) public let kCMTextFormatDescriptionExtension_HorizontalJustification: CFString = "kCMTextFormatDescriptionExtension_HorizontalJustification"
nonisolated(unsafe) public let kCMTextFormatDescriptionExtension_VerticalJustification: CFString = "kCMTextFormatDescriptionExtension_VerticalJustification"
nonisolated(unsafe) public let kCMTextFormatDescriptionExtension_FontTable: CFString = "kCMTextFormatDescriptionExtension_FontTable"
nonisolated(unsafe) public let kCMTextFormatDescriptionExtension_TextJustification: CFString = "kCMTextFormatDescriptionExtension_TextJustification"
nonisolated(unsafe) public let kCMTextFormatDescriptionExtension_DefaultFontName: CFString = "kCMTextFormatDescriptionExtension_DefaultFontName"
public let kCMTimeCodeFlag_DropFrame: UInt32 = 0
public let kCMTimeCodeFlag_24HourMax: UInt32 = 0
public let kCMTimeCodeFlag_NegTimesOK: UInt32 = 0
nonisolated(unsafe) public let kCMTimeCodeFormatDescriptionKey_LangCode: CFString = "kCMTimeCodeFormatDescriptionKey_LangCode"
nonisolated(unsafe) public let kCMTimeCodeFormatDescriptionKey_Value: CFString = "kCMTimeCodeFormatDescriptionKey_Value"
nonisolated(unsafe) public let kCMTimeCodeFormatDescriptionExtension_SourceReferenceName: CFString = "kCMTimeCodeFormatDescriptionExtension_SourceReferenceName"
nonisolated(unsafe) public let kCMFormatDescriptionTransferFunction_ITU_R_2020: CFString = "kCMFormatDescriptionTransferFunction_ITU_R_2020"
nonisolated(unsafe) public let kCMFormatDescriptionTransferFunction_ITU_R_709_2: CFString = "kCMFormatDescriptionTransferFunction_ITU_R_709_2"
nonisolated(unsafe) public let kCMFormatDescriptionTransferFunction_SMPTE_240M_1995: CFString = "kCMFormatDescriptionTransferFunction_SMPTE_240M_1995"
nonisolated(unsafe) public let kCMFormatDescriptionTransferFunction_SMPTE_ST_428_1: CFString = "kCMFormatDescriptionTransferFunction_SMPTE_ST_428_1"
nonisolated(unsafe) public let kCMFormatDescriptionTransferFunction_UseGamma: CFString = "kCMFormatDescriptionTransferFunction_UseGamma"
public let kCMMPEG2VideoProfile_HDV_720p30: Int32 = 0
public let kCMMPEG2VideoProfile_HDV_1080i60: Int32 = 0
public let kCMMPEG2VideoProfile_HDV_1080i50: Int32 = 0
public let kCMMPEG2VideoProfile_HDV_720p24: Int32 = 0
public let kCMMPEG2VideoProfile_HDV_720p25: Int32 = 0
public let kCMMPEG2VideoProfile_HDV_1080p24: Int32 = 0
public let kCMMPEG2VideoProfile_HDV_1080p25: Int32 = 0
public let kCMMPEG2VideoProfile_HDV_1080p30: Int32 = 0
public let kCMMPEG2VideoProfile_HDV_720p60: Int32 = 0
public let kCMMPEG2VideoProfile_HDV_720p50: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD_1080i60_VBR35: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD_1080i50_VBR35: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD_1080p24_VBR35: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD_1080p25_VBR35: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD_1080p30_VBR35: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_EX_720p24_VBR35: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_EX_720p25_VBR35: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_EX_720p30_VBR35: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_EX_720p50_VBR35: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_EX_720p60_VBR35: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_EX_1080i60_VBR35: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_EX_1080i50_VBR35: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_EX_1080p24_VBR35: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_EX_1080p25_VBR35: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_EX_1080p30_VBR35: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD422_720p50_CBR50: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD422_720p60_CBR50: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD422_1080i60_CBR50: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD422_1080i50_CBR50: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD422_1080p24_CBR50: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD422_1080p25_CBR50: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD422_1080p30_CBR50: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD_540p: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD422_540p: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD422_720p24_CBR50: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD422_720p25_CBR50: Int32 = 0
public let kCMMPEG2VideoProfile_XDCAM_HD422_720p30_CBR50: Int32 = 0
public let kCMMPEG2VideoProfile_XF: Int32 = 0
nonisolated(unsafe) public let kCMFormatDescriptionYCbCrMatrix_ITU_R_2020: CFString = "kCMFormatDescriptionYCbCrMatrix_ITU_R_2020"
nonisolated(unsafe) public let kCMFormatDescriptionYCbCrMatrix_ITU_R_601_4: CFString = "kCMFormatDescriptionYCbCrMatrix_ITU_R_601_4"
nonisolated(unsafe) public let kCMFormatDescriptionYCbCrMatrix_ITU_R_709_2: CFString = "kCMFormatDescriptionYCbCrMatrix_ITU_R_709_2"
nonisolated(unsafe) public let kCMFormatDescriptionYCbCrMatrix_SMPTE_240M_1995: CFString = "kCMFormatDescriptionYCbCrMatrix_SMPTE_240M_1995"
// let kCMAttachmentMode_ShouldNotPropagate: CMAttachmentMode
// let kCMAttachmentMode_ShouldPropagate: CMAttachmentMode
nonisolated(unsafe) public let kCMSampleAttachmentKey_HEVCTemporalLevelInfo: CFString = "kCMSampleAttachmentKey_HEVCTemporalLevelInfo"
nonisolated(unsafe) public let kCMSampleAttachmentKey_HEVCTemporalSubLayerAccess: CFString = "kCMSampleAttachmentKey_HEVCTemporalSubLayerAccess"
nonisolated(unsafe) public let kCMSampleAttachmentKey_HEVCStepwiseTemporalSubLayerAccess: CFString = "kCMSampleAttachmentKey_HEVCStepwiseTemporalSubLayerAccess"
nonisolated(unsafe) public let kCMSampleAttachmentKey_HEVCSyncSampleNALUnitType: CFString = "kCMSampleAttachmentKey_HEVCSyncSampleNALUnitType"
nonisolated(unsafe) public let kCMSampleAttachmentKey_CryptorSubsampleAuxiliaryData: CFString = "kCMSampleAttachmentKey_CryptorSubsampleAuxiliaryData"
nonisolated(unsafe) public let kCMSampleAttachmentKey_AudioIndependentSampleDecoderRefreshCount: CFString = "kCMSampleAttachmentKey_AudioIndependentSampleDecoderRefreshCount"
public func CMTimeMakeWithEpoch(value: Int64, timescale: Int32, epoch: Int64) -> CMTime { _idle(); return .invalid }
public func CMTimeMakeFromDictionary(_ a: CFDictionary?) -> CMTime { _idle(); return .invalid }
public func CMTIME_IS_VALID(_ a: CMTime) -> Bool { _idle(); return false }
public func CMTIME_IS_INVALID(_ a: CMTime) -> Bool { _idle(); return false }
public func CMTIME_IS_POSITIVEINFINITY(_ a: CMTime) -> Bool { _idle(); return false }
public func CMTIME_IS_NEGATIVEINFINITY(_ a: CMTime) -> Bool { _idle(); return false }
public func CMTIME_IS_INDEFINITE(_ a: CMTime) -> Bool { _idle(); return false }
public func CMTIME_IS_NUMERIC(_ a: CMTime) -> Bool { _idle(); return false }
public func CMTIME_HAS_BEEN_ROUNDED(_ a: CMTime) -> Bool { _idle(); return false }
public func CMTimeShow(_ a: CMTime) { _idle() }
public func CMTimeCopyDescription(allocator: CFAllocator? = nil, time: CMTime) -> CFString? { _idle(); return nil }
public func CMTimeCopyAsDictionary(_ a: CMTime, allocator: CFAllocator? = nil) -> CFDictionary? { _idle(); return nil }
nonisolated(unsafe) public let kCMTimeValueKey: CFString = "kCMTimeValueKey"
nonisolated(unsafe) public let kCMTimeScaleKey: CFString = "kCMTimeScaleKey"
nonisolated(unsafe) public let kCMTimeEpochKey: CFString = "kCMTimeEpochKey"
nonisolated(unsafe) public let kCMTimeFlagsKey: CFString = "kCMTimeFlagsKey"
public func CMTimeRangeMakeFromDictionary(_ a: CFDictionary) -> CMTimeRange { _idle(); return CMTimeRange(start: .zero, duration: .zero) }
public func CMTimeRangeContainsTimeRange(_ a: CMTimeRange, otherRange: CMTimeRange) -> Bool { _idle(); return false }
public func CMTIMERANGE_IS_EMPTY(_ a: CMTimeRange) -> Bool { _idle(); return false }
public func CMTIMERANGE_IS_INDEFINITE(_ a: CMTimeRange) -> Bool { _idle(); return false }
public func CMTIMERANGE_IS_INVALID(_ a: CMTimeRange) -> Bool { _idle(); return false }
public func CMTIMERANGE_IS_VALID(_ a: CMTimeRange) -> Bool { _idle(); return false }
public func CMTimeRangeGetIntersection(_ a: CMTimeRange, otherRange: CMTimeRange) -> CMTimeRange { _idle(); return CMTimeRange(start: .zero, duration: .zero) }
public func CMTimeRangeGetUnion(_ a: CMTimeRange, otherRange: CMTimeRange) -> CMTimeRange { _idle(); return CMTimeRange(start: .zero, duration: .zero) }
public func CMTimeClampToRange(_ a: CMTime, range: CMTimeRange) -> CMTime { _idle(); return .invalid }
public func CMTimeMapDurationFromRangeToRange(_ a: CMTime, fromRange: CMTimeRange, toRange: CMTimeRange) -> CMTime { _idle(); return .invalid }
public func CMTimeMapTimeFromRangeToRange(_ a: CMTime, fromRange: CMTimeRange, toRange: CMTimeRange) -> CMTime { _idle(); return .invalid }
public func CMTimeRangeCopyAsDictionary(_ a: CMTimeRange, allocator: CFAllocator? = nil) -> CFDictionary? { _idle(); return nil }
public func CMTimeRangeCopyDescription(allocator: CFAllocator? = nil, range: CMTimeRange) -> CFString? { _idle(); return nil }
public func CMTimeRangeShow(_ a: CMTimeRange) { _idle() }
nonisolated(unsafe) public let kCMTimeRangeStartKey: CFString = "kCMTimeRangeStartKey"
nonisolated(unsafe) public let kCMTimeRangeDurationKey: CFString = "kCMTimeRangeDurationKey"
public func CMTimeMappingCopyAsDictionary(_ a: CMTimeMapping, allocator: CFAllocator? = nil) -> CFDictionary? { _idle(); return nil }
public func CMTimeMappingCopyDescription(allocator: CFAllocator? = nil, mapping: CMTimeMapping) -> CFString? { _idle(); return nil }
public func CMTimeMappingShow(_ a: CMTimeMapping) { _idle() }
nonisolated(unsafe) public let kCMTimeMappingSourceKey: CFString = "kCMTimeMappingSourceKey"
nonisolated(unsafe) public let kCMTimeMappingTargetKey: CFString = "kCMTimeMappingTargetKey"
public func CMClockGetHostTimeClock() -> CMClock { _idle(); return CMClock() }
public func CMClockInvalidate(_ a: CMClock) { _idle() }
public func CMClockGetTime(_ a: CMClock) -> CMTime { _idle(); return .invalid }
public func CMClockGetAnchorTime(_ a: CMClock, clockTimeOut: UnsafeMutablePointer<CMTime>, referenceClockTimeOut: UnsafeMutablePointer<CMTime>) -> OSStatus { _idle(); return -4 }
public func CMClockConvertHostTimeToSystemUnits(_ a: CMTime) -> UInt64 { _idle(); return 0 }
public func CMClockMakeHostTimeFromSystemUnits(_ a: UInt64) -> CMTime { _idle(); return .invalid }
public func CMClockMightDrift(_ a: CMClock, otherClock: CMClock) -> Bool { _idle(); return false }
public func CMClockGetTypeID() -> CFTypeID { _missing("CMClockGetTypeID") }
public let kCMClockError_MissingRequiredParameter: OSStatus = 0
public let kCMClockError_InvalidParameter: OSStatus = 0
public let kCMClockError_AllocationFailed: OSStatus = 0
public let kCMClockError_UnsupportedOperation: OSStatus = 0
public let kCMTimebaseError_MissingRequiredParameter: OSStatus = 0
public let kCMTimebaseError_InvalidParameter: OSStatus = 0
public let kCMTimebaseError_AllocationFailed: OSStatus = 0
public let kCMTimebaseError_TimerIntervalTooShort: OSStatus = 0
public let kCMTimebaseError_ReadOnly: OSStatus = 0
public let kCMSyncError_MissingRequiredParameter: OSStatus = 0
public let kCMSyncError_InvalidParameter: OSStatus = 0
public let kCMSyncError_AllocationFailed: OSStatus = 0
public let kCMSyncError_RateMustBeNonZero: OSStatus = 0
nonisolated(unsafe) public let kCMTimebaseNotification_EffectiveRateChanged: CFString = "kCMTimebaseNotification_EffectiveRateChanged"
nonisolated(unsafe) public let kCMTimebaseNotification_TimeJumped: CFString = "kCMTimebaseNotification_TimeJumped"
public func CMAudioClockCreate(allocator: CFAllocator? = nil, clockOut: UnsafeMutablePointer<CMClock?>) -> OSStatus { _idle(); return -4 }
public func CMAudioDeviceClockCreate(allocator: CFAllocator? = nil, deviceUID: CFString? = nil, clockOut: UnsafeMutablePointer<CMClock?>) -> OSStatus { _idle(); return -4 }
public func CMAudioDeviceClockSetAudioDeviceUID(_ a: CMClock, deviceUID: CFString? = nil) -> OSStatus { _idle(); return -4 }
public func CMTimebaseCreateWithSourceClock(allocator: CFAllocator? = nil, sourceClock: CMClock, timebaseOut: UnsafeMutablePointer<CMTimebase?>) -> OSStatus { _idle(); return -4 }
public func CMTimebaseCreateWithSourceTimebase(allocator: CFAllocator? = nil, sourceTimebase: CMTimebase, timebaseOut: UnsafeMutablePointer<CMTimebase?>) -> OSStatus { _idle(); return -4 }
public func CMTimebaseCopySourceClock(_ a: CMTimebase) -> CMClock? { _idle(); return nil }
public func CMTimebaseCopySourceTimebase(_ a: CMTimebase) -> CMTimebase? { _idle(); return nil }
public func CMTimebaseCopyUltimateSourceClock(_ a: CMTimebase) -> CMClock { _idle(); return CMClock() }
public func CMTimebaseGetTime(_ a: CMTimebase) -> CMTime { _idle(); return .invalid }
public func CMTimebaseGetTimeAndRate(_ a: CMTimebase, timeOut: UnsafeMutablePointer<CMTime>? = nil, rateOut: UnsafeMutablePointer<Float64>? = nil) -> OSStatus { _idle(); return -4 }
public func CMTimebaseSetTime(_ a: CMTimebase, time: CMTime) -> OSStatus { _idle(); return -4 }
public func CMTimebaseSetSourceClock(_ a: CMTimebase, _ b: CMClock) -> OSStatus { _idle(); return -4 }
public func CMTimebaseSetSourceTimebase(_ a: CMTimebase, _ b: CMTimebase) -> OSStatus { _idle(); return -4 }
public func CMTimebaseSetAnchorTime(_ a: CMTimebase, timebaseTime: CMTime, immediateSourceTime: CMTime) -> OSStatus { _idle(); return -4 }
public func CMTimebaseGetRate(_ a: CMTimebase) -> Float64 { _missing("CMTimebaseGetRate") }
public func CMTimebaseGetEffectiveRate(_ a: CMTimebase) -> Float64 { _missing("CMTimebaseGetEffectiveRate") }
public func CMTimebaseSetRate(_ a: CMTimebase, rate: Float64) -> OSStatus { _idle(); return -4 }
public func CMTimebaseSetRateAndAnchorTime(_ a: CMTimebase, rate: Float64, anchorTime: CMTime, immediateSourceTime: CMTime) -> OSStatus { _idle(); return -4 }
public func CMTimebaseAddTimer(_ a: CMTimebase, timer: CFRunLoopTimer, runloop: CFRunLoop) -> OSStatus { _idle(); return -4 }
public func CMTimebaseRemoveTimer(_ a: CMTimebase, timer: CFRunLoopTimer) -> OSStatus { _idle(); return -4 }
public func CMTimebaseSetTimerNextFireTime(_ a: CMTimebase, timer: CFRunLoopTimer, fireTime: CMTime, flags: UInt32) -> OSStatus { _idle(); return -4 }
public func CMTimebaseSetTimerToFireImmediately(_ a: CMTimebase, timer: CFRunLoopTimer) -> OSStatus { _idle(); return -4 }
public func CMTimebaseNotificationBarrier(_ a: CMTimebase) -> OSStatus { _idle(); return -4 }
public func CMTimebaseGetTypeID() -> CFTypeID { _missing("CMTimebaseGetTypeID") }
nonisolated(unsafe) public let kCMTimebaseNotificationKey_EventTime: CFString = "kCMTimebaseNotificationKey_EventTime"
public func CMTimebaseSetRateAndAnchorTime(_ a: CMTimebase, rate: Double, anchorTime: CMTime, immediateMasterTime: CMTime) { _idle() }
public func CMTimebaseGetMasterTimebase(_ a: CMTimebase) -> CMTimebase? { _idle(); return nil }
public func CMTimebaseGetMasterClock(_ a: CMTimebase) -> CMClock? { _idle(); return nil }
public func CMTimebaseGetUltimateMasterClock(_ a: CMTimebase) -> CMClock? { _idle(); return nil }
public func CMTimebaseSetMasterClock(_ a: CMTimebase, _ b: CMClock) -> OSStatus { _idle(); return -4 }
public func CMTimebaseSetMasterTimebase(_ a: CMTimebase, _ b: CMTimebase) -> OSStatus { _idle(); return -4 }
public func CMTimebaseSetAnchorTime(_ a: CMTimebase, timebaseTime: CMTime, immediateMasterTime: CMTime) { _idle() }
public func CMTimebaseCopyMasterClock(_ a: CMTimebase) -> CMClock? { _idle(); return nil }
public func CMTimebaseCopyMasterTimebase(_ a: CMTimebase) -> CMTimebase? { _idle(); return nil }
public func CMTimebaseCopyUltimateMasterClock(_ a: CMTimebase) -> CMClock { _idle(); return CMClock() }
public func CMTimebaseCreateWithMasterClock(allocator: CFAllocator? = nil, masterClock: CMClock, timebaseOut: UnsafeMutablePointer<CMTimebase?>) -> OSStatus { _idle(); return -4 }
public func CMTimebaseCreateWithMasterTimebase(allocator: CFAllocator? = nil, masterTimebase: CMTimebase, timebaseOut: UnsafeMutablePointer<CMTimebase?>) -> OSStatus { _idle(); return -4 }
nonisolated(unsafe) public let kCMTextMarkupAttribute_FontFamilyName: CFString = "kCMTextMarkupAttribute_FontFamilyName"
nonisolated(unsafe) public let kCMTextMarkupAttribute_GenericFontFamilyName: CFString = "kCMTextMarkupAttribute_GenericFontFamilyName"
nonisolated(unsafe) public let kCMTextMarkupGenericFontName_Default: CFString = "kCMTextMarkupGenericFontName_Default"
nonisolated(unsafe) public let kCMTextMarkupGenericFontName_Serif: CFString = "kCMTextMarkupGenericFontName_Serif"
nonisolated(unsafe) public let kCMTextMarkupGenericFontName_SansSerif: CFString = "kCMTextMarkupGenericFontName_SansSerif"
nonisolated(unsafe) public let kCMTextMarkupGenericFontName_Monospace: CFString = "kCMTextMarkupGenericFontName_Monospace"
nonisolated(unsafe) public let kCMTextMarkupGenericFontName_MonospaceSerif: CFString = "kCMTextMarkupGenericFontName_MonospaceSerif"
nonisolated(unsafe) public let kCMTextMarkupGenericFontName_MonospaceSansSerif: CFString = "kCMTextMarkupGenericFontName_MonospaceSansSerif"
nonisolated(unsafe) public let kCMTextMarkupGenericFontName_ProportionalSerif: CFString = "kCMTextMarkupGenericFontName_ProportionalSerif"
nonisolated(unsafe) public let kCMTextMarkupGenericFontName_ProportionalSansSerif: CFString = "kCMTextMarkupGenericFontName_ProportionalSansSerif"
nonisolated(unsafe) public let kCMTextMarkupGenericFontName_SmallCapital: CFString = "kCMTextMarkupGenericFontName_SmallCapital"
nonisolated(unsafe) public let kCMTextMarkupGenericFontName_Casual: CFString = "kCMTextMarkupGenericFontName_Casual"
nonisolated(unsafe) public let kCMTextMarkupGenericFontName_Cursive: CFString = "kCMTextMarkupGenericFontName_Cursive"
nonisolated(unsafe) public let kCMTextMarkupGenericFontName_Fantasy: CFString = "kCMTextMarkupGenericFontName_Fantasy"
nonisolated(unsafe) public let kCMTextMarkupAttribute_BaseFontSizePercentageRelativeToVideoHeight: CFString = "kCMTextMarkupAttribute_BaseFontSizePercentageRelativeToVideoHeight"
nonisolated(unsafe) public let kCMTextMarkupAttribute_RelativeFontSize: CFString = "kCMTextMarkupAttribute_RelativeFontSize"
nonisolated(unsafe) public let kCMTextMarkupAttribute_BoldStyle: CFString = "kCMTextMarkupAttribute_BoldStyle"
nonisolated(unsafe) public let kCMTextMarkupAttribute_ItalicStyle: CFString = "kCMTextMarkupAttribute_ItalicStyle"
nonisolated(unsafe) public let kCMTextMarkupAttribute_UnderlineStyle: CFString = "kCMTextMarkupAttribute_UnderlineStyle"
nonisolated(unsafe) public let kCMTextMarkupAttribute_CharacterEdgeStyle: CFString = "kCMTextMarkupAttribute_CharacterEdgeStyle"
nonisolated(unsafe) public let kCMTextMarkupCharacterEdgeStyle_None: CFString = "kCMTextMarkupCharacterEdgeStyle_None"
nonisolated(unsafe) public let kCMTextMarkupCharacterEdgeStyle_Raised: CFString = "kCMTextMarkupCharacterEdgeStyle_Raised"
nonisolated(unsafe) public let kCMTextMarkupCharacterEdgeStyle_Depressed: CFString = "kCMTextMarkupCharacterEdgeStyle_Depressed"
nonisolated(unsafe) public let kCMTextMarkupCharacterEdgeStyle_Uniform: CFString = "kCMTextMarkupCharacterEdgeStyle_Uniform"
nonisolated(unsafe) public let kCMTextMarkupCharacterEdgeStyle_DropShadow: CFString = "kCMTextMarkupCharacterEdgeStyle_DropShadow"
nonisolated(unsafe) public let kCMTextMarkupAttribute_ForegroundColorARGB: CFString = "kCMTextMarkupAttribute_ForegroundColorARGB"
nonisolated(unsafe) public let kCMTextMarkupAttribute_BackgroundColorARGB: CFString = "kCMTextMarkupAttribute_BackgroundColorARGB"
nonisolated(unsafe) public let kCMTextMarkupAttribute_CharacterBackgroundColorARGB: CFString = "kCMTextMarkupAttribute_CharacterBackgroundColorARGB"
nonisolated(unsafe) public let kCMTextMarkupAttribute_VerticalLayout: CFString = "kCMTextMarkupAttribute_VerticalLayout"
nonisolated(unsafe) public let kCMTextVerticalLayout_LeftToRight: CFString = "kCMTextVerticalLayout_LeftToRight"
nonisolated(unsafe) public let kCMTextVerticalLayout_RightToLeft: CFString = "kCMTextVerticalLayout_RightToLeft"
nonisolated(unsafe) public let kCMTextMarkupAttribute_Alignment: CFString = "kCMTextMarkupAttribute_Alignment"
nonisolated(unsafe) public let kCMTextMarkupAlignmentType_Start: CFString = "kCMTextMarkupAlignmentType_Start"
nonisolated(unsafe) public let kCMTextMarkupAlignmentType_Middle: CFString = "kCMTextMarkupAlignmentType_Middle"
nonisolated(unsafe) public let kCMTextMarkupAlignmentType_End: CFString = "kCMTextMarkupAlignmentType_End"
nonisolated(unsafe) public let kCMTextMarkupAlignmentType_Left: CFString = "kCMTextMarkupAlignmentType_Left"
nonisolated(unsafe) public let kCMTextMarkupAlignmentType_Right: CFString = "kCMTextMarkupAlignmentType_Right"
nonisolated(unsafe) public let kCMTextMarkupAttribute_TextPositionPercentageRelativeToWritingDirection: CFString = "kCMTextMarkupAttribute_TextPositionPercentageRelativeToWritingDirection"
nonisolated(unsafe) public let kCMTextMarkupAttribute_OrthogonalLinePositionPercentageRelativeToWritingDirection: CFString = "kCMTextMarkupAttribute_OrthogonalLinePositionPercentageRelativeToWritingDirection"
nonisolated(unsafe) public let kCMTextMarkupAttribute_WritingDirectionSizePercentage: CFString = "kCMTextMarkupAttribute_WritingDirectionSizePercentage"
public func CMMetadataCreateIdentifierForKeyAndKeySpace(allocator: CFAllocator? = nil, key: CFTypeRef, keySpace: CFString, identifierOut: UnsafeMutablePointer<CFString?>) -> OSStatus { _idle(); return -4 }
public func CMMetadataCreateKeyFromIdentifier(allocator: CFAllocator? = nil, identifier: CFString, keyOut: UnsafeMutablePointer<CFTypeRef?>) -> OSStatus { _idle(); return -4 }
public func CMMetadataCreateKeyFromIdentifierAsCFData(allocator: CFAllocator? = nil, identifier: CFString, keyOut: UnsafeMutablePointer<CFData?>) -> OSStatus { _idle(); return -4 }
public func CMMetadataCreateKeySpaceFromIdentifier(allocator: CFAllocator? = nil, identifier: CFString, keySpaceOut: UnsafeMutablePointer<CFString?>) -> OSStatus { _idle(); return -4 }
public func CMMetadataDataTypeRegistryRegisterDataType(_ a: CFString, description: CFString, conformingDataTypes: CFArray) -> OSStatus { _idle(); return -4 }
public func CMMetadataDataTypeRegistryDataTypeIsRegistered(_ a: CFString) -> Bool { _idle(); return false }
public func CMMetadataDataTypeRegistryGetDataTypeDescription(_ a: CFString) -> CFString { _idle(); return "CMMetadataDataTypeRegistryGetDataTypeDescription" as NSString }
public func CMMetadataDataTypeRegistryGetConformingDataTypes(_ a: CFString) -> CFArray { _idle(); return NSArray() }
public func CMMetadataDataTypeRegistryDataTypeConformsToDataType(_ a: CFString, conformsTo: CFString) -> Bool { _idle(); return false }
public func CMMetadataDataTypeRegistryDataTypeIsBaseDataType(_ a: CFString) -> Bool { _idle(); return false }
public func CMMetadataDataTypeRegistryGetBaseDataTypeForConformingDataType(_ a: CFString) -> CFString { _idle(); return "CMMetadataDataTypeRegistryGetBaseDataTypeForConformingDataType" as NSString }
public func CMMetadataDataTypeRegistryGetBaseDataTypes() -> CFArray? { _idle(); return nil }
public let kCMMetadataIdentifierError_AllocationFailed: OSStatus = 0
public let kCMMetadataIdentifierError_BadIdentifier: OSStatus = 0
public let kCMMetadataIdentifierError_BadKey: OSStatus = 0
public let kCMMetadataIdentifierError_BadKeyLength: OSStatus = 0
public let kCMMetadataIdentifierError_BadKeySpace: OSStatus = 0
public let kCMMetadataIdentifierError_BadKeyType: OSStatus = 0
public let kCMMetadataIdentifierError_BadNumberKey: OSStatus = 0
public let kCMMetadataIdentifierError_NoKeyValueAvailable: OSStatus = 0
public let kCMMetadataIdentifierError_RequiredParameterMissing: OSStatus = 0
public let kCMMetadataDataTypeRegistryError_AllocationFailed: OSStatus = 0
public let kCMMetadataDataTypeRegistryError_BadDataTypeIdentifier: OSStatus = 0
public let kCMMetadataDataTypeRegistryError_DataTypeAlreadyRegistered: OSStatus = 0
public let kCMMetadataDataTypeRegistryError_MultipleConformingBaseTypes: OSStatus = 0
public let kCMMetadataDataTypeRegistryError_RequiredParameterMissing: OSStatus = 0
public let kCMMetadataDataTypeRegistryError_RequiresConformingBaseType: OSStatus = 0
nonisolated(unsafe) public let kCMMetadataKeySpace_QuickTimeUserData: CFString = "kCMMetadataKeySpace_QuickTimeUserData"
nonisolated(unsafe) public let kCMMetadataKeySpace_ISOUserData: CFString = "kCMMetadataKeySpace_ISOUserData"
nonisolated(unsafe) public let kCMMetadataKeySpace_QuickTimeMetadata: CFString = "kCMMetadataKeySpace_QuickTimeMetadata"
nonisolated(unsafe) public let kCMMetadataKeySpace_iTunes: CFString = "kCMMetadataKeySpace_iTunes"
nonisolated(unsafe) public let kCMMetadataKeySpace_ID3: CFString = "kCMMetadataKeySpace_ID3"
nonisolated(unsafe) public let kCMMetadataKeySpace_Icy: CFString = "kCMMetadataKeySpace_Icy"
nonisolated(unsafe) public let kCMMetadataKeySpace_HLSDateRange: CFString = "kCMMetadataKeySpace_HLSDateRange"
nonisolated(unsafe) public let kCMMetadataIdentifier_QuickTimeMetadataLocation_ISO6709: CFString = "kCMMetadataIdentifier_QuickTimeMetadataLocation_ISO6709"
nonisolated(unsafe) public let kCMMetadataIdentifier_QuickTimeMetadataDirection_Facing: CFString = "kCMMetadataIdentifier_QuickTimeMetadataDirection_Facing"
nonisolated(unsafe) public let kCMMetadataIdentifier_QuickTimeMetadataPreferredAffineTransform: CFString = "kCMMetadataIdentifier_QuickTimeMetadataPreferredAffineTransform"
nonisolated(unsafe) public let kCMMetadataIdentifier_QuickTimeMetadataVideoOrientation: CFString = "kCMMetadataIdentifier_QuickTimeMetadataVideoOrientation"
nonisolated(unsafe) public let kCMMetadataIdentifier_QuickTimeMetadataLivePhotoStillImageTransformReferenceDimensions: CFString = "kCMMetadataIdentifier_QuickTimeMetadataLivePhotoStillImageTransformReferenceDimensions"
nonisolated(unsafe) public let kCMMetadataIdentifier_QuickTimeMetadataLivePhotoStillImageTransform: CFString = "kCMMetadataIdentifier_QuickTimeMetadataLivePhotoStillImageTransform"
nonisolated(unsafe) public let kCMMetadataBaseDataType_RawData: CFString = "kCMMetadataBaseDataType_RawData"
nonisolated(unsafe) public let kCMMetadataBaseDataType_UTF8: CFString = "kCMMetadataBaseDataType_UTF8"
nonisolated(unsafe) public let kCMMetadataBaseDataType_UTF16: CFString = "kCMMetadataBaseDataType_UTF16"
nonisolated(unsafe) public let kCMMetadataBaseDataType_GIF: CFString = "kCMMetadataBaseDataType_GIF"
nonisolated(unsafe) public let kCMMetadataBaseDataType_JPEG: CFString = "kCMMetadataBaseDataType_JPEG"
nonisolated(unsafe) public let kCMMetadataBaseDataType_PNG: CFString = "kCMMetadataBaseDataType_PNG"
nonisolated(unsafe) public let kCMMetadataBaseDataType_BMP: CFString = "kCMMetadataBaseDataType_BMP"
nonisolated(unsafe) public let kCMMetadataBaseDataType_Float32: CFString = "kCMMetadataBaseDataType_Float32"
nonisolated(unsafe) public let kCMMetadataBaseDataType_Float64: CFString = "kCMMetadataBaseDataType_Float64"
nonisolated(unsafe) public let kCMMetadataBaseDataType_SInt8: CFString = "kCMMetadataBaseDataType_SInt8"
nonisolated(unsafe) public let kCMMetadataBaseDataType_SInt16: CFString = "kCMMetadataBaseDataType_SInt16"
nonisolated(unsafe) public let kCMMetadataBaseDataType_SInt32: CFString = "kCMMetadataBaseDataType_SInt32"
nonisolated(unsafe) public let kCMMetadataBaseDataType_SInt64: CFString = "kCMMetadataBaseDataType_SInt64"
nonisolated(unsafe) public let kCMMetadataBaseDataType_UInt8: CFString = "kCMMetadataBaseDataType_UInt8"
nonisolated(unsafe) public let kCMMetadataBaseDataType_UInt16: CFString = "kCMMetadataBaseDataType_UInt16"
nonisolated(unsafe) public let kCMMetadataBaseDataType_UInt32: CFString = "kCMMetadataBaseDataType_UInt32"
nonisolated(unsafe) public let kCMMetadataBaseDataType_UInt64: CFString = "kCMMetadataBaseDataType_UInt64"
nonisolated(unsafe) public let kCMMetadataBaseDataType_PointF32: CFString = "kCMMetadataBaseDataType_PointF32"
nonisolated(unsafe) public let kCMMetadataBaseDataType_DimensionsF32: CFString = "kCMMetadataBaseDataType_DimensionsF32"
nonisolated(unsafe) public let kCMMetadataBaseDataType_RectF32: CFString = "kCMMetadataBaseDataType_RectF32"
nonisolated(unsafe) public let kCMMetadataBaseDataType_PerspectiveTransformF64: CFString = "kCMMetadataBaseDataType_PerspectiveTransformF64"
nonisolated(unsafe) public let kCMMetadataBaseDataType_PolygonF32: CFString = "kCMMetadataBaseDataType_PolygonF32"
nonisolated(unsafe) public let kCMMetadataBaseDataType_PolylineF32: CFString = "kCMMetadataBaseDataType_PolylineF32"
nonisolated(unsafe) public let kCMMetadataBaseDataType_JSON: CFString = "kCMMetadataBaseDataType_JSON"
nonisolated(unsafe) public let kCMMetadataDataType_QuickTimeMetadataLocation_ISO6709: CFString = "kCMMetadataDataType_QuickTimeMetadataLocation_ISO6709"
nonisolated(unsafe) public let kCMMetadataDataType_QuickTimeMetadataDirection: CFString = "kCMMetadataDataType_QuickTimeMetadataDirection"
public func CMSimpleQueueCreate(allocator: CFAllocator? = nil, capacity: Int32, queueOut: UnsafeMutablePointer<CMSimpleQueue?>) -> OSStatus { _idle(); return -4 }
public func CMSimpleQueueEnqueue(_ a: CMSimpleQueue, element: UnsafeRawPointer) -> OSStatus { _idle(); return -4 }
public func CMSimpleQueueDequeue(_ a: CMSimpleQueue) -> UnsafeRawPointer? { _idle(); return nil }
public func CMSimpleQueueReset(_ a: CMSimpleQueue) -> OSStatus { _idle(); return -4 }
public func CMSimpleQueueGetHead(_ a: CMSimpleQueue) -> UnsafeRawPointer? { _idle(); return nil }
public func CMSimpleQueueGetCapacity(_ a: CMSimpleQueue) -> Int32 { _idle(); return 0 }
public func CMSimpleQueueGetCount(_ a: CMSimpleQueue) -> Int32 { _idle(); return 0 }
public func CMSimpleQueueGetTypeID() -> CFTypeID { _missing("CMSimpleQueueGetTypeID") }
public let kCMSimpleQueueError_AllocationFailed: OSStatus = 0
public let kCMSimpleQueueError_QueueIsFull: OSStatus = 0
public let kCMSimpleQueueError_ParameterOutOfRange: OSStatus = 0
public let kCMSimpleQueueError_RequiredParameterMissing: OSStatus = 0
public func CMBufferQueueMarkEndOfData(_ a: CMBufferQueue) -> OSStatus { _idle(); return -4 }
public func CMBufferQueueReset(_ a: CMBufferQueue) -> OSStatus { _idle(); return -4 }
// let kCMBufferQueueTrigger_WhenDurationBecomesLessThan: CMBufferQueueTriggerCondition
// let kCMBufferQueueTrigger_WhenDurationBecomesLessThanOrEqualTo: CMBufferQueueTriggerCondition
// let kCMBufferQueueTrigger_WhenDurationBecomesGreaterThan: CMBufferQueueTriggerCondition
// let kCMBufferQueueTrigger_WhenDurationBecomesGreaterThanOrEqualTo: CMBufferQueueTriggerCondition
// let kCMBufferQueueTrigger_WhenMinPresentationTimeStampChanges: CMBufferQueueTriggerCondition
// let kCMBufferQueueTrigger_WhenMaxPresentationTimeStampChanges: CMBufferQueueTriggerCondition
// let kCMBufferQueueTrigger_WhenDataBecomesReady: CMBufferQueueTriggerCondition
// let kCMBufferQueueTrigger_WhenEndOfDataReached: CMBufferQueueTriggerCondition
// let kCMBufferQueueTrigger_WhenReset: CMBufferQueueTriggerCondition
// let kCMBufferQueueTrigger_WhenBufferCountBecomesLessThan: CMBufferQueueTriggerCondition
// let kCMBufferQueueTrigger_WhenBufferCountBecomesGreaterThan: CMBufferQueueTriggerCondition
// let kCMBufferQueueTrigger_WhenDurationBecomesGreaterThanOrEqualToAndBufferCountBecomesGreaterThan: CMBufferQueueTriggerCondition
public func CMBufferQueueGetDuration(_ a: CMBufferQueue) -> CMTime { _idle(); return .invalid }
public func CMBufferQueueGetMinDecodeTimeStamp(_ a: CMBufferQueue) -> CMTime { _idle(); return .invalid }
public func CMBufferQueueGetFirstDecodeTimeStamp(_ a: CMBufferQueue) -> CMTime { _idle(); return .invalid }
public func CMBufferQueueGetMinPresentationTimeStamp(_ a: CMBufferQueue) -> CMTime { _idle(); return .invalid }
public func CMBufferQueueGetFirstPresentationTimeStamp(_ a: CMBufferQueue) -> CMTime { _idle(); return .invalid }
public func CMBufferQueueGetEndPresentationTimeStamp(_ a: CMBufferQueue) -> CMTime { _idle(); return .invalid }
public func CMBufferQueueGetMaxPresentationTimeStamp(_ a: CMBufferQueue) -> CMTime { _idle(); return .invalid }
public func CMBufferQueueGetCallbacksForSampleBuffersSortedByOutputPTS() -> UnsafePointer<CMBufferCallbacks> { _missing("CMBufferQueueGetCallbacksForSampleBuffersSortedByOutputPTS") }
public func CMBufferQueueGetCallbacksForUnsortedSampleBuffers() -> UnsafePointer<CMBufferCallbacks> { _missing("CMBufferQueueGetCallbacksForUnsortedSampleBuffers") }
public func CMBufferQueueIsEmpty(_ a: CMBufferQueue) -> Bool { _idle(); return false }
public func CMBufferQueueGetTotalSize(_ a: CMBufferQueue) -> Int { _idle(); return 0 }
public func CMBufferQueueContainsEndOfData(_ a: CMBufferQueue) -> Bool { _idle(); return false }
public func CMBufferQueueIsAtEndOfData(_ a: CMBufferQueue) -> Bool { _idle(); return false }
public func CMBufferQueueGetTypeID() -> CFTypeID { _missing("CMBufferQueueGetTypeID") }
public let kCMBufferQueueError_AllocationFailed: OSStatus = 0
public let kCMBufferQueueError_RequiredParameterMissing: OSStatus = 0
public let kCMBufferQueueError_InvalidCMBufferCallbacksStruct: OSStatus = 0
public let kCMBufferQueueError_EnqueueAfterEndOfData: OSStatus = 0
public let kCMBufferQueueError_QueueIsFull: OSStatus = 0
public let kCMBufferQueueError_BadTriggerDuration: OSStatus = 0
public let kCMBufferQueueError_CannotModifyQueueFromTriggerCallback: OSStatus = 0
public let kCMBufferQueueError_InvalidTriggerCondition: OSStatus = 0
public let kCMBufferQueueError_InvalidTriggerToken: OSStatus = 0
public let kCMBufferQueueError_InvalidBuffer: OSStatus = 0
public func CMMemoryPoolCreate(options: CFDictionary? = nil) -> CMMemoryPool { _idle(); return CMMemoryPool() }
nonisolated(unsafe) public let kCMMemoryPoolOption_AgeOutPeriod: CFString = "kCMMemoryPoolOption_AgeOutPeriod"
public func CMMemoryPoolGetAllocator(_ a: CMMemoryPool) -> CFAllocator { _missing("CMMemoryPoolGetAllocator") }
public func CMMemoryPoolFlush(_ a: CMMemoryPool) { _idle() }
public func CMMemoryPoolInvalidate(_ a: CMMemoryPool) { _idle() }
public func CMMemoryPoolGetTypeID() -> CFTypeID { _missing("CMMemoryPoolGetTypeID") }
public let kCMMemoryPoolError_AllocationFailed: OSStatus = 0
public let kCMMemoryPoolError_InvalidParameter: OSStatus = 0
public let COREMEDIA_DECLARE_BRIDGED_TYPES: Bool = false
public let COREMEDIA_DECLARE_NULLABILITY: Bool = false
public let COREMEDIA_DECLARE_NULLABILITY_BEGIN_END: Bool = false
public let COREMEDIA_DECLARE_RETURNS_NOT_RETAINED_ON_PARAMETERS: Bool = false
public let COREMEDIA_DECLARE_RETURNS_RETAINED: Bool = false
public let COREMEDIA_DECLARE_RETURNS_RETAINED_ON_PARAMETERS: Bool = false
public let COREMEDIA_USE_DERIVED_ENUMS_FOR_CONSTANTS: Bool = false
public let CMITEMCOUNT_MAX: Int = 0
public let COREMEDIA_CMBASECLASS_VERSION_IS_POINTER_ALIGNED: Bool = false
public let COREMEDIA_DECLARE_RELEASES_ARGUMENT: Bool = false
public let COREMEDIA_FALSE: Bool = false
public let COREMEDIA_TRUE: Bool = false
public let COREMEDIA_USE_ALIGNED_CMBASECLASS_VERSION: Bool = false
public let CMTIMEBASE_USE_SOURCE_TERMINOLOGY: Int32 = 0
public let COREMEDIA_DECLARE_RETURNS_RETAINED_BLOCK: Bool = false
nonisolated(unsafe) public let kCMFormatDescriptionExtension_ProjectionKind: CFString = "kCMFormatDescriptionExtension_ProjectionKind"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_ViewPackingKind: CFString = "kCMFormatDescriptionExtension_ViewPackingKind"
nonisolated(unsafe) public let kCMFormatDescriptionLogTransferFunction_AppleLog: CFString = "kCMFormatDescriptionLogTransferFunction_AppleLog"
nonisolated(unsafe) public let kCMFormatDescriptionProjectionKind_Rectilinear: CFString = "kCMFormatDescriptionProjectionKind_Rectilinear"
nonisolated(unsafe) public let kCMFormatDescriptionViewPackingKind_OverUnder: CFString = "kCMFormatDescriptionViewPackingKind_OverUnder"
nonisolated(unsafe) public let kCMFormatDescriptionViewPackingKind_SideBySide: CFString = "kCMFormatDescriptionViewPackingKind_SideBySide"
nonisolated(unsafe) public let kCMMetadataDataType_QuickTimeMetadataMilliLux: CFString = "kCMMetadataDataType_QuickTimeMetadataMilliLux"
nonisolated(unsafe) public let kCMMetadataDataType_QuickTimeMetadataUUID: CFString = "kCMMetadataDataType_QuickTimeMetadataUUID"
nonisolated(unsafe) public let kCMMetadataIdentifier_QuickTimeMetadataSceneIlluminance: CFString = "kCMMetadataIdentifier_QuickTimeMetadataSceneIlluminance"
nonisolated(unsafe) public let kCMMetadataIdentifier_QuickTimeMetadataSegmentIdentifier: CFString = "kCMMetadataIdentifier_QuickTimeMetadataSegmentIdentifier"
nonisolated(unsafe) public let kCMSampleAttachmentKey_HDR10PlusPerFrameData: CFString = "kCMSampleAttachmentKey_HDR10PlusPerFrameData"
nonisolated(unsafe) public let kCMTextMarkupAttribute_FontFamilyNameList: CFString = "kCMTextMarkupAttribute_FontFamilyNameList"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_ConvertedFromExternalSphericalTags: CFString = "kCMFormatDescriptionExtension_ConvertedFromExternalSphericalTags"
nonisolated(unsafe) public let kCMFormatDescriptionProjectionKind_AppleImmersiveVideo: CFString = "kCMFormatDescriptionProjectionKind_AppleImmersiveVideo"
nonisolated(unsafe) public let kCMFormatDescriptionProjectionKind_Equirectangular: CFString = "kCMFormatDescriptionProjectionKind_Equirectangular"
nonisolated(unsafe) public let kCMFormatDescriptionProjectionKind_HalfEquirectangular: CFString = "kCMFormatDescriptionProjectionKind_HalfEquirectangular"
nonisolated(unsafe) public let kCMFormatDescriptionProjectionKind_ParametricImmersive: CFString = "kCMFormatDescriptionProjectionKind_ParametricImmersive"
nonisolated(unsafe) public let kCMMetadataBaseDataType_ExtendedRasterRectangleValue: CFString = "kCMMetadataBaseDataType_ExtendedRasterRectangleValue"
nonisolated(unsafe) public let kCMMetadataBaseDataType_RasterRectangleValue: CFString = "kCMMetadataBaseDataType_RasterRectangleValue"
nonisolated(unsafe) public let kCMMetadataIdentifier_QuickTimeMetadataDisplayMaskRectangleMono: CFString = "kCMMetadataIdentifier_QuickTimeMetadataDisplayMaskRectangleMono"
nonisolated(unsafe) public let kCMMetadataIdentifier_QuickTimeMetadataDisplayMaskRectangleStereoLeft: CFString = "kCMMetadataIdentifier_QuickTimeMetadataDisplayMaskRectangleStereoLeft"
nonisolated(unsafe) public let kCMMetadataIdentifier_QuickTimeMetadataDisplayMaskRectangleStereoRight: CFString = "kCMMetadataIdentifier_QuickTimeMetadataDisplayMaskRectangleStereoRight"
nonisolated(unsafe) public let kCMMetadataIdentifier_QuickTimeMetadataPresentationImmersiveMedia: CFString = "kCMMetadataIdentifier_QuickTimeMetadataPresentationImmersiveMedia"
nonisolated(unsafe) public let kCMMetadataIdentifier_QuickTimeMetadataSpatialAudioMix: CFString = "kCMMetadataIdentifier_QuickTimeMetadataSpatialAudioMix"
nonisolated(unsafe) public let kCMFormatDescriptionExtension_CameraCalibrationDataLensCollection: CFString = "kCMFormatDescriptionExtension_CameraCalibrationDataLensCollection"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibration_ExtrinsicOrientationQuaternion: CFString = "kCMFormatDescriptionCameraCalibration_ExtrinsicOrientationQuaternion"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibration_ExtrinsicOriginSource: CFString = "kCMFormatDescriptionCameraCalibration_ExtrinsicOriginSource"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibration_IntrinsicMatrix: CFString = "kCMFormatDescriptionCameraCalibration_IntrinsicMatrix"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibration_IntrinsicMatrixProjectionOffset: CFString = "kCMFormatDescriptionCameraCalibration_IntrinsicMatrixProjectionOffset"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibration_IntrinsicMatrixReferenceDimensions: CFString = "kCMFormatDescriptionCameraCalibration_IntrinsicMatrixReferenceDimensions"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibration_LensAlgorithmKind: CFString = "kCMFormatDescriptionCameraCalibration_LensAlgorithmKind"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibration_LensDistortions: CFString = "kCMFormatDescriptionCameraCalibration_LensDistortions"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibration_LensDomain: CFString = "kCMFormatDescriptionCameraCalibration_LensDomain"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibration_LensFrameAdjustmentsPolynomialX: CFString = "kCMFormatDescriptionCameraCalibration_LensFrameAdjustmentsPolynomialX"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibration_LensFrameAdjustmentsPolynomialY: CFString = "kCMFormatDescriptionCameraCalibration_LensFrameAdjustmentsPolynomialY"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibration_LensIdentifier: CFString = "kCMFormatDescriptionCameraCalibration_LensIdentifier"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibration_LensRole: CFString = "kCMFormatDescriptionCameraCalibration_LensRole"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibration_RadialAngleLimit: CFString = "kCMFormatDescriptionCameraCalibration_RadialAngleLimit"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibrationExtrinsicOriginSource_StereoCameraSystemBaseline: CFString = "kCMFormatDescriptionCameraCalibrationExtrinsicOriginSource_StereoCameraSystemBaseline"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibrationLensAlgorithmKind_ParametricLens: CFString = "kCMFormatDescriptionCameraCalibrationLensAlgorithmKind_ParametricLens"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibrationLensDomain_Color: CFString = "kCMFormatDescriptionCameraCalibrationLensDomain_Color"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibrationLensRole_Left: CFString = "kCMFormatDescriptionCameraCalibrationLensRole_Left"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibrationLensRole_Mono: CFString = "kCMFormatDescriptionCameraCalibrationLensRole_Mono"
nonisolated(unsafe) public let kCMFormatDescriptionCameraCalibrationLensRole_Right: CFString = "kCMFormatDescriptionCameraCalibrationLensRole_Right"
public let COREMEDIA_SUPPORTS_GENLOCK_CLOCK: Int32 = 0
public let kCMClockError_PreferredStartTimeNotAvailable: OSStatus = 0
nonisolated(unsafe) public let kCMFormatDescriptionLogTransferFunction_AppleLog2: CFString = "kCMFormatDescriptionLogTransferFunction_AppleLog2"
nonisolated(unsafe) public let kCMGenlockClockNotificationPayload_AnyDisplayIsSynchronizedToLockedGenlockSignal: CFString = "kCMGenlockClockNotificationPayload_AnyDisplayIsSynchronizedToLockedGenlockSignal"
nonisolated(unsafe) public let kCMGenlockClockNotification_DisplayGenlockModeChanged: CFString = "kCMGenlockClockNotification_DisplayGenlockModeChanged"
nonisolated(unsafe) public let kCMMetadataBaseDataType_ISOLatin1: CFString = "kCMMetadataBaseDataType_ISOLatin1"
nonisolated(unsafe) public let kCMMetadataBaseDataType_MacRoman: CFString = "kCMMetadataBaseDataType_MacRoman"
nonisolated(unsafe) public let kCMMetadataDataType_QuickTimeMetadataSMPTE2094_50: CFString = "kCMMetadataDataType_QuickTimeMetadataSMPTE2094_50"
nonisolated(unsafe) public let kCMMetadataFormatDescriptionKey_HumanReadableString: CFString = "kCMMetadataFormatDescriptionKey_HumanReadableString"
nonisolated(unsafe) public let kCMMetadataFormatDescriptionMetadataSpecificationKey_HumanReadableString: CFString = "kCMMetadataFormatDescriptionMetadataSpecificationKey_HumanReadableString"
nonisolated(unsafe) public let kCMMetadataIdentifier_ITUT_T35MetadataSMPTE2094_50: CFString = "kCMMetadataIdentifier_ITUT_T35MetadataSMPTE2094_50"
nonisolated(unsafe) public let kCMSampleAttachmentKey_SMPTE_ST_2094_50Data: CFString = "kCMSampleAttachmentKey_SMPTE_ST_2094_50Data"
