import Foundation

// MARK: Blocks of bytes

public typealias CMBlockBufferFlags = UInt32
public let kCMBlockBufferNoErr: OSStatus = 0, kCMBlockBufferStructureAllocationFailedErr: OSStatus = -12700, kCMBlockBufferBlockAllocationFailedErr: OSStatus = -12701, kCMBlockBufferBadCustomBlockSourceErr: OSStatus = -12702, kCMBlockBufferBadOffsetParameterErr: OSStatus = -12703, kCMBlockBufferBadLengthParameterErr: OSStatus = -12704, kCMBlockBufferBadPointerParameterErr: OSStatus = -12705, kCMBlockBufferEmptyBBufErr: OSStatus = -12706, kCMBlockBufferUnallocatedBlockErr: OSStatus = -12707, kCMBlockBufferInsufficientSpaceErr: OSStatus = -12708
public let kCMBlockBufferAssureMemoryNowFlag: CMBlockBufferFlags = 1, kCMBlockBufferAlwaysCopyDataFlag: CMBlockBufferFlags = 2, kCMBlockBufferDontOptimizeDepthFlag: CMBlockBufferFlags = 4, kCMBlockBufferPermitEmptyReferenceFlag: CMBlockBufferFlags = 8
public struct CMBlockBufferCustomBlockSource { public var version: UInt32 = 0; public var AllocateBlock: ((UnsafeMutableRawPointer?, Int) -> UnsafeMutableRawPointer?)?, FreeBlock: ((UnsafeMutableRawPointer?, UnsafeMutableRawPointer, Int) -> Void)?, refCon: UnsafeMutableRawPointer?; public init() {} }

public final class CMBlockBuffer: Hashable, @unchecked Sendable {
  /// One stretch of memory. Several blocks can point into the same one.
  final class Memory { let start: UnsafeMutableRawPointer, size: Int, free: () -> Void; init(_ start: UnsafeMutableRawPointer, _ size: Int, _ free: @escaping () -> Void) { (self.start, self.size, self.free) = (start, size, free) }; deinit { free() }
    static func new(_ size: Int) -> Memory { let p = UnsafeMutableRawPointer.allocate(byteCount: max(1, size), alignment: 16); memset(p, 0, size); return Memory(p, size) { p.deallocate() } } }
  struct Piece { var memory: Memory, offset: Int, length: Int; var start: UnsafeMutableRawPointer { memory.start + offset } }
  var pieces: [Piece] = []
  init(_ p: [Piece] = []) { pieces = p }
  public init(length: Int, flags: Flags = []) throws { pieces = [Piece(memory: .new(length), offset: 0, length: length)] }
  public convenience init(copying d: Data) { self.init(); let m = Memory.new(d.count); d.withUnsafeBytes { if let b = $0.baseAddress { memcpy(m.start, b, d.count) } }; pieces = [Piece(memory: m, offset: 0, length: d.count)] }
  public struct Flags: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let assureMemoryNow = Self(rawValue: 1), alwaysCopyData = Self(rawValue: 2), dontOptimizeDepth = Self(rawValue: 4), permitEmptyReference = Self(rawValue: 8) }
  public var dataLength: Int { pieces.reduce(0) { $0 + $1.length } }
  public var isEmpty: Bool { pieces.isEmpty }
  public var isContiguous: Bool { pieces.count < 2 }
  func range(_ offset: Int, _ length: Int) -> [Piece] {
    var skip = offset, left = length, out: [Piece] = []
    for p in pieces where left > 0 { if skip >= p.length { skip -= p.length; continue }; let n = min(left, p.length - skip); out.append(Piece(memory: p.memory, offset: p.offset + skip, length: n)); left -= n; skip = 0 }
    return out
  }
  public func dataBytes() throws -> Data { var d = Data(capacity: dataLength); for p in pieces { d.append(p.start.assumingMemoryBound(to: UInt8.self), count: p.length) }; return d }
  public func makeContiguous() throws -> CMBlockBuffer { isContiguous ? self : CMBlockBuffer(copying: try dataBytes()) }
  public func withUnsafeMutableBytes<R>(atOffset o: Int = 0, _ body: (UnsafeMutableRawBufferPointer) throws -> R) throws -> R { let p = range(o, dataLength - o).first; return try body(UnsafeMutableRawBufferPointer(start: p?.start, count: p?.length ?? 0)) }
  public func withContiguousStorage<R>(_ body: (UnsafeRawBufferPointer) throws -> R) throws -> R { let c = try makeContiguous(), p = c.pieces.first; return try body(UnsafeRawBufferPointer(start: p?.start, count: p?.length ?? 0)) }
  public func replaceDataBytes(with d: Data, atOffset o: Int = 0) throws { let r = d.withUnsafeBytes { CMBlockBufferReplaceDataBytes(with: $0.baseAddress ?? UnsafeRawPointer(bitPattern: 1)!, blockBuffer: self, offsetIntoDestination: o, dataLength: d.count) }; if r != 0 { throw NSError(domain: NSOSStatusErrorDomain, code: Int(r)) } }
  public func append(bufferReference b: CMBlockBuffer, flags: Flags = []) throws { pieces += b.pieces }
  public static func == (a: CMBlockBuffer, b: CMBlockBuffer) -> Bool { a === b }
  public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
}

private func owned(_ block: UnsafeMutableRawPointer?, _ length: Int, _ allocator: CFAllocator?, _ source: UnsafePointer<CMBlockBufferCustomBlockSource>?) -> CMBlockBuffer.Memory? {
  if let source { let s = source.pointee; guard let p = block ?? s.AllocateBlock?(s.refCon, length) else { return nil }; return .init(p, length) { s.FreeBlock?(s.refCon, p, length) } }
  guard let block else { return .new(length) }
  // With no allocator of its own a block came from malloc; kCFAllocatorNull means that the caller keeps it
  let keep = allocator === kCFAllocatorNull; return .init(block, length) { if !keep { free(block) } }
}
@discardableResult public func CMBlockBufferCreateEmpty(allocator: CFAllocator?, capacity: UInt32, flags: CMBlockBufferFlags, blockBufferOut out: UnsafeMutablePointer<CMBlockBuffer?>) -> OSStatus { out.pointee = CMBlockBuffer(); return 0 }
public func CMBlockBufferCreateWithMemoryBlock(allocator: CFAllocator?, memoryBlock: UnsafeMutableRawPointer?, blockLength: Int, blockAllocator: CFAllocator?, customBlockSource: UnsafePointer<CMBlockBufferCustomBlockSource>?, offsetToData: Int, dataLength: Int, flags: CMBlockBufferFlags, blockBufferOut out: UnsafeMutablePointer<CMBlockBuffer?>) -> OSStatus {
  let b = CMBlockBuffer(), r = CMBlockBufferAppendMemoryBlock(b, memoryBlock: memoryBlock, length: blockLength, blockAllocator: blockAllocator, customBlockSource: customBlockSource, offsetToData: offsetToData, dataLength: dataLength, flags: flags); if r == 0 { out.pointee = b }; return r
}
@discardableResult public func CMBlockBufferAppendMemoryBlock(_ b: CMBlockBuffer, memoryBlock: UnsafeMutableRawPointer?, length: Int, blockAllocator: CFAllocator?, customBlockSource: UnsafePointer<CMBlockBufferCustomBlockSource>?, offsetToData: Int, dataLength: Int, flags: CMBlockBufferFlags) -> OSStatus {
  guard length > 0 else { return kCMBlockBufferBadLengthParameterErr }; guard offsetToData >= 0, offsetToData + dataLength <= length else { return kCMBlockBufferBadOffsetParameterErr }
  guard let m = owned(memoryBlock, length, blockAllocator, customBlockSource) else { return kCMBlockBufferBlockAllocationFailedErr }
  b.pieces.append(.init(memory: m, offset: offsetToData, length: dataLength)); return 0
}
@discardableResult public func CMBlockBufferCreateWithBufferReference(allocator: CFAllocator?, referenceBuffer: CMBlockBuffer, offsetToData: Int, dataLength: Int, flags: CMBlockBufferFlags, blockBufferOut out: UnsafeMutablePointer<CMBlockBuffer?>) -> OSStatus { let b = CMBlockBuffer(), r = CMBlockBufferAppendBufferReference(b, targetBBuf: referenceBuffer, offsetToData: offsetToData, dataLength: dataLength, flags: flags); if r == 0 { out.pointee = b }; return r }
public func CMBlockBufferAppendBufferReference(_ b: CMBlockBuffer, targetBBuf t: CMBlockBuffer, offsetToData: Int, dataLength: Int, flags: CMBlockBufferFlags) -> OSStatus {
  let n = dataLength == 0 ? t.dataLength - offsetToData : dataLength; guard offsetToData >= 0, n >= 0, offsetToData + n <= t.dataLength else { return kCMBlockBufferBadOffsetParameterErr }; b.pieces += t.range(offsetToData, n); return 0
}
@discardableResult public func CMBlockBufferCreateContiguous(allocator: CFAllocator?, sourceBuffer: CMBlockBuffer, blockAllocator: CFAllocator?, customBlockSource: UnsafePointer<CMBlockBufferCustomBlockSource>?, offsetToData: Int, dataLength: Int, flags: CMBlockBufferFlags, blockBufferOut out: UnsafeMutablePointer<CMBlockBuffer?>) -> OSStatus {
  let n = dataLength == 0 ? sourceBuffer.dataLength - offsetToData : dataLength; guard offsetToData >= 0, n >= 0, offsetToData + n <= sourceBuffer.dataLength else { return kCMBlockBufferBadOffsetParameterErr }
  let part = CMBlockBuffer(sourceBuffer.range(offsetToData, n)); if flags & kCMBlockBufferAlwaysCopyDataFlag == 0 && part.isContiguous { out.pointee = part } else { out.pointee = CMBlockBuffer(copying: try! part.dataBytes()) }; return 0
}
@discardableResult public func CMBlockBufferCopyDataBytes(_ b: CMBlockBuffer, atOffset o: Int, dataLength n: Int, destination: UnsafeMutableRawPointer) -> OSStatus {
  guard o >= 0, n >= 0, o + n <= b.dataLength else { return kCMBlockBufferBadLengthParameterErr }; var to = destination; for p in b.range(o, n) { memcpy(to, p.start, p.length); to += p.length }; return 0
}
@discardableResult public func CMBlockBufferReplaceDataBytes(with source: UnsafeRawPointer, blockBuffer b: CMBlockBuffer, offsetIntoDestination o: Int, dataLength n: Int) -> OSStatus {
  guard o >= 0, n >= 0, o + n <= b.dataLength else { return kCMBlockBufferBadLengthParameterErr }; var from = source; for p in b.range(o, n) { memcpy(p.start, from, p.length); from += p.length }; return 0
}
@discardableResult public func CMBlockBufferFillDataBytes(with byte: CChar, blockBuffer b: CMBlockBuffer, offsetIntoDestination o: Int, dataLength n: Int) -> OSStatus {
  let n = n == 0 ? b.dataLength - o : n; guard o >= 0, n >= 0, o + n <= b.dataLength else { return kCMBlockBufferBadLengthParameterErr }; for p in b.range(o, n) { memset(p.start, Int32(byte), p.length) }; return 0
}
@discardableResult public func CMBlockBufferGetDataPointer(_ b: CMBlockBuffer, atOffset o: Int, lengthAtOffsetOut: UnsafeMutablePointer<Int>?, totalLengthOut: UnsafeMutablePointer<Int>?, dataPointerOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> OSStatus {
  guard !b.isEmpty else { return kCMBlockBufferEmptyBBufErr }; guard o >= 0, let p = b.range(o, b.dataLength - o).first else { return kCMBlockBufferBadOffsetParameterErr }
  lengthAtOffsetOut?.pointee = p.length; totalLengthOut?.pointee = b.dataLength; dataPointerOut?.pointee = p.start.assumingMemoryBound(to: CChar.self); return 0
}
@discardableResult public func CMBlockBufferAccessDataBytes(_ b: CMBlockBuffer, atOffset o: Int, length n: Int, temporaryBlock: UnsafeMutableRawPointer, returnedPointerOut: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>) -> OSStatus {
  guard o >= 0, n > 0, o + n <= b.dataLength else { return kCMBlockBufferBadLengthParameterErr }; let p = b.range(o, n)
  if p.count == 1 { returnedPointerOut.pointee = p[0].start.assumingMemoryBound(to: CChar.self); return 0 }
  returnedPointerOut.pointee = temporaryBlock.assumingMemoryBound(to: CChar.self); return CMBlockBufferCopyDataBytes(b, atOffset: o, dataLength: n, destination: temporaryBlock)
}
public func CMBlockBufferGetDataLength(_ b: CMBlockBuffer) -> Int { b.dataLength }
public func CMBlockBufferIsRangeContiguous(_ b: CMBlockBuffer, atOffset o: Int, length n: Int) -> Bool { b.range(o, n == 0 ? b.dataLength - o : n).count == 1 }
public func CMBlockBufferIsEmpty(_ b: CMBlockBuffer) -> Bool { b.isEmpty }
@discardableResult public func CMBlockBufferAssureBlockMemory(_ b: CMBlockBuffer) -> OSStatus { 0 }
public func CMBlockBufferGetTypeID() -> CFTypeID { 0x434D42 }

// MARK: Samples

public typealias CMItemIndex = CFIndex
public struct CMSampleTimingInfo: Sendable {
  public var duration: CMTime, presentationTimeStamp: CMTime, decodeTimeStamp: CMTime
  public init(duration: CMTime, presentationTimeStamp: CMTime, decodeTimeStamp: CMTime) { (self.duration, self.presentationTimeStamp, self.decodeTimeStamp) = (duration, presentationTimeStamp, decodeTimeStamp) }
  public init() { self = .invalid }
}
extension CMSampleTimingInfo: Equatable {
  public static func == (a: Self, b: Self) -> Bool { a.duration == b.duration && a.presentationTimeStamp == b.presentationTimeStamp && a.decodeTimeStamp == b.decodeTimeStamp }
  public static let invalid = Self(duration: .invalid, presentationTimeStamp: .invalid, decodeTimeStamp: .invalid)
  public static func == (a: Self, b: Self) -> Bool { a.duration == b.duration && a.presentationTimeStamp == b.presentationTimeStamp && a.decodeTimeStamp == b.decodeTimeStamp }
}
public let kCMTimingInfoInvalid = CMSampleTimingInfo.invalid
public let kCMSampleBufferError_AllocationFailed: OSStatus = -12730, kCMSampleBufferError_RequiredParameterMissing: OSStatus = -12731, kCMSampleBufferError_AlreadyHasDataBuffer: OSStatus = -12732, kCMSampleBufferError_BufferNotReady: OSStatus = -12733, kCMSampleBufferError_SampleIndexOutOfRange: OSStatus = -12734, kCMSampleBufferError_BufferHasNoSampleSizes: OSStatus = -12735, kCMSampleBufferError_BufferHasNoSampleTimingInfo: OSStatus = -12736, kCMSampleBufferError_ArrayTooSmall: OSStatus = -12737, kCMSampleBufferError_InvalidEntryCount: OSStatus = -12738, kCMSampleBufferError_CannotSubdivide: OSStatus = -12739, kCMSampleBufferError_InvalidMediaFormat: OSStatus = -12743, kCMSampleBufferError_InvalidSampleData: OSStatus = -12742, kCMSampleBufferError_Invalidated: OSStatus = -12744, kCMSampleBufferError_DataFailed: OSStatus = -16750, kCMSampleBufferError_DataCanceled: OSStatus = -16751
nonisolated(unsafe) public let kCMSampleAttachmentKey_NotSync: CFString = "NotSync", kCMSampleAttachmentKey_PartialSync: CFString = "PartialSync", kCMSampleAttachmentKey_DependsOnOthers: CFString = "DependsOnOthers", kCMSampleAttachmentKey_IsDependedOnByOthers: CFString = "IsDependedOnByOthers", kCMSampleAttachmentKey_HasRedundantCoding: CFString = "HasRedundantCoding", kCMSampleAttachmentKey_EarlierDisplayTimesAllowed: CFString = "EarlierDisplayTimesAllowed", kCMSampleAttachmentKey_DisplayImmediately: CFString = "DisplayImmediately", kCMSampleAttachmentKey_DoNotDisplay: CFString = "DoNotDisplay"
nonisolated(unsafe) public let kCMSampleBufferAttachmentKey_ResetDecoderBeforeDecoding: CFString = "ResetDecoderBeforeDecoding", kCMSampleBufferAttachmentKey_DrainAfterDecoding: CFString = "DrainAfterDecoding", kCMSampleBufferAttachmentKey_EndsPreviousSampleDuration: CFString = "EndsPreviousSampleDuration", kCMSampleBufferAttachmentKey_TrimDurationAtStart: CFString = "TrimDurationAtStart", kCMSampleBufferAttachmentKey_TrimDurationAtEnd: CFString = "TrimDurationAtEnd", kCMSampleBufferAttachmentKey_DroppedFrameReason: CFString = "DroppedFrameReason", kCMSampleBufferAttachmentKey_CameraIntrinsicMatrix: CFString = "CameraIntrinsicMatrix", kCMSampleBufferAttachmentKey_GapDuration: CFString = "GapDuration", kCMSampleBufferAttachmentKey_EmptyMedia: CFString = "EmptyMedia"
nonisolated(unsafe) public let kCMSampleBufferDroppedFrameReason_FrameWasLate: CFString = "FrameWasLate", kCMSampleBufferDroppedFrameReason_OutOfBuffers: CFString = "OutOfBuffers", kCMSampleBufferDroppedFrameReason_Discontinuity: CFString = "Discontinuity"
public let kCMSampleBufferFlag_AudioBufferList_Assure16ByteAlignment: UInt32 = 1

public typealias CMSampleBufferMakeDataReadyCallback = @Sendable (CMSampleBuffer, UnsafeMutableRawPointer?) -> OSStatus

public final class CMSampleBuffer: Hashable, @unchecked Sendable {
  public private(set) var dataBuffer: CMBlockBuffer?
  public let imageBuffer: CVImageBuffer?, formatDescription: CMFormatDescription?, numSamples: Int
  let timings: [CMSampleTimingInfo], sizes: [Int]
  public internal(set) var isValid = true
  var isReady = true, make: ((CMSampleBuffer) -> OSStatus)?, failure: OSStatus = 0, output: CMTime?, perSample: CFMutableArray?, onInvalidate: ((CMSampleBuffer) -> Void)?
  let notes = NoteHolder()
  var described: [AudioStreamPacketDescription] = []
  init(data: CMBlockBuffer?, image: CVImageBuffer?, format: CMFormatDescription?, count: Int, timings: [CMSampleTimingInfo], sizes: [Int]) { (dataBuffer, imageBuffer, formatDescription, numSamples, self.timings, self.sizes) = (data, image, format, count, timings, sizes) }
  public convenience init(dataBuffer: CMBlockBuffer?, formatDescription: CMFormatDescription?, numSamples: CMItemCount, sampleTimings: [CMSampleTimingInfo], sampleSizes: [Int]) throws {
    guard [0, 1, numSamples].contains(sampleTimings.count), [0, 1, numSamples].contains(sampleSizes.count) else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(kCMSampleBufferError_InvalidEntryCount)) }
    self.init(data: dataBuffer, image: nil, format: formatDescription, count: numSamples, timings: sampleTimings, sizes: sampleSizes)
  }
  public convenience init(imageBuffer: CVImageBuffer, formatDescription: CMVideoFormatDescription, sampleTiming: CMSampleTimingInfo) throws {
    guard CMVideoFormatDescriptionMatchesImageBuffer(formatDescription, imageBuffer: imageBuffer) else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(kCMSampleBufferError_InvalidMediaFormat)) }
    self.init(data: nil, image: imageBuffer, format: formatDescription, count: 1, timings: [sampleTiming], sizes: [])
  }
  public convenience init(copying b: CMSampleBuffer, withNewTiming t: [CMSampleTimingInfo]) throws { self.init(data: b.dataBuffer, image: b.imageBuffer, format: b.formatDescription, count: b.numSamples, timings: t, sizes: b.sizes); notes.all = b.notes.all }
  public convenience init(copying b: CMSampleBuffer) throws { try self.init(copying: b, withNewTiming: b.timings) }

  func timing(_ i: Int) -> CMSampleTimingInfo? {
    guard i >= 0, i < numSamples, let first = timings.first else { return nil }
    if timings.count > 1 { return timings[i] }
    var t = first; if i > 0, t.duration.isNumeric { let more = CMTimeMultiply(t.duration, multiplier: Int32(i)); t.presentationTimeStamp = CMTimeAdd(t.presentationTimeStamp, more); if t.decodeTimeStamp.isNumeric { t.decodeTimeStamp = CMTimeAdd(t.decodeTimeStamp, more) } }; return t
  }
  public var presentationTimeStamp: CMTime { timings.count > 1 ? timings.map(\.presentationTimeStamp).min { CMTimeCompare($0, $1) < 0 }! : timings.first?.presentationTimeStamp ?? .invalid }
  public var decodeTimeStamp: CMTime { timings.first?.decodeTimeStamp ?? .invalid }
  public var duration: CMTime {
    guard let first = timings.first else { return .invalid }
    return timings.count > 1 ? timings.dropFirst().reduce(first.duration) { CMTimeAdd($0, $1.duration) } : numSamples == 1 ? first.duration : first.duration.isNumeric ? CMTimeMultiply(first.duration, multiplier: Int32(numSamples)) : .invalid
  }
  public var outputPresentationTimeStamp: CMTime { get { output ?? presentationTimeStamp } set { output = newValue } }
  public var outputDecodeTimeStamp: CMTime { decodeTimeStamp }
  public var outputDuration: CMTime { duration }
  public var totalSampleSize: Int { sizes.count > 1 ? sizes.reduce(0, +) : sizes.first.map { $0 * numSamples } ?? 0 }
  public func sampleSize(at i: Int) -> Int { i < 0 || i >= numSamples ? 0 : sizes.count > 1 ? sizes[i] : sizes.first ?? 0 }
  public func sampleTimingInfo(at i: Int) throws -> CMSampleTimingInfo { guard let t = timing(i) else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(kCMSampleBufferError_SampleIndexOutOfRange)) }; return t }
  public func sampleTimingInfos() throws -> [CMSampleTimingInfo] { timings }
  public func sampleSizes() throws -> [Int] { sizes }
  public func setDataBuffer(_ b: CMBlockBuffer) throws { let r = CMSampleBufferSetDataBuffer(self, newValue: b); if r != 0 { throw NSError(domain: NSOSStatusErrorDomain, code: Int(r)) } }
  public func makeDataReady() throws { let r = CMSampleBufferMakeDataReady(self); if r != 0 { throw NSError(domain: NSOSStatusErrorDomain, code: Int(r)) } }
  public func invalidate() throws { _ = CMSampleBufferInvalidate(self) }
  /// Where each packet of compressed sound lies
  func packets() throws -> UnsafeBufferPointer<AudioStreamPacketDescription> {
    guard let d = formatDescription?.audioStreamBasicDescription, d.mFormatID != kAudioFormatLinearPCM else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(kCMSampleBufferError_InvalidMediaFormat)) }
    if table == nil {
      var at: Int64 = 0; if described.isEmpty { described = (0..<numSamples).map { i in let size = sampleSize(at: i); defer { at += Int64(size) }; return .init(mStartOffset: at, mVariableFramesInPacket: 0, mDataByteSize: UInt32(size)) } }
      let new = UnsafeMutableBufferPointer<AudioStreamPacketDescription>.allocate(capacity: described.count); _ = new.initialize(from: described); table = new
    }
    return UnsafeBufferPointer(table!)
  }
  private var table: UnsafeMutableBufferPointer<AudioStreamPacketDescription>?
  deinit { table?.deallocate() }
  func fill(_ b: CMBlockBuffer) { dataBuffer = b }
  /// The samples one by one, for sound and compressed video.
  public func singleSampleBuffers() -> [CMSampleBuffer] { (0..<numSamples).compactMap { i in var out: CMSampleBuffer?; return CMSampleBufferCopySampleBufferForRange(allocator: nil, sampleBuffer: self, sampleRange: CFRange(location: i, length: 1), sampleBufferOut: &out) == 0 ? out : nil } }
  public func copyPCMData(fromRange r: Range<Int>, into list: UnsafeMutablePointer<AudioBufferList>) throws { let e = CMSampleBufferCopyPCMDataIntoAudioBufferList(self, at: Int32(r.lowerBound), frameCount: Int32(r.count), into: list); if e != 0 { throw NSError(domain: NSOSStatusErrorDomain, code: Int(e)) } }
  public func withAudioBufferList<R>(blockBufferMemoryAllocator: CFAllocator? = nil, flags: UInt32 = 0, _ body: (UnsafeMutableAudioBufferListPointer, CMBlockBuffer) throws -> R) throws -> R {
    let space = UnsafeMutableRawPointer.allocate(byteCount: 512, alignment: 16); defer { space.deallocate() }; let list = space.bindMemory(to: AudioBufferList.self, capacity: 1); var block: CMBlockBuffer?
    let e = CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(self, bufferListSizeNeededOut: nil, bufferListOut: list, bufferListSize: 512, blockBufferAllocator: nil, blockBufferMemoryAllocator: nil, flags: flags, blockBufferOut: &block)
    guard e == 0, let block else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(e)) }
    return try withExtendedLifetime(block) { try body(UnsafeMutableAudioBufferListPointer(list), block) }
  }
  public static func == (a: CMSampleBuffer, b: CMSampleBuffer) -> Bool { a === b }
  public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
}

private func list<T>(_ n: Int, _ p: UnsafePointer<T>?) -> [T] { p.map { Array(UnsafeBufferPointer(start: $0, count: n)) } ?? [] }
@discardableResult public func CMSampleBufferCreate(allocator: CFAllocator?, dataBuffer: CMBlockBuffer?, dataReady: Bool, makeDataReadyCallback: CMSampleBufferMakeDataReadyCallback?, refcon: UnsafeMutableRawPointer?, formatDescription: CMFormatDescription?, sampleCount: CMItemCount, sampleTimingEntryCount: CMItemCount, sampleTimingArray: UnsafePointer<CMSampleTimingInfo>?, sampleSizeEntryCount: CMItemCount, sampleSizeArray: UnsafePointer<Int>?, sampleBufferOut out: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus {
  guard let b = try? CMSampleBuffer(dataBuffer: dataBuffer, formatDescription: formatDescription, numSamples: sampleCount, sampleTimings: list(sampleTimingEntryCount, sampleTimingArray), sampleSizes: list(sampleSizeEntryCount, sampleSizeArray)) else { return kCMSampleBufferError_InvalidEntryCount }
  b.isReady = dataReady; if let c = makeDataReadyCallback { b.make = { c($0, refcon) } }; out.pointee = b; return 0
}
@discardableResult public func CMSampleBufferCreateReady(allocator: CFAllocator?, dataBuffer: CMBlockBuffer?, formatDescription: CMFormatDescription?, sampleCount: CMItemCount, sampleTimingEntryCount: CMItemCount, sampleTimingArray: UnsafePointer<CMSampleTimingInfo>?, sampleSizeEntryCount: CMItemCount, sampleSizeArray: UnsafePointer<Int>?, sampleBufferOut: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus {
  CMSampleBufferCreate(allocator: allocator, dataBuffer: dataBuffer, dataReady: true, makeDataReadyCallback: nil, refcon: nil, formatDescription: formatDescription, sampleCount: sampleCount, sampleTimingEntryCount: sampleTimingEntryCount, sampleTimingArray: sampleTimingArray, sampleSizeEntryCount: sampleSizeEntryCount, sampleSizeArray: sampleSizeArray, sampleBufferOut: sampleBufferOut)
}
@discardableResult public func CMSampleBufferCreateForImageBuffer(allocator: CFAllocator?, imageBuffer: CVImageBuffer, dataReady: Bool, makeDataReadyCallback: CMSampleBufferMakeDataReadyCallback?, refcon: UnsafeMutableRawPointer?, formatDescription: CMVideoFormatDescription, sampleTiming: UnsafePointer<CMSampleTimingInfo>, sampleBufferOut out: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus {
  guard let b = try? CMSampleBuffer(imageBuffer: imageBuffer, formatDescription: formatDescription, sampleTiming: sampleTiming.pointee) else { return kCMSampleBufferError_InvalidMediaFormat }
  b.isReady = dataReady; if let c = makeDataReadyCallback { b.make = { c($0, refcon) } }; out.pointee = b; return 0
}
@discardableResult public func CMSampleBufferCreateReadyWithImageBuffer(allocator: CFAllocator?, imageBuffer: CVImageBuffer, formatDescription: CMVideoFormatDescription, sampleTiming: UnsafePointer<CMSampleTimingInfo>, sampleBufferOut: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus { CMSampleBufferCreateForImageBuffer(allocator: allocator, imageBuffer: imageBuffer, dataReady: true, makeDataReadyCallback: nil, refcon: nil, formatDescription: formatDescription, sampleTiming: sampleTiming, sampleBufferOut: sampleBufferOut) }
public func CMSampleBufferCreateCopy(allocator: CFAllocator?, sampleBuffer: CMSampleBuffer, sampleBufferOut out: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus { out.pointee = try? CMSampleBuffer(copying: sampleBuffer); return 0 }
@discardableResult public func CMSampleBufferCreateCopyWithNewTiming(allocator: CFAllocator?, sampleBuffer: CMSampleBuffer, sampleTimingEntryCount: CMItemCount, sampleTimingArray: UnsafePointer<CMSampleTimingInfo>?, sampleBufferOut out: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus { out.pointee = try? CMSampleBuffer(copying: sampleBuffer, withNewTiming: list(sampleTimingEntryCount, sampleTimingArray)); return 0 }
public func CMSampleBufferCopySampleBufferForRange(allocator: CFAllocator?, sampleBuffer b: CMSampleBuffer, sampleRange r: CFRange, sampleBufferOut out: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus {
  guard r.location >= 0, r.length > 0, r.location + r.length <= b.numSamples else { return kCMSampleBufferError_SampleIndexOutOfRange }
  if b.numSamples == 1 { out.pointee = try? CMSampleBuffer(copying: b); return 0 }
  guard let data = b.dataBuffer, !b.sizes.isEmpty else { return kCMSampleBufferError_CannotSubdivide }
  let picked = r.location..<r.location + r.length, start = (0..<r.location).reduce(0) { $0 + b.sampleSize(at: $1) }, length = picked.reduce(0) { $0 + b.sampleSize(at: $1) }
  let part = CMSampleBuffer(data: CMBlockBuffer(data.range(start, length)), image: nil, format: b.formatDescription, count: r.length, timings: b.timings.count > 1 ? Array(b.timings[picked]) : b.timing(r.location).map { [$0] } ?? [], sizes: b.sizes.count > 1 ? Array(b.sizes[picked]) : b.sizes)
  part.notes.all = b.notes.all; out.pointee = part; return 0
}

public func CMSampleBufferGetImageBuffer(_ b: CMSampleBuffer) -> CVImageBuffer? { b.imageBuffer }
public func CMSampleBufferGetDataBuffer(_ b: CMSampleBuffer) -> CMBlockBuffer? { b.dataBuffer }
@discardableResult public func CMSampleBufferSetDataBuffer(_ b: CMSampleBuffer, newValue: CMBlockBuffer) -> OSStatus { guard b.dataBuffer == nil else { return kCMSampleBufferError_AlreadyHasDataBuffer }; b.fill(newValue); return 0 }
public func CMSampleBufferGetFormatDescription(_ b: CMSampleBuffer) -> CMFormatDescription? { b.formatDescription }
public func CMSampleBufferGetNumSamples(_ b: CMSampleBuffer) -> CMItemCount { b.numSamples }
public func CMSampleBufferGetPresentationTimeStamp(_ b: CMSampleBuffer) -> CMTime { b.presentationTimeStamp }
public func CMSampleBufferGetDecodeTimeStamp(_ b: CMSampleBuffer) -> CMTime { b.decodeTimeStamp }
public func CMSampleBufferGetDuration(_ b: CMSampleBuffer) -> CMTime { b.duration }
public func CMSampleBufferGetOutputPresentationTimeStamp(_ b: CMSampleBuffer) -> CMTime { b.outputPresentationTimeStamp }
@discardableResult public func CMSampleBufferSetOutputPresentationTimeStamp(_ b: CMSampleBuffer, newValue: CMTime) -> OSStatus { b.output = newValue.isValid ? newValue : nil; return 0 }
public func CMSampleBufferGetOutputDecodeTimeStamp(_ b: CMSampleBuffer) -> CMTime { b.decodeTimeStamp }
public func CMSampleBufferGetOutputDuration(_ b: CMSampleBuffer) -> CMTime { b.duration }
public func CMSampleBufferGetTotalSampleSize(_ b: CMSampleBuffer) -> Int { b.totalSampleSize }
public func CMSampleBufferGetSampleSize(_ b: CMSampleBuffer, at i: CMItemIndex) -> Int { b.sampleSize(at: i) }
@discardableResult public func CMSampleBufferGetSampleTimingInfo(_ b: CMSampleBuffer, at i: CMItemIndex, timingInfoOut: UnsafeMutablePointer<CMSampleTimingInfo>) -> OSStatus { guard let t = b.timing(i) else { return b.timings.isEmpty ? kCMSampleBufferError_BufferHasNoSampleTimingInfo : kCMSampleBufferError_SampleIndexOutOfRange }; timingInfoOut.pointee = t; return 0 }
private func copy<T>(_ from: [T], _ n: Int, _ to: UnsafeMutablePointer<T>?, _ needed: UnsafeMutablePointer<Int>?) -> OSStatus { needed?.pointee = from.count; guard let to else { return 0 }; guard n >= from.count else { return kCMSampleBufferError_ArrayTooSmall }; for (i, v) in from.enumerated() { to[i] = v }; return 0 }
@discardableResult public func CMSampleBufferGetSampleTimingInfoArray(_ b: CMSampleBuffer, entryCount: CMItemCount, arrayToFill: UnsafeMutablePointer<CMSampleTimingInfo>?, entriesNeededOut: UnsafeMutablePointer<CMItemCount>?) -> OSStatus { b.timings.isEmpty ? kCMSampleBufferError_BufferHasNoSampleTimingInfo : copy(b.timings, entryCount, arrayToFill, entriesNeededOut) }
public func CMSampleBufferGetSampleSizeArray(_ b: CMSampleBuffer, entryCount: CMItemCount, arrayToFill: UnsafeMutablePointer<Int>?, entriesNeededOut: UnsafeMutablePointer<CMItemCount>?) -> OSStatus { b.sizes.isEmpty ? kCMSampleBufferError_BufferHasNoSampleSizes : copy(b.sizes, entryCount, arrayToFill, entriesNeededOut) }
public func CMSampleBufferIsValid(_ b: CMSampleBuffer) -> Bool { b.isValid }
@discardableResult public func CMSampleBufferInvalidate(_ b: CMSampleBuffer) -> OSStatus { if b.isValid { b.isValid = false; b.onInvalidate?(b) }; return 0 }
public func CMSampleBufferSetInvalidateHandler(_ b: CMSampleBuffer, invalidateHandler: @escaping (CMSampleBuffer) -> Void) -> OSStatus { b.onInvalidate = invalidateHandler; return 0 }
public func CMSampleBufferDataIsReady(_ b: CMSampleBuffer) -> Bool { b.isReady }
@discardableResult public func CMSampleBufferSetDataReady(_ b: CMSampleBuffer) -> OSStatus { b.isReady = true; return 0 }
public func CMSampleBufferSetDataFailed(_ b: CMSampleBuffer, status: OSStatus) -> OSStatus { b.failure = status; return 0 }
public func CMSampleBufferHasDataFailed(_ b: CMSampleBuffer, statusOut: UnsafeMutablePointer<OSStatus>?) -> Bool { statusOut?.pointee = b.failure; return b.failure != 0 }
@discardableResult public func CMSampleBufferMakeDataReady(_ b: CMSampleBuffer) -> OSStatus {
  if b.isReady { return 0 }; if b.failure != 0 { return kCMSampleBufferError_DataFailed }; guard let make = b.make else { return kCMSampleBufferError_BufferNotReady }
  let r = make(b); if r == 0 { b.isReady = true }; return r
}
/// An ordinary array would hand out copies of its dictionaries, so nothing could be set in them.
private final class PerSample: NSMutableArray, @unchecked Sendable {
  private var all: [NSMutableDictionary] = []
  convenience init(_ d: [NSMutableDictionary]) { self.init(capacity: 0); all = d }
  override var count: Int { all.count }
  override func object(at i: Int) -> Any { all[i] }
}
public func CMSampleBufferGetSampleAttachmentsArray(_ b: CMSampleBuffer, createIfNecessary: Bool) -> CFArray? {
  if b.perSample == nil, createIfNecessary, b.numSamples > 0 { b.perSample = PerSample((0..<b.numSamples).map { _ in NSMutableDictionary() }) }; return b.perSample
}
@discardableResult public func CMSampleBufferCallForEachSample(_ b: CMSampleBuffer, callback: (CMSampleBuffer, CMItemCount, UnsafeMutableRawPointer?) -> OSStatus, refcon: UnsafeMutableRawPointer?) -> OSStatus { for (i, s) in b.singleSampleBuffers().enumerated() { let r = callback(s, i, refcon); if r != 0 { return r } }; return 0 }
public func CMSampleBufferGetTypeID() -> CFTypeID { 0x434D53 }

// MARK: Sound in samples

private func planes(_ d: AudioStreamBasicDescription) -> Int { d.mFormatFlags & kAudioFormatFlagIsNonInterleaved != 0 ? max(1, Int(d.mChannelsPerFrame)) : 1 }
/// Plain sound out of the block, one part for each channel when the channels lie one after the other.
@discardableResult public func CMSampleBufferCopyPCMDataIntoAudioBufferList(_ b: CMSampleBuffer, at first: Int32, frameCount: Int32, into to: UnsafeMutablePointer<AudioBufferList>) -> OSStatus {
  guard let d = b.formatDescription?.audioStreamBasicDescription, d.mFormatID == kAudioFormatLinearPCM else { return kCMSampleBufferError_InvalidMediaFormat }
  guard let data = b.dataBuffer else { return kCMSampleBufferError_BufferNotReady }; guard first >= 0, frameCount >= 0, Int(first + frameCount) <= b.numSamples else { return kCMSampleBufferError_SampleIndexOutOfRange }
  let frame = Int(d.mBytesPerFrame), parts = planes(d), each = data.dataLength / parts, list = UnsafeMutableAudioBufferListPointer(to); guard list.count == parts else { return kCMSampleBufferError_ArrayTooSmall }
  for i in 0..<parts { let n = Int(frameCount) * frame; guard let p = list[i].mData, Int(list[i].mDataByteSize) >= n else { return kCMSampleBufferError_ArrayTooSmall }; let r = CMBlockBufferCopyDataBytes(data, atOffset: i * each + Int(first) * frame, dataLength: n, destination: p); if r != 0 { return r }; list[i].mDataByteSize = UInt32(n) }
  return 0
}
@discardableResult public func CMSampleBufferGetAudioBufferListWithRetainedBlockBuffer(_ b: CMSampleBuffer, bufferListSizeNeededOut: UnsafeMutablePointer<Int>?, bufferListOut: UnsafeMutablePointer<AudioBufferList>?, bufferListSize: Int, blockBufferAllocator: CFAllocator?, blockBufferMemoryAllocator: CFAllocator?, flags: UInt32, blockBufferOut: UnsafeMutablePointer<CMBlockBuffer?>?) -> OSStatus {
  guard let d = b.formatDescription?.audioStreamBasicDescription else { return kCMSampleBufferError_InvalidMediaFormat }; guard let data = b.dataBuffer else { return kCMSampleBufferError_BufferNotReady }
  let parts = planes(d), needed = MemoryLayout<AudioBufferList>.size + (parts - 1) * MemoryLayout<AudioBuffer>.stride; bufferListSizeNeededOut?.pointee = needed
  guard let bufferListOut else { return 0 }; guard bufferListSize >= needed else { return kCMSampleBufferError_ArrayTooSmall }; guard let c = try? data.makeContiguous(), let start = c.pieces.first?.start else { return kCMSampleBufferError_BufferNotReady }
  bufferListOut.pointee.mNumberBuffers = UInt32(parts); let list = UnsafeMutableAudioBufferListPointer(bufferListOut), each = c.dataLength / parts
  for i in 0..<parts { list[i] = AudioBuffer(mNumberChannels: parts > 1 ? 1 : d.mChannelsPerFrame, mDataByteSize: UInt32(each), mData: start + i * each) }
  blockBufferOut?.pointee = c; return 0
}
@discardableResult public func CMSampleBufferSetDataBufferFromAudioBufferList(_ b: CMSampleBuffer, blockBufferAllocator: CFAllocator?, blockBufferMemoryAllocator: CFAllocator?, flags: UInt32, bufferList: UnsafePointer<AudioBufferList>) -> OSStatus {
  var all = Data(); for x in UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: bufferList)) { if let p = x.mData { all.append(p.assumingMemoryBound(to: UInt8.self), count: Int(x.mDataByteSize)) } }
  let r = CMSampleBufferSetDataBuffer(b, newValue: CMBlockBuffer(copying: all)); if r == 0 { b.isReady = true }; return r
}
public func CMSampleBufferGetAudioStreamPacketDescriptionsPtr(_ b: CMSampleBuffer, packetDescriptionsPointerOut: UnsafeMutablePointer<UnsafePointer<AudioStreamPacketDescription>?>?, sizeOut: UnsafeMutablePointer<Int>?) -> OSStatus {
  guard let table = try? b.packets() else { return kCMSampleBufferError_InvalidMediaFormat }
  packetDescriptionsPointerOut?.pointee = table.baseAddress; sizeOut?.pointee = table.count * MemoryLayout<AudioStreamPacketDescription>.stride; return 0
}
public func CMSampleBufferGetAudioStreamPacketDescriptions(_ b: CMSampleBuffer, allocatedSize: Int, packetDescriptionsOut out: UnsafeMutablePointer<AudioStreamPacketDescription>?, packetDescriptionsSizeNeededOut needed: UnsafeMutablePointer<Int>?) -> OSStatus {
  guard let table = try? b.packets() else { return kCMSampleBufferError_InvalidMediaFormat }
  let size = table.count * MemoryLayout<AudioStreamPacketDescription>.stride; needed?.pointee = size; guard let out else { return 0 }; guard allocatedSize >= size else { return kCMSampleBufferError_ArrayTooSmall }
  if let start = table.baseAddress { out.update(from: start, count: table.count) }; return 0
}
@discardableResult public func CMAudioSampleBufferCreateWithPacketDescriptions(allocator: CFAllocator?, dataBuffer: CMBlockBuffer?, dataReady: Bool, makeDataReadyCallback: CMSampleBufferMakeDataReadyCallback?, refcon: UnsafeMutableRawPointer?, formatDescription: CMFormatDescription, sampleCount: CMItemCount, presentationTimeStamp: CMTime, packetDescriptions: UnsafePointer<AudioStreamPacketDescription>?, sampleBufferOut out: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus {
  guard let d = formatDescription.audioStreamBasicDescription, d.mSampleRate > 0 else { return kCMSampleBufferError_InvalidMediaFormat }
  let table = packetDescriptions.map { Array(UnsafeBufferPointer(start: $0, count: sampleCount)) } ?? []
  let made = CMSampleBuffer(data: dataBuffer, image: nil, format: formatDescription, count: sampleCount, timings: [.init(duration: CMTime(value: Int64(max(1, d.mFramesPerPacket)), timescale: Int32(d.mSampleRate)), presentationTimeStamp: presentationTimeStamp, decodeTimeStamp: .invalid)], sizes: d.mBytesPerPacket > 0 ? [Int(d.mBytesPerPacket)] : table.map { Int($0.mDataByteSize) })
  made.described = table; made.isReady = dataReady; if let c = makeDataReadyCallback { made.make = { c($0, refcon) } }; out.pointee = made; return 0
}
@discardableResult public func CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: CFAllocator?, dataBuffer: CMBlockBuffer, formatDescription: CMFormatDescription, sampleCount: CMItemCount, presentationTimeStamp: CMTime, packetDescriptions: UnsafePointer<AudioStreamPacketDescription>?, sampleBufferOut: UnsafeMutablePointer<CMSampleBuffer?>) -> OSStatus {
  CMAudioSampleBufferCreateWithPacketDescriptions(allocator: allocator, dataBuffer: dataBuffer, dataReady: true, makeDataReadyCallback: nil, refcon: nil, formatDescription: formatDescription, sampleCount: sampleCount, presentationTimeStamp: presentationTimeStamp, packetDescriptions: packetDescriptions, sampleBufferOut: sampleBufferOut)
}

// MARK: Notes on any of them

public typealias CMAttachmentBearer = AnyObject
public typealias CMAttachmentMode = UInt32
public let kCMAttachmentMode_ShouldNotPropagate: CMAttachmentMode = 0, kCMAttachmentMode_ShouldPropagate: CMAttachmentMode = 1
final class NoteHolder: @unchecked Sendable { var all: [String: (AnyObject, CMAttachmentMode)] = [:] }
public func CMSetAttachment(_ t: CMAttachmentBearer, key: CFString, value: CFTypeRef?, attachmentMode: CMAttachmentMode) {
  if let s = t as? CMSampleBuffer { s.notes.all[key as String] = value.map { ($0, attachmentMode) } }
  else if let b = t as? CVBuffer { if let value { CVBufferSetAttachment(b, key, value, CVAttachmentMode(rawValue: attachmentMode) ?? .shouldNotPropagate) } else { CVBufferRemoveAttachment(b, key) } }
}
public func CMGetAttachment(_ t: CMAttachmentBearer, key: CFString, attachmentModeOut: UnsafeMutablePointer<CMAttachmentMode>?) -> CFTypeRef? {
  if let s = t as? CMSampleBuffer { let n = s.notes.all[key as String]; if let n { attachmentModeOut?.pointee = n.1 }; return n?.0 }
  var mode = CVAttachmentMode.shouldNotPropagate; let v = (t as? CVBuffer).flatMap { CVBufferCopyAttachment($0, key, &mode) }; if v != nil { attachmentModeOut?.pointee = mode.rawValue }; return v
}
public func CMRemoveAttachment(_ t: CMAttachmentBearer, key: CFString) { CMSetAttachment(t, key: key, value: nil, attachmentMode: 0) }
public func CMCopyDictionaryOfAttachments(allocator: CFAllocator?, target t: CMAttachmentBearer, attachmentMode m: CMAttachmentMode) -> CFDictionary? {
  if let s = t as? CMSampleBuffer { let d = s.notes.all.filter { $0.value.1 == m }.mapValues(\.0); return d.isEmpty ? nil : d as NSDictionary }
  return (t as? CVBuffer).flatMap { CVBufferCopyAttachments($0, CVAttachmentMode(rawValue: m) ?? .shouldNotPropagate) }
}
public func CMSetAttachments(_ t: CMAttachmentBearer, attachments: CFDictionary, attachmentMode: CMAttachmentMode) { for (k, v) in attachments { if let k = k as? String { CMSetAttachment(t, key: k as NSString, value: v as AnyObject, attachmentMode: attachmentMode) } } }
public func CMRemoveAllAttachments(_ t: CMAttachmentBearer) { if let s = t as? CMSampleBuffer { s.notes.all = [:] } else if let b = t as? CVBuffer { CVBufferRemoveAllAttachments(b) } }
public func CMPropagateAttachments(_ from: CMAttachmentBearer, destination: CMAttachmentBearer) { if let d = CMCopyDictionaryOfAttachments(allocator: nil, target: from, attachmentMode: 1) { CMSetAttachments(destination, attachments: d, attachmentMode: 1) } }
