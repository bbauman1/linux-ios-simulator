import Foundation

// Stored properties for extensions. The generated names of our frameworks use them for settings of classes that are written by hand.

private final class Bag { weak var owner: AnyObject?; var values: [String: Any] = [:]; init(_ owner: AnyObject) { self.owner = owner } }
private struct Weak { weak var object: AnyObject? }
private let lock = NSLock()
private nonisolated(unsafe) var bags: [ObjectIdentifier: Bag] = [:], full = 64

public func _simKept<T>(_ owner: AnyObject, _ name: String) -> T? {
  lock.withLock { guard let bag = bags[ObjectIdentifier(owner)], bag.owner === owner, let value = bag.values[name] else { return nil }; return (value as? Weak).map { $0.object as? T } ?? (value as? T) }
}
public func _simKeep<T>(_ owner: AnyObject, _ name: String, _ value: T, weak: Bool = false) {
  lock.withLock {
    let id = ObjectIdentifier(owner); var bag = bags[id]
    // An object that is gone can have had the same address.
    if bag?.owner !== owner { bag = Bag(owner); bags[id] = bag; if bags.count > full { bags = bags.filter { $0.value.owner != nil }; full = max(64, bags.count * 2) } }
    bag!.values[name] = weak ? Weak(object: value as AnyObject) : value
  }
}

/// What `URLResourceKey.fileProtectionKey` takes. Files aren't encrypted here.
public struct URLFileProtection: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let none = Self(rawValue: "NSURLFileProtectionNone"), complete = Self(rawValue: "NSURLFileProtectionComplete")
  public static let completeUnlessOpen = Self(rawValue: "NSURLFileProtectionCompleteUnlessOpen")
  public static let completeUntilFirstUserAuthentication = Self(rawValue: "NSURLFileProtectionCompleteUntilFirstUserAuthentication")
  public static let completeWhenUserInactive = Self(rawValue: "NSURLFileProtectionCompleteWhenUserInactive")
}
