import Foundation

// On iOS a class with @objc(Name) is found by that name alone. Stock Swift knows classes by their module as well, so this
// looks through the lists of types that every loaded library and the app bring for Swift's runtime.

@_silgen_name("swift_enumerateAllMetadataSections")
private func enumerateSections(_ body: @convention(c) (UnsafeRawPointer, UnsafeMutableRawPointer?) -> Bool, _ context: UnsafeMutableRawPointer?)

private final class ClassNames: @unchecked Sendable {
  static let shared = ClassNames()
  private let lock = NSLock()
  private var modules: [String: [String]] = [:], images = 0

  func modules(of name: String) -> [String] {
    lock.withLock {
      if let found = modules[name] { return found }
      var ranges: [(start: UInt, length: UInt)] = []
      withUnsafeMutablePointer(to: &ranges) { all in
        // MetadataSections: a version, an address and two spare words, then ranges of protocols, conformances and types.
        enumerateSections({ sections, all in
          let types = sections.advanced(by: 8 * MemoryLayout<UInt>.size)
          all!.assumingMemoryBound(to: [(start: UInt, length: UInt)].self).pointee.append((types.load(as: UInt.self), types.load(fromByteOffset: MemoryLayout<UInt>.size, as: UInt.self)))
          return true
        }, all)
      }
      guard ranges.count != images else { return [] }
      images = ranges.count; modules = [:]
      for range in ranges { for offset in stride(from: 0, to: range.length, by: 4) { if let record = UnsafeRawPointer(bitPattern: range.start + offset) { read(record) } } }
      return modules[name] ?? []
    }
  }

  private func read(_ record: UnsafeRawPointer) {
    func target(_ place: UnsafeRawPointer, mask: Int32) -> UnsafeRawPointer? {
      let value = place.load(as: Int32.self); guard value & ~mask != 0 else { return nil }
      let there = place + Int(value & ~mask); return value & 1 & mask != 0 ? there.load(as: UnsafeRawPointer?.self) : there
    }
    // A class (16) directly in a module (0) that isn't generic (0x80): flags, parent and name.
    guard record.load(as: Int32.self) & 2 == 0, let type = target(record, mask: 3), type.load(as: UInt32.self) & 0x9f == 16,
          let parent = target(type + 4, mask: 1), parent.load(as: UInt32.self) & 0x1f == 0,
          let name = target(type + 8, mask: 0), let module = target(parent + 8, mask: 0) else { return }
    modules[String(cString: name.assumingMemoryBound(to: CChar.self)), default: []].append(String(cString: module.assumingMemoryBound(to: CChar.self)))
  }
}

/// The classes with this name in any module.
public func _classes(named name: String) -> [AnyClass] {
  ClassNames.shared.modules(of: name).compactMap { NSClassFromString("\($0).\(name)") }
}
