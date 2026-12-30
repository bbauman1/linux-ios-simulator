import CoreGraphics
import Foundation

// Pixel buffers as Swift has them since iOS 26: one kind that only its owner writes to, and one that everybody may read.

@frozen public struct CVError: Error, RawRepresentable, Hashable, Sendable, BitwiseCopyable, CustomStringConvertible {
  public let rawValue: CVReturn
  public init?(rawValue: CVReturn) { guard rawValue != kCVReturnSuccess else { return nil }; self.rawValue = rawValue }
  private init(_ v: CVReturn) { rawValue = v }
  public static let internalError = Self(kCVReturnError), invalidArgument = Self(kCVReturnInvalidArgument), allocationFailed = Self(kCVReturnAllocationFailed), unsupported = Self(kCVReturnUnsupported)
  public static let invalidPixelFormat = Self(kCVReturnInvalidPixelFormat), invalidSize = Self(kCVReturnInvalidSize), invalidPixelBufferAttributes = Self(kCVReturnInvalidPixelBufferAttributes), pixelBufferNotMetalCompatible = Self(kCVReturnPixelBufferNotMetalCompatible)
  public static let wouldExceedAllocationThreshold = Self(kCVReturnWouldExceedAllocationThreshold), poolAllocationFailed = Self(kCVReturnPoolAllocationFailed), invalidPoolAttributes = Self(kCVReturnInvalidPoolAttributes), retry = Self(kCVReturnRetry)
  public static func check(_ status: CVReturn) throws(CVError) { if let e = CVError(rawValue: status) { throw e } }
  public var errorDescription: String? {
    switch self {
    case .internalError: "Something went wrong in Core Video."
    case .invalidArgument: "An argument isn't valid."
    case .allocationFailed: "There isn't enough memory."
    case .unsupported: "This isn't supported."
    case .invalidPixelFormat: "The pixel format isn't known."
    case .invalidSize: "The size isn't valid."
    case .invalidPixelBufferAttributes: "The attributes of the pixel buffer aren't valid."
    case .pixelBufferNotMetalCompatible: "The pixel buffer can't be used with Metal."
    case .wouldExceedAllocationThreshold: "The pool has given out as many buffers as it may."
    case .poolAllocationFailed: "The pool couldn't be made."
    case .invalidPoolAttributes: "The attributes of the pool aren't valid."
    case .retry: "Try again."
    default: nil
    }
  }
  public var description: String { "CVError(\(rawValue)): \(errorDescription ?? "unknown")" }
}

@frozen public struct CVPixelBufferPadding: Hashable, Sendable, BitwiseCopyable {
  public var left: Int, right: Int, top: Int, bottom: Int
  public init(left: Int = 0, right: Int = 0, top: Int = 0, bottom: Int = 0) { (self.left, self.right, self.top, self.bottom) = (left, right, top, bottom) }
  public static let zero = CVPixelBufferPadding()
}
@frozen public struct CVPixelBufferPlaneProperties: Hashable, Sendable, BitwiseCopyable { public var size: CVImageSize, bytesPerRow: Int; public init(size: CVImageSize, bytesPerRow: Int) { self.size = size; self.bytesPerRow = bytesPerRow } }
public enum CVImageBufferOriginPosition: Hashable, Sendable { case topLeft, bottomLeft }

// MARK: What a buffer should be like

/// Everything that is needed to make one.
public struct CVPixelBufferCreationAttributes: Sendable {
  public enum Backing: Sendable { case memory, ioSurface, ioSurfaceWithProperties([String: any Sendable]) }
  public var pixelFormatType: CVPixelFormatType, size: CVImageSize, compatibility: CVPixelFormatDescription.Compatibility, bytesPerRowAlignment: Int?, planeAlignment: Int?, extendedPixels: CVPixelBufferPadding?, backing = Backing.memory
  public var attachments: CVAttachmentContainer<CVPixelBufferAttachmentKeyDefinitions>?
  public init(pixelFormatType: CVPixelFormatType, size: CVImageSize, compatibility: CVPixelFormatDescription.Compatibility = [], bytesPerRowAlignment: Int? = nil, planeAlignment: Int? = nil, extendedPixels: CVPixelBufferPadding? = nil) {
    (self.pixelFormatType, self.size, self.compatibility, self.bytesPerRowAlignment, self.planeAlignment, self.extendedPixels) = (pixelFormatType, size, compatibility, bytesPerRowAlignment, planeAlignment, extendedPixels)
  }
  public init(pixelFormatType: CVPixelFormatType, size: CVImageSize, compatibility: CVPixelFormatDescription.Compatibility = [], bytesPerRowAlignment: Int? = nil, planeAlignment: Int? = nil, extendedPixels: CVPixelBufferPadding? = nil, attachments: CVAttachmentContainer<CVPixelBufferAttachmentKeyDefinitions>?) {
    self.init(pixelFormatType: pixelFormatType, size: size, compatibility: compatibility, bytesPerRowAlignment: bytesPerRowAlignment, planeAlignment: planeAlignment, extendedPixels: extendedPixels); self.attachments = attachments
  }
  /// Nil if the size or the one pixel format is still open.
  public init?(_ attributes: CVPixelBufferAttributes) {
    guard let f = attributes.pixelFormatTypes, f.count == 1, let size = attributes.size else { return nil }
    self.init(pixelFormatType: f[0], size: size, compatibility: attributes.compatibility, bytesPerRowAlignment: attributes.bytesPerRowAlignment, planeAlignment: attributes.planeAlignment, extendedPixels: attributes.extendedPixels, attachments: attributes.attachments); backing = attributes.backing
  }
}
/// Attributes of which some may be missing, as those who will use a buffer ask for them.
@dynamicMemberLookup public struct CVPixelBufferAttributes: Sendable {
  public private(set) var rawAttributes: [String: any Sendable]
  public var attachments: CVAttachmentContainer<CVPixelBufferAttachmentKeyDefinitions>?
  public init(rawAttributes: [String: any Sendable]) { self.rawAttributes = rawAttributes }
  public init(pixelFormatTypes: [CVPixelFormatType]? = nil, size: CVImageSize? = nil, compatibility: CVPixelFormatDescription.Compatibility = [], bytesPerRowAlignment: Int? = nil, planeAlignment: Int? = nil, extendedPixels: CVPixelBufferPadding? = nil) {
    rawAttributes = [:]; self.pixelFormatTypes = pixelFormatTypes; self.size = size; self.compatibility = compatibility; self.bytesPerRowAlignment = bytesPerRowAlignment; self.planeAlignment = planeAlignment; self.extendedPixels = extendedPixels
  }
  public init(_ a: CVPixelBufferCreationAttributes) {
    self.init(pixelFormatTypes: [a.pixelFormatType], size: a.size, compatibility: a.compatibility, bytesPerRowAlignment: a.bytesPerRowAlignment, planeAlignment: a.planeAlignment, extendedPixels: a.extendedPixels); backing = a.backing; attachments = a.attachments
  }
  /// What suits all of them, or nil if nothing does.
  public init?(merging values: [CVPixelBufferAttributes]) {
    guard let all = merged(values.map(\.rawAttributes)) else { return nil }; self.init(rawAttributes: all)
    for v in values { if let a = v.attachments { if attachments == nil { attachments = a } else { attachments!.update(from: a) } } }
  }
  private func number(_ k: CFString) -> Int? { asInt(rawAttributes[k as String]) }
  private mutating func set(_ k: CFString, _ v: (any Sendable)?) { rawAttributes[k as String] = v }
  public var pixelFormatTypes: [CVPixelFormatType]? {
    get { formats(rawAttributes[kCVPixelBufferPixelFormatTypeKey as String])?.map { .init(rawValue: $0) } }
    set { set(kCVPixelBufferPixelFormatTypeKey, newValue.map { v -> any Sendable in v.count == 1 ? v[0].rawValue : v.map(\.rawValue) }) }
  }
  fileprivate var size: CVImageSize? { get { number(kCVPixelBufferWidthKey).flatMap { w in number(kCVPixelBufferHeightKey).map { .init(width: w, height: $0) } } } set { set(kCVPixelBufferWidthKey, newValue?.width); set(kCVPixelBufferHeightKey, newValue?.height) } }
  fileprivate var compatibility: CVPixelFormatDescription.Compatibility {
    get { var r: CVPixelFormatDescription.Compatibility = []; for (c, k) in CVPixelFormatDescription.Compatibility.keys where asBool(rawAttributes[k as String]) { r.insert(c) }; return r }
    set { for (c, k) in CVPixelFormatDescription.Compatibility.keys { set(k, newValue.contains(c) ? true : nil) } }
  }
  fileprivate var bytesPerRowAlignment: Int? { get { number(kCVPixelBufferBytesPerRowAlignmentKey) } set { set(kCVPixelBufferBytesPerRowAlignmentKey, newValue) } }
  fileprivate var planeAlignment: Int? { get { number(kCVPixelBufferPlaneAlignmentKey) } set { set(kCVPixelBufferPlaneAlignmentKey, newValue) } }
  fileprivate var extendedPixels: CVPixelBufferPadding? {
    get { let v = sides.map(number); return v.contains { $0 != nil } ? .init(left: v[0] ?? 0, right: v[1] ?? 0, top: v[2] ?? 0, bottom: v[3] ?? 0) : nil }
    set { for (k, v) in zip(sides, [newValue?.left, newValue?.right, newValue?.top, newValue?.bottom]) { set(k, v) } }
  }
  fileprivate var backing: CVPixelBufferCreationAttributes.Backing {
    get { guard let p = rawAttributes[kCVPixelBufferIOSurfacePropertiesKey as String] else { return .memory }; if let d = p as? [String: any Sendable], !d.isEmpty { return .ioSurfaceWithProperties(d) }; return .ioSurface }
    set { switch newValue { case .memory: set(kCVPixelBufferIOSurfacePropertiesKey, nil); case .ioSurface: set(kCVPixelBufferIOSurfacePropertiesKey, [String: any Sendable]()); case .ioSurfaceWithProperties(let p): set(kCVPixelBufferIOSurfacePropertiesKey, p) } }
  }
  /// Complete ones, with something in the place of what is missing
  private var full: CVPixelBufferCreationAttributes { var a = CVPixelBufferCreationAttributes(pixelFormatType: pixelFormatTypes?.first ?? .init(rawValue: 0), size: size ?? .zero, compatibility: compatibility, bytesPerRowAlignment: bytesPerRowAlignment, planeAlignment: planeAlignment, extendedPixels: extendedPixels); a.backing = backing; return a }
  private mutating func put<T>(_ k: WritableKeyPath<CVPixelBufferCreationAttributes, T>, _ v: T) { var a = full; a[keyPath: k] = v; compatibility = a.compatibility; bytesPerRowAlignment = a.bytesPerRowAlignment; planeAlignment = a.planeAlignment; extendedPixels = a.extendedPixels; backing = a.backing }
  public subscript(dynamicMember keyPath: WritableKeyPath<CVPixelBufferCreationAttributes, Int?>) -> Int? { get { full[keyPath: keyPath] } set { put(keyPath, newValue) } }
  public subscript(dynamicMember keyPath: WritableKeyPath<CVPixelBufferCreationAttributes, CVPixelBufferPadding?>) -> CVPixelBufferPadding? { get { full[keyPath: keyPath] } set { put(keyPath, newValue) } }
  public subscript(dynamicMember keyPath: WritableKeyPath<CVPixelBufferCreationAttributes, CVPixelFormatDescription.Compatibility>) -> CVPixelFormatDescription.Compatibility { get { compatibility } set { compatibility = newValue } }
  public subscript(dynamicMember keyPath: WritableKeyPath<CVPixelBufferCreationAttributes, CVPixelBufferCreationAttributes.Backing>) -> CVPixelBufferCreationAttributes.Backing { get { backing } set { backing = newValue } }
  public subscript(dynamicMember keyPath: WritableKeyPath<CVPixelBufferCreationAttributes, CVPixelFormatType>) -> CVPixelFormatType? { get { pixelFormatTypes.flatMap { $0.count == 1 ? $0[0] : nil } } set { pixelFormatTypes = newValue.map { [$0] } } }
  public subscript(dynamicMember keyPath: WritableKeyPath<CVPixelBufferCreationAttributes, CVImageSize>) -> CVImageSize? { get { size } set { size = newValue } }
}
private var sides: [CFString] { [kCVPixelBufferExtendedPixelsLeftKey, kCVPixelBufferExtendedPixelsRightKey, kCVPixelBufferExtendedPixelsTopKey, kCVPixelBufferExtendedPixelsBottomKey] }
private func asInt(_ v: Any?) -> Int? { (v as? NSNumber)?.intValue ?? v as? Int ?? (v as? UInt32).map(Int.init) ?? (v as? Int32).map(Int.init) }
private func asBool(_ v: Any?) -> Bool { (v as? NSNumber)?.boolValue ?? v as? Bool ?? false }
private func formats(_ v: Any?) -> [OSType]? { if let n = asInt(v) { return [OSType(truncatingIfNeeded: n)] }; if let a = v as? [Any] { return a.compactMap { asInt($0).map { OSType(truncatingIfNeeded: $0) } } }; return (v as? NSArray).map { $0.compactMap { asInt($0).map { OSType(truncatingIfNeeded: $0) } } } }

/// Sizes have to agree, of the formats those stay that everybody takes, of room and alignment the most counts, and what one needs is there for all.
private func merged<V>(_ all: [[String: V]]) -> [String: V]? {
  var r: [String: V] = [:]
  for one in all { for (k, v) in one {
    guard let old = r[k] else { r[k] = v; continue }
    switch k as CFString {
    case kCVPixelBufferPixelFormatTypeKey:
      let a = formats(old) ?? [], b = formats(v) ?? [], both = a.filter(b.contains); guard !both.isEmpty else { return nil }; r[k] = (both.count == a.count ? old : both.count == b.count ? v : ((both.count == 1 ? both[0] : both) as Any) as? V ?? v)
    case kCVPixelBufferWidthKey, kCVPixelBufferHeightKey: guard asInt(old) == asInt(v) else { return nil }
    case kCVPixelBufferBytesPerRowAlignmentKey, kCVPixelBufferPlaneAlignmentKey, kCVPixelBufferExtendedPixelsLeftKey, kCVPixelBufferExtendedPixelsRightKey, kCVPixelBufferExtendedPixelsTopKey, kCVPixelBufferExtendedPixelsBottomKey: if (asInt(v) ?? 0) > (asInt(old) ?? 0) { r[k] = v }
    default: if v is Bool || v is NSNumber { if asBool(v) { r[k] = v } } else if let a = old as? [String: any Sendable], let b = v as? [String: any Sendable] { r[k] = a.merging(b) { $1 } as? V ?? v }
    }
  } }
  return r
}
private func plain(_ d: CFDictionary?) -> [String: Any] { var r: [String: Any] = [:]; for (k, v) in d ?? [:] { if let k = k as? String { r[k] = v } }; return r }
@discardableResult public func CVPixelBufferCreateResolvedAttributesDictionary(_ allocator: CFAllocator?, _ attributes: CFArray?, _ resolvedDictionaryOut: UnsafeMutablePointer<CFDictionary?>) -> CVReturn {
  resolvedDictionaryOut.pointee = nil; guard let attributes else { return kCVReturnInvalidArgument }
  guard let r = merged(attributes.compactMap { ($0 as? NSDictionary).map { plain($0) } }) else { return kCVReturnInvalidPixelBufferAttributes }
  let d = NSMutableDictionary(); for (k, v) in r { d[k as NSString] = v }; resolvedDictionaryOut.pointee = d; return kCVReturnSuccess
}
private func fits(_ b: CVPixelBuffer, _ a: [String: Any]) -> Bool {
  func n(_ k: CFString) -> Int? { asInt(a[k as String]) }
  if let f = formats(a[kCVPixelBufferPixelFormatTypeKey as String]), !f.contains(b.format) { return false }
  if let w = n(kCVPixelBufferWidthKey), w != b.width { return false }; if let h = n(kCVPixelBufferHeightKey), h != b.height { return false }
  if let r = n(kCVPixelBufferBytesPerRowAlignmentKey), r > 0, b.planes.contains(where: { $0.rowBytes % r != 0 }) { return false }
  if a[kCVPixelBufferIOSurfacePropertiesKey as String] != nil, b.surface == nil { return false }
  return zip(sides, [b.padding.left, b.padding.right, b.padding.top, b.padding.bottom]).allSatisfy { (n($0) ?? 0) <= $1 }
}
public func CVPixelBufferIsCompatibleWithAttributes(_ pixelBuffer: CVPixelBuffer, _ attributes: CFDictionary?) -> Bool { fits(pixelBuffer, plain(attributes)) }

// MARK: The buffers

public protocol CVBufferRepresentable<Buffer>: ~Copyable {
  associatedtype Buffer: CVBuffer
  func withUnsafeBuffer<R: ~Copyable>(_ body: (Buffer) throws -> sending R) rethrows -> sending R
}
public protocol CVImageBufferRepresentable: CVBufferRepresentable, ~Copyable {
  var encodedSize: CGSize { get }
  var displaySize: CGSize { get }
  var cleanRect: CGRect { get }
  var colorSpace: CGColorSpace? { get }
  var originPosition: CVImageBufferOriginPosition { get }
}
public protocol CVPixelBufferRepresentable: CVImageBufferRepresentable, ~Copyable where Buffer == CVPixelBuffer {
  typealias Attachments = CVAttachmentAccess<CVPixelBufferAttachmentKeyDefinitions>
  var pixelFormatType: CVPixelFormatType { get }
  var size: CVImageSize { get }
  var isPlanar: Bool { get }
  var planeCount: Int { get }
  var planeProperties: [CVPixelBufferPlaneProperties] { get }
  var extendedPixels: CVPixelBufferPadding { get }
  var creationAttributes: CVPixelBufferCreationAttributes { get }
  func isCompatibleWith(_ attributes: CVPixelBufferAttributes) -> Bool
  func isCompatibleWith(_ attributes: CVPixelBufferCreationAttributes) -> Bool
  func accessUnsafeRawPlaneBytes<R>(_ block: ([(properties: CVPixelBufferPlaneProperties, bytes: UnsafeRawBufferPointer)]) throws -> sending R) rethrows -> sending R
  func withUnsafeBackingIOSurfaceIfPresent<R>(_ block: (IOSurface) throws -> sending R) rethrows -> sending R?
}
extension CVImageBufferRepresentable where Self: ~Copyable, Buffer == CVImageBuffer {
  public var encodedSize: CGSize { withUnsafeBuffer { CVImageBufferGetEncodedSize($0) } }
  public var displaySize: CGSize { withUnsafeBuffer { CVImageBufferGetDisplaySize($0) } }
  public var cleanRect: CGRect { withUnsafeBuffer { CVImageBufferGetCleanRect($0) } }
  public var colorSpace: CGColorSpace? { withUnsafeBuffer { CVImageBufferGetColorSpace($0)?.takeUnretainedValue() } }
  public var originPosition: CVImageBufferOriginPosition { withUnsafeBuffer { CVImageBufferIsFlipped($0) } ? .topLeft : .bottomLeft }
}
extension CVPixelBufferRepresentable where Self: ~Copyable {
  public var pixelFormatType: CVPixelFormatType { withUnsafeBuffer { .init(rawValue: $0.format) } }
  public var size: CVImageSize { withUnsafeBuffer { .init(width: $0.width, height: $0.height) } }
  public var isPlanar: Bool { withUnsafeBuffer { $0.isPlanar } }
  /// 0 if the pixels lie in one piece, as with `CVPixelBufferGetPlaneCount`.
  public var planeCount: Int { withUnsafeBuffer { CVPixelBufferGetPlaneCount($0) } }
  public var planeProperties: [CVPixelBufferPlaneProperties] { withUnsafeBuffer { $0.planes.map { .init(size: .init(width: $0.width, height: $0.height), bytesPerRow: $0.rowBytes) } } }
  public var extendedPixels: CVPixelBufferPadding { withUnsafeBuffer { $0.padding } }
  public var creationAttributes: CVPixelBufferCreationAttributes { withUnsafeBuffer { b in
    var all: [String: any Sendable] = [:]; for (k, v) in plain(CVPixelBufferCopyCreationAttributes(b)) { all[k] = asInt(v) ?? v as? Bool ?? (v is NSDictionary || v is [String: any Sendable] ? v as? [String: any Sendable] ?? [:] : nil) }
    for (_, k) in CVPixelFormatDescription.Compatibility.keys where all[k as String] != nil { all[k as String] = asBool(plain(b.wishes)[k as String]) }
    return CVPixelBufferCreationAttributes(CVPixelBufferAttributes(rawAttributes: all))!
  } }
  public var attachments: Attachments { withUnsafeBuffer { .init($0) } }
  public func isCompatibleWith(_ attributes: CVPixelBufferAttributes) -> Bool { withUnsafeBuffer { fits($0, attributes.rawAttributes) } }
  public func isCompatibleWith(_ attributes: CVPixelBufferCreationAttributes) -> Bool { isCompatibleWith(CVPixelBufferAttributes(attributes)) }
  public func accessUnsafeRawPlaneBytes<R>(_ block: ([(properties: CVPixelBufferPlaneProperties, bytes: UnsafeRawBufferPointer)]) throws -> sending R) rethrows -> sending R {
    try withUnsafeBuffer { b in try block(b.planes.map { (.init(size: .init(width: $0.width, height: $0.height), bytesPerRow: $0.rowBytes), .init(start: $0.start, count: $0.rowBytes * $0.height)) }) }
  }
  public func withUnsafeBackingIOSurfaceIfPresent<R>(_ block: (IOSurface) throws -> sending R) rethrows -> sending R? { try withUnsafeBuffer { b in if let s = b.surface { return try block(s) }; return nil } }
}

public final class CVReadOnlyPixelBuffer: CVPixelBufferRepresentable, @unchecked Sendable {
  public typealias Buffer = CVPixelBuffer
  private let buffer: CVPixelBuffer
  public init(_ mutableBuffer: consuming CVMutablePixelBuffer) { buffer = mutableBuffer.buffer }
  public init(unsafeBuffer: sending CVPixelBuffer) { buffer = unsafeBuffer }
  public func withUnsafeBuffer<R: ~Copyable>(_ body: (CVPixelBuffer) throws -> sending R) rethrows -> sending R { try body(buffer) }
}
public struct CVMutablePixelBuffer: ~Copyable, CVPixelBufferRepresentable, @unchecked Sendable {
  public typealias Buffer = CVPixelBuffer
  fileprivate let buffer: CVPixelBuffer
  public init(unsafeBuffer: sending CVPixelBuffer) { buffer = unsafeBuffer }
  public init(_ a: CVPixelBufferCreationAttributes) throws {
    let d = NSMutableDictionary(); for (k, v) in CVPixelBufferAttributes(a).rawAttributes { d[k as NSString] = v }
    var b: CVPixelBuffer?; try CVError.check(CVPixelBufferCreate(nil, a.size.width, a.size.height, a.pixelFormatType.rawValue, d, &b)); buffer = b!; if let c = a.attachments { attachments.update(from: c) }
  }
  public init(unsafeBacking ioSurface: IOSurface, matching a: CVPixelBufferCreationAttributes) throws {
    guard ioSurface.width == a.size.width, ioSurface.height == a.size.height, ioSurface.pixelFormat == a.pixelFormatType.rawValue else { throw CVError.invalidPixelBufferAttributes }
    var b: Unmanaged<CVPixelBuffer>?; try CVError.check(CVPixelBufferCreateWithIOSurface(nil, ioSurface, nil, &b)); buffer = b!.takeRetainedValue(); if let c = a.attachments { attachments.update(from: c) }
  }
  public var attachments: CVAttachmentAccess<CVPixelBufferAttachmentKeyDefinitions> { get { .init(buffer) } nonmutating set {} }  // what is changed there is changed in the buffer itself
  public func withUnsafeBuffer<R: ~Copyable>(_ body: (CVPixelBuffer) throws -> sending R) rethrows -> sending R { try body(buffer) }
  public mutating func accessUnsafeMutableRawPlaneBytes<R>(_ block: ([(properties: CVPixelBufferPlaneProperties, bytes: UnsafeMutableRawBufferPointer)]) throws -> sending R) rethrows -> sending R {
    try block(buffer.planes.map { (.init(size: .init(width: $0.width, height: $0.height), bytesPerRow: $0.rowBytes), .init(start: $0.start, count: $0.rowBytes * $0.height)) })
  }
  @discardableResult public mutating func fillExtendedPixels() -> Bool { CVPixelBufferFillExtendedPixels(buffer) == kCVReturnSuccess }

  public final class Pool: @unchecked Sendable {
    public struct Configuration: Hashable, Sendable { public var ageOutDuration: TimeInterval, minimumBufferCount: Int; public init(ageOutDuration: TimeInterval = 1, minimumBufferCount: Int = 0) { self.ageOutDuration = ageOutDuration; self.minimumBufferCount = minimumBufferCount } }
    public struct AllocationAttributes: Hashable, Sendable { public var allocationThreshold: Int?; public init(allocationThreshold: Int? = nil) { self.allocationThreshold = allocationThreshold } }
    private let pool: CVPixelBufferPool
    public let pixelBufferAttributes: CVPixelBufferCreationAttributes
    public init(pixelBufferAttributes attributes: CVPixelBufferCreationAttributes, configuration: Configuration = .init()) throws {
      let d = NSMutableDictionary(); for (k, v) in CVPixelBufferAttributes(attributes).rawAttributes { d[k as NSString] = v }
      var p: CVPixelBufferPool?; try CVError.check(CVPixelBufferPoolCreate(nil, [kCVPixelBufferPoolMinimumBufferCountKey: configuration.minimumBufferCount, kCVPixelBufferPoolMaximumBufferAgeKey: configuration.ageOutDuration] as NSDictionary, d, &p)); pool = p!; pixelBufferAttributes = attributes
    }
    public init(unsafePool: sending CVPixelBufferPool) {
      pool = unsafePool; var all: [String: any Sendable] = [:]; for (k, v) in plain(unsafePool.attributes) { all[k] = asInt(v) ?? v as? Bool }
      if plain(unsafePool.attributes)[kCVPixelBufferIOSurfacePropertiesKey as String] != nil { all[kCVPixelBufferIOSurfacePropertiesKey as String] = [String: any Sendable]() }; pixelBufferAttributes = .init(CVPixelBufferAttributes(rawAttributes: all))!
    }
    public func makeMutablePixelBuffer(_ attributes: AllocationAttributes = .init()) throws -> CVMutablePixelBuffer {
      var b: CVPixelBuffer?; let aux: NSDictionary? = attributes.allocationThreshold.map { [kCVPixelBufferPoolAllocationThresholdKey: $0] }
      try CVError.check(CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(nil, pool, aux, &b)); let made = CVMutablePixelBuffer(unsafeBuffer: b!); if let c = pixelBufferAttributes.attachments { made.attachments.update(from: c) }; return made
    }
    public func flush(agedOutOnly: Bool = true) { CVPixelBufferPoolFlush(pool, agedOutOnly ? [] : .excessBuffers) }
  }
}
extension CVBuffer {
  public typealias Attributes = CVPixelBufferAttributes
  public typealias CreationAttributes = CVPixelBufferCreationAttributes
  public typealias Padding = CVPixelBufferPadding
  public typealias PlaneProperties = CVPixelBufferPlaneProperties
  public typealias Size = CVImageSize
  public typealias OriginPosition = CVImageBufferOriginPosition
}
