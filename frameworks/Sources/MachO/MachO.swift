// Programs are ELF files here, so of <mach-o/dyld.h> there is only what makes sense for them: the list of loaded images.
// It is in Darwin.h, because Darwin has the C part of these modules.
@_exported import Darwin

/// The headers of a Mach-O file, for code that walks through them. No image here has one.
public struct mach_header { public var magic: UInt32 = 0, cputype: Int32 = 0, cpusubtype: Int32 = 0, filetype: UInt32 = 0, ncmds: UInt32 = 0, sizeofcmds: UInt32 = 0, flags: UInt32 = 0; public init() {} }
public struct mach_header_64 { public var magic: UInt32 = 0, cputype: Int32 = 0, cpusubtype: Int32 = 0, filetype: UInt32 = 0, ncmds: UInt32 = 0, sizeofcmds: UInt32 = 0, flags: UInt32 = 0, reserved: UInt32 = 0; public init() {} }
public struct load_command { public var cmd: UInt32 = 0, cmdsize: UInt32 = 0; public init() {} }
public struct segment_command_64 {
  public typealias Name = (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar)
  public var cmd: UInt32 = 0, cmdsize: UInt32 = 0, segname: Name = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
  public var vmaddr: UInt64 = 0, vmsize: UInt64 = 0, fileoff: UInt64 = 0, filesize: UInt64 = 0, maxprot: Int32 = 0, initprot: Int32 = 0, nsects: UInt32 = 0, flags: UInt32 = 0
  public init() {}
}
public var LC_SEGMENT: UInt32 { 1 }
public var LC_SEGMENT_64: UInt32 { 0x19 }
public var LC_UUID: UInt32 { 0x1b }
public var LC_ENCRYPTION_INFO: UInt32 { 0x21 }
public var LC_ENCRYPTION_INFO_64: UInt32 { 0x2c }
public struct encryption_info_command { public var cmd: UInt32 = 0, cmdsize: UInt32 = 0, cryptoff: UInt32 = 0, cryptsize: UInt32 = 0, cryptid: UInt32 = 0; public init() {} }
public struct encryption_info_command_64 { public var cmd: UInt32 = 0, cmdsize: UInt32 = 0, cryptoff: UInt32 = 0, cryptsize: UInt32 = 0, cryptid: UInt32 = 0, pad: UInt32 = 0; public init() {} }
public var MH_MAGIC_64: UInt32 { 0xfeed_facf }
public var MH_MAGIC: UInt32 { 0xfeed_face }
public var MH_EXECUTE: Int32 { 2 }
public var MH_DYLIB: Int32 { 6 }
public var MH_BUNDLE: Int32 { 8 }
nonisolated(unsafe) private let noHeader: UnsafePointer<mach_header> = {
  let empty = UnsafeMutablePointer<mach_header_64>.allocate(capacity: 1)
  empty.initialize(to: mach_header_64())
  return UnsafeRawPointer(empty).assumingMemoryBound(to: mach_header.self)
}()
/// An empty header without commands, because apps read it without asking whether there is one.
public func _dyld_get_image_header(_ index: UInt32) -> UnsafePointer<mach_header>! { index < _dyld_image_count() ? noHeader : nil }
public var SEG_TEXT: String { "__TEXT" }
public var SEG_DATA: String { "__DATA" }
/// No image here has such a header, so there is no section to find.
public func getsectiondata(_ header: UnsafePointer<mach_header_64>?, _ segment: UnsafePointer<CChar>?, _ section: UnsafePointer<CChar>?, _ size: UnsafeMutablePointer<UInt>?) -> UnsafeMutablePointer<UInt8>? { size?.pointee = 0; return nil }
