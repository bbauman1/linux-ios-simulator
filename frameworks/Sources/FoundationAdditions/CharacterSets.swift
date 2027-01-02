#if !SIM_OBJC_RUNTIME
import Foundation

// Linux Foundation loses characters beyond U+FFFF, such as emoji, when sets of characters are combined, gets some inverted sets
// wrong, and stops the program for others (Swift 6.3). NSMutableCharacterSet can't be changed at all when it was made by an
// initializer. So the arithmetic is done here, on bits. These functions have the names of Foundation's own and are found before them.

/// One bit for each character, 65,536 to a plane
struct CharacterBits {
  static let words = 1024
  var planes: [[UInt64]?] = Array(repeating: nil, count: 17)

  init() {}
  // Reading the bits of a built-in set takes milliseconds, so the ones that Foundation made and that were used last are kept.
  private nonisolated(unsafe) static var known: [ObjectIdentifier: (set: AnyObject, bits: CharacterBits)] = [:], order: [ObjectIdentifier] = []
  private static let lock = NSLock()

  init(_ set: CharacterSet) {
    let object = unsafeBitCast(set, to: NSCharacterSet.self)
    if let bits = Self(stored: object) { self = bits; return }
    let key = ObjectIdentifier(object)
    if let bits = Self.lock.withLock({ Self.known[key]?.bits }) { self = bits; return }
    self.init(data: object.bitmapRepresentation)
    Self.lock.withLock {
      if Self.known.updateValue((object, self), forKey: key) == nil { Self.order.append(key) }
      if Self.order.count > 32 { Self.known[Self.order.removeFirst()] = nil }
    }
  }
  /// From the object itself, if it has bits as those made here do
  init?(stored object: NSCharacterSet) {
    func plane(_ o: UnsafePointer<StoredCharacters>) -> [UInt64]?? {
      guard o.pointee.flags & 8 == 0 else { return nil }
      guard let bits = o.pointee.contents.0 else { return (3...4).contains(o.pointee.kind) ? .some(nil) : nil }
      if o.pointee.kind == 3 { return Array(UnsafeBufferPointer(start: UnsafePointer<UInt64>(OpaquePointer(bits)), count: Self.words)) }
      guard o.pointee.kind == 4 else { return nil }
      // 256 pages of 32 bytes: a byte each that says empty, full or other, then the other pages
      let head = UnsafePointer<UInt8>(OpaquePointer(bits)); var body = UnsafeRawPointer(head + 256)
      var all = [UInt64](repeating: 0, count: Self.words)
      for page in 0..<256 where head[page] != 0 {
        for w in 0..<4 { all[page * 4 + w] = head[page] == 255 ? .max : body.loadUnaligned(fromByteOffset: w * 8, as: UInt64.self) }
        if head[page] != 255 { body += 32 }
      }
      return all
    }
    self.init()
    let found = withExtendedLifetime(object) { () -> Bool in
      let o = StoredCharacters.of(object)
      guard let first = plane(o) else { return false }
      planes[0] = first
      guard let more = o.pointee.annex else { return true }
      guard more.pointee.isInverted == 0 else { return false }
      for i in 1..<17 where more.pointee.valid >> UInt32(i) & 1 == 1 {
        guard i <= Int(more.pointee.count), let p = more.pointee.planes?[i - 1], let bits = plane(p) else { return false }
        planes[i] = bits
      }
      return true
    }
    if !found { return nil }
  }
  init(data: Data) {
    data.withUnsafeBytes { bytes in
      func plane(_ at: Int) -> [UInt64]? {
        guard at < bytes.count else { return nil }
        var all = [UInt64](repeating: 0, count: Self.words)
        all.withUnsafeMutableBytes { $0.copyMemory(from: UnsafeRawBufferPointer(rebasing: bytes[at..<min(at + 8192, bytes.count)])) }
        return all
      }
      planes[0] = plane(0)
      // Each further plane has its number in front.
      var at = 8192
      while at + 1 < bytes.count { let n = Int(bytes[at]); if 1..<17 ~= n { planes[n] = plane(at + 1) }; at += 8193 }
    }
  }
  init(_ range: ClosedRange<UInt32>) { self.init(); set(range, true) }
  init(_ text: String) { self.init(); for c in text.unicodeScalars { set(c.value, true) } }
  init(_ scalar: Unicode.Scalar) { self.init(); set(scalar.value, true) }

  func contains(_ c: UInt32) -> Bool { c < 0x110000 && (planes[Int(c >> 16)].map { $0[Int(c & 0xffff) >> 6] >> UInt64(c & 63) & 1 == 1 } ?? false) }
  mutating func set(_ c: UInt32, _ on: Bool) { set(c...c, on) }
  mutating func set(_ range: ClosedRange<UInt32>, _ on: Bool) {
    let last = min(range.upperBound, 0x10ffff)
    guard range.lowerBound <= last else { return }
    for plane in Int(range.lowerBound >> 16)...Int(last >> 16) {
      guard var all = planes[plane] ?? (on ? Array(repeating: 0, count: Self.words) : nil) else { continue }
      planes[plane] = nil  // so that the array isn't copied
      let from = max(Int(range.lowerBound) - plane << 16, 0), to = min(Int(last) - plane << 16, 0xffff)
      for word in (from >> 6)...(to >> 6) {
        let low = word == from >> 6 ? UInt64.max << UInt64(from & 63) : .max, high = word == to >> 6 ? UInt64.max >> UInt64(63 - to & 63) : .max
        if on { all[word] |= low & high } else { all[word] &= ~(low & high) }
      }
      planes[plane] = all
    }
  }
  mutating func combine(_ other: CharacterBits, _ rule: (UInt64, UInt64) -> UInt64) {
    for i in 0..<17 where planes[i] != nil || other.planes[i] != nil {
      var out = [UInt64](repeating: 0, count: Self.words)
      let a = planes[i], b = other.planes[i]
      for w in 0..<Self.words { out[w] = rule(a?[w] ?? 0, b?[w] ?? 0) }
      planes[i] = out
    }
  }
  mutating func invert() { for i in 0..<17 { planes[i] = planes[i]?.map { ~$0 } ?? Array(repeating: .max, count: Self.words) } }

  var set: CharacterSet { unsafeBitCast(object, to: CharacterSet.self) }
  var object: NSCharacterSet { Unmanaged<NSCharacterSet>.fromOpaque(makeCharacters(nil, data as NSData)).takeRetainedValue() }
  /// As bitmapRepresentation has it
  var data: Data {
    var data = Data(capacity: 8193 * (1 + planes.dropFirst().count { $0 != nil }))
    func add(_ plane: [UInt64]) { plane.withUnsafeBytes { data.append(contentsOf: $0) } }
    add(planes[0] ?? Array(repeating: 0, count: Self.words))
    for i in 1..<17 { if let p = planes[i], p.contains(where: { $0 != 0 }) { data.append(UInt8(i)); add(p) } }
    return data
  }
}

private func bounds(_ r: Range<Unicode.Scalar>) -> ClosedRange<UInt32>? { r.isEmpty ? nil : r.lowerBound.value...(r.upperBound.value - 1) }

extension CharacterSet {
  private mutating func change(_ work: (inout CharacterBits) -> Void) { var bits = CharacterBits(self); work(&bits); self = bits.set }
  private func changed(_ work: (inout CharacterBits) -> Void) -> CharacterSet { var c = self; c.change(work); return c }

  @_silgen_name("$s10Foundation12CharacterSetV12charactersInACSS_tcfC") public init(_simIn text: String) { self = CharacterBits(text).set }
  @_silgen_name("$s10Foundation12CharacterSetV20bitmapRepresentationAC0A10Essentials4DataV_tcfC") public init(_simBits data: Data) { self = CharacterBits(data: data).set }
  @_silgen_name("$s10Foundation12CharacterSetV9formUnionyyACF") public mutating func _simFormUnion(_ other: CharacterSet) { change { $0.combine(CharacterBits(other), |) } }
  @_silgen_name("$s10Foundation12CharacterSetV5unionyA2CF") public func _simUnion(_ other: CharacterSet) -> CharacterSet { changed { $0.combine(CharacterBits(other), |) } }
  @_silgen_name("$s10Foundation12CharacterSetV16formIntersectionyyACF") public mutating func _simFormIntersection(_ other: CharacterSet) { change { $0.combine(CharacterBits(other), &) } }
  @_silgen_name("$s10Foundation12CharacterSetV12intersectionyA2CF") public func _simIntersection(_ other: CharacterSet) -> CharacterSet { changed { $0.combine(CharacterBits(other), &) } }
  @_silgen_name("$s10Foundation12CharacterSetV8subtractyyACF") public mutating func _simSubtract(_ other: CharacterSet) { change { $0.combine(CharacterBits(other)) { $0 & ~$1 } } }
  @_silgen_name("$s10Foundation12CharacterSetV11subtractingyA2CF") public func _simSubtracting(_ other: CharacterSet) -> CharacterSet { changed { $0.combine(CharacterBits(other)) { $0 & ~$1 } } }
  @_silgen_name("$s10Foundation12CharacterSetV23formSymmetricDifferenceyyACF") public mutating func _simFormDifference(_ other: CharacterSet) { change { $0.combine(CharacterBits(other), ^) } }
  @_silgen_name("$s10Foundation12CharacterSetV19symmetricDifferenceyA2CF") public func _simDifference(_ other: CharacterSet) -> CharacterSet { changed { $0.combine(CharacterBits(other), ^) } }
  @_silgen_name("$s10Foundation12CharacterSetV6invertyyF") public mutating func _simInvert() { change { $0.invert() } }
  @_silgen_name("$s10Foundation12CharacterSetV8invertedACvg") public func _simInverted() -> CharacterSet { changed { $0.invert() } }
  @_silgen_name("$s10Foundation12CharacterSetV6insert12charactersInySS_tF") public mutating func _simInsert(_ text: String) { change { for c in text.unicodeScalars { $0.set(c.value, true) } } }
  @_silgen_name("$s10Foundation12CharacterSetV6insert12charactersInySNys7UnicodeO6ScalarVG_tF") public mutating func _simInsert(_ range: ClosedRange<Unicode.Scalar>) { change { $0.set(range.lowerBound.value...range.upperBound.value, true) } }
  @_silgen_name("$s10Foundation12CharacterSetV6insert12charactersInySnys7UnicodeO6ScalarVG_tF") public mutating func _simInsert(_ range: Range<Unicode.Scalar>) { change { if let r = bounds(range) { $0.set(r, true) } } }
  @_silgen_name("$s10Foundation12CharacterSetV6remove12charactersInySS_tF") public mutating func _simRemove(_ text: String) { change { for c in text.unicodeScalars { $0.set(c.value, false) } } }
  @_silgen_name("$s10Foundation12CharacterSetV6remove12charactersInySNys7UnicodeO6ScalarVG_tF") public mutating func _simRemove(_ range: ClosedRange<Unicode.Scalar>) { change { $0.set(range.lowerBound.value...range.upperBound.value, false) } }
  @_silgen_name("$s10Foundation12CharacterSetV6remove12charactersInySnys7UnicodeO6ScalarVG_tF") public mutating func _simRemove(_ range: Range<Unicode.Scalar>) { change { if let r = bounds(range) { $0.set(r, false) } } }
  @discardableResult @_silgen_name("$s10Foundation12CharacterSetV6insertySb8inserted_s7UnicodeO6ScalarV17memberAfterInserttAIF")
  public mutating func _simInsert(_ c: Unicode.Scalar) -> (inserted: Bool, memberAfterInsert: Unicode.Scalar) {
    if contains(c) { return (false, c) }
    change { $0.set(c.value, true) }
    return (true, c)
  }
  @discardableResult @_silgen_name("$s10Foundation12CharacterSetV6removeys7UnicodeO6ScalarVSgAHF")
  public mutating func _simRemove(_ c: Unicode.Scalar) -> Unicode.Scalar? {
    guard contains(c) else { return nil }
    change { $0.set(c.value, false) }
    return c
  }
  @discardableResult @_silgen_name("$s10Foundation12CharacterSetV6update4withs7UnicodeO6ScalarVSgAI_tF")
  public mutating func _simUpdate(_ c: Unicode.Scalar) -> Unicode.Scalar? { _simInsert(c).inserted ? nil : c }
  @_silgen_name("$s10Foundation12CharacterSetV10isSuperset2ofSbAC_tF") public func _simIsSuperset(_ other: CharacterSet) -> Bool { var rest = CharacterBits(other); rest.combine(CharacterBits(self)) { $0 & ~$1 }; return rest.isEmpty }
  @_silgen_name("$s10Foundation12CharacterSetV2eeoiySbAC_ACtFZ") public static func _simIsEqual(_ a: CharacterSet, _ b: CharacterSet) -> Bool { var d = CharacterBits(a); d.combine(CharacterBits(b), ^); return d.isEmpty }
}
extension CharacterBits { var isEmpty: Bool { planes.allSatisfy { $0?.allSatisfy { $0 == 0 } ?? true } } }

/// Core Foundation's record of a set, which is the object itself
struct StoredCharacters {
  struct Annex { var planes: UnsafeMutablePointer<UnsafePointer<StoredCharacters>?>?; var valid: UInt32; var count: UInt8, isInverted: UInt8 }
  var isa: Int, references: Int
  /// Bit 0: can be changed, 2: has a hash, 3: inverted, 4 to 6: the kind (0 built in, 1 range, 2 string, 3 bits, 4 packed bits)
  var flags: UInt64
  var hash: Int, contents: (UnsafeRawPointer?, Int), annex: UnsafeMutablePointer<Annex>?
  var kind: UInt64 { flags >> 4 & 7 }
  static func of(_ object: NSCharacterSet) -> UnsafeMutablePointer<StoredCharacters> { UnsafeMutablePointer(OpaquePointer(Unmanaged.passUnretained(object).toOpaque())) }
}
@_silgen_name("CFCharacterSetCreateWithBitmapRepresentation") private func makeCharacters(_ allocator: UnsafeRawPointer?, _ data: NSData) -> UnsafeRawPointer
@_silgen_name("CFCharacterSetCreateMutable") private func makeChangeable(_ allocator: UnsafeRawPointer?) -> UnsafeRawPointer
private func range(_ r: NSRange) -> ClosedRange<UInt32>? { r.length > 0 && r.location >= 0 && r.location < 0x110000 ? UInt32(r.location)...UInt32(min(r.location + r.length - 1, 0x10ffff)) : nil }

// Subclasses of NSCharacterSet can't be made outside of Foundation, because its module leaves out one of the methods. So these work on
// Foundation's own objects. MethodFixes.swift puts them into the classes' tables of methods.
extension NSCharacterSet {
  @_silgen_name("tapsim_characters_copy") public func _simMutableCopy() -> Any { NSMutableCharacterSet.made(CharacterBits(self as CharacterSet)) }
  @_silgen_name("tapsim_characters_inverted") public func _simInverted() -> CharacterSet { var b = bits; b.invert(); return b.set }
  @_silgen_name("tapsim_characters_superset") public func _simIsSuperset(_ other: CharacterSet) -> Bool { var rest = CharacterBits(other); rest.combine(bits) { $0 & ~$1 }; return rest.isEmpty }
  fileprivate var bits: CharacterBits { CharacterBits(stored: self) ?? (StoredCharacters.of(self).pointee.flags & 1 == 1 ? CharacterBits(data: bitmapRepresentation) : CharacterBits(unsafeBitCast(self, to: CharacterSet.self))) }
  /// Gives the object what a new one has. That one then gives back the memory of what was here.
  fileprivate func hold(_ bits: CharacterBits, changeable: Bool) {
    let new = bits.object
    withExtendedLifetime((self, new)) {
      let a = StoredCharacters.of(self), b = StoredCharacters.of(new)
      swap(&a.pointee.contents, &b.pointee.contents); swap(&a.pointee.annex, &b.pointee.annex)
      let flags = a.pointee.flags
      a.pointee.flags = flags & ~0x7f | b.pointee.flags & 0x78 | (changeable ? 1 : 0)
      b.pointee.flags = b.pointee.flags & ~0x7f | flags & 0x78 | 1
      a.pointee.hash = 0; b.pointee.hash = 0
    }
  }
  // The parts of initializers that fill the object, which has nothing in it yet
  private __consuming func filled(_ bits: CharacterBits) -> NSCharacterSet {
    let new = bits.object
    withExtendedLifetime((self, new)) {
      let a = StoredCharacters.of(self), b = StoredCharacters.of(new)
      (a.pointee.flags, a.pointee.hash, a.pointee.contents, a.pointee.annex) = (b.pointee.flags & ~0x7f | 0x31, 0, (nil, 0), nil)
    }
    hold(bits, changeable: self is NSMutableCharacterSet)
    return self
  }
  @_silgen_name("$s10Foundation14NSCharacterSetC20bitmapRepresentationAC0A10Essentials4DataV_tcfc") public __consuming func _simFill(_ data: __owned Data) -> NSCharacterSet { filled(CharacterBits(data: data)) }
  @_silgen_name("$s10Foundation14NSCharacterSetCACycfc") public __consuming func _simFill() -> NSCharacterSet { filled(CharacterBits()) }
  @_silgen_name("$s10Foundation14NSCharacterSetC12charactersInACSS_tcfc") public __consuming func _simFill(_ text: __owned String) -> NSCharacterSet { filled(CharacterBits(text)) }
  @_silgen_name("$s10Foundation14NSCharacterSetC5rangeAcA8_NSRangeV_tcfc") public __consuming func _simFill(_ r: NSRange) -> NSCharacterSet { filled(range(r).map { CharacterBits($0) } ?? CharacterBits()) }
}
extension NSMutableCharacterSet {
  fileprivate static func made(_ bits: CharacterBits) -> NSMutableCharacterSet {
    let new = Unmanaged<NSMutableCharacterSet>.fromOpaque(makeChangeable(nil)).takeRetainedValue()
    new.hold(bits, changeable: true)
    return new
  }
  private func change(_ work: (inout CharacterBits) -> Void) { var b = bits; work(&b); hold(b, changeable: true) }
  @_silgen_name("tapsim_characters_add_range") public func _simAdd(_ r: NSRange) { if let r = range(r) { change { $0.set(r, true) } } }
  @_silgen_name("tapsim_characters_remove_range") public func _simRemove(_ r: NSRange) { if let r = range(r) { change { $0.set(r, false) } } }
  @_silgen_name("tapsim_characters_add") public func _simAdd(_ text: String) { change { for c in text.unicodeScalars { $0.set(c.value, true) } } }
  @_silgen_name("tapsim_characters_remove") public func _simRemove(_ text: String) { change { for c in text.unicodeScalars { $0.set(c.value, false) } } }
  @_silgen_name("tapsim_characters_union") public func _simUnion(_ other: CharacterSet) { change { $0.combine(CharacterBits(other), |) } }
  @_silgen_name("tapsim_characters_intersection") public func _simIntersection(_ other: CharacterSet) { change { $0.combine(CharacterBits(other), &) } }
  @_silgen_name("tapsim_characters_invert") public func _simInvert() { change { $0.invert() } }
  // Calls of the class's initializers, by their names
  @_silgen_name("$s10Foundation21NSMutableCharacterSetCACycfC") public class func _simMake() -> NSMutableCharacterSet { made(CharacterBits()) }
  @_silgen_name("$s10Foundation21NSMutableCharacterSetC12charactersInACSS_tcfC") public class func _simMake(_ text: __owned String) -> NSMutableCharacterSet { made(CharacterBits(text)) }
  @_silgen_name("$s10Foundation21NSMutableCharacterSetC5rangeAcA8_NSRangeV_tcfC") public class func _simMake(_ r: NSRange) -> NSMutableCharacterSet { made(range(r).map { CharacterBits($0) } ?? CharacterBits()) }
  @_silgen_name("$s10Foundation21NSMutableCharacterSetC20bitmapRepresentationAC0A10Essentials4DataV_tcfC") public class func _simMake(_ data: __owned Data) -> NSMutableCharacterSet { made(CharacterBits(data: data)) }
}

/// The class of Foundation's own sets overrides all methods, so each is found by where NSMutableCharacterSet has the one that it overrides.
func fixCharacterMethods(_ replace: (_ place: UnsafeMutableRawPointer, _ new: UnsafeMutableRawPointer) -> Void) {
  let names = ["14NSCharacterSetC11mutableCopyypyF": "copy", "14NSCharacterSetC8invertedAA09CharacterC0Vvg": "inverted", "14NSCharacterSetC10isSuperset2ofSbAA09CharacterC0V_tF": "superset",
               "21NSMutableCharacterSetC13addCharacters2inyAA8_NSRangeV_tF": "add_range", "21NSMutableCharacterSetC16removeCharacters2inyAA8_NSRangeV_tF": "remove_range",
               "21NSMutableCharacterSetC13addCharacters2inySS_tF": "add", "21NSMutableCharacterSetC16removeCharacters2inySS_tF": "remove",
               "21NSMutableCharacterSetC9formUnion4withyAA0cD0V_tF": "union", "21NSMutableCharacterSetC16formIntersection4withyAA0cD0V_tF": "intersection", "21NSMutableCharacterSetC6invertyyF": "invert"]
  let model = unsafeBitCast(NSMutableCharacterSet.self as AnyClass, to: UnsafeMutableRawPointer.self), plain = unsafeBitCast(NSCharacterSet.self as AnyClass, to: UnsafeMutableRawPointer.self)
  let own = unsafeBitCast(type(of: CharacterSet.letters as NSCharacterSet) as AnyClass, to: UnsafeMutableRawPointer.self)
  let size = Int(model.load(fromByteOffset: 32, as: UInt32.self)) - Int(model.load(fromByteOffset: 36, as: UInt32.self)), plainSize = Int(plain.load(fromByteOffset: 32, as: UInt32.self)) - Int(plain.load(fromByteOffset: 36, as: UInt32.self))
  guard size > 0, size < 1 << 16 else { return }
  for (old, new) in names {
    guard let old = dlsym(nil, "$s10Foundation" + old), let new = dlsym(nil, "tapsim_characters_" + new) else { continue }
    for offset in stride(from: 40, to: size, by: 8) where model.load(fromByteOffset: offset, as: UnsafeMutableRawPointer?.self) == old {
      replace(model + offset, new); replace(own + offset, new)
      if offset < plainSize, plain.load(fromByteOffset: offset, as: UnsafeMutableRawPointer?.self) == old { replace(plain + offset, new) }
    }
  }
}

// Foundation looks at halves of characters beyond U+FFFF here, which are in no set.
extension StringProtocol {
  @_silgen_name("$sSy10FoundationE18trimmingCharacters2inSSAA12CharacterSetV_tF") public func _simTrimming(_ set: CharacterSet) -> String {
    var all = unicodeScalars[...]
    while let c = all.first, set.contains(c) { all = all.dropFirst() }
    while let c = all.last, set.contains(c) { all = all.dropLast() }
    return String(String.UnicodeScalarView(all))
  }
}
#endif
