extension Bundle {
  /// Where the App Store would put a receipt. There is never one.
  public var appStoreReceiptURL: URL? { bundleURL.appendingPathComponent("_MASReceipt/receipt") }
  public func urls(forResourcesWithExtension kind: String?, subdirectory: String?) -> [URL]? { paths(forResourcesOfType: kind ?? "", inDirectory: subdirectory).map { URL(fileURLWithPath: $0) } }
  /// What `#bundle` stands for in a module without a resource bundle of its own: the framework or app that holds the code.
  public nonisolated static func _simOwn(_ code: UnsafeRawPointer) -> Bundle {
    var info = Dl_info()
    guard dladdr(code, &info) != 0, let file = info.dli_fname else { return .main }
    var place = URL(fileURLWithPath: String(cString: file)).deletingLastPathComponent()
    for _ in 0..<4 {
      if ["framework", "app", "appex", "bundle"].contains(place.pathExtension) { return place == Bundle.main.bundleURL ? .main : Bundle(url: place) ?? .main }
      place.deleteLastPathComponent()
    }
    return .main
  }
}
