import Foundation

// `Unmanaged.passUnretained(url as CFURL)` is common in code that fills the structures of Audio Toolbox and Core Text. On Apple's systems
// the object lives on, because the URL keeps it or an autorelease pool does. Here the cast makes a new object that nothing would hold,
// so the last few are kept for a while.
private final class Recent: @unchecked Sendable {
  private let lock = NSLock(); private var kept = [AnyObject?](repeating: nil, count: 64), next = 0
  func keep(_ object: AnyObject) {
    let old: AnyObject? = lock.withLock { defer { next = (next + 1) % kept.count }; let old = kept[next]; kept[next] = object; return old }
    withExtendedLifetime(old) {}  // ends outside the lock
  }
}
private let recent = Recent()
private func lasting<T: AnyObject>(_ object: T) -> Unmanaged<T> { recent.keep(object); return Unmanaged.passUnretained(object) }
extension Unmanaged where Instance == NSURL { public static func passUnretained(_ value: NSURL) -> Unmanaged<NSURL> { lasting(value) } }
extension Unmanaged where Instance == NSString { public static func passUnretained(_ value: NSString) -> Unmanaged<NSString> { lasting(value) } }
extension Unmanaged where Instance == NSNumber { public static func passUnretained(_ value: NSNumber) -> Unmanaged<NSNumber> { lasting(value) } }
extension Unmanaged where Instance == NSArray { public static func passUnretained(_ value: NSArray) -> Unmanaged<NSArray> { lasting(value) } }
extension Unmanaged where Instance == NSDictionary { public static func passUnretained(_ value: NSDictionary) -> Unmanaged<NSDictionary> { lasting(value) } }
