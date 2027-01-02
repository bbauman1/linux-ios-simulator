// What Xcode's canvas shows. Apps have to compile with their previews in them, but never show them. SwiftUI has the rest.
// One macro for anything of these two, not one for each: then a preview of a SwiftUI view that has more than one line isn't ambiguous.
@MainActor public protocol _Previewed {}
extension UIViewController: _Previewed {}
extension UIView: _Previewed {}
@freestanding(declaration)
public macro Preview<V: _Previewed>(_ name: String? = nil, body: @escaping @MainActor () -> V) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
