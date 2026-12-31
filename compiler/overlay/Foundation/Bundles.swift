extension Bundle {
  /// Where the App Store would put a receipt. There is never one.
  public var appStoreReceiptURL: URL? { bundleURL.appendingPathComponent("_MASReceipt/receipt") }
  public func urls(forResourcesWithExtension kind: String?, subdirectory: String?) -> [URL]? { paths(forResourcesOfType: kind ?? "", inDirectory: subdirectory).map { URL(fileURLWithPath: $0) } }
}
