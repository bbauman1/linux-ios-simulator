import Foundation

/// The bundle that holds the resources of the module that this is written in. The macro is Swift's own: Linux Foundation comes with its
/// implementation, but does not declare it.
@freestanding(expression) public macro bundle() -> Bundle = #externalMacro(module: "FoundationMacros", type: "BundleMacro")

extension Bundle {
  /// For #bundle: the framework that this code was linked into, or nil for the app itself.
  public convenience init?(_dsoHandle handle: UnsafeRawPointer) {
    // The first of four addresses is that of the library's path.
    var info: (UnsafePointer<CChar>?, UInt, UInt, UInt) = (nil, 0, 0, 0)
    guard withUnsafeMutablePointer(to: &info, { findLibrary(handle, $0) }) != 0, let name = info.0 else { return nil }
    let folder = URL(fileURLWithPath: String(cString: name)).deletingLastPathComponent()
    guard folder.pathExtension == "framework" else { return nil }
    self.init(path: folder.path)
  }
}
/// Glibc's module leaves it out.
@_silgen_name("dladdr") private func findLibrary(_ address: UnsafeRawPointer?, _ info: UnsafeMutableRawPointer?) -> Int32
