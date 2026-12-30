@_exported import Foundation
import CoreFoundation

// Memory for pictures that has an owner, a number, planes and attachments. Other programs can't look it up by its number.

public typealias IOSurfaceRef = IOSurface
public typealias IOSurfaceID = UInt32
public struct IOSurfacePropertyKey: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let allocSizeKey = Self(rawValue: "IOSurfaceAllocSize")
  public static let bytesPerElement = Self(rawValue: "IOSurfaceBytesPerElement")
  public static let bytesPerRow = Self(rawValue: "IOSurfaceBytesPerRow")
  public static let cacheMode = Self(rawValue: "IOSurfaceCacheMode")
  public static let elementHeight = Self(rawValue: "IOSurfaceElementHeight")
  public static let elementWidth = Self(rawValue: "IOSurfaceElementWidth")
  public static let height = Self(rawValue: "IOSurfaceHeight")
  public static let offset = Self(rawValue: "IOSurfaceOffset")
  public static let pixelFormat = Self(rawValue: "IOSurfacePixelFormat")
  public static let pixelSizeCastingAllowed = Self(rawValue: "IOSurfacePixelSizeCastingAllowed")
  public static let planeBase = Self(rawValue: "IOSurfacePlaneBase")
  public static let planeBytesPerElement = Self(rawValue: "IOSurfacePlaneBytesPerElement")
  public static let planeBytesPerRow = Self(rawValue: "IOSurfacePlaneBytesPerRow")
  public static let planeElementHeight = Self(rawValue: "IOSurfacePlaneElementHeight")
  public static let planeElementWidth = Self(rawValue: "IOSurfacePlaneElementWidth")
  public static let planeHeight = Self(rawValue: "IOSurfacePlaneHeight")
  public static let planeInfo = Self(rawValue: "IOSurfacePlaneInfo")
  public static let planeOffset = Self(rawValue: "IOSurfacePlaneOffset")
  public static let planeSize = Self(rawValue: "IOSurfacePlaneSize")
  public static let planeWidth = Self(rawValue: "IOSurfacePlaneWidth")
  public static let width = Self(rawValue: "IOSurfaceWidth")
  public static let allocSize = Self(rawValue: "IOSurfaceAllocSize")
  public static let name = Self(rawValue: "IOSurfaceName")
}
nonisolated(unsafe) public let kIOSurfaceAllocSize: CFString = "IOSurfaceAllocSize"
nonisolated(unsafe) public let kIOSurfaceBytesPerElement: CFString = "IOSurfaceBytesPerElement"
nonisolated(unsafe) public let kIOSurfaceBytesPerRow: CFString = "IOSurfaceBytesPerRow"
nonisolated(unsafe) public let kIOSurfaceCacheMode: CFString = "IOSurfaceCacheMode"
nonisolated(unsafe) public let kIOSurfaceColorSpace: CFString = "IOSurfaceColorSpace"
nonisolated(unsafe) public let kIOSurfaceElementHeight: CFString = "IOSurfaceElementHeight"
nonisolated(unsafe) public let kIOSurfaceElementWidth: CFString = "IOSurfaceElementWidth"
nonisolated(unsafe) public let kIOSurfaceHeight: CFString = "IOSurfaceHeight"
nonisolated(unsafe) public let kIOSurfaceICCProfile: CFString = "IOSurfaceICCProfile"
nonisolated(unsafe) public let kIOSurfaceIsGlobal: CFString = "IOSurfaceIsGlobal"
nonisolated(unsafe) public let kIOSurfaceName: CFString = "IOSurfaceName"
nonisolated(unsafe) public let kIOSurfaceOffset: CFString = "IOSurfaceOffset"
nonisolated(unsafe) public let kIOSurfacePixelFormat: CFString = "IOSurfacePixelFormat"
nonisolated(unsafe) public let kIOSurfacePixelSizeCastingAllowed: CFString = "IOSurfacePixelSizeCastingAllowed"
nonisolated(unsafe) public let kIOSurfacePlaneBase: CFString = "IOSurfacePlaneBase"
nonisolated(unsafe) public let kIOSurfacePlaneBitsPerElement: CFString = "IOSurfacePlaneBitsPerElement"
nonisolated(unsafe) public let kIOSurfacePlaneBytesPerElement: CFString = "IOSurfacePlaneBytesPerElement"
nonisolated(unsafe) public let kIOSurfacePlaneBytesPerRow: CFString = "IOSurfacePlaneBytesPerRow"
nonisolated(unsafe) public let kIOSurfacePlaneComponentBitDepths: CFString = "IOSurfacePlaneComponentBitDepths"
nonisolated(unsafe) public let kIOSurfacePlaneComponentBitOffsets: CFString = "IOSurfacePlaneComponentBitOffsets"
nonisolated(unsafe) public let kIOSurfacePlaneComponentNames: CFString = "IOSurfacePlaneComponentNames"
nonisolated(unsafe) public let kIOSurfacePlaneComponentRanges: CFString = "IOSurfacePlaneComponentRanges"
nonisolated(unsafe) public let kIOSurfacePlaneComponentTypes: CFString = "IOSurfacePlaneComponentTypes"
nonisolated(unsafe) public let kIOSurfacePlaneElementHeight: CFString = "IOSurfacePlaneElementHeight"
nonisolated(unsafe) public let kIOSurfacePlaneElementWidth: CFString = "IOSurfacePlaneElementWidth"
nonisolated(unsafe) public let kIOSurfacePlaneHeight: CFString = "IOSurfacePlaneHeight"
nonisolated(unsafe) public let kIOSurfacePlaneInfo: CFString = "IOSurfacePlaneInfo"
nonisolated(unsafe) public let kIOSurfacePlaneOffset: CFString = "IOSurfacePlaneOffset"
nonisolated(unsafe) public let kIOSurfacePlaneSize: CFString = "IOSurfacePlaneSize"
nonisolated(unsafe) public let kIOSurfacePlaneWidth: CFString = "IOSurfacePlaneWidth"
nonisolated(unsafe) public let kIOSurfaceSubsampling: CFString = "IOSurfaceSubsampling"
nonisolated(unsafe) public let kIOSurfaceWidth: CFString = "IOSurfaceWidth"
nonisolated(unsafe) public let kIOSurfaceContentHeadroom: CFString = "IOSurfaceContentHeadroom"
public struct IOSurfaceLockOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let readOnly = Self(rawValue: 1), avoidSync = Self(rawValue: 2) }
public struct IOSurfacePurgeabilityState: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let purgeableNonVolatile = Self([]), purgeableVolatile = Self(rawValue: 1), purgeableEmpty = Self(rawValue: 2), purgeableKeepCurrent = Self(rawValue: 3) }
public struct IOSurfaceMemoryLedgerFlags: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let noFootprint = Self(rawValue: 1) }
public let kIOSurfaceSuccess: Int32 = 0
public let kIOSurfaceDefaultCache = 0, kIOSurfaceInhibitCache = 1, kIOSurfaceWriteThruCache = 2, kIOSurfaceCopybackCache = 3, kIOSurfaceWriteCombineCache = 4, kIOSurfaceCopybackInnerCache = 5
public let kIOSurfaceMapCacheShift = 8, kIOSurfaceMapDefaultCache = 0, kIOSurfaceMapInhibitCache = 1 << 8, kIOSurfaceMapWriteThruCache = 2 << 8, kIOSurfaceMapCopybackCache = 3 << 8, kIOSurfaceMapWriteCombineCache = 4 << 8, kIOSurfaceMapCopybackInnerCache = 5 << 8

open class IOSurface: NSObject, @unchecked Sendable {
  struct Plane { var width = 0, height = 0, elementWidth = 1, elementHeight = 1, bytesPerElement = 1, bytesPerRow = 0, offset = 0 }
  private static let table = NSLock()
  nonisolated(unsafe) private static var last: UInt32 = 0
  private struct Weak { weak var surface: IOSurface? }
  nonisolated(unsafe) private static var all: [UInt32: Weak] = [:]
  static func find(_ id: UInt32) -> IOSurface? { table.withLock { all[id]?.surface } }

  private let lock = NSLock(), whole: Plane, planes: [Plane]
  private var attached: [String: Any] = [:], uses: Int32 = 0, changes: UInt32 = 0, locks: [IOSurfaceLockOptions] = []
  public let allocationSize: Int, baseAddress: UnsafeMutableRawPointer, pixelFormat: UInt32, surfaceID: IOSurfaceID, allowsPixelSizeCasting: Bool
  let created: [String: Any]

  /// Needs a width and a height, or a size for the memory. Rows are 16 bytes apart at least, unless the properties say otherwise.
  public convenience init?(properties: [IOSurfacePropertyKey: Any]) { self.init(Dictionary(uniqueKeysWithValues: properties.map { ($0.key.rawValue, $0.value) })) }
  init?(_ p: [String: Any]) {
    func number(_ d: [String: Any], _ key: String) -> Int? { (d["IOSurface" + key] as? NSNumber)?.intValue ?? d["IOSurface" + key] as? Int }
    func aligned(_ n: Int) -> Int { (n + 127) & ~127 }
    var w = Plane(); w.width = number(p, "Width") ?? 0; w.height = number(p, "Height") ?? 0; w.bytesPerElement = number(p, "BytesPerElement") ?? 1
    w.elementWidth = max(1, number(p, "ElementWidth") ?? 1); w.elementHeight = max(1, number(p, "ElementHeight") ?? 1); w.offset = number(p, "Offset") ?? 0
    guard w.width >= 0, w.height >= 0, w.bytesPerElement >= 0, w.offset >= 0 else { return nil }
    let least = (w.width + w.elementWidth - 1) / w.elementWidth * w.bytesPerElement; w.bytesPerRow = number(p, "BytesPerRow") ?? aligned(least)
    guard w.bytesPerRow >= least else { return nil }
    var size = w.offset + w.bytesPerRow * ((w.height + w.elementHeight - 1) / w.elementHeight), list: [Plane] = []
    if let info = p["IOSurfacePlaneInfo"] as? [[String: Any]] ?? (p["IOSurfacePlaneInfo"] as? [[IOSurfacePropertyKey: Any]])?.map({ Dictionary(uniqueKeysWithValues: $0.map { ($0.key.rawValue, $0.value) }) }) {
      var next = 0, most = 0
      for one in info {
        var q = Plane(); q.width = number(one, "PlaneWidth") ?? 0; q.height = number(one, "PlaneHeight") ?? 0; q.bytesPerElement = number(one, "PlaneBytesPerElement") ?? 1
        q.elementWidth = max(1, number(one, "PlaneElementWidth") ?? 1); q.elementHeight = max(1, number(one, "PlaneElementHeight") ?? 1)
        let least = (q.width + q.elementWidth - 1) / q.elementWidth * q.bytesPerElement; q.bytesPerRow = number(one, "PlaneBytesPerRow") ?? aligned(least); q.offset = number(one, "PlaneOffset") ?? next
        guard q.width >= 0, q.height >= 0, q.offset >= 0, q.bytesPerRow >= least else { return nil }
        let needs = q.bytesPerRow * ((q.height + q.elementHeight - 1) / q.elementHeight), given = number(one, "PlaneSize") ?? needs; guard given >= needs else { return nil }
        next = q.offset + aligned(given); most = max(most, next); list.append(q)
      }
      size = list.isEmpty ? size : most
    }
    if let wanted = number(p, "AllocSize") { guard wanted >= size else { return nil }; size = wanted }
    guard size > 0 else { return nil }
    size = (size + 16383) & ~16383
    whole = w; planes = list; allocationSize = size; created = p; pixelFormat = UInt32(truncatingIfNeeded: number(p, "PixelFormat") ?? 0); allowsPixelSizeCasting = (p["IOSurfacePixelSizeCastingAllowed"] as? Bool) ?? true
    baseAddress = .allocate(byteCount: size, alignment: 4096); memset(baseAddress, 0, size)
    surfaceID = Self.table.withLock { Self.last += 1; return Self.last }
    super.init(); Self.table.withLock { Self.all[surfaceID] = Weak(surface: self) }
  }
  public required init?(coder: NSCoder) { nil }
  deinit { baseAddress.deallocate(); let id = surfaceID; Self.table.withLock { Self.all[id] = nil } }

  open var width: Int { whole.width }
  open var height: Int { whole.height }
  open var bytesPerRow: Int { whole.bytesPerRow }
  open var bytesPerElement: Int { whole.bytesPerElement }
  open var elementWidth: Int { whole.elementWidth }
  open var elementHeight: Int { whole.elementHeight }
  open var planeCount: Int { planes.count }
  /// Goes up each time somebody could have written
  open var seed: UInt32 { lock.withLock { changes } }
  open var localUseCount: Int32 { lock.withLock { uses } }
  open var isInUse: Bool { localUseCount > 0 }
  open func incrementUseCount() { lock.withLock { uses += 1 } }
  open func decrementUseCount() { lock.withLock { uses = max(0, uses - 1) } }
  @discardableResult open func lock(options: IOSurfaceLockOptions = [], seed: UnsafeMutablePointer<UInt32>?) -> Int32 { lock.withLock { locks.append(options); if !options.contains(.readOnly) { changes &+= 1 }; seed?.pointee = changes; return kIOSurfaceSuccess } }
  @discardableResult open func unlock(options: IOSurfaceLockOptions = [], seed: UnsafeMutablePointer<UInt32>?) -> Int32 { lock.withLock { guard locks.popLast() != nil else { return Int32(bitPattern: 0xE00002C2) }; seed?.pointee = changes; return kIOSurfaceSuccess } }
  /// Nothing takes the memory away here, so it always stays.
  @discardableResult open func setPurgeable(_ newState: IOSurfacePurgeabilityState, oldState: UnsafeMutablePointer<IOSurfacePurgeabilityState>?) -> Int32 { oldState?.pointee = .purgeableNonVolatile; return kIOSurfaceSuccess }

  private func plane(_ i: Int) -> Plane { planes.isEmpty && i == 0 ? whole : planes.indices.contains(i) ? planes[i] : Plane(width: 0, height: 0, elementWidth: 0, elementHeight: 0, bytesPerElement: 0) }
  open func widthOfPlane(at i: Int) -> Int { plane(i).width }
  open func heightOfPlane(at i: Int) -> Int { plane(i).height }
  open func bytesPerRowOfPlane(at i: Int) -> Int { plane(i).bytesPerRow }
  open func bytesPerElementOfPlane(at i: Int) -> Int { plane(i).bytesPerElement }
  open func elementWidthOfPlane(at i: Int) -> Int { plane(i).elementWidth }
  open func elementHeightOfPlane(at i: Int) -> Int { plane(i).elementHeight }
  open func baseAddressOfPlane(at i: Int) -> UnsafeMutableRawPointer { baseAddress + plane(i).offset }

  open func setAttachment(_ value: Any, forKey key: String) { lock.withLock { attached[key] = value } }
  open func attachment(forKey key: String) -> Any? { lock.withLock { attached[key] } }
  open func removeAttachment(forKey key: String) { lock.withLock { attached[key] = nil } }
  open func setAllAttachments(_ all: [String: Any]) { lock.withLock { attached = all } }
  open func allAttachments() -> [String: Any]? { lock.withLock { attached.isEmpty ? nil : attached } }
  open func removeAllAttachments() { lock.withLock { attached = [:] } }
}

private func words(_ d: CFDictionary) -> [String: Any] {
  func plain(_ v: Any) -> Any { (v as? NSDictionary).map(words) ?? (v as? NSArray).map { $0.map(plain) } ?? v }
  var out: [String: Any] = [:]; d.enumerateKeysAndObjects(options: []) { key, value, _ in if let key = key as? String { out[key] = plain(value) } else if let key = key as? NSString { out[key as String] = plain(value) } }; return out
}
public func IOSurfaceCreate(_ properties: CFDictionary) -> IOSurfaceRef? { IOSurface(words(properties)) }
public func IOSurfaceLookup(_ id: IOSurfaceID) -> IOSurfaceRef? { IOSurface.find(id) }
public func IOSurfaceGetID(_ s: IOSurfaceRef) -> IOSurfaceID { s.surfaceID }
public func IOSurfaceGetTypeID() -> CFTypeID { 0x494F }
@discardableResult public func IOSurfaceLock(_ s: IOSurfaceRef, _ options: IOSurfaceLockOptions, _ seed: UnsafeMutablePointer<UInt32>?) -> Int32 { s.lock(options: options, seed: seed) }
@discardableResult public func IOSurfaceUnlock(_ s: IOSurfaceRef, _ options: IOSurfaceLockOptions, _ seed: UnsafeMutablePointer<UInt32>?) -> Int32 { s.unlock(options: options, seed: seed) }
public func IOSurfaceGetAllocSize(_ s: IOSurfaceRef) -> Int { s.allocationSize }
public func IOSurfaceGetWidth(_ s: IOSurfaceRef) -> Int { s.width }
public func IOSurfaceGetHeight(_ s: IOSurfaceRef) -> Int { s.height }
public func IOSurfaceGetBytesPerElement(_ s: IOSurfaceRef) -> Int { s.bytesPerElement }
public func IOSurfaceGetBytesPerRow(_ s: IOSurfaceRef) -> Int { s.bytesPerRow }
public func IOSurfaceGetBaseAddress(_ s: IOSurfaceRef) -> UnsafeMutableRawPointer { s.baseAddress }
public func IOSurfaceGetElementWidth(_ s: IOSurfaceRef) -> Int { s.elementWidth }
public func IOSurfaceGetElementHeight(_ s: IOSurfaceRef) -> Int { s.elementHeight }
public func IOSurfaceGetPixelFormat(_ s: IOSurfaceRef) -> UInt32 { s.pixelFormat }
public func IOSurfaceGetSeed(_ s: IOSurfaceRef) -> UInt32 { s.seed }
public func IOSurfaceGetPlaneCount(_ s: IOSurfaceRef) -> Int { s.planeCount }
public func IOSurfaceGetWidthOfPlane(_ s: IOSurfaceRef, _ i: Int) -> Int { s.widthOfPlane(at: i) }
public func IOSurfaceGetHeightOfPlane(_ s: IOSurfaceRef, _ i: Int) -> Int { s.heightOfPlane(at: i) }
public func IOSurfaceGetBytesPerElementOfPlane(_ s: IOSurfaceRef, _ i: Int) -> Int { s.bytesPerElementOfPlane(at: i) }
public func IOSurfaceGetBytesPerRowOfPlane(_ s: IOSurfaceRef, _ i: Int) -> Int { s.bytesPerRowOfPlane(at: i) }
public func IOSurfaceGetBaseAddressOfPlane(_ s: IOSurfaceRef, _ i: Int) -> UnsafeMutableRawPointer { s.baseAddressOfPlane(at: i) }
public func IOSurfaceGetElementWidthOfPlane(_ s: IOSurfaceRef, _ i: Int) -> Int { s.elementWidthOfPlane(at: i) }
public func IOSurfaceGetElementHeightOfPlane(_ s: IOSurfaceRef, _ i: Int) -> Int { s.elementHeightOfPlane(at: i) }
/// What a component is called and how its bits lie isn't kept.
public func IOSurfaceGetNumberOfComponentsOfPlane(_ s: IOSurfaceRef, _ i: Int) -> Int { 0 }
public func IOSurfaceGetBitDepthOfComponentOfPlane(_ s: IOSurfaceRef, _ i: Int, _ component: Int) -> Int { 0 }
public func IOSurfaceGetBitOffsetOfComponentOfPlane(_ s: IOSurfaceRef, _ i: Int, _ component: Int) -> Int { 0 }
public func IOSurfaceSetValue(_ s: IOSurfaceRef, _ key: CFString, _ value: CFTypeRef) { s.setAttachment(value, forKey: key as String) }
public func IOSurfaceCopyValue(_ s: IOSurfaceRef, _ key: CFString) -> CFTypeRef? { s.attachment(forKey: key as String).map { $0 as AnyObject } }
public func IOSurfaceRemoveValue(_ s: IOSurfaceRef, _ key: CFString) { s.removeAttachment(forKey: key as String) }
public func IOSurfaceSetValues(_ s: IOSurfaceRef, _ values: CFDictionary) { for (key, value) in words(values) { s.setAttachment(value, forKey: key) } }
public func IOSurfaceCopyAllValues(_ s: IOSurfaceRef) -> CFDictionary? { s.allAttachments().map { NSDictionary(dictionary: $0) } }
public func IOSurfaceRemoveAllValues(_ s: IOSurfaceRef) { s.removeAllAttachments() }
public func IOSurfaceIncrementUseCount(_ s: IOSurfaceRef) { s.incrementUseCount() }
public func IOSurfaceDecrementUseCount(_ s: IOSurfaceRef) { s.decrementUseCount() }
public func IOSurfaceGetUseCount(_ s: IOSurfaceRef) -> Int32 { s.localUseCount }
public func IOSurfaceIsInUse(_ s: IOSurfaceRef) -> Bool { s.isInUse }
public func IOSurfaceAllowsPixelSizeCasting(_ s: IOSurfaceRef) -> Bool { s.allowsPixelSizeCasting }
@discardableResult public func IOSurfaceSetPurgeable(_ s: IOSurfaceRef, _ newState: IOSurfacePurgeabilityState, _ oldState: UnsafeMutablePointer<IOSurfacePurgeabilityState>?) -> Int32 { s.setPurgeable(newState, oldState: oldState) }
public func IOSurfaceGetPropertyMaximum(_ property: CFString) -> Int { ["IOSurfaceWidth", "IOSurfaceHeight"].contains(property as String) ? 16384 : (property as String).hasSuffix("BytesPerRow") ? 32768 : Int(Int32.max) }
public func IOSurfaceGetPropertyAlignment(_ property: CFString) -> Int { (property as String).hasSuffix("BytesPerRow") ? 128 : (property as String).hasSuffix("Offset") ? 16384 : 1 }
public func IOSurfaceAlignProperty(_ property: CFString, _ value: Int) -> Int { let a = IOSurfaceGetPropertyAlignment(property); return (value + a - 1) / a * a }
