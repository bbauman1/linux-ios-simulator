// A package can ask to see only what it imports itself (MemberImportVisibility), as swift-http-types does. If a module under
// Foundation imports RegexBuilder, this separator counts as a regex in code for others to inline, and the package doesn't build.
@inlinable public func parts(_ text: String) -> [String] { Array(text.split(separator: "; ", omittingEmptySubsequences: false).lazy.map { String($0) }) }

@main struct Tests {
  static func main() {
    precondition(parts("a; b") == ["a", "b"])
    print("Packages that see only their own imports: passed")
  }
}
