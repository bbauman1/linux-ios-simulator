// The names of Apple's AppleArchive, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import System
import CryptoKit

func _missing<T>(_ what: String = #function) -> T { fatalError("AppleArchive: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class ArchiveEncryptionContext: NSObject, @unchecked Sendable {
  open var mainKey: SymmetricKey? = nil
  open var symmetricKey: SymmetricKey? = nil
  private var _signatureMode: ArchiveEncryptionContext.SignatureMode?; open var signatureMode: ArchiveEncryptionContext.SignatureMode { get { if let it = _signatureMode { return it }; let it: ArchiveEncryptionContext.SignatureMode = ArchiveEncryptionContext.SignatureMode(); _signatureMode = it; return it } set { _signatureMode = newValue } }
  open var archiveIdentifier: Data? = nil
  open var authData: Data? = nil
  private var _checksumMode: ArchiveEncryptionContext.ChecksumMode?; open var checksumMode: ArchiveEncryptionContext.ChecksumMode { get { if let it = _checksumMode { return it }; let it: ArchiveEncryptionContext.ChecksumMode = ArchiveEncryptionContext.ChecksumMode(); _checksumMode = it; return it } set { _checksumMode = newValue } }
  open var containerSize: Int = 0
  private var _encryptionMode: ArchiveEncryptionContext.EncryptionMode?; open var encryptionMode: ArchiveEncryptionContext.EncryptionMode { get { if let it = _encryptionMode { return it }; let it: ArchiveEncryptionContext.EncryptionMode = ArchiveEncryptionContext.EncryptionMode(); _encryptionMode = it; return it } set { _encryptionMode = newValue } }
  private var _compressionAlgorithm: ArchiveCompression?; open var compressionAlgorithm: ArchiveCompression { get { if let it = _compressionAlgorithm { return it }; let it: ArchiveCompression = ArchiveCompression(); _compressionAlgorithm = it; return it } set { _compressionAlgorithm = newValue } }
  open var compressionBlockSize: Int = 0
  open var paddingSize: Int = 0
  private var _profile: ArchiveEncryptionContext.Profile?; open var profile: ArchiveEncryptionContext.Profile { get { if let it = _profile { return it }; let it: ArchiveEncryptionContext.Profile = ArchiveEncryptionContext.Profile(); _profile = it; return it } set { _profile = newValue } }
  open var rawSize: Int = 0
  open var signatureEncryptionKey: SymmetricKey? = nil
  open var password: String? = nil
  public convenience init?(from: ArchiveByteStream) { self.init() }
  public convenience init(profile: ArchiveEncryptionContext.Profile, compressionAlgorithm: ArchiveCompression, compressionBlockSize: Int) { self.init(); self.profile = profile; self.compressionAlgorithm = compressionAlgorithm; self.compressionBlockSize = compressionBlockSize }
  open func generateSymmetricKey() throws -> SymmetricKey { throw _unavailable() }
  open func setSymmetricKey(_ a: SymmetricKey) throws { throw _unavailable() }
  open func setRecipientPrivateKey(_ a: P256.KeyAgreement.PrivateKey) throws { throw _unavailable() }
  open func setSigningPrivateKey(_ a: P256.Signing.PrivateKey) throws { throw _unavailable() }
  open func setRecipientPublicKey(_ a: P256.KeyAgreement.PublicKey) throws { throw _unavailable() }
  open func setSigningPublicKey(_ a: P256.Signing.PublicKey) throws { throw _unavailable() }
  public static func sign(encryptedStream: ArchiveByteStream, encryptionContext: ArchiveEncryptionContext) throws { throw _unavailable() }
  open func decryptAttributes() -> Bool { false }
  open func generatePassword() throws -> String { throw _unavailable() }
  open func setPassword(_ a: String) throws { throw _unavailable() }
}
extension ArchiveEncryptionContext { public struct SignatureMode: @unchecked Sendable {
  private var _which = ""
  public static var none: ArchiveEncryptionContext.SignatureMode { var it = SignatureMode(); it._which = "none"; return it }
  public static var ecdsa_p256: ArchiveEncryptionContext.SignatureMode { var it = SignatureMode(); it._which = "ecdsa_p256"; return it }
  public var rawValue: UInt32 = 0
  init() {}
} }
extension ArchiveEncryptionContext { public struct ChecksumMode: @unchecked Sendable {
  private var _which = ""
  public static var none: ArchiveEncryptionContext.ChecksumMode { var it = ChecksumMode(); it._which = "none"; return it }
  public static var murmurhash64: ArchiveEncryptionContext.ChecksumMode { var it = ChecksumMode(); it._which = "murmurhash64"; return it }
  public static var sha256: ArchiveEncryptionContext.ChecksumMode { var it = ChecksumMode(); it._which = "sha256"; return it }
  init() {}
} }
extension ArchiveEncryptionContext { public struct EncryptionMode: @unchecked Sendable {
  private var _which = ""
  public static var none: ArchiveEncryptionContext.EncryptionMode { var it = EncryptionMode(); it._which = "none"; return it }
  public static var ecdhe_p256: ArchiveEncryptionContext.EncryptionMode { var it = EncryptionMode(); it._which = "ecdhe_p256"; return it }
  public static var scrypt: ArchiveEncryptionContext.EncryptionMode { var it = EncryptionMode(); it._which = "scrypt"; return it }
  public static var symmetric: ArchiveEncryptionContext.EncryptionMode { var it = EncryptionMode(); it._which = "symmetric"; return it }
  init() {}
} }
public struct ArchiveCompression: @unchecked Sendable {
  private var _which = ""
  public static var none: ArchiveCompression { var it = ArchiveCompression(); it._which = "none"; return it }
  public static var lzfse: ArchiveCompression { var it = ArchiveCompression(); it._which = "lzfse"; return it }
  public static var lz4: ArchiveCompression { var it = ArchiveCompression(); it._which = "lz4"; return it }
  public static var lzma: ArchiveCompression { var it = ArchiveCompression(); it._which = "lzma"; return it }
  public static var zlib: ArchiveCompression { var it = ArchiveCompression(); it._which = "zlib"; return it }
  public static var lzbitmap: ArchiveCompression { var it = ArchiveCompression(); it._which = "lzbitmap"; return it }
  public static var lzraven: ArchiveCompression { var it = ArchiveCompression(); it._which = "lzraven"; return it }
  init() {}
}
extension ArchiveEncryptionContext { public struct Profile: @unchecked Sendable {
  private var _which = ""
  public static var hkdf_sha256_hmac__none__ecdsa_p256: ArchiveEncryptionContext.Profile { var it = Profile(); it._which = "hkdf_sha256_hmac__none__ecdsa_p256"; return it }
  public static var hkdf_sha256_aesctr_hmac__symmetric__none: ArchiveEncryptionContext.Profile { var it = Profile(); it._which = "hkdf_sha256_aesctr_hmac__symmetric__none"; return it }
  public static var hkdf_sha256_aesctr_hmac__symmetric__ecdsa_p256: ArchiveEncryptionContext.Profile { var it = Profile(); it._which = "hkdf_sha256_aesctr_hmac__symmetric__ecdsa_p256"; return it }
  public static var hkdf_sha256_aesctr_hmac__ecdhe_p256__none: ArchiveEncryptionContext.Profile { var it = Profile(); it._which = "hkdf_sha256_aesctr_hmac__ecdhe_p256__none"; return it }
  public static var hkdf_sha256_aesctr_hmac__ecdhe_p256__ecdsa_p256: ArchiveEncryptionContext.Profile { var it = Profile(); it._which = "hkdf_sha256_aesctr_hmac__ecdhe_p256__ecdsa_p256"; return it }
  public static var hkdf_sha256_aesctr_hmac__scrypt__none: ArchiveEncryptionContext.Profile { var it = Profile(); it._which = "hkdf_sha256_aesctr_hmac__scrypt__none"; return it }
  init() {}
} }
open class ArchiveHeader: NSObject, @unchecked Sendable {
  open var entryType: ArchiveHeader.EntryType? = nil
  open var entryPath: FilePath? = nil
  public convenience init?(keySet: ArchiveHeader.FieldKeySet, directory: FilePath, path: FilePath, flags: ArchiveFlags) { self.init() }
  public convenience init?(withAAEncodedData: UnsafeBufferPointer<UInt8>) { self.init() }
  public convenience init(copying: ArchiveHeader) { self.init() }
  open func field(forKey: ArchiveHeader.FieldKey) -> ArchiveHeader.Field? { nil }
  @discardableResult open func withAAEncodedData<R>(_ a: @escaping (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R { _missing("withAAEncodedData") }
  open func append(_ a: ArchiveHeader.Field) {  }
  open func remove(at: Int) -> ArchiveHeader.Field { _missing("remove") }
  open func removeAll() {  }
}
extension ArchiveHeader { public struct FieldKey: Hashable, @unchecked Sendable {
  public init(_ a: String) {  }
  init() {}
} }
extension ArchiveHeader { public enum Field: Sendable {
  case blob(key: ArchiveHeader.FieldKey, size: UInt64, offset: UInt64)
  case flag(key: ArchiveHeader.FieldKey)
  case hash(key: ArchiveHeader.FieldKey, hashFunction: ArchiveHash, value: ContiguousArray<UInt8>)
  case string(key: ArchiveHeader.FieldKey, value: String)
  case timespec(key: ArchiveHeader.FieldKey, value: timespec)
  case uint(key: ArchiveHeader.FieldKey, value: UInt64)
  public var key: ArchiveHeader.FieldKey { _missing() }
  public var type: ArchiveHeader.FieldType { _missing() }
} }
extension ArchiveHeader { public struct FieldType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let blob = FieldType(rawValue: 0)
  public static let flag = FieldType(rawValue: 1)
  public static let hash = FieldType(rawValue: 2)
  public static let string = FieldType(rawValue: 3)
  public static let timespec = FieldType(rawValue: 4)
  public static let uint = FieldType(rawValue: 5)
} }
extension ArchiveHeader { open class FieldKeySet: NSObject, @unchecked Sendable {
  public static let defaultForArchive: ArchiveHeader.FieldKeySet = FieldKeySet()
  public static let defaultForManifest: ArchiveHeader.FieldKeySet = FieldKeySet()
  public convenience init?(_ a: String) { self.init() }
  public convenience init(copying: ArchiveHeader.FieldKeySet) { self.init() }
} }
extension ArchiveHeader { open class EntryAttributes: NSObject, @unchecked Sendable {
  open var btm: timespec? = nil
  open var ctm: timespec? = nil
  open var flg: UInt32? = nil
  open var gid: UInt32? = nil
  open var mod: UInt32? = nil
  open var mtm: timespec? = nil
  open var uid: UInt32? = nil
} }
extension ArchiveHeader { open class EntryXATBlob: NSObject, @unchecked Sendable {
  public convenience init?(directory: FilePath, path: FilePath, flags: ArchiveFlags) { self.init() }
  public convenience init?(withAAEncodedData: UnsafeBufferPointer<UInt8>) { self.init() }
  open func apply(directory: FilePath, path: FilePath, flags: ArchiveFlags) throws { throw _unavailable() }
  open func append(_ a: ArchiveHeader.EntryXATBlob.ExtendedAttribute) {  }
  open func remove(at: Int) -> ArchiveHeader.EntryXATBlob.ExtendedAttribute { ArchiveHeader.EntryXATBlob.ExtendedAttribute() }
  open func removeAll() {  }
  @discardableResult open func withAAEncodedData<R>(_ a: @escaping (UnsafeBufferPointer<UInt8>) throws -> R) rethrows -> R { _missing("withAAEncodedData") }
} }
extension ArchiveHeader.EntryXATBlob { public struct ExtendedAttribute: @unchecked Sendable {
  public init(key: String, data: ContiguousArray<UInt8>) {  }
  init() {}
} }
extension ArchiveHeader { public struct EntryType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let blockSpecial = EntryType(rawValue: 0)
  public static let characterSpecial = EntryType(rawValue: 1)
  public static let directory = EntryType(rawValue: 2)
  public static let door = EntryType(rawValue: 3)
  public static let fifo = EntryType(rawValue: 4)
  public static let link = EntryType(rawValue: 5)
  public static let metadata = EntryType(rawValue: 6)
  public static let port = EntryType(rawValue: 7)
  public static let regularFile = EntryType(rawValue: 8)
  public static let socket = EntryType(rawValue: 9)
  public static let whiteout = EntryType(rawValue: 10)
} }
extension ArchiveHeader { public struct EntryMessage: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let convertExclude = EntryMessage(rawValue: 1 << 0)
  public static let decodeReading = EntryMessage(rawValue: 1 << 1)
  public static let encodeScanning = EntryMessage(rawValue: 1 << 2)
  public static let encodeWriting = EntryMessage(rawValue: 1 << 3)
  public static let extractACL = EntryMessage(rawValue: 1 << 4)
  public static let extractAttributes = EntryMessage(rawValue: 1 << 5)
  public static let extractBegin = EntryMessage(rawValue: 1 << 6)
  public static let extractEnd = EntryMessage(rawValue: 1 << 7)
  public static let extractFail = EntryMessage(rawValue: 1 << 8)
  public static let extractXAT = EntryMessage(rawValue: 1 << 9)
  public static let processExclude = EntryMessage(rawValue: 1 << 10)
  public static let searchExclude = EntryMessage(rawValue: 1 << 11)
  public static let searchFail = EntryMessage(rawValue: 1 << 12)
  public static let searchPruneDirectory = EntryMessage(rawValue: 1 << 13)
} }
extension ArchiveHeader { public enum EntryFilterData: Sendable {
  case entryAttributes(ArchiveHeader.EntryAttributes)
  case entryXAT(ArchiveHeader.EntryXATBlob)
  case header(ArchiveHeader)
} }
extension ArchiveHeader { public struct EntryMessageStatus: OptionSet, @unchecked Sendable {
  public let rawValue: Int32
  public init(rawValue: Int32) { self.rawValue = rawValue }
  public static let cancel = EntryMessageStatus(rawValue: 1 << 0)
  public static let ok = EntryMessageStatus(rawValue: 1 << 1)
  public static let skip = EntryMessageStatus(rawValue: 1 << 2)
} }
public protocol ArchiveStreamProtocol {
  func readBlob(key: ArchiveHeader.FieldKey, into: UnsafeMutableRawBufferPointer) throws
  func writeBlob(key: ArchiveHeader.FieldKey, from: UnsafeRawBufferPointer) throws
  func readHeader() throws -> ArchiveHeader?
  func writeHeader(_ a: ArchiveHeader) throws
  func cancel()
  func close() throws
}
extension ArchiveStreamProtocol {
  public func readBlob(key: ArchiveHeader.FieldKey, into: UnsafeMutableRawBufferPointer) throws { throw _unavailable() }
  public func writeBlob(key: ArchiveHeader.FieldKey, from: UnsafeRawBufferPointer) throws { throw _unavailable() }
  public func readHeader() throws -> ArchiveHeader? { throw _unavailable() }
  public func writeHeader(_ a: ArchiveHeader) throws { throw _unavailable() }
  public func cancel() {  }
  public func close() throws { throw _unavailable() }
}
open class ArchiveStream: NSObject, @unchecked Sendable {
  public static func customStream<C>(instance: C) -> ArchiveStream? { nil }
  @discardableResult public static func withStream<C, E>(wrapping: C, _ b: @escaping (ArchiveStream) throws -> E) throws -> E { throw _unavailable() }
}
public protocol ArchiveByteStreamProtocol {
  func read(into: UnsafeMutableRawBufferPointer) throws -> Int
  func read(into: UnsafeMutableRawBufferPointer, atOffset: Int64) throws -> Int
  func write(from: UnsafeRawBufferPointer) throws -> Int
  func write(from: UnsafeRawBufferPointer, atOffset: Int64) throws -> Int
  func seek(toOffset: Int64, relativeTo: FileDescriptor.SeekOrigin) throws -> Int64
  func cancel()
  func close() throws
}
extension ArchiveByteStreamProtocol {
  public func read(into: UnsafeMutableRawBufferPointer) throws -> Int { throw _unavailable() }
  public func read(into: UnsafeMutableRawBufferPointer, atOffset: Int64) throws -> Int { throw _unavailable() }
  public func write(from: UnsafeRawBufferPointer) throws -> Int { throw _unavailable() }
  public func write(from: UnsafeRawBufferPointer, atOffset: Int64) throws -> Int { throw _unavailable() }
  public func seek(toOffset: Int64, relativeTo: FileDescriptor.SeekOrigin) throws -> Int64 { throw _unavailable() }
  public func cancel() {  }
  public func close() throws { throw _unavailable() }
}
open class ArchiveByteStream: NSObject, @unchecked Sendable {
  open func close(updatingContext: ArchiveEncryptionContext) throws { throw _unavailable() }
  public static func compressionStream(using: ArchiveCompression, writingTo: ArchiveByteStream, blockSize: Int, flags: ArchiveFlags, threadCount: Int) -> ArchiveByteStream? { nil }
  @discardableResult public static func withCompressionStream<E>(using: ArchiveCompression, writingTo: ArchiveByteStream, blockSize: Int, flags: ArchiveFlags, threadCount: Int, _ f: @escaping (ArchiveByteStream) throws -> E) throws -> E { throw _unavailable() }
  public static func compressionStream(appendingTo: ArchiveByteStream, flags: ArchiveFlags, threadCount: Int) -> ArchiveByteStream? { nil }
  @discardableResult public static func withCompressionStream<E>(appendingTo: ArchiveByteStream, flags: ArchiveFlags, threadCount: Int, _ d: @escaping (ArchiveByteStream) throws -> E) throws -> E { throw _unavailable() }
  public static func decompressionStream(readingFrom: ArchiveByteStream, flags: ArchiveFlags, threadCount: Int) -> ArchiveByteStream? { nil }
  @discardableResult public static func withDecompressionStream<E>(readingFrom: ArchiveByteStream, flags: ArchiveFlags, threadCount: Int, _ d: @escaping (ArchiveByteStream) throws -> E) throws -> E { throw _unavailable() }
  public static func randomAccessDecompressionStream(readingFrom: ArchiveByteStream, allocationLimit: Int, flags: ArchiveFlags, threadCount: Int) -> ArchiveByteStream? { nil }
  @discardableResult public static func withRandomAccessDecompressionStream<E>(readingFrom: ArchiveByteStream, allocationLimit: Int, flags: ArchiveFlags, threadCount: Int, _ e: @escaping (ArchiveByteStream) throws -> E) throws -> E { throw _unavailable() }
  public static func encryptionStream(appendingTo: ArchiveByteStream, encryptionContext: ArchiveEncryptionContext, flags: ArchiveFlags, threadCount: Int) -> ArchiveByteStream? { nil }
  public static func encryptionStream(writingTo: ArchiveByteStream, encryptionContext: ArchiveEncryptionContext, flags: ArchiveFlags, threadCount: Int) -> ArchiveByteStream? { nil }
  public static func decryptionStream(readingFrom: ArchiveByteStream, encryptionContext: ArchiveEncryptionContext, flags: ArchiveFlags, threadCount: Int) -> ArchiveByteStream? { nil }
  public static func randomAccessDecryptionStream(readingFrom: ArchiveByteStream, encryptionContext: ArchiveEncryptionContext, allocationLimit: Int, flags: ArchiveFlags, threadCount: Int) -> ArchiveByteStream? { nil }
  public static func process(readingFrom: ArchiveByteStream, writingTo: ArchiveByteStream) throws -> Int64 { throw _unavailable() }
  public static func fileStream(fd: FileDescriptor, automaticClose: Bool) -> ArchiveByteStream? { nil }
  @discardableResult public static func withFileStream<E>(fd: FileDescriptor, automaticClose: Bool, _ c: @escaping (ArchiveByteStream) throws -> E) throws -> E { throw _unavailable() }
  public static func fileStream(path: FilePath, mode: FileDescriptor.AccessMode, options: FileDescriptor.OpenOptions, permissions: FilePermissions) -> ArchiveByteStream? { nil }
  @discardableResult public static func withFileStream<E>(path: FilePath, mode: FileDescriptor.AccessMode, options: FileDescriptor.OpenOptions, permissions: FilePermissions, _ e: @escaping (ArchiveByteStream) throws -> E) throws -> E { throw _unavailable() }
  public static func temporaryFileStream() -> ArchiveByteStream? { nil }
  @discardableResult public static func withTemporaryFileStream<E>(_ a: @escaping (ArchiveByteStream) throws -> E) throws -> E { throw _unavailable() }
  public static func customStream<C>(instance: C) -> ArchiveByteStream? { nil }
  @discardableResult public static func withStream<C, E>(wrapping: C, _ b: @escaping (ArchiveByteStream) throws -> E) throws -> E { throw _unavailable() }
  public static func sharedBufferPipe(capacity: Int) -> (output: ArchiveByteStream, input: ArchiveByteStream)? { nil }
}
public enum ArchiveError: Swift.Error, Sendable {
  case invalidValue
  case ioError
}
public struct AEAContextTraits: @unchecked Sendable {
  init() {}
}
public struct ArchiveFlags: @unchecked Sendable {
  private var _which = ""
  public static var archiveDeduplicateData: ArchiveFlags { var it = ArchiveFlags(); it._which = "archiveDeduplicateData"; return it }
  public static var extractNoAutoDeduplicate: ArchiveFlags { var it = ArchiveFlags(); it._which = "extractNoAutoDeduplicate"; return it }
  public static var extractNoAutoSparse: ArchiveFlags { var it = ArchiveFlags(); it._which = "extractNoAutoSparse"; return it }
  public static var ignoreOperationNotPermitted: ArchiveFlags { var it = ArchiveFlags(); it._which = "ignoreOperationNotPermitted"; return it }
  public static var replaceAttributes: ArchiveFlags { var it = ArchiveFlags(); it._which = "replaceAttributes"; return it }
  init() {}
  public static func verbosity(level: Int) -> ArchiveFlags { ArchiveFlags() }
}
public struct ArchiveHash: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public var size: Int { 0 }
  public static let crc32 = ArchiveHash(rawValue: 1 << 0)
  public static var maxSize: Int { 0 }
  public static let sha1 = ArchiveHash(rawValue: 1 << 1)
  public static let sha256 = ArchiveHash(rawValue: 1 << 2)
  public static let sha384 = ArchiveHash(rawValue: 1 << 3)
  public static let sha512 = ArchiveHash(rawValue: 1 << 4)
}
public let APPLE_ARCHIVE_API_VERSION: Int32 = 0
