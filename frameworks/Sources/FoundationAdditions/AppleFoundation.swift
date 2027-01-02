import Foundation
import Glibc
@_exported import Observation

// Small things that Apple's Foundation has, or shows from the modules below it. Names that Darwin has too are disfavored.

public let NSURLSessionDownloadTaskResumeData = "NSURLSessionDownloadTaskResumeData"

/// Foundation of iOS 18.
public let NSFoundationVersionNumber = 3208.0
public let NSFoundationVersionNumber_iOS_8_0 = 1140.11, NSFoundationVersionNumber_iOS_8_1 = 1141.1, NSFoundationVersionNumber_iOS_8_2 = 1142.14, NSFoundationVersionNumber_iOS_8_3 = 1144.17
public let NSFoundationVersionNumber_iOS_8_4 = 1144.17, NSFoundationVersionNumber_iOS_8_x_Max = 1199.0, NSFoundationVersionNumber_iOS_9_0 = 1240.1, NSFoundationVersionNumber_iOS_9_x_Max = 1299.0

extension URL {
  /// There are no files that wait in iCloud, so this is the same as checking the file.
  public func checkPromisedItemIsReachable() throws -> Bool { try checkResourceIsReachable() }
}

// Linux has no length in its socket addresses. What is written is ignored.
extension sockaddr { @_disfavoredOverload public var sa_len: UInt8 { get { Int32(sa_family) == AF_INET6 ? 28 : Int32(sa_family) == AF_UNIX ? 110 : UInt8(MemoryLayout<Self>.size) } set {} } }
extension sockaddr_in { @_disfavoredOverload public var sin_len: UInt8 { get { UInt8(MemoryLayout<Self>.size) } set {} } }
extension sockaddr_in6 { @_disfavoredOverload public var sin6_len: UInt8 { get { UInt8(MemoryLayout<Self>.size) } set {} } }
extension sockaddr_un { @_disfavoredOverload public var sun_len: UInt8 { get { UInt8(MemoryLayout<Self>.size) } set {} } }
extension sockaddr_storage { @_disfavoredOverload public var ss_len: UInt8 { get { UInt8(clamping: MemoryLayout<Self>.size) } set {} } }

extension addrinfo {
  /// Darwin has the name before the address.
  @_disfavoredOverload
  public init(ai_flags: Int32, ai_family: Int32, ai_socktype: Int32, ai_protocol: Int32, ai_addrlen: socklen_t, ai_canonname: UnsafeMutablePointer<CChar>!, ai_addr: UnsafeMutablePointer<sockaddr>!, ai_next: UnsafeMutablePointer<addrinfo>!) {
    self.init(ai_flags: ai_flags, ai_family: ai_family, ai_socktype: ai_socktype, ai_protocol: ai_protocol, ai_addrlen: ai_addrlen, ai_addr: ai_addr, ai_canonname: ai_canonname, ai_next: ai_next)
  }
}
/// Linux can't change a link's own permissions, and the C library says so. Apple's systems can, and code that unpacks archives
/// gives up on an error. Nothing reads a link's permissions, so it counts as done. The linker finds this before the C library's.
@_cdecl("lchmod") public func _simLchmod(_ path: UnsafePointer<CChar>, _ mode: mode_t) -> Int32 {
  let result = fchmodat(AT_FDCWD, path, mode, AT_SYMLINK_NOFOLLOW); return result != 0 && errno == EOPNOTSUPP ? 0 : result
}
/// What an app may still use. Zero in Apple's simulator. The module os has it too.
@_disfavoredOverload
public func os_proc_available_memory() -> Int { 0 }
/// Compares in a time that doesn't tell where the bytes differ: 0 if they are the same. Darwin has it too, in C.
@_disfavoredOverload public func timingsafe_bcmp(_ a: UnsafeRawPointer!, _ b: UnsafeRawPointer!, _ count: Int) -> Int32 {
  var found: UInt8 = 0
  for i in 0..<count { found |= a.load(fromByteOffset: i, as: UInt8.self) ^ b.load(fromByteOffset: i, as: UInt8.self) }
  return found == 0 ? 0 : 1
}

// MARK: Compressed data
extension NSData {
  public enum CompressionAlgorithm: Int, Sendable {
    case lzfse = 0, lz4, lzma, zlib
    fileprivate var number: UInt32 { switch self { case .lzfse: 0x801; case .lz4: 0x100; case .lzma: 0x306; case .zlib: 0x205 } }
  }
  fileprivate typealias Work = @convention(c) (UnsafeMutablePointer<UInt8>, Int, UnsafePointer<UInt8>, Int, UnsafeMutableRawPointer?, UInt32) -> Int
  /// These are in libCompression.so, which is next to this library.
  nonisolated(unsafe) private static let library = dlopen("libCompression.so", RTLD_NOW)
  fileprivate func converted(_ function: String, _ algorithm: CompressionAlgorithm, room: Int, _ code: CocoaError.Code) throws -> Data {
    guard let library = Self.library, let symbol = dlsym(library, function) else { throw CocoaError(code) }
    let work = unsafeBitCast(symbol, to: Work.self), source = (bytes as UnsafeRawPointer?)?.assumingMemoryBound(to: UInt8.self) ?? UnsafePointer(bitPattern: 1)!
    var room = room
    while room <= 1 << 32 {
      var result = Data(count: room)
      let count = result.withUnsafeMutableBytes { work($0.baseAddress!.assumingMemoryBound(to: UInt8.self), room, source, length, nil, algorithm.number) }
      if count == 0 { throw CocoaError(code) }
      if count < room { return result.prefix(count) }
      room *= 4   // A full buffer may mean that there was more.
    }
    throw CocoaError(code)
  }
  /// `.zlib` is raw DEFLATE without a header, as on Apple's systems.
  public func compressed(using algorithm: CompressionAlgorithm) throws -> NSData {
    try converted("compression_encode_buffer", algorithm, room: length + length / 8 + 256, .init(rawValue: 5376)) as NSData
  }
  public func decompressed(using algorithm: CompressionAlgorithm) throws -> NSData {
    try converted("compression_decode_buffer", algorithm, room: Swift.max(4096, length * 4), .init(rawValue: 5377)) as NSData
  }
}
extension NSMutableData {
  public func compress(using algorithm: CompressionAlgorithm) throws { setData(try compressed(using: algorithm) as Data) }
  public func decompress(using algorithm: CompressionAlgorithm) throws { setData(try decompressed(using: algorithm) as Data) }
}

// MARK: Names of classes and defaults by key
#if !SIM_OBJC_RUNTIME   // With the Objective-C runtime, all of this is there.

/// For a generic type that Apple's Foundation knows to be a class, but that Linux can't tell apart from others.
@_disfavoredOverload
public func NSStringFromClass(_ type: Any.Type) -> String { _simNameOfClass(type) }
/// What simbuild calls in place of NSStringFromClass
public func _simNameOfClass(_ type: Any.Type) -> String {
  // Foundation's own stops the app for classes inside other types. Apple gives those a mangled name.
  let name = String(reflecting: type)
  guard let one = type as? AnyClass else { return name }
  return name.contains { "(<".contains($0) } || name.filter { $0 == "." }.count > 1 ? "_Tt" + (_mangledTypeName(type) ?? name) : Foundation.NSStringFromClass(one)
}

extension UserDefaults {
  public func value(forKey key: String) -> Any? { object(forKey: key) }
  public func setValue(_ value: Any?, forKey key: String) { if let value { set(value, forKey: key) } else { removeObject(forKey: key) } }
}

/// The bytes of an instance, without what it points to. Apple's Foundation brings the functions of the Objective-C runtime along.
public func class_getInstanceSize(_ cls: AnyClass?) -> Int {
  // Where Swift's own record of a class has it on Linux: after two pointers and two 32-bit numbers
  cls.map { Int(unsafeBitCast($0, to: UnsafeRawPointer.self).load(fromByteOffset: 24, as: UInt32.self)) } ?? 0
}
#endif
