// Data providers that ask the app for their bytes. Everything is read at once, and then the app's side is let go.
import Foundation

public typealias CGDataProviderGetBytesCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer, Int) -> Int
public typealias CGDataProviderSkipForwardCallback = @convention(c) (UnsafeMutableRawPointer?, _FileOffset) -> _FileOffset
public typealias CGDataProviderRewindCallback = @convention(c) (UnsafeMutableRawPointer?) -> Void
public typealias CGDataProviderReleaseInfoCallback = @convention(c) (UnsafeMutableRawPointer?) -> Void
public typealias CGDataProviderGetBytePointerCallback = @convention(c) (UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public typealias CGDataProviderReleaseBytePointerCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeRawPointer) -> Void
public typealias CGDataProviderGetBytesAtPositionCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer, _FileOffset, Int) -> Int
/// What `off_t` is for an app
#if SIM_OBJC_RUNTIME
public typealias _FileOffset = Int64
#else
public typealias _FileOffset = Int
#endif

public struct CGDataProviderSequentialCallbacks: @unchecked Sendable {
  public var version: UInt32 = 0
  public var getBytes: CGDataProviderGetBytesCallback?
  public var skipForward: CGDataProviderSkipForwardCallback?
  public var rewind: CGDataProviderRewindCallback?
  public var releaseInfo: CGDataProviderReleaseInfoCallback?
  public init() {}
  public init(version: UInt32, getBytes: CGDataProviderGetBytesCallback?, skipForward: CGDataProviderSkipForwardCallback?, rewind: CGDataProviderRewindCallback?, releaseInfo: CGDataProviderReleaseInfoCallback?) {
    self.version = version; self.getBytes = getBytes; self.skipForward = skipForward; self.rewind = rewind; self.releaseInfo = releaseInfo
  }
  func read(_ info: UnsafeMutableRawPointer?) -> Data? {
    defer { releaseInfo?(info) }
    guard let getBytes else { return nil }
    let room = 1 << 18, buffer = UnsafeMutableRawPointer.allocate(byteCount: room, alignment: 16)
    defer { buffer.deallocate() }
    var all = Data()
    while case let count = getBytes(info, buffer, room), count > 0 { all.append(buffer.assumingMemoryBound(to: UInt8.self), count: min(count, room)) }
    return all
  }
}
public struct CGDataProviderDirectCallbacks: @unchecked Sendable {
  public var version: UInt32 = 0
  public var getBytePointer: CGDataProviderGetBytePointerCallback?
  public var releaseBytePointer: CGDataProviderReleaseBytePointerCallback?
  public var getBytesAtPosition: CGDataProviderGetBytesAtPositionCallback?
  public var releaseInfo: CGDataProviderReleaseInfoCallback?
  public init() {}
  public init(version: UInt32, getBytePointer: CGDataProviderGetBytePointerCallback?, releaseBytePointer: CGDataProviderReleaseBytePointerCallback?, getBytesAtPosition: CGDataProviderGetBytesAtPositionCallback?, releaseInfo: CGDataProviderReleaseInfoCallback?) {
    self.version = version; self.getBytePointer = getBytePointer; self.releaseBytePointer = releaseBytePointer; self.getBytesAtPosition = getBytesAtPosition; self.releaseInfo = releaseInfo
  }
  func read(_ info: UnsafeMutableRawPointer?, _ size: Int) -> Data? {
    defer { releaseInfo?(info) }
    guard size > 0 else { return nil }
    if let bytes = getBytePointer?(info) { defer { releaseBytePointer?(info, bytes) }; return Data(bytes: bytes, count: size) }
    guard let getBytesAtPosition else { return nil }
    let buffer = UnsafeMutableRawPointer.allocate(byteCount: size, alignment: 16)
    defer { buffer.deallocate() }
    var at = 0
    while at < size, case let count = getBytesAtPosition(info, buffer + at, _FileOffset(at), size - at), count > 0 { at += min(count, size - at) }
    return Data(bytes: buffer, count: at)
  }
}

#if SIM_OBJC_RUNTIME
extension _CGDataProviderMaking where Self: CGDataProvider {
  public init?(sequentialInfo info: UnsafeMutableRawPointer?, callbacks: UnsafePointer<CGDataProviderSequentialCallbacks>) {
    guard let data = callbacks.pointee.read(info) else { return nil }
    self.init(data: data as CFData)
  }
  public init?(directInfo info: UnsafeMutableRawPointer?, size: _FileOffset, callbacks: UnsafePointer<CGDataProviderDirectCallbacks>) {
    guard let data = callbacks.pointee.read(info, Int(size)) else { return nil }
    self.init(data: data as CFData)
  }
}
#else
extension CGDataProvider {
  public convenience init?(sequentialInfo info: UnsafeMutableRawPointer?, callbacks: UnsafePointer<CGDataProviderSequentialCallbacks>) {
    guard let data = callbacks.pointee.read(info) else { return nil }
    self.init(data: data as CFData)
  }
  public convenience init?(directInfo info: UnsafeMutableRawPointer?, size: _FileOffset, callbacks: UnsafePointer<CGDataProviderDirectCallbacks>) {
    guard let data = callbacks.pointee.read(info, Int(size)) else { return nil }
    self.init(data: data as CFData)
  }
}
#endif
