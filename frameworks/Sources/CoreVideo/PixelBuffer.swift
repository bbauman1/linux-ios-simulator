@_exported import CoreFoundation
@_exported import CoreGraphics
@_exported import IOSurface
import Foundation

public typealias OSType = UInt32

// Pictures in plain memory, as cameras, video and machine learning hand them around. The memory is ordinary, never a graphics processor's.

public typealias CVReturn = Int32
public typealias CVOptionFlags = UInt64
public let kCVReturnSuccess: CVReturn = 0, kCVReturnFirst: CVReturn = -6660, kCVReturnError: CVReturn = -6660, kCVReturnInvalidArgument: CVReturn = -6661, kCVReturnAllocationFailed: CVReturn = -6662, kCVReturnUnsupported: CVReturn = -6663
public let kCVReturnInvalidPixelFormat: CVReturn = -6680, kCVReturnInvalidSize: CVReturn = -6681, kCVReturnInvalidPixelBufferAttributes: CVReturn = -6682, kCVReturnPixelBufferNotOpenGLCompatible: CVReturn = -6683, kCVReturnPixelBufferNotMetalCompatible: CVReturn = -6684
public let kCVReturnWouldExceedAllocationThreshold: CVReturn = -6689, kCVReturnPoolAllocationFailed: CVReturn = -6690, kCVReturnInvalidPoolAttributes: CVReturn = -6691, kCVReturnRetry: CVReturn = -6692, kCVReturnLast: CVReturn = -6699

public let kCVPixelFormatType_32ARGB: OSType = 0x20, kCVPixelFormatType_24RGB: OSType = 0x18, kCVPixelFormatType_16BE555: OSType = 0x10, kCVPixelFormatType_1Monochrome: OSType = 1, kCVPixelFormatType_8Indexed: OSType = 8
public let kCVPixelFormatType_32BGRA = code("BGRA"), kCVPixelFormatType_32RGBA = code("RGBA"), kCVPixelFormatType_32ABGR = code("ABGR"), kCVPixelFormatType_24BGR = code("24BG"), kCVPixelFormatType_16LE565 = code("L565"), kCVPixelFormatType_16LE555 = code("L555"), kCVPixelFormatType_16LE5551 = code("5551"), kCVPixelFormatType_16BE565 = code("B565")
public let kCVPixelFormatType_64ARGB = code("b64a"), kCVPixelFormatType_64RGBALE = code("l64r"), kCVPixelFormatType_48RGB = code("b48r"), kCVPixelFormatType_30RGB = code("R10k"), kCVPixelFormatType_ARGB2101010LEPacked = code("l10r"), kCVPixelFormatType_32AlphaGray = code("b32a"), kCVPixelFormatType_16Gray = code("b16g")
public let kCVPixelFormatType_OneComponent8 = code("L008"), kCVPixelFormatType_OneComponent16 = code("L016"), kCVPixelFormatType_OneComponent16Half = code("L00h"), kCVPixelFormatType_OneComponent32Float = code("L00f"), kCVPixelFormatType_OneComponent10 = code("L010")
public let kCVPixelFormatType_TwoComponent8 = code("2C08"), kCVPixelFormatType_TwoComponent16 = code("2C16"), kCVPixelFormatType_TwoComponent16Half = code("2C0h"), kCVPixelFormatType_TwoComponent32Float = code("2C0f")
public let kCVPixelFormatType_64RGBAHalf = code("RGhA"), kCVPixelFormatType_128RGBAFloat = code("RGfA"), kCVPixelFormatType_DisparityFloat16 = code("hdis"), kCVPixelFormatType_DisparityFloat32 = code("fdis"), kCVPixelFormatType_DepthFloat16 = code("hdep"), kCVPixelFormatType_DepthFloat32 = code("fdep")
public let kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange = code("420v"), kCVPixelFormatType_420YpCbCr8BiPlanarFullRange = code("420f"), kCVPixelFormatType_422YpCbCr8BiPlanarVideoRange = code("422v"), kCVPixelFormatType_422YpCbCr8BiPlanarFullRange = code("422f"), kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange = code("444v"), kCVPixelFormatType_444YpCbCr8BiPlanarFullRange = code("444f")
public let kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange = code("x420"), kCVPixelFormatType_420YpCbCr10BiPlanarFullRange = code("xf20"), kCVPixelFormatType_422YpCbCr10BiPlanarVideoRange = code("x422"), kCVPixelFormatType_422YpCbCr10BiPlanarFullRange = code("xf22"), kCVPixelFormatType_444YpCbCr10BiPlanarVideoRange = code("x444"), kCVPixelFormatType_444YpCbCr10BiPlanarFullRange = code("xf44")
public let kCVPixelFormatType_420YpCbCr8Planar = code("y420"), kCVPixelFormatType_420YpCbCr8PlanarFullRange = code("f420"), kCVPixelFormatType_422YpCbCr8 = code("2vuy"), kCVPixelFormatType_422YpCbCr8_yuvs = code("yuvs"), kCVPixelFormatType_422YpCbCr8FullRange = code("yuvf"), kCVPixelFormatType_4444YpCbCrA8 = code("v408"), kCVPixelFormatType_4444AYpCbCr8 = code("y408"), kCVPixelFormatType_444YpCbCr8 = code("v308")

nonisolated(unsafe) public let kCVPixelBufferPixelFormatTypeKey: CFString = "PixelFormatType", kCVPixelBufferMemoryAllocatorKey: CFString = "MemoryAllocator", kCVPixelBufferWidthKey: CFString = "Width", kCVPixelBufferHeightKey: CFString = "Height"
nonisolated(unsafe) public let kCVPixelBufferExtendedPixelsLeftKey: CFString = "ExtendedPixelsLeft", kCVPixelBufferExtendedPixelsTopKey: CFString = "ExtendedPixelsTop", kCVPixelBufferExtendedPixelsRightKey: CFString = "ExtendedPixelsRight", kCVPixelBufferExtendedPixelsBottomKey: CFString = "ExtendedPixelsBottom"
nonisolated(unsafe) public let kCVPixelBufferBytesPerRowAlignmentKey: CFString = "BytesPerRowAlignment", kCVPixelBufferCGBitmapContextCompatibilityKey: CFString = "CGBitmapContextCompatibility", kCVPixelBufferCGImageCompatibilityKey: CFString = "CGImageCompatibility", kCVPixelBufferOpenGLCompatibilityKey: CFString = "OpenGLCompatibility"
nonisolated(unsafe) public let kCVPixelBufferPlaneAlignmentKey: CFString = "PlaneAlignment", kCVPixelBufferIOSurfacePropertiesKey: CFString = "IOSurfaceProperties", kCVPixelBufferOpenGLESCompatibilityKey: CFString = "OpenGLESCompatibility", kCVPixelBufferMetalCompatibilityKey: CFString = "MetalCompatibility", kCVPixelBufferOpenGLESTextureCacheCompatibilityKey: CFString = "OpenGLESTextureCacheCompatibility"
nonisolated(unsafe) public let kCVBufferPropagatedAttachmentsKey: CFString = "CVPropagatedAttachments", kCVBufferNonPropagatedAttachmentsKey: CFString = "CVNonPropagatedAttachments", kCVBufferMovieTimeKey: CFString = "CVBufferMovieTime", kCVBufferTimeValueKey: CFString = "TimeValue", kCVBufferTimeScaleKey: CFString = "TimeScale"
nonisolated(unsafe) public let kCVImageBufferCGColorSpaceKey: CFString = "CGColorSpace", kCVImageBufferCleanApertureKey: CFString = "CVCleanAperture", kCVImageBufferCleanApertureWidthKey: CFString = "Width", kCVImageBufferCleanApertureHeightKey: CFString = "Height", kCVImageBufferCleanApertureHorizontalOffsetKey: CFString = "HorizontalOffset", kCVImageBufferCleanApertureVerticalOffsetKey: CFString = "VerticalOffset"
nonisolated(unsafe) public let kCVImageBufferPixelAspectRatioKey: CFString = "CVPixelAspectRatio", kCVImageBufferPixelAspectRatioHorizontalSpacingKey: CFString = "HorizontalSpacing", kCVImageBufferPixelAspectRatioVerticalSpacingKey: CFString = "VerticalSpacing", kCVImageBufferDisplayDimensionsKey: CFString = "DisplayDimensions", kCVImageBufferDisplayWidthKey: CFString = "Width", kCVImageBufferDisplayHeightKey: CFString = "Height"
nonisolated(unsafe) public let kCVImageBufferGammaLevelKey: CFString = "CVImageBufferGammaLevel", kCVImageBufferICCProfileKey: CFString = "CVImageBufferICCProfile", kCVImageBufferYCbCrMatrixKey: CFString = "CVImageBufferYCbCrMatrix", kCVImageBufferColorPrimariesKey: CFString = "CVImageBufferColorPrimaries", kCVImageBufferTransferFunctionKey: CFString = "CVImageBufferTransferFunction"
nonisolated(unsafe) public let kCVImageBufferYCbCrMatrix_ITU_R_709_2: CFString = "ITU_R_709_2", kCVImageBufferYCbCrMatrix_ITU_R_601_4: CFString = "ITU_R_601_4", kCVImageBufferYCbCrMatrix_ITU_R_2020: CFString = "ITU_R_2020", kCVImageBufferYCbCrMatrix_SMPTE_240M_1995: CFString = "SMPTE_240M_1995"
nonisolated(unsafe) public let kCVImageBufferColorPrimaries_ITU_R_709_2: CFString = "ITU_R_709_2", kCVImageBufferColorPrimaries_EBU_3213: CFString = "EBU_3213", kCVImageBufferColorPrimaries_SMPTE_C: CFString = "SMPTE_C", kCVImageBufferColorPrimaries_P22: CFString = "P22", kCVImageBufferColorPrimaries_DCI_P3: CFString = "DCI_P3", kCVImageBufferColorPrimaries_P3_D65: CFString = "P3_D65", kCVImageBufferColorPrimaries_ITU_R_2020: CFString = "ITU_R_2020"
nonisolated(unsafe) public let kCVImageBufferTransferFunction_ITU_R_709_2: CFString = "ITU_R_709_2", kCVImageBufferTransferFunction_SMPTE_240M_1995: CFString = "SMPTE_240M_1995", kCVImageBufferTransferFunction_UseGamma: CFString = "UseGamma", kCVImageBufferTransferFunction_sRGB: CFString = "IEC_sRGB", kCVImageBufferTransferFunction_ITU_R_2020: CFString = "ITU_R_2020", kCVImageBufferTransferFunction_SMPTE_ST_428_1: CFString = "SMPTE_ST_428_1", kCVImageBufferTransferFunction_SMPTE_ST_2084_PQ: CFString = "SMPTE_ST_2084_PQ", kCVImageBufferTransferFunction_ITU_R_2100_HLG: CFString = "ITU_R_2100_HLG", kCVImageBufferTransferFunction_Linear: CFString = "Linear"

public enum CVAttachmentMode: UInt32, Sendable { case shouldNotPropagate, shouldPropagate }
public struct CVPixelBufferLockFlags: OptionSet, Sendable {
  public let rawValue: CVOptionFlags
  public init(rawValue: CVOptionFlags) { self.rawValue = rawValue }
  public static let readOnly = Self(rawValue: 1)
}
public typealias CVPixelBufferReleaseBytesCallback = @Sendable (UnsafeMutableRawPointer?, UnsafeRawPointer?) -> Void
public typealias CVPixelBufferReleasePlanarBytesCallback = @Sendable (UnsafeMutableRawPointer?, UnsafeRawPointer?, Int, Int, UnsafeMutablePointer<UnsafeRawPointer?>?) -> Void

/// How one part of a format lies in memory: its share of the width and height, and the bytes for one place.
struct Layout {
  var across: Int, down: Int, bytes: Int
  var block = 1  // pixels side by side that share these bytes
  static func of(_ format: OSType) -> [Layout]? {
    func one(_ bytes: Int) -> [Layout] { [Layout(across: 1, down: 1, bytes: bytes)] }
    func two(_ across: Int, _ down: Int, _ bytes: Int) -> [Layout] { [Layout(across: 1, down: 1, bytes: bytes), Layout(across: across, down: down, bytes: 2 * bytes)] }
    switch format {
    case kCVPixelFormatType_32BGRA, kCVPixelFormatType_32RGBA, kCVPixelFormatType_32ABGR, kCVPixelFormatType_32ARGB, kCVPixelFormatType_30RGB, kCVPixelFormatType_ARGB2101010LEPacked, kCVPixelFormatType_32AlphaGray, kCVPixelFormatType_4444YpCbCrA8, kCVPixelFormatType_4444AYpCbCr8: return one(4)
    case kCVPixelFormatType_24RGB, kCVPixelFormatType_24BGR, kCVPixelFormatType_444YpCbCr8: return one(3)
    case kCVPixelFormatType_16LE565, kCVPixelFormatType_16LE555, kCVPixelFormatType_16LE5551, kCVPixelFormatType_16BE565, kCVPixelFormatType_16BE555, kCVPixelFormatType_16Gray, kCVPixelFormatType_OneComponent16, kCVPixelFormatType_OneComponent10, kCVPixelFormatType_OneComponent16Half, kCVPixelFormatType_TwoComponent8, kCVPixelFormatType_DisparityFloat16, kCVPixelFormatType_DepthFloat16, kCVPixelFormatType_422YpCbCr8, kCVPixelFormatType_422YpCbCr8_yuvs, kCVPixelFormatType_422YpCbCr8FullRange: return one(2)
    case kCVPixelFormatType_OneComponent8, kCVPixelFormatType_8Indexed: return one(1)
    case kCVPixelFormatType_OneComponent32Float, kCVPixelFormatType_DisparityFloat32, kCVPixelFormatType_DepthFloat32, kCVPixelFormatType_TwoComponent16, kCVPixelFormatType_TwoComponent16Half: return one(4)
    case kCVPixelFormatType_64ARGB, kCVPixelFormatType_64RGBALE, kCVPixelFormatType_64RGBAHalf, kCVPixelFormatType_TwoComponent32Float: return one(8)
    case kCVPixelFormatType_48RGB: return one(6)
    case kCVPixelFormatType_128RGBAFloat: return one(16)
    case kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange: return two(2, 2, 1)
    case kCVPixelFormatType_422YpCbCr8BiPlanarVideoRange, kCVPixelFormatType_422YpCbCr8BiPlanarFullRange: return two(2, 1, 1)
    case kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange, kCVPixelFormatType_444YpCbCr8BiPlanarFullRange: return two(1, 1, 1)
    case kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange, kCVPixelFormatType_420YpCbCr10BiPlanarFullRange: return two(2, 2, 2)
    case kCVPixelFormatType_422YpCbCr10BiPlanarVideoRange, kCVPixelFormatType_422YpCbCr10BiPlanarFullRange: return two(2, 1, 2)
    case kCVPixelFormatType_444YpCbCr10BiPlanarVideoRange, kCVPixelFormatType_444YpCbCr10BiPlanarFullRange: return two(1, 1, 2)
    case kCVPixelFormatType_420YpCbCr8Planar, kCVPixelFormatType_420YpCbCr8PlanarFullRange: return [Layout(across: 1, down: 1, bytes: 1), Layout(across: 2, down: 2, bytes: 1), Layout(across: 2, down: 2, bytes: 1)]
    default: return more(format)
    }
  }
}

public class CVBuffer: Hashable, @unchecked Sendable {
  struct Plane { var width: Int, height: Int, rowBytes: Int, start: UnsafeMutableRawPointer
    /// Bytes from the first pixel to the end of the last row. Rows with room on their left end earlier than a whole row after their first pixel.
    var before = 0
    var reach: Int { max(0, rowBytes * height - before) }
  }
  let width: Int, height: Int, format: OSType, planes: [Plane], isPlanar: Bool, size: Int
  let surface: IOSurface?  // whose memory it is, if somebody asked for one
  fileprivate(set) var made = false  // by CVPixelBufferCreate, so the memory is laid out as there
  fileprivate(set) var padding = CVPixelBufferPadding.zero, wishes: CFDictionary?  // what CVPixelBufferCreate was asked for
  private let release: () -> Void
  private let lock = NSLock()
  private var attachments: [String: (value: CFTypeRef, mode: CVAttachmentMode)] = [:]
  init(width: Int, height: Int, format: OSType, planes: [Plane], isPlanar: Bool, size: Int, surface: IOSurface? = nil, release: @escaping () -> Void) {
    self.surface = surface
    (self.width, self.height, self.format, self.planes, self.isPlanar, self.size, self.release) = (width, height, format, planes, isPlanar, size, release)
  }
  deinit { release() }
  public static func == (a: CVBuffer, b: CVBuffer) -> Bool { a === b }
  public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
  func set(_ key: String, _ value: CFTypeRef?, _ mode: CVAttachmentMode) { lock.withLock { attachments[key] = value.map { ($0, mode) } } }
  func attached(_ key: String) -> (value: CFTypeRef, mode: CVAttachmentMode)? { lock.withLock { attachments[key] } }
  func attached(_ mode: CVAttachmentMode) -> [String: CFTypeRef] { lock.withLock { attachments.filter { $0.value.mode == mode }.mapValues(\.value) } }
  func clear() { lock.withLock { attachments = [:] } }
}
public typealias CVImageBuffer = CVBuffer
public typealias CVPixelBuffer = CVImageBuffer

private func whole(_ d: CFDictionary?, _ key: CFString) -> Int? { (d?.object(forKey: key) as? NSNumber)?.intValue ?? d?.object(forKey: key) as? Int }

// MARK: Making them

/// What Apple's say about a picture in several planes: each plane has room for a multiple of eight rows, half a kilobyte more, and a row is the whole's share for one.
private func reported(_ rows: [Int], _ layout: [Layout], _ height: Int) -> (row: Int, size: Int) {
  let all = zip(rows, layout).reduce(512) { $0 + $1.0 * ((height + 7) / 8 * 8 / $1.1.down) }, row = ((all + height - 1) / height + 3) / 4 * 4
  return (row, row * height)
}

@discardableResult public func CVPixelBufferCreate(_ allocator: CFAllocator?, _ width: Int, _ height: Int, _ pixelFormatType: OSType, _ attributes: CFDictionary?, _ out: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn {
  guard width > 0, height > 0, width < 1 << 20, height < 1 << 20 else { return kCVReturnInvalidSize }
  guard let layout = Layout.of(pixelFormatType) else { return kCVReturnInvalidPixelFormat }
  let align = max(64, whole(attributes, kCVPixelBufferBytesPerRowAlignmentKey) ?? 64), planeAlign = max(1, whole(attributes, kCVPixelBufferPlaneAlignmentKey) ?? 1)
  // Room around the picture, for formats whose pixels have bytes of their own
  var room = CVPixelBufferPadding(left: max(0, whole(attributes, kCVPixelBufferExtendedPixelsLeftKey) ?? 0), right: max(0, whole(attributes, kCVPixelBufferExtendedPixelsRightKey) ?? 0), top: max(0, whole(attributes, kCVPixelBufferExtendedPixelsTopKey) ?? 0), bottom: max(0, whole(attributes, kCVPixelBufferExtendedPixelsBottomKey) ?? 0))
  if room != .zero, layout.contains(where: { $0.block > 1 || room.left % $0.across != 0 || room.top % $0.down != 0 }) || attributes?.object(forKey: kCVPixelBufferIOSurfacePropertiesKey) != nil { room = .zero }
  var total = 0; let parts = layout.map { l -> (Int, Int, Int, Int, Int) in
    let w = (width + l.across - 1) / l.across, h = (height + l.down - 1) / l.down, wide = (width + room.left + room.right + l.across - 1) / l.across, tall = (height + room.top + room.bottom + l.down - 1) / l.down
    let row = ((wide + l.block - 1) / l.block * l.bytes + align - 1) / align * align; total = (total + planeAlign - 1) / planeAlign * planeAlign; defer { total += row * tall }; return (w, h, row, total + room.top / l.down * row + room.left / l.across * l.bytes, room.left / l.across * l.bytes)
  }
  if parts.count > 1 { total = max(total, reported(parts.map(\.2), layout, height).size) }
  if attributes?.object(forKey: kCVPixelBufferIOSurfacePropertiesKey) != nil {
    var p: [IOSurfacePropertyKey: Any] = [.width: width, .height: height, .pixelFormat: Int(pixelFormatType), .bytesPerElement: layout[0].bytes, .bytesPerRow: parts[0].2]
    if parts.count > 1 { p[.allocSize] = total }
    if layout.count > 1 { p[.planeInfo] = zip(layout, parts).map { l, q in ["IOSurfacePlaneWidth": q.0, "IOSurfacePlaneHeight": q.1, "IOSurfacePlaneBytesPerRow": q.2, "IOSurfacePlaneOffset": q.3, "IOSurfacePlaneBytesPerElement": l.bytes] as [String: Any] } }
    guard let surface = IOSurface(properties: p) else { return kCVReturnAllocationFailed }
    let b = CVPixelBuffer(on: surface, format: pixelFormatType); b.made = true; b.wishes = attributes; out.pointee = b; return kCVReturnSuccess
  }
  let memory = UnsafeMutableRawPointer.allocate(byteCount: total, alignment: 64); memset(memory, 0, total)
  let b = CVPixelBuffer(width: width, height: height, format: pixelFormatType, planes: parts.map { .init(width: $0.0, height: $0.1, rowBytes: $0.2, start: memory + $0.3, before: $0.4) }, isPlanar: layout.count > 1, size: total) { memory.deallocate() }; b.made = true; b.padding = room; b.wishes = attributes; out.pointee = b
  return kCVReturnSuccess
}
extension CVBuffer {
  convenience init(on s: IOSurface, format: OSType) {
    self.init(width: s.width, height: s.height, format: format, planes: (0..<max(1, s.planeCount)).map { .init(width: s.widthOfPlane(at: $0), height: s.heightOfPlane(at: $0), rowBytes: s.bytesPerRowOfPlane(at: $0), start: s.baseAddressOfPlane(at: $0)) }, isPlanar: s.planeCount > 0, size: s.allocationSize, surface: s) {}
  }
}
@discardableResult public func CVPixelBufferCreateWithIOSurface(_ allocator: CFAllocator?, _ surface: IOSurfaceRef, _ pixelBufferAttributes: CFDictionary?, _ pixelBufferOut: UnsafeMutablePointer<Unmanaged<CVPixelBuffer>?>) -> CVReturn {
  pixelBufferOut.pointee = nil
  guard surface.width > 0, surface.height > 0 else { return kCVReturnInvalidSize }
  guard let layout = Layout.of(surface.pixelFormat), layout.count == max(1, surface.planeCount) else { return kCVReturnInvalidPixelFormat }
  pixelBufferOut.pointee = .passRetained(CVPixelBuffer(on: surface, format: surface.pixelFormat)); return kCVReturnSuccess
}
@discardableResult public func CVPixelBufferCreateWithBytes(_ allocator: CFAllocator?, _ width: Int, _ height: Int, _ pixelFormatType: OSType, _ baseAddress: UnsafeMutableRawPointer, _ bytesPerRow: Int, _ releaseCallback: CVPixelBufferReleaseBytesCallback?, _ releaseRefCon: UnsafeMutableRawPointer?, _ attributes: CFDictionary?, _ out: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn {
  guard width > 0, height > 0 else { return kCVReturnInvalidSize }
  guard let layout = Layout.of(pixelFormatType), layout.count == 1 else { return kCVReturnInvalidPixelFormat }
  out.pointee = CVPixelBuffer(width: width, height: height, format: pixelFormatType, planes: [.init(width: width, height: height, rowBytes: bytesPerRow, start: baseAddress)], isPlanar: false, size: bytesPerRow * height) { releaseCallback?(releaseRefCon, baseAddress) }
  return kCVReturnSuccess
}
@discardableResult public func CVPixelBufferCreateWithPlanarBytes(_ allocator: CFAllocator?, _ width: Int, _ height: Int, _ pixelFormatType: OSType, _ dataPtr: UnsafeMutableRawPointer?, _ dataSize: Int, _ numberOfPlanes: Int, _ planeBaseAddress: UnsafeMutablePointer<UnsafeMutableRawPointer?>, _ planeWidth: UnsafeMutablePointer<Int>, _ planeHeight: UnsafeMutablePointer<Int>, _ planeBytesPerRow: UnsafeMutablePointer<Int>, _ releaseCallback: CVPixelBufferReleasePlanarBytesCallback?, _ releaseRefCon: UnsafeMutableRawPointer?, _ attributes: CFDictionary?, _ out: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn {
  let planes = (0..<numberOfPlanes).compactMap { i in planeBaseAddress[i].map { CVBuffer.Plane(width: planeWidth[i], height: planeHeight[i], rowBytes: planeBytesPerRow[i], start: $0) } }
  guard width > 0, height > 0, !planes.isEmpty, planes.count == numberOfPlanes else { return kCVReturnInvalidArgument }
  let size = dataSize > 0 ? dataSize : planes.reduce(0) { $0 + $1.rowBytes * $1.height }
  out.pointee = CVPixelBuffer(width: width, height: height, format: pixelFormatType, planes: planes, isPlanar: true, size: size) {
    guard let releaseCallback else { return }
    var bases = planes.map { UnsafeRawPointer?($0.start) }; bases.withUnsafeMutableBufferPointer { releaseCallback(releaseRefCon, dataPtr, dataSize, planes.count, $0.baseAddress) }
  }
  return kCVReturnSuccess
}

// MARK: Reading them

@discardableResult public func CVPixelBufferLockBaseAddress(_ b: CVPixelBuffer, _ flags: CVPixelBufferLockFlags) -> CVReturn { kCVReturnSuccess }
@discardableResult public func CVPixelBufferUnlockBaseAddress(_ b: CVPixelBuffer, _ flags: CVPixelBufferLockFlags) -> CVReturn { kCVReturnSuccess }
public func CVPixelBufferGetWidth(_ b: CVPixelBuffer) -> Int { b.width }
public func CVPixelBufferGetHeight(_ b: CVPixelBuffer) -> Int { b.height }
public func CVPixelBufferGetPixelFormatType(_ b: CVPixelBuffer) -> OSType { b.format }
public func CVPixelBufferGetBaseAddress(_ b: CVPixelBuffer) -> UnsafeMutableRawPointer? { b.planes[0].start }
public func CVPixelBufferGetBytesPerRow(_ b: CVPixelBuffer) -> Int { b.made && b.isPlanar ? Layout.of(b.format).map { reported(b.planes.map(\.rowBytes), $0, b.height).row } ?? b.planes[0].rowBytes : b.planes[0].rowBytes }
public func CVPixelBufferGetDataSize(_ b: CVPixelBuffer) -> Int { b.made ? CVPixelBufferGetBytesPerRow(b) * b.height : b.size }
public func CVPixelBufferIsPlanar(_ b: CVPixelBuffer) -> Bool { b.isPlanar }
public func CVPixelBufferGetPlaneCount(_ b: CVPixelBuffer) -> Int { b.isPlanar ? b.planes.count : 0 }
public func CVPixelBufferGetWidthOfPlane(_ b: CVPixelBuffer, _ i: Int) -> Int { b.planes.indices.contains(i) ? b.planes[i].width : 0 }
public func CVPixelBufferGetHeightOfPlane(_ b: CVPixelBuffer, _ i: Int) -> Int { b.planes.indices.contains(i) ? b.planes[i].height : 0 }
public func CVPixelBufferGetBaseAddressOfPlane(_ b: CVPixelBuffer, _ i: Int) -> UnsafeMutableRawPointer? { b.planes.indices.contains(i) ? b.planes[i].start : nil }
public func CVPixelBufferGetBytesPerRowOfPlane(_ b: CVPixelBuffer, _ i: Int) -> Int { b.planes.indices.contains(i) ? b.planes[i].rowBytes : 0 }
public func CVPixelBufferGetExtendedPixels(_ b: CVPixelBuffer, _ left: UnsafeMutablePointer<Int>?, _ right: UnsafeMutablePointer<Int>?, _ top: UnsafeMutablePointer<Int>?, _ bottom: UnsafeMutablePointer<Int>?) { left?.pointee = b.padding.left; right?.pointee = b.padding.right; top?.pointee = b.padding.top; bottom?.pointee = b.padding.bottom }
/// Repeats the pixels at the edge in the room around the picture.
@discardableResult public func CVPixelBufferFillExtendedPixels(_ b: CVPixelBuffer) -> CVReturn {
  let room = b.padding; guard room != .zero, let layout = Layout.of(b.format) else { return kCVReturnSuccess }
  for (p, l) in zip(b.planes, layout) {
    let left = room.left / l.across, right = (b.width + room.right + l.across - 1) / l.across - p.width, top = room.top / l.down, bottom = (b.height + room.bottom + l.down - 1) / l.down - p.height, n = l.bytes
    for y in 0..<p.height { let row = p.start + y * p.rowBytes; for x in 0..<left { memcpy(row - (x + 1) * n, row, n) }; for x in 0..<max(0, right) { memcpy(row + (p.width + x) * n, row + (p.width - 1) * n, n) } }
    let first = p.start - left * n, last = first + (p.height - 1) * p.rowBytes, wide = (left + p.width + max(0, right)) * n
    for y in 0..<top { memcpy(first - (y + 1) * p.rowBytes, first, wide) }; for y in 0..<max(0, bottom) { memcpy(last + (y + 1) * p.rowBytes, last, wide) }
  }
  return kCVReturnSuccess
}
public func CVPixelBufferCopyCreationAttributes(_ b: CVPixelBuffer) -> CFDictionary {
  let all = NSMutableDictionary(); for (k, v) in b.wishes ?? [:] { if let k = k as? String { all[k as NSString] = v } }
  all[kCVPixelBufferPixelFormatTypeKey] = NSNumber(value: b.format); all[kCVPixelBufferWidthKey] = NSNumber(value: b.width); all[kCVPixelBufferHeightKey] = NSNumber(value: b.height)
  if let s = b.surface, all[kCVPixelBufferIOSurfacePropertiesKey] == nil { _ = s; all[kCVPixelBufferIOSurfacePropertiesKey] = NSDictionary() }
  return all
}
public func CVPixelBufferGetTypeID() -> CFTypeID { 0x4356 }
public func CVPixelBufferGetIOSurface(_ b: CVPixelBuffer?) -> Unmanaged<IOSurfaceRef>? { b?.surface.map { Unmanaged.passUnretained($0) } }

// MARK: What is attached

public func CVBufferSetAttachment(_ b: CVBuffer, _ key: CFString, _ value: CFTypeRef, _ mode: CVAttachmentMode) { b.set(key as String, value, mode) }
public func CVBufferSetAttachments(_ b: CVBuffer, _ all: CFDictionary, _ mode: CVAttachmentMode) { for (k, v) in all { if let k = k as? String { b.set(k, v as AnyObject, mode) } } }
public func CVBufferCopyAttachment(_ b: CVBuffer, _ key: CFString, _ mode: UnsafeMutablePointer<CVAttachmentMode>?) -> CFTypeRef? { let a = b.attached(key as String); if let a { mode?.pointee = a.mode }; return a?.value }
public func CVBufferGetAttachment(_ b: CVBuffer, _ key: CFString, _ mode: UnsafeMutablePointer<CVAttachmentMode>?) -> Unmanaged<CFTypeRef>? { CVBufferCopyAttachment(b, key, mode).map { Unmanaged.passUnretained($0) } }
public func CVBufferCopyAttachments(_ b: CVBuffer, _ mode: CVAttachmentMode) -> CFDictionary? { let all = b.attached(mode); return all.isEmpty ? nil : all as NSDictionary }
public func CVBufferGetAttachments(_ b: CVBuffer, _ mode: CVAttachmentMode) -> CFDictionary? { CVBufferCopyAttachments(b, mode) }
public func CVBufferHasAttachment(_ b: CVBuffer, _ key: CFString) -> Bool { b.attached(key as String) != nil }
public func CVBufferRemoveAttachment(_ b: CVBuffer, _ key: CFString) { b.set(key as String, nil, .shouldPropagate) }
public func CVBufferRemoveAllAttachments(_ b: CVBuffer) { b.clear() }
public func CVBufferPropagateAttachments(_ a: CVBuffer, _ b: CVBuffer) { for (k, v) in a.attached(.shouldPropagate) { b.set(k, v, .shouldPropagate) } }

public func CVImageBufferGetEncodedSize(_ b: CVImageBuffer) -> CGSize { CGSize(width: b.width, height: b.height) }
public func CVImageBufferGetDisplaySize(_ b: CVImageBuffer) -> CGSize { CVImageBufferGetCleanRect(b).size }
public func CVImageBufferGetCleanRect(_ b: CVImageBuffer) -> CGRect {
  let all = CGRect(x: 0, y: 0, width: b.width, height: b.height)
  guard let d = b.attached(kCVImageBufferCleanApertureKey as String)?.value as? NSDictionary, let w = whole(d, kCVImageBufferCleanApertureWidthKey), let h = whole(d, kCVImageBufferCleanApertureHeightKey) else { return all }
  let x = whole(d, kCVImageBufferCleanApertureHorizontalOffsetKey) ?? 0, y = whole(d, kCVImageBufferCleanApertureVerticalOffsetKey) ?? 0
  return CGRect(x: (b.width - w) / 2 + x, y: (b.height - h) / 2 - y, width: w, height: h)
}
public func CVImageBufferIsFlipped(_ b: CVImageBuffer) -> Bool { true }
public func CVImageBufferGetColorSpace(_ b: CVImageBuffer) -> Unmanaged<CGColorSpace>? { 
    guard let value = b.attached(kCVImageBufferCGColorSpaceKey as String)?.value else { return nil }
    #if SIM_OBJC_RUNTIME   // `as?` would take any object.
    return CFGetTypeID(value as AnyObject) == CGColorSpace.typeID ? Unmanaged.passUnretained(unsafeDowncast(value as AnyObject, to: CGColorSpace.self)) : nil
    #else
    return (value as? CGColorSpace).map { Unmanaged.passUnretained($0) }
    #endif
}

// MARK: Pools

public final class CVPixelBufferPool: @unchecked Sendable {
  let attributes: CFDictionary, poolAttributes: CFDictionary?
  init(_ a: CFDictionary, _ p: CFDictionary?) { attributes = a; poolAttributes = p }
  /// What was handed out and is still in use. A limit counts these.
  private struct Weak { weak var buffer: CVPixelBuffer? }
  private var out: [Weak] = []; private let lock = NSLock()
  func give(_ limit: Int?, _ make: () -> (CVReturn, CVPixelBuffer?)) -> (CVReturn, CVPixelBuffer?) {
    lock.withLock { out.removeAll { $0.buffer == nil }; if let limit, out.count >= limit { return (kCVReturnWouldExceedAllocationThreshold, nil) }; let made = make(); if let b = made.1 { out.append(Weak(buffer: b)) }; return made }
  }
}
public struct CVPixelBufferPoolFlushFlags: OptionSet, Sendable { public let rawValue: CVOptionFlags; public init(rawValue: CVOptionFlags) { self.rawValue = rawValue }; public static let excessBuffers = Self(rawValue: 1) }
nonisolated(unsafe) public let kCVPixelBufferPoolMinimumBufferCountKey: CFString = "MinimumBufferCount", kCVPixelBufferPoolMaximumBufferAgeKey: CFString = "MaximumBufferAge", kCVPixelBufferPoolAllocationThresholdKey: CFString = "BufferPoolAllocationThreshold"
@discardableResult public func CVPixelBufferPoolCreate(_ allocator: CFAllocator?, _ poolAttributes: CFDictionary?, _ pixelBufferAttributes: CFDictionary?, _ out: UnsafeMutablePointer<CVPixelBufferPool?>) -> CVReturn {
  guard let a = pixelBufferAttributes, whole(a, kCVPixelBufferWidthKey) != nil, whole(a, kCVPixelBufferHeightKey) != nil, whole(a, kCVPixelBufferPixelFormatTypeKey) != nil else { return kCVReturnInvalidPixelBufferAttributes }
  out.pointee = CVPixelBufferPool(a, poolAttributes); return kCVReturnSuccess
}
@discardableResult public func CVPixelBufferPoolCreatePixelBuffer(_ allocator: CFAllocator?, _ pool: CVPixelBufferPool, _ out: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn { CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(allocator, pool, nil, out) }
public func CVPixelBufferPoolCreatePixelBufferWithAuxAttributes(_ allocator: CFAllocator?, _ pool: CVPixelBufferPool, _ aux: CFDictionary?, _ out: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn {
  let (r, b) = pool.give(aux.flatMap { whole($0, kCVPixelBufferPoolAllocationThresholdKey) }) {
    var b: CVPixelBuffer?; return (CVPixelBufferCreate(allocator, whole(pool.attributes, kCVPixelBufferWidthKey)!, whole(pool.attributes, kCVPixelBufferHeightKey)!, OSType(whole(pool.attributes, kCVPixelBufferPixelFormatTypeKey)!), pool.attributes, &b), b)
  }
  out.pointee = b; return r
}
public func CVPixelBufferPoolGetPixelBufferAttributes(_ pool: CVPixelBufferPool) -> CFDictionary? { pool.attributes }
public func CVPixelBufferPoolGetAttributes(_ pool: CVPixelBufferPool) -> CFDictionary? { pool.poolAttributes }
public func CVPixelBufferPoolFlush(_ pool: CVPixelBufferPool, _ flags: CVPixelBufferPoolFlushFlags) {}

// MARK: Time

public struct CVTimeFlags: OptionSet, Sendable { public let rawValue: Int32; public init(rawValue: Int32) { self.rawValue = rawValue }; public static let isIndefinite = Self(rawValue: 1) }
public struct CVTime: Sendable { public var timeValue: Int64, timeScale: Int32, flags: Int32; public init(timeValue: Int64 = 0, timeScale: Int32 = 0, flags: Int32 = 0) { (self.timeValue, self.timeScale, self.flags) = (timeValue, timeScale, flags) } }
public let kCVZeroTime = CVTime(), kCVIndefiniteTime = CVTime(flags: 1)
public func CVGetCurrentHostTime() -> UInt64 { DispatchTime.now().uptimeNanoseconds }
public func CVGetHostClockFrequency() -> Double { 1e9 }
public func CVGetHostClockMinimumTimeDelta() -> UInt32 { 1 }

// MARK: Colors out of any format

extension CVBuffer {
  /// Whether `rgba` knows this format.
  public var _simReadable: Bool { [kCVPixelFormatType_32BGRA, kCVPixelFormatType_32RGBA, kCVPixelFormatType_32ARGB, kCVPixelFormatType_32ABGR, kCVPixelFormatType_24RGB, kCVPixelFormatType_24BGR, kCVPixelFormatType_OneComponent8, kCVPixelFormatType_OneComponent16Half, kCVPixelFormatType_OneComponent32Float, kCVPixelFormatType_DepthFloat32, kCVPixelFormatType_DisparityFloat32, kCVPixelFormatType_DepthFloat16, kCVPixelFormatType_DisparityFloat16, kCVPixelFormatType_64RGBAHalf, kCVPixelFormatType_128RGBAFloat].contains(format) || (planes.count > 1 && planes[0].width == width && Layout.of(format)?[0].bytes == 1) }
  /// The picture as 8 bits each of red, green, blue and alpha, whatever its format. For Core Image, Vision and the others here.
  public func _simRGBA() -> [UInt8]? {
    guard _simReadable else { return nil }
    var out = [UInt8](repeating: 255, count: width * height * 4); let p = planes, f = format, w = width
    func byte(_ v: Float) -> UInt8 { UInt8(max(0, min(1, v.isNaN ? 0 : v)) * 255 + 0.5) }
    out.withUnsafeMutableBufferPointer { out in
      for y in 0..<height {
        let row = p[0].start + y * p[0].rowBytes, b = row.assumingMemoryBound(to: UInt8.self); var o = y * w * 4
        func order(_ r: Int, _ g: Int, _ bl: Int, _ a: Int?, _ step: Int) { for x in 0..<w { let i = x * step; out[o] = b[i + r]; out[o + 1] = b[i + g]; out[o + 2] = b[i + bl]; if let a { out[o + 3] = b[i + a] }; o += 4 } }
        switch f {
        case kCVPixelFormatType_32BGRA: order(2, 1, 0, 3, 4)
        case kCVPixelFormatType_32RGBA: order(0, 1, 2, 3, 4)
        case kCVPixelFormatType_32ARGB: order(1, 2, 3, 0, 4)
        case kCVPixelFormatType_32ABGR: order(3, 2, 1, 0, 4)
        case kCVPixelFormatType_24RGB: order(0, 1, 2, nil, 3)
        case kCVPixelFormatType_24BGR: order(2, 1, 0, nil, 3)
        case kCVPixelFormatType_OneComponent8: order(0, 0, 0, nil, 1)
        case kCVPixelFormatType_OneComponent16Half, kCVPixelFormatType_DepthFloat16, kCVPixelFormatType_DisparityFloat16:
          let v = row.assumingMemoryBound(to: UInt16.self); for x in 0..<w { let c = byte(Float(Float16(bitPattern: v[x]))); (out[o], out[o + 1], out[o + 2]) = (c, c, c); o += 4 }
        case kCVPixelFormatType_OneComponent32Float, kCVPixelFormatType_DepthFloat32, kCVPixelFormatType_DisparityFloat32:
          let v = row.assumingMemoryBound(to: Float.self); for x in 0..<w { let c = byte(v[x]); (out[o], out[o + 1], out[o + 2]) = (c, c, c); o += 4 }
        case kCVPixelFormatType_64RGBAHalf: let v = row.assumingMemoryBound(to: UInt16.self); for i in 0..<w * 4 { out[o + i] = byte(Float(Float16(bitPattern: v[i]))) }
        case kCVPixelFormatType_128RGBAFloat: let v = row.assumingMemoryBound(to: Float.self); for i in 0..<w * 4 { out[o + i] = byte(v[i]) }
        default:
          // Brightness for every place, two color differences for a few places together
          let full = [kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, kCVPixelFormatType_422YpCbCr8BiPlanarFullRange, kCVPixelFormatType_444YpCbCr8BiPlanarFullRange, kCVPixelFormatType_420YpCbCr8PlanarFullRange].contains(f)
          let old = (attached(kCVImageBufferYCbCrMatrixKey as String)?.value as? NSString) == kCVImageBufferYCbCrMatrix_ITU_R_601_4, (kr, kb): (Float, Float) = old ? (0.299, 0.114) : (0.2126, 0.0722), across = Layout.of(f)![1].across, down = Layout.of(f)![1].down
          let one = (p[1].start + (y / down) * p[1].rowBytes).assumingMemoryBound(to: UInt8.self), two = p.count > 2 ? (p[2].start + (y / down) * p[2].rowBytes).assumingMemoryBound(to: UInt8.self) : one + 1, step = p.count > 2 ? 1 : 2
          for x in 0..<w {
            let l = full ? Float(b[x]) / 255 : (Float(b[x]) - 16) / 219, i = x / across * step, cb = (Float(one[i]) - 128) / (full ? 255 : 224), cr = (Float(two[i]) - 128) / (full ? 255 : 224)
            let r = l + 2 * (1 - kr) * cr, bl = l + 2 * (1 - kb) * cb; out[o] = byte(r); out[o + 1] = byte((l - kr * r - kb * bl) / (1 - kr - kb)); out[o + 2] = byte(bl); o += 4
          }
        }
      }
    }
    return out
  }
  /// Writes such a picture into this one, in its own format.
  @discardableResult public func _simFill(rgba: UnsafePointer<UInt8>, rowBytes: Int) -> Bool {
    let p = planes, w = width, f = format; guard _simReadable else { return false }
    let old = (attached(kCVImageBufferYCbCrMatrixKey as String)?.value as? NSString) == kCVImageBufferYCbCrMatrix_ITU_R_601_4, (kr, kb): (Float, Float) = old && Layout.of(f)?.count ?? 0 > 1 ? (0.299, 0.114) : (0.2126, 0.0722)
    for y in 0..<height {
      let from = rgba + y * rowBytes, row = p[0].start + y * p[0].rowBytes, b = row.assumingMemoryBound(to: UInt8.self)
      func order(_ r: Int, _ g: Int, _ bl: Int, _ a: Int?, _ step: Int) { for x in 0..<w { let i = x * step, o = x * 4; b[i + r] = from[o]; b[i + g] = from[o + 1]; b[i + bl] = from[o + 2]; if let a { b[i + a] = from[o + 3] } } }
      func gray(_ x: Int) -> Float { (kr * Float(from[x * 4]) + (1 - kr - kb) * Float(from[x * 4 + 1]) + kb * Float(from[x * 4 + 2])) / 255 }
      switch f {
      case kCVPixelFormatType_32BGRA: order(2, 1, 0, 3, 4)
      case kCVPixelFormatType_32RGBA: order(0, 1, 2, 3, 4)
      case kCVPixelFormatType_32ARGB: order(1, 2, 3, 0, 4)
      case kCVPixelFormatType_32ABGR: order(3, 2, 1, 0, 4)
      case kCVPixelFormatType_24RGB: order(0, 1, 2, nil, 3)
      case kCVPixelFormatType_24BGR: order(2, 1, 0, nil, 3)
      case kCVPixelFormatType_OneComponent8: for x in 0..<w { b[x] = UInt8(gray(x) * 255 + 0.5) }
      case kCVPixelFormatType_OneComponent16Half, kCVPixelFormatType_DepthFloat16, kCVPixelFormatType_DisparityFloat16: let v = row.assumingMemoryBound(to: UInt16.self); for x in 0..<w { v[x] = Float16(gray(x)).bitPattern }
      case kCVPixelFormatType_OneComponent32Float, kCVPixelFormatType_DepthFloat32, kCVPixelFormatType_DisparityFloat32: let v = row.assumingMemoryBound(to: Float.self); for x in 0..<w { v[x] = gray(x) }
      case kCVPixelFormatType_64RGBAHalf: let v = row.assumingMemoryBound(to: UInt16.self); for i in 0..<w * 4 { v[i] = Float16(Float(from[i]) / 255).bitPattern }
      case kCVPixelFormatType_128RGBAFloat: let v = row.assumingMemoryBound(to: Float.self); for i in 0..<w * 4 { v[i] = Float(from[i]) / 255 }
      default:
        let full = [kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, kCVPixelFormatType_422YpCbCr8BiPlanarFullRange, kCVPixelFormatType_444YpCbCr8BiPlanarFullRange, kCVPixelFormatType_420YpCbCr8PlanarFullRange].contains(f), l = Layout.of(f)![1]
        for x in 0..<w { b[x] = UInt8(full ? gray(x) * 255 + 0.5 : gray(x) * 219 + 16.5) }
        guard y % l.down == 0 else { continue }
        let one = (p[1].start + (y / l.down) * p[1].rowBytes).assumingMemoryBound(to: UInt8.self), two = p.count > 2 ? (p[2].start + (y / l.down) * p[2].rowBytes).assumingMemoryBound(to: UInt8.self) : one + 1, step = p.count > 2 ? 1 : 2, reach: Float = full ? 255 : 224
        for i in 0..<p[1].width {
          let x = min(w - 1, i * l.across), g = gray(x), cb = (Float(from[x * 4 + 2]) / 255 - g) / (2 * (1 - kb)), cr = (Float(from[x * 4]) / 255 - g) / (2 * (1 - kr))
          one[i * step] = UInt8(max(0, min(255, cb * reach + 128.5))); two[i * step] = UInt8(max(0, min(255, cr * reach + 128.5)))
        }
      }
    }
    return true
  }
}
