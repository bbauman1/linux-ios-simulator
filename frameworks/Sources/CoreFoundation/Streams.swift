import Dispatch
import Foundation

// On Apple's systems a stream of Core Foundation is one of Foundation, and either can stand for the other.
public typealias CFReadStream = InputStream
public typealias CFWriteStream = OutputStream

private typealias Pointer = UnsafeMutableRawPointer
private typealias Call = @convention(c) (Pointer?, UInt, Pointer?) -> Void
/// CFStreamClientContext as C has it
private struct Context { var version = 0, info: Pointer?, retain: Pointer? = nil, release: Pointer? = nil, describe: Pointer? = nil }

/// Foundation's own streams hold one of Core Foundation.
private func held(_ stream: AnyObject, in label: String = "_streamStorage") -> UnsafeMutableRawPointer {
  var at: Mirror? = Mirror(reflecting: stream)
  while let mirror = at {
    for child in mirror.children where child.label == label { if let object = child.value as? AnyObject { return Unmanaged.passUnretained(object).toOpaque() } }
    at = mirror.superclassMirror
  }
  fatalError("\(type(of: stream)) has no counterpart in Core Foundation")
}
extension InputStream: _CFTyped {
  public static var _cfTypeID: CFTypeID { CFReadStreamGetTypeID() }
  var raw: UnsafeMutableRawPointer { (self as? _ReadStream)?.own ?? held(self) }
}
extension OutputStream: _CFTyped {
  public static var _cfTypeID: CFTypeID { CFWriteStreamGetTypeID() }
  var raw: UnsafeMutableRawPointer { (self as? _WriteStream)?.own ?? held(self) }
}

final class _ReadStream: InputStream, @unchecked Sendable {
  let own: UnsafeMutableRawPointer
  private weak var listener: (any StreamDelegate)?
  init(_ raw: UnsafeMutableRawPointer, owned: Bool) { own = owned ? raw : retain(raw); super.init(data: Data()) }
  deinit { if listener != nil || listens { _ = readClient(own, 0, nil, nil) }; release(own) }
  private var listens = false
  override var delegate: (any StreamDelegate)? {
    get { listener }
    set {
      listener = newValue; listens = newValue != nil
      var context = Context(info: Unmanaged.passUnretained(self).toOpaque())
      _ = newValue == nil ? readClient(own, 0, nil, nil) : withUnsafeMutablePointer(to: &context) { readClient(own, 31, { _, event, info in
        let stream = Unmanaged<_ReadStream>.fromOpaque(info!).takeUnretainedValue(); stream.listener?.stream(stream, handle: Stream.Event(rawValue: event)) }, $0) }
    }
  }
  override func open() { CFReadStreamOpen(self) }
  override func close() { CFReadStreamClose(self) }
  override func read(_ buffer: UnsafeMutablePointer<UInt8>, maxLength len: Int) -> Int { CFReadStreamRead(self, buffer, len) }
  override func getBuffer(_ buffer: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>, length len: UnsafeMutablePointer<Int>) -> Bool { false }
  override var hasBytesAvailable: Bool { CFReadStreamHasBytesAvailable(self) }
  override var streamStatus: Stream.Status { Stream.Status(rawValue: UInt(CFReadStreamGetStatus(self).rawValue)) ?? .error }
  override var streamError: (any Error)? { CFReadStreamCopyError(self) }
  override func property(forKey key: Stream.PropertyKey) -> AnyObject? { CFReadStreamCopyProperty(self, CFStreamPropertyKey(rawValue: key.rawValue as NSString)) }
  override func setProperty(_ property: AnyObject?, forKey key: Stream.PropertyKey) -> Bool { CFReadStreamSetProperty(self, CFStreamPropertyKey(rawValue: key.rawValue as NSString), property) }
  override func schedule(in aRunLoop: RunLoop, forMode mode: RunLoop.Mode) { CFReadStreamScheduleWithRunLoop(self, aRunLoop.getCFRunLoop(), CFRunLoopMode(rawValue: mode.rawValue as NSString)) }
  override func remove(from aRunLoop: RunLoop, forMode mode: RunLoop.Mode) { CFReadStreamUnscheduleFromRunLoop(self, aRunLoop.getCFRunLoop(), CFRunLoopMode(rawValue: mode.rawValue as NSString)) }
}

final class _WriteStream: OutputStream, @unchecked Sendable {
  let own: UnsafeMutableRawPointer
  private weak var listener: (any StreamDelegate)?
  init(_ raw: UnsafeMutableRawPointer, owned: Bool) { own = owned ? raw : retain(raw); super.init(toMemory: ()) }
  required init(toMemory: ()) { fatalError("made from a stream of Core Foundation") }
  deinit { if listener != nil || listens { _ = writeClient(own, 0, nil, nil) }; release(own) }
  private var listens = false
  override var delegate: (any StreamDelegate)? {
    get { listener }
    set {
      listener = newValue; listens = newValue != nil
      var context = Context(info: Unmanaged.passUnretained(self).toOpaque())
      _ = newValue == nil ? writeClient(own, 0, nil, nil) : withUnsafeMutablePointer(to: &context) { writeClient(own, 31, { _, event, info in
        let stream = Unmanaged<_WriteStream>.fromOpaque(info!).takeUnretainedValue(); stream.listener?.stream(stream, handle: Stream.Event(rawValue: event)) }, $0) }
    }
  }
  override func open() { CFWriteStreamOpen(self) }
  override func close() { CFWriteStreamClose(self) }
  override func write(_ buffer: UnsafePointer<UInt8>, maxLength len: Int) -> Int { CFWriteStreamWrite(self, buffer, len) }
  override var hasSpaceAvailable: Bool { CFWriteStreamCanAcceptBytes(self) }
  override var streamStatus: Stream.Status { Stream.Status(rawValue: UInt(CFWriteStreamGetStatus(self).rawValue)) ?? .error }
  override var streamError: (any Error)? { CFWriteStreamCopyError(self) }
  override func property(forKey key: Stream.PropertyKey) -> AnyObject? { CFWriteStreamCopyProperty(self, CFStreamPropertyKey(rawValue: key.rawValue as NSString)) }
  override func setProperty(_ property: AnyObject?, forKey key: Stream.PropertyKey) -> Bool { CFWriteStreamSetProperty(self, CFStreamPropertyKey(rawValue: key.rawValue as NSString), property) }
  override func schedule(in aRunLoop: RunLoop, forMode mode: RunLoop.Mode) { CFWriteStreamScheduleWithRunLoop(self, aRunLoop.getCFRunLoop(), CFRunLoopMode(rawValue: mode.rawValue as NSString)) }
  override func remove(from aRunLoop: RunLoop, forMode mode: RunLoop.Mode) { CFWriteStreamUnscheduleFromRunLoop(self, aRunLoop.getCFRunLoop(), CFRunLoopMode(rawValue: mode.rawValue as NSString)) }
}

extension Stream {
  /// Two streams to a server, one for each direction
  public class func getStreamsToHost(withName hostname: String, port: Int, inputStream: AutoreleasingUnsafeMutablePointer<InputStream?>?, outputStream: AutoreleasingUnsafeMutablePointer<OutputStream?>?) {
    var read: Unmanaged<CFReadStream>?, write: Unmanaged<CFWriteStream>?
    CFStreamCreatePairWithSocketToHost(nil, hostname as NSString, UInt32(port), &read, &write)
    let (one, two) = (read?.takeRetainedValue(), write?.takeRetainedValue()); inputStream?.pointee = one; outputStream?.pointee = two
  }
}
extension Stream.PropertyKey { public init(_ name: CFString) { self.init(rawValue: name as String) } }
extension RunLoop {
  public func getCFRunLoop() -> CFRunLoop { self === RunLoop.main ? CFRunLoopGetMain() : self === RunLoop.current ? CFRunLoopGetCurrent() : CFRunLoop(held(self, in: "_cfRunLoopStorage"), owned: false) }
}
