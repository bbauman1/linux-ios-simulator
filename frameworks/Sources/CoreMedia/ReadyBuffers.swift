import CoreAudioTypes
import CoreVideo
import Dispatch
import Foundation

// iOS 26's buffers that are safe to hand from one thread to another. They hold the older ones.

private func status(_ s: OSStatus) throws { if s != 0 { throw NSError(domain: NSOSStatusErrorDomain, code: Int(s)) } }

// MARK: Bytes

/// One stretch of memory of a block buffer, which it keeps
public struct _BlockPiece: @unchecked Sendable {
  let piece: CMBlockBuffer.Piece, base: Int
}
extension CMBlockBuffer {
  fileprivate func stretches(_ r: Range<Int>? = nil) -> [_BlockPiece] {
    var at = r?.lowerBound ?? 0
    return range(at, r?.count ?? dataLength).map { p in defer { at += p.length }; return _BlockPiece(piece: p, base: at) }
  }
  fileprivate func fill(_ r: Range<Int>, _ v: UInt8) { for p in range(r.lowerBound, r.count) { memset(p.start, Int32(v), p.length) } }
  fileprivate func write(_ d: some DataProtocol, at offset: Int) {
    let bytes = Data(d); precondition(offset >= 0 && offset + bytes.count <= dataLength, "Past the end of the block buffer")
    guard !bytes.isEmpty else { return }
    bytes.withUnsafeBytes { from in var done = 0; for p in range(offset, bytes.count) { memcpy(p.start, from.baseAddress! + done, p.length); done += p.length } }
  }
}

public struct CMReadOnlyDataBlockBuffer: RandomAccessCollection, DataProtocol, @unchecked Sendable {
  public typealias Element = UInt8
  public typealias Index = Int
  public typealias SubSequence = Slice<CMReadOnlyDataBlockBuffer>
  public typealias Indices = Range<Int>
  fileprivate let block: CMBlockBuffer
  public init(subBlockCapacity: Int = 0) { block = CMBlockBuffer() }
  public init(_ m: consuming CMMutableDataBlockBuffer) { block = m.block }
  public init(_ d: DispatchData) { block = CMBlockBuffer(copying: Data(d)) }
  public init(_ d: Data) { block = CMBlockBuffer(copying: d) }
  public init(unsafeBlockBuffer b: sending CMBlockBuffer) { block = b }
  fileprivate init(pieces: [CMBlockBuffer.Piece]) { block = CMBlockBuffer(pieces) }

  public var startIndex: Int { 0 }
  public var endIndex: Int { block.dataLength }
  public var indices: Range<Int> { 0..<endIndex }
  public var isContiguous: Bool { block.isContiguous }
  public var regions: [BlockRegion] { block.stretches().map(BlockRegion.init) }
  public subscript(i: Int) -> UInt8 { precondition(indices.contains(i), "Past the end of the block buffer"); return block.range(i, 1)[0].start.load(as: UInt8.self) }
  public subscript(r: Range<Int>) -> Slice<CMReadOnlyDataBlockBuffer> { Slice(base: self, bounds: r) }

  /// Both then use the same memory.
  public mutating func append(referenceOf o: CMReadOnlyDataBlockBuffer, optimizeDepth: Bool = true) { self = .init(pieces: block.pieces + o.block.pieces) }
  public mutating func append(referenceOf o: consuming CMMutableDataBlockBuffer, optimizeDepth: Bool = true) { self = .init(pieces: block.pieces + o.block.pieces) }
  public static func + (a: Self, b: Self) -> Self { var a = a; a.append(referenceOf: b); return a }
  public static func + (a: Self, b: consuming CMMutableDataBlockBuffer) -> Self { var a = a; a.append(referenceOf: b); return a }
  public static func += (a: inout Self, b: Self) { a.append(referenceOf: b) }
  public static func += (a: inout Self, b: consuming CMMutableDataBlockBuffer) { a.append(referenceOf: b) }

  @discardableResult public func withContiguousStorageIfAvailable<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R? {
    guard isContiguous else { return nil }; return try body(.init(start: block.pieces.first?.start, count: block.dataLength))
  }
  @discardableResult public func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R? {
    guard isContiguous else { return nil }; return try body(.init(start: block.pieces.first?.start.assumingMemoryBound(to: UInt8.self), count: block.dataLength))
  }
  @discardableResult public func withUnsafeBlockBuffer<R>(_ body: (CMBlockBuffer) throws -> R) rethrows -> R { try body(block) }

  public struct BlockRegion: RandomAccessCollection, DataProtocol, ContiguousBytes, @unchecked Sendable {
    public typealias SubSequence = Slice<BlockRegion>
    public typealias Indices = Range<Int>
    let it: _BlockPiece
    public var startIndex: Int { it.base }
    public var endIndex: Int { it.base + it.piece.length }
    public var indices: Range<Int> { startIndex..<endIndex }
    public var regions: CollectionOfOne<BlockRegion> { .init(self) }
    public subscript(i: Int) -> UInt8 { precondition(indices.contains(i)); return it.piece.start.load(fromByteOffset: i - it.base, as: UInt8.self) }
    public subscript(r: Range<Int>) -> Slice<BlockRegion> { Slice(base: self, bounds: r) }
    public func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { try body(.init(start: it.piece.start, count: it.piece.length)) }
    public func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R? { try body(.init(start: it.piece.start.assumingMemoryBound(to: UInt8.self), count: it.piece.length)) }
  }
}

public struct CMMutableDataBlockBuffer: ~Copyable, @unchecked Sendable {
  public typealias Index = Int
  public typealias Indices = Range<Int>
  fileprivate let block: CMBlockBuffer
  public struct BlockSource: @unchecked Sendable {
    public var allocate: (Int) -> UnsafeMutableRawBufferPointer, deallocate: (UnsafeMutableRawBufferPointer) -> Void
    public init(allocate: @escaping (Int) -> UnsafeMutableRawBufferPointer, deallocate: @escaping (UnsafeMutableRawBufferPointer) -> Void) { self.allocate = allocate; self.deallocate = deallocate }
    fileprivate func memory(_ n: Int) -> CMBlockBuffer.Memory { let m = allocate(n); precondition(m.count >= n, "The block source gave too little memory"); return .init(m.baseAddress!, n) { deallocate(m) } }
  }
  public init(count: Int, blockSource: BlockSource? = nil) { block = CMBlockBuffer(count == 0 ? [] : [.init(memory: blockSource?.memory(count) ?? .new(count), offset: 0, length: count)]) }
  public init(subBlockCapacity: Int = 0, blockSource: BlockSource? = nil) { block = CMBlockBuffer() }
  public init(unsafeBlockBuffer b: sending CMBlockBuffer) { block = b }
  /// The channels of the list one behind the other
  public init(copying list: UnsafePointer<AudioBufferList>, blockSource: BlockSource? = nil) {
    let all = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: list))
    self.init(count: all.reduce(0) { $0 + Int($1.mDataByteSize) }, blockSource: blockSource)
    var at = 0; for b in all { if let p = b.mData, b.mDataByteSize > 0 { block.write(Data(bytes: p, count: Int(b.mDataByteSize)), at: at) }; at += Int(b.mDataByteSize) }
  }

  public var count: Int { block.dataLength }
  public var isEmpty: Bool { count == 0 }
  public var startIndex: Int { 0 }
  public var endIndex: Int { count }
  public var indices: Range<Int> { 0..<count }
  public var isContiguous: Bool { block.isContiguous }
  public func isRangeContiguous(_ r: Range<Int>) -> Bool { block.range(r.lowerBound, r.count).count < 2 }
  public subscript(i: Int) -> UInt8 {
    get { precondition(i >= 0 && i < count, "Past the end of the block buffer"); return block.range(i, 1)[0].start.load(as: UInt8.self) }
    set { precondition(i >= 0 && i < count, "Past the end of the block buffer"); block.range(i, 1)[0].start.storeBytes(of: newValue, as: UInt8.self) }
  }
  public mutating func append(referenceOf o: consuming CMMutableDataBlockBuffer, range: Range<Int>? = nil, optimizeDepth: Bool = true) { block.pieces += range.map { o.block.range($0.lowerBound, $0.count) } ?? o.block.pieces }
  public static func += (a: inout CMMutableDataBlockBuffer, b: consuming CMMutableDataBlockBuffer) { a.append(referenceOf: b) }
  public mutating func extend(by n: Int) { if n > 0 { block.pieces.append(.init(memory: .new(n), offset: 0, length: n)) } }

  public func copyBytes(to b: UnsafeMutableRawBufferPointer) { copyBytes(to: b, from: 0..<Swift.min(count, b.count)) }
  public func copyBytes<R: RangeExpression>(to b: UnsafeMutableRawBufferPointer, from r: R) where R.Bound == Int {
    let r = r.relative(to: 0..<count); precondition(r.count <= b.count, "Too little room"); var done = 0
    for p in block.range(r.lowerBound, r.count) { memcpy(b.baseAddress! + done, p.start, p.length); done += p.length }
  }
  public mutating func replaceAll(repeating v: UInt8) { block.fill(0..<count, v) }
  public mutating func replaceAll(with b: UnsafeRawBufferPointer) { replaceSubrange(0..<count, with: b) }
  public mutating func replaceAll(with d: some DataProtocol) { replaceSubrange(0..<count, with: d) }
  public mutating func replaceSubrange(_ r: Range<Int>, repeating v: UInt8) { block.fill(r, v) }
  /// Writes over the bytes there. The length of the buffer stays.
  public mutating func replaceSubrange(_ r: Range<Int>, with d: some DataProtocol) { precondition(d.count == r.count, "As many bytes as the range has"); block.write(d, at: r.lowerBound) }
  public mutating func replaceSubrange(_ r: Range<Int>, with b: UnsafeRawBufferPointer) { replaceSubrange(r, with: Data(b)) }

  @discardableResult public mutating func withContiguousMutableStorageIfAvailable<R>(in r: Range<Int>? = nil, _ body: (UnsafeMutableRawBufferPointer) throws -> R) rethrows -> R? {
    let p = block.stretches(r); guard p.count < 2 else { return nil }; return try body(.init(start: p.first?.piece.start, count: p.first?.piece.length ?? 0))
  }
  @discardableResult public func withContiguousStorageIfAvailable<R>(in r: Range<Int>? = nil, _ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R? {
    let p = block.stretches(r); guard p.count < 2 else { return nil }; return try body(.init(start: p.first?.piece.start, count: p.first?.piece.length ?? 0))
  }
  @discardableResult public func withUnsafeBlockBuffer<R>(_ body: (CMBlockBuffer) throws -> R) rethrows -> R { try body(block) }
  @discardableResult public func withUnsafeBlockRegions<R>(_ body: ([CMReadOnlyDataBlockBuffer.BlockRegion]) throws -> R) rethrows -> R { try body(block.stretches().map(CMReadOnlyDataBlockBuffer.BlockRegion.init)) }
  @discardableResult public mutating func withUnsafeMutableBlockRegions<R>(_ body: ([BlockRegion]) throws -> R) rethrows -> R { try body(block.stretches().map(BlockRegion.init)) }

  public struct BlockRegion: @unchecked Sendable {
    let it: _BlockPiece
    public var startIndex: Int { it.base }
    public var endIndex: Int { it.base + it.piece.length }
    public var count: Int { it.piece.length }
    public func withUnsafeBytes<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { try body(.init(start: it.piece.start, count: count)) }
    public func withUnsafeMutableBytes<R>(_ body: (UnsafeMutableRawBufferPointer) throws -> R) rethrows -> R { try body(.init(start: it.piece.start, count: count)) }
  }
  /// Gives memory that was given back before, if it's large enough.
  public final class MemoryPool: @unchecked Sendable {
    private let lock = NSLock(), age: TimeInterval
    private var free: [(Date, UnsafeMutableRawPointer, Int)] = []
    public init(ageOutDuration: TimeInterval = 1) { age = ageOutDuration }
    deinit { flush() }
    public func flush() { lock.withLock { free.forEach { $0.1.deallocate() }; free = [] } }
    private func take(_ n: Int) -> CMBlockBuffer.Memory {
      let old: (Date, UnsafeMutableRawPointer, Int)? = lock.withLock {
        free.removeAll { let gone = Date().timeIntervalSince($0.0) > age; if gone { $0.1.deallocate() }; return gone }
        return free.firstIndex { $0.2 >= n && $0.2 <= n * 2 }.map { free.remove(at: $0) }
      }
      let size = old?.2 ?? max(n, 1), p = old?.1 ?? .allocate(byteCount: size, alignment: 16)
      return .init(p, n) { [self] in lock.withLock { free.append((Date(), p, size)) } }
    }
    public func makeBlockBuffer(count n: Int) -> CMMutableDataBlockBuffer { .init(unsafeBlockBuffer: CMBlockBuffer(n == 0 ? [] : [.init(memory: take(n), offset: 0, length: n)])) }
    public func makeBlockBuffer(copying list: UnsafePointer<AudioBufferList>) -> CMMutableDataBlockBuffer {
      CMMutableDataBlockBuffer(copying: list, blockSource: nil)
    }
  }
}

// MARK: Samples

extension CMSampleBuffer {
  /// What a sample can hold
  public protocol Content: Sendable {}
  public protocol MultiSampleContent: Content {}
  public protocol ContentWithFormatDescription: Content {}
  public enum DynamicContent: MultiSampleContent {
    case dataBuffer(CMReadOnlyDataBlockBuffer), pixelBuffer(CVReadOnlyPixelBuffer), taggedBuffers([CMTaggedDynamicBuffer]), sampleReference(CMSampleDataReference), markerOnly
  }
}
extension CMReadOnlyDataBlockBuffer: CMSampleBuffer.MultiSampleContent, CMSampleBuffer.ContentWithFormatDescription {}
extension CMSampleDataReference: CMSampleBuffer.MultiSampleContent, CMSampleBuffer.ContentWithFormatDescription {}
extension CVReadOnlyPixelBuffer: CMSampleBuffer.Content {}
extension Array: CMSampleBuffer.Content where Element == CMTaggedDynamicBuffer {}
extension Never: CMSampleBuffer.Content {}

public struct CMReadySampleBuffer<Content: CMSampleBuffer.Content>: @unchecked Sendable {
  private let buffer: CMSampleBuffer
  /// What a CMSampleBuffer itself has no place for
  private let extra: (tagged: [CMTaggedDynamicBuffer]?, reference: CMSampleDataReference?)
  private init(_ b: CMSampleBuffer, _ t: [CMTaggedDynamicBuffer]? = nil, _ r: CMSampleDataReference? = nil) { buffer = b; extra = (t, r) }

  public init(unsafeBuffer b: sending CMSampleBuffer) where Content == CMSampleBuffer.DynamicContent { self.init(b) }
  public init(unsafeWithDataBuffer b: sending CMSampleBuffer) where Content == CMReadOnlyDataBlockBuffer { precondition(b.dataBuffer != nil, "The sample has no data"); self.init(b) }
  public init(unsafeWithPixelBuffer b: sending CMSampleBuffer) where Content == CVReadOnlyPixelBuffer { precondition(b.imageBuffer != nil, "The sample has no picture"); self.init(b) }
  public init(unsafeWithTaggedBuffers b: sending CMSampleBuffer) where Content == [CMTaggedDynamicBuffer] { self.init(b, []) }
  public init(unsafeSampleDataReferenceBuffer b: sending CMSampleBuffer) where Content == CMSampleDataReference { self.init(b) }
  public init(unsafeMarkerOnlySampleBuffer b: sending CMSampleBuffer) where Content == Never { self.init(b) }
  @discardableResult public func withUnsafeSampleBuffer<R>(_ body: (CMSampleBuffer) throws -> R) rethrows -> R { try body(buffer) }

  /// Any sample, without saying of what kind
  public init(_ b: CMReadySampleBuffer<some CMSampleBuffer.Content>) where Content == CMSampleBuffer.DynamicContent { self.init(b.buffer, b.extra.tagged, b.extra.reference) }
  public init?(_ b: CMReadySampleBuffer<CMSampleBuffer.DynamicContent>) where Content == CMReadOnlyDataBlockBuffer { guard b.contentType == .dataBuffer else { return nil }; self.init(b.buffer) }
  public init?(_ b: CMReadySampleBuffer<CMSampleBuffer.DynamicContent>) where Content == CVReadOnlyPixelBuffer { guard b.contentType == .pixelBuffer else { return nil }; self.init(b.buffer) }
  public init?(_ b: CMReadySampleBuffer<CMSampleBuffer.DynamicContent>) where Content == [CMTaggedDynamicBuffer] { guard b.contentType == .taggedBuffers else { return nil }; self.init(b.buffer, b.extra.tagged) }
  public init?(_ b: CMReadySampleBuffer<CMSampleBuffer.DynamicContent>) where Content == CMSampleDataReference { guard b.contentType == .sampleReference else { return nil }; self.init(b.buffer, nil, b.extra.reference) }

  public init(dataBuffer: Content, formatDescription: CMFormatDescription, sampleProperties p: CMSampleBuffer.SamplePropertiesCollection) throws where Content == CMReadOnlyDataBlockBuffer {
    self.init(try CMSampleBuffer(dataBuffer: dataBuffer.block, formatDescription: formatDescription, numSamples: p.count, sampleTimings: p.given, sampleSizes: p.lengths))
  }
  public init(audioDataBuffer: Content, formatDescription f: CMAudioFormatDescription, sampleCount: Int, presentationTimeStamp t: CMTime) throws where Content == CMReadOnlyDataBlockBuffer {
    guard let about = f.audioStreamBasicDescription, about.mSampleRate > 0 else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(kCMSampleBufferError_InvalidMediaFormat)) }
    self.init(try CMSampleBuffer(dataBuffer: audioDataBuffer.block, formatDescription: f, numSamples: sampleCount, sampleTimings: [.init(duration: CMTime(value: 1, timescale: Int32(about.mSampleRate)), presentationTimeStamp: t, decodeTimeStamp: .invalid)],
      sampleSizes: about.mBytesPerFrame > 0 ? [Int(about.mBytesPerFrame)] : []))
  }
  public init(compressedAudioDataBuffer: Content, formatDescription f: CMAudioFormatDescription, presentationTimeStamp t: CMTime, packetDescriptions: [AudioStreamPacketDescription]) throws where Content == CMReadOnlyDataBlockBuffer {
    var made: CMSampleBuffer?
    try status(CMAudioSampleBufferCreateReadyWithPacketDescriptions(allocator: nil, dataBuffer: compressedAudioDataBuffer.block, formatDescription: f, sampleCount: packetDescriptions.count, presentationTimeStamp: t, packetDescriptions: packetDescriptions, sampleBufferOut: &made))
    self.init(made!)
  }
  public init(pixelBuffer: Content, formatDescription f: CMVideoFormatDescription? = nil, presentationTimeStamp t: CMTime, duration: CMTime = .invalid) throws where Content == CVReadOnlyPixelBuffer {
    self.init(try pixelBuffer.withUnsafeBuffer { b in
      try CMSampleBuffer(imageBuffer: b, formatDescription: f ?? CMFormatDescription(imageBuffer: b), sampleTiming: .init(duration: duration, presentationTimeStamp: t, decodeTimeStamp: .invalid))
    })
  }
  public init(taggedBuffers: Content, formatDescription f: CMFormatDescription? = nil, presentationTimeStamp t: CMTime, duration: CMTime = .invalid) throws where Content == [CMTaggedDynamicBuffer] {
    self.init(try CMSampleBuffer(dataBuffer: nil, formatDescription: f, numSamples: 1, sampleTimings: [.init(duration: duration, presentationTimeStamp: t, decodeTimeStamp: .invalid)], sampleSizes: []), taggedBuffers)
  }
  public init(sampleDataReference: Content, formatDescription f: CMFormatDescription, sampleProperties p: CMSampleBuffer.SamplePropertiesCollection) throws where Content == CMSampleDataReference {
    self.init(try CMSampleBuffer(dataBuffer: nil, formatDescription: f, numSamples: p.count, sampleTimings: p.given, sampleSizes: p.lengths), nil, sampleDataReference)
  }
  public init(markerAt t: CMTime, duration: CMTime = .invalid) where Content == Never {
    self.init(CMSampleBuffer(data: nil, image: nil, format: nil, count: 0, timings: [.init(duration: duration, presentationTimeStamp: t, decodeTimeStamp: .invalid)], sizes: []))
  }

  public var contentType: CMSampleBuffer.ContentType { extra.tagged != nil ? .taggedBuffers : extra.reference != nil ? .sampleReference : buffer.imageBuffer != nil ? .pixelBuffer : buffer.dataBuffer != nil ? .dataBuffer : .markerOnly }
  public var formatDescription: CMFormatDescription? { buffer.formatDescription }
  public var presentationTimeStamp: CMTime { buffer.presentationTimeStamp }
  public var decodeTimeStamp: CMTime { buffer.decodeTimeStamp }
  public var duration: CMTime { buffer.duration }
  public var outputPresentationTimeStamp: CMTime { get { buffer.outputPresentationTimeStamp } nonmutating set { buffer.outputPresentationTimeStamp = newValue } }
  public var outputDecodeTimeStamp: CMTime { buffer.outputDecodeTimeStamp }
  public var outputDuration: CMTime { buffer.duration }
  public var audioStreamPacketDescriptions: [AudioStreamPacketDescription]? { buffer.described.isEmpty ? nil : buffer.described }
  public var totalSampleSize: Int { buffer.sizes.count > 1 ? buffer.sizes.reduce(0, +) : (buffer.sizes.first ?? 0) * buffer.numSamples }
  public var sampleCount: Int { buffer.numSamples }
  public var sampleProperties: CMSampleBuffer.SamplePropertiesCollection {
    .init(sampleCount: buffer.numSamples, sizes: buffer.sizes.isEmpty ? nil : buffer.sizes.count == 1 ? .uniform(buffer.sizes[0]) : .distinct(buffer.sizes), timings: buffer.timings.isEmpty ? nil : buffer.timings.count == 1 ? .sequential(startingAt: buffer.timings[0]) : .distinct(buffer.timings))
  }
  public var outputSampleTimings: CMSampleBuffer.TimingPerSample? { sampleProperties.timings }
  public var sampleAttachments: CMSampleBuffer.SampleAttachments { .init() }
}
extension CMReadySampleBuffer where Content == CMReadOnlyDataBlockBuffer { public var content: CMReadOnlyDataBlockBuffer { withUnsafeSampleBuffer { .init(unsafeBlockBuffer: $0.dataBuffer!) } }; public var formatDescription: CMFormatDescription { withUnsafeSampleBuffer { $0.formatDescription! } } }
extension CMReadySampleBuffer where Content == CVReadOnlyPixelBuffer { public var content: CVReadOnlyPixelBuffer { withUnsafeSampleBuffer { .init(unsafeBuffer: $0.imageBuffer!) } }; public var formatDescription: CMFormatDescription { withUnsafeSampleBuffer { $0.formatDescription! } } }
extension CMReadySampleBuffer where Content == [CMTaggedDynamicBuffer] { public var content: [CMTaggedDynamicBuffer] { extra.tagged ?? [] } }
extension CMReadySampleBuffer where Content == CMSampleDataReference { public var content: CMSampleDataReference { extra.reference ?? .init(containerLocation: URL(fileURLWithPath: "/"), byteOffset: 0) } }
extension CMReadySampleBuffer where Content == Never { public var markerTimeStamp: CMTime { presentationTimeStamp } }
extension CMReadySampleBuffer where Content == CMSampleBuffer.DynamicContent {
  public var content: CMSampleBuffer.DynamicContent {
    if let t = extra.tagged { return .taggedBuffers(t) }; if let r = extra.reference { return .sampleReference(r) }
    return withUnsafeSampleBuffer { b -> CMSampleBuffer.DynamicContent in
      if let p = b.imageBuffer { return .pixelBuffer(CVReadOnlyPixelBuffer(unsafeBuffer: p)) }
      if let d = b.dataBuffer { return .dataBuffer(CMReadOnlyDataBlockBuffer(unsafeBlockBuffer: d)) }
      return .markerOnly
    }
  }
}
extension CMReadySampleBuffer {
  /// Copies the samples of raw sound into the buffers of a list.
  public func copyPCMData(fromRange r: Range<Int>, into list: UnsafeMutablePointer<AudioBufferList>) throws {
    try status(CMSampleBufferCopyPCMDataIntoAudioBufferList(buffer, at: Int32(r.lowerBound), frameCount: Int32(r.count), into: list))
  }
}

extension CMSampleBuffer.TimingPerSample {
  public static func sequential(presentationTimeOfFirstSample t: CMTime, uniformDuration d: CMTime, decodeTimeOfFirstSample e: CMTime = .invalid) -> Self { .sequential(startingAt: .init(duration: d, presentationTimeStamp: t, decodeTimeStamp: e)) }
}
extension CMSampleBuffer {
  public struct SamplePropertiesCollection: RandomAccessCollection, MutableCollection, ExpressibleByArrayLiteral, @unchecked Sendable {
    public private(set) var count: Int
    public var sizes: SizePerSample?, timings: TimingPerSample?, attachments: [SampleAttachments]?
    public init() { count = 0 }
    public init(sampleCount: Int, sizes: SizePerSample? = nil, timings: TimingPerSample? = nil, attachments: [SampleAttachments]? = nil) { count = sampleCount; self.sizes = sizes; self.timings = timings; self.attachments = attachments }
    public init(_ all: some Collection<SampleProperties>) {
      count = all.count; let s = all.compactMap(\.size); sizes = s.count == count && count > 0 ? .distinct(s) : nil; timings = all.isEmpty ? nil : .distinct(all.map(\.timing)); attachments = all.map(\.attachments)
    }
    public init(arrayLiteral all: SampleProperties...) { self.init(all) }
    public var startIndex: Int { 0 }
    public var endIndex: Int { count }
    public subscript(i: Int) -> SampleProperties {
      get {
        precondition(i >= 0 && i < count, "Past the last sample")
        let size: Int? = switch sizes { case .distinct(let all): all[i]; case .uniform(let n): n; case nil: nil }
        return SampleProperties(size: size, timing: at(i), attachments: attachments?[i] ?? .init())
      }
      set { var all = Array(self); all[i] = newValue; self = .init(all) }
    }
    private func at(_ i: Int) -> CMSampleTimingInfo {
      switch timings {
      case .distinct(let all): return all[i]
      case .sequential(var t):
        if i > 0, t.duration.isNumeric { let more = CMTimeMultiply(t.duration, multiplier: Int32(i)); t.presentationTimeStamp = t.presentationTimeStamp + more; if t.decodeTimeStamp.isNumeric { t.decodeTimeStamp = t.decodeTimeStamp + more } }
        return t
      case nil: return .invalid
      }
    }
    fileprivate var given: [CMSampleTimingInfo] { switch timings { case .distinct(let all): all; case .sequential(let t): [t]; case nil: [] } }
    fileprivate var lengths: [Int] { switch sizes { case .distinct(let all): all; case .uniform(let n): [n]; case nil: [] } }
  }
}

// MARK: Pictures with tags, such as one for each eye

public struct CMTaggedDynamicBuffer: @unchecked Sendable {
  public enum Content: Sendable { case pixelBuffer(CVReadOnlyPixelBuffer), dataSampleBuffer(CMReadySampleBuffer<CMReadOnlyDataBlockBuffer>), pixelSampleBuffer(CMReadySampleBuffer<CVReadOnlyPixelBuffer>) }
  public var tags: [CMTag], content: Content
  public init(tags: [CMTag], content: Content) { self.tags = tags; self.content = content }
  public init(tags: [CMTag], content: CVReadOnlyPixelBuffer) { self.init(tags: tags, content: .pixelBuffer(content)) }
  public init(tags: [CMTag], content: CMReadySampleBuffer<CVReadOnlyPixelBuffer>) { self.init(tags: tags, content: .pixelSampleBuffer(content)) }
  public init(tags: [CMTag], content: CMReadySampleBuffer<CMReadOnlyDataBlockBuffer>) { self.init(tags: tags, content: .dataSampleBuffer(content)) }
  public init(unsafeBuffer b: sending CMTaggedBuffer) {
    tags = b.tags
    switch b.buffer {
    case .pixelBuffer(let p): content = .pixelBuffer(.init(unsafeBuffer: p))
    case .sampleBuffer(let s): content = s.imageBuffer != nil ? .pixelSampleBuffer(.init(unsafeWithPixelBuffer: s)) : .dataSampleBuffer(.init(unsafeWithDataBuffer: s))
    }
  }
  @discardableResult public func withUnsafeTaggedBuffer<R>(_ body: (CMTaggedBuffer) throws -> R) rethrows -> R {
    switch content {
    case .pixelBuffer(let p): try p.withUnsafeBuffer { try body(CMTaggedBuffer(tags: tags, buffer: .pixelBuffer($0))) }
    case .pixelSampleBuffer(let s): try s.withUnsafeSampleBuffer { try body(CMTaggedBuffer(tags: tags, buffer: .sampleBuffer($0))) }
    case .dataSampleBuffer(let s): try s.withUnsafeSampleBuffer { try body(CMTaggedBuffer(tags: tags, buffer: .sampleBuffer($0))) }
    }
  }
}
