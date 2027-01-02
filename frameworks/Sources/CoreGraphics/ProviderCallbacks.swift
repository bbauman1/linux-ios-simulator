import Foundation

// Data that an app hands over piece by piece. It is read at once here, and then let go.

public typealias CGDataProviderGetBytesCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer, Int) -> Int
public typealias CGDataProviderSkipForwardCallback = @convention(c) (UnsafeMutableRawPointer?, off_t) -> off_t
public typealias CGDataProviderRewindCallback = @convention(c) (UnsafeMutableRawPointer?) -> Void
public typealias CGDataProviderReleaseInfoCallback = @convention(c) (UnsafeMutableRawPointer?) -> Void
public typealias CGDataProviderGetBytePointerCallback = @convention(c) (UnsafeMutableRawPointer?) -> UnsafeRawPointer?
public typealias CGDataProviderReleaseBytePointerCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeRawPointer) -> Void
public typealias CGDataProviderGetBytesAtPositionCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer, off_t, Int) -> Int

public struct CGDataProviderSequentialCallbacks {
  public var version: UInt32 = 0, getBytes: CGDataProviderGetBytesCallback?, skipForward: CGDataProviderSkipForwardCallback?, rewind: CGDataProviderRewindCallback?, releaseInfo: CGDataProviderReleaseInfoCallback?
  public init() {}
  public init(version: UInt32, getBytes: CGDataProviderGetBytesCallback?, skipForward: CGDataProviderSkipForwardCallback?, rewind: CGDataProviderRewindCallback?, releaseInfo: CGDataProviderReleaseInfoCallback?) {
    self.version = version; self.getBytes = getBytes; self.skipForward = skipForward; self.rewind = rewind; self.releaseInfo = releaseInfo
  }
}
public struct CGDataProviderDirectCallbacks {
  public var version: UInt32 = 0, getBytePointer: CGDataProviderGetBytePointerCallback?, releaseBytePointer: CGDataProviderReleaseBytePointerCallback?
  public var getBytesAtPosition: CGDataProviderGetBytesAtPositionCallback?, releaseInfo: CGDataProviderReleaseInfoCallback?
  public init() {}
  public init(version: UInt32, getBytePointer: CGDataProviderGetBytePointerCallback?, releaseBytePointer: CGDataProviderReleaseBytePointerCallback?, getBytesAtPosition: CGDataProviderGetBytesAtPositionCallback?, releaseInfo: CGDataProviderReleaseInfoCallback?) {
    self.version = version; self.getBytePointer = getBytePointer; self.releaseBytePointer = releaseBytePointer; self.getBytesAtPosition = getBytesAtPosition; self.releaseInfo = releaseInfo
  }
}
extension CGDataProvider {
  public convenience init?(sequentialInfo info: UnsafeMutableRawPointer?, callbacks: UnsafePointer<CGDataProviderSequentialCallbacks>) {
    guard let read = callbacks.pointee.getBytes else { return nil }
    var all = Data(), part = [UInt8](repeating: 0, count: 65536)
    while true { let n = part.withUnsafeMutableBytes { read(info, $0.baseAddress!, $0.count) }; if n <= 0 { break }; all.append(contentsOf: part[..<min(n, part.count)]) }
    callbacks.pointee.releaseInfo?(info)
    self.init(data: all as NSData)
  }
  public convenience init?(directInfo info: UnsafeMutableRawPointer?, size: off_t, callbacks: UnsafePointer<CGDataProviderDirectCallbacks>) {
    let c = callbacks.pointee, size = Int(size)
    guard size >= 0 else { return nil }
    let all: NSData
    if let start = c.getBytePointer?(info) { all = NSData(bytes: start, length: size); c.releaseBytePointer?(info, start) }
    else if let read = c.getBytesAtPosition {
      var bytes = [UInt8](repeating: 0, count: size), at = 0
      bytes.withUnsafeMutableBytes { to in while at < size { let n = read(info, to.baseAddress! + at, off_t(at), size - at); if n <= 0 { break }; at += n } }
      all = NSData(bytes: bytes, length: at)
    } else { return nil }
    c.releaseInfo?(info)
    self.init(data: all)
  }
}

// The same space with straight light, or with colors beyond the usual range
private func relative(_ space: CGColorSpace, linear: Bool?, extended: Bool?) -> CGColorSpace? {
  let name = (space.name as String?) ?? "", family: String
  if name.contains("P3") { family = "DisplayP3" } else if name.contains("2020") { family = "ITUR_2020" }
  else if name.contains("Gray") { family = "Gray" } else if name.contains("RGB") { family = "SRGB" } else { return nil }
  let straight = linear ?? name.contains("Linear"), wide = extended ?? name.contains("Extended")
  return CGColorSpace(name: (family == "Gray" && !straight && !wide ? "kCGColorSpaceGenericGrayGamma2_2" : "kCGColorSpace\(wide ? "Extended" : "")\(straight ? "Linear" : "")\(family)") as NSString)
}
public func CGColorSpaceCreateLinearized(_ space: CGColorSpace) -> CGColorSpace? { relative(space, linear: true, extended: nil) }
public func CGColorSpaceCreateExtended(_ space: CGColorSpace) -> CGColorSpace? { relative(space, linear: nil, extended: true) }
public func CGColorSpaceCreateExtendedLinearized(_ space: CGColorSpace) -> CGColorSpace? { relative(space, linear: true, extended: true) }
public func CGColorSpaceCreateCopyWithStandardRange(_ space: CGColorSpace) -> CGColorSpace { relative(space, linear: nil, extended: false) ?? space }
