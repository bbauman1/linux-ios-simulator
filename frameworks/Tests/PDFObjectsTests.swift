import CoreGraphics
import Foundation

/// A catalog with all kinds of objects, two chapters, one inside the other, and three packed streams
let sample: Data = {
    let rows = Data(base64Encoded: "eNpjYmBgYGRnYOJjYBZlYJFhYFVmYNNiYDdk4LBg4LRnYOJyY8CDRqVHpYeNND86YoQjJiDmQkejoTYqPTyl+XEgJgjFhSUzgBATZs4YDdRR6aEsjS8b8GPRipINsFcZo4FKf2kAq4QZAA==")!  // packed with "up" rows of 30 bytes
    let fixed = Data(base64Encoded: "eAEzVDAAwqJ0MGUKRkWpCmkKhqPio+Kj4oNeHADs9cqp")!
    var out = Data("%PDF-1.7\n".utf8), number = 0
    func object(_ text: String, _ stream: Data? = nil) {
        number += 1; out += Data("\(number) 0 obj\n\(text)\n".utf8)
        if let stream { out += Data("stream\n".utf8) + stream + Data("\nendstream\n".utf8) }
        out += Data("endobj\n".utf8)
    }
    object("<< /Type /Catalog /Pages 2 0 R /Outlines 6 0 R /ViewerPreferences << /Direction /R2L >> /Kinds [true 7 -1.5 /A#20b (a\\(\\)\\101) null [1 2] << /K 1 >> 9 0 R] /Rows 9 0 R /Hex 10 0 R /Gone 99 0 R >>")
    object("<< /Type /Pages /Kids [3 0 R 4 0 R] /Count 2 /MediaBox [0 0 200 100] >>")
    object("<< /Type /Page /Parent 2 0 R /Contents 11 0 R /Mark 1 >>")
    object("<< /Type /Page /Parent 2 0 R /Mark 2 >>")
    object("<< /Title (Ein Buch) /Author <FEFF00C400D6> /CreationDate (D:20200229133015+01'30') /ModDate (D:2021) >>")
    object("<< /Type /Outlines /First 7 0 R /Last 7 0 R /Count 1 >>")
    object("<< /Title (One) /Parent 6 0 R /First 8 0 R /Last 8 0 R /Count 1 /Dest [3 0 R /Fit] >>")
    object("<< /Title (Two) /Parent 7 0 R /Dest [4 0 R /Fit] >>")
    object("<< /Length \(rows.count) /Filter /FlateDecode /DecodeParms << /Predictor 12 /Columns 30 >> >>", rows)
    object("<< /Length 21 /Filter [/ASCIIHexDecode /RunLengthDecode] >>", Data("01 41 42 FE 43 80 >  ".utf8))
    object("<< /Length \(fixed.count) /Filter /FlateDecode >>", fixed)
    return out + Data("trailer << /Root 1 0 R /Info 5 0 R /Size 12 /ID [<00FF10> <2029>] >>\n%%EOF\n".utf8)
}()

@main struct Main {
    static func main() throws {
        let document = CGPDFDocument(CGDataProvider(data: sample as CFData)!)!, catalog = document.catalog!
        var text: CGPDFStringRef?, name: UnsafePointer<CChar>?, dictionary: CGPDFDictionaryRef?, array: CGPDFArrayRef?, object: CGPDFObjectRef?, stream: CGPDFStreamRef?, whole = 0, real: CGPDFReal = 0, yes: CGPDFBoolean = 0
        func bytes(_ s: CGPDFStringRef?) -> [UInt8] { Array(UnsafeBufferPointer(start: CGPDFStringGetBytePtr(s!), count: CGPDFStringGetLength(s!))) }
        check(CGPDFDictionaryGetName(catalog, "Type", &name), "Type"); same(String(cString: name!), "Catalog")
        check(CGPDFDictionaryGetDictionary(catalog, "ViewerPreferences", &dictionary) && CGPDFDictionaryGetObject(dictionary!, "Direction", &object), "inside"); name = nil
        check(CGPDFObjectGetValue(object!, .name, &name), "a name's value"); same(String(cString: name!), "R2L")
        check(!CGPDFDictionaryGetObject(catalog, "Gone", &object) && !CGPDFDictionaryGetString(catalog, "Type", &text) && !CGPDFDictionaryGetObject(catalog, "No", nil), "not there, or another kind")

        check(CGPDFDictionaryGetArray(catalog, "Kinds", &array), "array"); let kinds = array!
        same(CGPDFArrayGetCount(kinds), 9); var types: [CGPDFObjectType] = []
        for i in 0..<9 { CGPDFArrayGetObject(kinds, i, &object); types.append(CGPDFObjectGetType(object!)) }
        same(types, [.boolean, .integer, .real, .name, .string, .null, .array, .dictionary, .stream])
        check(CGPDFArrayGetBoolean(kinds, 0, &yes) && yes == 1 && CGPDFArrayGetInteger(kinds, 1, &whole) && whole == 7 && CGPDFArrayGetNumber(kinds, 1, &real) && real == 7, "numbers")
        check(CGPDFArrayGetNumber(kinds, 2, &real) && real == -1.5 && !CGPDFArrayGetInteger(kinds, 2, &whole), "real"); check(CGPDFArrayGetNull(kinds, 5) && !CGPDFArrayGetNull(kinds, 9), "null")
        check(CGPDFArrayGetName(kinds, 3, &name) && String(cString: name!) == "A b", "name with a space"); check(CGPDFArrayGetString(kinds, 4, &text) && bytes(text) == Array("a()A".utf8), "string")
        var keys: Set<String> = []; CGPDFDictionaryApplyBlock(catalog, { key, _, _ in keys.insert(String(cString: key)); return true }, nil); check(keys.isSuperset(of: ["Type", "Kinds", "Rows", "Pages"]), "keys")
        var count = 0; CGPDFDictionaryApplyFunction(catalog, { _, _, info in info!.assumingMemoryBound(to: Int.self).pointee += 1 }, &count); same(count, CGPDFDictionaryGetCount(catalog))

        func data(_ key: String) -> Data? { var f = CGPDFDataFormat.JPEG2000; guard CGPDFDictionaryGetStream(catalog, key, &stream), let d = CGPDFStreamCopyData(stream!, &f), f == .raw else { return nil }; return d as Data }
        var rows = Data(); for i in 0..<900 { rows.append(UInt8(i % 251)); rows.append(UInt8(i * 7 % 256)); rows.append(UInt8(i / 256)) }
        same(data("Rows"), rows, "packed rows"); same(data("Hex"), Data("ABCCC".utf8), "two filters")
        check(CGPDFDictionaryGetInteger(CGPDFStreamGetDictionary(stream!)!, "Length", &whole), "a stream's dictionary")

        let info = document.info!
        func words(_ key: String) -> String? { CGPDFDictionaryGetString(info, key, &text) ? CGPDFStringCopyTextString(text!) as String? : nil }
        func date(_ key: String) -> Double? { CGPDFDictionaryGetString(info, key, &text) ? CGPDFStringCopyDate(text!)?.timeIntervalSince1970 : nil }
        same(words("Title"), "Ein Buch"); same(words("Author"), "ÄÖ"); same(date("CreationDate"), 1_582_977_615, "date"); same(date("ModDate"), 1_609_459_200, "only a year")
        same(CGPDFArrayGetCount(document.fileIdentifier!), 2); check(CGPDFArrayGetString(document.fileIdentifier!, 0, &text), "identifier"); same(bytes(text), [0, 255, 16]); CGPDFArrayGetString(document.fileIdentifier!, 1, &text); same(bytes(text), [0x20, 0x29])

        for number in 1...2 { check(CGPDFDictionaryGetInteger(document.page(at: number)!.dictionary!, "Mark", &whole), "page"); same(whole, number) }
        check(CGPDFDictionaryGetStream(document.page(at: 1)!.dictionary!, "Contents", &stream), "contents"); var format = CGPDFDataFormat.raw
        check((CGPDFStreamCopyData(stream!, &format)! as Data).starts(with: Data("1 0 0 rg 0 0 50 50 re f ".utf8)), "what a page draws")

        let outline = document.outline as? [String: Any], first = (outline?[kCGPDFOutlineChildren as String] as? [[String: Any]])?.first, second = (first?[kCGPDFOutlineChildren as String] as? [[String: Any]])?.first
        same(first?[kCGPDFOutlineTitle as String] as? String, "One"); same(first?[kCGPDFOutlineDestination as String] as? Int, 1); same(second?[kCGPDFOutlineTitle as String] as? String, "Two"); same(second?[kCGPDFOutlineDestination as String] as? Int, 2)
        check(second?[kCGPDFOutlineChildren as String] == nil, "nothing inside"); check(document.accessPermissions.contains([.allowsContentCopying, .allowsHighQualityPrinting]), "permissions")

        // From the app's own functions
        final class Source { var at = 0, released = 0, rest = sample }
        let source = Source(), me = Unmanaged.passUnretained(source).toOpaque()
        var steps = CGDataProviderSequentialCallbacks(version: 0, getBytes: { me, to, count in
            let s = Unmanaged<Source>.fromOpaque(me!).takeUnretainedValue(), n = min(count, 100, s.rest.count - s.at)
            s.rest.copyBytes(to: to.assumingMemoryBound(to: UInt8.self), from: s.at..<(s.at + n)); s.at += n; return n
        }, skipForward: { _, _ in 0 }, rewind: { Unmanaged<Source>.fromOpaque($0!).takeUnretainedValue().at = 0 }, releaseInfo: { Unmanaged<Source>.fromOpaque($0!).takeUnretainedValue().released += 1 })
        same(CGPDFDocument(CGDataProvider(sequentialInfo: me, callbacks: &steps)!)?.numberOfPages, 2, "piece by piece"); same(source.released, 1)
        var direct = CGDataProviderDirectCallbacks(version: 0, getBytePointer: nil, releaseBytePointer: nil, getBytesAtPosition: { me, to, at, count in
            let s = Unmanaged<Source>.fromOpaque(me!).takeUnretainedValue(), n = min(count, 333)
            s.rest.copyBytes(to: to.assumingMemoryBound(to: UInt8.self), from: Int(at)..<(Int(at) + n)); return n
        }, releaseInfo: nil)
        same(CGDataProvider(directInfo: me, size: off_t(sample.count), callbacks: &direct)?.data as Data?, sample, "from any place")
        finish("PDF objects")
    }
}
