// What Xcode's canvas shows. Apps have to compile with their previews in them, but never show them. SwiftUI has the rest.
// One macro for views and view controllers, with a parameter that nobody passes: then Swift takes SwiftUI's wherever both fit,
// as for a preview of a SwiftUI view that has more than one line.
@freestanding(declaration)
public macro Preview<P: UIResponder>(_ name: String? = nil, body: @escaping @MainActor () -> P, _unused: Void = ()) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
@freestanding(declaration)
public macro Preview<P: UIResponder>(_ name: String? = nil, traits: _PreviewTrait, _ additionalTraits: _PreviewTrait..., body: @escaping @MainActor () -> P, _unused: Void = ()) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")

/// SwiftUI's PreviewTrait for files that don't import SwiftUI, whose own values go first. Apps write them with a dot only.
@MainActor @preconcurrency public struct _PreviewTrait: Sendable {
  @_disfavoredOverload public static func fixedLayout(width: CGFloat, height: CGFloat) -> Self { .init() }
  @_disfavoredOverload public static var defaultLayout: Self { .init() }
  @_disfavoredOverload public static var sizeThatFitsLayout: Self { .init() }
  @_disfavoredOverload public static var portrait: Self { .init() }
  @_disfavoredOverload public static var portraitUpsideDown: Self { .init() }
  @_disfavoredOverload public static var landscapeLeft: Self { .init() }
  @_disfavoredOverload public static var landscapeRight: Self { .init() }
}
