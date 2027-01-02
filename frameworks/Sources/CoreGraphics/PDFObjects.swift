@_implementationOnly import CPDF
import Foundation

// What a PDF is made of: dictionaries, arrays, streams, and the commands of a page. PDFium draws pages but doesn't show their
// objects, so this reads them itself, from a copy that PDFium writes: without a password and with a plain table of contents.

public typealias CGPDFBoolean = UInt8
public typealias CGPDFInteger = Int
public typealias CGPDFReal = CGFloat
public typealias CGPDFArrayRef = OpaquePointer
public typealias CGPDFDictionaryRef = OpaquePointer
public typealias CGPDFObjectRef = OpaquePointer
public typealias CGPDFStreamRef = OpaquePointer
public typealias CGPDFStringRef = OpaquePointer
public enum CGPDFObjectType: Int32, Sendable { case null = 1, boolean, integer, real, name, string, array, dictionary, stream }
public enum CGPDFDataFormat: Int32, Sendable { case raw, jpegEncoded, JPEG2000 }

/// The refs of the public functions are addresses of these. A document keeps its objects as long as it lives, and a scanner those that were taken from it.
final class PDFObject {
    enum Value {
        case null, boolean(Bool), integer(Int), real(Double)
        case name(UnsafeMutablePointer<CChar>), string(UnsafeMutableBufferPointer<UInt8>)
        case array([PDFObject]), dictionary([String: PDFObject]), stream(PDFObject, [UInt8])
        case link(Unmanaged<PDFFile>, Int)  // to an object elsewhere in the file
    }
    let value: Value
    init(_ value: Value) { self.value = value }
    convenience init(name: [UInt8]) {
        let copy = UnsafeMutablePointer<CChar>.allocate(capacity: name.count + 1)
        for (i, c) in name.enumerated() { copy[i] = CChar(bitPattern: c) }
        copy[name.count] = 0
        self.init(.name(copy))
    }
    convenience init(string: [UInt8]) {
        let copy = UnsafeMutableBufferPointer<UInt8>.allocate(capacity: string.count + 1)
        _ = copy.update(from: string + [0])
        self.init(.string(copy))
    }
    deinit {
        if case .name(let p) = value { p.deallocate() }
        if case .string(let p) = value { p.deallocate() }
    }

    /// The object that a link leads to
    var target: PDFObject { if case .link(let file, let number) = value { return file.takeUnretainedValue().object(number) }; return self }
    var type: CGPDFObjectType {
        switch target.value {
        case .null, .link: .null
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
    var number: Double? { switch target.value { case .integer(let n): Double(n); case .real(let n): n; default: nil } }
    var integer: Int? { if case .integer(let n) = target.value { n } else { nil } }
    var name: String? { if case .name(let p) = target.value { String(cString: p) } else { nil } }
    var items: [PDFObject]? { if case .array(let all) = target.value { all } else { nil } }
    /// Of a dictionary, and of the one that a stream has
    var entries: [String: PDFObject]? {
        switch target.value { case .dictionary(let all): all; case .stream(let d, _): d.entries; default: nil }
    }
    subscript(_ key: String) -> PDFObject? { entries?[key].flatMap { let o = $0.target; return o.type == .null ? nil : o } }
    var pointer: OpaquePointer { OpaquePointer(Unmanaged.passUnretained(self).toOpaque()) }
    static func of(_ pointer: OpaquePointer) -> PDFObject { Unmanaged<PDFObject>.fromOpaque(UnsafeRawPointer(pointer)).takeUnretainedValue() }

    /// Writes the value where a caller wants it, if it is of that type. An integer is a real number too.
    func put(_ type: CGPDFObjectType, _ out: UnsafeMutableRawPointer?) -> Bool {
        let me = target
        guard me.type == type || type == .real && me.type == .integer else { return false }
        guard let out else { return true }
        switch me.value {
        case .null, .link: break
        case .boolean(let b): out.storeBytes(of: b ? 1 : 0, as: CGPDFBoolean.self)
        case .integer(let n): if type == .real { out.storeBytes(of: CGPDFReal(n), as: CGPDFReal.self) } else { out.storeBytes(of: n, as: CGPDFInteger.self) }
        case .real(let n): out.storeBytes(of: CGPDFReal(n), as: CGPDFReal.self)
        case .name(let p): out.storeBytes(of: UnsafePointer(p), as: UnsafePointer<CChar>?.self)
        case .string, .array, .dictionary, .stream: out.storeBytes(of: me.pointer, as: OpaquePointer?.self)
        }
        return true
    }

    // MARK: Streams

    /// The data without its filters. A picture's own format stays, and is named.
    func decoded() -> (data: [UInt8], format: CGPDFDataFormat)? {
        guard case .stream(let dictionary, var data) = target.value else { return nil }
        func list(_ long: String, _ short: String) -> [PDFObject] { let one = dictionary[long] ?? dictionary[short]; return one?.items ?? one.map { [$0] } ?? [] }
        let options = list("DecodeParms", "DP")
        for (i, filter) in list("Filter", "F").enumerated() {
            let option = i < options.count ? options[i].target : nil
            switch filter.name ?? "" {
            case "FlateDecode", "Fl":
                var out: UnsafeMutablePointer<UInt8>?
                let count = sim_pdf_inflate(data, data.count, &out)
                if count == 0 && !data.isEmpty { return nil }
                data = Array(UnsafeBufferPointer(start: out, count: count)); free(out)
                data = PDFFilters.unpredict(data, option)
            case "LZWDecode", "LZW": data = PDFFilters.unpredict(PDFFilters.lzw(data, early: option?["EarlyChange"]?.integer != 0), option)
            case "ASCII85Decode", "A85": data = PDFFilters.ascii85(data)
            case "ASCIIHexDecode", "AHx": data = PDFFilters.hex(data)
            case "RunLengthDecode", "RL": data = PDFFilters.runs(data)
            case "DCTDecode", "DCT": return (data, .jpegEncoded)
            case "JPXDecode": return (data, .JPEG2000)
            case "Crypt": break
            default: return (data, .raw)  // fax and JBIG2 pictures
            }
        }
        return (data, .raw)
    }

    // MARK: Text

    private static let special: [UInt8: UInt32] = {
        var all: [UInt8: UInt32] = [:]
        for (i, c) in [0x2D8, 0x2C7, 0x2C6, 0x2D9, 0x2DD, 0x2DB, 0x2DA, 0x2DC].enumerated() { all[UInt8(0x18 + i)] = UInt32(c) }
        for (i, c) in [0x2022, 0x2020, 0x2021, 0x2026, 0x2014, 0x2013, 0x192, 0x2044, 0x2039, 0x203A, 0x2212, 0x2030, 0x201E, 0x201C, 0x201D, 0x2018, 0x2019, 0x201A, 0x2122, 0xFB01, 0xFB02,
                       0x141, 0x152, 0x160, 0x178, 0x17D, 0x131, 0x142, 0x153, 0x161, 0x17E].enumerated() { all[UInt8(0x80 + i)] = UInt32(c) }
        all[0xA0] = 0x20AC
        return all
    }()
    var text: String? {
        guard case .string(let all) = target.value else { return nil }
        let bytes = Array(all.dropLast())
        if bytes.starts(with: [0xFE, 0xFF]) { return String(decoding: stride(from: 2, to: bytes.count - 1, by: 2).map { UInt16(bytes[$0]) << 8 | UInt16(bytes[$0 + 1]) }, as: UTF16.self) }
        if bytes.starts(with: [0xFF, 0xFE]) { return String(decoding: stride(from: 2, to: bytes.count - 1, by: 2).map { UInt16(bytes[$0 + 1]) << 8 | UInt16(bytes[$0]) }, as: UTF16.self) }
        if bytes.starts(with: [0xEF, 0xBB, 0xBF]) { return String(decoding: bytes.dropFirst(3), as: UTF8.self) }
        return String(String.UnicodeScalarView(bytes.map { Unicode.Scalar(Self.special[$0] ?? UInt32($0))! }))
    }
    /// As in D:20270102153000-05'00'. What is left out at the end is the smallest.
    var date: Date? {
        guard var text else { return nil }
        if text.hasPrefix("D:") { text.removeFirst(2) }
        let c = Array(text.utf8)
        func digits(_ at: Int, _ count: Int, _ otherwise: Int?) -> Int? {
            guard at + count <= c.count else { return at >= c.count ? otherwise : nil }
            return c[at..<at + count].allSatisfy { $0 >= 48 && $0 < 58 } ? c[at..<at + count].reduce(0) { $0 * 10 + Int($1) - 48 } : otherwise
        }
        guard let year = digits(0, 4, nil), let month = digits(4, 2, 1), let day = digits(6, 2, 1), let hour = digits(8, 2, 0), let minute = digits(10, 2, 0), let second = digits(12, 2, 0) else { return nil }
        var offset = 0
        if let sign = c.firstIndex(where: { $0 == 43 || $0 == 45 }) { offset = ((digits(sign + 1, 2, 0) ?? 0) * 60 + (digits(sign + (sign + 3 < c.count && c[sign + 3] == 39 ? 4 : 3), 2, 0) ?? 0)) * (c[sign] == 45 ? -60 : 60) }
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second))?.addingTimeInterval(-Double(offset))
    }
}

// MARK: Reading

/// Reads objects and words out of a file or the commands of a page.
struct PDFReader {
    enum Item { case object(PDFObject), word(String), end }
    let bytes: [UInt8], file: PDFFile?
    var at: Int
    init(_ bytes: [UInt8], at: Int = 0, file: PDFFile? = nil) { self.bytes = bytes; self.at = at; self.file = file }

    static func isBlank(_ c: UInt8) -> Bool { c == 32 || c == 10 || c == 13 || c == 9 || c == 12 || c == 0 }
    static func isDelimiter(_ c: UInt8) -> Bool { switch c { case 40, 41, 60, 62, 91, 93, 123, 125, 47, 37: true; default: false } }
    static func hex(_ c: UInt8) -> UInt8? { switch c { case 48...57: c - 48; case 65...70: c - 55; case 97...102: c - 87; default: nil } }

    mutating func skip() {
        while at < bytes.count {
            if Self.isBlank(bytes[at]) { at += 1 } else if bytes[at] == 37 { while at < bytes.count, bytes[at] != 10, bytes[at] != 13 { at += 1 } } else { return }
        }
    }
    private mutating func word() -> ArraySlice<UInt8> {
        let start = at
        while at < bytes.count, !Self.isBlank(bytes[at]), !Self.isDelimiter(bytes[at]) { at += 1 }
        return bytes[start..<at]
    }
    mutating func next(_ depth: Int = 0) -> Item {
        skip()
        guard at < bytes.count else { return .end }
        switch bytes[at] {
        case 47:  // a name
            at += 1
            let raw = Array(word())
            guard raw.contains(35) else { return .object(PDFObject(name: raw)) }
            var name: [UInt8] = [], i = 0
            while i < raw.count {
                if raw[i] == 35, i + 2 < raw.count, let a = Self.hex(raw[i + 1]), let b = Self.hex(raw[i + 2]) { name.append(a << 4 | b); i += 3 } else { name.append(raw[i]); i += 1 }
            }
            return .object(PDFObject(name: name))
        case 40: return .object(PDFObject(string: literal()))
        case 60:
            if at + 1 < bytes.count, bytes[at + 1] == 60 {
                at += 2
                var entries: [String: PDFObject] = [:], key: String?
                while true {
                    guard depth < 200 else { return .end }
                    switch next(depth + 1) {
                    case .object(let o): if let k = key { entries[k] = o; key = nil } else { key = o.name }
                    case .word(">>"), .end: return .object(PDFObject(.dictionary(entries)))
                    case .word(let other): if other == "endobj" || other == "stream" { at -= other.utf8.count; return .object(PDFObject(.dictionary(entries))) }
                    }
                }
            }
            let end = bytes[at...].firstIndex(of: 62) ?? bytes.count
            defer { at = min(end + 1, bytes.count) }
            return .object(PDFObject(string: PDFFilters.hex(Array(bytes[(at + 1)..<end]))))
        case 91:
            at += 1
            var items: [PDFObject] = []
            while true {
                guard depth < 200 else { return .end }
                switch next(depth + 1) {
                case .object(let o): items.append(o)
                case .word("]"), .end: return .object(PDFObject(.array(items)))
                case .word: break
                }
            }
        case 62 where at + 1 < bytes.count && bytes[at + 1] == 62: at += 2; return .word(">>")
        case let c where Self.isDelimiter(c): at += 1; return .word(String(UnicodeScalar(c)))
        case 43, 45, 46, 48...57:
            let start = at
            guard let n = number() else { at = start; return .word(String(decoding: word(), as: UTF8.self)) }
            // "12 0 R" is a link.
            if let file, case .integer(let id) = n.value, id > 0 {
                let back = at
                skip()
                let digits = at
                while at < bytes.count, (48...57).contains(bytes[at]) { at += 1 }
                if at > digits { skip(); if at < bytes.count, bytes[at] == 82, at + 1 == bytes.count || Self.isBlank(bytes[at + 1]) || Self.isDelimiter(bytes[at + 1]) { at += 1; return .object(PDFObject(.link(.passUnretained(file), id))) } }
                at = back
            }
            return .object(n)
        default:
            let found = String(decoding: word(), as: UTF8.self)
            switch found {
            case "true": return .object(PDFObject(.boolean(true)))
            case "false": return .object(PDFObject(.boolean(false)))
            case "null": return .object(PDFObject(.null))
            default: return .word(found)
            }
        }
    }
    private mutating func number() -> PDFObject? {
        var negative = false, whole = 0.0, scale = 0.0, digits = 0, overflow = false, integer = 0
        while at < bytes.count, bytes[at] == 43 || bytes[at] == 45 { negative = negative || bytes[at] == 45; at += 1 }
        while at < bytes.count {
            let c = bytes[at]
            if (48...57).contains(c) {
                let d = Double(c - 48); digits += 1
                if scale == 0 { whole = whole * 10 + d; let (m, a) = integer.multipliedReportingOverflow(by: 10), (s, b) = m.addingReportingOverflow(Int(c - 48)); overflow = overflow || a || b; integer = s } else { whole += d * scale; scale /= 10 }
            } else if c == 46, scale == 0 { scale = 0.1 } else if c == 45, digits > 0 {
                while at < bytes.count, !Self.isBlank(bytes[at]), !Self.isDelimiter(bytes[at]) { at += 1 }  // "12-3", which some programs write
                break
            } else { break }
            at += 1
        }
        if digits == 0 && scale == 0 { return nil }
        if scale == 0 && !overflow { return PDFObject(.integer(negative ? -integer : integer)) }
        // Summed up digit by digit it may be off in the last place, so round as the shortest text does.
        return PDFObject(.real((negative ? -whole : whole).rounded(places: 10)))
    }
    private mutating func literal() -> [UInt8] {
        var out: [UInt8] = [], depth = 1
        at += 1
        while at < bytes.count {
            let c = bytes[at]; at += 1
            switch c {
            case 40: depth += 1; out.append(c)
            case 41: depth -= 1; if depth == 0 { return out }; out.append(c)
            case 13: if at < bytes.count, bytes[at] == 10 { at += 1 }; out.append(10)
            case 92:
                guard at < bytes.count else { return out }
                let e = bytes[at]; at += 1
                switch e {
                case 110: out.append(10)
                case 114: out.append(13)
                case 116: out.append(9)
                case 98: out.append(8)
                case 102: out.append(12)
                case 13: if at < bytes.count, bytes[at] == 10 { at += 1 }  // the line goes on
                case 10: break
                case 48...55:
                    var n = Int(e - 48), more = 0
                    while more < 2, at < bytes.count, (48...55).contains(bytes[at]) { n = n * 8 + Int(bytes[at] - 48); at += 1; more += 1 }
                    out.append(UInt8(truncatingIfNeeded: n))
                default: out.append(e)
                }
            default: out.append(c)
            }
        }
        return out
    }
}
private extension Double { func rounded(places: Int) -> Double { let s = 1e10; let n = (self * s).rounded() / s; return n.isFinite ? n : self } }

final class PDFFile {
    private let bytes: [UInt8]
    private var places: [Int: Int] = [:], read: [Int: PDFObject] = [:], reading: Set<Int> = []
    private let lock = NSRecursiveLock()
    private(set) var trailer = PDFObject(.null)
    private(set) var pages: [PDFObject] = []
    private(set) var info: PDFObject?, identifier: PDFObject?
    private let empty = PDFObject(.null)

    init?(_ bytes: [UInt8], _ handle: OpaquePointer) {
        self.bytes = bytes
        // The table of contents, from the last one back to the first
        var next = Self.last("startxref", in: bytes).flatMap { at -> Int? in var r = PDFReader(bytes, at: at + 9); if case .object(let o) = r.next() { return o.integer }; return nil }
        var seen: Set<Int> = []
        while let at = next, at >= 0, at < bytes.count, seen.insert(at).inserted {
            next = nil
            var r = PDFReader(bytes, at: at)
            guard case .word("xref") = r.next() else { break }
            r = PDFReader(bytes, at: r.at, file: nil)
            sections: while true {
                switch r.next() {
                case .object(let first):
                    guard let from = first.integer, case .object(let n) = r.next(), let count = n.integer, count >= 0 else { break sections }
                    for i in 0..<count {
                        guard case .object(let o) = r.next(), let place = o.integer, case .object = r.next(), case .word(let kind) = r.next() else { break sections }
                        if kind == "n", places[from + i] == nil { places[from + i] = place }
                    }
                case .word("trailer"):
                    var t = PDFReader(bytes, at: r.at, file: self)
                    if case .object(let d) = t.next() { if trailer.type == .null { trailer = d }; next = d["Prev"]?.integer }
                    break sections
                default: break sections
                }
            }
        }
        if trailer["Root"]?["Pages"] == nil { return nil }
        collect(trailer["Root"]!["Pages"]!)
        info = trailer["Info"] ?? Self.info(handle)
        // The copy gets an identifier of its own.
        let ids = [Int32(0), 1].map { which in
            var out = [UInt8](repeating: 0, count: sim_pdf_identifier(handle, which, nil, 0))
            _ = sim_pdf_identifier(handle, which, &out, out.count)
            return out
        }
        if ids.contains(where: { !$0.isEmpty }) { identifier = PDFObject(.array(ids.map { PDFObject(string: $0) })) }
    }
    /// PDFium may leave this dictionary out of copies, but tells the usual texts in it.
    private static func info(_ handle: OpaquePointer) -> PDFObject? {
        var entries: [String: PDFObject] = [:]
        for key in ["Title", "Author", "Subject", "Keywords", "Creator", "Producer", "CreationDate", "ModDate"] {
            let count = sim_pdf_info(handle, key, nil, 0)
            guard count > 0 else { continue }
            var text = [UInt16](repeating: 0, count: count + 1)
            _ = sim_pdf_info(handle, key, &text, text.count)
            text.removeLast()
            entries[key] = PDFObject(string: text.allSatisfy { $0 < 128 } ? text.map { UInt8($0) } : [0xfe, 0xff] + text.flatMap { [UInt8($0 >> 8), UInt8($0 & 255)] })
        }
        return entries.isEmpty ? nil : PDFObject(.dictionary(entries))
    }
    private static func last(_ word: String, in bytes: [UInt8]) -> Int? {
        let w = Array(word.utf8)
        return bytes.count < w.count ? nil : (0...(bytes.count - w.count)).last { bytes[$0] == w[0] && bytes[$0..<$0 + w.count].elementsEqual(w) }
    }
    private func collect(_ root: PDFObject) {
        var seen: Set<ObjectIdentifier> = []
        func walk(_ node: PDFObject) {
            guard seen.insert(ObjectIdentifier(node)).inserted else { return }
            if let kids = node["Kids"]?.items { for kid in kids { walk(kid.target) } } else if node.entries != nil { pages.append(node) }
        }
        walk(root)
    }
    /// What a page leaves out may be in what holds it.
    func inherited(_ key: String, _ page: PDFObject) -> PDFObject? {
        var node: PDFObject? = page, left = 100
        while let n = node, left > 0 { if let found = n[key] { return found }; node = n["Parent"]; left -= 1 }
        return nil
    }

    func object(_ number: Int) -> PDFObject {
        lock.lock(); defer { lock.unlock() }
        if let known = read[number] { return known }
        guard let place = places[number], place < bytes.count, reading.insert(number).inserted else { return empty }
        defer { reading.remove(number) }
        var r = PDFReader(bytes, at: place, file: nil)
        guard case .object = r.next(), case .object = r.next(), case .word("obj") = r.next() else { return empty }
        r = PDFReader(bytes, at: r.at, file: self)
        guard case .object(var found) = r.next() else { return empty }
        if case .dictionary = found.value, case .word("stream") = r.next() {
            var start = r.at
            if start < bytes.count, bytes[start] == 13 { start += 1 }
            if start < bytes.count, bytes[start] == 10 { start += 1 }
            let word = Array("endstream".utf8)
            var end = start + max(0, found["Length"]?.integer ?? 0)
            var check = PDFReader(bytes, at: min(end, bytes.count))
            if end > bytes.count { end = -1 } else if case .word("endstream") = check.next() {} else { end = -1 }
            if end < 0 { end = (start..<max(start, bytes.count - word.count)).first { bytes[$0] == word[0] && bytes[$0..<$0 + word.count].elementsEqual(word) } ?? bytes.count }
            found = PDFObject(.stream(found, Array(bytes[start..<end])))
        }
        if case .link = found.value { found = found.target }
        read[number] = found
        return found
    }
}

enum PDFFilters {
    static func hex(_ data: [UInt8]) -> [UInt8] {
        var out: [UInt8] = [], high: UInt8?
        for c in data { if c == 62 { break }; guard let d = PDFReader.hex(c) else { continue }; if let h = high { out.append(h << 4 | d); high = nil } else { high = d } }
        if let high { out.append(high << 4) }
        return out
    }
    static func ascii85(_ data: [UInt8]) -> [UInt8] {
        var out: [UInt8] = [], group: [UInt32] = []
        func flush(_ group: [UInt32]) {
            let n = (group + Array(repeating: 84, count: 5 - group.count)).reduce(UInt32(0)) { $0 &* 85 &+ $1 }
            for i in 0..<(group.count - 1) { out.append(UInt8(truncatingIfNeeded: n >> UInt32(24 - 8 * i))) }
        }
        for c in data {
            if c == 126 { break }
            if c == 122, group.isEmpty { out += [0, 0, 0, 0]; continue }
            guard (33...117).contains(c) else { continue }
            group.append(UInt32(c - 33))
            if group.count == 5 { flush(group); group = [] }
        }
        if group.count > 1 { flush(group) }
        return out
    }
    static func runs(_ data: [UInt8]) -> [UInt8] {
        var out: [UInt8] = [], i = 0
        while i < data.count, data[i] != 128 {
            let n = Int(data[i])
            if n < 128 { out += data[min(i + 1, data.count)..<min(i + n + 2, data.count)]; i += n + 2 } else { if i + 1 < data.count { out += repeatElement(data[i + 1], count: 257 - n) }; i += 2 }
        }
        return out
    }
    static func lzw(_ data: [UInt8], early: Bool) -> [UInt8] {
        var out: [UInt8] = [], table: [Range<Int>] = [], bits = 0, held = 0, width = 9, last: Range<Int>?
        let first = 258, sooner = early ? 1 : 0
        for byte in data {
            held = held << 8 | Int(byte); bits += 8
            guard bits >= width else { continue }
            let code = held >> (bits - width) & (1 << width - 1)
            bits -= width; held &= 1 << bits - 1
            if code == 257 { break }
            if code == 256 { table = []; width = 9; last = nil; continue }
            let start = out.count
            if code < 256 { out.append(UInt8(code)) } else if code - first < table.count { let r = table[code - first]; for i in r { out.append(out[i]) } } else if let last, code - first == table.count { for i in last { out.append(out[i]) }; out.append(out[start]) } else { break }
            // A new entry is the last one and the first letter of this one, which stand next to each other in the result.
            if let last { table.append(last.lowerBound..<last.upperBound + 1) }
            last = start..<out.count
            let count = first + table.count + sooner + (1)
            width = count > 2048 ? 12 : count > 1024 ? 11 : count > 512 ? 10 : 9
        }
        return out
    }
    /// Undoes what rows were written as: differences from their neighbors.
    static func unpredict(_ data: [UInt8], _ option: PDFObject?) -> [UInt8] {
        guard let option, let kind = option["Predictor"]?.integer, kind > 1 else { return data }
        let colors = max(1, option["Colors"]?.integer ?? 1), depth = max(1, option["BitsPerComponent"]?.integer ?? 8), columns = max(1, option["Columns"]?.integer ?? 1)
        guard colors < 64, depth <= 16, columns < 1 << 24 else { return data }
        let row = (colors * depth * columns + 7) / 8, pixel = max(1, colors * depth / 8)
        var out: [UInt8] = []; out.reserveCapacity(data.count)
        if kind == 2 {
            guard depth == 8 else { return data }
            out = data
            for start in stride(from: 0, to: data.count, by: row) { for i in (start + pixel)..<max(start + pixel, min(start + row, data.count)) { out[i] = out[i] &+ out[i - pixel] } }
            return out
        }
        var before = [UInt8](repeating: 0, count: row), at = 0
        while at < data.count {
            let how = data[at]; at += 1
            var line = Array(data[at..<min(at + row, data.count)]); at += row
            for i in line.indices {
                let a = i >= pixel ? line[i - pixel] : 0, b = before[i], c = i >= pixel ? before[i - pixel] : 0
                switch how {
                case 1: line[i] &+= a
                case 2: line[i] &+= b
                case 3: line[i] &+= UInt8((Int(a) + Int(b)) / 2)
                case 4: let p = Int(a) + Int(b) - Int(c), x = abs(p - Int(a)), y = abs(p - Int(b)), z = abs(p - Int(c)); line[i] &+= x <= y && x <= z ? a : y <= z ? b : c
                default: break
                }
            }
            out += line
            before = line + Array(repeating: 0, count: row - line.count)
        }
        return out
    }
}

// MARK: Documents and pages

extension CGPDFDocument {
    public var catalog: CGPDFDictionaryRef? { _file?.trailer["Root"].map { $0.pointer } }
    public var info: CGPDFDictionaryRef? { _file?.info.map { $0.pointer } }
    public var fileIdentifier: CGPDFArrayRef? { _file?.identifier.map { $0.pointer } }
    public var accessPermissions: CGPDFAccessPermissions {
        guard let _handle else { return [] }
        let bits = sim_pdf_permissions(_handle)
        let all: [(Int, CGPDFAccessPermissions)] = [(3, .allowsLowQualityPrinting), (12, .allowsHighQualityPrinting), (4, .allowsDocumentChanges), (11, .allowsDocumentAssembly), (5, .allowsContentCopying),
                                                    (10, .allowsContentAccessibility), (6, .allowsCommenting), (9, .allowsFormFieldEntry)]
        return all.reduce(into: []) { if bits & 1 << ($1.0 - 1) != 0 { $0.insert($1.1) } }
    }
    /// The chapters: each a dictionary with a title, and those below it
    public var outline: CFDictionary? {
        guard let _handle else { return nil }
        var left = 100_000
        func children(_ parent: UnsafeRawPointer?, _ depth: Int) -> [NSDictionary] {
            var all: [NSDictionary] = [], item = depth < 64 ? sim_pdf_outline_child(_handle, parent) : nil
            while let one = item, left > 0 {
                left -= 1
                let count = sim_pdf_outline_title(_handle, one, nil, 0)
                var units = [UInt16](repeating: 0, count: count + 1), point = [Double.nan, .nan]
                _ = sim_pdf_outline_title(_handle, one, &units, count)
                let entry = NSMutableDictionary()
                entry[kCGPDFOutlineTitle as String] = String(decoding: units.prefix(count).prefix { $0 != 0 }, as: UTF16.self)
                let page = sim_pdf_outline_page(_handle, one, &point)
                if page >= 0 { entry[kCGPDFOutlineDestination as String] = NSNumber(value: page + 1) }
                let below = children(one, depth + 1)
                if !below.isEmpty { entry[kCGPDFOutlineChildren as String] = below as NSArray }
                all.append(entry)
                item = sim_pdf_outline_next(_handle, one)
            }
            return all
        }
        let top = children(nil, 0)
        return top.isEmpty ? nil : [kCGPDFOutlineChildren as String: top as NSArray] as NSDictionary
    }
}
extension CGPDFPage {
    var object: PDFObject? { document?._file.flatMap { $0.pages.indices.contains(pageNumber - 1) ? $0.pages[pageNumber - 1] : nil } }
    public var dictionary: CGPDFDictionaryRef? { object.map { $0.pointer } }
}

// MARK: Objects, arrays, dictionaries, strings, streams

public func CGPDFDocumentGetCatalog(_ document: CGPDFDocument?) -> CGPDFDictionaryRef? { document?.catalog }
public func CGPDFDocumentGetInfo(_ document: CGPDFDocument?) -> CGPDFDictionaryRef? { document?.info }
public func CGPDFDocumentGetID(_ document: CGPDFDocument?) -> CGPDFArrayRef? { document?.fileIdentifier }
public func CGPDFPageGetDictionary(_ page: CGPDFPage?) -> CGPDFDictionaryRef? { page?.dictionary }

public func CGPDFObjectGetType(_ object: CGPDFObjectRef?) -> CGPDFObjectType { object.map { PDFObject.of($0).type } ?? .null }
@discardableResult public func CGPDFObjectGetValue(_ object: CGPDFObjectRef?, _ type: CGPDFObjectType, _ value: UnsafeMutableRawPointer?) -> Bool { object.map { PDFObject.of($0).put(type, value) } ?? false }

private func at(_ array: CGPDFArrayRef, _ index: Int) -> PDFObject? { PDFObject.of(array).items.flatMap { $0.indices.contains(index) ? $0[index].target : nil } }
public func CGPDFArrayGetCount(_ array: CGPDFArrayRef) -> Int { PDFObject.of(array).items?.count ?? 0 }
@discardableResult public func CGPDFArrayGetObject(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFObjectRef?>?) -> Bool {
    guard let found = at(array, index) else { return false }
    value?.pointee = CGPDFObjectRef(found.pointer)
    return true
}
@discardableResult public func CGPDFArrayGetNull(_ array: CGPDFArrayRef, _ index: Int) -> Bool { at(array, index)?.type == .null }
@discardableResult public func CGPDFArrayGetBoolean(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFBoolean>?) -> Bool { at(array, index)?.put(.boolean, value) ?? false }
@discardableResult public func CGPDFArrayGetInteger(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFInteger>?) -> Bool { at(array, index)?.put(.integer, value) ?? false }
@discardableResult public func CGPDFArrayGetNumber(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFReal>?) -> Bool { at(array, index)?.put(.real, value) ?? false }
@discardableResult public func CGPDFArrayGetName(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<UnsafePointer<CChar>?>?) -> Bool { at(array, index)?.put(.name, value) ?? false }
@discardableResult public func CGPDFArrayGetString(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFStringRef?>?) -> Bool { at(array, index)?.put(.string, value) ?? false }
@discardableResult public func CGPDFArrayGetArray(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFArrayRef?>?) -> Bool { at(array, index)?.put(.array, value) ?? false }
@discardableResult public func CGPDFArrayGetDictionary(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFDictionaryRef?>?) -> Bool { at(array, index)?.put(.dictionary, value) ?? false }
@discardableResult public func CGPDFArrayGetStream(_ array: CGPDFArrayRef, _ index: Int, _ value: UnsafeMutablePointer<CGPDFStreamRef?>?) -> Bool { at(array, index)?.put(.stream, value) ?? false }
public typealias CGPDFArrayApplierBlock = (Int, CGPDFObjectRef, UnsafeMutableRawPointer?) -> Bool
public func CGPDFArrayApplyBlock(_ array: CGPDFArrayRef, _ block: CGPDFArrayApplierBlock, _ info: UnsafeMutableRawPointer?) {
    for (i, one) in (PDFObject.of(array).items ?? []).enumerated() where !block(i, CGPDFObjectRef(one.target.pointer), info) { return }
}

private func of(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>) -> PDFObject? { PDFObject.of(dictionary)[String(cString: key)] }
public func CGPDFDictionaryGetCount(_ dictionary: CGPDFDictionaryRef) -> Int { PDFObject.of(dictionary).entries?.count ?? 0 }
@discardableResult public func CGPDFDictionaryGetObject(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<CGPDFObjectRef?>?) -> Bool {
    guard let found = of(dictionary, key) else { return false }
    value?.pointee = CGPDFObjectRef(found.pointer)
    return true
}
@discardableResult public func CGPDFDictionaryGetBoolean(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<CGPDFBoolean>?) -> Bool { of(dictionary, key)?.put(.boolean, value) ?? false }
@discardableResult public func CGPDFDictionaryGetInteger(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<CGPDFInteger>?) -> Bool { of(dictionary, key)?.put(.integer, value) ?? false }
@discardableResult public func CGPDFDictionaryGetNumber(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<CGPDFReal>?) -> Bool { of(dictionary, key)?.put(.real, value) ?? false }
@discardableResult public func CGPDFDictionaryGetName(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<UnsafePointer<CChar>?>?) -> Bool { of(dictionary, key)?.put(.name, value) ?? false }
@discardableResult public func CGPDFDictionaryGetString(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<CGPDFStringRef?>?) -> Bool { of(dictionary, key)?.put(.string, value) ?? false }
@discardableResult public func CGPDFDictionaryGetArray(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<CGPDFArrayRef?>?) -> Bool { of(dictionary, key)?.put(.array, value) ?? false }
@discardableResult public func CGPDFDictionaryGetDictionary(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<CGPDFDictionaryRef?>?) -> Bool { of(dictionary, key)?.put(.dictionary, value) ?? false }
@discardableResult public func CGPDFDictionaryGetStream(_ dictionary: CGPDFDictionaryRef, _ key: UnsafePointer<CChar>, _ value: UnsafeMutablePointer<CGPDFStreamRef?>?) -> Bool { of(dictionary, key)?.put(.stream, value) ?? false }
/// On iOS this is a C function. C doesn't know this CGPDFObjectRef, so here it is one of Swift's; a closure that captures nothing fits both.
public typealias CGPDFDictionaryApplierFunction = (UnsafePointer<CChar>, CGPDFObjectRef, UnsafeMutableRawPointer?) -> Void
public typealias CGPDFDictionaryApplierBlock = (UnsafePointer<CChar>, CGPDFObjectRef, UnsafeMutableRawPointer?) -> Bool
public func CGPDFDictionaryApplyFunction(_ dictionary: CGPDFDictionaryRef, _ function: CGPDFDictionaryApplierFunction, _ info: UnsafeMutableRawPointer?) { CGPDFDictionaryApplyBlock(dictionary, { function($0, $1, $2); return true }, info) }
public func CGPDFDictionaryApplyBlock(_ dictionary: CGPDFDictionaryRef, _ block: CGPDFDictionaryApplierBlock, _ info: UnsafeMutableRawPointer?) {
    for (key, one) in (PDFObject.of(dictionary).entries ?? [:]).sorted(by: { $0.key < $1.key }) where !key.withCString({ block($0, CGPDFObjectRef(one.target.pointer), info) }) { return }
}

public func CGPDFStringGetLength(_ string: CGPDFStringRef) -> Int { if case .string(let all) = PDFObject.of(string).value { all.count - 1 } else { 0 } }
public func CGPDFStringGetBytePtr(_ string: CGPDFStringRef) -> UnsafePointer<UInt8>? { if case .string(let all) = PDFObject.of(string).value { UnsafePointer(all.baseAddress) } else { nil } }
public func CGPDFStringCopyTextString(_ string: CGPDFStringRef) -> CFString? { PDFObject.of(string).text.map { $0 as CFString } }
public func CGPDFStringCopyDate(_ string: CGPDFStringRef) -> CFDate? { PDFObject.of(string).date.map { $0 as NSDate } }

public func CGPDFStreamGetDictionary(_ stream: CGPDFStreamRef) -> CGPDFDictionaryRef? { if case .stream(let d, _) = PDFObject.of(stream).value { d.pointer } else { nil } }
public func CGPDFStreamCopyData(_ stream: CGPDFStreamRef, _ format: UnsafeMutablePointer<CGPDFDataFormat>?) -> CFData? {
    guard let (data, kind) = PDFObject.of(stream).decoded() else { return nil }
    format?.pointee = kind
    return Data(data) as NSData
}

// MARK: The commands of a page

public typealias CGPDFContentStreamRef = OpaquePointer
public typealias CGPDFScannerRef = OpaquePointer
public typealias CGPDFOperatorTableRef = OpaquePointer
public typealias CGPDFOperatorCallback = @convention(c) (CGPDFScannerRef, UnsafeMutableRawPointer?) -> Void

private func made(_ object: AnyObject) -> OpaquePointer { OpaquePointer(Unmanaged.passRetained(object).toOpaque()) }
private func look<T: AnyObject>(_ pointer: OpaquePointer, _: T.Type = T.self) -> T { Unmanaged<T>.fromOpaque(UnsafeRawPointer(pointer)).takeUnretainedValue() }
private func keep<T: AnyObject>(_ pointer: OpaquePointer, _: T.Type) -> OpaquePointer { _ = Unmanaged<T>.fromOpaque(UnsafeRawPointer(pointer)).retain(); return pointer }
private func drop<T: AnyObject>(_ pointer: OpaquePointer, _: T.Type) { Unmanaged<T>.fromOpaque(UnsafeRawPointer(pointer)).release() }

private final class Content {
    let streams: [PDFObject], resources: PDFObject?, parent: Content?, page: CGPDFPage?
    init(_ streams: [PDFObject], _ resources: PDFObject?, _ parent: Content?, _ page: CGPDFPage?) { self.streams = streams; self.resources = resources; self.parent = parent; self.page = page }
    func resource(_ category: String, _ name: String) -> PDFObject? { resources?[category]?[name] ?? parent?.resource(category, name) }
}
public func CGPDFContentStreamCreateWithPage(_ page: CGPDFPage) -> CGPDFContentStreamRef {
    let object = page.object, contents = object?["Contents"]
    let streams = contents.map { $0.items?.map(\.target) ?? [$0] } ?? []
    return made(Content(streams.filter { $0.type == .stream }, object.flatMap { page.document?._file?.inherited("Resources", $0) }, nil, page))
}
public func CGPDFContentStreamCreateWithStream(_ stream: CGPDFStreamRef, _ streamResources: CGPDFDictionaryRef, _ parent: CGPDFContentStreamRef?) -> CGPDFContentStreamRef {
    made(Content([PDFObject.of(stream)], PDFObject.of(streamResources), parent.map { look($0) }, nil))
}
@discardableResult public func CGPDFContentStreamRetain(_ stream: CGPDFContentStreamRef) -> CGPDFContentStreamRef { keep(stream, Content.self) }
public func CGPDFContentStreamRelease(_ stream: CGPDFContentStreamRef) { drop(stream, Content.self) }
public func CGPDFContentStreamGetStreams(_ stream: CGPDFContentStreamRef) -> CFArray? { look(stream, Content.self).streams.map { $0.pointer } as NSArray }
public func CGPDFContentStreamGetResource(_ stream: CGPDFContentStreamRef, _ category: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>) -> CGPDFObjectRef? {
    look(stream, Content.self).resource(String(cString: category), String(cString: name)).map { $0.pointer }
}

private final class Operators { var calls: [String: CGPDFOperatorCallback] = [:] }
public func CGPDFOperatorTableCreate() -> CGPDFOperatorTableRef? { made(Operators()) }
@discardableResult public func CGPDFOperatorTableRetain(_ table: CGPDFOperatorTableRef) -> CGPDFOperatorTableRef { keep(table, Operators.self) }
public func CGPDFOperatorTableRelease(_ table: CGPDFOperatorTableRef) { drop(table, Operators.self) }
public func CGPDFOperatorTableSetCallback(_ table: CGPDFOperatorTableRef, _ name: UnsafePointer<CChar>, _ callback: @escaping CGPDFOperatorCallback) { look(table, Operators.self).calls[String(cString: name)] = callback }

private final class Scanner {
    let content: Content, table: Operators?, info: UnsafeMutableRawPointer?
    var stack: [PDFObject] = [], taken: [PDFObject] = [], stopped = false
    init(_ content: Content, _ table: Operators?, _ info: UnsafeMutableRawPointer?) { self.content = content; self.table = table; self.info = info }

    /// Something of another type stays where it is, so that a caller can try the next type.
    func pop(_ type: CGPDFObjectType?, _ out: UnsafeMutableRawPointer?) -> Bool {
        guard let top = stack.last else { return false }
        if let type { guard top.put(type, out) else { return false } } else { out?.storeBytes(of: top.pointer, as: OpaquePointer?.self) }
        stack.removeLast()
        if type == nil || ![.integer, .real, .boolean].contains(type) { taken.append(top) }  // the caller has its address
        return true
    }
    func scan() -> Bool {
        var data: [UInt8] = [], whole = true
        for stream in content.streams { if let part = stream.decoded() { data += part.data + [10] } else { whole = false } }
        var reader = PDFReader(data)
        while !stopped {
            switch reader.next() {
            case .end: return whole
            case .object(let o): if stack.count < 10_000 { stack.append(o) } else { whole = false }
            case .word("BI"): stack = [picture(&reader)]; call("EI"); stack = []
            case .word(let name): call(name); stack = []
            }
        }
        return whole
    }
    private func call(_ name: String) { table?.calls[name]?(OpaquePointer(Unmanaged.passUnretained(self).toOpaque()), info) }

    private static let long = ["BPC": "BitsPerComponent", "CS": "ColorSpace", "D": "Decode", "DP": "DecodeParms", "F": "Filter", "H": "Height", "IM": "ImageMask", "I": "Interpolate", "W": "Width"]
    /// A picture among the commands: BI, its dictionary, ID, its data, EI
    private func picture(_ reader: inout PDFReader) -> PDFObject {
        var entries: [String: PDFObject] = [:], key: String?
        read: while true {
            switch reader.next() {
            case .object(let o): if let k = key { entries[k] = o; if let l = Self.long[k] { entries[l] = o }; key = nil } else { key = o.name }
            case .word("ID"), .end: break read
            case .word: break
            }
        }
        let b = reader.bytes, start = min(reader.at + 1, b.count)
        // Without a filter the size says how long it is. Otherwise it ends at an EI that is followed by more commands.
        var end = start
        if entries["Filter"] == nil, let w = entries["Width"]?.integer, let h = entries["Height"]?.integer, w > 0, h > 0, w < 1 << 20, h < 1 << 20 {
            let mask: Bool = if case .boolean(true)? = entries["ImageMask"]?.value { true } else { false }
            let space = entries["ColorSpace"]?.name ?? "", colors = ["RGB", "DeviceRGB"].contains(space) ? 3 : ["CMYK", "DeviceCMYK"].contains(space) ? 4 : 1
            end = min(b.count, start + (w * (mask ? 1 : colors * (entries["BitsPerComponent"]?.integer ?? 8)) + 7) / 8 * h)
        }
        func ends(_ i: Int) -> Bool {
            guard b[i] == 69, b[i + 1] == 73, i == start || PDFReader.isBlank(b[i - 1]) || i == end, i + 2 == b.count || PDFReader.isBlank(b[i + 2]) else { return false }
            return b[(i + 2)..<min(i + 12, b.count)].allSatisfy { $0 == 10 || $0 == 13 || $0 == 9 || (32..<127).contains($0) }
        }
        var mark = end
        while mark + 1 < b.count, !ends(mark) { mark += 1 }
        if mark + 1 >= b.count { mark = b.count }
        reader.at = min(mark + 2, b.count)
        let last = end > start ? end : mark > start && mark < b.count ? mark - 1 : mark
        return PDFObject(.stream(PDFObject(.dictionary(entries)), Array(b[start..<max(start, last)])))
    }
}
public func CGPDFScannerCreate(_ stream: CGPDFContentStreamRef, _ table: CGPDFOperatorTableRef?, _ info: UnsafeMutableRawPointer?) -> CGPDFScannerRef { made(Scanner(look(stream), table.map { look($0) }, info)) }
@discardableResult public func CGPDFScannerRetain(_ scanner: CGPDFScannerRef) -> CGPDFScannerRef { keep(scanner, Scanner.self) }
public func CGPDFScannerRelease(_ scanner: CGPDFScannerRef) { drop(scanner, Scanner.self) }
@discardableResult public func CGPDFScannerScan(_ scanner: CGPDFScannerRef) -> Bool { look(scanner, Scanner.self).scan() }
public func CGPDFScannerStop(_ scanner: CGPDFScannerRef) { look(scanner, Scanner.self).stopped = true }
/// Lives as long as the scanner
public func CGPDFScannerGetContentStream(_ scanner: CGPDFScannerRef) -> CGPDFContentStreamRef { OpaquePointer(Unmanaged.passUnretained(look(scanner, Scanner.self).content).toOpaque()) }
@discardableResult public func CGPDFScannerPopObject(_ scanner: CGPDFScannerRef, _ value: UnsafeMutablePointer<CGPDFObjectRef?>?) -> Bool { look(scanner, Scanner.self).pop(nil, value) }
@discardableResult public func CGPDFScannerPopBoolean(_ scanner: CGPDFScannerRef, _ value: UnsafeMutablePointer<CGPDFBoolean>?) -> Bool { look(scanner, Scanner.self).pop(.boolean, value) }
@discardableResult public func CGPDFScannerPopInteger(_ scanner: CGPDFScannerRef, _ value: UnsafeMutablePointer<CGPDFInteger>?) -> Bool { look(scanner, Scanner.self).pop(.integer, value) }
@discardableResult public func CGPDFScannerPopNumber(_ scanner: CGPDFScannerRef, _ value: UnsafeMutablePointer<CGPDFReal>?) -> Bool { look(scanner, Scanner.self).pop(.real, value) }
@discardableResult public func CGPDFScannerPopName(_ scanner: CGPDFScannerRef, _ value: UnsafeMutablePointer<UnsafePointer<CChar>?>?) -> Bool { look(scanner, Scanner.self).pop(.name, value) }
@discardableResult public func CGPDFScannerPopString(_ scanner: CGPDFScannerRef, _ value: UnsafeMutablePointer<CGPDFStringRef?>?) -> Bool { look(scanner, Scanner.self).pop(.string, value) }
@discardableResult public func CGPDFScannerPopArray(_ scanner: CGPDFScannerRef, _ value: UnsafeMutablePointer<CGPDFArrayRef?>?) -> Bool { look(scanner, Scanner.self).pop(.array, value) }
@discardableResult public func CGPDFScannerPopDictionary(_ scanner: CGPDFScannerRef, _ value: UnsafeMutablePointer<CGPDFDictionaryRef?>?) -> Bool { look(scanner, Scanner.self).pop(.dictionary, value) }
@discardableResult public func CGPDFScannerPopStream(_ scanner: CGPDFScannerRef, _ value: UnsafeMutablePointer<CGPDFStreamRef?>?) -> Bool { look(scanner, Scanner.self).pop(.stream, value) }
