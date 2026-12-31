// As a package does that brings a type to systems that lack it.
@available(iOS, introduced: 13, obsoleted: 17) @available(macOS, introduced: 10.15, obsoleted: 14)
public struct Bindable { public init() {}; public var from: String { "the package" } }
extension Int { @available(iOS, unavailable) public func half() -> String { "elsewhere" } }
public struct Later { public init() {}
  @available(iOS 99, *) public var from: String { "a later system" }
}
/// The package itself is built for older systems, where its type isn't gone.
public func own() -> String { Bindable().from }
