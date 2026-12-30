import ObjectiveC

/// The functions of FileHandle that throw, which work on the descriptor itself. GNUstep has only the older ones, which raise exceptions.
extension FileHandle {
  private func failed() -> any Error { NSError(domain: NSPOSIXErrorDomain, code: Int(errno), userInfo: nil) }
  private func checked<N: SignedInteger>(_ call: () -> N) throws -> N {
    while true {
      let n = call()
      if n >= 0 { return n }
      if errno != EINTR { throw failed() }
    }
  }
  public func read(upToCount count: Int) throws -> Data? {
    precondition(count >= 0)
    var data = Data()
    while data.count < count {
      var part = Data(count: min(count - data.count, 1 << 20)); let room = part.count
      let n = try part.withUnsafeMutableBytes { bytes in try checked { SimDarwin.read(fileDescriptor, bytes.baseAddress, room) } }
      if n == 0 { break }
      data.append(part.prefix(n))
    }
    return data.isEmpty && count > 0 ? nil : data
  }
  /// GNUstep's takes an unsigned int.
  public func readData(ofLength count: Int) -> Data { readData(ofLength: UInt32(clamping: count)) }
  public func readToEnd() throws -> Data? { try read(upToCount: .max) }
  public func write<T: DataProtocol>(contentsOf data: T) throws {
    for region in data.regions {
      try region.withUnsafeBytes { bytes in
        var done = 0
        while done < bytes.count { done += try checked { SimDarwin.write(fileDescriptor, bytes.baseAddress! + done, bytes.count - done) } }
      }
    }
  }
  public func offset() throws -> UInt64 { UInt64(try checked { lseek(fileDescriptor, 0, SEEK_CUR) }) }
  @discardableResult public func seekToEnd() throws -> UInt64 { UInt64(try checked { lseek(fileDescriptor, 0, SEEK_END) }) }
  public func synchronize() throws { _ = try checked { fsync(fileDescriptor) } }
  public func close() throws { closeFile() }
}

/// The versions of TLS, by their numbers in the protocol. Network has the same type.
public enum tls_protocol_version_t: UInt16, Sendable { case TLSv10 = 0x301, TLSv11, TLSv12, TLSv13, DTLSv10 = 0xfeff, DTLSv12 = 0xfefd }

extension FileManager { public var homeDirectoryForCurrentUser: URL { URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true) } }

// What CoreData and CloudKit ask of predicates. With Objective-C, NSPredicate and NSSortDescriptor can do all of it themselves.
public protocol _KeyValueReadable: AnyObject { func value(forKey key: String) -> Any? }
public protocol _PredicateComparable { var _predicateValue: AnyHashable { get } }
extension NSPredicate { public var _parsed: NSPredicate { self }; public var _format: String { predicateFormat } }
extension NSSortDescriptor { public func _order(_ a: Any, _ b: Any) -> ComparisonResult { compare(a, to: b) } }
