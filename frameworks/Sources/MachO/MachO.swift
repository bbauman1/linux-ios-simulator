// Programs are ELF files here, so of <mach-o/dyld.h> there is only what makes sense for them: the list of loaded images.
// It is in Darwin.h, because Darwin has the C part of these modules.
@_exported import Darwin

/// What the machine's processor is called, as <mach-o/arch.h> says it
public struct NXArchInfo { public var name: UnsafePointer<CChar>!, cputype: Int32, cpusubtype: Int32, byteorder: NXByteOrder, description: UnsafePointer<CChar>!
  public init(name: UnsafePointer<CChar>!, cputype: Int32, cpusubtype: Int32, byteorder: NXByteOrder, description: UnsafePointer<CChar>!) {
    self.name = name; self.cputype = cputype; self.cpusubtype = cpusubtype; self.byteorder = byteorder; self.description = description
  }
}
public struct NXByteOrder: RawRepresentable, Equatable, Sendable { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public init(_ rawValue: UInt32) { self.rawValue = rawValue } }
public let NX_UnknownByteOrder = NXByteOrder(0), NX_LittleEndian = NXByteOrder(1), NX_BigEndian = NXByteOrder(2)
nonisolated(unsafe) private let localArchitecture: UnsafePointer<NXArchInfo> = {
  let place = UnsafeMutablePointer<NXArchInfo>.allocate(capacity: 1)
  #if arch(arm64)
  place.initialize(to: NXArchInfo(name: strdup("arm64"), cputype: 0x0100_000C, cpusubtype: 0, byteorder: NX_LittleEndian, description: strdup("ARM64")))
  #else
  place.initialize(to: NXArchInfo(name: strdup("x86_64"), cputype: 0x0100_0007, cpusubtype: 3, byteorder: NX_LittleEndian, description: strdup("Intel x86-64")))
  #endif
  return UnsafePointer(place)
}()
public func NXGetLocalArchInfo() -> UnsafePointer<NXArchInfo>! { localArchitecture }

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
/// The one of 32-bit files
public struct segment_command {
  public var cmd: UInt32 = 0, cmdsize: UInt32 = 0, segname: segment_command_64.Name = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
  public var vmaddr: UInt32 = 0, vmsize: UInt32 = 0, fileoff: UInt32 = 0, filesize: UInt32 = 0, maxprot: Int32 = 0, initprot: Int32 = 0, nsects: UInt32 = 0, flags: UInt32 = 0
  public init() {}
}
public struct uuid_command {
  public var cmd: UInt32 = 0, cmdsize: UInt32 = 0
  public var uuid: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8) = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
  public init() {}
}
public struct section_64 {
  public var sectname: segment_command_64.Name = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0), segname: segment_command_64.Name = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
  public var addr: UInt64 = 0, size: UInt64 = 0, offset: UInt32 = 0, align: UInt32 = 0, reloff: UInt32 = 0, nreloc: UInt32 = 0, flags: UInt32 = 0, reserved1: UInt32 = 0, reserved2: UInt32 = 0, reserved3: UInt32 = 0
  public init() {}
}
public struct symtab_command { public var cmd: UInt32 = 0, cmdsize: UInt32 = 0, symoff: UInt32 = 0, nsyms: UInt32 = 0, stroff: UInt32 = 0, strsize: UInt32 = 0; public init() {} }
public struct dysymtab_command {
  public var cmd: UInt32 = 0, cmdsize: UInt32 = 0, ilocalsym: UInt32 = 0, nlocalsym: UInt32 = 0, iextdefsym: UInt32 = 0, nextdefsym: UInt32 = 0, iundefsym: UInt32 = 0, nundefsym: UInt32 = 0
  public var tocoff: UInt32 = 0, ntoc: UInt32 = 0, modtaboff: UInt32 = 0, nmodtab: UInt32 = 0, extrefsymoff: UInt32 = 0, nextrefsyms: UInt32 = 0, indirectsymoff: UInt32 = 0, nindirectsyms: UInt32 = 0
  public var extreloff: UInt32 = 0, nextrel: UInt32 = 0, locreloff: UInt32 = 0, nlocrel: UInt32 = 0
  public init() {}
}
public struct nlist_64 {
  public struct Name { public var n_strx: UInt32 = 0; public init() {}; public init(n_strx: UInt32) { self.n_strx = n_strx } }
  public var n_un = Name(), n_type: UInt8 = 0, n_sect: UInt8 = 0, n_desc: UInt16 = 0, n_value: UInt64 = 0
  public init() {}
}
public var LC_SYMTAB: Int32 { 2 }
public var LC_DYSYMTAB: Int32 { 0xb }
public var SECTION_TYPE: Int32 { 0xff }
public var S_NON_LAZY_SYMBOL_POINTERS: Int32 { 6 }
public var S_LAZY_SYMBOL_POINTERS: Int32 { 7 }
public var INDIRECT_SYMBOL_LOCAL: UInt32 { 0x8000_0000 }
public var INDIRECT_SYMBOL_ABS: Int32 { 0x4000_0000 }
public var SEG_LINKEDIT: String { "__LINKEDIT" }
public var LC_SEGMENT: Int32 { 1 }
public var LC_SEGMENT_64: Int32 { 0x19 }
public var LC_UUID: Int32 { 0x1b }
public var LC_ENCRYPTION_INFO: Int32 { 0x21 }
public var LC_ENCRYPTION_INFO_64: Int32 { 0x2c }
public struct encryption_info_command { public var cmd: UInt32 = 0, cmdsize: UInt32 = 0, cryptoff: UInt32 = 0, cryptsize: UInt32 = 0, cryptid: UInt32 = 0; public init() {} }
public struct encryption_info_command_64 { public var cmd: UInt32 = 0, cmdsize: UInt32 = 0, cryptoff: UInt32 = 0, cryptsize: UInt32 = 0, cryptid: UInt32 = 0, pad: UInt32 = 0; public init() {} }
public var MH_MAGIC: UInt32 { 0xfeed_face }
public var MH_MAGIC_64: UInt32 { 0xfeed_facf }
/// The program itself gets a header without load commands, so that code finds the app's entitlements (see `getsectiondata`). Libraries have none.
public func _dyld_get_image_header(_ index: UInt32) -> UnsafePointer<mach_header>? { index == 0 ? UnsafeRawPointer(mainHeader).assumingMemoryBound(to: mach_header.self) : nil }
nonisolated(unsafe) private let mainHeader: UnsafeMutablePointer<mach_header_64> = {
  let header = UnsafeMutablePointer<mach_header_64>.allocate(capacity: 1)
  header.initialize(to: mach_header_64()); header.pointee.magic = MH_MAGIC_64; header.pointee.filetype = 2
  return header
}()
/// The same with the bytes of the other order
public var MH_CIGAM: UInt32 { 0xcefa_edfe }
public var MH_CIGAM_64: UInt32 { 0xcffa_edfe }
/// Apple calls these for each image with such a header.
public func _dyld_register_func_for_add_image(_ function: ((UnsafePointer<mach_header>?, Int) -> Void)?) {}
public func _dyld_register_func_for_remove_image(_ function: ((UnsafePointer<mach_header>?, Int) -> Void)?) {}
public var SEG_TEXT: String { "__TEXT" }
public var SEG_DATA: String { "__DATA" }
/// The one section that can be asked for is where the simulator keeps an app's entitlements: simbuild writes them next to the program.
public func getsectiondata(_ header: UnsafePointer<mach_header_64>?, _ segment: UnsafePointer<CChar>?, _ section: UnsafePointer<CChar>?, _ size: UnsafeMutablePointer<UInt>?) -> UnsafeMutablePointer<UInt8>? {
  guard let header, header == UnsafePointer(mainHeader), let segment, let section, strcmp(segment, SEG_TEXT) == 0, strcmp(section, "__entitlements") == 0, let found = entitlements
  else { size?.pointee = 0; return nil }
  size?.pointee = UInt(found.count); return found.baseAddress
}
nonisolated(unsafe) private let entitlements: UnsafeMutableBufferPointer<UInt8>? = {
  guard let name = _dyld_get_image_name(0) else { return nil }
  let folder = String(cString: name).split(separator: "/", omittingEmptySubsequences: false).dropLast().joined(separator: "/")
  guard let file = fopen(folder + "/archived-expanded-entitlements.xcent", "r") else { return nil }
  defer { fclose(file) }
  fseek(file, 0, SEEK_END); let size = ftell(file); rewind(file)
  guard size > 0 else { return nil }
  let bytes = UnsafeMutableBufferPointer<UInt8>.allocate(capacity: size)
  return fread(bytes.baseAddress!, 1, size, file) == size ? bytes : nil
}()
