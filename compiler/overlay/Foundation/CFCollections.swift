import CoreFoundation
import Glibc
import ObjectiveC

// Core Foundation's collections that Foundation has no class for, and plain pointers in those that it has.

// MARK: Plain pointers

private let keepObject: CFArrayRetainCallBack = { _, value in value }
nonisolated(unsafe) public var kCFTypeArrayCallBacks = CFArrayCallBacks(version: 0, retain: keepObject, release: nil, copyDescription: nil, equal: nil), kCFTypeDictionaryValueCallBacks = kCFTypeArrayCallBacks
nonisolated(unsafe) public var kCFTypeDictionaryKeyCallBacks = CFDictionaryKeyCallBacks(version: 0, retain: keepObject, release: nil, copyDescription: nil, equal: nil, hash: nil), kCFCopyStringDictionaryKeyCallBacks = kCFTypeDictionaryKeyCallBacks
nonisolated(unsafe) public var kCFTypeSetCallBacks = kCFTypeDictionaryKeyCallBacks, kCFCopyStringSetCallBacks = kCFTypeDictionaryKeyCallBacks, kCFTypeBagCallBacks = kCFTypeDictionaryKeyCallBacks, kCFCopyStringBagCallBacks = kCFTypeDictionaryKeyCallBacks

/// How a collection treats what it holds: as objects, or as pointers that the caller's functions keep and compare.
final class _Calls: NSObject {
  let retain: CFArrayRetainCallBack?, release: CFArrayReleaseCallBack?, equal: CFArrayEqualCallBack?, hash_: CFDictionaryHashCallBack?
  init(_ c: CFArrayCallBacks) { retain = c.retain; release = c.release; equal = c.equal; hash_ = nil }
  init(_ c: CFDictionaryKeyCallBacks) { retain = c.retain; release = c.release; equal = c.equal; hash_ = c.hash }
  static let none = _Calls(CFArrayCallBacks())
  var areObjects: Bool { retain.map { unsafeBitCast($0, to: UnsafeRawPointer.self) == unsafeBitCast(keepObject, to: UnsafeRawPointer.self) } ?? false }
  /// No functions at all. Such a collection often holds objects even so, that somebody else keeps.
  var isBare: Bool { retain == nil && release == nil && equal == nil && hash_ == nil }
  func same(_ a: UnsafeRawPointer?, _ b: UnsafeRawPointer?) -> Bool { a == b || (areObjects ? _object(a).isEqual(_object(b)) : equal.map { $0(a, b) != 0 } ?? false) }
  func hash(_ a: UnsafeRawPointer?) -> Int { areObjects ? _object(a).hash : hash_.map { Int(truncatingIfNeeded: $0(a)) } ?? (equal == nil ? Int(bitPattern: a) : 0) }
}
final class _Plain: NSObject, NSCopying {
  let pointer: UnsafeRawPointer?, calls: _Calls
  init(_ pointer: UnsafeRawPointer?, _ calls: _Calls) { self.calls = calls; self.pointer = calls.retain.map { $0(nil, pointer) } ?? pointer }
  deinit { calls.release?(nil, pointer) }
  override func isEqual(_ other: Any?) -> Bool { (other as? _Plain).map { calls.same(pointer, $0.pointer) } ?? false }
  override var hash: Int { calls.hash(pointer) }
  func copy(with zone: NSZone? = nil) -> Any { self }
  override var description: String { "\(pointer.map { "\($0)" } ?? "(null)")" }
}
private let valueKey = UnsafeRawPointer(UnsafeMutableRawPointer.allocate(byteCount: 2, alignment: 1)), nameKey = valueKey + 1
func _mark(_ collection: NSObject, _ calls: _Calls, keys: Bool = false) { if !calls.areObjects { objc_setAssociatedObject(collection, keys ? nameKey : valueKey, calls, .OBJC_ASSOCIATION_RETAIN) } }
func _asPlain<T: NSObject>(_ from: NSObject, _ to: T) -> T {
  if from === to { return to }
  for keys in [false, true] { if let calls = objc_getAssociatedObject(from, keys ? nameKey : valueKey) as? _Calls { _mark(to, calls, keys: keys) } }
  return to
}
/// The object to put into a collection, or to look for in it.
func _value(_ pointer: UnsafeRawPointer?, _ collection: NSObject, keys: Bool = false) -> AnyObject {
  guard let calls = objc_getAssociatedObject(collection, keys ? nameKey : valueKey) as? _Calls else { return _object(pointer) }
  return calls.isBare && isObject(pointer) ? _object(pointer) : _Plain(pointer, calls)
}
@_silgen_name("process_vm_readv") private func copyMemory(_ pid: Int32, _ to: UnsafePointer<iovec>, _ toCount: UInt, _ from: UnsafePointer<iovec>, _ fromCount: UInt, _ flags: UInt) -> Int
/// Whether the first word there is the address of a class. Reads through the kernel, because the pointer may be anything.
private func isObject(_ pointer: UnsafeRawPointer?) -> Bool {
  guard let pointer, UInt(bitPattern: pointer) > 0xffff, UInt(bitPattern: pointer) & 7 == 0 else { return false }
  var word: UInt = 0
  let got = withUnsafeMutableBytes(of: &word) { room in
    var to = iovec(iov_base: room.baseAddress, iov_len: 8), from = iovec(iov_base: UnsafeMutableRawPointer(mutating: pointer), iov_len: 8)
    return copyMemory(getpid(), &to, 1, &from, 1, 0)
  }
  guard got == 8, word != 0 else { return false }
  classesLock.lock(); defer { classesLock.unlock() }
  if classes.contains(word) { return true }
  let count = Int(objc_getClassList(nil, 0))
  guard count != classCount else { return false }
  classCount = count
  var n: UInt32 = 0
  if let all = objc_copyClassList(&n) { for i in 0..<Int(n) { classes.insert(UInt(bitPattern: Unmanaged.passUnretained(all[i] as AnyObject).toOpaque())) }; free(UnsafeMutableRawPointer(all)) }
  return classes.contains(word)
}
private let classesLock = NSLock()
nonisolated(unsafe) private var classes: Set<UInt> = [], classCount = -1

// MARK: Bags

public class CFBag: _CFOwn, @unchecked Sendable {
  public override class var _cfTypeID: CFTypeID { 63 }
  fileprivate let calls: _Calls
  fileprivate var values: [(value: AnyObject, count: Int)] = [], places: [Int: [Int]] = [:]
  fileprivate init(_ calls: _Calls) { self.calls = calls }
  fileprivate func box(_ value: UnsafeRawPointer?) -> AnyObject { calls.areObjects ? _object(value) : _Plain(value, calls) }
  fileprivate func place(_ value: UnsafeRawPointer?) -> Int? { places[calls.hash(value)]?.first { calls.same(_pointer(values[$0].value), value) } }
  fileprivate func add(_ value: UnsafeRawPointer?) { if let at = place(value) { values[at].count += 1 } else { places[calls.hash(value), default: []].append(values.count); values.append((box(value), 1)) } }
  fileprivate func remove(_ value: UnsafeRawPointer?) {
    guard let at = place(value) else { return }
    values[at].count -= 1; if values[at].count == 0 { values.remove(at: at); places = [:]; for (i, one) in values.enumerated() { places[calls.hash(_pointer(one.value)), default: []].append(i) } }
  }
  fileprivate func replace(_ value: UnsafeRawPointer?) -> Bool { guard let at = place(value) else { return false }; values[at].value = box(value); return true }
  fileprivate func copy<T: CFBag>(_ made: T) -> T { made.values = values; made.places = places; return made }
  fileprivate func each(_ body: (UnsafeRawPointer?) -> Void) { for one in values { for _ in 0..<one.count { body(_pointer(one.value)) } } }
}
public final class CFMutableBag: CFBag, @unchecked Sendable {}
public func CFBagGetTypeID() -> CFTypeID { CFBag._cfTypeID }
public func CFBagCreate(_ allocator: CFAllocator!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!, _ count: CFIndex, _ callbacks: UnsafePointer<CFBagCallBacks>!) -> CFBag! { let made = CFBag(callbacks.map { _Calls($0.pointee) } ?? .none); for i in 0..<count { made.add(values[i]) }; return made }
public func CFBagCreateMutable(_ allocator: CFAllocator!, _ capacity: CFIndex, _ callbacks: UnsafePointer<CFBagCallBacks>!) -> CFMutableBag! { CFMutableBag(callbacks.map { _Calls($0.pointee) } ?? .none) }
public func CFBagCreateCopy(_ allocator: CFAllocator!, _ bag: CFBag!) -> CFBag! { bag.copy(CFBag(bag.calls)) }
public func CFBagCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ bag: CFBag!) -> CFMutableBag! { bag.copy(CFMutableBag(bag.calls)) }
public func CFBagGetCount(_ bag: CFBag!) -> CFIndex { bag.values.reduce(0) { $0 + $1.count } }
public func CFBagGetCountOfValue(_ bag: CFBag!, _ value: UnsafeRawPointer!) -> CFIndex { bag.place(value).map { bag.values[$0].count } ?? 0 }
public func CFBagContainsValue(_ bag: CFBag!, _ value: UnsafeRawPointer!) -> Bool { bag.place(value) != nil }
public func CFBagGetValue(_ bag: CFBag!, _ value: UnsafeRawPointer!) -> UnsafeRawPointer! { bag.place(value).flatMap { _pointer(bag.values[$0].value) } }
public func CFBagGetValueIfPresent(_ bag: CFBag!, _ value: UnsafeRawPointer!, _ found: UnsafeMutablePointer<UnsafeRawPointer?>!) -> Bool { guard let at = bag.place(value) else { return false }; found?.pointee = _pointer(bag.values[at].value); return true }
public func CFBagGetValues(_ bag: CFBag!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!) { var i = 0; bag.each { values[i] = $0; i += 1 } }
public func CFBagApplyFunction(_ bag: CFBag!, _ applier: CFBagApplierFunction!, _ context: UnsafeMutableRawPointer!) { bag.each { applier($0, context) } }
public func CFBagAddValue(_ bag: CFMutableBag!, _ value: UnsafeRawPointer!) { bag.add(value) }
public func CFBagSetValue(_ bag: CFMutableBag!, _ value: UnsafeRawPointer!) { if !bag.replace(value) { bag.add(value) } }
public func CFBagReplaceValue(_ bag: CFMutableBag!, _ value: UnsafeRawPointer!) { _ = bag.replace(value) }
public func CFBagRemoveValue(_ bag: CFMutableBag!, _ value: UnsafeRawPointer!) { bag.remove(value) }
public func CFBagRemoveAllValues(_ bag: CFMutableBag!) { bag.values = []; bag.places = [:] }

// MARK: Heaps

public final class CFBinaryHeap: _CFOwn, @unchecked Sendable {
  public override class var _cfTypeID: CFTypeID { 64 }
  fileprivate let calls: CFBinaryHeapCallBacks, context: CFBinaryHeapCompareContext?, info: CFInfo
  fileprivate var values: [UnsafeRawPointer?] = []
  fileprivate init(_ calls: CFBinaryHeapCallBacks, _ context: CFBinaryHeapCompareContext?) {
    self.calls = calls; self.context = context
    info = CFInfo(context.map { CFRunLoopTimerContext(version: 0, info: $0.info, retain: $0.retain, release: $0.release, copyDescription: nil) })
  }
  deinit { for one in values { calls.release?(nil, one) } }
  fileprivate func order(_ a: UnsafeRawPointer?, _ b: UnsafeRawPointer?) -> Int { calls.compare.map { Int($0(a, b, info.pointer)) } ?? (Int(bitPattern: a) < Int(bitPattern: b) ? -1 : a == b ? 0 : 1) }
  fileprivate func add(_ value: UnsafeRawPointer?) {
    var at = values.count; values.append(calls.retain.map { $0(nil, value) } ?? value)
    while at > 0, order(values[at], values[(at - 1) / 2]) < 0 { values.swapAt(at, (at - 1) / 2); at = (at - 1) / 2 }
  }
  fileprivate func removeFirst() {
    guard let last = values.popLast() else { return }
    guard !values.isEmpty else { calls.release?(nil, last); return }
    let old = values[0]; values[0] = last; var at = 0
    while true {
      var least = at; for child in [2 * at + 1, 2 * at + 2] where child < values.count && order(values[child], values[least]) < 0 { least = child }
      if least == at { break }; values.swapAt(at, least); at = least
    }
    calls.release?(nil, old)
  }
  fileprivate var sorted: [UnsafeRawPointer?] { values.sorted { order($0, $1) < 0 } }
}
private let compareStrings: CFComparatorFunction = { a, b, _ in (_object(a) as! NSString).compare(_object(b) as! String).rawValue }
nonisolated(unsafe) public var kCFStringBinaryHeapCallBacks = CFBinaryHeapCallBacks(version: 0, retain: { _, value in _ = Unmanaged<AnyObject>.fromOpaque(value!).retain(); return value }, release: { _, value in Unmanaged<AnyObject>.fromOpaque(value!).release() }, copyDescription: nil, compare: compareStrings)
public func CFBinaryHeapGetTypeID() -> CFTypeID { CFBinaryHeap._cfTypeID }
public func CFBinaryHeapCreate(_ allocator: CFAllocator!, _ capacity: CFIndex, _ callbacks: UnsafePointer<CFBinaryHeapCallBacks>!, _ context: UnsafePointer<CFBinaryHeapCompareContext>!) -> CFBinaryHeap! { CFBinaryHeap(callbacks?.pointee ?? .init(), context?.pointee) }
public func CFBinaryHeapCreateCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ heap: CFBinaryHeap!) -> CFBinaryHeap! { let made = CFBinaryHeap(heap.calls, heap.context); for one in heap.values { made.add(one) }; return made }
public func CFBinaryHeapGetCount(_ heap: CFBinaryHeap!) -> CFIndex { heap.values.count }
public func CFBinaryHeapGetCountOfValue(_ heap: CFBinaryHeap!, _ value: UnsafeRawPointer!) -> CFIndex { heap.values.filter { heap.order($0, value) == 0 }.count }
public func CFBinaryHeapContainsValue(_ heap: CFBinaryHeap!, _ value: UnsafeRawPointer!) -> Bool { heap.values.contains { heap.order($0, value) == 0 } }
public func CFBinaryHeapGetMinimum(_ heap: CFBinaryHeap!) -> UnsafeRawPointer! { heap.values.first ?? nil }
public func CFBinaryHeapGetMinimumIfPresent(_ heap: CFBinaryHeap!, _ value: UnsafeMutablePointer<UnsafeRawPointer?>!) -> Bool { guard let first = heap.values.first else { return false }; value?.pointee = first; return true }
public func CFBinaryHeapGetValues(_ heap: CFBinaryHeap!, _ values: UnsafeMutablePointer<UnsafeRawPointer?>!) { for (i, one) in heap.sorted.enumerated() { values[i] = one } }
public func CFBinaryHeapApplyFunction(_ heap: CFBinaryHeap!, _ applier: CFBagApplierFunction!, _ context: UnsafeMutableRawPointer!) { for one in heap.sorted { applier(one, context) } }
public func CFBinaryHeapAddValue(_ heap: CFBinaryHeap!, _ value: UnsafeRawPointer!) { heap.add(value) }
public func CFBinaryHeapRemoveMinimumValue(_ heap: CFBinaryHeap!) { heap.removeFirst() }
public func CFBinaryHeapRemoveAllValues(_ heap: CFBinaryHeap!) { for one in heap.values { heap.calls.release?(nil, one) }; heap.values = [] }

// MARK: Bits

public class CFBitVector: _CFOwn, @unchecked Sendable {
  public override class var _cfTypeID: CFTypeID { 65 }
  fileprivate var bits: [Bool]
  fileprivate init(_ bits: [Bool]) { self.bits = bits }
  public override func isEqual(_ other: Any?) -> Bool { (other as? CFBitVector)?.bits == bits }
  public override var hash: Int { bits.count }
  fileprivate func places(_ range: CFRange, _ bit: CFBit) -> LazyFilterSequence<Range<Int>> { (range.location..<range.location + range.length).lazy.filter { [bits] in bits[$0] == (bit != 0) } }
}
public final class CFMutableBitVector: CFBitVector, @unchecked Sendable {}
public func CFBitVectorGetTypeID() -> CFTypeID { CFBitVector._cfTypeID }
/// The first bit is the highest one of the first byte.
public func CFBitVectorCreate(_ allocator: CFAllocator!, _ bytes: UnsafePointer<UInt8>!, _ count: CFIndex) -> CFBitVector! { CFBitVector((0..<count).map { bytes[$0 / 8] >> (7 - $0 % 8) & 1 == 1 }) }
public func CFBitVectorCreateCopy(_ allocator: CFAllocator!, _ bits: CFBitVector!) -> CFBitVector! { CFBitVector(bits.bits) }
public func CFBitVectorCreateMutable(_ allocator: CFAllocator!, _ capacity: CFIndex) -> CFMutableBitVector! { CFMutableBitVector([]) }
public func CFBitVectorCreateMutableCopy(_ allocator: CFAllocator!, _ capacity: CFIndex, _ bits: CFBitVector!) -> CFMutableBitVector! { CFMutableBitVector(bits.bits) }
public func CFBitVectorGetCount(_ bits: CFBitVector!) -> CFIndex { bits.bits.count }
public func CFBitVectorGetBitAtIndex(_ bits: CFBitVector!, _ index: CFIndex) -> CFBit { bits.bits[index] ? 1 : 0 }
public func CFBitVectorGetBits(_ bits: CFBitVector!, _ range: CFRange, _ bytes: UnsafeMutablePointer<UInt8>!) {
  for i in 0..<(range.length + 7) / 8 { bytes[i] = 0 }
  for i in 0..<range.length where bits.bits[range.location + i] { bytes[i / 8] |= 1 << (7 - UInt8(i % 8)) }
}
public func CFBitVectorContainsBit(_ bits: CFBitVector!, _ range: CFRange, _ bit: CFBit) -> Bool { bits.places(range, bit).first != nil }
public func CFBitVectorGetCountOfBit(_ bits: CFBitVector!, _ range: CFRange, _ bit: CFBit) -> CFIndex { bits.places(range, bit).reduce(0) { n, _ in n + 1 } }
public func CFBitVectorGetFirstIndexOfBit(_ bits: CFBitVector!, _ range: CFRange, _ bit: CFBit) -> CFIndex { bits.places(range, bit).first ?? kCFNotFound }
public func CFBitVectorGetLastIndexOfBit(_ bits: CFBitVector!, _ range: CFRange, _ bit: CFBit) -> CFIndex { bits.places(range, bit).last ?? kCFNotFound }
public func CFBitVectorSetCount(_ bits: CFMutableBitVector!, _ count: CFIndex) { if count < bits.bits.count { bits.bits.removeLast(bits.bits.count - count) } else { bits.bits += Array(repeating: false, count: count - bits.bits.count) } }
public func CFBitVectorSetBitAtIndex(_ bits: CFMutableBitVector!, _ index: CFIndex, _ bit: CFBit) { bits.bits[index] = bit != 0 }
public func CFBitVectorSetBits(_ bits: CFMutableBitVector!, _ range: CFRange, _ bit: CFBit) { for i in range.location..<range.location + range.length { bits.bits[i] = bit != 0 } }
public func CFBitVectorSetAllBits(_ bits: CFMutableBitVector!, _ bit: CFBit) { bits.bits = Array(repeating: bit != 0, count: bits.bits.count) }
public func CFBitVectorFlipBitAtIndex(_ bits: CFMutableBitVector!, _ index: CFIndex) { bits.bits[index].toggle() }
public func CFBitVectorFlipBits(_ bits: CFMutableBitVector!, _ range: CFRange) { for i in range.location..<range.location + range.length { bits.bits[i].toggle() } }

// MARK: Trees

public final class CFTree: _CFOwn, @unchecked Sendable {
  public override class var _cfTypeID: CFTypeID { 66 }
  fileprivate var context: CFTreeContext, info: CFInfo, children: [CFTree] = []
  fileprivate weak var parent: CFTree?
  fileprivate init(_ context: CFTreeContext) { self.context = context; info = CFTree.hold(context) }
  fileprivate static func hold(_ c: CFTreeContext) -> CFInfo { CFInfo(CFRunLoopTimerContext(version: 0, info: c.info, retain: c.retain, release: c.release, copyDescription: nil)) }
  fileprivate func insert(_ child: CFTree, _ at: Int) { children.insert(child, at: at); child.parent = self }
}
public func CFTreeGetTypeID() -> CFTypeID { CFTree._cfTypeID }
public func CFTreeCreate(_ allocator: CFAllocator!, _ context: UnsafePointer<CFTreeContext>!) -> CFTree! { CFTree(context.pointee) }
public func CFTreeGetContext(_ tree: CFTree!, _ context: UnsafeMutablePointer<CFTreeContext>!) { context.pointee = tree.context; context.pointee.info = tree.info.pointer }
public func CFTreeSetContext(_ tree: CFTree!, _ context: UnsafePointer<CFTreeContext>!) { tree.context = context.pointee; tree.info = CFTree.hold(context.pointee) }
public func CFTreeGetParent(_ tree: CFTree!) -> CFTree! { tree.parent }
public func CFTreeFindRoot(_ tree: CFTree!) -> CFTree! { var at = tree!; while let up = at.parent { at = up }; return at }
public func CFTreeGetFirstChild(_ tree: CFTree!) -> CFTree! { tree.children.first }
public func CFTreeGetNextSibling(_ tree: CFTree!) -> CFTree! { tree.parent.flatMap { up in up.children.firstIndex { $0 === tree }.flatMap { $0 + 1 < up.children.count ? up.children[$0 + 1] : nil } } }
public func CFTreeGetChildCount(_ tree: CFTree!) -> CFIndex { tree.children.count }
public func CFTreeGetChildAtIndex(_ tree: CFTree!, _ index: CFIndex) -> CFTree! { tree.children.indices.contains(index) ? tree.children[index] : nil }
public func CFTreeGetChildren(_ tree: CFTree!, _ children: UnsafeMutablePointer<Unmanaged<CFTree>?>!) { for (i, one) in tree.children.enumerated() { children[i] = .passUnretained(one) } }
public func CFTreeAppendChild(_ tree: CFTree!, _ child: CFTree!) { tree.insert(child, tree.children.count) }
public func CFTreePrependChild(_ tree: CFTree!, _ child: CFTree!) { tree.insert(child, 0) }
public func CFTreeInsertSibling(_ tree: CFTree!, _ sibling: CFTree!) { if let up = tree.parent, let at = up.children.firstIndex(where: { $0 === tree }) { up.insert(sibling, at + 1) } }
public func CFTreeRemove(_ tree: CFTree!) { if let up = tree.parent { tree.parent = nil; up.children.removeAll { $0 === tree } } }
public func CFTreeRemoveAllChildren(_ tree: CFTree!) { for one in tree.children { one.parent = nil }; tree.children = [] }
public func CFTreeApplyFunctionToChildren(_ tree: CFTree!, _ applier: (UnsafeRawPointer?, UnsafeMutableRawPointer?) -> Void, _ context: UnsafeMutableRawPointer!) { for one in tree.children { applier(Unmanaged.passUnretained(one).toOpaque(), context) } }
public func CFTreeSortChildren(_ tree: CFTree!, _ comparator: (UnsafeRawPointer?, UnsafeRawPointer?, UnsafeMutableRawPointer?) -> CFComparisonResult, _ context: UnsafeMutableRawPointer!) {
  tree.children.sort { comparator(Unmanaged.passUnretained($0).toOpaque(), Unmanaged.passUnretained($1).toOpaque(), context) == .compareLessThan }
}
