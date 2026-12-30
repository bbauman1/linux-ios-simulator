import Foundation

/// What a picture says about itself: the dictionaries of its properties ("{Exif}", "{GPS}" ...) and its XMP tags.
struct Facts {
    var groups: [String: [String: Any]] = [:]
    var tags: [CGImageMetadataTag] = []
    var isEmpty: Bool { groups.values.allSatisfy(\.isEmpty) && tags.isEmpty }
}

/// The block of tags that cameras write, a small TIFF file: read into the dictionaries of a picture's properties, and written from them.
enum Exif {
    enum Kind { case text, byte, short, long, fraction, signedFraction, raw, version, angle, time, comment }
    static let tiff: [Int: (String, Kind)] = [
        0x103: ("Compression", .short), 0x106: ("PhotometricInterpretation", .short), 0x10d: ("DocumentName", .text), 0x10e: ("ImageDescription", .text), 0x10f: ("Make", .text), 0x110: ("Model", .text),
        0x112: ("Orientation", .short), 0x11a: ("XResolution", .fraction), 0x11b: ("YResolution", .fraction), 0x11e: ("XPosition", .fraction), 0x11f: ("YPosition", .fraction), 0x128: ("ResolutionUnit", .short),
        0x131: ("Software", .text), 0x132: ("DateTime", .text), 0x13b: ("Artist", .text), 0x13c: ("HostComputer", .text), 0x13e: ("WhitePoint", .fraction), 0x13f: ("PrimaryChromaticities", .fraction),
        0x142: ("TileWidth", .long), 0x143: ("TileLength", .long), 0x8298: ("Copyright", .text)]
    static let exif: [Int: (String, Kind)] = [
        0x829a: ("ExposureTime", .fraction), 0x829d: ("FNumber", .fraction), 0x8822: ("ExposureProgram", .short), 0x8824: ("SpectralSensitivity", .text), 0x8827: ("ISOSpeedRatings", .short), 0x8828: ("OECF", .raw),
        0x8830: ("SensitivityType", .short), 0x8831: ("StandardOutputSensitivity", .long), 0x8832: ("RecommendedExposureIndex", .long), 0x8833: ("ISOSpeed", .long), 0x8834: ("ISOSpeedLatitudeyyy", .long),
        0x8835: ("ISOSpeedLatitudezzz", .long), 0x9000: ("ExifVersion", .version), 0x9003: ("DateTimeOriginal", .text), 0x9004: ("DateTimeDigitized", .text), 0x9010: ("OffsetTime", .text),
        0x9011: ("OffsetTimeOriginal", .text), 0x9012: ("OffsetTimeDigitized", .text), 0x9101: ("ComponentsConfiguration", .raw), 0x9102: ("CompressedBitsPerPixel", .fraction),
        0x9201: ("ShutterSpeedValue", .signedFraction), 0x9202: ("ApertureValue", .fraction), 0x9203: ("BrightnessValue", .signedFraction), 0x9204: ("ExposureBiasValue", .signedFraction),
        0x9205: ("MaxApertureValue", .fraction), 0x9206: ("SubjectDistance", .fraction), 0x9207: ("MeteringMode", .short), 0x9208: ("LightSource", .short), 0x9209: ("Flash", .short), 0x920a: ("FocalLength", .fraction),
        0x9214: ("SubjectArea", .short), 0x9286: ("UserComment", .comment), 0x9290: ("SubsecTime", .text), 0x9291: ("SubsecTimeOriginal", .text), 0x9292: ("SubsecTimeDigitized", .text),
        0xa000: ("FlashPixVersion", .version), 0xa001: ("ColorSpace", .short), 0xa002: ("PixelXDimension", .long), 0xa003: ("PixelYDimension", .long), 0xa004: ("RelatedSoundFile", .text),
        0xa20b: ("FlashEnergy", .fraction), 0xa20c: ("SpatialFrequencyResponse", .raw), 0xa20e: ("FocalPlaneXResolution", .fraction), 0xa20f: ("FocalPlaneYResolution", .fraction),
        0xa210: ("FocalPlaneResolutionUnit", .short), 0xa214: ("SubjectLocation", .short), 0xa215: ("ExposureIndex", .fraction), 0xa217: ("SensingMethod", .short), 0xa300: ("FileSource", .raw), 0xa301: ("SceneType", .raw),
        0xa302: ("CFAPattern", .raw), 0xa401: ("CustomRendered", .short), 0xa402: ("ExposureMode", .short), 0xa403: ("WhiteBalance", .short), 0xa404: ("DigitalZoomRatio", .fraction),
        0xa405: ("FocalLenIn35mmFilm", .short), 0xa406: ("SceneCaptureType", .short), 0xa407: ("GainControl", .short), 0xa408: ("Contrast", .short), 0xa409: ("Saturation", .short), 0xa40a: ("Sharpness", .short),
        0xa40b: ("DeviceSettingDescription", .raw), 0xa40c: ("SubjectDistRange", .short), 0xa420: ("ImageUniqueID", .text), 0xa430: ("CameraOwnerName", .text), 0xa431: ("BodySerialNumber", .text),
        0xa432: ("LensSpecification", .fraction), 0xa433: ("LensMake", .text), 0xa434: ("LensModel", .text), 0xa435: ("LensSerialNumber", .text), 0xa460: ("CompositeImage", .short),
        0xa461: ("SourceImageNumberOfCompositeImage", .short), 0xa462: ("SourceExposureTimesOfCompositeImage", .raw), 0xa500: ("Gamma", .fraction)]
    static let gps: [Int: (String, Kind)] = [
        0: ("GPSVersion", .byte), 1: ("LatitudeRef", .text), 2: ("Latitude", .angle), 3: ("LongitudeRef", .text), 4: ("Longitude", .angle), 5: ("AltitudeRef", .byte), 6: ("Altitude", .fraction), 7: ("TimeStamp", .time),
        8: ("Satellites", .text), 9: ("Status", .text), 10: ("MeasureMode", .text), 11: ("DOP", .fraction), 12: ("SpeedRef", .text), 13: ("Speed", .fraction), 14: ("TrackRef", .text), 15: ("Track", .fraction),
        16: ("ImgDirectionRef", .text), 17: ("ImgDirection", .fraction), 18: ("MapDatum", .text), 19: ("DestLatitudeRef", .text), 20: ("DestLatitude", .angle), 21: ("DestLongitudeRef", .text),
        22: ("DestLongitude", .angle), 23: ("DestBearingRef", .text), 24: ("DestBearing", .fraction), 25: ("DestDistanceRef", .text), 26: ("DestDistance", .fraction), 27: ("ProcessingMethod", .comment),
        28: ("AreaInformation", .comment), 29: ("DateStamp", .text), 30: ("Differential", .short), 31: ("HPositioningError", .fraction)]
    /// Lists even when they hold one number.
    private static let lists: Set<String> = ["ISOSpeedRatings", "SubjectArea", "SubjectLocation", "LensSpecification", "WhitePoint", "PrimaryChromaticities", "ComponentsConfiguration", "GPSVersion", "CFAPattern", "OECF", "SpatialFrequencyResponse", "SourceImageNumberOfCompositeImage", "SourceExposureTimesOfCompositeImage", "DeviceSettingDescription"]

    static func read(_ b: [UInt8]) -> [String: [String: Any]] {
        guard b.count >= 8, b[0] == b[1], b[0] == 0x49 || b[0] == 0x4d else { return [:] }
        let little = b[0] == 0x49
        func number(_ at: Int, _ count: Int) -> Int? {
            guard at >= 0, at <= b.count - count else { return nil }
            var out = 0
            for i in 0..<count { out = out << 8 | Int(b[at + (little ? count - 1 - i : i)]) }
            return out
        }
        func directory(_ at: Int, _ names: [Int: (String, Kind)]) -> (values: [String: Any], inner: [Int: Int]) {
            var values: [String: Any] = [:], inner: [Int: Int] = [:]
            guard let count = number(at, 2) else { return ([:], [:]) }
            for i in 0..<count {
                let entry = at + 2 + i * 12
                guard let tag = number(entry, 2), let type = number(entry + 2, 2), let amount = number(entry + 4, 4), let inline = number(entry + 8, 4) else { break }
                if tag == 0x8769 || tag == 0x8825 { inner[tag] = inline; continue }
                let widths = [0, 1, 1, 2, 4, 8, 1, 1, 2, 4, 8, 4, 8]
                guard let (name, kind) = names[tag], type > 0, type < widths.count, amount > 0, amount <= b.count else { continue }
                let width = widths[type], start = width * amount <= 4 ? entry + 8 : inline
                guard start >= 0, start <= b.count - width * amount else { continue }
                let bytes = Array(b[start..<(start + width * amount)])
                if kind == .version { values[name] = version(bytes); continue }
                if kind == .comment { values[name] = comment(bytes, little); continue }
                if type == 2 {
                    let words = String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self).trimmingCharacters(in: .whitespaces)
                    if !words.isEmpty { values[name] = words }
                    continue
                }
                let numbers: [Double] = (0..<amount).compactMap { i in
                    let at = start + i * width
                    func signed(_ at: Int) -> Double { Double(Int32(truncatingIfNeeded: number(at, 4)!)) }
                    switch type {
                    case 5: let below = Double(number(at + 4, 4)!); return below == 0 ? nil : Double(number(at, 4)!) / below
                    case 10: let below = signed(at + 4); return below == 0 ? nil : signed(at) / below
                    case 6: return Double(Int8(truncatingIfNeeded: number(at, 1)!))
                    case 8: return Double(Int16(truncatingIfNeeded: number(at, 2)!))
                    case 9: return signed(at)
                    case 11: return Double(Float(bitPattern: UInt32(number(at, 4)!)))
                    case 12: return Double(bitPattern: UInt64(number(at, little ? 4 : 4)!) << (little ? 0 : 32) | UInt64(number(at + 4, 4)!) << (little ? 32 : 0))
                    default: return Double(number(at, width)!)
                    }
                }
                guard let first = numbers.first else { continue }
                func plain(_ value: Double) -> Any { [5, 10, 11, 12].contains(type) ? value : Int(value) }
                switch kind {
                case .angle: values[name] = first + (numbers.count > 1 ? numbers[1] / 60 : 0) + (numbers.count > 2 ? numbers[2] / 3600 : 0)
                case .time:
                    guard numbers.count == 3 else { continue }
                    let whole = numbers[2] == numbers[2].rounded()
                    values[name] = String(format: whole ? "%02d:%02d:%02.0f" : "%02d:%02d:%05.2f", Int(numbers[0]), Int(numbers[1]), numbers[2])
                default: values[name] = numbers.count > 1 || lists.contains(name) ? numbers.map(plain) as NSArray : plain(first)
                }
            }
            return (values, inner)
        }
        guard let start = number(4, 4) else { return [:] }
        let (tiff, inner) = directory(start, tiff)
        var out: [String: [String: Any]] = ["{TIFF}": tiff]
        if let at = inner[0x8769] { out["{Exif}"] = directory(at, exif).values }
        if let at = inner[0x8825] { out["{GPS}"] = directory(at, gps).values }
        return out.filter { !$0.value.isEmpty }
    }
    /// "0231" is version 2.3.1, and "0100" is 1.0.
    private static func version(_ b: [UInt8]) -> NSArray {
        let digits = b.filter { (48...57).contains($0) }.map { Int($0) - 48 }
        guard digits.count == 4 else { return digits as NSArray }
        var out: [Int] = [digits[0] * 10 + digits[1], digits[2]]
        if digits[3] != 0 { out.append(digits[3]) }
        return out as NSArray
    }
    private static func comment(_ b: [UInt8], _ little: Bool) -> String? {
        guard b.count > 8 else { return nil }
        let body = b[8...]
        let words = b.starts(with: Array("UNICODE".utf8)) ? String(data: Data(body), encoding: little ? .utf16LittleEndian : .utf16BigEndian) : String(decoding: body.prefix { $0 != 0 }, as: UTF8.self)
        let clean = words?.trimmingCharacters(in: CharacterSet(charactersIn: "\0 ")) ?? ""
        return clean.isEmpty ? nil : clean
    }

    // MARK: Writing

    static func double(_ value: Any?) -> Double? {
        if let number = value as? NSNumber { return number.doubleValue }
        switch value {
        case let v as Double: return v
        case let v as Int: return Double(v)
        case let v as UInt32: return Double(v)
        case let v as Float: return Double(v)
        case let v as CGFloat: return Double(v)
        case let v as String: return Double(v)
        default: return nil
        }
    }
    /// The fraction with the smallest numbers that is as good as `value`.
    static func fraction(_ value: Double) -> (Int, Int) {
        guard value.isFinite, abs(value) < 4_000_000_000 else { return (0, 1) }
        var x = abs(value), (h0, h1) = (0.0, 1.0), (k0, k1) = (1.0, 0.0)
        for _ in 0..<24 {
            let whole = x.rounded(.down), h2 = whole * h1 + h0, k2 = whole * k1 + k0
            if h2 > 2_147_483_647 || k2 > 10_000_000 { break }
            (h0, h1, k0, k1) = (h1, h2, k1, k2)
            if abs(h1 / k1 - abs(value)) <= abs(value) * 1e-10 || x == whole { break }
            x = 1 / (x - whole)
        }
        return (value < 0 ? -Int(h1) : Int(h1), max(Int(k1), 1))
    }
    static func write(_ groups: [String: [String: Any]]) -> [UInt8]? {
        // Big-endian, like the files of iPhones.
        func big(_ value: Int, _ count: Int) -> [UInt8] { (0..<count).map { UInt8(truncatingIfNeeded: value >> (8 * (count - 1 - $0))) } }
        typealias Entry = (tag: Int, type: Int, count: Int, bytes: [UInt8])
        func entry(_ tag: Int, _ kind: Kind, _ value: Any) -> Entry? {
            func fractions(_ values: [Double], _ type: Int = 5) -> Entry { (tag, type, values.count, values.flatMap { v -> [UInt8] in let (a, b) = fraction(v); return big(a, 4) + big(b, 4) }) }
            let numbers = (value as? NSArray)?.compactMap(double) ?? (value as? [Any])?.compactMap(double) ?? double(value).map { [$0] } ?? []
            switch kind {
            case .text:
                let words = Array(((value as? String) ?? (value as? NSNumber)?.stringValue ?? "").utf8) + [0]
                return words.count > 1 ? (tag, 2, words.count, words) : nil
            case .comment:
                guard let words = value as? String, !words.isEmpty else { return nil }
                let isPlain = words.utf8.allSatisfy { $0 < 128 }
                let bytes = isPlain ? Array("ASCII\0\0\0".utf8) + Array(words.utf8) : Array("UNICODE\0".utf8) + words.utf16.flatMap { big(Int($0), 2) }
                return (tag, 7, bytes.count, bytes)
            case .version:
                let parts: [Int] = value is String ? (value as! String).split(separator: ".").compactMap { Int($0) } : numbers.map { Int($0) }
                guard !parts.isEmpty else { return nil }
                let digits = parts.count == 4 ? parts : [parts[0] / 10, parts[0] % 10, parts.count > 1 ? parts[1] : 0, parts.count > 2 ? parts[2] : 0]
                return (tag, 7, 4, digits.map { UInt8(48 + max(0, min($0, 9))) })
            case .angle:
                guard let v = numbers.first.map(abs) else { return nil }
                // Hundredths of a second are about 30 cm.
                let hundredths = (v * 360_000).rounded(), minutes = (hundredths / 6000).rounded(.down)
                return (tag, 5, 3, [Int(minutes) / 60, 1, Int(minutes) % 60, 1, Int(hundredths - minutes * 6000), 100].flatMap { big($0, 4) })
            case .time:
                let parts = (value as? String)?.split(separator: ":").compactMap { Double($0) } ?? numbers
                return parts.count == 3 ? fractions(parts) : nil
            case .fraction: return numbers.isEmpty ? nil : fractions(numbers.map { max($0, 0) })
            case .signedFraction: return numbers.isEmpty ? nil : fractions(numbers, 10)
            case .raw, .byte:
                let bytes = (value as? Data).map(Array.init) ?? numbers.map { UInt8(max(0, min($0, 255))) }
                return bytes.isEmpty ? nil : (tag, kind == .raw ? 7 : 1, bytes.count, bytes)
            case .short, .long:
                let width = kind == .short ? 2 : 4
                return numbers.isEmpty ? nil : (tag, kind == .short ? 3 : 4, numbers.count, numbers.flatMap { big(Int(max(0, min($0, kind == .short ? 65_535 : 4_294_967_295))), width) })
            }
        }
        func entries(_ group: String, _ names: [Int: (String, Kind)]) -> [Entry] {
            let values = groups[group] ?? [:]
            return names.compactMap { tag, what in values[what.0].flatMap { entry(tag, what.1, $0) } }
        }
        func size(_ entries: [Entry]) -> Int { 6 + entries.count * 12 + entries.reduce(0) { $0 + ($1.bytes.count > 4 ? ($1.bytes.count + 1) & ~1 : 0) } }
        func directory(_ entries: [Entry], at start: Int) -> [UInt8] {
            var out = big(entries.count, 2), rest: [UInt8] = []
            for e in entries.sorted(by: { $0.tag < $1.tag }) {
                out += big(e.tag, 2) + big(e.type, 2) + big(e.count, 4)
                if e.bytes.count <= 4 { out += e.bytes + [UInt8](repeating: 0, count: 4 - e.bytes.count); continue }
                out += big(start + 6 + entries.count * 12 + rest.count, 4)
                rest += e.bytes + (e.bytes.count % 2 == 1 ? [0] : [])
            }
            return out + big(0, 4) + rest
        }
        var first = entries("{TIFF}", tiff)
        let second = entries("{Exif}", exif), third = entries("{GPS}", gps)
        guard !(first.isEmpty && second.isEmpty && third.isEmpty) else { return nil }
        if !second.isEmpty { first.append((0x8769, 4, 1, big(0, 4))) }
        if !third.isEmpty { first.append((0x8825, 4, 1, big(0, 4))) }
        let place = 8 + size(first), next = place + (second.isEmpty ? 0 : size(second))
        for i in first.indices { if first[i].tag == 0x8769 { first[i].bytes = big(place, 4) } else if first[i].tag == 0x8825 { first[i].bytes = big(next, 4) } }
        return [0x4d, 0x4d, 0, 42] + big(8, 4) + directory(first, at: 8) + (second.isEmpty ? [] : directory(second, at: place)) + (third.isEmpty ? [] : directory(third, at: next))
    }
}

/// Where the facts sit in a JPEG, PNG or WebP file.
enum Container {
    private static let exifMark = Array("Exif\0\0".utf8), xmpMark = Array("http://ns.adobe.com/xap/1.0/\0".utf8), pressMark = Array("Photoshop 3.0\0".utf8), pngXMP = Array("XML:com.adobe.xmp\0".utf8)

    /// The parts of a JPEG before its picture data: marker, where the part begins and ends, and its contents.
    private static func segments(_ b: [UInt8]) -> [(marker: UInt8, range: Range<Int>)] {
        var out: [(UInt8, Range<Int>)] = [], at = 2
        while at + 4 <= b.count, b[at] == 0xff {
            if b[at + 1] == 0xff { at += 1; continue }
            if b[at + 1] == 0xda || b[at + 1] == 0xd9 { break }
            let end = at + 2 + (Int(b[at + 2]) << 8 | Int(b[at + 3]))
            guard end <= b.count, end >= at + 4 else { break }
            out.append((b[at + 1], at..<end)); at = end
        }
        return out
    }
    private static func chunks(_ b: [UInt8]) -> [(type: String, range: Range<Int>, body: ArraySlice<UInt8>)] {
        var out: [(String, Range<Int>, ArraySlice<UInt8>)] = [], at = 8
        while at + 12 <= b.count {
            let size = Int(b[at]) << 24 | Int(b[at + 1]) << 16 | Int(b[at + 2]) << 8 | Int(b[at + 3])
            guard size <= b.count - at - 12 else { break }
            out.append((String(decoding: b[(at + 4)..<(at + 8)], as: UTF8.self), at..<(at + 12 + size), b[(at + 8)..<(at + 8 + size)])); at += 12 + size
        }
        return out
    }
    static func isJPEG(_ b: [UInt8]) -> Bool { b.starts(with: [0xff, 0xd8]) }
    static func isPNG(_ b: [UInt8]) -> Bool { b.starts(with: [0x89, 0x50, 0x4e, 0x47]) }

    static func read(_ b: [UInt8]) -> Facts {
        var out = Facts(), block: [UInt8] = [], packet: [UInt8] = []
        func big(_ s: ArraySlice<UInt8>) -> Int { s.reduce(0) { $0 << 8 | Int($1) } }
        if isJPEG(b) {
            for (marker, range) in segments(b) {
                let body = b[(range.lowerBound + 4)..<range.upperBound]
                if marker == 0xe1, body.starts(with: exifMark), block.isEmpty { block = Array(body.dropFirst(6)) }
                if marker == 0xe1, body.starts(with: xmpMark), packet.isEmpty { packet = Array(body.dropFirst(xmpMark.count)) }
                if marker == 0xed, body.starts(with: pressMark) { out.groups["{IPTC}"] = press(Array(body.dropFirst(pressMark.count))) }
                if marker == 0xe0, body.starts(with: Array("JFIF\0".utf8)), body.count >= 12 {
                    let at = body.startIndex
                    out.groups["{JFIF}"] = ["JFIFVersion": [Int(body[at + 5]), Int(body[at + 6]) >> 4, Int(body[at + 6]) & 15] as NSArray, "DensityUnit": Int(body[at + 7]), "XDensity": big(body[(at + 8)..<(at + 10)]), "YDensity": big(body[(at + 10)..<(at + 12)])]
                }
            }
        } else if isPNG(b) {
            var png: [String: Any] = [:]
            let names = ["Creation Time": "CreationTime", "Modification Time": "ModificationTime"]
            for (type, _, body) in chunks(b) {
                switch type {
                case "IHDR" where body.count == 13: png["InterlaceType"] = Int(body.last!)
                case "eXIf": block = Array(body)
                case "pHYs" where body.count == 9 && body.last == 1: png["XPixelsPerMeter"] = big(body.prefix(4)); png["YPixelsPerMeter"] = big(body.dropFirst(4).prefix(4))
                case "gAMA" where body.count == 4: png["Gamma"] = Double(big(body)) / 100_000
                case "sRGB" where body.count == 1: png["sRGBIntent"] = Int(body.first!)
                case "cHRM" where body.count == 32: png["Chromaticities"] = (0..<8).map { Double(big(body.dropFirst($0 * 4).prefix(4))) / 100_000 } as NSArray
                case "tEXt":
                    let key = String(decoding: body.prefix { $0 != 0 }, as: UTF8.self), words = body.drop { $0 != 0 }.dropFirst()
                    png[names[key] ?? key] = String(data: Data(words), encoding: .isoLatin1)
                case "iTXt":
                    // Name, whether it is compressed, how, language, translated name, words.
                    let key = body.prefix { $0 != 0 }; var rest = body.dropFirst(key.count + 1)
                    guard rest.first == 0, rest.count > 2 else { continue }
                    rest = rest.dropFirst(2).drop { $0 != 0 }.dropFirst().drop { $0 != 0 }.dropFirst()
                    let name = String(decoding: key, as: UTF8.self)
                    if name == "XML:com.adobe.xmp" { packet = Array(rest) } else { png[names[name] ?? name] = String(decoding: rest, as: UTF8.self) }
                default: break
                }
            }
            out.groups["{PNG}"] = png
        } else if b.count > 20, b.starts(with: Array("RIFF".utf8)), b[8..<12].elementsEqual("WEBP".utf8) {
            var at = 12
            while at + 8 <= b.count {
                let size = big(ArraySlice(b[(at + 4)..<(at + 8)].reversed()))
                guard size <= b.count - at - 8 else { break }
                let body = b[(at + 8)..<(at + 8 + size)]
                if b[at..<(at + 4)].elementsEqual("EXIF".utf8) { block = Array(body.starts(with: exifMark) ? body.dropFirst(6) : body) }
                if b[at..<(at + 4)].elementsEqual("XMP ".utf8) { packet = Array(body) }
                at += 8 + (size + 1) & ~1
            }
        }
        out.groups.merge(Exif.read(block)) { $1 }
        if !packet.isEmpty { out.tags = XMP.read(Data(packet)) }
        return out
    }

    /// The same picture data with other facts. nil for files that this can't change.
    static func rewritten(_ data: Data, _ facts: Facts) -> Data? {
        let b = [UInt8](data)
        func big(_ value: Int, _ count: Int) -> [UInt8] { (0..<count).map { UInt8(truncatingIfNeeded: value >> (8 * (count - 1 - $0))) } }
        let block = Exif.write(facts.groups), packet = facts.tags.isEmpty ? nil : [UInt8](XMP.write(facts.tags))
        if isJPEG(b) {
            var out = Array(b[0..<2]), end = 2, added: [UInt8] = []
            func segment(_ body: [UInt8]) -> [UInt8] { body.count + 2 <= 65_535 ? [0xff, 0xe1] + big(body.count + 2, 2) + body : [] }
            if let block { added += segment(exifMark + block) }
            if let packet { added += segment(xmpMark + packet) }
            for (marker, range) in segments(b) {
                end = range.upperBound
                let body = b[(range.lowerBound + 4)..<range.upperBound]
                if marker == 0xe1, body.starts(with: exifMark) || body.starts(with: xmpMark) { continue }
                if marker == 0xed, body.starts(with: pressMark) { continue }
                if marker != 0xe0 { out += added; added = [] }
                out += b[range]
            }
            return Data(out + added + b[end...])
        }
        guard isPNG(b) else { return nil }
        var out = Array(b[0..<8])
        func chunk(_ type: String, _ body: [UInt8]) -> [UInt8] { let named = Array(type.utf8) + body; return big(body.count, 4) + named + big(Int(checksum(named)), 4) }
        let known: Set<String> = ["Title", "Description", "Comment", "Disclaimer", "Warning", "Author", "Copyright", "CreationTime", "ModificationTime", "Software", "Source"]
        for (type, range, body) in chunks(b) {
            if type == "eXIf" || type == "tEXt" || type == "zTXt" { continue }
            if type == "iTXt", body.starts(with: pngXMP) || !body.starts(with: Array("XML:".utf8)) { continue }
            let png = facts.groups["{PNG}"] ?? [:]
            if type == "pHYs", png["XPixelsPerMeter"] != nil { continue }
            out += b[range]
            guard type == "IHDR" else { continue }
            if let x = Exif.double(png["XPixelsPerMeter"]), let y = Exif.double(png["YPixelsPerMeter"]) { out += chunk("pHYs", big(Int(x), 4) + big(Int(y), 4) + [1]) }
            for (key, value) in png.sorted(by: { $0.key < $1.key }) where known.contains(key) {
                guard let words = value as? String else { continue }
                let name = key == "CreationTime" ? "Creation Time" : key == "ModificationTime" ? "Modification Time" : key
                if words.utf8.allSatisfy({ $0 < 128 }) { out += chunk("tEXt", Array(name.utf8) + [0] + Array(words.utf8)) } else { out += chunk("iTXt", Array(name.utf8) + [0, 0, 0, 0, 0] + Array(words.utf8)) }
            }
            if let packet { out += chunk("iTXt", pngXMP + [0, 0, 0, 0] + packet) }
            if let block { out += chunk("eXIf", block) }
        }
        return Data(out)
    }
    private static let table: [UInt32] = (0..<256).map { i in (0..<8).reduce(UInt32(i)) { c, _ in c & 1 == 1 ? 0xedb8_8320 ^ c >> 1 : c >> 1 } }
    private static func checksum(_ b: [UInt8]) -> UInt32 { ~b.reduce(~UInt32(0)) { table[Int(($0 ^ UInt32($1)) & 255)] ^ $0 >> 8 } }

    /// What news agencies write into a JPEG: numbered records inside one of Photoshop's blocks.
    private static func press(_ b: [UInt8]) -> [String: Any] {
        let names: [UInt8: String] = [5: "ObjectName", 7: "EditStatus", 10: "Urgency", 15: "Category", 20: "SupplementalCategory", 22: "FixtureIdentifier", 25: "Keywords", 30: "ReleaseDate", 35: "ReleaseTime", 40: "SpecialInstructions",
            55: "DateCreated", 60: "TimeCreated", 62: "DigitalCreationDate", 63: "DigitalCreationTime", 65: "OriginatingProgram", 70: "ProgramVersion", 80: "Byline", 85: "BylineTitle", 90: "City", 92: "SubLocation", 95: "Province/State",
            100: "Country/PrimaryLocationCode", 101: "Country/PrimaryLocationName", 103: "OriginalTransmissionReference", 105: "Headline", 110: "Credit", 115: "Source", 116: "CopyrightNotice", 118: "Contact", 120: "Caption/Abstract", 122: "Writer/Editor"]
        let lists: Set<String> = ["Keywords", "Byline", "BylineTitle", "SupplementalCategory", "Contact", "Writer/Editor"]
        var out: [String: Any] = [:], at = 0
        while at + 12 <= b.count, b[at..<(at + 4)].elementsEqual("8BIM".utf8) {
            let id = Int(b[at + 4]) << 8 | Int(b[at + 5]), body = at + 6 + (Int(b[at + 6]) + 2) & ~1
            guard body + 4 <= b.count else { break }
            let size = b[body..<(body + 4)].reduce(0) { $0 << 8 | Int($1) }
            guard size <= b.count - body - 4 else { break }
            if id == 0x404 {
                var i = body + 4
                while i + 5 <= body + 4 + size, b[i] == 0x1c {
                    let length = Int(b[i + 3]) << 8 | Int(b[i + 4])
                    guard length < 0x8000, i + 5 + length <= body + 4 + size else { break }
                    if b[i + 1] == 2, let name = names[b[i + 2]] {
                        let raw = Data(b[(i + 5)..<(i + 5 + length)]), words = String(data: raw, encoding: .utf8) ?? String(data: raw, encoding: .isoLatin1) ?? ""
                        if lists.contains(name) { out[name] = (out[name] as? [String] ?? []) + [words] } else { out[name] = words }
                    }
                    i += 5 + length
                }
            }
            at = body + 4 + (size + 1) & ~1
        }
        return out
    }
}
