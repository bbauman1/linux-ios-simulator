import Foundation

// Linux Foundation turns NSData into Data one byte at a time, about 80 nanoseconds each: a third of a second for 4 MB. The four
// functions that do so begin with a jump to these once this library is loaded. They copy the memory as a whole.
// Only on Intel: functions are 16 bytes apart there, so the 12 bytes of the jump always fit. On ARM the slow ones stay.

@_silgen_name("tapsim_data_unconditionally") public func _dataUnconditionally(_ data: NSData?) -> Data { data.map(copy) ?? Data() }
@_silgen_name("tapsim_data_force") public func _dataForce(_ data: NSData, _ result: inout Data?) { result = copy(data) }
@_silgen_name("tapsim_data_conditionally") public func _dataConditionally(_ data: NSData, _ result: inout Data?) -> Bool { result = copy(data); return true }
@_silgen_name("tapsim_data_referencing") public func _dataReferencing(_ data: __owned NSData) -> Data { copy(data) }
private func copy(_ data: NSData) -> Data { let count = data.length; return count == 0 ? Data() : Data(bytes: data.bytes, count: count) }

#if arch(x86_64)
/// Lets one of Foundation's functions begin with a jump to ours
private func redirect(_ old: String, _ new: String) {
  guard let old = dlsym(nil, old), let new = dlsym(nil, new) else { return }
  let jump: [UInt8] = [0x48, 0xb8] + withUnsafeBytes(of: UInt(bitPattern: new)) { Array($0) } + [0xff, 0xe0]   // mov rax, new; jmp rax
  let size = Int(getpagesize()), first = Int(bitPattern: old) & ~(size - 1), length = (Int(bitPattern: old) + jump.count - first + size - 1) & ~(size - 1)
  guard let page = UnsafeMutableRawPointer(bitPattern: first), mprotect(page, length, PROT_READ | PROT_WRITE | PROT_EXEC) == 0 else { return }
  jump.withUnsafeBytes { old.copyMemory(from: $0.baseAddress!, byteCount: $0.count) }
  mprotect(page, length, PROT_READ | PROT_EXEC)
}

/// What one of Foundation's functions did before `redirect`: a copy of its beginning, which saves registers in 13 bytes, and a jump
/// to what follows. Nil if it begins in another way.
private func original(_ name: String) -> UnsafeMutableRawPointer? {
  let begin: [UInt8] = [0x55, 0x48, 0x89, 0xe5, 0x41, 0x57, 0x41, 0x56, 0x41, 0x55, 0x41, 0x54, 0x53], size = Int(getpagesize())
  guard let old = dlsym(nil, name), UnsafeRawBufferPointer(start: old, count: 13).elementsEqual(begin) else { return nil }
  let all = begin + [0x48, 0xb8] + withUnsafeBytes(of: UInt(bitPattern: old) + 13) { Array($0) } + [0xff, 0xe0]   // rax holds nothing yet
  guard let page = mmap(nil, size, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0), page != MAP_FAILED else { return nil }
  all.withUnsafeBytes { page.copyMemory(from: $0.baseAddress!, byteCount: $0.count) }
  return mprotect(page, size, PROT_READ | PROT_EXEC) == 0 ? page : nil
}
#endif

// Foundation stops the program when asked for the name of a class inside another type, also while it archives one.
private typealias NameOf = @convention(thin) (AnyClass) -> String
private typealias ClassOf = @convention(thin) (String) -> AnyClass?
nonisolated(unsafe) private var nameOf: NameOf?, classOf: ClassOf?
@_silgen_name("tapsim_class_name") public func _className(_ type: AnyClass) -> String {
  let full = String(reflecting: type); return full.utf8.count { $0 == UInt8(ascii: ".") } == 1 ? nameOf!(type) : full
}
@_silgen_name("tapsim_class_named") public func _classNamed(_ name: String) -> AnyClass? {
  let parts = name.split(separator: ".", omittingEmptySubsequences: false)
  guard parts.count > 2, parts.count < 7, parts.allSatisfy({ part in !part.isEmpty && part.utf8.allSatisfy { $0 == UInt8(ascii: "_") || ($0 | 32) &- 97 < 26 || $0 &- 48 < 10 } }) else { return classOf!(name) }
  // Each of the types around it can be a class, a structure or an enumeration.
  let words = parts.map { "\($0.utf8.count)\($0)" }
  var starts = [words[0]]; for word in words[1..<(words.count - 1)] { starts = starts.flatMap { start in ["C", "V", "O"].map { start + word + $0 } } }
  return starts.lazy.compactMap { _typeByName($0 + words.last! + "C") as? AnyClass }.first
}

@_cdecl("tapsim_fix_data") func fixData() {
  #if arch(x86_64)
  let start = "$s20FoundationEssentials4DataV0A0E"
  for (old, new) in [("11referencingAcD6NSDataC_tcfC", "referencing"), ("36_unconditionallyBridgeFromObjectiveCyAcD6NSDataCSgFZ", "unconditionally"),
                     ("26_forceBridgeFromObjectiveC_6resultyAD6NSDataC_ACSgztFZ", "force"), ("34_conditionallyBridgeFromObjectiveC_6resultSbAD6NSDataC_ACSgztFZ", "conditionally")] {
    redirect(start + old, "tapsim_data_" + new)
  }
  redirect("$s10Foundation6CGRectV10intersectsySbACF", "tapsim_rect_intersects")  // Rects.swift
  // NSString can only walk by lines and paragraphs there, and stops the program for words (Substrings.swift).
  redirect("$s10Foundation8NSStringC19enumerateSubstrings2in7options5usingyAA8_NSRangeV_AC18EnumerationOptionsVySSSg_A2ISpyAA8ObjCBoolVGtXEtF", "tapsim_string_enumerate")
  let name = "$s10Foundation17NSStringFromClassySSyXlXpF", named = "$s10Foundation17NSClassFromStringyyXlXpSgSSF"
  if let old = original(name), let second = original(named) {
    nameOf = unsafeBitCast(old, to: NameOf.self); classOf = unsafeBitCast(second, to: ClassOf.self); redirect(name, "tapsim_class_name"); redirect(named, "tapsim_class_named")
  }
  // A cast such as `value as? Data` goes through the table of Swift's bridging protocol: a description, the type NSData, then to
  // Objective-C and the three ways back.
  guard let find = dlsym(nil, "swift_conformsToProtocol"), let bridging = dlsym(nil, "$ss21_ObjectiveCBridgeableMp"),
        let table = unsafeBitCast(find, to: (@convention(c) (UnsafeRawPointer, UnsafeRawPointer) -> UnsafeMutableRawPointer?).self)(unsafeBitCast(Data.self as Any.Type, to: UnsafeRawPointer.self), bridging) else { return }
  let size = Int(getpagesize()), first = Int(bitPattern: table) & ~(size - 1), length = (Int(bitPattern: table) + 48 - first + size - 1) & ~(size - 1)
  guard let page = UnsafeMutableRawPointer(bitPattern: first), mprotect(page, length, PROT_READ | PROT_WRITE) == 0 else { return }
  for (i, name) in [(3, "force"), (4, "conditionally"), (5, "unconditionally")] { if let new = dlsym(nil, "tapsim_data_" + name) { table.storeBytes(of: new, toByteOffset: i * 8, as: UnsafeMutableRawPointer.self) } }
  #endif
}
