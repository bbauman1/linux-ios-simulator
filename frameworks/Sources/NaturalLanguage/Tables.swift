import Foundation

// Word lists and vectors that an app brings itself. Files are property lists of our own: Apple's format isn't public, so a file made with
// Create ML can't be read. Apple's own vectors for languages aren't here, so wordEmbedding(for:) and sentenceEmbedding(for:) give nil.

private struct Table<Entry: Codable>: Codable {
    var kind: String, language: String?, revision = 1, entries: [String: Entry]
    static func read(_ data: Data, _ kind: String) throws -> Table {
        guard let t = try? PropertyListDecoder().decode(Table.self, from: data), t.kind == kind else { throw CocoaError(.fileReadCorruptFile) }
        return t
    }
    func data() throws -> Data { let e = PropertyListEncoder(); e.outputFormat = .binary; return try e.encode(self) }
}

/// Labels for terms, regardless of case
open class NLGazetteer: NSObject, @unchecked Sendable {
    private let table: Table<String>
    public let data: Data
    public var language: NLLanguage? { table.language.map { NLLanguage($0) } }
    public init(data: Data) throws { table = try .read(data, "gazetteer"); self.data = data; super.init() }
    public convenience init(contentsOf url: URL) throws { try self.init(data: Data(contentsOf: url)) }
    /// Labels, each with its terms
    public init(dictionary: [String: [String]], language: NLLanguage? = nil) throws {
        var entries: [String: String] = [:]
        for (label, terms) in dictionary { for term in terms { entries[term.lowercased()] = label } }
        table = Table(kind: "gazetteer", language: language?.rawValue, entries: entries); data = try table.data()
        super.init()
    }
    open class func write(_ dictionary: [String: [String]], language: NLLanguage? = nil, to url: URL) throws {
        try NLGazetteer(dictionary: dictionary, language: language).data.write(to: url, options: .atomic)
    }
    open func label(for string: String) -> String? { table.entries[string.lowercased()] }
}

public typealias NLDistance = Double
public enum NLDistanceType: Int, Sendable { case cosine }

open class NLEmbedding: NSObject, @unchecked Sendable {
    private let table: Table<[Double]>
    public let dimension: Int
    private lazy var lengths = table.entries.mapValues(Self.length)
    /// Knows no words, as on iOS.
    public override init() { table = .init(kind: "embedding", language: nil, entries: [:]); dimension = 0 }
    private init(_ table: Table<[Double]>) throws {
        dimension = table.entries.first?.value.count ?? 0
        guard dimension > 0, table.entries.values.allSatisfy({ $0.count == table.entries.first!.value.count }) else { throw CocoaError(.fileReadCorruptFile) }
        self.table = table
        super.init()
        _ = lengths
    }
    public convenience init(contentsOf url: URL) throws { try self.init(.read(Data(contentsOf: url), "embedding")) }
    open class func write(_ dictionary: [String: [Double]], language: NLLanguage?, revision: Int, to url: URL) throws {
        let table = Table(kind: "embedding", language: language?.rawValue, revision: revision, entries: dictionary)
        _ = try NLEmbedding(table)
        try table.data().write(to: url, options: .atomic)
    }

    open class func wordEmbedding(for language: NLLanguage) -> NLEmbedding? { _idle(); return nil }
    open class func wordEmbedding(for language: NLLanguage, revision: Int) -> NLEmbedding? { _idle(); return nil }
    open class func sentenceEmbedding(for language: NLLanguage) -> NLEmbedding? { _idle(); return nil }
    open class func sentenceEmbedding(for language: NLLanguage, revision: Int) -> NLEmbedding? { _idle(); return nil }
    open class func supportedRevisions(for language: NLLanguage) -> IndexSet { [] }
    open class func currentRevision(for language: NLLanguage) -> Int { 0 }
    open class func supportedSentenceEmbeddingRevisions(for language: NLLanguage) -> IndexSet { [] }
    open class func currentSentenceEmbeddingRevision(for language: NLLanguage) -> Int { 0 }

    public var vocabularySize: Int { table.entries.count }
    public var language: NLLanguage? { table.language.map { NLLanguage($0) } }
    public var revision: Int { table.revision }
    open func contains(_ string: String) -> Bool { table.entries[string] != nil }
    open func vector(for string: String) -> [Double]? { table.entries[string] }

    private static func length(_ v: [Double]) -> Double { v.reduce(0) { $0 + $1 * $1 }.squareRoot() }
    /// From 0 for the same direction to 2 for the opposite
    private static func distance(_ a: [Double], _ la: Double, _ b: [Double], _ lb: Double) -> NLDistance {
        la * lb > 0 ? max(0, 1 - zip(a, b).reduce(0) { $0 + $1.0 * $1.1 } / (la * lb)) : 1
    }
    /// A string without a vector is as far away as it can be.
    open func distance(between first: String, and second: String, distanceType: NLDistanceType = .cosine) -> NLDistance {
        guard let a = table.entries[first], let b = table.entries[second] else { return 2 }
        return Self.distance(a, lengths[first]!, b, lengths[second]!)
    }
    private func nearest(_ vector: [Double], _ count: Int, without: String? = nil) -> [(String, NLDistance)] {
        guard vector.count == dimension, count > 0 else { return [] }
        let length = Self.length(vector)
        let all = table.entries.compactMap { word, v in word == without ? nil : (word, Self.distance(vector, length, v, lengths[word]!)) }
        return Array(all.sorted { ($0.1, $0.0) < ($1.1, $1.0) }.prefix(count))
    }
    open func neighbors(for string: String, maximumCount: Int, distanceType: NLDistanceType = .cosine) -> [(String, NLDistance)] {
        table.entries[string].map { nearest($0, maximumCount, without: string) } ?? []
    }
    open func neighbors(for vector: [Double], maximumCount: Int, distanceType: NLDistanceType = .cosine) -> [(String, NLDistance)] { nearest(vector, maximumCount) }
    open func enumerateNeighbors(for string: String, maximumCount: Int, distanceType: NLDistanceType = .cosine, using block: (String, NLDistance) -> Bool) {
        for (word, distance) in neighbors(for: string, maximumCount: maximumCount) where !block(word, distance) { return }
    }
    open func enumerateNeighbors(for vector: [Double], maximumCount: Int, distanceType: NLDistanceType = .cosine, using block: (String, NLDistance) -> Bool) {
        for (word, distance) in neighbors(for: vector, maximumCount: maximumCount) where !block(word, distance) { return }
    }
}

/// How glad or sad a text is, from a short list of English words. Apple's trained model gives other numbers, but mostly the same sign.
enum Mood {
    private static let good = words("""
        amazing awesome beautiful best better brilliant calm celebrate charming cheerful comfortable cool delicious delight delighted delightful easy elegant enjoy enjoyed
        enjoyable excellent excited exciting fabulous fantastic fast favorite fine fresh friendly fun funny generous glad good gorgeous grateful great happy healthy helpful
        hope impressive incredible interesting joy kind like liked love loved lovely loves lucky nice outstanding peaceful perfect perfectly pleasant pleased positive pretty proud
        recommend recommended relaxed reliable safe satisfied smart smile smooth special strong stunning success successful super superb sweet terrific thank thankful thanks
        useful warm well win wonderful won worth wow
        """)
    private static let bad = words("""
        afraid alone angry annoyed annoying anxious ashamed awful bad boring broke broken bug buggy cheap complain confusing crash crashed crashes crazy cry damaged dangerous
        dead depressed died difficult dirty disappointed disappointing disappointment disaster disgusting dislike dull embarrassing expensive fail failed fails failure fake fear
        frustrated frustrating garbage gross guilty hard hate hated hates horrible hurt ill impossible jealous junk kill late lazy lonely lose loss lost mad mean mess miserable
        miss nasty negative nervous pain painful poor problem problems refund regret ridiculous rude sad scam scared sick slow sorry stressed stupid terrible tired trouble ugly
        unfair unhappy unusable upset useless waste weak worried worse worst wrong
        """)
    private static let strong: Set<String> = ["amazing", "awesome", "best", "excellent", "fantastic", "incredible", "love", "loved", "perfect", "wonderful", "awful", "disgusting", "hate", "hated", "horrible", "terrible", "worst"]
    private static let turning: Set<String> = ["not", "no", "never", "without", "hardly", "nothing", "neither", "nor", "cannot"]
    private static let louder: Set<String> = ["very", "really", "so", "extremely", "absolutely", "incredibly", "too", "totally"]
    private static func words(_ s: String) -> Set<String> { Set(s.split { $0.isWhitespace }.map(String.init)) }

    /// From -1 to 1, as text
    static func score(_ text: Substring) -> String {
        let words = text.lowercased().replacingOccurrences(of: "’", with: "'").split { !($0.isLetter || $0 == "'") }.map(String.init)
        var sum = 0.0
        for (i, word) in words.enumerated() {
            guard var value = good.contains(word) ? 1.0 : bad.contains(word) ? -1.0 : nil else { continue }
            if strong.contains(word) { value *= 1.6 }
            let before = words[max(0, i - 3)..<i]
            if let last = before.last, louder.contains(last) { value *= 1.4 }
            if before.contains(where: { turning.contains($0) || $0.hasSuffix("n't") }) { value *= -0.7 }
            sum += value
        }
        return String((sum / (sum * sum + 2).squareRoot() * 10).rounded() / 10)
    }
}
