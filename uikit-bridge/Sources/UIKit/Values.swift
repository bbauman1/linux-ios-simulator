import CoreText
import SimObjC
// Values that exist on both sides: Swift's Foundation has its own strings, dates and so on, and GNUstep's classes hold the
// Objective-C ones, so they are copied when they cross. Everything returned here is autoreleased.

func _string(_ p: _P) -> String {
    var n = 0
    let c = so_string_utf8(p, &n)
    defer { free(c) }
    return String(decoding: UnsafeRawBufferPointer(start: c, count: n), as: UTF8.self)
}
func _ns(_ s: String) -> _P { var s = s; return s.withUTF8 { b in b.withMemoryRebound(to: CChar.self) { so_string($0.baseAddress ?? UnsafePointer(bitPattern: 1)!, b.count) } } }

func _opt<A, B>(_ a: A?, _ f: (A) -> B) -> B? { a.map(f) }

/// `f` gets a pointer that isn't nil; its type allows nil so that the generated code is the same everywhere.
func _optFrom<B>(_ p: _P?, _ f: (_P?) -> B) -> B? { p == nil ? nil : f(p) }
func _list<T>(_ a: [T], _ f: (T) -> _P) -> _P { let l = a.map(f); return so_array(l, l.count) }
func _array<T>(_ p: _P, _ f: (_P?) -> T) -> [T] { (0..<so_count(p)).map { f(so_array_get(p, $0)) } }
func _set<T>(_ a: Set<T>, _ f: (T) -> _P) -> _P { let l = a.map(f); return so_set(l, l.count) }
func _setFrom<T: Hashable>(_ p: _P, _ f: (_P?) -> T) -> Set<T> { Set(_array(so_set_array(p), f)) }
func _dict<K, V>(_ d: [K: V], _ k: (K) -> _P, _ v: (V) -> _P) -> _P {
    var keys: [_P] = [], values: [_P] = []
    for (a, b) in d { keys.append(k(a)); values.append(v(b)) }
    return so_dictionary(keys, values, keys.count)
}
func _dictFrom<K: Hashable, V>(_ p: _P, _ k: (_P?) -> K, _ v: (_P?) -> V) -> [K: V] {
    var d: [K: V] = [:]
    for key in _array(so_dictionary_keys(p), { $0! }) { d[k(key)] = v(so_dictionary_get(p, key)) }
    return d
}

func _ns(_ i: IndexPath) -> _P { let a = Array(i); return so_index_path(a, a.count) }
func _indexPath(_ p: _P) -> IndexPath { IndexPath(indexes: (0..<so_count_indexes(p)).map { so_index_path_get(p, $0) }) }
func _ns(_ s: IndexSet) -> _P { let a = Array(s); return so_index_set(a, a.count) }
func _indexSet(_ p: _P) -> IndexSet {
    var a = [Int](repeating: 0, count: so_count(p))
    so_index_set_get(p, &a)
    return IndexSet(a)
}
func _ns(_ d: Date) -> _P { so_date(d.timeIntervalSinceReferenceDate) }
func _date(_ p: _P) -> Date { Date(timeIntervalSinceReferenceDate: so_date_value(p)) }
func _ns(_ u: UUID) -> _P { so_uuid(_ns(u.uuidString)) }
func _uuid(_ p: _P) -> UUID { UUID(uuidString: _string(so_uuid_string(p)))! }
func _ns(_ u: URL) -> _P { so_url(_ns(u.absoluteString)) }
func _url(_ p: _P) -> URL { URL(string: _string(so_url_string(p)))! }
func _ns(_ d: Data) -> _P { d.withUnsafeBytes { so_data($0.baseAddress, $0.count) } }
func _data(_ p: _P) -> Data { so_data_bytes(p).map { Data(bytes: $0, count: so_length(p)) } ?? Data() }
func _ns(_ t: TimeZone) -> _P { so_identified(SO_TIME_ZONE, _ns(t.identifier)) }
func _timeZone(_ p: _P) -> TimeZone { TimeZone(identifier: _string(so_identifier(SO_TIME_ZONE, p))) ?? .current }
func _ns(_ l: Locale) -> _P { so_identified(SO_LOCALE, _ns(l.identifier)) }
func _locale(_ p: _P) -> Locale { Locale(identifier: _string(so_identifier(SO_LOCALE, p))) }
func _ns(_ c: Calendar) -> _P { so_identified(SO_CALENDAR, _ns("\(c.identifier)")) }
func _calendar(_ p: _P) -> Calendar { Calendar.current }
func _ns(_ c: DateComponents) -> _P {
    let none = so_undefined_component()
    let v = [c.era, c.year, c.month, c.day, c.hour, c.minute, c.second, c.nanosecond, c.weekday, c.weekdayOrdinal, c.quarter, c.weekOfMonth, c.weekOfYear, c.yearForWeekOfYear].map { $0 ?? none }
    return so_date_components(v, c.calendar.map { _ns($0) }, c.timeZone.map { _ns($0) })
}
func _components(_ p: _P) -> DateComponents {
    var v = [Int](repeating: 0, count: Int(SO_COMPONENTS)), calendar: _P?, zone: _P?
    so_date_components_get(p, &v, &calendar, &zone)
    let none = so_undefined_component(), x = v.map { $0 == none ? nil : $0 }
    return DateComponents(calendar: calendar.map { _calendar($0) }, timeZone: zone.map { _timeZone($0) }, era: x[0], year: x[1], month: x[2], day: x[3], hour: x[4], minute: x[5], second: x[6], nanosecond: x[7], weekday: x[8], weekdayOrdinal: x[9], quarter: x[10], weekOfMonth: x[11], weekOfYear: x[12], yearForWeekOfYear: x[13])
}
func _ns(_ i: DateInterval) -> _P { so_date_interval(i.start.timeIntervalSinceReferenceDate, i.duration) }
func _interval(_ p: _P) -> DateInterval { DateInterval(start: Date(timeIntervalSinceReferenceDate: so_date_interval_start(p)), duration: so_date_interval_duration(p)) }
func _ns(_ b: Bundle) -> _P { so_identified(SO_BUNDLE, _ns(b.bundlePath)) }
func _bundle(_ p: _P) -> Bundle { Bundle(path: _string(so_identifier(SO_BUNDLE, p))) ?? .main }
func _ns(_ n: NSNumber) -> _P {
    switch UInt8(bitPattern: n.objCType.pointee) {
    case UInt8(ascii: "d"), UInt8(ascii: "f"): return so_number_double(n.doubleValue)
    case UInt8(ascii: "B"): return so_number_bool(n.boolValue)
    case UInt8(ascii: "c") where n == 0 || n == 1: return so_number_bool(n.boolValue)  // What Foundation for Linux says for a Bool.
    default: return so_number_int(n.int64Value)
    }
}
func _ns(_ v: NSValue) -> _P { _any(v) ?? so_null() }
func _value(_ p: _P) -> NSValue {
    switch _fromAny(p) {
    case let v as NSValue: return v
    case let v as CGRect: return NSValue(rect: v)
    case let v as CGSize: return NSValue(size: v)
    case let v as CGPoint: return NSValue(point: v)
    default: return NSNumber(value: 0)
    }
}
func _ns(_ e: Error) -> _P { let n = e as NSError; return so_error(_ns(n.domain), n.code, _ns(n.localizedDescription)) }
func _error(_ p: _P) -> Error { NSError(domain: _string(so_error_domain(p)), code: so_error_code(p), userInfo: [NSLocalizedDescriptionKey: _string(so_error_message(p))]) }

func _ns(_ s: NSAttributedString) -> _P {
    let out = so_attributed(_ns(s.string))
    s.enumerateAttributes(in: NSRange(location: 0, length: s.length)) { a, r, _ in
        so_attributed_set(out, _dict(a, { _ns($0.rawValue) }, { _any($0) ?? so_null() }), SORange(a: r.location, b: r.length))
    }
    return out
}
func _attributed(_ p: _P) -> NSAttributedString {
    let out = NSMutableAttributedString(string: _string(so_attributed_string(p)))
    var i = 0
    while i < out.length {
        var r = SORange()
        let d = so_attributed_at(p, i, &r)
        out.setAttributes(_dictFrom(d, { NSAttributedString.Key(rawValue: _string($0!)) }, { _fromAny($0) ?? NSNull() }), range: NSRange(location: r.a, length: r.b))
        i = r.a + max(r.b, 1)
    }
    return out
}

func _ns(_ c: CGColor) -> _P { let v = c._simComponents; return so_cgcolor(v[0], v[1], v[2], v[3]) }
func _colorFrom(_ p: _P) -> CGColor {
    var v = [Double](repeating: 0, count: 4)
    so_cgcolor_get(p, &v)
    return CGColor(red: CGFloat(v[0]), green: CGFloat(v[1]), blue: CGFloat(v[2]), alpha: CGFloat(v[3]))
}
func _ns(_ c: CGPath) -> _P { so_cgpath(c._simCopy) }
func _cgPath(_ p: _P) -> CGPath { CGPath._sim(copying: so_cgpath_sr(p)!) }
// The picture goes along, because UIKit's own has no color space and no number of bits: a gray one stays gray.
func _ns(_ i: CGImage) -> _P {
    let p = so_cgimage(i._simRetained)
    so_attach(p, so_box(Unmanaged.passRetained(i).toOpaque()) { Unmanaged<AnyObject>.fromOpaque($0).release() }); return p
}
func _cgImage(_ p: _P) -> CGImage {
    if let own = so_attached(p) { return Unmanaged<CGImage>.fromOpaque(so_box_context(own)).takeUnretainedValue() }
    // What UIGraphics draws has blue first in memory, and apps that read the bytes count on that.
    let kind = so_cgimage_kind(p), first = kind & 2 != 0, opaque = kind & 1 != 0
    let alpha: CGImageAlphaInfo = first ? (opaque ? .noneSkipFirst : .premultipliedFirst) : opaque ? .noneSkipLast : .premultipliedLast
    return CGImage._sim(retaining: so_cgimage_sr(p)!, info: CGBitmapInfo(rawValue: alpha.rawValue | (first ? CGBitmapInfo.byteOrder32Little.rawValue : 0)))
}
func _ns(_ c: CGContext) -> _P {
    if let owner = c._simOwner { return owner }
    // A bitmap that the app made itself. UIKit's object for it keeps it alive.
    c._simDrawnElsewhere = true
    return so_cgcontext(c._simLive, Double(c.height), Unmanaged.passRetained(c).toOpaque()) { Unmanaged<CGContext>.fromOpaque($0!).release() }
}
func _cgContext(_ p: _P) -> CGContext {
    if let own = so_cgcontext_swift(p) { return Unmanaged<CGContext>.fromOpaque(own).takeUnretainedValue() }
    return _contexts.swift(for: p)
}
/// Apps write `renderer.cgContext.addRect(r)` and then `renderer.cgContext.fillPath()`. The path is kept in the Swift object, so both calls need the same one.
final class _Contexts: @unchecked Sendable {
    private let lock = NSLock()
    private var recent: [CGContext] = []
    func swift(for p: _P) -> CGContext {
        lock.lock(); defer { lock.unlock() }
        let ref = so_cgcontext_sr(p)!
        // Each keeps its renderer's context alive, so an address can't stand for a newer one.
        if let known = recent.last(where: { $0._simLive == ref && $0._simOwner == p }) { return known }
        let new = CGContext._sim(live: ref, owner: p)
        if recent.count == 4 { recent.removeFirst() }
        recent.append(new)
        return new
    }
    /// Called once a frame.
    func forget() { lock.lock(); recent = []; lock.unlock() }
}
let _contexts = _Contexts()

private final class _Box { let value: Any; init(_ v: Any) { value = v } }

/// Any Swift value as an Objective-C object. What has no counterpart travels in a box and comes back as it was.
func _any(_ v: Any?) -> _P? {
    guard let v else { return nil }
    switch v {
    case let v as _SIMObject: return v._p
    case let v as any _SIMValue: return v._pointer
    case let v as String: return _ns(v)
    // Swift's own numbers can be cast to NSNumber too, but keep their kind below.
    case let n as NSNumber where Swift.type(of: v) is AnyClass: return _ns(n)
    case let v as Bool: return so_number_bool(v)
    case let v as Double: return so_number_double(v)
    case let v as CGFloat: return so_number_double(Double(v))
    case let v as Float: return so_number_double(Double(v))
    case let v as any BinaryInteger: return so_number_int(Int64(truncatingIfNeeded: v))
    case let v as NSValue where v._numbers != nil: return so_value(v._numbers!, Int32(v._numbers!.count))
    case let v as NSAttributedString: return _ns(v)
    case let v as IndexPath: return _ns(v)
    case let v as Date: return _ns(v)
    case let v as URL: return _ns(v)
    case let v as DateComponents: return _ns(v)
    case let v as DateInterval: return _ns(v)
    case let v as Data: return _ns(v)
    case let v as CGColor: return _ns(v)
    // A CTFont is a UIFont for Objective-C, as on iOS.
    case let v as CTFont: return _returned(v._uiFont)
    case let v as CGPath: return _ns(v)
    case let v as CGImage: return _ns(v)
    case is NSNull: return so_null()
    case let v as CATransform3D: return _geometry(v, 16, withUnsafeBytes(of: v) { Array($0.bindMemory(to: Double.self)) })
    case let v as CGAffineTransform: return _geometry(v, 6, withUnsafeBytes(of: v) { Array($0.bindMemory(to: Double.self)) })
    case let v as CGRect: return _geometry(v, 4, [v.origin.x, v.origin.y, v.width, v.height])
    case let v as CGSize: return _geometry(v, 3, [v.width, v.height])
    case let v as CGPoint: return _geometry(v, 2, [v.x, v.y])
    case let v as NSValue where !(v is NSNumber):
        let type = String(cString: v.objCType)
        if type.contains("Range") { return so_geometry_value(5, [Double(v.rangeValue.location), Double(v.rangeValue.length)]) }
        if type.contains("Rect") { return so_geometry_value(4, [v.rectValue.origin.x, v.rectValue.origin.y, v.rectValue.width, v.rectValue.height]) }
        if type.contains("Size") { return so_geometry_value(3, [v.sizeValue.width, v.sizeValue.height]) }
        if type.contains("Point") { return so_geometry_value(2, [v.pointValue.x, v.pointValue.y]) }
        return _classes.box(v)
    case let v as [Any]: return _list(v) { _any($0) ?? so_null() }
    case let v as [AnyHashable: Any]: return _dict(v, { _any($0.base)! }, { _any($0) ?? so_null() })
    default: break
    }
    let m = Mirror(reflecting: v)
    if m.displayStyle == .optional { return m.children.first.flatMap { _any($0.value) } }
    // The system's own named values are plain strings and numbers for UIKit. An app's enum must come back as what it was.
    if let r = v as? any RawRepresentable, ["UIKit.", "Foundation"].contains(where: _typeName(Swift.type(of: v), qualified: true).hasPrefix), let raw = _raw(r) { return raw }
    if Swift.type(of: v) is AnyClass { return _classes.box(v as AnyObject) }
    return so_box(Unmanaged.passRetained(_Box(v)).toOpaque()) { Unmanaged<AnyObject>.fromOpaque($0).release() }
}
private func _geometry(_ v: Any, _ kind: Int32, _ numbers: [Double]) -> _P? {
    let box = so_box(Unmanaged.passRetained(_Box(v)).toOpaque()) { Unmanaged<AnyObject>.fromOpaque($0).release() }
    so_box_set_geometry(box, kind, numbers)
    return box
}
private func _raw<R: RawRepresentable>(_ r: R) -> _P? {
    switch r.rawValue {
    case let v as String: return _ns(v)
    case let v as any BinaryInteger: return so_number_int(Int64(truncatingIfNeeded: v))
    case let v as any BinaryFloatingPoint: return so_number_double(Double(v))
    default: return nil
    }
}
func _fromAny(_ p: _P?) -> Any? {
    guard let p else { return nil }
    if so_is_peer(p) { return _wrap(p) }
    switch so_kind(p) {
    case SO_STRING: return _string(p)
    // An NSNumber, as on iOS: Swift casts it to any number type that can hold the value. An Int could only be cast to Int, and
    // apps write `userInfo[UIResponder.keyboardAnimationCurveUserInfoKey] as! UInt`.
    case SO_NUMBER:
        switch UInt8(bitPattern: so_number_type(p)) {
        case UInt8(ascii: "B"): return so_number_int_value(p) != 0  // On Linux an NSNumber of true doesn't equal true. Swift casts a Bool to NSNumber.
        case UInt8(ascii: "d"): return NSNumber(value: so_number_double_value(p))
        default: return NSNumber(value: Int(so_number_int_value(p)))
        }
    case SO_ARRAY: return _array(p) { _fromAny($0)! }
    case SO_DICTIONARY: return _dictFrom(p, { _fromAny($0) as! AnyHashable }, { _fromAny($0)! })
    case SO_SET: return Set(_array(so_set_array(p)) { _fromAny($0) as! AnyHashable })
    case SO_DATE: return _date(p)
    case SO_URL: return _url(p)
    case SO_DATE_COMPONENTS: return _components(p)
    case SO_DATE_INTERVAL: return _interval(p)
    case SO_DATA: return _data(p)
    case SO_INDEX_PATH: return _indexPath(p)
    case SO_INDEX_SET: return _indexSet(p)
    case SO_ATTRIBUTED: return _attributed(p)
    case SO_BOX: return Unmanaged<_Box>.fromOpaque(so_box_context(p)).takeUnretainedValue().value
    case SO_NULL: return NSNull()
    case SO_VALUE:
        var n = [Double](repeating: 0, count: 16)
        switch so_value_geometry(p, &n) {
        case 5: return NSValue(range: NSRange(location: Int(n[0]), length: Int(n[1])))
        case 4: return NSValue(rect: CGRect(x: n[0], y: n[1], width: n[2], height: n[3]))
        case 3: return NSValue(size: CGSize(width: n[0], height: n[1]))
        case 2: return NSValue(point: CGPoint(x: n[0], y: n[1]))
        case 16: return n.withUnsafeBytes { NSValue(caTransform3D: $0.load(as: CATransform3D.self)) }
        case 6: return n.withUnsafeBytes { NSValue(cgAffineTransform: $0.load(as: CGAffineTransform.self)) }
        default: return _values[so_object_class(p)]?(p) ?? _wrap(p)
        }
    case SO_NSERROR: return _error(p)
    case SO_TIME_ZONE: return _timeZone(p)
    case SO_LOCALE: return _locale(p)
    case SO_CALENDAR: return _calendar(p)
    case SO_BUNDLE: return _bundle(p)
    case SO_CGCOLOR: return _colorFrom(p)
    case SO_CGPATH: return _cgPath(p)
    case SO_CGIMAGE: return _cgImage(p)
    case SO_CLASS: return _classes.swift(for: p)
    default: return _values[so_object_class(p)]?(p) ?? _wrap(p)
    }
}
func _class(_ t: AnyClass) -> _P { t == NSObject.self ? so_class("NSObject")! : _classes.anyClass(t) }
func _type(_ p: _P) -> AnyClass { _classes.swift(for: p) ?? _SIMObject.self }

public struct Selector: Hashable, ExpressibleByStringLiteral, CustomStringConvertible, @unchecked Sendable {
    let p: _P
    init(p: _P) { self.p = p }
    public init(_ name: String) { p = so_sel(name) }
    public init(stringLiteral name: String) { p = so_sel(name) }
    public var description: String { String(cString: so_sel_name(p)) }
}
public func NSStringFromSelector(_ s: Selector) -> String { s.description }
public func NSSelectorFromString(_ s: String) -> Selector { Selector(s) }

// MARK: Blocks

final class _Closure<F> { var f: F?; init(_ f: F) { self.f = f } }
/// A block that calls `invoke`, which finds `f` again with `_closure`.
func _block<F>(_ f: F, _ invoke: _P) -> _P {
    so_autorelease(so_block(invoke, Unmanaged.passRetained(_Closure(f)).toOpaque()) { Unmanaged<AnyObject>.fromOpaque($0).release() })
}
@inline(__always) func _closure<F>(_ block: _P, _: F.Type) -> F { Unmanaged<_Closure<F>>.fromOpaque(so_block_context(block)).takeUnretainedValue().f! }
/// A closure that may not escape, in a block for the length of one call. The block itself can live longer, in an autorelease pool.
struct _Loan<F> {
    let box: _Closure<F>
    init(_ f: F) { box = _Closure(f) }
    func block(_ invoke: _P) -> _P { so_autorelease(so_block(invoke, Unmanaged.passRetained(box).toOpaque()) { Unmanaged<AnyObject>.fromOpaque($0).release() }) }
    func end() { box.f = nil }
}
/// Keeps an Objective-C block for as long as the Swift closure around it lives.
final class _Block {
    let p: _P, invoke: _P
    init(_ p: _P) { self.p = so_block_copy(p); invoke = so_block_invoke(p) }
    deinit { so_block_release(p) }
}

// MARK: Structs. The C ones have the same fields in the same order.

@inline(__always) func _c2<T>(_ v: T) -> SO2 { unsafeBitCast(v, to: SO2.self) }
@inline(__always) func _c4<T>(_ v: T) -> SO4 { unsafeBitCast(v, to: SO4.self) }
@inline(__always) func _c6<T>(_ v: T) -> SO6 { unsafeBitCast(v, to: SO6.self) }
@inline(__always) func _c16<T>(_ v: T) -> SO16 { unsafeBitCast(v, to: SO16.self) }
@inline(__always) func _cRange(_ v: NSRange) -> SORange { SORange(a: v.location, b: v.length) }
@inline(__always) func _s<A, T>(_ v: A, _: T.Type) -> T { unsafeBitCast(v, to: T.self) }

/// An identifier, which Apple's API types as NSCopying. Swift's Foundation for Linux doesn't turn its values into that by itself,
/// so simrewrite makes `x as NSCopying` into `x._asNSCopying`.
func _copying(_ p: _P) -> any NSCopying {
    switch _fromAny(p) {
    case let v as String: return v._asNSCopying
    case let v as Bool: return NSNumber(value: v)
    case let v as Int: return NSNumber(value: v)
    case let v as Double: return NSNumber(value: v)
    case let v as IndexPath: return v._asNSCopying
    case let v as UUID: return v._asNSCopying
    case let v as any NSCopying: return v
    default: return NSString()
    }
}
extension String { public var _asNSCopying: any NSCopying { NSString(string: self) } }
extension Int { public var _asNSCopying: any NSCopying { NSNumber(value: self) } }
extension UUID { public var _asNSCopying: any NSCopying { NSUUID(uuidString: uuidString)! } }
extension URL { public var _asNSCopying: any NSCopying { self as NSURL } }
extension IndexPath { public var _asNSCopying: any NSCopying { let a = Array(self); return NSIndexPath(indexes: a, length: a.count) } }
extension NSObject { public var _asNSCopying: any NSCopying { self as! any NSCopying } }
extension NSIndexPath {
  public convenience init(row: Int, section: Int) { self.init(indexes: [section, row], length: 2) }
  public convenience init(item: Int, section: Int) { self.init(indexes: [section, item], length: 2) }
  public var section: Int { index(atPosition: 0) }
  public var row: Int { index(atPosition: 1) }
  public var item: Int { index(atPosition: 1) }
}

/// Stands for a place in a text where an inherited initializer has none.
final class _NoTextLocation: NSObject, NSTextLocation { func compare(_ location: any NSTextLocation) -> ComparisonResult { .orderedSame } }

/// How much slower animations run while the simulator's Slow Animations are on. Packages declare this C function themselves,
/// and the linker looks for it in this library, not in the one behind it.
@_cdecl("UIAnimationDragCoefficient") public func _animationDragCoefficient() -> Float { 1 }
