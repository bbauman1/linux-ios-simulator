// Messages on tags, and the tag that SIM_NFC holds to the phone.
import Foundation
import FoundationAdditions

// MARK: Messages

open class NFCNDEFPayload: NSObject, @unchecked Sendable {
  open var identifier: Data, payload: Data, type: Data, typeNameFormat: NFCTypeNameFormat
  fileprivate var chunkSize = 0
  public override convenience init() { self.init(format: .empty, type: Data(), identifier: Data(), payload: Data()) }
  public init(format: NFCTypeNameFormat, type: Data, identifier: Data, payload: Data) { typeNameFormat = format; self.type = type; self.identifier = identifier; self.payload = payload }
  public convenience init(format: NFCTypeNameFormat, type: Data, identifier: Data, payload: Data, chunkSize: Int) { self.init(format: format, type: type, identifier: identifier, payload: payload); self.chunkSize = chunkSize }

  /// One byte stands for how an address starts.
  static let starts = ["", "http://www.", "https://www.", "http://", "https://", "tel:", "mailto:", "ftp://anonymous:anonymous@", "ftp://ftp.", "ftps://", "sftp://", "smb://", "nfs://", "ftp://", "dav://", "news:", "telnet://", "imap:", "rtsp://", "urn:", "pop:", "sip:", "sips:",
    "tftp:", "btspp://", "btl2cap://", "btgoep://", "tcpobex://", "irdaobex://", "file://", "urn:epc:id:", "urn:epc:tag:", "urn:epc:pat:", "urn:epc:raw:", "urn:epc:", "urn:nfc:"]
  public static func wellKnownTypeURIPayload(url: URL) -> Self? { wellKnownTypeURIPayload(string: url.absoluteString) }
  public static func wellKnownTypeURIPayload(string: String) -> Self? {
    guard !string.isEmpty else { return nil }
    let start = starts.indices.dropFirst().filter { string.hasPrefix(starts[$0]) }.max { starts[$0].count < starts[$1].count } ?? 0
    return made("U", Data([UInt8(start)]) + Data(string.dropFirst(starts[start].count).utf8))
  }
  public static func wellKnownTypeTextPayload(string: String, locale: Locale) -> Self? {
    let language = Data(locale.identifier(.bcp47).utf8)
    return language.count < 64 ? made("T", Data([UInt8(language.count)]) + language + Data(string.utf8)) : nil
  }
  public static func wellKnowTypeTextPayload(string: String, locale: Locale) -> Self? { wellKnownTypeTextPayload(string: string, locale: locale) }
  private static func made(_ type: String, _ payload: Data) -> Self? { NFCNDEFPayload(format: .nfcWellKnown, type: Data(type.utf8), identifier: Data(), payload: payload) as? Self }
  open func wellKnownTypeURIPayload() -> URL? {
    guard typeNameFormat == .nfcWellKnown, type == Data("U".utf8), let first = payload.first, Int(first) < Self.starts.count, let rest = String(data: Data(payload.dropFirst()), encoding: .utf8) else { return nil }
    return URL(string: Self.starts[Int(first)] + rest)
  }
  open func wellKnownTypeTextPayload() -> (String?, Locale?) {
    guard typeNameFormat == .nfcWellKnown, type == Data("T".utf8), let first = payload.first, payload.count > Int(first & 63) else { return (nil, nil) }
    let language = Data(payload.dropFirst().prefix(Int(first & 63))), words = Data(payload.dropFirst(1 + language.count))
    return (String(data: words, encoding: first & 128 == 0 ? .utf8 : .utf16), String(data: language, encoding: .utf8).map(Locale.init(identifier:)))
  }
  open override func isEqual(_ other: Any?) -> Bool { (other as? NFCNDEFPayload).map { $0.typeNameFormat == typeNameFormat && $0.type == type && $0.identifier == identifier && $0.payload == payload } ?? false }
  open override var hash: Int { payload.hashValue }

  fileprivate func bytes(isFirst: Bool, isLast: Bool) -> Data {
    var parts: [Data] = [payload]
    if chunkSize > 0, payload.count > chunkSize { let all = Data(payload); parts = stride(from: 0, to: all.count, by: chunkSize).map { Data(all[$0..<min($0 + chunkSize, all.count)]) } }
    var out = Data()
    for (i, part) in parts.enumerated() {
      let first = i == 0, last = i == parts.count - 1, isShort = part.count < 256, named = first && !identifier.isEmpty
      out.append((isFirst && first ? 0x80 : 0) | (isLast && last ? 0x40 : 0) | (last ? 0 : 0x20) | (isShort ? 0x10 : 0) | (named ? 8 : 0) | (first ? typeNameFormat.rawValue : NFCTypeNameFormat.unchanged.rawValue))
      out.append(first ? UInt8(truncatingIfNeeded: type.count) : 0)
      if isShort { out.append(UInt8(part.count)) } else { for shift in [24, 16, 8, 0] { out.append(UInt8(truncatingIfNeeded: part.count >> shift)) } }
      if named { out.append(UInt8(truncatingIfNeeded: identifier.count)) }
      if first { out += type }
      if named { out += identifier }
      out += part
    }
    return out
  }
}
open class NFCNDEFMessage: NSObject, @unchecked Sendable {
  open var records: [NFCNDEFPayload]
  public init(records: [NFCNDEFPayload]) { self.records = records }
  public convenience init(NDEFRecords: [NFCNDEFPayload]) { self.init(records: NDEFRecords) }
  /// Nil if these aren't the bytes of a message.
  public convenience init?(data: Data) {
    let b = [UInt8](data); var at = 0, records: [NFCNDEFPayload] = [], open: NFCNDEFPayload?, isDone = false
    func take(_ count: Int) -> Data? { guard count >= 0, count <= b.count - at else { return nil }; defer { at += count }; return Data(b[at..<(at + count)]) }
    func number(_ count: Int) -> Int? { take(count).map { $0.reduce(0) { $0 << 8 | Int($1) } } }
    while at < b.count, !isDone {
      guard let head = number(1), let typeCount = number(1), let count = number(head & 0x10 != 0 ? 1 : 4), let idCount = head & 8 != 0 ? number(1) : 0, let type = take(typeCount), let id = take(idCount), let body = take(count),
            let format = NFCTypeNameFormat(rawValue: UInt8(head & 7)), (head & 0x80 != 0) == (records.isEmpty && open == nil), (format == .unchanged) == (open != nil) else { return nil }
      let record = open ?? NFCNDEFPayload(format: format, type: type, identifier: id, payload: Data())
      record.payload += body
      if head & 0x20 != 0 { open = record } else { open = nil; records.append(record) }
      isDone = head & 0x40 != 0
    }
    guard isDone, open == nil else { return nil }
    self.init(records: records)
  }
  /// As they are on a tag.
  public var _bytes: Data { records.enumerated().reduce(Data()) { $0 + $1.element.bytes(isFirst: $1.offset == 0, isLast: $1.offset == records.count - 1) } }
  /// How many bytes it takes on a tag.
  open var length: Int { _bytes.count }
  open override func isEqual(_ other: Any?) -> Bool { (other as? NFCNDEFMessage)?.records == records }
  open override var hash: Int { records.count }
}

// MARK: The tag

public enum NFCTag: Sendable {
  case iso15693(any NFCISO15693Tag), iso7816(any NFCISO7816Tag), feliCa(any NFCFeliCaTag), miFare(any NFCMiFareTag)
  public var isAvailable: Bool { tag.isAvailable }
  var tag: any NFCNDEFTag { switch self { case .iso15693(let t): t; case .iso7816(let t): t; case .feliCa(let t): t; case .miFare(let t): t } }
}
extension NFCNDEFTag {
  public func queryNDEFStatus() async throws -> (NFCNDEFStatus, Int) { try await withCheckedThrowingContinuation { done in queryNDEFStatus { a, b, error in if let error { done.resume(throwing: error) } else { done.resume(returning: (a, b)) } } } }
  public func readNDEF() async throws -> NFCNDEFMessage {
    try await withCheckedThrowingContinuation { done in readNDEF { message, error in if let message { done.resume(returning: message) } else { done.resume(throwing: error ?? _unavailable()) } } }
  }
  public func writeNDEF(_ message: NFCNDEFMessage) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in writeNDEF(message) { if let error = $0 { done.resume(throwing: error) } else { done.resume() } } } }
  public func writeLock() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in writeLock { if let error = $0 { done.resume(throwing: error) } else { done.resume() } } } }
}
extension NFCMiFareTag {
  public func sendMiFareCommand(commandPacket: Data) async throws -> Data { try await withCheckedThrowingContinuation { done in sendMiFareCommand(commandPacket: commandPacket) { data, error in if let error { done.resume(throwing: error) } else { done.resume(returning: data) } } } }
}
/// An NTAG216, the common sticker with 888 bytes. SIM_NFC says what is on it: an address, other words, or the path of a file with a message, which is also written to.
final class StickerTag: NSObject, NFCMiFareTag, @unchecked Sendable {
  static let shared: StickerTag? = {
    if let text = ProcessInfo.processInfo.environment["SIM_NFC"], !text.isEmpty { return text == "none" ? nil : StickerTag(text) }
    simulatorHint("SIM_NFC", "There is no NFC tag to read. Start the app with SIM_NFC=<address, words or file> to hold one to the phone."); return nil
  }()
  static let room = 888
  private let lock = NSLock(), file: URL?
  private var memory = [UInt8](repeating: 0, count: 16 + room), isLocked = false
  fileprivate weak var session: NFCReaderSession?
  init(_ what: String) {
    var isFolder: ObjCBool = false
    let isFile = FileManager.default.fileExists(atPath: what, isDirectory: &isFolder) && !isFolder.boolValue
    file = isFile || what.hasSuffix(".ndef") ? URL(fileURLWithPath: what) : nil
    super.init()
    // Its number with two check bytes, then what kind of tag it is and how much fits
    let start: [UInt8] = [0x04, 0xa1, 0xb2, 0x9f, 0xc3, 0xd4, 0xe5, 0x80, 0x72, 0x48, 0, 0, 0xe1, 0x10, UInt8(Self.room / 8), 0]
    memory.replaceSubrange(0..<16, with: start)
    let isAddress = what.range(of: "^[a-zA-Z][a-zA-Z0-9+.-]*:[^ ]+$", options: .regularExpression) != nil
    if let file { isLocked = isFile && !FileManager.default.isWritableFile(atPath: what); store((try? Data(contentsOf: file)) ?? Data()) }
    else if let record = isAddress ? NFCNDEFPayload.wellKnownTypeURIPayload(string: what) : .wellKnownTypeTextPayload(string: what, locale: Locale(identifier: "en")) { store(NFCNDEFMessage(records: [record])._bytes) }
  }
  /// A message sits between its length and an end mark.
  private func store(_ message: Data) {
    let head: [UInt8] = message.count < 255 ? [3, UInt8(message.count)] : [3, 255, UInt8(message.count >> 8), UInt8(message.count & 255)]
    let all = (head + message + [0xfe]).prefix(Self.room); memory.replaceSubrange(16..<(16 + all.count), with: all)
  }
  private var message: Data? {
    var at = 16
    while at + 1 < memory.count, memory[at] != 0xfe {
      if memory[at] == 0 { at += 1; continue }
      let isLong = memory[at + 1] == 255 && at + 3 < memory.count, count = isLong ? Int(memory[at + 2]) << 8 | Int(memory[at + 3]) : Int(memory[at + 1]), start = at + (isLong ? 4 : 2)
      guard start + count <= memory.count else { return nil }
      if memory[at] == 3 { return Data(memory[start..<(start + count)]) }
      at = start + count
    }
    return nil
  }
  private func answer(_ body: @escaping @Sendable (NFCReaderError?) -> Void) {
    let queue = session?.sessionQueue ?? .main, error: NFCReaderError? = session?.isReady != true ? .init(.readerTransceiveErrorSessionInvalidated) : session?.connected !== self ? .init(.readerTransceiveErrorTagNotConnected) : nil
    queue.async { body(error) }
  }
  var isAvailable: Bool { session?.isReady ?? false }
  var mifareFamily: NFCMiFareFamily { .ultralight }
  var identifier: Data { Data(memory[0..<3] + memory[4..<8]) }
  func queryNDEFStatus(completionHandler done: @escaping (NFCNDEFStatus, Int, (any Error)?) -> Void) { let done = Sent(done); answer { e in if let e { done.it(.notSupported, 0, e) } else { done.it(self.isLocked ? .readOnly : .readWrite, Self.room - 5, nil) } } }
  func readNDEF(completionHandler done: @escaping (NFCNDEFMessage?, (any Error)?) -> Void) {
    let done = Sent(done)
    answer { e in
      if let e { return done.it(nil, e) }
      let bytes = self.lock.withLock { self.message }
      if let bytes, let message = NFCNDEFMessage(data: bytes) { done.it(message, nil) } else { done.it(nil, NFCReaderError(.ndefReaderSessionErrorZeroLengthMessage)) }
    }
  }
  func writeNDEF(_ message: NFCNDEFMessage, completionHandler done: @escaping ((any Error)?) -> Void) {
    let done = Sent(done), bytes = message._bytes
    answer { e in
      if let e { return done.it(e) }
      if self.isLocked { return done.it(NFCReaderError(.ndefReaderSessionErrorTagNotWritable)) }
      if bytes.count > Self.room - 5 { return done.it(NFCReaderError(.ndefReaderSessionErrorTagSizeTooSmall)) }
      self.lock.withLock { self.store(bytes) }
      do { if let file = self.file { try bytes.write(to: file) }; done.it(nil) } catch { done.it(NFCReaderError(.ndefReaderSessionErrorTagUpdateFailure)) }
    }
  }
  func writeLock(completionHandler done: @escaping ((any Error)?) -> Void) { let done = Sent(done); answer { e in if e == nil { self.isLocked = true }; done.it(e) } }
  /// The commands of such a sticker: read four pages, read a range, write a page, and what it is.
  func sendMiFareCommand(commandPacket: Data, completionHandler done: @escaping (Data, (any Error)?) -> Void) {
    let done = Sent(done), c = [UInt8](commandPacket)
    answer { e in
      if let e { return done.it(Data(), e) }
      let refused = NFCReaderError(.readerTransceiveErrorTagResponseError)
      self.lock.lock(); defer { self.lock.unlock() }
      let pages = self.memory.count / 4, page = c.count > 1 ? Int(c[1]) : 0
      switch (c.first, c.count) {
      case (0x30?, 2) where page < pages: done.it(Data((0..<16).map { self.memory[(page * 4 + $0) % self.memory.count] }), nil)
      case (0x3a?, 3) where page <= Int(c[2]) && Int(c[2]) < pages: done.it(Data(self.memory[(page * 4)..<(Int(c[2]) * 4 + 4)]), nil)
      case (0xa2?, 6) where (4..<pages).contains(page) && !self.isLocked:
        self.memory.replaceSubrange((page * 4)..<(page * 4 + 4), with: c[2...]); if let file = self.file, let message = self.message { try? message.write(to: file) }
        done.it(Data([0x0a]), nil)
      case (0x60?, 1): done.it(Data([0, 4, 4, 2, 1, 0, 0x13, 3]), nil)
      default: done.it(Data(), refused)
      }
    }
  }
  func sendMiFareCommand(commandPacket: Data, resultHandler: @escaping (Result<Data, any Error>) -> Void) { sendMiFareCommand(commandPacket: commandPacket) { data, error in resultHandler(error.map { .failure($0) } ?? .success(data)) } }
}
private struct Sent<T>: @unchecked Sendable { let it: T; init(_ it: T) { self.it = it } }

// MARK: Sessions

/// Finds the tag of SIM_NFC soon after it begins. Without one there is no reader, so it ends at once with the reason, as on an iPad.
open class NFCReaderSession: NSObject, @unchecked Sendable {
  public class var readingAvailable: Bool { StickerTag.shared != nil }
  open weak var delegate: AnyObject?
  open internal(set) var sessionQueue: DispatchQueue = .main
  open internal(set) var isReady = false
  /// Shown on iOS's sheet, which this doesn't draw.
  open var alertMessage: String = ""
  private var isOver = false
  fileprivate weak var connected: AnyObject?
  open func begin() {
    guard !isReady else { return }
    guard !isOver else { return report(.readerTransceiveErrorSessionInvalidated) }
    guard let tag = StickerTag.shared else { isOver = true; return report(.readerErrorUnsupportedFeature) }
    isReady = true; tag.session = self
    sessionQueue.async { self.began() }
    look()
  }
  fileprivate func look() {
    sessionQueue.asyncAfter(deadline: .now() + 0.3) { [weak self] in if let self, self.isReady, let tag = StickerTag.shared { self.found(tag) } }
  }
  fileprivate func began() {
    if let to = delegate as? any NFCNDEFReaderSessionDelegate, let me = self as? NFCNDEFReaderSession { to.readerSessionDidBecomeActive(me) }
    else if let to = delegate as? any NFCTagReaderSessionDelegate, let me = self as? NFCTagReaderSession { to.tagReaderSessionDidBecomeActive(me) }
    else if let delegate = delegate as? any NFCVASReaderSessionDelegate, let me = self as? NFCVASReaderSession { delegate.readerSessionDidBecomeActive(me) }
  }
  fileprivate func found(_ tag: StickerTag) {}
  open func invalidate() { end(.readerSessionInvalidationErrorUserCanceled) }
  open func invalidate(errorMessage: String) { alertMessage = errorMessage; end(.readerSessionInvalidationErrorUserCanceled) }
  fileprivate func end(_ code: NFCReaderError.Code) {
    guard isReady else { return }
    isReady = false; isOver = true; connected = nil; report(code)
  }
  private func report(_ code: NFCReaderError.Code) {
    sessionQueue.async { [self] in
      let error = NFCReaderError(code)
      if let to = delegate as? any NFCNDEFReaderSessionDelegate, let me = self as? NFCNDEFReaderSession { to.readerSession(me, didInvalidateWithError: error) }
      else if let to = delegate as? any NFCTagReaderSessionDelegate, let me = self as? NFCTagReaderSession { to.tagReaderSession(me, didInvalidateWithError: error) }
      else if let delegate = delegate as? any NFCVASReaderSessionDelegate, let me = self as? NFCVASReaderSession { delegate.readerSession(me, didInvalidateWithError: error) }
    }
  }
  fileprivate func join(_ tag: AnyObject, _ done: @escaping ((any Error)?) -> Void) {
    let done = Sent(done), isHere = isReady && tag === StickerTag.shared
    if isHere { connected = tag }
    sessionQueue.async { done.it(isHere ? nil : NFCReaderError(self.isReady ? .readerTransceiveErrorTagConnectionLost : .readerTransceiveErrorSessionInvalidated)) }
  }
}
open class NFCNDEFReaderSession: NFCReaderSession, @unchecked Sendable {
  private var isOnce = false
  public convenience init(delegate: any NFCNDEFReaderSessionDelegate, queue: DispatchQueue? = nil, invalidateAfterFirstRead: Bool) { self.init(); self.delegate = delegate; sessionQueue = queue ?? .main; isOnce = invalidateAfterFirstRead }
  fileprivate override func found(_ tag: StickerTag) { (delegate as? any NFCNDEFReaderSessionDelegate)?.readerSession(self, didDetect: [tag]) }
  /// For a delegate that takes messages instead of tags.
  func read(_ tags: [any NFCNDEFTag]) {
    guard let tag = tags.first as? StickerTag else { return }
    join(tag) { _ in }
    tag.readNDEF { [self] message, _ in
      if let message { (delegate as? any NFCNDEFReaderSessionDelegate)?.readerSession(self, didDetectNDEFs: [message]) }
      if isOnce, message != nil { end(.readerSessionInvalidationErrorFirstNDEFTagRead) }
    }
  }
  open func connect(to tag: any NFCNDEFTag, completionHandler: @escaping ((any Error)?) -> Void) { join(tag, completionHandler) }
  open func connect(to tag: any NFCNDEFTag) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in connect(to: tag) { if let error = $0 { done.resume(throwing: error) } else { done.resume() } } } }
  open func restartPolling() { connected = nil; if isReady { look() } }
}
open class NFCTagReaderSession: NFCReaderSession, @unchecked Sendable {
  private var looksForStickers = true
  open private(set) var connectedTag: NFCTag?
  public convenience init?(pollingOption: PollingOption, delegate: any NFCTagReaderSessionDelegate, queue: DispatchQueue? = nil) {
    guard !pollingOption.isEmpty else { return nil }
    self.init(); self.delegate = delegate; sessionQueue = queue ?? .main; looksForStickers = pollingOption.contains(.iso14443)
  }
  public convenience init(configuration: Configuration, delegate: any NFCTagReaderSessionDelegate, queue: DispatchQueue? = nil) { self.init(); self.delegate = delegate; sessionQueue = queue ?? .main; looksForStickers = configuration.pollingOption.contains(.iso14443) }
  fileprivate override func found(_ tag: StickerTag) { if looksForStickers { (delegate as? any NFCTagReaderSessionDelegate)?.tagReaderSession(self, didDetect: [.miFare(tag)]) } }
  open func connect(to tag: NFCTag, completionHandler: @escaping ((any Error)?) -> Void) { join(tag.tag) { if $0 == nil { self.connectedTag = tag }; completionHandler($0) } }
  open func connect(to tag: NFCTag) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in connect(to: tag) { if let error = $0 { done.resume(throwing: error) } else { done.resume() } } } }
  open func restartPolling() { connected = nil; connectedTag = nil; if isReady { look() } }
  open func restartPolling(configuration: Configuration) { looksForStickers = configuration.pollingOption.contains(.iso14443); restartPolling() }
}
extension NSUserActivity {
  /// What the tag said that opened the app, or a message without records. Nothing here opens apps with a tag, so it is the second.
  public var ndefMessagePayload: NFCNDEFMessage { NFCNDEFMessage(records: []) }
}
