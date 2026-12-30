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
