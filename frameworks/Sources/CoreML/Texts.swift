import CoreVideo
import Foundation

/// Text classifiers. Apple's files keep their numbers in a form that isn't public; those that Create ML makes here hold
/// words, pairs of words and a weight of each for every label.
struct TextModel: Sendable {
    static let mark = "words and weights"
    let places: [String: Int], weights: [Float], labels: [String]
    /// nil if the file was made by Apple's Create ML
    init?(_ model: Message) throws {
        let own = try? model.message(100); guard let own, own.text(1) == Self.mark else { return nil }
        labels = try model.message(200).texts(1); weights = try own.floats(3); places = Dictionary(zip(own.texts(2), 0...)) { $1 }
        guard labels.count > 1, weights.count == labels.count * (places.count + 1) else { throw MLModelError(.io, "The model file is broken") }
    }
    func callAsFunction(_ text: String) -> [Double] {
        let found = Set(Self.terms(of: text).compactMap { places[$0] }), each = found.isEmpty ? 0 : 1 / Double(found.count).squareRoot(), width = places.count + 1
        let sums = labels.indices.map { label in found.reduce(Double(weights[label * width + width - 1])) { $0 + each * Double(weights[label * width + $1]) } }
        let top = sums.max()!, all = sums.map { exp($0 - top) }, sum = all.reduce(0, +); return all.map { $0 / sum }
    }
    /// Words in small letters, and each two that follow each other. Scripts that don't separate words count by character.
    static func terms(of text: String) -> [String] {
        var words: [String] = [], word = ""
        func close() { if !word.isEmpty { words.append(word); word = "" } }
        for character in text.lowercased() {
            switch character.unicodeScalars.first!.value {
            case 0x0E00...0x0EFF, 0x1780...0x17FF, 0x3040...0x30FF, 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xF900...0xFAFF, 0x20000...0x3FFFF: close(); words.append(String(character))
            case 0x27, 0x2019: break  // don't is one word
            default: if character.isLetter || character.isNumber { word.append(character) } else { close(); if !character.isWhitespace, character.unicodeScalars.contains(where: \.properties.isEmojiPresentation) { words.append(String(character)) } }
            }
        }
        close(); return words + zip(words, words.dropFirst()).map { $0 + " " + $1 }
    }
}

extension MLModel {
    /// A model that Create ML has just trained
    public convenience init(_specification data: Data) throws { let bytes = [UInt8](data); self.init(try Runner(Message(bytes[...])), MLModelConfiguration(), bytes) }
    /// What a text classifier says about a text, or nil if this is another kind of model
    public func _labels(of text: String) -> [String: Double]? { runner.text.map { Dictionary(uniqueKeysWithValues: zip($0.labels, $0(text))) } }
    public static func _terms(of text: String) -> [String] { TextModel.terms(of: text) }
}

extension Runner { static let maker = "tapsim" }
/// Numbers that describe a picture: Vision works them out, and classifiers of pictures start from them. Vision is loaded when the first one asks.
enum PicturePrint {
    typealias Work = @convention(c) (UnsafeRawPointer, UnsafeMutablePointer<Float>, Int) -> Int
    private static let work: Work? = (["libVision.so", "libswiftVision.so"] as [String]).lazy.compactMap { (name: String) in dlopen(name, RTLD_NOW) }.compactMap { dlsym($0, "tapsim_picture_print") }.first.map { unsafeBitCast($0, to: Work.self) }
    static func numbers(_ image: CVPixelBuffer) throws -> [Float] {
        guard let work else { throw MLModelError(.generic, "Vision, which looks at the picture, can't be loaded") }
        let all = [Float](unsafeUninitializedCapacity: 2048) { room, count in count = work(Unmanaged.passUnretained(image as AnyObject).toOpaque(), room.baseAddress!, 2048) }
        guard !all.isEmpty else { throw MLModelError(.generic, "Vision can't read the picture") }; return all
    }
}

/// Numbers that describe how 16,000 samples a second sound: how loud each of 32 ranges of pitch is on average, how much that changes,
/// and how fast. Classifiers of sounds start from them.
enum SoundPrint {
    static let size = 512, hop = 256, bands = 32
    private static let window = (0..<size).map { Float(0.5 - 0.5 * cos(2 * Double.pi * Double($0) / Double(size))) }
    /// For each band, the first line of the spectrum and the weights from there on
    private static let filters: [(Int, [Float])] = {
        func mel(_ f: Double) -> Double { 1127 * log(1 + f / 700) }; func hertz(_ m: Double) -> Double { 700 * (exp(m / 1127) - 1) }
        let low = mel(60), step = (mel(7800) - low) / Double(bands + 1), edges = (0..<bands + 2).map { hertz(low + Double($0) * step) * Double(size) / 16000 }
        return (0..<bands).map { b in let first = Int(edges[b].rounded(.up)), last = max(first, Int(edges[b + 2])); return (first, (first...last).map { k in let x = Double(k); return Float(max(0, min((x - edges[b]) / (edges[b + 1] - edges[b]), (edges[b + 2] - x) / (edges[b + 2] - edges[b + 1])))) }) }
    }()
    private static let turns = (0..<size / 2).map { SIMD2<Float>(Float(cos(-2 * Double.pi * Double($0) / Double(size))), Float(sin(-2 * Double.pi * Double($0) / Double(size)))) }
    /// How strong each pitch is in 512 samples
    private static func powers(_ x: ArraySlice<Float>) -> [Float] {
        var a = [SIMD2<Float>](repeating: .zero, count: size); let first = x.startIndex, bits = size.trailingZeroBitCount
        for i in 0..<size { a[Int(UInt32(i).bitReversed(bits))] = SIMD2(x[first + i] * window[i], 0) }
        var half = 1; while half < size { let step = size / (2 * half); for start in stride(from: 0, to: size, by: 2 * half) { for i in 0..<half { let w = turns[i * step], b = a[start + half + i], t = SIMD2(b.x * w.x - b.y * w.y, b.x * w.y + b.y * w.x), u = a[start + i]; a[start + i] = u + t; a[start + half + i] = u - t } }; half *= 2 }
        return (0...size / 2).map { a[$0].x * a[$0].x + a[$0].y * a[$0].y }
    }
    static func numbers(_ samples: [Float]) -> [Double] {
        let x = samples.count < size ? samples + [Float](repeating: 0, count: size - samples.count) : samples
        let frames = stride(from: 0, through: x.count - size, by: hop).map { at in let p = powers(x[at..<at + size]); return filters.map { first, weights in var sum: Float = 0; for (i, w) in weights.enumerated() where first + i < p.count { sum += p[first + i] * w }; return Double(logf(sum + 1e-5)) } }
        let n = Double(frames.count); var out: [Double] = []
        let means = (0..<bands).map { b in frames.reduce(0) { $0 + $1[b] } / n }; out += means
        out += (0..<bands).map { b in (frames.reduce(0) { $0 + ($1[b] - means[b]) * ($1[b] - means[b]) } / n).squareRoot() }
        out += (0..<bands).map { b in zip(frames, frames.dropFirst()).reduce(0) { $0 + abs($1.0[b] - $1.1[b]) } / max(n - 1, 1) }
        return out
    }
}
private extension UInt32 { func bitReversed(_ bits: Int) -> UInt32 { var x = self, out: UInt32 = 0; for _ in 0..<bits { out = out << 1 | x & 1; x >>= 1 }; return out } }
extension MLModel { public static func _soundPrint(_ samples: [Float]) -> [Double] { SoundPrint.numbers(samples) } }
