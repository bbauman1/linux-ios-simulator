import SimObjC

/// What kind of text is on the pasteboard. An app asks for that before it reads, as reading asks the person on iOS.
extension UIPasteboard {
    public struct DetectedValues: Sendable {
        public fileprivate(set) nonisolated(unsafe) var patterns: Set<PartialKeyPath<DetectedValues>> = []
        public fileprivate(set) var probableWebURL = "", probableWebSearch = ""
        public fileprivate(set) var number: Double?

        init(_ text: String?, for asked: Set<PartialKeyPath<DetectedValues>>) {
            guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return }
            let number = Double(text), isAddress = number == nil && Self.isAddress(text)
            if asked.contains(\.number), let number { self.number = number; patterns.insert(\.number) }
            if asked.contains(\.probableWebURL), isAddress { probableWebURL = text; patterns.insert(\.probableWebURL) }
            if asked.contains(\.probableWebSearch), !isAddress, !text.contains("\n") { probableWebSearch = text; patterns.insert(\.probableWebSearch) }
        }
        /// `https://example.com/a` and `example.com/a`, but neither an email address nor the end of a sentence.
        private static func isAddress(_ text: String) -> Bool {
            guard !text.contains(where: \.isWhitespace) else { return false }
            if let url = URL(string: text), let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme) { return url.host?.isEmpty == false }
            let parts = text.prefix { !"/?#:".contains($0) }.split(separator: ".", omittingEmptySubsequences: false)
            return parts.count > 1 && parts.allSatisfy { !$0.isEmpty && $0.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" } } && parts.last!.count > 1 && parts.last!.allSatisfy(\.isLetter)
        }
    }
    private func text(of item: [String: Any]) -> String? {
        for type in ["public.utf8-plain-text", "public.plain-text", "public.text", "public.url"] {
            guard let value = item[type] else { continue }
            if let text = value as? String ?? (value as? URL)?.absoluteString ?? (value as? Data).map({ String(decoding: $0, as: UTF8.self) }) { return text }
        }
        return nil
    }
    public func detectedValues(for keyPaths: Set<PartialKeyPath<DetectedValues>>) async throws -> DetectedValues { DetectedValues(items.first.flatMap(text), for: keyPaths) }
    public func detectedValues(for keyPaths: Set<PartialKeyPath<DetectedValues>>, inItemSet itemSet: IndexSet?) async throws -> [DetectedValues] {
        items.enumerated().filter { itemSet?.contains($0.offset) ?? true }.map { DetectedValues(text(of: $0.element), for: keyPaths) }
    }
    public func detectedPatterns(for keyPaths: Set<PartialKeyPath<DetectedValues>>) async throws -> Set<PartialKeyPath<DetectedValues>> { try await detectedValues(for: keyPaths).patterns }
    public func detectedPatterns(for keyPaths: Set<PartialKeyPath<DetectedValues>>, inItemSet itemSet: IndexSet?) async throws -> [Set<PartialKeyPath<DetectedValues>>] {
        try await detectedValues(for: keyPaths, inItemSet: itemSet).map(\.patterns)
    }
    public func detectValues(for keyPaths: Set<PartialKeyPath<DetectedValues>>, completionHandler: @escaping (Result<DetectedValues, any Error>) -> ()) {
        completionHandler(.success(DetectedValues(items.first.flatMap(text), for: keyPaths)))
    }
    public func detectPatterns(for keyPaths: Set<PartialKeyPath<DetectedValues>>, completionHandler: @escaping (Result<Set<PartialKeyPath<DetectedValues>>, any Error>) -> ()) {
        completionHandler(.success(DetectedValues(items.first.flatMap(text), for: keyPaths).patterns))
    }
}
