// Compile this file into every Swift module that imports Foundation, next to FoundationAdditions as an implicit import.
// Linux Foundation declares these names too, but they crash or do nothing. A module's own declaration wins over imported ones,
// so with this file the working versions are found. All are nonisolated, for apps whose code is on the main actor by default.
// Members are public, because a class of Foundation can fulfil a public protocol of the module with them, as OperationQueue does in Kingfisher.
// Foundation's types are written with its name, because an app may have a type of its own called Notification or Timer.
import Foundation
import FoundationAdditions

public typealias PersonNameComponentsFormatter = FoundationAdditions.PersonNameComponentsFormatter
public typealias NSExpression = FoundationAdditions.NSExpression
public typealias NSComparisonPredicate = FoundationAdditions.NSComparisonPredicate

@usableFromInline
nonisolated func NSLocalizedString(_ key: String, tableName: String? = nil, bundle: Foundation.Bundle = Foundation.Bundle.main, value: String = "", comment: String) -> String {
  simulatorLocalizedString(key, tableName, bundle, value)
}
extension String {
  public nonisolated static func localizedStringWithFormat(_ format: String, _ arguments: any CVarArg...) -> String { simulatorFormat(format, Foundation.Locale.current, arguments) }
  public nonisolated init(format: __shared String, _ arguments: any CVarArg...) { self = simulatorFormat(format, nil, arguments) }
  public nonisolated init(format: __shared String, locale: __shared Foundation.Locale?, _ arguments: any CVarArg...) { self = simulatorFormat(format, locale, arguments) }
  public nonisolated init(format: __shared String, arguments: __shared [any CVarArg]) { self = simulatorFormat(format, nil, arguments) }
  public nonisolated init(format: __shared String, locale: __shared Foundation.Locale?, arguments: __shared [any CVarArg]) { self = simulatorFormat(format, locale, arguments) }
}
extension Foundation.Bundle {
#if !OVERRIDES_LOCALIZED_STRING  // set by simbuild, as for queues below
  public nonisolated func localizedString(forKey key: String, value: String?, table: String?) -> String { simulatorLocalizedString(key, table, self, value ?? "") }
#endif
  public nonisolated var preferredLocalizations: [String] { simulatorLanguages(of: self) }
  public nonisolated static func preferredLocalizations(from available: [String]) -> [String] { simulatorLanguages(from: available, for: nil) }
  public nonisolated static func preferredLocalizations(from available: [String], forPreferences wanted: [String]?) -> [String] { simulatorLanguages(from: available, for: wanted) }
}
extension Foundation.Bundle {
  /// What `#bundle` stands for in a module without a resource bundle of its own: the framework or app that holds the code.
  nonisolated static func _simOwn(_ code: UnsafeRawPointer) -> Foundation.Bundle { simulatorBundle(code) }
}
extension Foundation.URL {
  public nonisolated func resourceValues(forKeys keys: Swift.Set<Foundation.URLResourceKey>) throws -> Foundation.URLResourceValues { try simulatorResourceValues(self, keys) }
}

// Apple says that queues run their blocks elsewhere, so a block doesn't take on the main actor from the code around it, and in Swift 5
// a call to the main actor in one is a warning. Linux doesn't say so: there such a call is an error, or a crash at run time.
extension DispatchQueue {
  @usableFromInline
  @preconcurrency nonisolated func async(group: DispatchGroup? = nil, qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [],
                                         execute work: @escaping @Sendable @convention(block) () -> Void) {
    let item = DispatchWorkItem(qos: qos, flags: flags, block: work)
    if let group { async(group: group, execute: item) } else { async(execute: item) }
  }
  @usableFromInline
  @preconcurrency nonisolated func asyncAfter(deadline: DispatchTime, qos: DispatchQoS = .unspecified, flags: DispatchWorkItemFlags = [],
                                              execute work: @escaping @Sendable @convention(block) () -> Void) {
    asyncAfter(deadline: deadline, execute: DispatchWorkItem(qos: qos, flags: flags, block: work))
  }
}

// A number on Apple, a structure on Linux. For code that makes its own files with funopen.
typealias fpos_t = Int64

// The phone's names of the network's interfaces
@usableFromInline nonisolated func getifaddrs(_ list: UnsafeMutablePointer<UnsafeMutablePointer<ifaddrs>?>!) -> Int32 { _getifaddrs(list) }
@usableFromInline nonisolated func if_nametoindex(_ name: UnsafePointer<CChar>!) -> UInt32 { _if_nametoindex(name) }

// Apple's headers don't say whether these can give nothing, so code uses what they give without unwrapping it.
@usableFromInline nonisolated func localtime(_ time: UnsafePointer<time_t>!) -> UnsafeMutablePointer<tm>! { Foundation.localtime(time) }
@usableFromInline nonisolated func gmtime(_ time: UnsafePointer<time_t>!) -> UnsafeMutablePointer<tm>! { Foundation.gmtime(time) }
@usableFromInline @discardableResult nonisolated func strftime(_ text: UnsafeMutablePointer<CChar>!, _ size: Int, _ format: UnsafePointer<CChar>!, _ time: UnsafePointer<tm>!) -> Int { Foundation.strftime(text, size, format, time) }
@usableFromInline @discardableResult nonisolated func mktime(_ time: UnsafeMutablePointer<tm>!) -> time_t { Foundation.mktime(time) }

// Apple's Foundation brings the C library along.
@usableFromInline nonisolated var AI_DEFAULT: Int32 { Foundation.AI_V4MAPPED | Foundation.AI_ADDRCONFIG }
@usableFromInline @discardableResult nonisolated func memset_s(_ target: UnsafeMutableRawPointer!, _ size: Int, _ value: Int32, _ count: Int) -> Int32 {
  guard let target, count <= size else { return 22 }
  for i in 0..<count { target.storeBytes(of: UInt8(truncatingIfNeeded: value), toByteOffset: i, as: UInt8.self) }
  return 0
}

@usableFromInline @discardableResult nonisolated func dlclose(_ library: UnsafeMutableRawPointer!) -> Int32 { Foundation.dlclose(library) }

// Linux Foundation marks these as unavailable. Its URLSession never asks for them, so code that handles them compiles and does not run.
@usableFromInline nonisolated let NSURLAuthenticationMethodServerTrust = "NSURLAuthenticationMethodServerTrust"
@usableFromInline nonisolated let NSURLAuthenticationMethodClientCertificate = "NSURLAuthenticationMethodClientCertificate"

// Apple's versions are older than Swift's rules for concurrency. Code in Swift 5 that touches the main actor in these blocks gets a warning there,
// and an error from Linux's.
extension Foundation.NotificationCenter {
  @preconcurrency
  public nonisolated func addObserver(forName name: Foundation.Notification.Name?, object: Any?, queue: Foundation.OperationQueue?, using block: @escaping @Sendable (Foundation.Notification) -> Void) -> any NSObjectProtocol {
    simulatorObserver(self, name, object, queue, block)
  }
}
extension Foundation.Timer {
  @preconcurrency
  public nonisolated convenience init(timeInterval interval: Foundation.TimeInterval, repeats: Bool, block: @escaping @Sendable (Foundation.Timer) -> Void) {
    self.init(fire: Foundation.Date(timeIntervalSinceNow: interval), interval: interval, repeats: repeats, block: block)
  }
}
// simbuild sets these for modules that give OperationQueue a public protocol, or have a queue of their own that overrides this.
#if !SIM_OWN_OPERATION_QUEUE && !OVERRIDES_ADD_OPERATION
extension Foundation.OperationQueue {
  @preconcurrency
  public nonisolated func addOperation(_ block: @escaping @Sendable () -> Void) { addOperation(Foundation.BlockOperation(block: block)) }
}
#endif
extension Foundation.RunLoop {
  @preconcurrency
  public nonisolated func perform(_ block: @escaping @Sendable () -> Void) { simulatorPerform(self, block) }
}

// `numbers.map(NSNumber.init)`: Apple's compiler takes init(value:). Foundation for Linux has these too, as equals, so nothing decides between them.
extension NSNumber {
  @_disfavoredOverload public nonisolated convenience init(integerLiteral value: Int) { self.init(value: value) }
  @_disfavoredOverload public nonisolated convenience init(floatLiteral value: Double) { self.init(value: value) }
  @_disfavoredOverload public nonisolated convenience init(booleanLiteral value: Bool) { self.init(value: value) }
}

// Swift 6 refuses Glibc's variables. Apple's module has them like this.
@usableFromInline nonisolated var stdin: UnsafeMutablePointer<FILE> { simulatorStream(0) }
@usableFromInline nonisolated var stdout: UnsafeMutablePointer<FILE> { simulatorStream(1) }
@usableFromInline nonisolated var stderr: UnsafeMutablePointer<FILE> { simulatorStream(2) }
extension Foundation.FileManager {
  @discardableResult public nonisolated func replaceItemAt(_ originalItemURL: Foundation.URL, withItemAt newItemURL: Foundation.URL, backupItemName: String? = nil, options: Foundation.FileManager.ItemReplacementOptions = []) throws -> Foundation.URL? {
    try simulatorReplaceItem(self, originalItemURL, newItemURL, backupItemName, options); return originalItemURL
  }
}
@discardableResult @usableFromInline nonisolated func setsockopt(_ socket: Int32, _ level: Int32, _ name: Int32, _ value: UnsafeRawPointer!, _ size: socklen_t) -> Int32 { simulatorSetSocketOption(socket, level, name, value, size) }
@discardableResult @usableFromInline nonisolated func getsockopt(_ socket: Int32, _ level: Int32, _ name: Int32, _ value: UnsafeMutableRawPointer!, _ size: UnsafeMutablePointer<socklen_t>!) -> Int32 { simulatorGetSocketOption(socket, level, name, value, size) }
extension Foundation.Progress {
  /// Swift's own can't be set, and are always empty.
  public nonisolated var localizedDescription: String! { get { simulatorProgressText(self, more: false) } set { simulatorSetProgressText(self, newValue, more: false) } }
  public nonisolated var localizedAdditionalDescription: String! { get { simulatorProgressText(self, more: true) } set { simulatorSetProgressText(self, newValue, more: true) } }
}

// For Glibc these are an enum's cases, although its getrusage takes a number, as Apple's does.
nonisolated let RUSAGE_SELF: Int32 = 0, RUSAGE_CHILDREN: Int32 = -1
