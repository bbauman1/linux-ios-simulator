import Foundation

extension URL {
  public func formatted() -> String { FormatStyle.url.format(self) }
  public func formatted<F: Foundation.FormatStyle>(_ style: F) -> F.FormatOutput where F.FormatInput == URL { style.format(self) }

  /// Which parts of an address are shown. By default the scheme, host, unusual port and path.
  public struct FormatStyle: Foundation.FormatStyle, Hashable, Codable, Sendable {
    public struct Component: Hashable, Codable, Sendable {
      /// `omitIfHTTPFamily` leaves out "https", "http" and their usual ports.
      public struct DisplayStrategy: Hashable, Codable, Sendable {
        enum Kind: String, Codable { case always, never, omitIfHTTPFamily }
        let kind: Kind
        public static let always = Self(kind: .always), never = Self(kind: .never), omitIfHTTPFamily = Self(kind: .omitIfHTTPFamily)
      }
    }
    public struct HostDisplayStrategy: Hashable, Codable, Sendable {
      let kind: Component.DisplayStrategy.Kind, left: Set<String>
      public static let always = Self(kind: .always, left: []), never = Self(kind: .never, left: []), omitIfHTTPFamily = Self(kind: .omitIfHTTPFamily, left: [])
      public static func omitSpecificSubdomains(_ subdomains: Set<String>, includeMultiLevelSubdomains: Bool = false) -> Self { Self(kind: .always, left: subdomains) }
    }
    var shownScheme = Component.DisplayStrategy.always, shownUser = Component.DisplayStrategy.never, shownPassword = Component.DisplayStrategy.never, shownHost = HostDisplayStrategy.always
    var shownPort = Component.DisplayStrategy.omitIfHTTPFamily, shownPath = Component.DisplayStrategy.always, shownQuery = Component.DisplayStrategy.never, shownFragment = Component.DisplayStrategy.never

    public init(scheme: Component.DisplayStrategy = .always, user: Component.DisplayStrategy = .never, password: Component.DisplayStrategy = .never, host: HostDisplayStrategy = .always,
                port: Component.DisplayStrategy = .omitIfHTTPFamily, path: Component.DisplayStrategy = .always, query: Component.DisplayStrategy = .never, fragment: Component.DisplayStrategy = .never) {
      (shownScheme, shownUser, shownPassword, shownHost) = (scheme, user, password, host)
      (shownPort, shownPath, shownQuery, shownFragment) = (port, path, query, fragment)
    }
    public func scheme(_ strategy: Component.DisplayStrategy = .always) -> Self { var s = self; s.shownScheme = strategy; return s }
    public func user(_ strategy: Component.DisplayStrategy = .always) -> Self { var s = self; s.shownUser = strategy; return s }
    public func password(_ strategy: Component.DisplayStrategy = .always) -> Self { var s = self; s.shownPassword = strategy; return s }
    public func host(_ strategy: HostDisplayStrategy = .always) -> Self { var s = self; s.shownHost = strategy; return s }
    public func port(_ strategy: Component.DisplayStrategy = .always) -> Self { var s = self; s.shownPort = strategy; return s }
    public func path(_ strategy: Component.DisplayStrategy = .always) -> Self { var s = self; s.shownPath = strategy; return s }
    public func query(_ strategy: Component.DisplayStrategy = .always) -> Self { var s = self; s.shownQuery = strategy; return s }
    public func fragment(_ strategy: Component.DisplayStrategy = .always) -> Self { var s = self; s.shownFragment = strategy; return s }

    public func format(_ value: URL) -> String {
      guard let parts = URLComponents(url: value, resolvingAgainstBaseURL: true) else { return value.absoluteString }
      let scheme = parts.scheme?.lowercased() ?? "", isWeb = scheme == "http" || scheme == "https"
      func shows(_ kind: Component.DisplayStrategy.Kind) -> Bool { kind == .always || kind == .omitIfHTTPFamily && !isWeb }
      var text = ""
      if let host = parts.host, !host.isEmpty, shows(shownHost.kind) {
        if shows(shownUser.kind), let user = parts.user { text += user + (shows(shownPassword.kind) ? parts.password.map { ":" + $0 } ?? "" : "") + "@" }
        var labels = host.split(separator: ".", omittingEmptySubsequences: false)
        if labels.count > 2, shownHost.left.contains(String(labels[0])) { labels.removeFirst() }
        text += labels.joined(separator: ".")
        if let port = parts.port, shows(shownPort.kind) || shownPort.kind == .omitIfHTTPFamily && port != (scheme == "http" ? 80 : 443) { text += ":\(port)" }
        if !scheme.isEmpty, shows(shownScheme.kind) { text = scheme + "://" + text }
      } else if !scheme.isEmpty, shows(shownScheme.kind) { text = scheme + (parts.host == nil ? ":" : "://") }
      if shows(shownPath.kind) { text += parts.path }
      if shows(shownQuery.kind), let query = parts.query { text += "?" + query }
      if shows(shownFragment.kind), let fragment = parts.fragment { text += "#" + fragment }
      return text
    }
  }
}
extension FormatStyle where Self == URL.FormatStyle { public static var url: Self { .init() } }

// Reading addresses: try URL(text, strategy: .url). Each part is needed, may be missing, or has a value for when it is.
extension URL {
  public init<S: Foundation.ParseStrategy>(_ value: S.ParseInput, strategy: S) throws where S.ParseOutput == URL { self = try strategy.parse(value) }

  public struct ParseStrategy: Foundation.ParseStrategy, Hashable, Codable, Sendable {
    public enum ComponentParseStrategy<Component: Codable & Hashable & Sendable>: Codable, Hashable, Sendable { case required, optional, defaultValue(Component) }
    private var schemePart: ComponentParseStrategy<String>
    private var userPart: ComponentParseStrategy<String>
    private var passwordPart: ComponentParseStrategy<String>
    private var hostPart: ComponentParseStrategy<String>
    private var portPart: ComponentParseStrategy<Int>
    private var pathPart: ComponentParseStrategy<String>
    private var queryPart: ComponentParseStrategy<String>
    private var fragmentPart: ComponentParseStrategy<String>
    public init(scheme: ComponentParseStrategy<String> = .required, user: ComponentParseStrategy<String> = .optional, password: ComponentParseStrategy<String> = .optional, host: ComponentParseStrategy<String> = .required, port: ComponentParseStrategy<Int> = .optional, path: ComponentParseStrategy<String> = .optional, query: ComponentParseStrategy<String> = .optional, fragment: ComponentParseStrategy<String> = .optional) {
      schemePart = scheme; userPart = user; passwordPart = password; hostPart = host; portPart = port; pathPart = path; queryPart = query; fragmentPart = fragment
    }
    public func scheme(_ strategy: ComponentParseStrategy<String> = .required) -> Self { var s = self; s.schemePart = strategy; return s }
    public func user(_ strategy: ComponentParseStrategy<String> = .optional) -> Self { var s = self; s.userPart = strategy; return s }
    public func password(_ strategy: ComponentParseStrategy<String> = .optional) -> Self { var s = self; s.passwordPart = strategy; return s }
    public func host(_ strategy: ComponentParseStrategy<String> = .required) -> Self { var s = self; s.hostPart = strategy; return s }
    public func port(_ strategy: ComponentParseStrategy<Int> = .optional) -> Self { var s = self; s.portPart = strategy; return s }
    public func path(_ strategy: ComponentParseStrategy<String> = .optional) -> Self { var s = self; s.pathPart = strategy; return s }
    public func query(_ strategy: ComponentParseStrategy<String> = .optional) -> Self { var s = self; s.queryPart = strategy; return s }
    public func fragment(_ strategy: ComponentParseStrategy<String> = .optional) -> Self { var s = self; s.fragmentPart = strategy; return s }
    public func parse(_ value: String) throws -> URL {
      let wrong = CocoaError(.formatting, userInfo: [NSDebugDescriptionErrorKey: "Cannot parse \(value). String should adhere to the preferred format of the locale, such as https://www.example.com."])
      guard var c = URLComponents(string: value.trimmingCharacters(in: .whitespacesAndNewlines)) else { throw wrong }
      func fill<T>(_ path: WritableKeyPath<URLComponents, T?>, _ rule: ComponentParseStrategy<T>) throws {
        let found = c[keyPath: path]
        guard found == nil || (found as? String)?.isEmpty == true else { return }
        switch rule { case .required: throw wrong; case .optional: break; case .defaultValue(let v): c[keyPath: path] = v }
      }
      try fill(\.scheme, schemePart); try fill(\.user, userPart); try fill(\.password, passwordPart); try fill(\.host, hostPart)
      try fill(\.port, portPart); try fill(\.query, queryPart); try fill(\.fragment, fragmentPart)
      if c.path.isEmpty { switch pathPart { case .required: throw wrong; case .optional: break; case .defaultValue(let v): c.path = v } }
      guard let url = c.url else { throw wrong }
      return url
    }
  }
}
extension Foundation.ParseStrategy where Self == URL.ParseStrategy { public static var url: Self { .init() } }
extension URL.FormatStyle: ParseableFormatStyle { public var parseStrategy: URL.ParseStrategy { .init() } }
