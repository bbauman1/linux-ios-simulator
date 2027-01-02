// Swift conveniences on Foundation's collection classes.
import FoundationEssentials
import ObjectiveC

/// Walks any NSEnumerator, or whatever else `for … in` of Objective-C can walk.
public struct NSFastEnumerationIterator: IteratorProtocol {
  let source: NSEnumerator?
  private var walk: Walk?
  init(source: NSEnumerator?) { self.source = source }
  public init(_ enumerable: any NSFastEnumeration) { source = enumerable as? NSEnumerator; if source == nil { walk = Walk(enumerable) } }
  public mutating func next() -> Any? { walk.map { $0.next() } ?? source?.nextObject() }

  /// Asks for some objects at a time. They belong to the collection, or to the autorelease pool.
  private final class Walk {
    let collection: any NSFastEnumeration
    let state = UnsafeMutablePointer<NSFastEnumerationState>.allocate(capacity: 1), room = UnsafeMutablePointer<AnyObject?>.allocate(capacity: 16)
    var index = 0, count = 0, ended = false
    init(_ collection: any NSFastEnumeration) {
      self.collection = collection
      memset(state, 0, MemoryLayout<NSFastEnumerationState>.size); room.initialize(repeating: nil, count: 16)
    }
    // The collection writes into the room without retaining, so nothing is released here.
    deinit { state.deallocate(); room.deallocate() }
    func next() -> Any? {
      if index == count, !ended {
        index = 0; count = Int(collection.countByEnumerating(with: state, objects: AutoreleasingUnsafeMutablePointer(room), count: 16)); ended = count == 0
      }
      guard !ended, let items = state.pointee.itemsPtr else { return nil }
      defer { index += 1 }
      return UnsafeRawPointer(items).loadUnaligned(fromByteOffset: index * MemoryLayout<UnsafeRawPointer>.stride, as: UnsafeRawPointer?.self).map { Unmanaged<AnyObject>.fromOpaque($0).takeUnretainedValue() }  // GNUstep keeps an array right behind its 4-byte count
    }
  }
}
extension NSEnumerator: @retroactive Sequence {
  public func makeIterator() -> NSFastEnumerationIterator { .init(source: self) }
}
extension NSArray: @retroactive Sequence {
  public func makeIterator() -> NSFastEnumerationIterator { .init(source: objectEnumerator()) }
}
extension NSOrderedSet: @retroactive Sequence {
  public func makeIterator() -> NSFastEnumerationIterator { .init(source: objectEnumerator()) }
}
extension NSSet: @retroactive Sequence {
  public func makeIterator() -> NSFastEnumerationIterator { .init(source: objectEnumerator()) }
}
extension NSDictionary: @retroactive Sequence {
  public struct Iterator: IteratorProtocol {
    let dictionary: NSDictionary
    let keys: NSEnumerator?
    public mutating func next() -> (key: Any, value: Any)? {
      guard let key = keys?.nextObject(), let value = dictionary.object(forKey: key) else { return nil }
      return (key, value)
    }
  }
  public func makeIterator() -> Iterator { Iterator(dictionary: self, keys: keyEnumerator()) }
}
extension NSArray: @retroactive ExpressibleByArrayLiteral {
  public required convenience init(arrayLiteral elements: Any...) {
    self.init(array: elements)
  }
}
extension NSString: @retroactive ExpressibleByStringLiteral {
  public required convenience init(stringLiteral value: String) { self.init(string: value) }
}
extension NSDictionary {
  @objc open subscript(key: Any) -> Any? { @objc(_swift_objectForKeyedSubscript:) get { object(forKey: key) } }
}
extension NSMutableDictionary {
  /// A key from Swift is copied by the dictionary, as Objective-C does with any key.
  @objc open override subscript(key: Any) -> Any? {
    @objc(_swift_objectForKeyedSubscript:) get { object(forKey: key) }
    @objc(_swift_setObject:forKeyedSubscript:) set { if let newValue { setObject(newValue, forKey: key as AnyObject as! NSCopying) } else { removeObject(forKey: key) } }
  }
}

extension NSFastEnumeration {
  /// Everything in it, for our versions of Apple's frameworks
  public var _items: [Any] {
    var state = NSFastEnumerationState(), all: [Any] = []
    let room = UnsafeMutablePointer<Unmanaged<AnyObject>?>.allocate(capacity: 16); defer { room.deallocate() }
    while true {
      let count = countByEnumerating(with: &state, objects: AutoreleasingUnsafeMutablePointer(UnsafeMutableRawPointer(room).assumingMemoryBound(to: AnyObject?.self)), count: 16)
      guard count > 0, let items = state.itemsPtr else { return all }
      for i in 0..<Int(count) { if let item = items[i] { all.append(item as Any) } }
    }
  }
}

extension NSDictionary: @retroactive ExpressibleByDictionaryLiteral {
  public required convenience init(dictionaryLiteral elements: (Any, Any)...) {
    self.init(objects: elements.map(\.1), forKeys: elements.map(\.0))
  }
}
/// Through a protocol, because an initializer of the class would be required in subclasses, and these couldn't override it.
public protocol _SetFromLiteral: ExpressibleByArrayLiteral where ArrayLiteralElement == Any {}
extension NSSet: _SetFromLiteral {}
extension NSOrderedSet: _SetFromLiteral {}
extension _SetFromLiteral where Self: NSSet { public init(arrayLiteral elements: Any...) { self = unsafeDowncast(aSet(elements), to: Self.self) } }
extension _SetFromLiteral where Self: NSOrderedSet { public init(arrayLiteral elements: Any...) { self = unsafeDowncast(anOrderedSet(elements), to: Self.self) } }
private func aSet(_ elements: [Any]) -> NSMutableSet { NSMutableSet(array: elements) }
private func anOrderedSet(_ elements: [Any]) -> NSMutableOrderedSet { NSMutableOrderedSet(array: elements) }

// The bytes of an NSData, as in Apple's Foundation
extension NSData: @retroactive DataProtocol {
  @nonobjc public var startIndex: Int { 0 }
  @nonobjc public var endIndex: Int { length }
  @nonobjc public subscript(position: Int) -> UInt8 { bytes.load(fromByteOffset: position, as: UInt8.self) }
  @nonobjc public subscript(range: Range<Int>) -> Slice<NSData> { Slice(base: self, bounds: range) }
  @nonobjc public var regions: CollectionOfOne<Data> { CollectionOfOne(self as Data) }
}

/// What a NSOrderedCollectionDifference keeps for Swift.
private final class DifferenceBox<T>: NSObject { let value: T; init(_ value: T) { self.value = value } }
private typealias DifferenceChange = (offset: Int, element: Any, other: Int?, inserts: Bool)
extension CollectionDifference: @retroactive _ObjectiveCBridgeable {
  public func _bridgeToObjectiveC() -> NSOrderedCollectionDifference {
    let changes: [DifferenceChange] = map { switch $0 { case .insert(let o, let e, let a): (o, e, a, true); case .remove(let o, let e, let a): (o, e, a, false) } }
    return NSOrderedCollectionDifference(simChanges: DifferenceBox(changes), any: !changes.isEmpty)
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: NSOrderedCollectionDifference, result: inout Self?) -> Bool {
    var all: [Change] = []
    guard let box = source.simChanges as? DifferenceBox<[DifferenceChange]> else { return false }
    for c in box.value {
      guard let e = c.element as? ChangeElement else { return false }
      all.append(c.inserts ? .insert(offset: c.offset, element: e, associatedWith: c.other) : .remove(offset: c.offset, element: e, associatedWith: c.other))
    }
    result = Self(all); return result != nil
  }
  public static func _forceBridgeFromObjectiveC(_ source: NSOrderedCollectionDifference, result: inout Self?) {
    precondition(_conditionallyBridgeFromObjectiveC(source, result: &result), "a difference of other things")
  }
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSOrderedCollectionDifference?) -> Self {
    var result: Self?
    if let source { _forceBridgeFromObjectiveC(source, result: &result) }
    return result ?? Self([])!
  }
}
