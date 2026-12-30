// Made by scripts/coremidi-packets.py: packets of bytes (MIDI 1.0) and of 32-bit words (universal MIDI packets) work the same way.
// The layouts are those of Apple's C structures, which pack a 64-bit time on a multiple of 4.
import Foundation

public struct MIDIPacket: @unchecked Sendable {
  var low: UInt32 = 0, high: UInt32 = 0
  public var length: UInt16 = 0
  public var data: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
  public var timeStamp: MIDITimeStamp { get { UInt64(high) << 32 | UInt64(low) } set { low = UInt32(truncatingIfNeeded: newValue); high = UInt32(newValue >> 32) } }
  public init() {}
  public init(timeStamp: MIDITimeStamp, length: UInt16, data: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8)) { self.length = length; self.data = data; self.timeStamp = timeStamp }
  static let start = MemoryLayout<MIDIPacket>.offset(of: \.data)!

  /// The part of a packet that is in use
  public struct ByteCollection: RandomAccessCollection, @unchecked Sendable {
    public typealias Element = UInt8; public typealias Index = Int
    let base: UnsafePointer<UInt8>; public let count: Int
    public init(_ packet: UnsafePointer<MIDIPacket>) { base = packet.contents; count = Int(packet.pointee.length) }
    public init?(_ packet: UnsafePointer<MIDIPacket>?) { guard let packet else { return nil }; self.init(packet) }
    public var startIndex: Int { 0 }
    public var endIndex: Int { count }
    public subscript(position: Int) -> UInt8 { precondition(position >= 0 && position < count, "Index out of range"); return base[position] }
    public func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R? { try body(UnsafeBufferPointer(start: base, count: count)) }
  }
  public struct ByteSequence: Sequence, IteratorProtocol, @unchecked Sendable {
    let all: ByteCollection; var at = 0
    public var count: Int { all.count - at }
    public mutating func next() -> UInt8? { guard at < all.count else { return nil }; defer { at += 1 }; return all[at] }
  }
  open class Builder: @unchecked Sendable {
    let packet: UnsafeMutablePointer<MIDIPacket>, raw: UnsafeMutableRawPointer; public let capacity: Int
    public init(maximumNumberMIDIBytes: Int) { capacity = maximumNumberMIDIBytes; let size = Swift.max(MemoryLayout<MIDIPacket>.stride, MIDIPacket.start + capacity * MemoryLayout<UInt8>.stride); raw = .allocate(byteCount: size, alignment: 8); raw.initializeMemory(as: UInt8.self, repeating: 0, count: size); packet = raw.assumingMemoryBound(to: MIDIPacket.self) }
    deinit { raw.deallocate() }
    open var count: Int { Int(packet.pointee.length) }
    open var timeStamp: Int { get { Int(packet.pointee.timeStamp) } set { packet.pointee.timeStamp = MIDITimeStamp(newValue) } }
    open func append(_ values: UInt8...) { append(contentsOf: values) }
    open func append<S: Sequence>(contentsOf values: S) where S.Element == UInt8 { for value in values { precondition(count < capacity, "The packet is full"); packet.contents[count] = value; packet.pointee.length += 1 } }
    @discardableResult open func withUnsafePointer<Result>(_ body: (UnsafePointer<MIDIPacket>) throws -> Result) rethrows -> Result { try body(packet) }
    @discardableResult open func withUnsafeMutableMIDIPacketPointer<Result>(_ body: (inout UnsafeMutableMIDIPacketPointer) throws -> Result) rethrows -> Result { var one = UnsafeMutableMIDIPacketPointer(packet); return try body(&one) }
  }
}
public struct UnsafeMutableMIDIPacketPointer: RandomAccessCollection, MutableCollection, @unchecked Sendable {
  public typealias Element = UInt8; public typealias Index = Int
  public let unsafeMutablePointer: UnsafeMutablePointer<MIDIPacket>
  public init(_ packet: UnsafeMutablePointer<MIDIPacket>) { unsafeMutablePointer = packet }
  public init?(_ packet: UnsafeMutablePointer<MIDIPacket>?) { guard let packet else { return nil }; unsafeMutablePointer = packet }
  public var count: Int { get { Int(unsafeMutablePointer.pointee.length) } nonmutating set { unsafeMutablePointer.pointee.length = UInt16(newValue) } }
  public var timeStamp: Int { get { Int(unsafeMutablePointer.pointee.timeStamp) } nonmutating set { unsafeMutablePointer.pointee.timeStamp = MIDITimeStamp(newValue) } }
  public var startIndex: Int { 0 }
  public var endIndex: Int { count }
  public subscript(position: Int) -> UInt8 { get { unsafeMutablePointer.contents[position] } nonmutating set { unsafeMutablePointer.contents[position] = newValue } }
}
extension UnsafeMutablePointer where Pointee == MIDIPacket {
  var contents: UnsafeMutablePointer<UInt8> { (UnsafeMutableRawPointer(self) + MIDIPacket.start).assumingMemoryBound(to: UInt8.self) }
  public func sequence() -> MIDIPacket.ByteSequence { UnsafePointer(self).sequence() }
  public func bytes() -> MIDIPacket.ByteCollection { UnsafePointer(self).bytes() }
}
extension UnsafePointer where Pointee == MIDIPacket {
  var contents: UnsafePointer<UInt8> { (UnsafeRawPointer(self) + MIDIPacket.start).assumingMemoryBound(to: UInt8.self) }
  public func sequence() -> MIDIPacket.ByteSequence { .init(all: .init(self)) }
  public func bytes() -> MIDIPacket.ByteCollection { .init(self) }
}
/// The next packet starts right after the used part, on a multiple of 4 as on Apple's ARM devices
public func MIDIPacketNext(_ packet: UnsafePointer<MIDIPacket>) -> UnsafeMutablePointer<MIDIPacket> { UnsafeMutableRawPointer(mutating: UnsafeRawPointer(packet) + (MIDIPacket.start + Int(packet.pointee.length) * MemoryLayout<UInt8>.stride + 3) & ~3).assumingMemoryBound(to: MIDIPacket.self) }

public struct MIDIPacketList: @unchecked Sendable {
  public var numPackets: UInt32 = 0
  public var packet = MIDIPacket()
  public init() {}
  public init(numPackets: UInt32, packet: MIDIPacket) { self.numPackets = numPackets; self.packet = packet }
  static let start = MemoryLayout<MIDIPacketList>.offset(of: \.packet)!
  public static func sizeInBytes(pktList: UnsafePointer<MIDIPacketList>) -> Int { var at = pktList.first; for _ in 0..<pktList.pointee.numPackets { at = MIDIPacketNext(at) }; return UnsafeRawPointer(pktList).distance(to: at) }
  public struct UnsafeSequence: Sequence, IteratorProtocol, @unchecked Sendable {
    var next_: UnsafeMutablePointer<MIDIPacket>; public private(set) var count: Int
    public mutating func next() -> UnsafePointer<MIDIPacket>? { guard count > 0 else { return nil }; defer { count -= 1; next_ = MIDIPacketNext(next_) }; return UnsafePointer(next_) }
  }
  open class Builder: @unchecked Sendable {
    let raw: UnsafeMutableRawPointer; var list: UnsafeMutableMIDIPacketListPointer
    public init(byteSize: Int) { let size = Swift.max(byteSize, MemoryLayout<MIDIPacketList>.stride); raw = .allocate(byteCount: size, alignment: 8); raw.initializeMemory(as: UInt8.self, repeating: 0, count: size); list = UnsafeMutableMIDIPacketListPointer(raw.assumingMemoryBound(to: MIDIPacketList.self), byteSize: byteSize) }
    deinit { raw.deallocate() }
    open var count: Int { list.count }
    open func clear() { list.clear() }
    @discardableResult open func append(timestamp: MIDITimeStamp, data: [UInt8]) -> UnsafePointer<MIDIPacket>? { list.append(timestamp: timestamp, data: data) }
    @discardableResult open func withUnsafePointer<Result>(_ body: (UnsafePointer<MIDIPacketList>) throws -> Result) rethrows -> Result { try body(list.unsafeMutablePointer) }
    @discardableResult open func withUnsafeMutableMIDIPacketListPointer<Result>(_ body: (inout UnsafeMutableMIDIPacketListPointer) throws -> Result) rethrows -> Result { try body(&list) }
  }
}
extension UnsafePointer where Pointee == MIDIPacketList {
  var first: UnsafeMutablePointer<MIDIPacket> { UnsafeMutableRawPointer(mutating: UnsafeRawPointer(self) + MIDIPacketList.start).assumingMemoryBound(to: MIDIPacket.self) }
  public func unsafeSequence() -> MIDIPacketList.UnsafeSequence { .init(next_: first, count: Int(pointee.numPackets)) }
}
extension UnsafeMutablePointer where Pointee == MIDIPacketList { public func unsafeSequence() -> MIDIPacketList.UnsafeSequence { UnsafePointer(self).unsafeSequence() } }
public struct UnsafeMutableMIDIPacketListPointer: Sequence, @unchecked Sendable {
  public let unsafeMutablePointer: UnsafeMutablePointer<MIDIPacketList>; public private(set) var lastPacket: UnsafeMutablePointer<MIDIPacket>?; let room: Int
  public init(_ list: UnsafeMutablePointer<MIDIPacketList>, byteSize: Int) { unsafeMutablePointer = list; room = byteSize; list.pointee.numPackets = 0 }
  public init?(_ list: UnsafeMutablePointer<MIDIPacketList>?, byteSize: Int) { guard let list else { return nil }; self.init(list, byteSize: byteSize) }
  public var count: Int { Int(unsafeMutablePointer.pointee.numPackets) }
  public var listSizeInBytes: Int { MIDIPacketList.sizeInBytes(pktList: unsafeMutablePointer) }
  public func makeIterator() -> MIDIPacketList.UnsafeSequence { unsafeMutablePointer.unsafeSequence() }
  public mutating func clear() { unsafeMutablePointer.pointee.numPackets = 0; lastPacket = nil }
  @discardableResult public mutating func append(timestamp: MIDITimeStamp, data: [UInt8]) -> UnsafePointer<MIDIPacket>? {
    let made: UnsafeMutablePointer<MIDIPacket>? = MIDIPacketListAdd(unsafeMutablePointer, room, lastPacket ?? UnsafePointer(unsafeMutablePointer).first, timestamp, data.count, data); guard let made else { return nil }; lastPacket = made; return UnsafePointer(made)
  }
}
/// Adds to the current packet when the time is the same and neither is system exclusive, else starts another. Gives nil when the list is full.
public func MIDIPacketListAdd(_ list: UnsafeMutablePointer<MIDIPacketList>, _ size: Int, _ current: UnsafeMutablePointer<MIDIPacket>, _ time: MIDITimeStamp, _ count: Int, _ values: UnsafePointer<UInt8>) -> UnsafeMutablePointer<MIDIPacket> {
  let unit = MemoryLayout<UInt8>.stride, some = list.pointee.numPackets > 0, old = Int(some ? current.pointee.length : 0), full = unsafeBitCast(0, to: UnsafeMutablePointer<MIDIPacket>.self)
  func fits(_ packet: UnsafeMutablePointer<MIDIPacket>, _ total: Int) -> Bool { UnsafeRawPointer(list).distance(to: UnsafeRawPointer(packet)) + MIDIPacket.start + total * unit <= size }
  if some, current.pointee.timeStamp == time, current.contents[0] != 0xF0, count > 0, values[0] != 0xF0, values[0] >= 0x80 { guard fits(current, old + count) else { return full }; memcpy(current.contents + old, values, count * unit); current.pointee.length = UInt16(old + count); return current }
  let packet = some ? MIDIPacketNext(current) : UnsafePointer(list).first; guard count <= 65535, fits(packet, count) else { return full }
  packet.pointee.low = UInt32(truncatingIfNeeded: time); packet.pointee.high = UInt32(time >> 32); packet.pointee.length = UInt16(count); memcpy(packet.contents, values, count * unit); list.pointee.numPackets += 1; return packet
}
public func MIDIPacketListInit(_ list: UnsafeMutablePointer<MIDIPacketList>) -> UnsafeMutablePointer<MIDIPacket> { list.pointee.numPackets = 0; return UnsafePointer(list).first }
public func MIDIEventListInit(_ list: UnsafeMutablePointer<MIDIEventList>, _ kind: MIDIProtocolID) -> UnsafeMutablePointer<MIDIEventPacket> { list.pointee.kind = kind.rawValue; list.pointee.numPackets = 0; return UnsafePointer(list).first }

public struct MIDIEventPacket: @unchecked Sendable {
  var low: UInt32 = 0, high: UInt32 = 0
  public var wordCount: UInt32 = 0
  public var words: (UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
  public var timeStamp: MIDITimeStamp { get { UInt64(high) << 32 | UInt64(low) } set { low = UInt32(truncatingIfNeeded: newValue); high = UInt32(newValue >> 32) } }
  public init() {}
  public init(timeStamp: MIDITimeStamp, wordCount: UInt32, words: (UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32, UInt32)) { self.wordCount = wordCount; self.words = words; self.timeStamp = timeStamp }
  static let start = MemoryLayout<MIDIEventPacket>.offset(of: \.words)!

  /// The part of a packet that is in use
  public struct WordCollection: RandomAccessCollection, @unchecked Sendable {
    public typealias Element = UInt32; public typealias Index = Int
    let base: UnsafePointer<UInt32>; public let count: Int
    public init(_ packet: UnsafePointer<MIDIEventPacket>) { base = packet.contents; count = Int(packet.pointee.wordCount) }
    public init?(_ packet: UnsafePointer<MIDIEventPacket>?) { guard let packet else { return nil }; self.init(packet) }
    public var startIndex: Int { 0 }
    public var endIndex: Int { count }
    public subscript(position: Int) -> UInt32 { precondition(position >= 0 && position < count, "Index out of range"); return base[position] }
    public func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<UInt32>) throws -> R) rethrows -> R? { try body(UnsafeBufferPointer(start: base, count: count)) }
  }
  public struct WordSequence: Sequence, IteratorProtocol, @unchecked Sendable {
    let all: WordCollection; var at = 0
    public var count: Int { all.count - at }
    public mutating func next() -> UInt32? { guard at < all.count else { return nil }; defer { at += 1 }; return all[at] }
  }
  open class Builder: @unchecked Sendable {
    let packet: UnsafeMutablePointer<MIDIEventPacket>, raw: UnsafeMutableRawPointer; public let capacity: Int
    public init(maximumNumberMIDIWords: Int) { capacity = maximumNumberMIDIWords; let size = Swift.max(MemoryLayout<MIDIEventPacket>.stride, MIDIEventPacket.start + capacity * MemoryLayout<UInt32>.stride); raw = .allocate(byteCount: size, alignment: 8); raw.initializeMemory(as: UInt8.self, repeating: 0, count: size); packet = raw.assumingMemoryBound(to: MIDIEventPacket.self) }
    deinit { raw.deallocate() }
    open var count: Int { Int(packet.pointee.wordCount) }
    open var timeStamp: Int { get { Int(packet.pointee.timeStamp) } set { packet.pointee.timeStamp = MIDITimeStamp(newValue) } }
    open func append(_ values: UInt32...) { append(contentsOf: values) }
    open func append<S: Sequence>(contentsOf values: S) where S.Element == UInt32 { for value in values { precondition(count < capacity, "The packet is full"); packet.contents[count] = value; packet.pointee.wordCount += 1 } }
    @discardableResult open func withUnsafePointer<Result>(_ body: (UnsafePointer<MIDIEventPacket>) throws -> Result) rethrows -> Result { try body(packet) }
    @discardableResult open func withUnsafeMutableMIDIEventPacketPointer<Result>(_ body: (inout UnsafeMutableMIDIEventPacketPointer) throws -> Result) rethrows -> Result { var one = UnsafeMutableMIDIEventPacketPointer(packet); return try body(&one) }
  }
}
public struct UnsafeMutableMIDIEventPacketPointer: RandomAccessCollection, MutableCollection, @unchecked Sendable {
  public typealias Element = UInt32; public typealias Index = Int
  public let unsafeMutablePointer: UnsafeMutablePointer<MIDIEventPacket>
  public init(_ packet: UnsafeMutablePointer<MIDIEventPacket>) { unsafeMutablePointer = packet }
  public init?(_ packet: UnsafeMutablePointer<MIDIEventPacket>?) { guard let packet else { return nil }; unsafeMutablePointer = packet }
  public var count: Int { get { Int(unsafeMutablePointer.pointee.wordCount) } nonmutating set { unsafeMutablePointer.pointee.wordCount = UInt32(newValue) } }
  public var timeStamp: Int { get { Int(unsafeMutablePointer.pointee.timeStamp) } nonmutating set { unsafeMutablePointer.pointee.timeStamp = MIDITimeStamp(newValue) } }
  public var startIndex: Int { 0 }
  public var endIndex: Int { count }
  public subscript(position: Int) -> UInt32 { get { unsafeMutablePointer.contents[position] } nonmutating set { unsafeMutablePointer.contents[position] = newValue } }
}
extension UnsafeMutablePointer where Pointee == MIDIEventPacket {
  var contents: UnsafeMutablePointer<UInt32> { (UnsafeMutableRawPointer(self) + MIDIEventPacket.start).assumingMemoryBound(to: UInt32.self) }
  public func sequence() -> MIDIEventPacket.WordSequence { UnsafePointer(self).sequence() }
  public func words() -> MIDIEventPacket.WordCollection { UnsafePointer(self).words() }
}
extension UnsafePointer where Pointee == MIDIEventPacket {
  var contents: UnsafePointer<UInt32> { (UnsafeRawPointer(self) + MIDIEventPacket.start).assumingMemoryBound(to: UInt32.self) }
  public func sequence() -> MIDIEventPacket.WordSequence { .init(all: .init(self)) }
  public func words() -> MIDIEventPacket.WordCollection { .init(self) }
}
/// The next packet starts right after the used part, on a multiple of 4 as on Apple's ARM devices
public func MIDIEventPacketNext(_ packet: UnsafePointer<MIDIEventPacket>) -> UnsafeMutablePointer<MIDIEventPacket> { UnsafeMutableRawPointer(mutating: UnsafeRawPointer(packet) + (MIDIEventPacket.start + Int(packet.pointee.wordCount) * MemoryLayout<UInt32>.stride + 3) & ~3).assumingMemoryBound(to: MIDIEventPacket.self) }

public struct MIDIEventList: @unchecked Sendable {
  var kind: Int32 = 1
  public var numPackets: UInt32 = 0
  public var packet = MIDIEventPacket()
  public var `protocol`: MIDIProtocolID { get { MIDIProtocolID(rawValue: kind) ?? ._1_0 } set { kind = newValue.rawValue } }
  public init() {}
  public init(protocol: MIDIProtocolID, numPackets: UInt32, packet: MIDIEventPacket) { self.numPackets = numPackets; self.packet = packet; self.protocol = `protocol` }
  static let start = MemoryLayout<MIDIEventList>.offset(of: \.packet)!
  public static func sizeInBytes(pktList: UnsafePointer<MIDIEventList>) -> Int { var at = pktList.first; for _ in 0..<pktList.pointee.numPackets { at = MIDIEventPacketNext(at) }; return UnsafeRawPointer(pktList).distance(to: at) }
  public struct UnsafeSequence: Sequence, IteratorProtocol, @unchecked Sendable {
    var next_: UnsafeMutablePointer<MIDIEventPacket>; public private(set) var count: Int
    public mutating func next() -> UnsafePointer<MIDIEventPacket>? { guard count > 0 else { return nil }; defer { count -= 1; next_ = MIDIEventPacketNext(next_) }; return UnsafePointer(next_) }
  }
  open class Builder: @unchecked Sendable {
    let raw: UnsafeMutableRawPointer; var list: UnsafeMutableMIDIEventListPointer
    public init(inProtocol: MIDIProtocolID, wordSize: Int) { let size = Swift.max(wordSize * 4, MemoryLayout<MIDIEventList>.stride); raw = .allocate(byteCount: size, alignment: 8); raw.initializeMemory(as: UInt8.self, repeating: 0, count: size); list = UnsafeMutableMIDIEventListPointer(raw.assumingMemoryBound(to: MIDIEventList.self), wordSize: wordSize, inProtocol: inProtocol) }
    deinit { raw.deallocate() }
    open var count: Int { list.count }
    open func clear() { list.clear() }
    @discardableResult open func append(timestamp: MIDITimeStamp, words: [UInt32]) -> UnsafePointer<MIDIEventPacket>? { list.append(timestamp: timestamp, words: words) }
    @discardableResult open func withUnsafePointer<Result>(_ body: (UnsafePointer<MIDIEventList>) throws -> Result) rethrows -> Result { try body(list.unsafeMutablePointer) }
    @discardableResult open func withUnsafeMutableMIDIEventListPointer<Result>(_ body: (inout UnsafeMutableMIDIEventListPointer) throws -> Result) rethrows -> Result { try body(&list) }
  }
}
extension UnsafePointer where Pointee == MIDIEventList {
  var first: UnsafeMutablePointer<MIDIEventPacket> { UnsafeMutableRawPointer(mutating: UnsafeRawPointer(self) + MIDIEventList.start).assumingMemoryBound(to: MIDIEventPacket.self) }
  public func unsafeSequence() -> MIDIEventList.UnsafeSequence { .init(next_: first, count: Int(pointee.numPackets)) }
}
extension UnsafeMutablePointer where Pointee == MIDIEventList { public func unsafeSequence() -> MIDIEventList.UnsafeSequence { UnsafePointer(self).unsafeSequence() } }
public struct UnsafeMutableMIDIEventListPointer: Sequence, @unchecked Sendable {
  public let unsafeMutablePointer: UnsafeMutablePointer<MIDIEventList>; public private(set) var lastPacket: UnsafeMutablePointer<MIDIEventPacket>?; let room: Int
  public init(_ list: UnsafeMutablePointer<MIDIEventList>, wordSize: Int, inProtocol: MIDIProtocolID) { unsafeMutablePointer = list; room = wordSize * 4; list.pointee.numPackets = 0; list.pointee.protocol = inProtocol }
  public init?(_ list: UnsafeMutablePointer<MIDIEventList>?, wordSize: Int) { guard let list else { return nil }; self.init(list, wordSize: wordSize, inProtocol: list.pointee.protocol) }
  public var midiProtocol: MIDIProtocolID { unsafeMutablePointer.pointee.protocol }
  public var count: Int { Int(unsafeMutablePointer.pointee.numPackets) }
  public var listSizeInBytes: Int { MIDIEventList.sizeInBytes(pktList: unsafeMutablePointer) }
  public func makeIterator() -> MIDIEventList.UnsafeSequence { unsafeMutablePointer.unsafeSequence() }
  public mutating func clear() { unsafeMutablePointer.pointee.numPackets = 0; lastPacket = nil }
  @discardableResult public mutating func append(timestamp: MIDITimeStamp, words: [UInt32]) -> UnsafePointer<MIDIEventPacket>? {
    let made: UnsafeMutablePointer<MIDIEventPacket>? = MIDIEventListAdd(unsafeMutablePointer, room, lastPacket ?? UnsafePointer(unsafeMutablePointer).first, timestamp, words.count, words); guard let made else { return nil }; lastPacket = made; return UnsafePointer(made)
  }
}
/// Adds to the current packet when the time is the same, else starts another. Gives nil when the list is full.
public func MIDIEventListAdd(_ list: UnsafeMutablePointer<MIDIEventList>, _ size: Int, _ current: UnsafeMutablePointer<MIDIEventPacket>, _ time: MIDITimeStamp, _ count: Int, _ values: UnsafePointer<UInt32>) -> UnsafeMutablePointer<MIDIEventPacket> {
  let unit = MemoryLayout<UInt32>.stride, some = list.pointee.numPackets > 0, old = Int(some ? current.pointee.wordCount : 0), full = unsafeBitCast(0, to: UnsafeMutablePointer<MIDIEventPacket>.self)
  func fits(_ packet: UnsafeMutablePointer<MIDIEventPacket>, _ total: Int) -> Bool { UnsafeRawPointer(list).distance(to: UnsafeRawPointer(packet)) + MIDIEventPacket.start + total * unit <= size }
  if some, current.pointee.timeStamp == time, old + count <= 64 { guard fits(current, old + count) else { return full }; memcpy(current.contents + old, values, count * unit); current.pointee.wordCount = UInt32(old + count); return current }
  let packet = some ? MIDIEventPacketNext(current) : UnsafePointer(list).first; guard count <= 64, fits(packet, count) else { return full }
  packet.pointee.low = UInt32(truncatingIfNeeded: time); packet.pointee.high = UInt32(time >> 32); packet.pointee.wordCount = UInt32(count); memcpy(packet.contents, values, count * unit); list.pointee.numPackets += 1; return packet
}
