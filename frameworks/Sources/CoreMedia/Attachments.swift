import CoreFoundation
import Foundation

// Notes on single samples, and what a format says about itself, as Swift shows them.

extension CMSampleBuffer {
  public enum DataReadiness: Equatable, Sendable { case notReady, ready, failed(OSStatus) }
  public var dataReadiness: DataReadiness { isReady ? .ready : failure != 0 ? .failed(failure) : .notReady }
  public func setDataReadiness(_ new: DataReadiness) throws { switch new { case .ready: isReady = true; failure = 0; case .notReady: isReady = false; failure = 0; case .failed(let code): isReady = false; failure = code } }

  /// One dictionary for each sample. Changes go into the buffer.
  public struct SampleAttachmentsArray: MutableCollection, RandomAccessCollection, @unchecked Sendable {
    fileprivate let all: [NSMutableDictionary]
    public var startIndex: Int { 0 }
    public var endIndex: Int { all.count }
    public subscript(i: Int) -> PerSampleAttachmentsDictionary { get { .init(all: all[i]) } nonmutating set { let new = newValue.all; if new !== all[i] { all[i].setDictionary(new as! [AnyHashable: Any]) } } }
  }
  public struct PerSampleAttachmentsDictionary: @unchecked Sendable {
    public struct Key: Hashable, @unchecked Sendable {
      let name: String; init(_ name: CFString) { self.name = name as String }
      public static let notSync = Self(kCMSampleAttachmentKey_NotSync), partialSync = Self(kCMSampleAttachmentKey_PartialSync), hasRedundantCoding = Self(kCMSampleAttachmentKey_HasRedundantCoding)
      public static let isDependedOnByOthers = Self(kCMSampleAttachmentKey_IsDependedOnByOthers), dependsOnOthers = Self(kCMSampleAttachmentKey_DependsOnOthers), earlierDisplayTimesAllowed = Self(kCMSampleAttachmentKey_EarlierDisplayTimesAllowed)
      public static let displayImmediately = Self(kCMSampleAttachmentKey_DisplayImmediately), doNotDisplay = Self(kCMSampleAttachmentKey_DoNotDisplay), audioIndependentSampleDecoderRefreshCount = Self(kCMSampleAttachmentKey_AudioIndependentSampleDecoderRefreshCount)
      public static let hevcTemporalLevelInfo = Self(kCMSampleAttachmentKey_HEVCTemporalLevelInfo), hevcTemporalSubLayerAccess = Self(kCMSampleAttachmentKey_HEVCTemporalSubLayerAccess)
      public static let hevcStepwiseTemporalSubLayerAccess = Self(kCMSampleAttachmentKey_HEVCStepwiseTemporalSubLayerAccess), hevcSyncSampleNALUnitType = Self(kCMSampleAttachmentKey_HEVCSyncSampleNALUnitType)
    }
    fileprivate let all: NSMutableDictionary
    public subscript(key: Key) -> Any? { get { all[key.name] } nonmutating set { if let newValue { all[key.name] = newValue } else { all.removeObject(forKey: key.name) } } }
  }
  public var sampleAttachments: SampleAttachmentsArray {
    get { .init(all: CMSampleBufferGetSampleAttachmentsArray(self, createIfNecessary: true).map { list in (0..<list.count).map { list[$0] as! NSMutableDictionary } } ?? []) }
    set { let own = sampleAttachments; for i in own.indices where i < newValue.count { own[i] = newValue[i] } }
  }
}

extension CMFormatDescription {
  public var extensions: Extensions { .init(all: facts) }
  /// For H.264 and HEVC
  public var parameterSets: [Data] { mediaType == .video ? sets : [] }
  public struct Extensions: Sequence, ExpressibleByDictionaryLiteral, @unchecked Sendable {
    public struct Key: RawRepresentable, Hashable, @unchecked Sendable { public let rawValue: CFString; public init(rawValue: CFString) { self.rawValue = rawValue }; public static func == (a: Self, b: Self) -> Bool { a.rawValue as String == b.rawValue as String }; public func hash(into h: inout Hasher) { h.combine(rawValue as String) } }
    fileprivate var all: [String: AnyObject]
    fileprivate init(all: [String: AnyObject]) { self.all = all }
    public init() { all = [:] }
    public init(base: [CFString: CFPropertyList]?) { all = base.map { Dictionary($0.map { ($0.key as String, $0.value as AnyObject) }) { $1 } } ?? [:] }
    public init(dictionaryLiteral elements: (Key, Value)...) { all = Dictionary(elements.map { ($0.rawValue as String, $1.propertyListRepresentation as AnyObject) }) { $1 } }
    public subscript(key: CFString) -> CFPropertyList? { get { all[key as String] } set { all[key as String] = newValue as AnyObject? } }
    public subscript(key: Key) -> Value? { get { all[key.rawValue as String].map { Value($0) } } set { all[key.rawValue as String] = newValue.map { $0.propertyListRepresentation as AnyObject } } }
    public var isEmpty: Bool { all.isEmpty }
    public var count: Int { all.count }
    public func makeIterator() -> AnyIterator<(key: Key, value: Value)> { var each = all.makeIterator(); return AnyIterator { each.next().map { (Key(rawValue: $0.key as CFString), Value($0.value)) } } }
  }
}
