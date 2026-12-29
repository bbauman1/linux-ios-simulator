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
