import Foundation

// What Objective-C does while an app runs, for the source rewriter in uikit-bridge/ (simrewrite). Apps don't call these themselves.

nonisolated(unsafe) private let missing: pthread_key_t = { var key = pthread_key_t(); pthread_key_create(&key, nil); return key }()
/// The default of an optional method in a protocol says that it ran, so nobody implements the method.
public func _simMissing(_ name: StaticString = #function) { pthread_setspecific(missing, name.utf8Start) }
/// Calls an optional method. The result is nil if only its default is there. The name tells it from other optional methods that the called one asks for.
@discardableResult
public func _simOptional<T>(_ name: StaticString, _ call: @autoclosure () throws -> T?) rethrows -> T? {
  pthread_setspecific(missing, nil)
  let result = try call()
  guard let ran = pthread_getspecific(missing) else { return result }
  pthread_setspecific(missing, nil)
  return strcmp(ran.assumingMemoryBound(to: CChar.self), UnsafeRawPointer(name.utf8Start).assumingMemoryBound(to: CChar.self)) == 0 ? nil : result
}
/// What a method returns that nobody implements. Objective-C programs see zeros then, and so does whoever doesn't ask for nil.
public func _simNothing<T>() -> T {
  if let none = Any?.none as? T { return none }
  return withUnsafeTemporaryAllocation(byteCount: max(1, MemoryLayout<T>.size), alignment: MemoryLayout<T>.alignment) {
    $0.initializeMemory(as: UInt8.self, repeating: 0)
    return $0.baseAddress!.assumingMemoryBound(to: T.self).move()
  }
}
/// The rewriter puts this in place of NSClassFromString. Classes of Apple's frameworks have no module in their names there.
public func _simClass(_ name: String) -> AnyClass? {
  if let found = NSClassFromString(name) { return found }
  guard !name.isEmpty, !name.contains(".") else { return nil }
  for module in ["UIKit", "MapKit", "WebKit", "AVKit", "AVFoundation", "QuartzCore", "SpriteKit", "SceneKit", "MetalKit", "PhotosUI", "CoreLocation"] {
    if let found = NSClassFromString(module + "." + name) { return found }
  }
  return nil
}
/// What simrewrite makes of `error as CVarArg`.
public func _simArgument(_ value: Any?) -> any CVarArg {
    guard let value else { return "(null)" as NSString }
    return value as? any CVarArg ?? "\(value)" as NSString
}
/// What simrewrite makes of `type.init()` for a type that is only known to be some kind of NSObject. Swift can't call an initializer that the type
/// may not have, so this gives a plain object.
public func _simMake(_ type: NSObject.Type) -> NSObject { NSObject() }
/// What simrewrite makes of `type.isSubclass(of: other)`. As at Apple, a class counts as one of itself.
public func _simIsSubclass(_ type: AnyClass, _ other: AnyClass) -> Bool {
    var next: AnyClass? = type
    while let one = next { if one == other { return true }; next = _getSuperclass(one) }
    return false
}
/// Numbers are objects at Apple, so AnyObject has their members there.
public func _simNumber(_ object: Any?) -> NSNumber? { object as? NSNumber }

/// NSString and String are the same at Apple where a cast says so.
extension NSString { public var _simString: String { String(describing: self) } }
extension String { public var _simString: String { self } }
extension Dictionary where Key == NSString { public var _simStrings: [String: Any] { reduce(into: [:]) { $0[$1.key._simString] = $1.value } } }
extension Dictionary where Key == String { public var _simStrings: [String: Any] { self } }
public func _simError<T: NSError>(domain: String, code: Int, userInfo: [String: Any]?) -> T {
  let error = NSError(domain: domain, code: code, userInfo: userInfo)
  guard let it = error as? T else { fatalError("\(T.self) can't be made from a domain and a code here") }
  return it
}
/// Apple's takes optional pointers, as those in OptionalPointers.swift.
@_disfavoredOverload @discardableResult
public func memcpy(_ to: UnsafeMutableRawPointer!, _ from: UnsafeRawPointer!, _ count: Int) -> UnsafeMutableRawPointer! {
  UnsafeMutableRawBufferPointer(start: to, count: count).copyMemory(from: UnsafeRawBufferPointer(start: from, count: count)); return to
}
