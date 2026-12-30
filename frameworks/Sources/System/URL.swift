import Foundation

// Foundation has these on iOS. The rest of the module is Apple's swift-system, see scripts/system.sh.

extension URL {
  public init?(filePath: FilePath) { self.init(filePath: filePath, directoryHint: .inferFromPath) }
  public init?(filePath: FilePath, directoryHint: URL.DirectoryHint) {
    guard !filePath.isEmpty else { return nil }
    let text: String = filePath.string; self.init(filePath: text, directoryHint: directoryHint)
  }
}
extension FilePath {
  public init?(_ url: URL) { guard url.isFileURL else { return nil }; self.init(url.path(percentEncoded: false)) }
}
