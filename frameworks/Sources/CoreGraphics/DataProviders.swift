import Foundation

// Data that an app hands over piece by piece, as from a file that it decrypts. Apple's reads what it needs, when it needs it. Here all
// of it is read at once, when the provider is made, and `releaseInfo` is called right after.
public typealias CGDataProviderGetBytesCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer, Int) -> Int
public typealias CGDataProviderSkipForwardCallback = @convention(c) (UnsafeMutableRawPointer?, off_t) -> off_t
public typealias CGDataProviderRewindCallback = @convention(c) (UnsafeMutableRawPointer?) -> Void
public typealias CGDataProviderGetBytePointerCallback = @convention(c) (UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public typealias CGDataProviderReleaseBytePointerCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeRawPointer) -> Void
public typealias CGDataProviderGetBytesAtPositionCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer, off_t, Int) -> Int
public typealias CGDataProviderReleaseInfoCallback = @convention(c) (UnsafeMutableRawPointer?) -> Void

public struct CGDataProviderSequentialCallbacks {
  public var version: UInt32 = 0, getBytes: CGDataProviderGetBytesCallback?, skipForward: CGDataProviderSkipForwardCallback?
  public var rewind: CGDataProviderRewindCallback?, releaseInfo: CGDataProviderReleaseInfoCallback?
  public init() {}
  public init(version: UInt32, getBytes: CGDataProviderGetBytesCallback?, skipForward: CGDataProviderSkipForwardCallback?, rewind: CGDataProviderRewindCallback?, releaseInfo: CGDataProviderReleaseInfoCallback?) {
    self.version = version; self.getBytes = getBytes; self.skipForward = skipForward; self.rewind = rewind; self.releaseInfo = releaseInfo
  }
  func read(_ info: UnsafeMutableRawPointer?) -> Data? {
    defer { releaseInfo?(info) }
    guard let getBytes else { return nil }
    var all = Data(), part = [UInt8](repeating: 0, count: 1 << 16)
    while case let count = part.withUnsafeMutableBytes({ getBytes(info, $0.baseAddress!, $0.count) }), count > 0 { all.append(contentsOf: part[..<min(count, part.count)]) }
    return all
  }
}
public struct CGDataProviderDirectCallbacks {
  public var version: UInt32 = 0, getBytePointer: CGDataProviderGetBytePointerCallback?, releaseBytePointer: CGDataProviderReleaseBytePointerCallback?
  public var getBytesAtPosition: CGDataProviderGetBytesAtPositionCallback?, releaseInfo: CGDataProviderReleaseInfoCallback?
  public init() {}
  public init(version: UInt32, getBytePointer: CGDataProviderGetBytePointerCallback?, releaseBytePointer: CGDataProviderReleaseBytePointerCallback?, getBytesAtPosition: CGDataProviderGetBytesAtPositionCallback?, releaseInfo: CGDataProviderReleaseInfoCallback?) {
    self.version = version; self.getBytePointer = getBytePointer; self.releaseBytePointer = releaseBytePointer; self.getBytesAtPosition = getBytesAtPosition; self.releaseInfo = releaseInfo
  }
  func read(_ info: UnsafeMutableRawPointer?, _ size: off_t) -> Data? {
    defer { releaseInfo?(info) }
    guard size >= 0 else { return nil }
    if let bytes = getBytePointer?(info) { defer { releaseBytePointer?(info, bytes) }; return Data(bytes: bytes, count: Int(size)) }
    guard let getBytesAtPosition else { return nil }
    var all = Data(count: Int(size)), done = 0
    all.withUnsafeMutableBytes { to in
      while done < to.count, case let count = getBytesAtPosition(info, to.baseAddress! + done, off_t(done), min(1 << 20, to.count - done)), count > 0 { done += count }
    }
    return done < all.count ? all.prefix(done) : all
  }
}
#if SIM_OBJC_RUNTIME
extension _CGDataProviderMaking where Self: CGDataProvider {
  public init?(sequentialInfo info: UnsafeMutableRawPointer?, callbacks: UnsafePointer<CGDataProviderSequentialCallbacks>) {
    guard let data = callbacks.pointee.read(info) else { return nil }
    self.init(data: data as CFData)
  }
  public init?(directInfo info: UnsafeMutableRawPointer?, size: off_t, callbacks: UnsafePointer<CGDataProviderDirectCallbacks>) {
    guard let data = callbacks.pointee.read(info, size) else { return nil }
    self.init(data: data as CFData)
  }
}
#else
extension CGDataProvider {
  public convenience init?(sequentialInfo info: UnsafeMutableRawPointer?, callbacks: UnsafePointer<CGDataProviderSequentialCallbacks>) {
    guard let data = callbacks.pointee.read(info) else { return nil }
    self.init(data: data as NSData)
  }
  public convenience init?(directInfo info: UnsafeMutableRawPointer?, size: off_t, callbacks: UnsafePointer<CGDataProviderDirectCallbacks>) {
    guard let data = callbacks.pointee.read(info, size) else { return nil }
    self.init(data: data as NSData)
  }
}
#endif
