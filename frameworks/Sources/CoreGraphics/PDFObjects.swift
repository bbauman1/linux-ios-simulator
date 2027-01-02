// What a PDF file is made of: its dictionaries, arrays, strings and streams. PDFium doesn't show them, but it writes any file it has
// opened in the plainest form, with a table of where each object is and no password. This reads that.
@_implementationOnly import CPDF
import Foundation

public typealias CGPDFBoolean = UInt8
public typealias CGPDFInteger = Int
public typealias CGPDFReal = CGFloat
// Pointers to PDFNode, which the document keeps.
public typealias CGPDFArrayRef = OpaquePointer
public typealias CGPDFDictionaryRef = OpaquePointer
public typealias CGPDFObjectRef = OpaquePointer
public typealias CGPDFStreamRef = OpaquePointer
public typealias CGPDFStringRef = OpaquePointer
public typealias CGPDFDictionaryApplierFunction = @convention(c) (UnsafePointer<CChar>, CGPDFObjectRef, UnsafeMutableRawPointer?) -> Void

public enum CGPDFObjectType: Int32, Sendable { case null = 1, boolean, integer, real, name, string, array, dictionary, stream }
public enum CGPDFDataFormat: Int32, Sendable { case raw, jpegEncoded, JPEG2000 }

final class PDFNode {
  enum Value {
    case null, boolean(Bool), integer(Int), real(Double), array([PDFNode]), dictionary([(key: [UInt8], value: PDFNode)]), reference(Int)
    /// Followed by a zero that the count leaves out
    case name(UnsafeMutableBufferPointer<UInt8>), string(UnsafeMutableBufferPointer<UInt8>)
    case stream(PDFNode, Range<Int>)
  }
  let value: Value
  unowned let objects: PDFObjects
  init(_ value: Value, _ objects: PDFObjects) { self.value = value; self.objects = objects }
  deinit { switch value { case .name(let b), .string(let b): b.deallocate(); default: break } }

  static func kept(_ bytes: [UInt8]) -> UnsafeMutableBufferPointer<UInt8> {
    let b = UnsafeMutableBufferPointer<UInt8>.allocate(capacity: bytes.count + 1)
    _ = b.initialize(from: bytes + [0])
    return b
  }
  var ref: OpaquePointer { OpaquePointer(Unmanaged.passUnretained(self).toOpaque()) }
  static func of(_ ref: OpaquePointer) -> PDFNode { Unmanaged<PDFNode>.fromOpaque(UnsafeRawPointer(ref)).takeUnretainedValue() }

  /// The object that a reference stands for. What the file doesn't have is null.
  var resolved: PDFNode {
    var node = self, steps = 0
    while case .reference(let number) = node.value { steps += 1; node = steps > 20 ? objects.nothing : objects.object(number) ?? objects.nothing }
    return node
  }
  var type: CGPDFObjectType {
    switch value {
    case .null, .reference: .null
    case .boolean: .boolean
    case .integer: .integer
    case .real: .real
    case .name: .name
    case .string: .string
    case .array: .array
    case .dictionary: .dictionary
    case .stream: .stream
    }
  }
  var items: [PDFNode] { if case .array(let a) = value { a } else { [] } }
  var entries: [(key: [UInt8], value: PDFNode)] { switch value { case .dictionary(let d): d; case .stream(let d, _): d.entries; default: [] } }
  subscript(_ key: String) -> PDFNode? {
    let key = Array(key.utf8)
    guard let found = entries.last(where: { $0.key == key })?.value.resolved else { return nil }
    if case .null = found.value { return nil }
    return found
  }
  var integer: Int? { switch value { case .integer(let i): i; case .real(let d): Int(exactly: d.rounded()); default: nil } }
  var bytes: [UInt8]? { switch value { case .name(let b), .string(let b): Array(b.dropLast()); default: nil } }
  var name: String? { if case .name = value { String(decoding: bytes!, as: UTF8.self) } else { nil } }

  /// As CGPDFObjectGetValue does it: a whole number is a real one too, but not the other way around.
  func get(_ type: CGPDFObjectType, _ out: UnsafeMutableRawPointer?) -> Bool {
    func put<T>(_ it: T) -> Bool { out?.assumingMemoryBound(to: T.self).pointee = it; return true }
    switch (type, value) {
    case (.null, .null): return true
    case (.boolean, .boolean(let b)): return put(CGPDFBoolean(b ? 1 : 0))
    case (.integer, .integer(let i)): return put(i)
    case (.real, .real(let d)): return put(CGFloat(d))
    case (.real, .integer(let i)): return put(CGFloat(i))
    case (.name, .name(let b)): return put(Optional(UnsafeRawPointer(b.baseAddress!).assumingMemoryBound(to: CChar.self)))
    case (.string, .string), (.array, .array), (.dictionary, .dictionary), (.stream, .stream): return put(Optional(ref))
    default: return false
    }
  }

  /// The bytes of a stream without its filters. A picture as JPEG stays as it is. nil for a filter that isn't known here
  func decoded() -> (Data, CGPDFDataFormat)? {
    guard case .stream(let head, let range) = value else { return nil }
    var bytes = Array(objects.bytes[range])
    func list(_ long: String, _ short: String) -> [PDFNode] { (head[long] ?? head[short]).map { if case .array(let a) = $0.value { a.map(\.resolved) } else { [$0] } } ?? [] }
    let settings = list("DecodeParms", "DP")
    for (i, filter) in list("Filter", "F").enumerated() {
      let setting = i < settings.count ? settings[i] : nil
      switch filter.name {
      case "FlateDecode", "Fl":
        guard let out = Self.inflated(bytes) else { return nil }
        bytes = Self.predicted(out, setting)
      case "ASCIIHexDecode", "AHx": bytes = Self.hex(bytes.prefix { $0 != 0x3e })
      case "ASCII85Decode", "A85": bytes = Self.base85(bytes)
      case "RunLengthDecode", "RL": bytes = Self.runs(bytes)
      case "DCTDecode", "DCT": return (Data(bytes), .jpegEncoded)
      case "JPXDecode": return (Data(bytes), .JPEG2000)
      case "Crypt": break
      default: return nil
      }
    }
    return (Data(bytes), .raw)
  }
  private static func inflated(_ bytes: [UInt8]) -> [UInt8]? {
    var out: UnsafeMutablePointer<UInt8>?
    let count = sim_pdf_inflate(bytes, bytes.count, &out)
    guard let out else { return nil }
    defer { free(out) }
    return Array(UnsafeBufferPointer(start: out, count: count))
  }
  static func hex(_ bytes: some Sequence<UInt8>) -> [UInt8] {
    var digits = bytes.compactMap { Character(UnicodeScalar($0)).hexDigitValue.map(UInt8.init) }
    if digits.count % 2 == 1 { digits.append(0) }
    return stride(from: 0, to: digits.count, by: 2).map { digits[$0] << 4 | digits[$0 + 1] }
  }
  private static func base85(_ bytes: [UInt8]) -> [UInt8] {
    var out: [UInt8] = [], group: [UInt32] = []
    func flush(_ count: Int) {
      let n = (group + Array(repeating: 84, count: 5 - group.count)).reduce(UInt32(0)) { $0 &* 85 &+ $1 }
      for i in 0..<count { out.append(UInt8(truncatingIfNeeded: n >> (24 - 8 * i))) }
      group = []
    }
    for b in bytes {
      if b == 0x7e { break }
      if b == 0x7a, group.isEmpty { out += [0, 0, 0, 0]; continue }
      guard 33...117 ~= b else { continue }
      group.append(UInt32(b - 33)); if group.count == 5 { flush(4) }
    }
    if group.count > 1 { flush(group.count - 1) }
    return out
  }
  private static func runs(_ bytes: [UInt8]) -> [UInt8] {
    var out: [UInt8] = [], i = 0
    while i < bytes.count, bytes[i] != 128 {
      let n = Int(bytes[i]); i += 1
      if n < 128 { out += bytes[i..<min(i + n + 1, bytes.count)]; i += n + 1 } else if i < bytes.count { out += repeatElement(bytes[i], count: 257 - n); i += 1 }
    }
    return out
  }
  /// Rows that were written as the difference to their neighbors
  private static func predicted(_ bytes: [UInt8], _ setting: PDFNode?) -> [UInt8] {
    guard let setting, let kind = setting["Predictor"]?.integer, kind > 1 else { return bytes }
    func number(_ key: String, _ otherwise: Int) -> Int { min(max(setting[key]?.integer ?? otherwise, 1), 1 << 20) }
    let colors = number("Colors", 1), bits = number("BitsPerComponent", 8), step = max(1, colors * bits / 8), row = (number("Columns", 1) * colors * bits + 7) / 8
    var out: [UInt8] = []; out.reserveCapacity(bytes.count)
    if kind == 2 {
      guard bits == 8 else { return bytes }
      out = bytes
      for i in out.indices where i % row >= step { out[i] &+= out[i - step] }
      return out
    }
    var above = [UInt8](repeating: 0, count: row), at = 0
    while at < bytes.count {
      let filter = bytes[at]; var line = Array(bytes[(at + 1)..<min(at + 1 + row, bytes.count)]); at += 1 + row
      for i in line.indices {
        let left = i >= step ? Int(line[i - step]) : 0, up = Int(above[i]), corner = i >= step ? Int(above[i - step]) : 0
        let guess: Int
        switch filter {
        case 1: guess = left
        case 2: guess = up
        case 3: guess = (left + up) / 2
        case 4: let p = left + up - corner, a = abs(p - left), b = abs(p - up), c = abs(p - corner); guess = a <= b && a <= c ? left : b <= c ? up : corner
        default: guess = 0
        }
        line[i] &+= UInt8(guess)
      }
      out += line
      above = line + Array(repeating: 0, count: row - line.count)
    }
    return out
  }
}

/// The objects of one file. They are read when somebody asks for them, and then stay as long as the document.
final class PDFObjects: @unchecked Sendable {
  let bytes: [UInt8]
  private var places: [Int: Int] = [:], known: [Int: PDFNode] = [:], reading: Set<Int> = []
  private let lock = NSRecursiveLock()
  private(set) var nothing: PDFNode!, trailer: PDFNode!, identifier: PDFNode?, info: PDFNode?

  init?(_ handle: OpaquePointer) {
    final class Writer { var bytes: [UInt8] = [] }
    let writer = Writer()
    guard sim_pdf_save_plain(handle, Unmanaged.passUnretained(writer).toOpaque(), { to, from, count in
      Unmanaged<Writer>.fromOpaque(to!).takeUnretainedValue().bytes.append(contentsOf: UnsafeRawBufferPointer(start: from, count: count))
    }) else { return nil }
    bytes = writer.bytes
    nothing = PDFNode(.null, self)
    // The table: "xref", then for each run of numbers the first one and how many, and a line of 20 bytes for each.
    guard let end = last("startxref") else { return nil }
    var r = PDFReader(self, end + 9)
    guard let table = r.number(), table >= 0, table < bytes.count else { return nil }
    r.at = table
    guard r.word() == "xref" else { return nil }
    while let first = r.number(), let count = r.number(), count >= 0 {
      for i in 0..<count {
        guard let place = r.number(), r.number() != nil else { return nil }
        if r.word() == "n" { places[first + i] = place }
      }
    }
    guard r.word() == "trailer", let found = r.node() else { return nil }
    trailer = found
    // PDFium leaves the Info dictionary out of copies, but tells the usual texts in it.
    info = trailer["Info"]
    if info == nil {
      let entries = ["Title", "Author", "Subject", "Keywords", "Creator", "Producer", "CreationDate", "ModDate"].compactMap { key -> (key: [UInt8], value: PDFNode)? in
        let count = sim_pdf_info(handle, key, nil, 0)
        guard count > 0 else { return nil }
        var text = [UInt16](repeating: 0, count: count + 1); _ = sim_pdf_info(handle, key, &text, text.count); text.removeLast()
        let isPlain = text.allSatisfy { $0 < 128 }
        var bytes: [UInt8] = isPlain ? [] : [0xfe, 0xff]
        for unit in text { if !isPlain { bytes.append(UInt8(unit >> 8)) }; bytes.append(UInt8(unit & 255)) }
        return (Array(key.utf8), PDFNode(.string(PDFNode.kept(bytes)), self))
      }
      if !entries.isEmpty { info = PDFNode(.dictionary(entries), self) }
    }
    // The copy gets an identifier of its own.
    let ids = [Int32(0), 1].map { which in
      let count = sim_pdf_identifier(handle, which, nil, 0)
      var out = [UInt8](repeating: 0, count: count); _ = sim_pdf_identifier(handle, which, &out, count)
      return out
    }
    if ids.contains(where: { !$0.isEmpty }) { identifier = PDFNode(.array(ids.map { PDFNode(.string(PDFNode.kept($0)), self) }), self) }
  }
  private func last(_ word: String) -> Int? {
    let word = Array(word.utf8)
    var at = bytes.count - word.count
    while at >= 0 { if bytes[at] == word[0], bytes[at..<(at + word.count)].elementsEqual(word) { return at }; at -= 1 }
    return nil
  }
  func object(_ number: Int) -> PDFNode? {
    lock.lock(); defer { lock.unlock() }
    if let node = known[number] { return node }
    guard let place = places[number], place >= 0, place < bytes.count, reading.insert(number).inserted else { return nil }
    defer { reading.remove(number) }
    var r = PDFReader(self, place)
    guard r.number() == number, r.number() != nil, r.word() == "obj", let node = r.node(isObject: true) else { return nil }
    known[number] = node
    return node
  }
  private var leaves: [PDFNode]?
  /// The dictionary of each page, in order
  var pages: [PDFNode] {
    lock.lock(); defer { lock.unlock() }
    if let leaves { return leaves }
    var found: [PDFNode] = [], seen: Set<ObjectIdentifier> = []
    func walk(_ node: PDFNode) {
      guard seen.insert(ObjectIdentifier(node)).inserted else { return }
      if let kids = node["Kids"] { kids.items.forEach { walk($0.resolved) } } else if node.type == .dictionary { found.append(node) }
    }
    if let top = trailer["Root"]?["Pages"] { walk(top) }
    leaves = found
    return found
  }
}

private struct PDFReader {
  let objects: PDFObjects
  var at: Int, depth = 0
  init(_ objects: PDFObjects, _ at: Int) { self.objects = objects; self.at = at }
  private var now: UInt8? { at < objects.bytes.count ? objects.bytes[at] : nil }
  private func peek(_ by: Int) -> UInt8? { at + by < objects.bytes.count ? objects.bytes[at + by] : nil }
  private static func isSpace(_ b: UInt8) -> Bool { b == 0 || b == 9 || b == 10 || b == 12 || b == 13 || b == 32 }
  private static func isPlain(_ b: UInt8) -> Bool { !isSpace(b) && !"()<>[]{}/%".utf8.contains(b) }
  private mutating func skip() {
    while let b = now {
      if b == 0x25 { while let c = now, c != 10, c != 13 { at += 1 } } else if Self.isSpace(b) { at += 1 } else { return }
    }
  }
  mutating func word() -> String {
    skip()
    let start = at
    while let b = now, Self.isPlain(b) { at += 1 }
    return String(decoding: objects.bytes[start..<at], as: UTF8.self)
  }
  /// A whole number, or nothing is read
  mutating func number() -> Int? {
    let before = at
    if let n = Int(word()) { return n }
    at = before
    return nil
  }
  mutating func node(isObject: Bool = false) -> PDFNode? {
    skip()
    guard let b = now, depth < 200 else { return nil }
    depth += 1; defer { depth -= 1 }
    func made(_ value: PDFNode.Value) -> PDFNode { PDFNode(value, objects) }
    switch b {
    case 0x2f: return made(.name(PDFNode.kept(name())))
    case 0x28: return made(.string(PDFNode.kept(text())))
    case 0x5b:
      at += 1
      var items: [PDFNode] = []
      while true {
        skip()
        if now == 0x5d { at += 1; break }
        guard let item = node() else { return nil }
        items.append(item)
      }
      return made(.array(items))
    case 0x3c where peek(1) == 0x3c:
      at += 2
      var entries: [(key: [UInt8], value: PDFNode)] = []
      while true {
        skip()
        if now == 0x3e { at += 2; break }
        guard now == 0x2f else { return nil }
        let key = name()
        guard let value = node() else { return nil }
        entries.append((key, value))
      }
      let head = made(.dictionary(entries))
      guard isObject else { return head }
      let before = at
      guard word() == "stream" else { at = before; return head }
      if now == 13 { at += 1 }
      if now == 10 { at += 1 }
      let length = head["Length"]?.integer ?? 0
      return made(.stream(head, at..<max(at, min(at + length, objects.bytes.count))))
    case 0x3c:
      let start = at + 1
      while let c = now, c != 0x3e { at += 1 }
      let digits = objects.bytes[min(start, at)..<at]; at += 1
      return made(.string(PDFNode.kept(PDFNode.hex(digits))))
    default:
      let it = word()
      switch it {
      case "": return nil
      case "true", "false": return made(.boolean(it == "true"))
      case "null": return made(.null)
      default: break
      }
      if let n = Int(it) {
        let before = at
        if n >= 0, number() != nil, word() == "R" { return made(.reference(n)) }
        at = before
        return made(.integer(n))
      }
      return Double(it).map { made(.real($0)) } ?? made(.null)
    }
  }
  private mutating func name() -> [UInt8] {
    at += 1
    var out: [UInt8] = []
    while let b = now, Self.isPlain(b) {
      if b == 0x23, let h = peek(1), let l = peek(2), let high = Character(UnicodeScalar(h)).hexDigitValue, let low = Character(UnicodeScalar(l)).hexDigitValue { out.append(UInt8(high * 16 + low)); at += 3 } else { out.append(b); at += 1 }
    }
    return out
  }
  private mutating func text() -> [UInt8] {
    at += 1
    var out: [UInt8] = [], open = 1
    while let b = now {
      at += 1
      switch b {
      case 0x28: open += 1; out.append(b)
      case 0x29: open -= 1; if open == 0 { return out }; out.append(b)
      case 13: if now == 10 { at += 1 }; out.append(10)
      case 0x5c:
        guard let c = now else { return out }
        at += 1
        switch c {
        case 0x6e: out.append(10)
        case 0x72: out.append(13)
        case 0x74: out.append(9)
        case 0x62: out.append(8)
        case 0x66: out.append(12)
        case 10: break
        case 13: if now == 10 { at += 1 }
        case 0x30...0x37:
          var n = Int(c - 0x30)
          for _ in 0..<2 { if let d = now, 0x30...0x37 ~= d { n = n * 8 + Int(d - 0x30); at += 1 } else { break } }
          out.append(UInt8(truncatingIfNeeded: n))
        default: out.append(c)
        }
      default: out.append(b)
      }
    }
    return out
  }
}

extension CGPDFDocument {
  public var catalog: CGPDFDictionaryRef? { _objects?.trailer["Root"]?.ref }
  public var info: CGPDFDictionaryRef? { _objects?.info?.ref }
  public var fileIdentifier: CGPDFArrayRef? { _objects?.identifier?.ref }
  public var accessPermissions: CGPDFAccessPermissions {
    guard let _handle else { return [] }
    let bits = sim_pdf_permissions(_handle)
    var out: CGPDFAccessPermissions = []
    for (bit, one) in [(3, CGPDFAccessPermissions.allowsLowQualityPrinting), (4, .allowsDocumentChanges), (5, .allowsContentCopying), (6, .allowsCommenting), (9, .allowsFormFieldEntry), (10, .allowsContentAccessibility), (11, .allowsDocumentAssembly), (12, .allowsHighQualityPrinting)] where bits & 1 << (bit - 1) != 0 { out.insert(one) }
    return out
  }
  /// The chapters, each with its title, its page counted from 1 and the ones in it
  public var outline: CFDictionary? {
    guard let _handle, sim_pdf_outline_child(_handle, nil) != nil else { return nil }
    var seen: Set<UnsafeRawPointer> = []
    func children(_ parent: UnsafeRawPointer?) -> [[String: Any]] {
      var out: [[String: Any]] = [], next = sim_pdf_outline_child(_handle, parent)
      while let item = next, seen.insert(item).inserted {
        var title = [UInt16](repeating: 0, count: sim_pdf_outline_title(_handle, item, nil, 0) + 1), point = [0.0, 0]
        _ = sim_pdf_outline_title(_handle, item, &title, title.count)
        var one: [String: Any] = [kCGPDFOutlineTitle as String: String(decoding: title.dropLast(), as: UTF16.self)]
        let page = sim_pdf_outline_page(_handle, item, &point), inside = children(item)
        if page >= 0 { one[kCGPDFOutlineDestination as String] = Int(page) + 1 }
        if !inside.isEmpty { one[kCGPDFOutlineChildren as String] = inside }
        out.append(one)
        next = sim_pdf_outline_next(_handle, item)
      }
      return out
    }
    return [kCGPDFOutlineChildren as String: children(nil)] as NSDictionary
  }
}
extension CGPDFPage {
  public var dictionary: CGPDFDictionaryRef? {
    guard let pages = document?._objects?.pages, pageNumber > 0, pageNumber <= pages.count else { return nil }
    return pages[pageNumber - 1].ref
  }
}
public func CGPDFDocumentGetCatalog(_ document: CGPDFDocument?) -> CGPDFDictionaryRef? { document?.catalog }
public func CGPDFDocumentGetInfo(_ document: CGPDFDocument?) -> CGPDFDictionaryRef? { document?.info }
public func CGPDFDocumentGetID(_ document: CGPDFDocument?) -> CGPDFArrayRef? { document?.fileIdentifier }
public func CGPDFPageGetDictionary(_ page: CGPDFPage?) -> CGPDFDictionaryRef? { page?.dictionary }

public func CGPDFObjectGetType(_ object: CGPDFObjectRef?) -> CGPDFObjectType { object.map { PDFNode.of($0).type } ?? .null }
@discardableResult public func CGPDFObjectGetValue(_ object: CGPDFObjectRef?, _ type: CGPDFObjectType, _ value: UnsafeMutableRawPointer?) -> Bool { object.map { PDFNode.of($0).get(type, value) } ?? false }

private func item(_ array: CGPDFArrayRef, _ index: Int) -> PDFNode? { let all = PDFNode.of(array).items; return all.indices.contains(index) ? all[index].resolved : nil }
private func entry(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>) -> PDFNode? { PDFNode.of(dictionary)[String(cString: key)] }
private func give(_ node: PDFNode?, _ out: UnsafeMutablePointer<CGPDFObjectRef?>?) -> Bool { guard let node else { return false }; out?.pointee = node.ref; return true }

public func CGPDFArrayGetCount(_ array: CGPDFArrayRef) -> Int { PDFNode.of(array).items.count }
@discardableResult public func CGPDFArrayGetObject(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFObjectRef?>?) -> Bool { give(item(array, index), value) }
@discardableResult public func CGPDFArrayGetNull(_ array: CGPDFArrayRef, _ index: Int) -> Bool { item(array, index)?.get(.null, nil) ?? false }
public func CGPDFArrayApplyBlock(_ array: CGPDFArrayRef, _ block: (Int, CGPDFObjectRef, UnsafeMutableRawPointer?) -> Bool, _ info: UnsafeMutableRawPointer?) {
  for (i, one) in PDFNode.of(array).items.enumerated() where !block(i, one.resolved.ref, info) { return }
}
public func CGPDFDictionaryGetCount(_ dictionary: CGPDFDictionaryRef) -> Int { PDFNode.of(dictionary).entries.count }
@discardableResult public func CGPDFDictionaryGetObject(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<CGPDFObjectRef?>?) -> Bool { give(entry(dictionary, key), value) }
public func CGPDFDictionaryApplyFunction(_ dictionary: CGPDFDictionaryRef, _ function: CGPDFDictionaryApplierFunction, _ info: UnsafeMutableRawPointer?) {
  for (key, value) in PDFNode.of(dictionary).entries { String(decoding: key, as: UTF8.self).withCString { function($0, value.resolved.ref, info) } }
}
public func CGPDFDictionaryApplyBlock(_ dictionary: CGPDFDictionaryRef, _ block: (UnsafePointer<CChar>, CGPDFObjectRef, UnsafeMutableRawPointer?) -> Bool, _ info: UnsafeMutableRawPointer?) {
  for (key, value) in PDFNode.of(dictionary).entries where !String(decoding: key, as: UTF8.self).withCString({ block($0, value.resolved.ref, info) }) { return }
}
@discardableResult public func CGPDFArrayGetBoolean(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFBoolean>?) -> Bool { item(array, index)?.get(.boolean, value) ?? false }
@discardableResult public func CGPDFDictionaryGetBoolean(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<CGPDFBoolean>?) -> Bool { entry(dictionary, key)?.get(.boolean, value) ?? false }
@discardableResult public func CGPDFArrayGetInteger(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFInteger>?) -> Bool { item(array, index)?.get(.integer, value) ?? false }
@discardableResult public func CGPDFDictionaryGetInteger(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<CGPDFInteger>?) -> Bool { entry(dictionary, key)?.get(.integer, value) ?? false }
@discardableResult public func CGPDFArrayGetNumber(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFReal>?) -> Bool { item(array, index)?.get(.real, value) ?? false }
@discardableResult public func CGPDFDictionaryGetNumber(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<CGPDFReal>?) -> Bool { entry(dictionary, key)?.get(.real, value) ?? false }
@discardableResult public func CGPDFArrayGetName(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<UnsafePointer<CChar>?>?) -> Bool { item(array, index)?.get(.name, value) ?? false }
@discardableResult public func CGPDFDictionaryGetName(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<UnsafePointer<CChar>?>?) -> Bool { entry(dictionary, key)?.get(.name, value) ?? false }
@discardableResult public func CGPDFArrayGetString(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFStringRef?>?) -> Bool { item(array, index)?.get(.string, value) ?? false }
@discardableResult public func CGPDFDictionaryGetString(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<CGPDFStringRef?>?) -> Bool { entry(dictionary, key)?.get(.string, value) ?? false }
@discardableResult public func CGPDFArrayGetArray(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFArrayRef?>?) -> Bool { item(array, index)?.get(.array, value) ?? false }
@discardableResult public func CGPDFDictionaryGetArray(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<CGPDFArrayRef?>?) -> Bool { entry(dictionary, key)?.get(.array, value) ?? false }
@discardableResult public func CGPDFArrayGetDictionary(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFDictionaryRef?>?) -> Bool { item(array, index)?.get(.dictionary, value) ?? false }
@discardableResult public func CGPDFDictionaryGetDictionary(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<CGPDFDictionaryRef?>?) -> Bool { entry(dictionary, key)?.get(.dictionary, value) ?? false }
@discardableResult public func CGPDFArrayGetStream(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFStreamRef?>?) -> Bool { item(array, index)?.get(.stream, value) ?? false }
@discardableResult public func CGPDFDictionaryGetStream(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<CGPDFStreamRef?>?) -> Bool { entry(dictionary, key)?.get(.stream, value) ?? false }
public func CGPDFStreamGetDictionary(_ stream: CGPDFStreamRef) -> CGPDFDictionaryRef? { if case .stream(let head, _) = PDFNode.of(stream).value { head.ref } else { nil } }
public func CGPDFStreamCopyData(_ stream: CGPDFStreamRef, _ format: UnsafeMutablePointer<CGPDFDataFormat>?) -> CFData? {
  guard let (data, kind) = PDFNode.of(stream).decoded() else { return nil }
  format?.pointee = kind
  return data as CFData
}
public func CGPDFStringGetLength(_ string: CGPDFStringRef) -> Int { if case .string(let b) = PDFNode.of(string).value { b.count - 1 } else { 0 } }
public func CGPDFStringGetBytePtr(_ string: CGPDFStringRef) -> UnsafePointer<UInt8>? { if case .string(let b) = PDFNode.of(string).value { UnsafePointer(b.baseAddress) } else { nil } }
private func words(_ string: CGPDFStringRef) -> String? {
  guard let bytes = PDFNode.of(string).bytes else { return nil }
  if bytes.starts(with: [0xfe, 0xff]) { return String(decoding: stride(from: 2, to: bytes.count - 1, by: 2).map { UInt16(bytes[$0]) << 8 | UInt16(bytes[$0 + 1]) }, as: UTF16.self) }
  if bytes.starts(with: [0xef, 0xbb, 0xbf]) { return String(decoding: bytes.dropFirst(3), as: UTF8.self) }
  // PDFDocEncoding: Latin 1, but for these
  let marks = Array("•†‡…—–ƒ⁄‹›−‰„“”‘’‚™ﬁﬂŁŒŠŸŽıłœšž\u{fffd}€".unicodeScalars), accents = Array("˘ˇˆ˙˝˛˚˜".unicodeScalars)
  var out = String.UnicodeScalarView()
  for b in bytes { out.append(0x18...0x1f ~= b ? accents[Int(b) - 0x18] : 0x80...0xa0 ~= b ? marks[Int(b) - 0x80] : UnicodeScalar(b)) }
  return String(out)
}
public func CGPDFStringCopyTextString(_ string: CGPDFStringRef) -> CFString? { words(string).map { $0 as NSString } }
/// D:20270102150405+01'00', where everything after the year may be missing
public func CGPDFStringCopyDate(_ string: CGPDFStringRef) -> CFDate? {
  guard var text = words(string).map({ $0[...] }) else { return nil }
  if text.hasPrefix("D:") { text = text.dropFirst(2) }
  func take(_ count: Int) -> Int? { let part = text.prefix(count); guard part.count == count, let n = Int(part), !part.hasPrefix("-"), !part.hasPrefix("+") else { return nil }; text = text.dropFirst(count); return n }
  guard let year = take(4) else { return nil }
  var parts = DateComponents(year: year, month: take(2) ?? 1, day: take(2) ?? 1, hour: take(2) ?? 0, minute: take(2) ?? 0, second: take(2) ?? 0)
  var away = 0
  if let sign = text.first, sign == "+" || sign == "-" { text = text.dropFirst(); let hours = take(2) ?? 0; if text.first == "'" { text = text.dropFirst() }; away = (hours * 60 + (take(2) ?? 0)) * (sign == "-" ? -60 : 60) }
  parts.timeZone = TimeZone(secondsFromGMT: away)
  return Calendar(identifier: .gregorian).date(from: parts).map { $0 as NSDate }
}
