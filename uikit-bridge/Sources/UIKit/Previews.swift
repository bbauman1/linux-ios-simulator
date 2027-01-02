// What Xcode's canvas shows. Apps have to compile with their previews in them, but never show them. SwiftUI has the rest.

// One macro for views and controllers, with a builder as SwiftUI's has. With two that take plain closures, the compiler can't
// choose for a SwiftUI preview that begins with a variable, in a file that imports both.
public protocol _UIPreview {}
extension UIView: _UIPreview {}
extension UIViewController: _UIPreview {}
@resultBuilder public enum _UIPreviewBuilder {
  public static func buildExpression(_ it: any _UIPreview) -> any _UIPreview { it }
  public static func buildBlock(_ it: any _UIPreview) -> any _UIPreview { it }
}
@freestanding(declaration)
public macro Preview(_ name: String? = nil, @_UIPreviewBuilder body: @escaping @MainActor () -> any _UIPreview) = #externalMacro(module: "SwiftUIMacros", type: "PreviewMacro")
