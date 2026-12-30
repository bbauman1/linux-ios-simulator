import Foundation

// Optional methods of protocols that are written in Swift, such as MapKit's. Both compilers use this file.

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
