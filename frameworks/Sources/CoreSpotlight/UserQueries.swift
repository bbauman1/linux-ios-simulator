import Foundation
import FoundationAdditions

// Results as sequences, and searches as a person types them.

extension CSSearchQuery {
  public struct Results: AsyncSequence, @unchecked Sendable {
    public struct Item: Identifiable, @unchecked Sendable { public let item: CSSearchableItem; public var id: String { item.uniqueIdentifier } }
    public typealias Element = Item
    public struct Iterator: AsyncIteratorProtocol {
      var all: AsyncThrowingStream<Item, any Error>.Iterator
      public mutating func next() async throws -> Item? { try await all.next() }
    }
    let query: CSSearchQuery
    /// Asking for the results starts the query.
    public func makeAsyncIterator() -> Iterator {
      let query = query, stream = AsyncThrowingStream<Item, any Error> { out in
        query.foundItemsHandler = { items in for item in items { out.yield(Item(item: item)) } }
        query.completionHandler = { out.finish(throwing: $0) }
        query.start()
      }
      return Iterator(all: stream.makeAsyncIterator())
    }
  }
  public var results: Results { Results(query: self) }
}
extension CSSearchableIndex { static func everything() -> [Entry] { opened().flatMap { $0.all() } } }

/// Finds items by the words that a person typed: every word has to begin a word of the item. Items whose title has them come first.
open class CSUserQuery: CSSearchQuery, @unchecked Sendable {
  public enum UserInteractionKind: Int, Sendable { case select, focus; public static var `default`: UserInteractionKind { .select } }
  public struct Item: Identifiable, @unchecked Sendable { public let item: CSSearchableItem; public var id: String { item.uniqueIdentifier } }
  public struct Suggestion: Identifiable, @unchecked Sendable { public let suggestion: CSSuggestion; public var id: String { String(suggestion.localizedAttributedSuggestion.characters) } }
  let typed: String, context: CSUserQueryContext?
  open var foundSuggestionsHandler: (([CSSuggestion]) -> Void)?
  open private(set) var foundSuggestionCount = 0
  public init(userQueryString: String?, userQueryContext: CSUserQueryContext?) { typed = userQueryString ?? ""; context = userQueryContext; super.init(queryString: typed, attributes: nil) }
  /// Apple loads its search models here. There are none to load.
  open class func prepare() {}
  open class func prepareProtectionClasses(_ protectionClasses: [FileProtectionType]) {}
  open func userEngaged(_ item: Item, visibleItems: [Item], interaction: UserInteractionKind) {}
  open func userEngaged(_ suggestion: Suggestion, visibleSuggestions: [Suggestion], interaction: UserInteractionKind) {}

  private static func words(_ text: String) -> [String] { text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).split { !$0.isLetter && !$0.isNumber }.map(String.init) }
  override func find() -> [CSSearchableItem] {
    let asked = Self.words(typed); guard !asked.isEmpty else { return [] }
    func fits(_ words: [String]) -> Int { asked.count { word in words.contains { $0.hasPrefix(word) } } }
    let found = CSSearchableIndex.everything().compactMap { entry -> (Entry, Int)? in
      let title = Self.words(entry.title ?? "")
      return fits(title + entry.words.flatMap(Self.words)) == asked.count ? (entry, fits(title)) : nil
    }.sorted { ($1.1, $0.0.title ?? "") < ($0.1, $1.0.title ?? "") }.map { $0.0.item }
    return context.map { $0.maxResultCount > 0 ? Array(found.prefix($0.maxResultCount)) : found } ?? found
  }
  /// Titles that go on from what was typed. The part that was typed is marked.
  private func suggest() -> [CSSuggestion] {
    let start = typed.trimmingCharacters(in: .whitespaces); guard !start.isEmpty else { return [] }
    var seen = Set<String>()
    let titles = CSSearchableIndex.everything().compactMap(\.title).filter { $0.range(of: start, options: [.anchored, .caseInsensitive, .diacriticInsensitive]) != nil && seen.insert($0.lowercased()).inserted }.sorted()
    return titles.prefix(context.map { $0.maxSuggestionCount > 0 ? $0.maxSuggestionCount : 10 } ?? 10).enumerated().map { CSSuggestion($1, typed: start, rank: $0) }
  }
  open override func start() {
    let suggestions = suggest(); foundSuggestionCount = suggestions.count
    if !suggestions.isEmpty { foundSuggestionsHandler?(suggestions) }
    super.start()
  }
  public struct Responses: AsyncSequence, @unchecked Sendable {
    public enum Response: @unchecked Sendable { case item(Item), suggestion(Suggestion) }
    public typealias Element = Response
    public struct Iterator: AsyncIteratorProtocol { var all: AsyncThrowingStream<Response, any Error>.Iterator; public mutating func next() async throws -> Response? { try await all.next() } }
    let query: CSUserQuery
    public func makeAsyncIterator() -> Iterator {
      let query = query, stream = AsyncThrowingStream<Response, any Error> { out in
        query.foundSuggestionsHandler = { for one in $0 { out.yield(.suggestion(Suggestion(suggestion: one))) } }
        query.foundItemsHandler = { for one in $0 { out.yield(.item(Item(item: one))) } }
        query.completionHandler = { out.finish(throwing: $0) }
        query.start()
      }
      return Iterator(all: stream.makeAsyncIterator())
    }
  }
  public struct Suggestions: AsyncSequence, @unchecked Sendable {
    public typealias Element = Suggestion
    public struct Iterator: AsyncIteratorProtocol { var all: [Suggestion]; public mutating func next() async throws -> Suggestion? { all.isEmpty ? nil : all.removeFirst() } }
    let query: CSUserQuery
    public func makeAsyncIterator() -> Iterator { Iterator(all: query.suggest().map { Suggestion(suggestion: $0) }) }
  }
  public var responses: Responses { Responses(query: self) }
  public var suggestions: Suggestions { Suggestions(query: self) }
}
open class CSSearchQueryContext: NSObject, @unchecked Sendable {
  public struct SourceOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let allowMail = SourceOptions(rawValue: 1) }
  open var fetchAttributes: [String] = [], keyboardLanguage: String?, sourceOptions: SourceOptions = [], filterQueries: [String] = []
}
open class CSUserQueryContext: CSSearchQueryContext, @unchecked Sendable {
  open var maxResultCount = 0, maxSuggestionCount = 0, disableSemanticSearch = false, enableRankedResults = false, maxRankedResultCount = 0
  let suggestion: CSSuggestion?
  public init(currentSuggestion: CSSuggestion? = nil) { suggestion = currentSuggestion }
}
open class CSSuggestion: NSObject, @unchecked Sendable {
  public enum SuggestionKind: Int, Sendable { case none, custom, `default` }
  public let localizedAttributedSuggestion: AttributedString, suggestionKind: SuggestionKind
  let rank: Int
  init(_ text: String, typed: String, rank: Int) {
    var shown = AttributedString(text)
    if let range = shown.range(of: typed, options: [.caseInsensitive, .diacriticInsensitive]) { shown[range].inlinePresentationIntent = .stronglyEmphasized }
    localizedAttributedSuggestion = shown; suggestionKind = .default; self.rank = rank
  }
  open func compare(byRank other: CSSuggestion) -> ComparisonResult { rank < other.rank ? .orderedAscending : rank > other.rank ? .orderedDescending : .orderedSame }
  open func compare(_ other: CSSuggestion) -> ComparisonResult { String(localizedAttributedSuggestion.characters).localizedCompare(String(other.localizedAttributedSuggestion.characters)) }
}
