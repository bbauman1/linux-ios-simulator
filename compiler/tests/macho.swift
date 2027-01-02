// Code that looks for its own image walks through the structures of MachO, so their types have to be in a library.
import MachO
var header = mach_header_64(); header.ncmds = 2
let sizes = [MemoryLayout<mach_header_64>.size, MemoryLayout<load_command>.size, MemoryLayout<segment_command_64>.size]
print(sizes == [32, 8, 72] && "\(type(of: header))" == "mach_header_64" && _dyld_get_image_header(9999) == nil ? "ok  " : "FAIL", "structures of MachO", sizes)
