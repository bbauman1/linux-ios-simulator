import Foundation
#if !SIM_OBJC_RUNTIME

extension URLResourceKey {
  /// Asks for the file's path, because Foundation leaves out keys that it doesn't know, and the path tells the type.
  public static let contentTypeKey = URLResourceKey.pathKey
}
extension URLResourceValues {
  /// The type that the file's name and kind stand for. Nil if it wasn't asked for.
  public var contentType: UTType? {
    guard let path else { return nil }; var folder: ObjCBool = false
    guard FileManager.default.fileExists(atPath: path, isDirectory: &folder) else { return nil }
    if (try? FileManager.default.destinationOfSymbolicLink(atPath: path)) != nil { return .symbolicLink }
    let name = (path as NSString).pathExtension
    if folder.boolValue { return name.isEmpty ? .folder : UTType(filenameExtension: name, conformingTo: .directory) ?? .folder }
    return name.isEmpty ? .data : UTType(filenameExtension: name, conformingTo: .data) ?? .data
  }
}
#endif
