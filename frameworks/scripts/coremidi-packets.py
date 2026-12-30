# Writes Sources/CoreMIDI/Packets.swift. Run it in frameworks/
b256=', '.join(['UInt8']*256); w64=', '.join(['UInt32']*64)
z=lambda n:', '.join(['0']*n)
def kind(P, unit, fieldcount, words, tup, n, Coll, Seq, seqname, collname, maxname, hdr, List, listhdr, extra):
    B=unit
    return f'''
public struct {P}: @unchecked Sendable {{
  var low: UInt32 = 0, high: UInt32 = 0
  public var {hdr[0]}: {hdr[1]} = 0
  public var {words}: ({tup}) = ({z(n)})
  public var timeStamp: MIDITimeStamp {{ get {{ UInt64(high) << 32 | UInt64(low) }} set {{ low = UInt32(truncatingIfNeeded: newValue); high = UInt32(newValue >> 32) }} }}
  public init() {{}}
  public init(timeStamp: MIDITimeStamp, {hdr[0]}: {hdr[1]}, {words}: ({tup})) {{ self.{hdr[0]} = {hdr[0]}; self.{words} = {words}; self.timeStamp = timeStamp }}
  static let start = MemoryLayout<{P}>.offset(of: \\.{words})!

  /// The part of a packet that is in use
  public struct {Coll}: RandomAccessCollection, @unchecked Sendable {{
    public typealias Element = {B}; public typealias Index = Int
    let base: UnsafePointer<{B}>; public let count: Int
    public init(_ packet: UnsafePointer<{P}>) {{ base = packet.contents; count = Int(packet.pointee.{hdr[0]}) }}
    public init?(_ packet: UnsafePointer<{P}>?) {{ guard let packet else {{ return nil }}; self.init(packet) }}
    public var startIndex: Int {{ 0 }}
    public var endIndex: Int {{ count }}
    public subscript(position: Int) -> {B} {{ precondition(position >= 0 && position < count, "Index out of range"); return base[position] }}
    public func withContiguousStorageIfAvailable<R>(_ body: (UnsafeBufferPointer<{B}>) throws -> R) rethrows -> R? {{ try body(UnsafeBufferPointer(start: base, count: count)) }}
  }}
  public struct {Seq}: Sequence, IteratorProtocol, @unchecked Sendable {{
    let all: {Coll}; var at = 0
    public var count: Int {{ all.count - at }}
    public mutating func next() -> {B}? {{ guard at < all.count else {{ return nil }}; defer {{ at += 1 }}; return all[at] }}
  }}
  open class Builder: @unchecked Sendable {{
    let packet: UnsafeMutablePointer<{P}>, raw: UnsafeMutableRawPointer; public let capacity: Int
    public init({maxname}: Int) {{ capacity = {maxname}; let size = Swift.max(MemoryLayout<{P}>.stride, {P}.start + capacity * MemoryLayout<{B}>.stride); raw = .allocate(byteCount: size, alignment: 8); raw.initializeMemory(as: UInt8.self, repeating: 0, count: size); packet = raw.assumingMemoryBound(to: {P}.self) }}
    deinit {{ raw.deallocate() }}
    open var count: Int {{ Int(packet.pointee.{hdr[0]}) }}
    open var timeStamp: Int {{ get {{ Int(packet.pointee.timeStamp) }} set {{ packet.pointee.timeStamp = MIDITimeStamp(newValue) }} }}
    open func append(_ values: {B}...) {{ append(contentsOf: values) }}
    open func append<S: Sequence>(contentsOf values: S) where S.Element == {B} {{ for value in values {{ precondition(count < capacity, "The packet is full"); packet.contents[count] = value; packet.pointee.{hdr[0]} += 1 }} }}
    @discardableResult open func withUnsafePointer<Result>(_ body: (UnsafePointer<{P}>) throws -> Result) rethrows -> Result {{ try body(packet) }}
    @discardableResult open func withUnsafeMutable{P}Pointer<Result>(_ body: (inout UnsafeMutable{P}Pointer) throws -> Result) rethrows -> Result {{ var one = UnsafeMutable{P}Pointer(packet); return try body(&one) }}
  }}
}}
public struct UnsafeMutable{P}Pointer: RandomAccessCollection, MutableCollection, @unchecked Sendable {{
  public typealias Element = {B}; public typealias Index = Int
  public let unsafeMutablePointer: UnsafeMutablePointer<{P}>
  public init(_ packet: UnsafeMutablePointer<{P}>) {{ unsafeMutablePointer = packet }}
  public init?(_ packet: UnsafeMutablePointer<{P}>?) {{ guard let packet else {{ return nil }}; unsafeMutablePointer = packet }}
  public var count: Int {{ get {{ Int(unsafeMutablePointer.pointee.{hdr[0]}) }} nonmutating set {{ unsafeMutablePointer.pointee.{hdr[0]} = {hdr[1]}(newValue) }} }}
  public var timeStamp: Int {{ get {{ Int(unsafeMutablePointer.pointee.timeStamp) }} nonmutating set {{ unsafeMutablePointer.pointee.timeStamp = MIDITimeStamp(newValue) }} }}
  public var startIndex: Int {{ 0 }}
  public var endIndex: Int {{ count }}
  public subscript(position: Int) -> {B} {{ get {{ unsafeMutablePointer.contents[position] }} nonmutating set {{ unsafeMutablePointer.contents[position] = newValue }} }}
}}
extension UnsafeMutablePointer where Pointee == {P} {{
  var contents: UnsafeMutablePointer<{B}> {{ (UnsafeMutableRawPointer(self) + {P}.start).assumingMemoryBound(to: {B}.self) }}
  public func {seqname}() -> {P}.{Seq} {{ UnsafePointer(self).{seqname}() }}
  public func {collname}() -> {P}.{Coll} {{ UnsafePointer(self).{collname}() }}
}}
extension UnsafePointer where Pointee == {P} {{
  var contents: UnsafePointer<{B}> {{ (UnsafeRawPointer(self) + {P}.start).assumingMemoryBound(to: {B}.self) }}
  public func {seqname}() -> {P}.{Seq} {{ .init(all: .init(self)) }}
  public func {collname}() -> {P}.{Coll} {{ .init(self) }}
}}
/// The next packet starts right after the used part, on a multiple of 4 as on Apple's ARM devices
public func {P}Next(_ packet: UnsafePointer<{P}>) -> UnsafeMutablePointer<{P}> {{ UnsafeMutableRawPointer(mutating: UnsafeRawPointer(packet) + ({P}.start + Int(packet.pointee.{hdr[0]}) * MemoryLayout<{B}>.stride + 3) & ~3).assumingMemoryBound(to: {P}.self) }}

public struct {List}: @unchecked Sendable {{
{listhdr}
  static let start = MemoryLayout<{List}>.offset(of: \\.packet)!
  public static func sizeInBytes(pktList: UnsafePointer<{List}>) -> Int {{ var at = pktList.first; for _ in 0..<pktList.pointee.numPackets {{ at = {P}Next(at) }}; return UnsafeRawPointer(pktList).distance(to: at) }}
  public struct UnsafeSequence: Sequence, IteratorProtocol, @unchecked Sendable {{
    var next_: UnsafeMutablePointer<{P}>; public private(set) var count: Int
    public mutating func next() -> UnsafePointer<{P}>? {{ guard count > 0 else {{ return nil }}; defer {{ count -= 1; next_ = {P}Next(next_) }}; return UnsafePointer(next_) }}
  }}
  open class Builder: @unchecked Sendable {{
    let raw: UnsafeMutableRawPointer; var list: UnsafeMutable{List}Pointer
{extra[0]}
    deinit {{ raw.deallocate() }}
    open var count: Int {{ list.count }}
    open func clear() {{ list.clear() }}
    @discardableResult open func append(timestamp: MIDITimeStamp, {extra[1]}: [{B}]) -> UnsafePointer<{P}>? {{ list.append(timestamp: timestamp, {extra[1]}: {extra[1]}) }}
    @discardableResult open func withUnsafePointer<Result>(_ body: (UnsafePointer<{List}>) throws -> Result) rethrows -> Result {{ try body(list.unsafeMutablePointer) }}
    @discardableResult open func withUnsafeMutable{List}Pointer<Result>(_ body: (inout UnsafeMutable{List}Pointer) throws -> Result) rethrows -> Result {{ try body(&list) }}
  }}
}}
extension UnsafePointer where Pointee == {List} {{
  var first: UnsafeMutablePointer<{P}> {{ UnsafeMutableRawPointer(mutating: UnsafeRawPointer(self) + {List}.start).assumingMemoryBound(to: {P}.self) }}
  public func unsafeSequence() -> {List}.UnsafeSequence {{ .init(next_: first, count: Int(pointee.numPackets)) }}
}}
extension UnsafeMutablePointer where Pointee == {List} {{ public func unsafeSequence() -> {List}.UnsafeSequence {{ UnsafePointer(self).unsafeSequence() }} }}
public struct UnsafeMutable{List}Pointer: Sequence, @unchecked Sendable {{
  public let unsafeMutablePointer: UnsafeMutablePointer<{List}>; public private(set) var lastPacket: UnsafeMutablePointer<{P}>?; let room: Int
{extra[2]}
  public var count: Int {{ Int(unsafeMutablePointer.pointee.numPackets) }}
  public var listSizeInBytes: Int {{ {List}.sizeInBytes(pktList: unsafeMutablePointer) }}
  public func makeIterator() -> {List}.UnsafeSequence {{ unsafeMutablePointer.unsafeSequence() }}
  public mutating func clear() {{ unsafeMutablePointer.pointee.numPackets = 0; lastPacket = nil }}
  @discardableResult public mutating func append(timestamp: MIDITimeStamp, {extra[1]}: [{B}]) -> UnsafePointer<{P}>? {{
    let made: UnsafeMutablePointer<{P}>? = {List}Add(unsafeMutablePointer, room, lastPacket ?? UnsafePointer(unsafeMutablePointer).first, timestamp, {extra[1]}.count, {extra[1]}); guard let made else {{ return nil }}; lastPacket = made; return UnsafePointer(made)
  }}
}}
/// Adds to the current packet when the time is the same{extra[4]}, else starts another. Gives nil when the list is full.
public func {List}Add(_ list: UnsafeMutablePointer<{List}>, _ size: Int, _ current: UnsafeMutablePointer<{P}>, _ time: MIDITimeStamp, _ count: Int, _ values: UnsafePointer<{B}>) -> UnsafeMutablePointer<{P}> {{
  let unit = MemoryLayout<{B}>.stride, some = list.pointee.numPackets > 0, old = Int(some ? current.pointee.{hdr[0]} : 0), full = unsafeBitCast(0, to: UnsafeMutablePointer<{P}>.self)
  func fits(_ packet: UnsafeMutablePointer<{P}>, _ total: Int) -> Bool {{ UnsafeRawPointer(list).distance(to: UnsafeRawPointer(packet)) + {P}.start + total * unit <= size }}
  if some, current.pointee.timeStamp == time, {extra[3]} {{ guard fits(current, old + count) else {{ return full }}; memcpy(current.contents + old, values, count * unit); current.pointee.{hdr[0]} = {hdr[1]}(old + count); return current }}
  let packet = some ? {P}Next(current) : UnsafePointer(list).first; guard count <= {extra[5]}, fits(packet, count) else {{ return full }}
  packet.pointee.low = UInt32(truncatingIfNeeded: time); packet.pointee.high = UInt32(time >> 32); packet.pointee.{hdr[0]} = {hdr[1]}(count); memcpy(packet.contents, values, count * unit); list.pointee.numPackets += 1; return packet
}}
'''
head='''// Made by scripts/coremidi-packets.py: packets of bytes (MIDI 1.0) and of 32-bit words (universal MIDI packets) work the same way.
// The layouts are those of Apple's C structures, which pack a 64-bit time on a multiple of 4.
import Foundation
'''
a=kind('MIDIPacket','UInt8',0,'data',b256,256,'ByteCollection','ByteSequence','sequence','bytes','maximumNumberMIDIBytes',('length','UInt16'),'MIDIPacketList','''  public var numPackets: UInt32 = 0
  public var packet = MIDIPacket()
  public init() {}
  public init(numPackets: UInt32, packet: MIDIPacket) { self.numPackets = numPackets; self.packet = packet }''',
('''    public init(byteSize: Int) { let size = Swift.max(byteSize, MemoryLayout<MIDIPacketList>.stride); raw = .allocate(byteCount: size, alignment: 8); raw.initializeMemory(as: UInt8.self, repeating: 0, count: size); list = UnsafeMutableMIDIPacketListPointer(raw.assumingMemoryBound(to: MIDIPacketList.self), byteSize: byteSize) }''','data',
'''  public init(_ list: UnsafeMutablePointer<MIDIPacketList>, byteSize: Int) { unsafeMutablePointer = list; room = byteSize; list.pointee.numPackets = 0 }
  public init?(_ list: UnsafeMutablePointer<MIDIPacketList>?, byteSize: Int) { guard let list else { return nil }; self.init(list, byteSize: byteSize) }''',
'current.contents[0] != 0xF0, count > 0, values[0] != 0xF0, values[0] >= 0x80',' and neither is system exclusive','65535'))
b=kind('MIDIEventPacket','UInt32',0,'words',w64,64,'WordCollection','WordSequence','sequence','words','maximumNumberMIDIWords',('wordCount','UInt32'),'MIDIEventList','''  var kind: Int32 = 1
  public var numPackets: UInt32 = 0
  public var packet = MIDIEventPacket()
  public var `protocol`: MIDIProtocolID { get { MIDIProtocolID(rawValue: kind) ?? ._1_0 } set { kind = newValue.rawValue } }
  public init() {}
  public init(protocol: MIDIProtocolID, numPackets: UInt32, packet: MIDIEventPacket) { self.numPackets = numPackets; self.packet = packet; self.protocol = `protocol` }''',
('''    public init(inProtocol: MIDIProtocolID, wordSize: Int) { let size = Swift.max(wordSize * 4, MemoryLayout<MIDIEventList>.stride); raw = .allocate(byteCount: size, alignment: 8); raw.initializeMemory(as: UInt8.self, repeating: 0, count: size); list = UnsafeMutableMIDIEventListPointer(raw.assumingMemoryBound(to: MIDIEventList.self), wordSize: wordSize, inProtocol: inProtocol) }''','words',
'''  public init(_ list: UnsafeMutablePointer<MIDIEventList>, wordSize: Int, inProtocol: MIDIProtocolID) { unsafeMutablePointer = list; room = wordSize * 4; list.pointee.numPackets = 0; list.pointee.protocol = inProtocol }
  public init?(_ list: UnsafeMutablePointer<MIDIEventList>?, wordSize: Int) { guard let list else { return nil }; self.init(list, wordSize: wordSize, inProtocol: list.pointee.protocol) }
  public var midiProtocol: MIDIProtocolID { unsafeMutablePointer.pointee.protocol }''',
'old + count <= 64','','64'))
a+='''public func MIDIPacketListInit(_ list: UnsafeMutablePointer<MIDIPacketList>) -> UnsafeMutablePointer<MIDIPacket> { list.pointee.numPackets = 0; return UnsafePointer(list).first }
public func MIDIEventListInit(_ list: UnsafeMutablePointer<MIDIEventList>, _ kind: MIDIProtocolID) -> UnsafeMutablePointer<MIDIEventPacket> { list.pointee.kind = kind.rawValue; list.pointee.numPackets = 0; return UnsafePointer(list).first }
'''
open('Sources/CoreMIDI/Packets.swift','w').write(head+a+b)
