// Swift conveniences on Foundation's collection classes.
import FoundationEssentials
import ObjectiveC

/// Walks any NSEnumerator.
public struct NSFastEnumerationIterator: IteratorProtocol {
  let source: NSEnumerator?
  public mutating func next() -> Any? { source?.nextObject() }
}
extension NSArray: @retroactive Sequence {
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
