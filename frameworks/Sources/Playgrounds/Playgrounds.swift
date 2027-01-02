/// `#Playground { … }` shows results in Xcode's canvas while someone writes code. An app that runs leaves it out, as on iOS.
/// Its code isn't checked either: the macro makes nothing of it.
@freestanding(declaration) public macro Playground(_ name: String? = nil, body: @escaping @Sendable () async throws -> Void) = #externalMacro(module: "FoundationModelsMacros", type: "PlaygroundMacro")
